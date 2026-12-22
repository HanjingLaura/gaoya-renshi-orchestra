// ============================================================================
// penguin orchestra — Local 2-Player Simultaneous Co-op Duet Engine
// Twin 4-lane perspective highways on 1280x720 sharing one real-time clock.
// P1: A S D F (left highway, x=338) | P2: J K L ; or Arrows (right, x=942)
// ============================================================================

import { INSTRUMENTS } from './data.js';
import { audio } from './audio.js';

const W = 1280;
const H = 720;
const Y_FAR = 204;
const Y_JUDGE = 588;
const HALF_FAR = 64;
const HALF_JUDGE = 224;
const HW_CX = [338, 942];
const P1_KEYS = { KeyA: 0, KeyS: 1, KeyD: 2, KeyF: 3 };
const P2_KEYS = {
  KeyJ: 0, KeyK: 1, KeyL: 2, Semicolon: 3,
  ArrowLeft: 0, ArrowDown: 1, ArrowUp: 2, ArrowRight: 3,
};
const LABELS = [['A', 'S', 'D', 'F'], ['J', 'K', 'L', ';']];
const COLORS = ['#55deff', '#ff70be'];
const GOLD = '#ffdb76';
const LEAD_IN = 1.0;
const APPROACH = 2.05;
const CURVE = 1.15;
const WIN_PERF = 0.10;
const WIN_GOOD = 0.185;
const WIN_OFF = 0.275;
const FEVER_AT = 16;

export class DuetEngine {
  constructor(canvas, callbacks = {}) {
    this.canvas = canvas;
    this.ctx = canvas.getContext('2d');
    this.callbacks = callbacks;
    this.running = false;
    this.rafId = null;
    this.events = null;
  }

  _noteY(dt) {
    const t = dt / APPROACH;
    if (t < 0) return Y_JUDGE + Math.min(52, -t * 420);
    return Y_FAR + (Y_JUDGE - Y_FAR) * ((1 - t) / (1 + CURVE * t));
  }

  _widthAt(y) {
    return HALF_FAR + (HALF_JUDGE - HALF_FAR) * ((y - Y_FAR) / (Y_JUDGE - Y_FAR));
  }

  _laneX(p, lane, y) {
    return HW_CX[p] + (lane - 1.5) * this._widthAt(y) * 0.5;
  }

  async start(piece, p1Inst, p2Inst) {
    this.stop();
    this.piece = piece;
    this.insts = [p1Inst, p2Inst];
    this.secPerBeat = 60 / Math.max(30, piece.bpm || 100);
    await audio.preloadInstruments([p1Inst, p2Inst, 'ui_fx']);
    audio.ensureContext();
    this.charts = [0, 1].map((p) =>
      (piece.tracks[this.insts[p]] || []).map((n) => ({
        ...n,
        hitTime: LEAD_IN + n.beat * this.secPerBeat,
        endTime: LEAD_IN + (n.beat + n.dur) * this.secPerBeat,
        durSec: n.dur * this.secPerBeat,
        state: 'pending',
        voice: null,
      })),
    );
    const maxEnd = Math.max(
      ...this.charts.flatMap((c) => c.map((n) => n.endTime)),
      4,
    );
    this.songDuration = maxEnd + 1.4;
    this.stats = [0, 1].map(() => ({
      score: 0, perfect: 0, good: 0, off: 0, miss: 0, weighted: 0, judged: 0,
      holds: [null, null, null, null], down: [false, false, false, false], flash: [0, 0, 0, 0],
    }));
    this.teamScore = 0;
    this.teamCombo = 0;
    this.teamMaxCombo = 0;
    this.bursts = [];
    this.songTime = 0;
    this.nextBeat = -1;
    this.running = true;
    this.startPerf = performance.now();
    this._bind();
    this._tick(this.startPerf);
  }

