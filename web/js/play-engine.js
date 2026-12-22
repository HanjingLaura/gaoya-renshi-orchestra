import { DEFAULT_SETTINGS, getAuraById, getHitFxById, getThemeById } from './data.js';
import { APPROACH, clamp, hitLane } from './play-geometry.js';
import { MODE_WINDOWS, RunScore, TAIL_LATE, rateHead } from './play-score.js';
import { PlaySound } from './play-sound.js';
import { PlayStage } from './play-stage.js';
export { getVenueImage } from './play-stage.js';

const LEAD_IN_SEC = 0.9;
const RESUME_MS = 1200;
const KEY_TO_LANE = {
  KeyD: 0, Digit1: 0, KeyA: 0, ArrowLeft: 0,
  KeyF: 1, Digit2: 1, KeyS: 1, ArrowDown: 1,
  KeyJ: 2, Digit3: 2, ArrowUp: 2,
  KeyK: 3, Digit4: 3, ArrowRight: 3, Semicolon: 3, KeyL: 3,
};

export class PlayEngine {
  constructor(canvas, callbacks = {}) {
    this.canvas = canvas;
    this.callbacks = callbacks;
    this.running = false;
    this.paused = false;
    this.settings = { ...DEFAULT_SETTINGS };
    this.windows = MODE_WINDOWS.normal;
    this.stage = new PlayStage(canvas);
    this.sound = new PlaySound();
    this.run = new RunScore();
    this.activeHolds = Array(4).fill(null);
    this.laneActiveInputs = Array.from({ length: 4 }, () => new Set());
    this.lanePressed = Array(4).fill(false);
    this.pointers = new Map();
    this._bindEvents();
  }

  get approach() {
    return APPROACH / (this.settings.scrollSpeed * (this.playMode === 'master' ? 1.15 : 1));
  }

  get score() { return this.run.score; }
  get combo() { return this.run.combo; }
  get maxCombo() { return this.run.maxCombo; }
  get counts() { return this.run.counts; }

  _bindEvents() {
    this.events = new AbortController();
    const options = { signal: this.events.signal };
    window.addEventListener('keydown', e => {
      if (!this.running || this.previewMode || e.repeat || e.altKey || e.ctrlKey || e.metaKey) return;
      if (e.code === 'Escape' || e.code === 'KeyP') {
        e.preventDefault();
        if (this.paused) {
          this.resume();
          this.callbacks.onResume?.();
        } else {
          this.pause();
          this.callbacks.onPause?.();
        }
        return;
      }
      if (this.paused && e.code === 'KeyR') {
        e.preventDefault();
        this.callbacks.onRestart?.();
        return;
      }
      const lane = KEY_TO_LANE[e.code];
      if (this.paused || this.demo || lane === undefined) return;
      e.preventDefault();
      this.pressLane(lane, 'k:' + e.code, this._inputTime(e));
    }, options);
    window.addEventListener('keyup', e => {
      const lane = KEY_TO_LANE[e.code];
      if (!this.running || this.paused || this.previewMode || this.demo || lane === undefined) return;
      e.preventDefault();
      this.releaseLane(lane, 'k:' + e.code, this._inputTime(e));
    }, options);
    this.canvas.addEventListener('pointerdown', e => {
      if (!this.running || this.paused || this.previewMode || this.demo || e.button !== 0) return;
      const lane = this._hitTestLane(e.clientX, e.clientY);
      if (lane === -1) return;
      e.preventDefault();
      this.pointers.set(e.pointerId, lane);
      this.pressLane(lane, 'p:' + e.pointerId, this._inputTime(e));
    }, options);
    this.canvas.addEventListener('pointermove', e => {
      if (!this.running || this.paused || this.previewMode || this.demo || !this.pointers.has(e.pointerId)) return;
      const lane = this._hitTestLane(e.clientX, e.clientY);
      if (lane >= 0) this._checkGlissSweep(lane, this._inputTime(e));
    }, options);
    const focusLost = () => {
      if (!this.running || this.paused || this.previewMode) return;
      this.pause();
      this.callbacks.onPause?.();
    };
    const lift = e => {
      const lane = this.pointers.get(e.pointerId);
      if (lane === undefined) return;
      // OS gestures, orientation changes and tab switches may send a cancel
      // before blur. Only a real pointerup should judge the last hold finger.
      if (e.type === 'pointercancel' && this.activeHolds[lane] && this.laneActiveInputs[lane].size === 1) {
        focusLost();
        return;
      }
      this.pointers.delete(e.pointerId);
      this.releaseLane(lane, 'p:' + e.pointerId, this._inputTime(e));
    };
    window.addEventListener('pointerup', lift, options);
    window.addEventListener('pointercancel', lift, options);
    window.addEventListener('blur', focusLost, options);
    window.addEventListener('pagehide', focusLost, options);
    document.addEventListener('freeze', focusLost, options);
    document.addEventListener('visibilitychange', () => {
      if (document.hidden) focusLost();
    }, options);
  }

