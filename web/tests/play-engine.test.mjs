import test from 'node:test';
import assert from 'node:assert/strict';
import { MODE_WINDOWS, WINDOWS, RunScore, rateHead } from '../js/play-score.js';
import { APPROACH, FAR_Y, LINE_Y, hitLane, projectY, rail } from '../js/play-geometry.js';
import { PIECES, noteNotation } from '../js/data.js';
import { PlayEngine } from '../js/play-engine.js';
import { PlaySound } from '../js/play-sound.js';
import { audio } from '../js/audio.js';

test('head windows include the boundary and are symmetric', () => {
  for (const sign of [-1, 1]) {
    assert.equal(rateHead(0.095 * sign), 'perfect');
    assert.equal(rateHead(0.096 * sign), 'good');
    assert.equal(rateHead(0.175 * sign), 'good');
    assert.equal(rateHead(0.176 * sign), 'off');
    assert.equal(rateHead(0.265 * sign), 'off');
    assert.equal(rateHead(0.266 * sign), null);
  }
});

test('FEVER starts on the twelfth success, boosts heads only and ends on a break', () => {
  const run = new RunScore();
  for (let i = 1; i <= 11; i++) assert.equal(run.head('perfect'), 300 + i * 12);
  assert.equal(run.fever, false);
  assert.equal(run.head('perfect'), 666);
  assert.equal(run.fever, true);
  assert.equal(run.tail(0.01, 1).points, 180);
  assert.equal(run.head('good', -0.14), 534);
  assert.equal(run.feverBonus, 400);
  assert.equal(run.feverHits, 2);
  assert.equal(run.head('off', 0.25), 80);
  assert.equal(run.fever, false);
  assert.equal(run.head('perfect'), 312);
  assert.equal(run.head('miss'), 0);
  assert.equal(run.combo, 0);
  assert.equal(run.maxCombo, 13);
  assert.equal(run.early, 1);
  assert.equal(run.late, 1);
});

test('a long note keeps one judgment even when the release is late, early or interrupted', () => {
  for (const [delta, expected, broken] of [
    [-0.8, 0, true], [-0.4, 60, true], [-0.22, 140, false],
    [-0.15, 180, false], [0.15, 180, false], [0.3, 140, false], [0.301, 100, false],
  ]) {
    const run = new RunScore();
    run.head('perfect');
    const tail = run.tail(delta, 1);
    assert.equal(tail.points, expected);
    const r = run.result([{ isHold: true }]);
    assert.deepEqual(r.counts, { perfect: 1, good: 0, off: 0, miss: 0 });
    assert.equal(r.accuracy, broken ? 65 : 100);
    assert.equal(r.fullCombo, !broken);
    assert.equal(r.allPerfect, expected === 180);
    assert.equal(r.brokenHolds, Number(broken));
    assert.equal(run.combo, broken ? 0 : 1);
  }
  const paused = new RunScore();
  paused.head('perfect');
  assert.equal(paused.tail(-0.6, 1, true).rating, 'break');
  assert.equal(paused.combo, 0);
  assert.equal(paused.tail(0, 1, true).rating, 'auto');
  assert.equal(paused.perfectTails, 0);
});

test('timing is reported in chart order when an earlier note expires after a later one', () => {
  const run = new RunScore();
  run.head('good', -0.146, 1);
  run.head('miss', 0.33, 0);
  run.head('perfect', 0.041, 2);
  run.tail(-0.02, 1);
  const { timing } = run.result([{}, {}, { isHold: true }]);
  assert.deepEqual(timing.events, [
    { rating: 'miss', deltaMs: null },
    { rating: 'good', deltaMs: -146 },
    { rating: 'perfect', deltaMs: 41 },
  ]);
});

test('note durations map to matching musical notation across all charts', () => {
  assert.equal(noteNotation(0.25), 'sixteenth');
  assert.equal(noteNotation(0.5), 'eighth');
  assert.equal(noteNotation(0.75), 'dotted_eighth');
  assert.equal(noteNotation(1.0), 'quarter');
  assert.equal(noteNotation(1.5), 'dotted_quarter');
  assert.equal(noteNotation(2.0), 'half');
  assert.equal(noteNotation(3.0), 'dotted_half');
  assert.equal(noteNotation(4.0), 'whole');
  const seen = new Set();
  for (const piece of PIECES) {
    for (const id of piece.instruments) {
      for (const note of piece.tracks[id]) {
        assert.equal(note.notation, noteNotation(note.dur));
        seen.add(note.notation);
      }
    }
  }
  for (const expected of ['eighth', 'quarter', 'dotted_quarter', 'half']) {
    assert.ok(seen.has(expected), `missing notation ${expected}`);
  }
});

