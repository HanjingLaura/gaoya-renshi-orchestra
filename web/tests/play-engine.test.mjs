import test from 'node:test';
import assert from 'node:assert/strict';
import { RunScore, rateHead } from '../js/play-score.js';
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

test('OS cancellation before blur preserves a hold, while a second finger can keep it down', t => {
  // The event path only needs DOM targets. It never starts the audio device
  // or the canvas renderer and can run in the built-in Node test runner.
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