  _hitTestLane(x, y) {
    return hitLane(this.canvas, x, y);
  }

  _clearInputs() {
    this.pointers.clear();
    for (const inputs of this.laneActiveInputs) inputs.clear();
    this.lanePressed.fill(false);
  }

  setSettings(settings) {
    const next = { ...this.settings, ...settings };
    next.audioOffsetMs = clamp(Number(next.audioOffsetMs) || 0, -120, 120);
    next.scrollSpeed = clamp(Number(next.scrollSpeed) || 1, 0.75, 1.6);
    this.settings = next;
  }

  _clockAt(ms) {
    return Math.max(0, (ms - this.startPerfMs) / 1000);
  }

  _inputTime(event) {
    // Browser event timestamps and requestAnimationFrame share a time origin.
    // Sampling input directly keeps judgments independent of the display FPS.
    const now = performance.now();
    const ms = event.timeStamp > now - 500 && event.timeStamp <= now + 1 ? event.timeStamp : now;
    return this.resumeLeft ? this.songTime : this._clockAt(ms);
  }

  _judgeTime(time = this.songTime) {
    return time - this.settings.audioOffsetMs / 1000;
  }

  start({ piece, instrumentId, theme, aura, hitFx, skinId, backId, podiumId,
    playMode = 'normal', settings, demo = false, modifiers = {}, relayPartner = null, tourCtx = null }) {
    this.stop();
    this.piece = piece;
    this.instrumentId = instrumentId;
    this.theme = getThemeById(theme?.id || theme);
    this.aura = getAuraById(aura?.id || aura);
    this.hitFx = getHitFxById(hitFx?.id || hitFx);
    this.setSettings(settings);
    this.skinId = skinId;
    this.backId = backId;
    this.podiumId = podiumId;
    this.playMode = playMode;
    this.relayPartner = demo ? null : (relayPartner || null);
    this.tourCtx = tourCtx || null;
    this.modifiers = {
      mirror: Boolean(modifiers?.mirror && !demo),
      hidden: Boolean(modifiers?.hidden && !demo),
    };
    this.windows = MODE_WINDOWS[playMode];
    const tempoScale = playMode === 'practice' ? 0.75 : 1;
    this.secPerBeat = 60 / piece.bpm / tempoScale;
    this.notes = (piece.tracks[instrumentId] || []).map(note => ({
      ...note,
      lane: this.modifiers.mirror ? 3 - note.lane : note.lane,
      glissTo: note.special === 'gliss'
        ? (this.modifiers.mirror ? 3 - note.glissTo : note.glissTo)
        : undefined,
      trillDone: 0,
      hitTime: LEAD_IN_SEC + note.beat * this.secPerBeat,
      endTime: LEAD_IN_SEC + (note.beat + note.dur) * this.secPerBeat,
      durSec: note.dur * this.secPerBeat,
      state: 'pending',
      voiceHandle: null,
    }));
    this.activeTrills = [];
    this.activeGliss = [];
    this.glissArps = [];
    this.trillBonusTotal = 0;
    this.glissBonusTotal = 0;
    this.chordBridges = [];
    // Tracks are in beat order. Keep pair references on the run copies only.
    for (let i = 1; i < this.notes.length; i++) {
      const a = this.notes[i - 1];
      const b = this.notes[i];
      if (a.lane !== b.lane && Math.abs(a.hitTime - b.hitTime) < 0.001) {
        a.chordPair = b;
        b.chordPair = a;
        this.chordBridges.push([a, b]);
      }
    }
    this.firstTime = this.notes[0]?.hitTime ?? LEAD_IN_SEC + 2 * this.secPerBeat;
    const last = this.notes.reduce((a, n) => Math.max(a, n.endTime), 0);
    this.songDuration = last + 1.4;
    this.songTime = 0;
    this.run = new RunScore();
    if (this.tourCtx?.initialCombo) {
      this.run.combo = Number(this.tourCtx.initialCombo) || 0;
      this.run.maxCombo = this.run.combo;
    }
    this.running = true;
    this.paused = false;
    this.previewMode = false;
    this.demo = Boolean(demo);
    this.demoCursor = 0;
    // Release first on shared beats, including same-lane rearticulations.
    this.demoEvents = !this.demo ? [] : this.notes.flatMap(note => [
      { note, down: true, time: note.hitTime },
      { note, down: false, time: note.isHold ? note.endTime : note.hitTime + Math.min(0.105, note.durSec / 2) },
    ]).sort((a, b) => a.time - b.time || Number(a.down) - Number(b.down));
    this.resumeLeft = 0;
    this.stage.start(this);
    this.sound.prepare(piece, instrumentId, this.firstTime, LEAD_IN_SEC, this.demo, tempoScale, this.relayPartner);
    this._notifyHUD();
    this.startPerfMs = performance.now();
    this._requestFrame();
  }