test('all charts support an all-perfect result and remain below the six-digit score limit', () => {
  for (const piece of PIECES) {
    for (const id of piece.instruments) {
      const notes = piece.tracks[id];
      const run = new RunScore();
      for (const note of notes) {
        run.head('perfect');
        if (note.isHold) run.tail(0, note.dur * 60 / piece.bpm);
      }
      const r = run.result(notes);
      assert.equal(r.allPerfect, true);
      assert.equal(r.maxCombo, notes.length);
      assert.equal(r.feverHits, Math.max(0, notes.length - 11));
      assert.equal(r.accuracy, 100);
      assert.equal(r.stars, 3);
      assert.ok(r.score > 0 && r.score < 1e6);
    }
  }
});

test('rendered rail centers accept the same touches at every scale and in portrait', () => {
  for (const rotated of [false, true]) {
    for (const scale of [0.45, 1, 1.5]) {
      const width = (rotated ? 720 : 1280) * scale;
      const height = (rotated ? 1280 : 720) * scale;
      const rect = { left: 17, top: 11, right: 17 + width, width, height };
      const canvas = { getBoundingClientRect: () => rect, closest: () => rotated };
      const tap = (x, y) => hitLane(canvas,
        rotated ? rect.right - y * scale : rect.left + x * scale,
        rotated ? rect.top + x * scale : rect.top + y * scale
      );
      for (let lane = 0; lane < 4; lane++) {
        for (const speed of [0.75, 1, 1.6]) {
          const approach = APPROACH / speed;
          assert.equal(projectY(approach, approach), FAR_Y);
          assert.equal(projectY(0, approach), LINE_Y);
          for (const y of [FAR_Y, projectY(0.6, approach), LINE_Y]) {
            assert.equal(tap(rail(lane + 0.5, y), y), lane);
          }
          assert.equal(tap(rail(lane + 0.5, LINE_Y), LINE_Y + 75), lane);
        }
      }
      assert.equal(tap(8, 12), -1);
    }
  }
});

function testCanvas(t) {
  // Exercise real keyboard/pointer listeners without a browser or audio device.
  const original = { window: globalThis.window, document: globalThis.document, Image: globalThis.Image };
  t.after(() => {
    for (const [name, value] of Object.entries(original)) {
      if (value === undefined) delete globalThis[name];
      else globalThis[name] = value;
    }
  });
  globalThis.document = new EventTarget();
  globalThis.window = Object.assign(new EventTarget(), { matchMedia: () => ({ matches: false }) });
  globalThis.Image = class {};
  const canvas = Object.assign(new EventTarget(), {
    getContext: () => null,
    getBoundingClientRect: () => ({ left: 0, top: 0, width: 1280, height: 720 }),
  });
  return canvas;
}

test('OS cancellation before blur preserves a hold, while a second finger can keep it down', t => {
  const canvas = testCanvas(t);
  const pointer = (type, pointerId) => Object.assign(new Event(type), {
    pointerId, clientX: rail(0.5, LINE_Y), clientY: LINE_Y, button: 0,
  });
  let pauses = 0;
  const e = new PlayEngine(canvas, { onPause: () => { pauses++; } });
  e.running = true;
  e.songTime = 1;
  e.startPerfMs = performance.now() - 1000;
  e.notes = [{ id: 0, lane: 0, isHold: true, hitTime: 1, endTime: 2, durSec: 1, state: 'pending' }];
  canvas.dispatchEvent(pointer('pointerdown', 1));
  canvas.dispatchEvent(pointer('pointerdown', 2));
  window.dispatchEvent(pointer('pointercancel', 1));
  assert.equal(e.paused, false);
  assert.equal(e.lanePressed[0], true);
  window.dispatchEvent(pointer('pointercancel', 2));
  window.dispatchEvent(new Event('blur'));
  assert.equal(pauses, 1);
  assert.equal(e.paused, true);
  assert.equal(e.activeHolds[0], e.notes[0]);
  assert.equal(e.combo, 1);
  assert.equal(e.run.brokenHolds, 0);
  assert.equal(e.pointers.size, 0);
  e.paused = false;
  document.dispatchEvent(new Event('freeze'));
  assert.equal(e.paused, true);
  assert.equal(pauses, 2);
  e.destroy();
});