  _bind() {
    this.events = new AbortController();
    const opt = { signal: this.events.signal };
    window.addEventListener('keydown', (e) => {
      if (!this.running || e.repeat) return;
      if (e.code === 'Escape') {
        e.preventDefault();
        this.callbacks.onExit?.();
        return;
      }
      if (e.code in P1_KEYS) {
        e.preventDefault();
        this._press(0, P1_KEYS[e.code]);
      } else if (e.code in P2_KEYS) {
        e.preventDefault();
        this._press(1, P2_KEYS[e.code]);
      }
    }, opt);
    window.addEventListener('keyup', (e) => {
      if (!this.running) return;
      if (e.code in P1_KEYS) this._release(0, P1_KEYS[e.code]);
      else if (e.code in P2_KEYS) this._release(1, P2_KEYS[e.code]);
    }, opt);
    const activePtr = new Map();
    this.canvas.addEventListener('pointerdown', (e) => {
      if (!this.running) return;
      const r = this.canvas.getBoundingClientRect();
      const x = ((e.clientX - r.left) / r.width) * W;
      const y = ((e.clientY - r.top) / r.height) * H;
      const p = x < W / 2 ? 0 : 1;
      const hw = this._widthAt(Math.max(Y_FAR, Math.min(Y_JUDGE + 60, y)));
      const lane = Math.max(0, Math.min(3, Math.floor(((x - HW_CX[p]) * 2) / hw + 2)));
      activePtr.set(e.pointerId, [p, lane]);
      this._press(p, lane);
    }, opt);
    const up = (e) => {
      const hit = activePtr.get(e.pointerId);
      if (!hit) return;
      activePtr.delete(e.pointerId);
      this._release(hit[0], hit[1]);
    };
    window.addEventListener('pointerup', up, opt);
    window.addEventListener('pointercancel', up, opt);
  }

  stop() {
    this.running = false;
    if (this.rafId != null) cancelAnimationFrame(this.rafId);
    this.rafId = null;
    this.events?.abort();
    this.events = null;
  }

  _acc(p) {
    const s = this.stats[p];
    return s.judged === 0 ? 100 : Math.max(0, Math.round((s.weighted * 100) / s.judged));
  }

  _teamAcc() {
    const j = this.stats[0].judged + this.stats[1].judged;
    if (!j) return 100;
    return Math.max(0, Math.round(((this.stats[0].weighted + this.stats[1].weighted) * 100) / j));
  }

  _press(p, lane) {
    const st = this.stats[p];
    st.down[lane] = true;
    st.flash[lane] = 0.85;
    if (st.holds[lane]) return;
    const list = this.charts[p];
    let best = null;
    let dist = WIN_OFF + 1e-4;
    for (const n of list) {
      if (n.state !== 'pending' || n.lane !== lane) continue;
      const d = Math.abs(n.hitTime - this.songTime);
      if (d < dist) { dist = d; best = n; }
    }
    if (!best) return;
    const grade = dist <= WIN_PERF ? 'perfect' : dist <= WIN_GOOD ? 'good' : 'off';
    const dur = best.isHold ? Math.max(0.1, best.endTime - this.songTime) : Math.max(0.1, best.durSec);
    best.voice = audio.playNote(this.insts[p], best, dur, 0.72);
    if (best.isHold) {
      best.state = 'holding';
      st.holds[lane] = best;
    } else {
      best.state = 'done';
    }
    this._score(p, lane, grade, Boolean(best.accent));
  }

  _release(p, lane) {
    const st = this.stats[p];
    st.down[lane] = false;
    const held = st.holds[lane];
    if (!held) return;
    st.holds[lane] = null;
    held.state = 'done';
    const dt = this.songTime - held.endTime;
    if (dt < 0) held.voice?.stop(0.08);
    const pts = Math.abs(dt) <= 0.22 ? 150 : 80;
    st.score += pts;
    this.teamScore += pts;
  }

  _score(p, lane, grade, accent) {
    const st = this.stats[p];
    st.judged++;
    st[grade]++;
    let pts = 0;
    if (grade === 'perfect' || grade === 'good') {
      st.weighted += grade === 'perfect' ? 1 : 0.82;
      this.teamCombo++;
      this.teamMaxCombo = Math.max(this.teamMaxCombo, this.teamCombo);
      pts = (grade === 'perfect' ? 300 : 200) + Math.min(160, this.teamCombo * 10);
      if (accent) pts *= 2;
      if (this.teamCombo >= FEVER_AT) pts = Math.round(pts * 1.5);
      st.flash[lane] = 1;
    } else {
      this.teamCombo = 0;
      if (grade === 'off') { st.weighted += 0.42; pts = 80; }
    }
    st.score += pts;
    this.teamScore += pts;
    this.bursts.push({
      p, lane, age: 0, dur: 0.36,
      col: grade === 'perfect' ? GOLD : grade === 'good' ? '#55deff' : '#ff647f',
      label: grade === 'off' ? 'OFF' : grade.toUpperCase(),
    });
  }