  _requestFrame() {
    this.rafId = requestAnimationFrame(ts => {
      this.rafId = null;
      if (!this.running || this.paused) return;
      if (this.resumeLeft > 0) {
        this.resumeLeft = Math.max(0, (this.resumeAt - ts) / 1000);
        if (!this.resumeLeft) this._rejoin();
      }
      if (!this.resumeLeft) {
        this.songTime = this._clockAt(ts);
        this.sound.pump(this.songTime);
        this._advanceDue(this._judgeTime(), this.songTime);
        this.callbacks.onProgress?.(clamp(this.songTime / this.songDuration));
        if (this.songTime >= this.songDuration) {
          this._finishSong();
          return;
        }
      }
      this.stage.draw(this);
      if (this.running && !this.paused) this._requestFrame();
    });
  }

  _cancelFrame() {
    if (this.rafId != null) cancelAnimationFrame(this.rafId);
    this.rafId = null;
  }

  stop() {
    this.running = false;
    this.paused = false;
    this._cancelFrame();
    this.sound.stop();
    this.activeHolds.fill(null);
    this._clearInputs();
  }

  destroy() {
    this.stop();
    this.events.abort();
    this.stage.destroy();
  }

  pause() {
    if (!this.running || this.paused || this.previewMode) return;
    this.paused = true;
    this._cancelFrame();
    this.sound.stop();
    this._clearInputs();
  }

  resume() {
    if (!this.running || !this.paused || this.previewMode) return;
    this.paused = false;
    this.resumeLeft = RESUME_MS / 1000;
    this.resumeAt = performance.now() + RESUME_MS;
    this.startPerfMs = this.resumeAt - this.songTime * 1000;
    this._requestFrame();
  }

  _rejoin() {
    this.sound.resume(this.songTime);
    if (this.demo) {
      for (const held of this.activeHolds) if (held) this.lanePressed[held.lane] = true;
      return;
    }
    for (const held of this.activeHolds) {
      if (!held) continue;
      const remaining = held.endTime - this._judgeTime();
      if (this.lanePressed[held.lane]) {
        if (remaining > 0) held.voiceHandle = this.sound.lead(held, remaining);
      } else {
        // A focus change cannot turn an unattended tail into a perfect release.
        this._tail(held, this.songTime, true);
      }
    }
  }

  pressLane(lane, inputId = 'default', time = this.songTime) {
    if (!this.running || this.paused || this.previewMode || this.demo || !this.laneActiveInputs[lane]) return;
    if (this.resumeLeft && !this.activeHolds[lane]) return;
    const inputs = this.laneActiveInputs[lane];
    const isDown = inputs.size > 0;
    inputs.add(inputId);
    if (isDown) return;
    this.lanePressed[lane] = true;
    if (this.resumeLeft) return;

    const judgeTime = this._judgeTime(time);
    this._advanceDue(judgeTime, time);
    this._checkGlissSweep(lane, time);
    let best = null;
    let distance = Infinity;
    for (const n of this.notes) {
      if (n.lane !== lane || n.state !== 'pending') continue;
      const abs = Math.abs(n.hitTime - judgeTime);
      if (abs < distance && rateHead(abs, this.windows)) {
        best = n;
        distance = abs;
      }
    }
    if (!best) {
      const tr = this.activeTrills?.find(item => item.lane === lane && judgeTime <= item.endTime + 0.08);
      if (tr) {
        tr.hitsDone++;
        tr.note.trillDone = tr.hitsDone;
        const pts = (!this.demo && !tr.bonusAwarded && tr.hitsDone >= tr.targetHits) ? 270 : (!this.demo ? 120 : 0);
        if (!tr.bonusAwarded && tr.hitsDone >= tr.targetHits) tr.bonusAwarded = true;
        this.run.score += pts;
        this.trillBonusTotal += pts;
        if (!this.previewMode && !this.demo) {
          this.sound.lead({ ...tr.note, freq: (tr.note.freq || 440) * (tr.hitsDone % 2 === 0 ? Math.pow(2, 2 / 12) : 1) }, 0.14);
        }
        this._notifyHUD();
        this.stage.hit({
          rating: 'perfect', time, points: pts, delta: 0, ignite: false, tail: false,
          accent: true, fever: this.run.fever, lane, hold: false, combo: this.combo,
          customLabel: tr.bonusAwarded ? 'TRILL ★' : 'TRILL +120',
        });
        return;
      }
      this.stage.press(lane, time);
      return;
    }
    const delta = judgeTime - best.hitTime;
    this._head(best, rateHead(delta, this.windows), time);
  }