test('gameplay audio stays strictly solo with count-in only, and demo plays only the selected part', () => {
  const originalEnsure = audio.ensureContext;
  audio.ensureContext = () => null;
  try {
    const piece = PIECES.find(p => p.id === 'turkish');
    assert.ok(piece && piece.tracks.flute?.length > 0);
    const sound = new PlaySound();
    sound.prepare(piece, 'flute', 2.0, 0.8, false);
    assert.equal(sound.support, null);
    assert.equal(sound.events.filter(ev => ev.note).length, 0);
    assert.deepEqual(sound.events.map(ev => ev.beat), [-3, -2, -1]);

    sound.prepare(piece, 'flute', 2.0, 0.8, true);
    assert.equal(sound.support, null);
    const notes = sound.events.filter(ev => ev.note);
    assert.equal(notes.length, piece.tracks.flute.length);
    assert.ok(notes.every(ev => ev.instrument === 'flute'));
  } finally {
    audio.ensureContext = originalEnsure;
  }
});

function testEngine(t) {
  // Node runs cleanup hooks in registration order. Dispose while window exists.
  t.after(() => engine.destroy());
  const engine = new PlayEngine(testCanvas(t));
  t.mock.method(audio, 'ensureContext', () => null);
  engine._requestFrame = () => {};
  engine.stage.start = () => engine.stage.reset();
  return engine;
}

test('accent doubles successful heads before FEVER and bonus charge resets with the chain', () => {
  const run = new RunScore();
  assert.equal(run.head('perfect', 0, 0, true), 624);
  assert.equal(run.feverCharge, 1);
  assert.equal(run.feverProgress, 2);
  for (let i = 1; i <= 8; i++) run.head('perfect');
  assert.equal(run.fever, false);
  assert.equal(run.head('good', 0.11, 9, true), (200 + 120) * 2 * 1.5);
  assert.equal(run.fever, true);
  assert.equal(run.combo, 10);
  assert.equal(run.head('off', 0.2, 10, true), 80);
  assert.equal(run.feverProgress, 0);
  assert.equal(run.head('miss', 0, 11, true), 0);
  const result = run.result(Array.from({ length: 12 }, (_, i) => ({ accent: i === 0 || i >= 9 })));
  assert.equal(result.accentHits, 2);
  assert.equal(result.accentTotal, 4);
  run.head('perfect', 0, 12, true);
  run.tail(-0.4, 1);
  assert.equal(run.feverProgress, 0);
});

test('practice scales notes, count-in and demo together, master tightens judgments and approach', t => {
  const e = testEngine(t);
  const piece = PIECES[11];
  const args = { piece, instrumentId: piece.instruments[0], settings: { scrollSpeed: 1.2 } };
  assert.equal(WINDOWS, MODE_WINDOWS.normal);
  e.start({ ...args, playMode: 'practice', demo: true });
  assert.deepEqual(e.windows, WINDOWS);
  assert.equal(e.secPerBeat, 60 / piece.bpm / 0.75);
  assert.equal(e.approach, APPROACH / 1.2);
  const clicks = e.sound.events.filter(ev => !ev.note);
  assert.equal(clicks.length, 3);
  for (const ev of clicks) assert.equal(ev.time, e.firstTime + ev.beat * e.secPerBeat);
  const demo = e.sound.events.filter(ev => ev.note);
  e.notes.forEach((note, i) => {
    assert.equal(note.hitTime, demo[i].time);
    assert.equal(note.durSec, demo[i].duration);
    assert.ok(Math.abs(note.endTime - note.hitTime - note.durSec) < 1e-7);
  });
  e.start({ ...args, playMode: 'master' });
  assert.equal(e.secPerBeat, 60 / piece.bpm);
  assert.equal(e.approach, APPROACH / (1.2 * 1.15));
  for (const sign of [1, -1]) {
    assert.deepEqual([65, 66, 125, 126, 195, 196].map(ms => rateHead(sign * ms / 1000, e.windows)),
      ['perfect', 'good', 'good', 'off', 'off', null]);
  }
  e.pressLane(e.notes[0].lane, 'test', e.firstTime + 0.09);
  assert.equal(e.counts.good, 1);
  e.start({ ...args, playMode: 'master' });
  e._advanceDue(e.firstTime + 0.196, e.firstTime + 0.196);
  assert.ok(e.counts.miss > 0);
});