  _tick(now) {
    if (!this.running) return;
    const prev = this.songTime;
    this.songTime = Math.max(0, (now - this.startPerf) / 1000);
    const dt = Math.min(0.05, Math.max(0, this.songTime - prev));
    const phase = (this.songTime - LEAD_IN) / this.secPerBeat;
    const cur = Math.floor(phase);
    if (cur >= this.nextBeat && this.songTime < this.songDuration - 1.4) {
      this.nextBeat = cur + 1;
      if (cur < 2 && audio.sampleBuffers.get('ui_fx:77')) {
        audio._playSampleBuffer(audio.sampleBuffers.get('ui_fx:77'), audio.ctx.currentTime, 0.08, 0.14, { gain: 0.9, reverb: 0.03, attack: 0.002, release: 0.05 }, 1);
      }
    }
    for (let p = 0; p < 2; p++) {
      const st = this.stats[p];
      for (let l = 0; l < 4; l++) st.flash[l] = Math.max(0, st.flash[l] - dt * 3.4);
      for (const n of this.charts[p]) {
        if (n.state === 'pending' && this.songTime > n.hitTime + WIN_OFF) {
          n.state = 'missed';
          this._score(p, n.lane, 'miss', false);
        } else if (n.state === 'holding' && this.songTime > n.endTime + 0.3) {
          this._release(p, n.lane);
        }
      }
    }
    this.bursts = this.bursts.filter((b) => { b.age += dt; return b.age < b.dur; });
    this._draw();
    if (this.songTime >= this.songDuration) {
      this.stop();
      this.callbacks.onFinish?.({
        piece: this.piece,
        p1Inst: this.insts[0],
        p2Inst: this.insts[1],
        teamScore: this.teamScore,
        teamAcc: this._teamAcc(),
        teamMaxCombo: this.teamMaxCombo,
        p1: { score: this.stats[0].score, accuracy: this._acc(0) },
        p2: { score: this.stats[1].score, accuracy: this._acc(1) },
      });
      return;
    }
    this.rafId = requestAnimationFrame((ts) => this._tick(ts));
  }

  _draw() {
    const ctx = this.ctx;
    const bg = ctx.createLinearGradient(0, 0, 0, H);
    bg.addColorStop(0, '#071230');
    bg.addColorStop(1, '#04091e');
    ctx.fillStyle = bg;
    ctx.fillRect(0, 0, W, H);
    const prog = Math.min(1, this.songTime / Math.max(1, this.songDuration));
    ctx.fillStyle = GOLD;
    ctx.fillRect(0, 0, W * prog, 4);
    for (let p = 0; p < 2; p++) this._drawHighway(ctx, p, COLORS[p]);
    // Center Harmony Hub
    const fever = this.teamCombo >= FEVER_AT;
    ctx.fillStyle = '#0a183be8';
    ctx.fillRect(576, 266, 128, 206);
    ctx.strokeStyle = fever ? GOLD : '#6f95d4cc';
    ctx.lineWidth = 1.6;
    ctx.strokeRect(576, 266, 128, 206);
    ctx.textAlign = 'center';
    ctx.fillStyle = fever ? GOLD : '#55deff';
    ctx.font = '700 13px Rajdhani, sans-serif';
    ctx.fillText('TEAM COMBO', 640, 294);
    ctx.fillStyle = '#fff9e4';
    ctx.font = '700 50px Rajdhani, sans-serif';
    ctx.fillText(String(this.teamCombo), 640, 348);
    ctx.fillStyle = fever ? GOLD : '#c4d5f4';
    ctx.font = '700 12px "LXGW WenKai", sans-serif';
    ctx.fillText(fever ? 'HARMONY ×1.5' : `协同 ${Math.min(this.teamCombo, FEVER_AT)}/${FEVER_AT}`, 640, 386);
    ctx.fillStyle = '#fffaf0';
    ctx.font = '700 16px Rajdhani, sans-serif';
    ctx.fillText(String(this.teamScore).padStart(6, '0'), 640, 422);
    ctx.fillStyle = '#8af2ff';
    ctx.fillText(`准度 ${this._teamAcc()}%`, 640, 450);

    for (const b of this.bursts) {
      const k = b.age / b.dur;
      const x = this._laneX(b.p, b.lane, Y_JUDGE);
      ctx.save();
      ctx.globalAlpha = 1 - k;
      ctx.fillStyle = b.col;
      ctx.beginPath();
      ctx.ellipse(x, Y_JUDGE, 38 + k * 28, 14 + k * 10, 0, 0, Math.PI * 2);
      ctx.fill();
      ctx.font = '700 18px Rajdhani, sans-serif';
      ctx.fillText(b.label, x, Y_JUDGE - 48 - k * 22);
      ctx.restore();
    }
  }