  _checkGlissSweep(lane, time) {
    if (!this.activeGliss?.length) return false;
    const judgeTime = this._judgeTime(time);
    for (let i = this.activeGliss.length - 1; i >= 0; i--) {
      const g = this.activeGliss[i];
      if (!g.done && g.glissTo === lane && judgeTime <= g.endTime + 0.16) {
        g.done = true;
        const pts = this.demo ? 0 : 180;
        this.run.score += pts;
        this.glissBonusTotal += pts;
        this.stage.chordBurst?.(g.fromLane, lane, time, true);
        this.stage.hit({
          rating: 'perfect', time, points: pts, delta: 0, ignite: false, tail: false,
          accent: true, fever: this.run.fever, lane, hold: false, combo: this.combo,
          customLabel: 'GLISS ★',
        });
        this._notifyHUD();
        this.activeGliss.splice(i, 1);
        return true;
      }
    }
    return false;
  }

  releaseLane(lane, inputId = 'default', time = this.songTime) {
    const inputs = this.laneActiveInputs[lane];
    if (!inputs?.delete(inputId) || inputs.size) return;
    this.lanePressed[lane] = false;
    const held = this.activeHolds[lane];
    if (held && !this.resumeLeft) this._tail(held, time);
  }

  _advanceDue(judgeTime, time) {
    if (this.demo) {
      while (this.demoEvents[this.demoCursor]?.time <= judgeTime) {
        const event = this.demoEvents[this.demoCursor++];
        const at = event.time + this.settings.audioOffsetMs / 1000;
        this.lanePressed[event.note.lane] = event.down;
        if (event.down) this._head(event.note, 'perfect', at);
        else if (event.note.isHold) this._tail(event.note, at);
      }
      return;
    }
    for (const held of this.activeHolds) {
      if (held && judgeTime - held.endTime > TAIL_LATE + 1e-7) this._tail(held, time);
    }
    for (let i = (this.glissArps?.length || 0) - 1; i >= 0; i--) {
      const a = this.glissArps[i];
      if (judgeTime >= a.time) {
        this.sound.lead({ ...a.note, freq: a.freq }, 0.15);
        this.glissArps.splice(i, 1);
      }
    }
    if (this.activeTrills?.length) {
      this.activeTrills = this.activeTrills.filter(tr => judgeTime <= tr.endTime + 0.08);
    }
    if (this.activeGliss?.length) {
      this.activeGliss = this.activeGliss.filter(g => judgeTime <= g.endTime + 0.16);
    }
    for (const note of this.notes) {
      if (note.state === 'pending' && judgeTime - note.hitTime > this.windows.off + 1e-7) {
        this._head(note, 'miss', time);
      }
    }
  }

  _head(note, rating, time) {
    const delta = this._judgeTime(time) - note.hitTime;
    const charged = this.run.fever;
    const points = this.run.head(rating, delta, note.id, note.accent);
    const ignite = !charged && this.run.fever;
    if (rating === 'miss') {
      note.state = 'missed';
    } else {
      note.state = note.isHold ? 'holding' : 'hit';
      if (!this.previewMode && !this.demo) {
        note.voiceHandle = this.sound.lead(note, note.isHold ? note.durSec - delta : note.durSec);
      }
      if (note.isHold) this.activeHolds[note.lane] = note;
      if (note.special === 'trill') {
        note.trillDone = 1;
        this.activeTrills?.push({
          note, lane: note.lane, endTime: note.endTime, hitsDone: 1,
          targetHits: note.trillHits || 3, bonusAwarded: false,
        });
      } else if (note.special === 'gliss') {
        const dir = note.glissTo >= note.lane ? 2 : -2;
        if (!this.previewMode && !this.demo) {
          for (let k = 1; k <= 3; k++) {
            this.glissArps?.push({
              time: note.hitTime + k * 0.048,
              note,
              freq: (note.freq || 440) * Math.pow(2, (dir * k) / 12),
            });
          }
        }
        this.activeGliss?.push({
          note, fromLane: note.lane, glissTo: note.glissTo, endTime: note.endTime, done: false,
        });
      }
      if ((rating === 'perfect' || rating === 'good') && note.chordPair &&
          (note.chordPair.state === 'hit' || note.chordPair.state === 'holding')) {
        this.stage.chordBurst?.(note.lane, note.chordPair.lane, time, Boolean(note.accent || note.chordPair.accent));
      }
    }
    this._feedback(note, { rating, time, points, delta, ignite, tail: false });
  }