test('songs 12–16 accept both simultaneous chord heads by keyboard and by touch', t => {
  const e = testEngine(t);
  for (const piece of PIECES.slice(11)) {
    const instrumentId = piece.instruments.find(id => piece.tracks[id].some((n, i, track) => n.beat === track[i - 1]?.beat));
    assert.ok(instrumentId, piece.title);
    for (const touch of [false, true]) {
      e.start({ piece, instrumentId });
      const [a, b] = e.chordBridges[0];
      assert.equal(a.chordPair, b);
      assert.equal(b.chordPair, a);
      assert.notEqual(a.lane, b.lane);
      e._inputTime = () => a.hitTime;
      for (const { lane } of [b, a]) {
        if (touch) {
          e.canvas.dispatchEvent(Object.assign(new Event('pointerdown'), {
            pointerId: lane + 1, button: 0, clientX: rail(lane + 0.5, LINE_Y), clientY: LINE_Y,
          }));
        } else {
          window.dispatchEvent(Object.assign(new Event('keydown'), { code: 'Key' + 'DFJK'[lane] }));
        }
      }
      assert.equal(e.counts.perfect, 2);
      assert.ok(e.lanePressed[a.lane] && e.lanePressed[b.lane]);
    }
  }
});

test('all 20 pieces and 76 parts reach ALL PERFECT with solo live inputs and solo demo', t => {
  const e = testEngine(t);
  let parts = 0;
  assert.equal(PIECES.length, 20);
  const voices = [];
  t.mock.method(e.sound, '_voice', id => { voices.push(id); });
  for (const piece of PIECES) {
    for (const instrumentId of piece.instruments) {
      parts++;
      for (const demo of [false, true]) {
        e.start({ piece, instrumentId, demo });
        const name = `${piece.id}/${instrumentId}/${demo ? 'demo' : 'live'}`;
        const scheduled = e.sound.events.filter(ev => ev.note);
        assert.equal(scheduled.length, demo ? e.notes.length : 0, name);
        assert.ok(scheduled.every(ev => ev.instrument === instrumentId));
        if (demo) {
          e._advanceDue(e.songDuration, e.songDuration);
        } else {
          voices.length = 0;
          e.sound.ctx = { currentTime: 0 };
          e.sound.strike = () => {};
          const inputs = e.notes.flatMap(n => [
            { n, down: true, time: n.hitTime },
            { n, down: false, time: n.isHold ? n.endTime : n.hitTime + 0.03 },
          ]).sort((a, b) => a.time - b.time || Number(a.down) - Number(b.down));
          for (const { n, down, time } of inputs) {
            if (down) e.pressLane(n.lane, n.id, time);
            else e.releaseLane(n.lane, n.id, time);
          }
          const expectedVoices = e.notes.length + e.notes.filter(n => n.special === 'gliss').length * 3;
          assert.equal(voices.length, expectedVoices, name);
          assert.ok(voices.every(id => id === instrumentId), name);
        }
        const result = e.run.result(e.notes);
        assert.equal(result.allPerfect, true, name);
        assert.equal(result.accuracy, 100, name);
        assert.equal(result.accentHits, result.accentTotal, name);
      }
    }
  }
  assert.equal(parts, 76);
});