  _drawHighway(ctx, p, col) {
    const cx = HW_CX[p];
    const st = this.stats[p];
    const inst = INSTRUMENTS[this.insts[p]] || INSTRUMENTS.flute;
    ctx.fillStyle = '#081433e0';
    ctx.beginPath();
    ctx.moveTo(cx - HALF_FAR, Y_FAR);
    ctx.lineTo(cx + HALF_FAR, Y_FAR);
    ctx.lineTo(cx + HALF_JUDGE, Y_JUDGE + 22);
    ctx.lineTo(cx - HALF_JUDGE, Y_JUDGE + 22);
    ctx.closePath();
    ctx.fill();
    for (let i = 0; i <= 4; i++) {
      const fx = cx + (i - 2) * HALF_FAR * 0.5;
      const jx = cx + (i - 2) * HALF_JUDGE * 0.5;
      ctx.strokeStyle = i === 0 || i === 4 ? col : `${col}55`;
      ctx.lineWidth = i === 0 || i === 4 ? 2.4 : 1.1;
      ctx.beginPath();
      ctx.moveTo(fx, Y_FAR);
      ctx.lineTo(jx, Y_JUDGE + 22);
      ctx.stroke();
    }
    ctx.strokeStyle = '#fff9e4';
    ctx.lineWidth = 3;
    ctx.beginPath();
    ctx.moveTo(cx - HALF_JUDGE - 10, Y_JUDGE);
    ctx.lineTo(cx + HALF_JUDGE + 10, Y_JUDGE);
    ctx.stroke();
    ctx.textAlign = 'center';
    ctx.fillStyle = col;
    ctx.font = '700 18px "LXGW WenKai", sans-serif';
    ctx.fillText(`P${p + 1} · ${inst.name}`, cx, 130);
    ctx.fillStyle = '#fff9e4';
    ctx.font = '700 17px Rajdhani, sans-serif';
    ctx.fillText(`${String(st.score).padStart(5, '0')} · ${this._acc(p)}%`, cx, 158);
    for (let l = 0; l < 4; l++) {
      const lx = this._laneX(p, l, Y_JUDGE);
      const act = Math.max(st.flash[l], st.down[l] ? 0.6 : 0);
      ctx.strokeStyle = act > 0.2 ? '#fff9e4' : col;
      ctx.lineWidth = 2.4;
      ctx.beginPath();
      ctx.ellipse(lx, Y_JUDGE, 32, 13, 0, 0, Math.PI * 2);
      ctx.stroke();
      ctx.fillStyle = act > 0.35 ? GOLD : '#fff9e4';
      ctx.font = '700 22px Rajdhani, sans-serif';
      ctx.fillText(LABELS[p][l], lx, 646);
    }
    for (const n of this.charts[p]) {
      const held = n.state === 'holding';
      if (n.state !== 'pending' && !held) continue;
      const dt = held ? 0 : n.hitTime - this.songTime;
      if (dt > APPROACH) continue;
      const y = this._noteY(dt);
      const x = this._laneX(p, n.lane, y);
      const sc = this._widthAt(y) / HALF_JUDGE;
      if (n.isHold) {
        const ty = this._noteY(Math.min(APPROACH, Math.max(0, n.endTime - this.songTime)));
        const tx = this._laneX(p, n.lane, ty);
        ctx.strokeStyle = `${GOLD}bb`;
        ctx.lineWidth = Math.max(4, 18 * sc);
        ctx.beginPath();
        ctx.moveTo(x, y);
        ctx.lineTo(tx, ty);
        ctx.stroke();
      }
      ctx.fillStyle = n.accent ? GOLD : n.special === 'trill' ? '#62ffd4' : col;
      ctx.beginPath();
      ctx.ellipse(x, y, Math.max(10, 42 * sc), Math.max(5, 11 * sc), 0, 0, Math.PI * 2);
      ctx.fill();
      ctx.strokeStyle = '#fffef4';
      ctx.lineWidth = 1.6;
      ctx.stroke();
    }
  }
}