  _tail(held, time, interrupted = false) {
    this.activeHolds[held.lane] = null;
    held.state = 'hit';
    const delta = this._judgeTime(time) - held.endTime;
    const { rating, points } = this.run.tail(delta, held.durSec, interrupted);
    if (delta < 0) held.voiceHandle?.stop(rating === 'break' ? 0.055 : 0.115);
    held.voiceHandle = null;
    this._feedback(held, { rating, time, points, delta, ignite: false, tail: true });
  }

  _feedback(note, event) {
    if (!this.previewMode) {
      this.sound.strike(note, event.rating, event.ignite, event.tail);
      this._notifyHUD();
    }
    const accent = note.accent && !event.tail && (event.rating === 'perfect' || event.rating === 'good');
    this.stage.hit({
      ...event, accent, fever: this.run.fever, lane: note.lane, hold: note.isHold, combo: this.combo,
      chordBeat: !event.tail && note.chordPair ? note.hitTime : null,
    });
  }

  get liveStatus() {
    const { perfect, good, off, miss } = this.run.counts;
    const total = perfect + good + off + miss;
    const isFC = off === 0 && miss === 0 && this.run.brokenHolds === 0;
    const isAP = isFC && good === 0 && this.run.perfectTails === this.notes.filter(n => n.isHold && n.state === 'hit').length;
    let liveRank = 'D';
    if (total > 0 && isAP) liveRank = 'SSS';
    else {
      const acc = this.run.accuracy;
      liveRank = acc >= 95 ? 'SS' : acc >= 90 ? 'S' : acc >= 80 ? 'A' : acc >= 75 ? 'B' : acc >= 60 ? 'C' : 'D';
    }
    return { isAP, isFC, liveRank, total };
  }

  _notifyHUD() {
    const status = this.liveStatus;
    this.callbacks.onHudUpdate?.({
      score: this.score,
      combo: this.combo,
      accuracy: this.run.accuracy,
      ...status,
    });
  }

  _finishSong() {
    if (!this.running) return;
    this.stop();
    this.callbacks.onFinish?.({
      piece: this.piece,
      instrumentId: this.instrumentId,
      demo: this.demo,
      playMode: this.playMode,
      modifiers: { ...this.modifiers },
      relayPartner: this.relayPartner,
      tourCtx: this.tourCtx,
      trillBonus: this.trillBonusTotal || 0,
      glissBonus: this.glissBonusTotal || 0,
      ...this.run.result(this.notes),
    });
  }

  // The app only exposes this interface through its existing ?qa harness.
  // Replay real judgments through the same score and visual code as live play.
  seekForPreview(targetTimeSec, options = {}) {
    if (!this.running) return;
    this._cancelFrame();
    this.sound.stop();
    this._clearInputs();
    this.activeHolds.fill(null);
    this.previewMode = true;
    this.paused = options.freeze !== false;
    this.resumeLeft = 0;
    this.songTime = clamp(targetTimeSec, 0, this.songDuration);
    this.run = new RunScore();
    this.stage.reset();
    for (const n of this.notes) {
      n.state = 'pending';
      n.voiceHandle = null;
    }
    const now = this._judgeTime();
    const offset = this.songTime - now;
    const trigger = options.triggerMiss || options.triggerHit;
    const closest = trigger && this.notes.reduce((best, n) =>
      !best || Math.abs(n.hitTime - now) < Math.abs(best.hitTime - now) ? n : best, null);
    for (const n of this.notes) {
      if (n !== closest && n.hitTime > now) break;
      const when = n === closest ? this.songTime - 0.1 : n.hitTime + offset;
      this._head(n, n === closest && options.triggerMiss ? 'miss' : 'perfect', when);
      if (n.state === 'holding') {
        if (n.endTime <= now) this._tail(n, n.endTime + offset);
        else this.lanePressed[n.lane] = true;
      }
    }
    this._notifyHUD();
    this.stage.draw(this);
  }

  autoCompleteForTest() {
    if (!this.running) return;
    this.seekForPreview(this.songDuration);
    this._finishSong();
  }
}