test('v3.0 trill, glissando mirror, relay partner duet and tour combo carry work cleanly', t => {
  const e = testEngine(t);
  const butterfly = PIECES[18];
  e.start({ piece: butterfly, instrumentId: 'guzheng' });
  assert.equal(e.notes[0].special, 'gliss');
  assert.equal(e.notes[0].glissTo, 3);
  e.pressLane(0, 'g0', e.notes[0].hitTime);
  e.releaseLane(0, 'g0', e.notes[0].hitTime + 0.02);
  const preGliss = e.score;
  e.pressLane(3, 'g3', e.notes[0].hitTime + 0.12);
  assert.equal(e.score, preGliss + 180);
  e.start({ piece: butterfly, instrumentId: 'guzheng', modifiers: { mirror: true } });
  assert.equal(e.notes[0].lane, 3);
  assert.equal(e.notes[0].glissTo, 0);

  const fate = PIECES[16];
  e.start({ piece: fate, instrumentId: 'violin' });
  const trill = e.notes.find(n => n.special === 'trill');
  assert.ok(trill);
  e.pressLane(trill.lane, 't0', trill.hitTime);
  e.releaseLane(trill.lane, 't0', trill.hitTime + 0.02);
  const preTrill = e.score;
  e.pressLane(trill.lane, 't1', trill.hitTime + 0.08);
  assert.ok(e.score >= preTrill + 120);

  e.start({ piece: fate, instrumentId: 'violin', relayPartner: { nickname: '远方乐友', instrumentId: 'cello', mask: 'PPM' } });
  assert.ok(e.sound.events.some(ev => ev.instrument === 'cello'));
  assert.equal(e.sound.events.filter(ev => ev.instrument === 'cello').length, fate.tracks.cello.length - 1);

  e.start({ piece: fate, instrumentId: 'violin', tourCtx: { tourId: 'tour_vienna', stage: 3, total: 3, initialCombo: 15 } });
  assert.equal(e.combo, 15);
  assert.equal(e.sound.events.filter(ev => ev.note).length, 0);
});

test('chord resonance burst, live AP/FC status, pause-R restart and signed meanMs work', t => {
  const e = testEngine(t);
  let restarted = 0;
  e.callbacks.onRestart = () => { restarted++; };
  const piece = PIECES[11];
  const inst = piece.instruments.find(id => piece.tracks[id].some((n, i, tr) => n.beat === tr[i - 1]?.beat));
  e.start({ piece, instrumentId: inst });
  const [a, b] = e.chordBridges[0];
  e.pressLane(a.lane, 'a', a.hitTime + 0.02);
  e.pressLane(b.lane, 'b', b.hitTime + 0.026);
  assert.equal(e.stage.chordBursts.length, 1);
  assert.equal(e.liveStatus.isAP, true);
  assert.equal(e.liveStatus.isFC, true);
  assert.equal(e.liveStatus.liveRank, 'SSS');
  assert.equal(e.run.result(e.notes).timing.meanMs, 23);
  e.pause();
  window.dispatchEvent(Object.assign(new Event('keydown'), { code: 'KeyR' }));
  assert.equal(restarted, 1);
});

test('v2.2 modifiers mirror chords cleanly and preserve hidden flag on result', t => {
  const e = testEngine(t);
  const piece = PIECES[11];
  const inst = piece.instruments.find(id => piece.tracks[id].some((n, i, tr) => n.beat === tr[i - 1]?.beat));
  const origFirst = piece.tracks[inst][0].lane;
  const origSecond = piece.tracks[inst][1].lane;
  let captured = null;
  e.callbacks.onFinish = r => { captured = r; };
  e.start({ piece, instrumentId: inst, modifiers: { mirror: true, hidden: true } });
  assert.equal(e.notes[0].lane, 3 - origFirst);
  assert.equal(e.notes[1].lane, 3 - origSecond);
  assert.equal(e.modifiers.hidden, true);
  e.pressLane(e.notes[0].lane, 'm0', e.notes[0].hitTime);
  e.pressLane(e.notes[1].lane, 'm1', e.notes[1].hitTime);
  assert.equal(e.counts.perfect, 2);
  e._finishSong();
  assert.equal(captured.modifiers.mirror, true);
  assert.equal(captured.modifiers.hidden, true);
  e.start({ piece, instrumentId: inst, demo: true, modifiers: { mirror: true, hidden: true } });
  assert.equal(e.modifiers.mirror, false);
  assert.equal(e.modifiers.hidden, false);
  assert.equal(e.notes[0].lane, origFirst);
});
