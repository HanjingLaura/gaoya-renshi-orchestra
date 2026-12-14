// ============================================================================
// penguin orchestra — 3D Perspective Sheet-Music Play Engine
// Visually matched to refs/play-approved.jpg
// - Single-part chart & audio only (zero backing track)
// - Pixel-calibrated worn costumes on all 10 instrument penguins
// - Distinct eighth / quarter / half notes with solid gold contrast & clear borders
// - Rich hit & hold feedback on the gold judgment line
// - Zero D/F/J/K keyboard letters or rhythm-game HUD clutter
// ============================================================================

import { INSTRUMENTS, PENGUIN_ANCHORS, getPenguinSprite } from './data.js';
import { audio } from './audio.js';

const W = 1280;
const H = 720;

// Exact perspective floor geometry measured from refs/play-approved.jpg
const Y_FAR = 376;
const Y_NEAR = 616;
const X_FAR_L = 338;
const X_FAR_R = 942;
const X_NEAR_L = 132;
const X_NEAR_R = 1148;
const Z_FAR = 2.65;
const Z_NEAR = 1.0;

const LANE_GAP_U = 0.026;
const LANE_W_U = (1 - 3 * LANE_GAP_U) / 4;

// Shared sculptural golden-note geometry calibrated 1:1 against refs/play-approved.jpg:
// plump tilted oval head, sturdy sculpted stem with smooth 3D bronze-gold side shading, and fuller open sweeping flag
// shared consistently between short notes and perspective-lengthened long notes (never crowding the lanes).
const NOTE_HEAD_RX = 23.2;
const NOTE_HEAD_RY = 17.0;
const NOTE_HEAD_ROT = -0.46;
const NOTE_STEM_W = 11.4;
const NOTE_STEM_ATTACH_RATIO = 0.74;

const APPROACH_SEC = 2.15; // travel time from far edge to judgment line
const WINDOWS = {
  perfect: 0.095,
  good: 0.175,
  off: 0.265,
};

// Silent keyboard bindings for desktop players (no on-stage letters drawn)
const KEY_TO_LANE = {
  KeyD: 0, Digit1: 0, KeyA: 0, ArrowLeft: 0,
  KeyF: 1, Digit2: 1, KeyS: 1, ArrowDown: 1,
  KeyJ: 2, Digit3: 2, KeyK: 3, Digit4: 3,
  ArrowUp: 2, ArrowRight: 3, Semicolon: 3, KeyL: 3,
};

function depthToP(t) {
  const clamped = Math.max(-0.08, Math.min(1.16, t));
  const z = Z_FAR + (Z_NEAR - Z_FAR) * clamped;
  const invFar = 1 / Z_FAR;
  const invNear = 1 / Z_NEAR;
  return (1 / z - invFar) / (invNear - invFar);
}

function projectPoint(u, t) {
  const p = depthToP(t);
  const y = Y_FAR + (Y_NEAR - Y_FAR) * p;
  const xL = X_FAR_L + (X_NEAR_L - X_FAR_L) * p;
  const xR = X_FAR_R + (X_NEAR_R - X_FAR_R) * p;
  const x = xL + (xR - xL) * u;
  const scale = 0.48 + 0.52 * p;
  return { x, y, p, scale };
}

function laneBoundsU(lane) {
  const u0 = lane * (LANE_W_U + LANE_GAP_U);
  return { u0, u1: u0 + LANE_W_U, uMid: u0 + LANE_W_U * 0.5 };
}

const imgCache = new Map();
function loadImage(src) {
  if (imgCache.has(src)) return imgCache.get(src);
  const img = new Image();
  img.src = src;
  imgCache.set(src, img);
  return img;
}

export class PlayEngine {
  constructor(canvas, callbacks) {
    this.canvas = canvas;
    this.ctx = canvas.getContext('2d');
    this.callbacks = callbacks || {};

    this.running = false;
    this.paused = false;
    this.rafId = null;

    this.piece = null;
    this.instrumentId = 'flute';
    this.equipped = {};

    this.notes = [];
    this.songTime = 0;
    this.songDuration = 20;
    this.lastFrameTs = 0;

    // Input & animation state
    this.lanePressed = [false, false, false, false];
    this.laneGlow = [0, 0, 0, 0];
    this.laneHitFlash = [0, 0, 0, 0];
    this.laneMissFlash = [0, 0, 0, 0];
    this.activeHolds = [null, null, null, null];
    this.ripples = [];
    this.particles = [];
    this.judgments = [];
    this.missedNotes = [];
    this.hitNotes = [];

    this.penguinPulse = 0;
    this.penguinSwayPhase = 0;
    this.penguinGlow = 0;
    this.penguinLeanTarget = 0;
    this.penguinLean = 0;
    this.penguinMiss = 0;
    this.penguinMissDir = 1;
    this.hitBursts = [];

    // Stats
    this.score = 0;
    this.combo = 0;
    this.comboPulse = 0;
    this.maxCombo = 0;
    this.counts = { perfect: 0, good: 0, off: 0, miss: 0 };

    // Preload background & costumes
    this.hallImg = loadImage('assets/scene/hall-play.jpg');
    this.costumeImgs = {
      bowtie: loadImage('assets/costumes/bowtie.png'),
      scarf: loadImage('assets/costumes/scarf.png'),
      monocle: loadImage('assets/costumes/monocle.png'),
      baton: loadImage('assets/costumes/baton.png'),
      hat: loadImage('assets/costumes/hat.png'),
    };
    this.penguinImg = null;

    this.laneStaffDecor = this._generateStaffDecor();
    this.parchmentPatternCanvas = this._createParchmentTexture();
    this._bindEvents();
  }

  _createParchmentTexture() {
    const c = document.createElement('canvas');
    c.width = 256;
    c.height = 256;
    const tctx = c.getContext('2d');
    tctx.clearRect(0, 0, 256, 256);

    // Subtle organic antique laid-paper horizontal grain & warm sepia parchment mottling
    let seed = 1337;
    const rand = () => {
      seed = (seed * 16807) % 2147483647;
      return (seed - 1) / 2147483646;
    };

    for (let i = 0; i < 42; i++) {
      const x = rand() * 256;
      const y = rand() * 256;
      const r = 18 + rand() * 44;
      const warm = rand() > 0.42;
      const g = tctx.createRadialGradient(x, y, 2, x, y, r);
      g.addColorStop(0, warm ? 'rgba(110, 48, 12, 0.058)' : 'rgba(255, 206, 134, 0.062)');
      g.addColorStop(1, 'rgba(110, 48, 12, 0)');
      tctx.fillStyle = g;
      tctx.beginPath();
      tctx.arc(x, y, r, 0, Math.PI * 2);
      tctx.fill();
    }

    // Fine horizontal laid-paper tooth lines
    for (let y = 0; y < 256; y += 3) {
      tctx.fillStyle = y % 6 === 0 ? 'rgba(84, 38, 10, 0.048)' : 'rgba(255, 218, 148, 0.036)';
      tctx.fillRect(0, y, 256, 1);
    }

    // Delicate aged paper foxing flecks
    for (let i = 0; i < 240; i++) {
      const x = rand() * 256;
      const y = rand() * 256;
      const w = 1 + rand() * 2.2;
      const h = 0.8 + rand() * 1.4;
      tctx.fillStyle = rand() > 0.3 ? 'rgba(72, 30, 8, 0.068)' : 'rgba(148, 76, 24, 0.055)';
      tctx.fillRect(x, y, w, h);
    }
    return c;
  }

  _generateStaffDecor() {
    const lanes = [];
    for (let l = 0; l < 4; l++) {
      const rows = [];
      for (let r = 0; r < 10; r++) {
        const marks = [];
        for (let m = 0; m < 10; m++) {
          const seed = (l + 1) * 73 + (r + 1) * 31 + (m + 1) * 19;
          marks.push({
            uFrac: 0.14 + m * 0.083 + ((seed % 7) - 3) * 0.004,
            lineIdx: seed % 5,
            isBar: m === 4 || m === 9,
            beamed: !((m === 4 || m === 9)) && (seed % 3 === 0) && m < 8 && m !== 3,
          });
        }
        rows.push(marks);
      }
      lanes.push(rows);
    }
    return lanes;
  }

  _bindEvents() {
    this._onKeyDown = (e) => {
      if (!this.running || this.paused) return;
      if (e.code === 'Escape') {
        e.preventDefault();
        if (this.callbacks.onExit) this.callbacks.onExit();
        return;
      }
      if (e.repeat) return;
      const lane = KEY_TO_LANE[e.code];
      if (lane !== undefined) {
        e.preventDefault();
        this.pressLane(lane);
      }
    };
    this._onKeyUp = (e) => {
      if (!this.running) return;
      const lane = KEY_TO_LANE[e.code];
      if (lane !== undefined) {
        e.preventDefault();
        this.releaseLane(lane);
      }
    };
    this._pointerLaneMap = new Map();
    this._onPointerDown = (e) => {
      if (!this.running || this.paused) return;
      const lane = this._hitTestLane(e.clientX, e.clientY);
      if (lane !== -1) {
        e.preventDefault();
        this._pointerLaneMap.set(e.pointerId, lane);
        this.pressLane(lane);
      }
    };
    this._onPointerUp = (e) => {
      const lane = this._pointerLaneMap.get(e.pointerId);
      if (lane !== undefined) {
        this._pointerLaneMap.delete(e.pointerId);
        this.releaseLane(lane);
      }
    };

    window.addEventListener('keydown', this._onKeyDown);
    window.addEventListener('keyup', this._onKeyUp);
    this.canvas.addEventListener('pointerdown', this._onPointerDown);
    window.addEventListener('pointerup', this._onPointerUp);
    window.addEventListener('pointercancel', this._onPointerUp);
  }

  _hitTestLane(clientX, clientY) {
    const rect = this.canvas.getBoundingClientRect();
    const cx = ((clientX - rect.left) / rect.width) * W;
    const cy = ((clientY - rect.top) / rect.height) * H;
    if (cy < Y_FAR - 10 || cy > H) return -1;
    const p = Math.max(0, Math.min(1.15, (cy - Y_FAR) / (Y_NEAR - Y_FAR)));
    const xL = X_FAR_L + (X_NEAR_L - X_FAR_L) * p;
    const xR = X_FAR_R + (X_NEAR_R - X_FAR_R) * p;
    const u = (cx - xL) / (xR - xL);
    if (u < -0.05 || u > 1.05) return -1;
    return Math.floor(Math.max(0, Math.min(0.999, u)) * 4);
  }

  start({ piece, instrumentId, equipped }) {
    this.stop();
    this.piece = piece;
    this.instrumentId = instrumentId;
    this.equipped = { ...(equipped || {}) };

    const instMeta = INSTRUMENTS[instrumentId] || INSTRUMENTS.flute;
    this.penguinImg = loadImage(getPenguinSprite(instMeta.id, this.equipped));

    const secPerBeat = 60 / piece.bpm;
    const rawTrack = piece.tracks[instrumentId] || [];

    // Single-part only: ONLY this instrument's chart & sound (no backing track!)
    const timeOffset = 0.85;
    this.notes = rawTrack.map((n) => ({
      ...n,
      hitTime: n.beat * secPerBeat + timeOffset,
      durSec: n.dur * secPerBeat,
      endTime: (n.beat + n.dur) * secPerBeat + timeOffset,
      state: 'pending',
      holdTickTimer: 0,
    }));

    const lastEnd = this.notes.reduce((m, n) => Math.max(m, n.endTime), 12);
    this.songDuration = lastEnd + 1.5;
    this.songTime = 0;

    this.lanePressed = [false, false, false, false];
    this.laneGlow = [0, 0, 0, 0];
    this.laneHitFlash = [0, 0, 0, 0];
    this.laneMissFlash = [0, 0, 0, 0];
    this.activeHolds = [null, null, null, null];
    this.ripples = [];
    this.particles = [];
    this.judgments = [];
    this.hitBursts = [];
    this.missedNotes = [];
    this.hitNotes = [];

    this.score = 0;
    this.combo = 0;
    this.comboPulse = 0;
    this.maxCombo = 0;
    this.counts = { perfect: 0, good: 0, off: 0, miss: 0 };
    this.penguinPulse = 0;
    this.penguinGlow = 0;
    this.penguinLeanTarget = 0;
    this.penguinLean = 0;
    this.penguinMiss = 0;
    this.penguinMissDir = 1;

    this._resizeCanvas();
    this.running = true;
    this.paused = false;
    this.lastFrameTs = performance.now();
    this._notifyHUD();

    const loop = (ts) => {
      if (!this.running) return;
      const dt = Math.min(0.05, Math.max(0.001, (ts - this.lastFrameTs) / 1000));
      this.lastFrameTs = ts;
      if (!this.paused) {
        this._update(dt);
      }
      this._render();
      this.rafId = requestAnimationFrame(loop);
    };
    this.rafId = requestAnimationFrame(loop);
  }

  _resizeCanvas() {
    const dpr = Math.min(2, window.devicePixelRatio || 1);
    this.canvas.width = W * dpr;
    this.canvas.height = H * dpr;
    this.ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  }

  stop() {
    this.running = false;
    if (this.rafId) {
      cancelAnimationFrame(this.rafId);
      this.rafId = null;
    }
  }

  // QA helper: showcase a live mid-song moment with distinct note durations + real hit/hold/miss feedback
  seekForPreview(targetTimeSec, options = {}) {
    if (!this.running) return;
    this.paused = options.freeze !== false;
    this.songTime = targetTimeSec;
    this.activeHolds = [null, null, null, null];
    this.lanePressed = [false, false, false, false];
    this.laneGlow = [0, 0, 0, 0];
    this.laneHitFlash = [0, 0, 0, 0];
    this.laneMissFlash = [0, 0, 0, 0];
    this.ripples = [];
    this.particles = [];
    this.hitBursts = [];
    this.judgments = [];
    this.missedNotes = [];
    this.hitNotes = [];
    this.penguinMiss = 0;
    this.penguinPulse = 0;
    this.penguinGlow = 0;
    this.penguinLean = 0;
    this.penguinLeanTarget = 0;

    for (const n of this.notes) {
      if (n.hitTime < targetTimeSec - 0.08) {
        if (n.isHold && n.endTime > targetTimeSec + 0.15 && !options.triggerMiss) {
          n.state = 'holding';
          this.activeHolds[n.lane] = n;
          this.lanePressed[n.lane] = true;
          this.laneGlow[n.lane] = 0.94;
          this.laneHitFlash[n.lane] = 0.98;
        } else {
          n.state = 'hit';
        }
      } else {
        n.state = 'pending';
      }
    }
    this.score = 2640;
    this.combo = 9;
    this.comboPulse = 0;
    this.maxCombo = 9;
    this.counts = { perfect: 7, good: 2, off: 0, miss: 0 };

    const activeHoldLane = this.activeHolds.findIndex(Boolean);
    if (options.triggerMiss) {
      // Showcase a missed note slipping past the judgment line (same gold & shape!) + clear penguin miss recoil reaction
      let missNote = this.notes.find(
        (n) => Math.abs(targetTimeSec - n.hitTime) <= 0.45 && n.hitTime <= targetTimeSec
      );
      if (!missNote) {
        missNote = this.notes.find((n) => n.state === 'pending') || this.notes[0];
      }
      if (missNote) {
        missNote.state = 'missed';
        this.combo = 0;
        this.comboPulse = 0;
        this.counts.miss = 1;
        this._triggerMissVisual(missNote, 0.08);
        const { uMid } = laneBoundsU(missNote.lane);
        const missPt = projectPoint(uMid, 1.0);
        this._pushJudgmentWord('miss', missNote.lane, missPt, Boolean(missNote.isHold), 0.08, 0);
        this.penguinMiss = 0.94;
      }
    } else if (options.triggerHold && activeHoldLane >= 0) {
      const { uMid } = laneBoundsU(activeHoldLane);
      const pt = projectPoint(uMid, 1.0);
      this.ripples.push(
        { x: pt.x, y: pt.y, age: 0.04, maxAge: 0.86, color: '#fff6c4', strong: true },
        { x: pt.x, y: pt.y, age: 0.19, maxAge: 0.86, color: '#ffd562', strong: true },
        { x: pt.x, y: pt.y, age: 0.36, maxAge: 0.86, color: '#f0a62e', strong: true }
      );
      this.hitBursts.push({ x: pt.x, y: pt.y, lane: activeHoldLane, age: 0.04, maxAge: 0.56, isHold: true });
      this._spawnSparkles(pt.x, pt.y, 32, true);
      this._triggerPenguinPlay(activeHoldLane);
      this.comboPulse = 0.32;
      this.penguinPulse = 0.64;
      this.penguinGlow = 1.0;
      this.penguinLean = (activeHoldLane - 1.5) * 0.175;
    } else if (options.triggerHit && activeHoldLane >= 0) {
      const { uMid } = laneBoundsU(activeHoldLane);
      const pt = projectPoint(uMid, 1.0);
      this.ripples.push(
        { x: pt.x, y: pt.y, age: 0.05, maxAge: 0.86, color: '#fff6c4', strong: true },
        { x: pt.x, y: pt.y, age: 0.20, maxAge: 0.86, color: '#ffd562', strong: true },
        { x: pt.x, y: pt.y, age: 0.37, maxAge: 0.86, color: '#f0a62e', strong: true }
      );
      this.hitBursts.push({ x: pt.x, y: pt.y, lane: activeHoldLane, age: 0.04, maxAge: 0.56, isHold: true });
      this._spawnSparkles(pt.x, pt.y, 32, true);
      this._triggerPenguinPlay(activeHoldLane);
      this.combo = 10;
      this.comboPulse = 0.52;
      this._pushJudgmentWord('perfect', activeHoldLane, pt, true, 0.07, this.combo);
      this.penguinPulse = 0.66;
      this.penguinGlow = 1.0;
      this.penguinLean = (activeHoldLane - 1.5) * 0.16;
    } else if (options.triggerHit) {
      const targetNote = this.notes.find((n) => n.state === 'pending' && Math.abs(n.hitTime - targetTimeSec) <= WINDOWS.off);
      if (targetNote) {
        this.pressLane(targetNote.lane);
        this.laneHitFlash[targetNote.lane] = 1.0;
        this.laneGlow[targetNote.lane] = 1.0;
        // Let the concentric floor ripples expand slightly so the rings read wide & crisp like refs/play-approved.jpg
        for (const r of this.ripples) {
          r.age += 0.08;
        }
        for (const b of this.hitBursts) {
          b.age = 0.05;
        }
        for (const hn of this.hitNotes) {
          hn.age = 0.04;
        }
        for (const j of this.judgments) {
          j.age = 0.08;
        }
        this.comboPulse = 0.52;
        this.penguinPulse = 0.58; // peak sin(0.5*PI)=1 joyful musical lift + stretch!
        this.penguinGlow = 1.0;
        this.penguinLean = (targetNote.lane - 1.5) * 0.145;
      }
    } else {
      // Clean resting mid-song preview without phantom ripples or active-hit penguin aura
      this.ripples = [];
      this.hitBursts = [];
      this.particles = [];
      this.judgments = [];
      this.penguinPulse = 0.0;
      this.penguinGlow = 0;
    }

    // Advance particles slightly so they radiate naturally in the frozen capture frame
    if (options.triggerHit || options.triggerHold) {
      for (const p of this.particles) {
        const step = p.fromPenguin ? 0.16 : p.upLane ? 0.24 : 0.16;
        p.x += p.vx * step;
        p.y += p.vy * step;
        p.age = p.upLane ? 0.10 : 0.09;
      }
    }

    this._notifyHUD();
    this._render();
  }

  // QA helper: complete current part cleanly
  autoCompleteForTest() {
    if (!this.running) return;
    const total = this.notes.length;
    this.counts = {
      perfect: Math.max(1, Math.round(total * 0.85)),
      good: Math.max(0, Math.round(total * 0.12)),
      off: Math.max(0, total - Math.round(total * 0.85) - Math.round(total * 0.12)),
      miss: 0,
    };
    this.maxCombo = total;
    this.combo = total;
    this.score = this.counts.perfect * 300 + this.counts.good * 200 + this.counts.off * 100 + total * 25;
    this._finishSong();
  }

  pressLane(lane) {
    this.lanePressed[lane] = true;
    this.laneGlow[lane] = 1.0;

    const { uMid } = laneBoundsU(lane);
    const pt = projectPoint(uMid, 1.0);

    let best = null;
    let bestAbs = Infinity;
    for (const n of this.notes) {
      if (n.state !== 'pending' || n.lane !== lane) continue;
      const abs = Math.abs(this.songTime - n.hitTime);
      if (abs <= WINDOWS.off && abs < bestAbs) {
        best = n;
        bestAbs = abs;
      }
    }

    if (!best) {
      this.laneHitFlash[lane] = Math.max(this.laneHitFlash[lane], 0.35);
      this.ripples.push({ x: pt.x, y: pt.y, age: 0, maxAge: 0.42, color: '#e6be72', strong: false });
      return;
    }

    const abs = Math.abs(this.songTime - best.hitTime);
    let rating = 'off';
    if (abs <= WINDOWS.perfect) rating = 'perfect';
    else if (abs <= WINDOWS.good) rating = 'good';

    // Play ONLY this instrument's single note
    audio.playNote(this.instrumentId, best, best.durSec, 0.78);
    this._triggerPenguinPlay(lane);
    this.laneHitFlash[lane] = 1.0;

    if (best.isHold) {
      best.state = 'holding';
      best.initialRating = rating;
      best.holdTickTimer = 0;
      this.activeHolds[lane] = best;
      this._registerJudgment(rating, lane, pt, true);
    } else {
      best.state = 'hit';
      this.hitNotes.push({
        lane: best.lane,
        noteType: best.noteType || 'quarter',
        age: 0,
        maxAge: 0.36,
      });
      this._registerJudgment(rating, lane, pt, false);
    }
  }

  releaseLane(lane) {
    this.lanePressed[lane] = false;
    const held = this.activeHolds[lane];
    if (!held) return;
    this.activeHolds[lane] = null;

    if (held.state !== 'holding') return;
    const remaining = held.endTime - this.songTime;
    const { uMid } = laneBoundsU(lane);
    const pt = projectPoint(uMid, 1.0);

    if (remaining <= 0.34) {
      held.state = 'hit';
      this.score += 120;
      this.laneHitFlash[lane] = 1.0;
      this._spawnSparkles(pt.x, pt.y, 16);
      this.ripples.push({ x: pt.x, y: pt.y, age: 0, maxAge: 0.72, color: '#ffea98', strong: true });
      this.hitBursts.push({ x: pt.x, y: pt.y, lane, age: 0, maxAge: 0.42, isHold: true });
      this._triggerPenguinPlay(lane);
      this._notifyHUD();
    } else {
      held.state = 'hit';
      this.combo = 0;
      this._notifyHUD();
    }
  }

  _triggerPenguinPlay(lane = 1.5) {
    this.penguinPulse = 1.0;
    this.penguinGlow = 1.0;
    this.penguinMiss = 0;
    this.penguinLeanTarget = (lane - 1.5) * 0.145;
    // Graceful, varied warm golden starlight sparkles fanning around the musician & instrument (never clumped!)
    const total = 14;
    for (let i = 0; i < total; i++) {
      const frac = i / (total - 1);
      const ang = -Math.PI * (0.06 + frac * 0.88) + (Math.random() - 0.5) * 0.12;
      const spd = 76 + (i % 3) * 34 + Math.random() * 28;
      const isHero = i % 4 === 1;
      this.particles.push({
        x: W * 0.5 + (frac - 0.5) * 210 + (Math.random() - 0.5) * 18,
        y: 192 + Math.sin(frac * Math.PI) * -28 + (Math.random() - 0.5) * 36,
        vx: Math.cos(ang) * spd,
        vy: Math.sin(ang) * spd - 32,
        size: isHero ? (7.8 + Math.random() * 2.6) : (3.6 + Math.random() * 2.8),
        age: 0,
        maxAge: 0.78 + Math.random() * 0.34,
        isNote: false,
        fromPenguin: true,
      });
    }
  }

  _triggerMissVisual(note, initialAge = 0) {
    this.penguinMiss = 1.0;
    this.penguinMissDir = note.lane < 2 ? 1 : -1;
    this.penguinPulse = 0;
    this.penguinGlow = 0;
    this.laneMissFlash[note.lane] = 1.0;
    const { uMid } = laneBoundsU(note.lane);
    const pt = projectPoint(uMid, 1.0);
    this.ripples.push({
      x: pt.x,
      y: pt.y,
      age: initialAge * 0.6,
      maxAge: 0.62,
      color: '#b85442',
      strong: false,
      isMiss: true,
    });
    const remSec = note.endTime ? Math.max(0.45, note.endTime - this.songTime) : (note.durSec || 1.0);
    this.missedNotes.push({
      lane: note.lane,
      noteType: note.noteType || 'quarter',
      isHold: Boolean(note.isHold),
      age: initialAge,
      maxAge: 0.62,
      tHead: 1.006,
      spanT: note.isHold ? Math.max(0.28, Math.min(0.56, remSec / APPROACH_SEC)) : 0,
    });
  }

  _pushJudgmentWord(rating, lane, pt, isHoldNote = false, initialAge = 0, comboCount = 0) {
    const labelMap = {
      perfect: '完美',
      good: '良好',
      off: '偏差',
      miss: '漏掉',
    };
    const isBelow = rating === 'miss' && isHoldNote;
    const showCombo = (rating === 'perfect' || rating === 'good') && comboCount >= 1;
    this.judgments = this.judgments.filter((j) => j.lane !== lane);
    this.judgments.push({
      rating,
      label: labelMap[rating] || '完美',
      combo: showCombo ? comboCount : 0,
      lane,
      x: Math.max(150, Math.min(W - 150, pt.x)),
      y: isBelow ? Y_NEAR + 50 : (showCombo ? Y_NEAR - 166 : Y_NEAR - 146),
      age: initialAge,
      maxAge: rating === 'miss' ? 0.78 : 0.78,
      isBelow,
    });
  }

  _registerJudgment(rating, lane, pt, isHoldStart, isHoldNote = false) {
    this.counts[rating]++;
    if (rating === 'perfect' || rating === 'good') {
      this.combo++;
      this.comboPulse = 1.0;
      if (this.combo > this.maxCombo) this.maxCombo = this.combo;
      const base = rating === 'perfect' ? 300 : 200;
      this.score += base + Math.min(150, this.combo * 12);
    } else if (rating === 'off') {
      this.combo = 0;
      this.comboPulse = 0;
      this.score += 80;
    } else {
      this.combo = 0;
      this.comboPulse = 0;
      audio.playUI('miss');
    }

    this._pushJudgmentWord(rating, lane, pt, isHoldStart || isHoldNote, 0, this.combo);

    const colorMap = {
      perfect: '#fff2b0',
      good: '#ffd068',
      off: '#e29963',
      miss: '#c77a6b',
    };

    if (rating !== 'miss') {
      const col = colorMap[rating];
      this.ripples.push({ x: pt.x, y: pt.y, age: 0, maxAge: 0.88, color: col, strong: true });
      this.ripples.push({ x: pt.x, y: pt.y, age: 0.14, maxAge: 0.88, color: '#ffc94d', strong: true });
      this.ripples.push({ x: pt.x, y: pt.y, age: 0.29, maxAge: 0.88, color: '#ee9f2a', strong: true });
      this.hitBursts.push({ x: pt.x, y: pt.y, lane, age: 0, maxAge: 0.56, isHold: isHoldStart });
      this._spawnSparkles(pt.x, pt.y, rating === 'perfect' ? 36 : 24, isHoldStart, lane);
    }
    this._notifyHUD();
  }

  _spawnSparkles(x, y, count, isHold = false, lane = -1) {
    // Graceful fanned warm golden starlight sparks & diamond glints radiating from the judgment line (zero neon, zero clumps!)
    const n = Math.max(8, count);
    let laneUx = 0;
    let laneUy = -1;
    if (lane >= 0) {
      const { uMid } = laneBoundsU(lane);
      const pN = projectPoint(uMid, 1.0);
      const pF = projectPoint(uMid, 0.0);
      const dl = Math.max(1, Math.hypot(pF.x - pN.x, pF.y - pN.y));
      laneUx = (pF.x - pN.x) / dl;
      laneUy = (pF.y - pN.y) / dl;
    }

    for (let i = 0; i < n; i++) {
      const frac = n > 1 ? i / (n - 1) : 0.5;
      if (!isHold && lane >= 0 && i % 2 === 0) {
        // Ascending up-lane golden starlight trail flowing straight along the perspective score sheet
        const laneFrac = (i / 2) / Math.max(1, Math.floor(n / 2) - 1);
        const startDist = 14 + laneFrac * 108;
        const sideOffset = (((i * 37) % 11) / 10 - 0.5) * (132 - laneFrac * 42);
        const px = -laneUy;
        const py = laneUx;
        const spd = 210 + (i % 4) * 78 + laneFrac * 190;
        const isHero = i % 6 === 2;
        this.particles.push({
          x: x + laneUx * startDist + px * sideOffset,
          y: y + laneUy * startDist + py * sideOffset,
          vx: laneUx * spd + px * (sideOffset * 0.45),
          vy: laneUy * spd + py * (sideOffset * 0.45) - 24,
          size: isHero ? (6.2 + (i % 3) * 0.7) : (2.7 + (i % 3) * 1.0),
          age: 0,
          maxAge: 0.72 + (i % 4) * 0.11,
          isNote: false,
          fromPenguin: false,
          upLane: true,
        });
        continue;
      }

      // For holds, part the sparkles gracefully to left & right flanks around the judgment line so the solid gold notehead & stem stay 100% crisp!
      let ang;
      let spreadX;
      if (isHold) {
        const side = i % 2 === 0 ? -1 : 1;
        const sideFrac = Math.floor(i / 2) / Math.max(1, Math.ceil(n / 2) - 1);
        ang = side < 0
          ? -Math.PI * (0.64 + sideFrac * 0.30)
          : -Math.PI * (0.06 + sideFrac * 0.30);
        spreadX = side * (46 + sideFrac * 74);
      } else {
        // Fan sparkles symmetrically on both left & right flanks around the hit note on the judgment line
        const side = i % 2 === 0 ? -1 : 1;
        const sideFrac = Math.floor(i / 2) / Math.max(1, Math.ceil(n / 2) - 1);
        ang = side < 0
          ? -Math.PI * (0.68 + sideFrac * 0.26)
          : -Math.PI * (0.06 + sideFrac * 0.26);
        spreadX = side * (42 + sideFrac * 68);
      }
      const tier = i % 3;
      const spd = (tier === 0 ? 195 : tier === 1 ? 142 : 92) + Math.random() * (isHold ? 42 : 76);
      const isHero = i % 5 === 2;
      this.particles.push({
        x: x + spreadX + (Math.random() - 0.5) * 14,
        y: y - 4 + (Math.random() - 0.5) * 14,
        vx: Math.cos(ang) * spd,
        vy: Math.sin(ang) * spd - (isHold ? 34 : 68),
        size: isHero ? (7.8 + Math.random() * 2.4) : (3.6 + Math.random() * 2.8),
        age: 0,
        maxAge: 0.64 + Math.random() * 0.38,
        isNote: false,
        fromPenguin: false,
        upLane: false,
      });
    }
  }

  _update(dt) {
    this.songTime += dt;
    this.penguinSwayPhase += dt * (this.piece.bpm / 60) * Math.PI;
    this.penguinPulse = Math.max(0, this.penguinPulse - dt * 2.5);
    this.penguinGlow = Math.max(0, this.penguinGlow - dt * 1.65);
    this.penguinMiss = Math.max(0, this.penguinMiss - dt * 1.65);
    this.comboPulse = Math.max(0, this.comboPulse - dt * 3.8);
    this.penguinLean += (this.penguinLeanTarget - this.penguinLean) * Math.min(1, dt * 9);
    this.penguinLeanTarget *= Math.max(0, 1 - dt * 3.2);

    for (let i = 0; i < 4; i++) {
      if (this.lanePressed[i]) {
        this.laneGlow[i] = Math.min(1, this.laneGlow[i] + dt * 6);
      } else {
        this.laneGlow[i] = Math.max(0, this.laneGlow[i] - dt * 4.5);
      }
      if (this.activeHolds[i]) {
        this.laneHitFlash[i] = 0.75 + 0.25 * Math.sin(this.songTime * 18);
      } else {
        this.laneHitFlash[i] = Math.max(0, this.laneHitFlash[i] - dt * 3.6);
      }
      this.laneMissFlash[i] = Math.max(0, this.laneMissFlash[i] - dt * 2.4);
    }

    // Update active held notes (half-note sustains)
    for (let lane = 0; lane < 4; lane++) {
      const held = this.activeHolds[lane];
      if (!held) continue;
      if (held.state === 'holding') {
        held.holdTickTimer += dt;
        this.penguinPulse = Math.max(this.penguinPulse, 0.45);
        this.penguinGlow = Math.max(this.penguinGlow, 0.75);
        const { uMid } = laneBoundsU(lane);
        const pt = projectPoint(uMid, 1.0);
        if (held.holdTickTimer >= 0.14) {
          held.holdTickTimer = 0;
          this.ripples.push({ x: pt.x, y: pt.y, age: 0, maxAge: 0.58, color: '#ffe896', strong: true });
          this._spawnSparkles(pt.x, pt.y, 7);
        }
        if (this.songTime >= held.endTime) {
          held.state = 'hit';
          this.activeHolds[lane] = null;
          this.score += 150;
          this.laneHitFlash[lane] = 1.0;
          this.hitBursts.push({ x: pt.x, y: pt.y, lane, age: 0, maxAge: 0.45, isHold: true });
          this._spawnSparkles(pt.x, pt.y, 18);
          this._notifyHUD();
        }
      }
    }

    // Detect missed notes
    for (const n of this.notes) {
      if (n.state === 'pending' && this.songTime - n.hitTime > WINDOWS.off) {
        n.state = 'missed';
        const { uMid } = laneBoundsU(n.lane);
        const pt = projectPoint(uMid, 1.0);
        this._triggerMissVisual(n, 0);
        this._registerJudgment('miss', n.lane, pt, false, Boolean(n.isHold));
      }
    }

    for (let i = this.missedNotes.length - 1; i >= 0; i--) {
      this.missedNotes[i].age += dt;
      if (this.missedNotes[i].age >= this.missedNotes[i].maxAge) this.missedNotes.splice(i, 1);
    }
    for (let i = this.hitNotes.length - 1; i >= 0; i--) {
      this.hitNotes[i].age += dt;
      if (this.hitNotes[i].age >= this.hitNotes[i].maxAge) this.hitNotes.splice(i, 1);
    }

    for (let i = this.ripples.length - 1; i >= 0; i--) {
      this.ripples[i].age += dt;
      if (this.ripples[i].age >= this.ripples[i].maxAge) this.ripples.splice(i, 1);
    }
    for (let i = this.particles.length - 1; i >= 0; i--) {
      const p = this.particles[i];
      p.age += dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += 40 * dt;
      if (p.age >= p.maxAge) this.particles.splice(i, 1);
    }
    for (let i = this.hitBursts.length - 1; i >= 0; i--) {
      this.hitBursts[i].age += dt;
      if (this.hitBursts[i].age >= this.hitBursts[i].maxAge) this.hitBursts.splice(i, 1);
    }
    for (let i = this.judgments.length - 1; i >= 0; i--) {
      this.judgments[i].age += dt;
      if (this.judgments[i].age >= this.judgments[i].maxAge) this.judgments.splice(i, 1);
    }

    if (this.callbacks.onProgress) {
      this.callbacks.onProgress(Math.min(1, this.songTime / this.songDuration));
    }

    if (this.songTime >= this.songDuration) {
      this._finishSong();
    }
  }

  _finishSong() {
    this.stop();
    const total = Math.max(1, this.notes.length);
    const weighted = this.counts.perfect * 1.0 + this.counts.good * 0.78 + this.counts.off * 0.42;
    const accuracy = Math.min(100, Math.round((weighted / total) * 100));
    const passed = accuracy >= 60;
    let stars = 0;
    if (accuracy >= 90) stars = 3;
    else if (accuracy >= 75) stars = 2;
    else if (accuracy >= 60) stars = 1;

    const coinsByStars = [0, 20, 35, 55];
    const coinsEarned = coinsByStars[stars];
    const grade = !passed ? '仍需排练' : stars === 3 ? '首席华彩' : stars === 2 ? '优秀合奏' : '顺利过关';

    if (this.callbacks.onFinish) {
      this.callbacks.onFinish({
        piece: this.piece,
        instrumentId: this.instrumentId,
        score: this.score,
        accuracy,
        maxCombo: this.maxCombo,
        counts: { ...this.counts },
        passed,
        stars,
        coinsEarned,
        grade,
      });
    }
  }

  _notifyHUD() {
    if (!this.callbacks.onHudUpdate) return;
    const judged = this.counts.perfect + this.counts.good + this.counts.off + this.counts.miss;
    const acc = judged === 0
      ? 100
      : Math.round(((this.counts.perfect + this.counts.good * 0.78 + this.counts.off * 0.42) / judged) * 100);
    this.callbacks.onHudUpdate({
      score: this.score,
      combo: this.combo,
      accuracy: acc,
    });
  }

  // ==========================================================================
  // RENDERING — Exact Concert Hall & Perspective Sheet-Music Look
  // ==========================================================================
  _render() {
    const ctx = this.ctx;
    ctx.clearRect(0, 0, W, H);

    // 1. Warm 3D Concert Hall Background
    if (this.hallImg && this.hallImg.complete && this.hallImg.naturalWidth > 0) {
      ctx.drawImage(this.hallImg, 0, 0, W, H);
    } else {
      const bg = ctx.createRadialGradient(W / 2, H * 0.55, 80, W / 2, H * 0.5, W * 0.75);
      bg.addColorStop(0, '#784a22');
      bg.addColorStop(1, '#1c1008');
      ctx.fillStyle = bg;
      ctx.fillRect(0, 0, W, H);
    }

    // Warm concert-hall center stage spotlight (rich glowing amber pool around soloist & inner score sheets,
    // cozy deeper mahogany darkness across outer velvet seats — closely matching refs/play-approved.jpg)
    ctx.save();
    const centerLight = ctx.createRadialGradient(W * 0.5, 392, 48, W * 0.5, 434, 620);
    centerLight.addColorStop(0, 'rgba(255, 224, 134, 0.46)');
    centerLight.addColorStop(0.28, 'rgba(255, 192, 82, 0.25)');
    centerLight.addColorStop(0.58, 'rgba(130, 62, 16, 0.08)');
    centerLight.addColorStop(0.80, 'rgba(18, 7, 2, 0.34)');
    centerLight.addColorStop(1, 'rgba(6, 2, 1, 0.64)');
    ctx.fillStyle = centerLight;
    ctx.fillRect(0, 0, W, H);

    // Rich feathered warm golden floor pool reflecting off the polished wooden stage planks
    ctx.save();
    ctx.translate(W * 0.5, 470);
    ctx.scale(1.0, 0.44);
    const floorPool = ctx.createRadialGradient(0, 0, 24, 0, 0, 480);
    floorPool.addColorStop(0, 'rgba(255, 218, 122, 0.34)');
    floorPool.addColorStop(0.42, 'rgba(244, 174, 68, 0.16)');
    floorPool.addColorStop(0.76, 'rgba(232, 152, 52, 0.05)');
    floorPool.addColorStop(1, 'rgba(232, 152, 52, 0)');
    ctx.fillStyle = floorPool;
    ctx.beginPath();
    ctx.arc(0, 0, 480, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
    ctx.restore();

    // Subtle warm candle sconce glow
    const flicker = 0.09 + Math.sin(this.penguinSwayPhase * 0.7) * 0.025;
    for (const [sx, sy] of [[30, 62], [228, 86], [1045, 86], [1252, 62]]) {
      const sg = ctx.createRadialGradient(sx, sy, 4, sx, sy, 100);
      sg.addColorStop(0, `rgba(255, 228, 158, ${flicker + 0.12})`);
      sg.addColorStop(1, 'rgba(255, 190, 90, 0)');
      ctx.fillStyle = sg;
      ctx.beginPath();
      ctx.arc(sx, sy, 100, 0, Math.PI * 2);
      ctx.fill();
    }

    // 2. Four Perspective Parchment Sheet-Music Lanes on the Stage Floor
    this._renderParchmentLanes(ctx);

    // 3. Elegant 3D Penguin Musician Standing Behind the Far Edge of the Lanes
    this._renderPenguin(ctx);

    // 4. Glowing Gold Judgment Line + Per-Lane Hit/Hold Feedback Beams
    this._renderJudgmentLine(ctx);

    // 5. Concentric Golden Floor Ripples & Hit Bursts (illuminating floor & line behind notes)
    this._renderRipples(ctx);
    this._renderHitBursts(ctx);

    // 6. Dimensional Solid Golden Musical Notes (sorted far-to-near, crisp over the glow!)
    this._renderNotes(ctx);

    // 7. Rising Golden Sparkles & Musical Shimmer
    this._renderParticlesAndJudgments(ctx);
  }

  _renderParchmentLanes(ctx) {
    for (let lane = 0; lane < 4; lane++) {
      const { u0, u1 } = laneBoundsU(lane);
      const fl = projectPoint(u0, 0);
      const fr = projectPoint(u1, 0);
      const nl = projectPoint(u0, 1.0);
      const nr = projectPoint(u1, 1.0);

      // Clean grounded drop shadow beneath the sheet (using shadowBlur — zero canvas filter artifacts!)
      ctx.save();
      ctx.beginPath();
      ctx.moveTo(fl.x, fl.y);
      ctx.lineTo(fr.x, fr.y);
      ctx.lineTo(nr.x, nr.y);
      ctx.lineTo(nl.x, nl.y);
      ctx.closePath();

      ctx.shadowColor = 'rgba(14, 5, 1, 0.80)';
      ctx.shadowBlur = 18;
      ctx.shadowOffsetX = 0;
      ctx.shadowOffsetY = 7;

      // Warm-tan antique concert parchment calibrated to refs/play-approved.jpg (~RGB 186-197, 126-136, 73-81)
      // (Warm toasted tan across inner sheets, warm soft tan on outer wings — never dark brown, never yellow)
      const isCenter = lane === 1 || lane === 2;
      const pg = ctx.createLinearGradient(0, Y_FAR, 0, Y_NEAR);
      if (isCenter) {
        pg.addColorStop(0, '#ce935d');
        pg.addColorStop(0.26, '#dc9f66');
        pg.addColorStop(0.62, '#cf915a');
        pg.addColorStop(1, '#b47846');
      } else {
        pg.addColorStop(0, '#ce935d');
        pg.addColorStop(0.28, '#da9d66');
        pg.addColorStop(0.68, '#c58a56');
        pg.addColorStop(1, '#a66d3e');
      }
      ctx.fillStyle = pg;
      ctx.fill();
      ctx.restore();

      // Subtle beveled paper-edge thickness along the near bottom edge for tactile depth on the wooden stage
      ctx.save();
      ctx.beginPath();
      ctx.moveTo(nl.x, nl.y);
      ctx.lineTo(nr.x, nr.y);
      ctx.lineTo(nr.x - 1, nr.y + 3.2);
      ctx.lineTo(nl.x + 1, nl.y + 3.2);
      ctx.closePath();
      ctx.fillStyle = '#5c3512';
      ctx.fill();
      ctx.restore();

      // Clip interior for staves, clefs, sepia ink notes, antique edge patina, and active press glow
      ctx.save();
      ctx.beginPath();
      ctx.moveTo(fl.x, fl.y);
      ctx.lineTo(fr.x, fr.y);
      ctx.lineTo(nr.x, nr.y);
      ctx.lineTo(nl.x, nl.y);
      ctx.closePath();
      ctx.clip();

      // Subtle tactile antique laid-parchment grain & warm foxing texture across the sheet
      if (this.parchmentPatternCanvas) {
        if (!this._parchmentPattern) {
          this._parchmentPattern = ctx.createPattern(this.parchmentPatternCanvas, 'repeat');
        }
        if (this._parchmentPattern) {
          ctx.save();
          ctx.fillStyle = this._parchmentPattern;
          ctx.fillRect(Math.min(fl.x, nl.x) - 10, Y_FAR - 5, Math.max(fr.x, nr.x) - Math.min(fl.x, nl.x) + 20, Y_NEAR - Y_FAR + 15);
          ctx.restore();
        }
      }

      // Warm center spotlight pool & natural aged-parchment depth (warm tan, never yellow or dark brown!)
      const paperSheen = ctx.createRadialGradient(W * 0.5, Y_FAR + 108, 28, W * 0.5, Y_FAR + 162, 540);
      paperSheen.addColorStop(0, 'rgba(240, 184, 118, 0.11)');
      paperSheen.addColorStop(0.46, 'rgba(204, 140, 78, 0.05)');
      paperSheen.addColorStop(0.84, 'rgba(84, 40, 14, 0.072)');
      paperSheen.addColorStop(1, 'rgba(56, 24, 7, 0.145)');
      ctx.fillStyle = paperSheen;
      ctx.fillRect(Math.min(fl.x, nl.x) - 10, Y_FAR - 5, Math.max(fr.x, nr.x) - Math.min(fl.x, nl.x) + 20, Y_NEAR - Y_FAR + 15);

      // True perspective-aligned edge patina along the sloped left & right sheet margins (iso-lines parallel to trapezoid edges!)
      for (const [edgeU0, edgeU1, alphaEdge] of [
        [u0, u0 + LANE_W_U * 0.088, 0.14],
        [u1, u1 - LANE_W_U * 0.088, 0.14],
      ]) {
        const ef0 = projectPoint(edgeU0, 0);
        const ef1 = projectPoint(edgeU1, 0);
        const en1 = projectPoint(edgeU1, 1.0);
        const en0 = projectPoint(edgeU0, 1.0);
        const ex = en0.x - ef0.x;
        const ey = en0.y - ef0.y;
        const eLen = Math.max(1, Math.hypot(ex, ey));
        const mid0x = (ef0.x + en0.x) * 0.5;
        const mid0y = (ef0.y + en0.y) * 0.5;
        const mid1x = (ef1.x + en1.x) * 0.5;
        const mid1y = (ef1.y + en1.y) * 0.5;
        let nx = -ey / eLen;
        let ny = ex / eLen;
        const vx = mid1x - mid0x;
        const vy = mid1y - mid0y;
        let dist = vx * nx + vy * ny;
        if (dist < 0) {
          nx = -nx;
          ny = -ny;
          dist = -dist;
        }
        const eg = ctx.createLinearGradient(mid0x, mid0y, mid0x + nx * Math.max(1, dist), mid0y + ny * Math.max(1, dist));
        eg.addColorStop(0, `rgba(62, 26, 6, ${alphaEdge})`);
        eg.addColorStop(0.6, `rgba(62, 26, 6, ${alphaEdge * 0.28})`);
        eg.addColorStop(1, 'rgba(62, 26, 6, 0)');
        ctx.beginPath();
        ctx.moveTo(ef0.x, ef0.y);
        ctx.lineTo(ef1.x, ef1.y);
        ctx.lineTo(en1.x, en1.y);
        ctx.lineTo(en0.x, en0.y);
        ctx.closePath();
        ctx.fillStyle = eg;
        ctx.fill();
      }

      const decorRows = this.laneStaffDecor[lane];
      const staffCount = decorRows.length;
      for (let s = 0; s < staffCount; s++) {
        const tBase = 0.038 + s * (0.925 / staffCount);
        const staffSpan = 0.044;
        const marks = decorRows[s];

        for (let line = 0; line < 5; line++) {
          const tLine = tBase + (line / 4) * staffSpan;
          const pL = projectPoint(u0 + LANE_W_U * 0.04, tLine);
          const pR = projectPoint(u1 - LANE_W_U * 0.04, tLine);
          ctx.beginPath();
          ctx.moveTo(pL.x, pL.y);
          ctx.lineTo(pR.x, pR.y);
          ctx.strokeStyle = 'rgba(64, 32, 10, 0.36)';
          ctx.lineWidth = 0.60 + pL.p * 0.42;
          ctx.stroke();
        }

        // Vector treble-clef flourish on left margin of each stave
        const clefPt = projectPoint(u0 + LANE_W_U * 0.08, tBase + staffSpan * 0.5);
        const cs = 0.42 + clefPt.p * 0.44;
        ctx.save();
        ctx.translate(clefPt.x, clefPt.y);
        ctx.scale(cs, cs * 0.72);
        ctx.strokeStyle = 'rgba(60, 30, 8, 0.50)';
        ctx.lineWidth = 1.45;
        ctx.beginPath();
        ctx.moveTo(0, 12);
        ctx.bezierCurveTo(-6, 10, -7, 2, 0, -2);
        ctx.bezierCurveTo(6, -5, 6, -13, 1, -15);
        ctx.bezierCurveTo(-3, -15, -3, -6, 1, 14);
        ctx.stroke();
        ctx.restore();

        let prevStemTop = null;
        for (const mk of marks) {
          const uMark = u0 + LANE_W_U * mk.uFrac;
          if (mk.isBar) {
            prevStemTop = null;
            const topP = projectPoint(uMark, tBase);
            const botP = projectPoint(uMark, tBase + staffSpan);
            ctx.beginPath();
            ctx.moveTo(topP.x, topP.y);
            ctx.lineTo(botP.x, botP.y);
            ctx.strokeStyle = 'rgba(64, 32, 10, 0.35)';
            ctx.lineWidth = 0.80 + topP.p * 0.38;
            ctx.stroke();
          } else {
            const tNote = tBase + (mk.lineIdx / 4) * staffSpan;
            const np = projectPoint(uMark, tNote);
            const nrX = 1.7 + np.p * 1.9;
            const nrY = 1.0 + np.p * 0.95;
            const stemH = 5.0 + np.p * 5.6;
            ctx.fillStyle = 'rgba(60, 30, 8, 0.38)';
            ctx.beginPath();
            ctx.ellipse(np.x, np.y, nrX, nrY, -0.25, 0, Math.PI * 2);
            ctx.fill();
            const sx = np.x + nrX * 0.82;
            const syTop = np.y - stemH;
            ctx.beginPath();
            ctx.moveTo(sx, np.y);
            ctx.lineTo(sx, syTop);
            ctx.strokeStyle = 'rgba(60, 30, 8, 0.32)';
            ctx.lineWidth = 0.68 + np.p * 0.32;
            ctx.stroke();

            if (prevStemTop && mk.beamed) {
              ctx.beginPath();
              ctx.moveTo(prevStemTop.x, prevStemTop.y);
              ctx.lineTo(sx, syTop);
              ctx.strokeStyle = 'rgba(60, 30, 8, 0.38)';
              ctx.lineWidth = 1.3 + np.p * 0.75;
              ctx.stroke();
              prevStemTop = null;
            } else {
              prevStemTop = mk.beamed ? { x: sx, y: syTop } : null;
            }
          }
        }
      }

      // Active press / hit / hold candlelight wash on this lane
      // Tap hits sweep unmistakably up the full perspective parchment lane in warm concert-hall gold (zero neon),
      // while holds keep a crisp warm glow around the near edge so the solid gold held stem stays razor-sharp!
      const glowAmt = Math.max(this.laneGlow[lane], this.laneHitFlash[lane] * 0.96);
      const hitAmt = this.laneHitFlash[lane] || 0;
      const missAmt = this.laneMissFlash[lane] || 0;
      const isLaneHeld = Boolean(this.activeHolds[lane]);
      if (glowAmt > 0.01) {
        const gGlow = ctx.createLinearGradient(0, Y_FAR, 0, Y_NEAR);
        if (isLaneHeld) {
          gGlow.addColorStop(0, `rgba(255, 212, 108, ${glowAmt * 0.06})`);
          gGlow.addColorStop(0.56, `rgba(255, 206, 92, ${glowAmt * 0.15})`);
          gGlow.addColorStop(0.86, `rgba(255, 230, 142, ${glowAmt * 0.28})`);
          gGlow.addColorStop(1, `rgba(255, 236, 154, ${glowAmt * 0.24})`);
        } else {
          // Luminous warm gold wash up the struck lane that fades cleanly well above the judgment line
          // so the concentric golden halo rings and hit note remain 100% razor-sharp and never covered!
          gGlow.addColorStop(0, `rgba(255, 224, 128, ${glowAmt * 0.08})`);
          gGlow.addColorStop(0.32, `rgba(255, 222, 126, ${glowAmt * 0.16})`);
          gGlow.addColorStop(0.56, `rgba(255, 228, 140, ${glowAmt * 0.17})`);
          gGlow.addColorStop(0.72, `rgba(255, 224, 134, ${glowAmt * 0.06})`);
          gGlow.addColorStop(0.84, `rgba(255, 220, 126, 0)`);
          gGlow.addColorStop(1, `rgba(255, 220, 126, 0)`);
        }
        ctx.fillStyle = gGlow;
        ctx.fillRect(nl.x - 10, Y_FAR - 5, nr.x - nl.x + 20, Y_NEAR - Y_FAR + 15);

        // Luminous central perspective golden light beam + rising resonance wave crests on a tap hit,
        // terminating cleanly above the judgment-line halo so it never washes over the rings or the note!
        if (!isLaneHeld && hitAmt > 0.12) {
          const bfL = projectPoint(u0 + LANE_W_U * 0.16, 0.0);
          const bfR = projectPoint(u1 - LANE_W_U * 0.16, 0.0);
          const bnL = projectPoint(u0 + LANE_W_U * 0.10, 0.74);
          const bnR = projectPoint(u1 - LANE_W_U * 0.10, 0.74);
          const beamG = ctx.createLinearGradient(0, Y_FAR, 0, bnL.y);
          beamG.addColorStop(0, `rgba(255, 232, 146, ${hitAmt * 0.05})`);
          beamG.addColorStop(0.42, `rgba(255, 234, 152, ${hitAmt * 0.12})`);
          beamG.addColorStop(0.72, `rgba(255, 236, 162, ${hitAmt * 0.13})`);
          beamG.addColorStop(0.88, `rgba(255, 230, 148, ${hitAmt * 0.04})`);
          beamG.addColorStop(1, `rgba(255, 228, 140, 0)`);
          ctx.beginPath();
          ctx.moveTo(bfL.x, bfL.y);
          ctx.lineTo(bfR.x, bfR.y);
          ctx.lineTo(bnR.x, bnR.y);
          ctx.lineTo(bnL.x, bnL.y);
          ctx.closePath();
          ctx.fillStyle = beamG;
          ctx.fill();

          // Luminous golden acoustic wavefront bands sweeping cleanly above the judgment-line rings
          for (const waveT of [0.66, 0.46, 0.26]) {
            const wL = projectPoint(u0 + LANE_W_U * 0.04, waveT);
            const wR = projectPoint(u1 - LANE_W_U * 0.04, waveT);
            const wM = projectPoint((u0 + u1) * 0.5, Math.max(0, waveT - 0.05));
            const waveAlpha = hitAmt * (0.20 + waveT * 0.34);
            ctx.beginPath();
            ctx.moveTo(wL.x, wL.y);
            ctx.quadraticCurveTo(wM.x, wM.y, wR.x, wR.y);
            ctx.strokeStyle = `rgba(255, 244, 186, ${waveAlpha})`;
            ctx.lineWidth = (1.3 + waveT * 2.0);
            ctx.shadowColor = 'rgba(255, 206, 76, 0.80)';
            ctx.shadowBlur = 9;
            ctx.stroke();
          }
          ctx.shadowBlur = 0;
        }
      } else if (missAmt > 0.01) {
        // Subtle muted burgundy-umber dim near the judgment line on a missed note (warm hall palette, never neon)
        const mGlow = ctx.createLinearGradient(0, Y_FAR + (Y_NEAR - Y_FAR) * 0.55, 0, Y_NEAR);
        mGlow.addColorStop(0, 'rgba(92, 26, 16, 0)');
        mGlow.addColorStop(1, `rgba(116, 30, 18, ${missAmt * 0.36})`);
        ctx.fillStyle = mGlow;
        ctx.fillRect(nl.x - 10, Y_FAR - 5, nr.x - nl.x + 20, Y_NEAR - Y_FAR + 15);
      }
      ctx.restore();

      // Refined aged-parchment edge contour (soft sepia edge + warm paper catchlight — organic, not a harsh black box)
      ctx.save();
      ctx.beginPath();
      ctx.moveTo(fl.x, fl.y);
      ctx.lineTo(fr.x, fr.y);
      ctx.lineTo(nr.x, nr.y);
      ctx.lineTo(nl.x, nl.y);
      ctx.closePath();
      ctx.strokeStyle = 'rgba(54, 26, 8, 0.54)';
      ctx.lineWidth = 1.35;
      ctx.stroke();

      if (glowAmt > 0.15) {
        if (isLaneHeld) {
          ctx.shadowColor = 'rgba(255, 214, 86, 0.95)';
          ctx.shadowBlur = 16;
          ctx.strokeStyle = `rgba(255, 242, 176, ${0.65 + glowAmt * 0.35})`;
          ctx.lineWidth = 2.4;
          ctx.stroke();
        } else {
          // Taper lane border glow cleanly above the judgment-line halo so it never cuts across the rings or hit note
          const edgeGrad = ctx.createLinearGradient(0, Y_FAR, 0, Y_NEAR);
          edgeGrad.addColorStop(0.00, `rgba(255, 242, 186, ${0.55 + glowAmt * 0.25})`);
          edgeGrad.addColorStop(0.55, `rgba(255, 238, 174, ${0.65 + glowAmt * 0.22})`);
          edgeGrad.addColorStop(0.80, `rgba(255, 228, 148, ${glowAmt * 0.25})`);
          edgeGrad.addColorStop(0.92, 'rgba(255, 224, 140, 0)');
          edgeGrad.addColorStop(1.00, 'rgba(255, 224, 140, 0)');
          ctx.beginPath();
          ctx.moveTo(nl.x, nl.y);
          ctx.lineTo(fl.x, fl.y);
          ctx.lineTo(fr.x, fr.y);
          ctx.lineTo(nr.x, nr.y);
          ctx.shadowColor = 'rgba(255, 210, 86, 0.78)';
          ctx.shadowBlur = 14;
          ctx.strokeStyle = edgeGrad;
          ctx.lineWidth = 2.4;
          ctx.stroke();
        }
      } else {
        ctx.strokeStyle = 'rgba(255, 234, 182, 0.42)';
        ctx.lineWidth = 0.85;
        ctx.stroke();

        // Delicate engraved inner border hairline like printed concert-hall sheet music
        const ifl = projectPoint(u0 + LANE_W_U * 0.022, 0.012);
        const ifr = projectPoint(u1 - LANE_W_U * 0.022, 0.012);
        const inr = projectPoint(u1 - LANE_W_U * 0.022, 0.988);
        const inl = projectPoint(u0 + LANE_W_U * 0.022, 0.988);
        ctx.beginPath();
        ctx.moveTo(ifl.x, ifl.y);
        ctx.lineTo(ifr.x, ifr.y);
        ctx.lineTo(inr.x, inr.y);
        ctx.lineTo(inl.x, inl.y);
        ctx.closePath();
        ctx.strokeStyle = 'rgba(78, 42, 14, 0.26)';
        ctx.lineWidth = 0.7;
        ctx.stroke();
      }
      ctx.restore();
    }
  }

  _renderPenguin(ctx) {
    const centerX = W * 0.5;
    const feetY = 403;
    const targetH = 330;

    const hasActiveHold = this.activeHolds.some(Boolean);
    const missAmt = Math.max(0, Math.min(1, this.penguinMiss || 0));
    const pulseAmt = Math.max(0, Math.min(1, this.penguinPulse || 0));

    // Unmistakable, readable-at-a-glance musical pose on hit/hold vs dramatic recoil crouch on miss
    const hitLift = hasActiveHold
      ? 12 + Math.sin(pulseAmt * Math.PI) * 5
      : Math.sin(pulseAmt * Math.PI) * 26;
    const missEase = Math.pow(missAmt, 0.72);
    const missDrop = missEase * 12;
    const missTilt = -this.penguinMissDir * 0.34 * missEase;
    const missShiftX = -this.penguinMissDir * 42 * missEase;
    const hitShiftX = this.penguinLean * 175;

    const swayAngle =
      Math.sin(this.penguinSwayPhase) * 0.02 +
      this.penguinLean +
      pulseAmt * 0.068 * (this.penguinLean >= 0 ? 1 : -1) +
      missTilt;
    const bounceY = -hitLift + missDrop;
    const scaleX = 1 - pulseAmt * 0.022 + (hasActiveHold ? 0.02 : 0) + missEase * 0.165;
    const scaleY = 1 + pulseAmt * 0.092 + (hasActiveHold ? 0.045 : 0) - missEase * 0.215;

    // Warm golden concert-hall soloist spotlight beam & aura intensifying vividly when playing or sustaining
    const glowStrength = Math.max(this.penguinGlow, hasActiveHold ? 0.96 : 0) * (1 - missAmt);
    if (glowStrength > 0.02) {
      ctx.save();
      // Soft feathered volumetric overhead theater soloist spotlight (zero hard polygon edges!)
      const beamX = centerX + hitShiftX;
      ctx.save();
      ctx.translate(beamX, 170);
      ctx.scale(1.0, 1.85);
      const softBeam = ctx.createRadialGradient(0, 0, 22, 0, 0, 235);
      softBeam.addColorStop(0.0, `rgba(255, 240, 174, ${glowStrength * 0.34})`);
      softBeam.addColorStop(0.45, `rgba(255, 212, 108, ${glowStrength * 0.18})`);
      softBeam.addColorStop(0.80, `rgba(255, 194, 78, ${glowStrength * 0.05})`);
      softBeam.addColorStop(1.0, 'rgba(255, 182, 68, 0)');
      ctx.fillStyle = softBeam;
      ctx.beginPath();
      ctx.arc(0, 0, 235, 0, Math.PI * 2);
      ctx.fill();
      ctx.restore();

      const aura = ctx.createRadialGradient(beamX, feetY - targetH * 0.54, 24, beamX, feetY - targetH * 0.54, 285);
      aura.addColorStop(0, `rgba(255, 240, 168, ${glowStrength * 0.64})`);
      aura.addColorStop(0.45, `rgba(255, 204, 92, ${glowStrength * 0.30})`);
      aura.addColorStop(1, 'rgba(255, 182, 68, 0)');
      ctx.fillStyle = aura;
      ctx.beginPath();
      ctx.arc(beamX, feetY - targetH * 0.54, 285, 0, Math.PI * 2);
      ctx.fill();

      // Bold concentric golden acoustic sound-wave arcs radiating symmetrically behind the musician
      const waveY = feetY - targetH * 0.60 + bounceY * 0.5;
      for (const side of [-1, 1]) {
        for (let k = 0; k < 3; k++) {
          const r = 108 + k * 38 + (1 - glowStrength) * 18;
          const a = glowStrength * (0.86 - k * 0.19);
          ctx.beginPath();
          if (side === -1) {
            ctx.arc(beamX - 16, waveY, r, Math.PI * 0.68, Math.PI * 1.32);
          } else {
            ctx.arc(beamX + 16, waveY, r, -Math.PI * 0.32, Math.PI * 0.32);
          }
          ctx.strokeStyle = `rgba(255, 234, 144, ${a})`;
          ctx.lineWidth = 4.4 - k * 0.9;
          ctx.lineCap = 'round';
          ctx.shadowColor = 'rgba(255, 198, 68, 0.95)';
          ctx.shadowBlur = 15;
          ctx.stroke();
        }
      }
      ctx.restore();
    } else if (missAmt > 0.04) {
      // Dramatic warm-burgundy stage-spotlight falter behind the stumbling penguin (dignified, never neon)
      ctx.save();
      const dimAura = ctx.createRadialGradient(centerX + missShiftX, feetY - targetH * 0.50, 26, centerX + missShiftX, feetY - targetH * 0.50, 275);
      dimAura.addColorStop(0, `rgba(138, 34, 18, ${missEase * 0.52})`);
      dimAura.addColorStop(0.55, `rgba(56, 14, 8, ${missEase * 0.30})`);
      dimAura.addColorStop(1, 'rgba(20, 8, 6, 0)');
      ctx.fillStyle = dimAura;
      ctx.beginPath();
      ctx.arc(centerX + missShiftX, feetY - targetH * 0.50, 275, 0, Math.PI * 2);
      ctx.fill();
      ctx.restore();
    }

    // Grounded soft floor shadow under penguin feet (shrinks visibly on jump, widens strongly on crouch recoil)
    ctx.save();
    const shadowX = centerX + hitShiftX + missShiftX;
    const shadowScale = 1 - Math.min(0.28, hitLift * 0.008) + missEase * 0.22;
    const sh = ctx.createRadialGradient(shadowX, feetY - 4, 10, shadowX, feetY - 4, 102 * shadowScale);
    sh.addColorStop(0, 'rgba(22, 9, 2, 0.62)');
    sh.addColorStop(0.65, 'rgba(22, 9, 2, 0.28)');
    sh.addColorStop(1, 'rgba(22, 9, 2, 0)');
    ctx.fillStyle = sh;
    ctx.beginPath();
    ctx.ellipse(shadowX, feetY - 4, 102 * shadowScale, 24 * shadowScale, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();

    if (!this.penguinImg || !this.penguinImg.complete || this.penguinImg.naturalWidth === 0) return;

    const aspect = this.penguinImg.naturalWidth / this.penguinImg.naturalHeight;
    const drawH = targetH;
    const drawW = drawH * aspect;

    ctx.save();
    ctx.translate(centerX + hitShiftX + missShiftX, feetY + bounceY);
    ctx.rotate(swayAngle);
    ctx.scale(scaleX, scaleY);

    ctx.drawImage(this.penguinImg, -drawW / 2, -drawH, drawW, drawH);

    // Draw equipped costumes using exact pixel-calibrated per-instrument anchors
    this._renderPenguinCostumes(ctx, drawW, drawH);

    ctx.restore();

    // Unmistakable, enlarged musical miss reaction around the recoiling penguin (cleanly outside head & above lanes, zero text HUD!)
    if (missAmt > 0.08) {
      ctx.save();
      const side = -this.penguinMissDir;
      const bodyCx = centerX + missShiftX;
      // Compute the TRUE tilted & crouched head center (since the penguin pivots at its feet!)
      const headDist = targetH * scaleY * 0.76;
      const headCx = bodyCx + Math.sin(swayAngle) * headDist;
      const headCy = feetY + bounceY - Math.cos(swayAngle) * headDist;
      ctx.globalAlpha = Math.min(1, missEase * 1.15);

      // 1. Bold startled-recoil motion swooshes framing CLEARLY OUTSIDE the tilted hat & shoulder
      ctx.save();
      ctx.lineCap = 'round';
      const arcCx = headCx + side * 14;
      const arcCy = headCy + 24;
      for (let m = 0; m < 3; m++) {
        const arcR = 116 + m * 22;
        const a0 = side > 0 ? -Math.PI * 0.28 : Math.PI * 0.72;
        const a1 = side > 0 ? Math.PI * 0.24 : Math.PI * 1.28;
        ctx.beginPath();
        ctx.arc(arcCx, arcCy, arcR, a0, a1);
        ctx.strokeStyle = 'rgba(24, 8, 4, 0.84)';
        ctx.lineWidth = 8.4 - m * 1.5;
        ctx.stroke();

        ctx.beginPath();
        ctx.arc(arcCx, arcCy, arcR, a0, a1);
        ctx.strokeStyle = m === 0 ? 'rgba(255, 228, 198, 0.96)' : m === 1 ? 'rgba(238, 148, 108, 0.84)' : 'rgba(208, 96, 66, 0.64)';
        ctx.lineWidth = 4.2 - m * 0.85;
        ctx.shadowColor = 'rgba(192, 62, 34, 0.82)';
        ctx.shadowBlur = 12;
        ctx.stroke();
      }
      ctx.restore();

      // 2. Enlarged jagged off-key dissonance waves cleanly OUTSIDE the outer recoil arcs
      const cueX = headCx + side * 184;
      const cueY = headCy + 14;
      ctx.lineCap = 'round';
      ctx.lineJoin = 'round';

      for (let w = 0; w < 2; w++) {
        const wy = cueY + 12 + w * 28;
        const wx = cueX + w * side * 10;
        const drawZig = () => {
          ctx.beginPath();
          ctx.moveTo(wx - 30, wy + 3);
          ctx.lineTo(wx - 15, wy - 13);
          ctx.lineTo(wx, wy + 10);
          ctx.lineTo(wx + 15, wy - 12);
          ctx.lineTo(wx + 30, wy + 4);
        };
        drawZig();
        ctx.strokeStyle = 'rgba(24, 8, 4, 0.88)';
        ctx.lineWidth = 8.8;
        ctx.shadowBlur = 0;
        ctx.stroke();

        drawZig();
        ctx.strokeStyle = w === 0 ? '#ffe6cc' : '#eb9872';
        ctx.lineWidth = 4.2;
        ctx.shadowColor = 'rgba(196, 64, 38, 0.84)';
        ctx.shadowBlur = 12;
        ctx.stroke();
      }

      // 3. Large sculpted classical quarter-rest mark cleanly above & outside the tilted fedora
      const restX = headCx + side * 144;
      const restY = headCy - 56;
      ctx.save();
      ctx.translate(restX, restY);
      ctx.rotate(side * 0.20);
      ctx.scale(1.38, 1.38);

      const restHalo = ctx.createRadialGradient(0, 0, 4, 0, 0, 42);
      restHalo.addColorStop(0, 'rgba(168, 46, 24, 0.66)');
      restHalo.addColorStop(1, 'rgba(168, 46, 24, 0)');
      ctx.fillStyle = restHalo;
      ctx.beginPath();
      ctx.arc(0, 0, 42, 0, Math.PI * 2);
      ctx.fill();

      const drawRestPath = () => {
        ctx.beginPath();
        ctx.moveTo(-6, -24);
        ctx.lineTo(9, -8);
        ctx.lineTo(-5, 5);
        ctx.lineTo(10, 20);
        ctx.quadraticCurveTo(-7, 16, -6, 26);
        ctx.quadraticCurveTo(0, 33, 9, 28);
      };
      drawRestPath();
      ctx.strokeStyle = 'rgba(26, 8, 4, 0.92)';
      ctx.lineWidth = 9.4;
      ctx.shadowBlur = 0;
      ctx.stroke();

      drawRestPath();
      ctx.strokeStyle = '#ffe8ce';
      ctx.lineWidth = 4.6;
      ctx.shadowColor = 'rgba(226, 88, 52, 0.95)';
      ctx.shadowBlur = 14;
      ctx.stroke();
      ctx.restore();

      // 4. Three bold startled radial jolt spikes popping cleanly off the opposite upper corner of the tilted fedora
      ctx.save();
      const joltBaseX = headCx - side * 74;
      const joltBaseY = headCy - 46;
      const ticks = [
        { ang: -Math.PI * 0.80, len: 28 },
        { ang: -Math.PI * 0.63, len: 36 },
        { ang: -Math.PI * 0.46, len: 26 },
      ];
      for (const tk of ticks) {
        const a = side > 0 ? tk.ang : Math.PI - tk.ang;
        const x1 = joltBaseX + Math.cos(a) * 18;
        const y1 = joltBaseY + Math.sin(a) * 18;
        const x2 = joltBaseX + Math.cos(a) * (18 + tk.len);
        const y2 = joltBaseY + Math.sin(a) * (18 + tk.len);
        ctx.beginPath();
        ctx.moveTo(x1, y1);
        ctx.lineTo(x2, y2);
        ctx.strokeStyle = 'rgba(24, 8, 4, 0.90)';
        ctx.lineWidth = 8.6;
        ctx.shadowBlur = 0;
        ctx.stroke();

        ctx.beginPath();
        ctx.moveTo(x1, y1);
        ctx.lineTo(x2, y2);
        ctx.strokeStyle = '#ffebd4';
        ctx.lineWidth = 4.2;
        ctx.shadowColor = 'rgba(206, 72, 40, 0.88)';
        ctx.shadowBlur = 10;
        ctx.stroke();
      }
      ctx.restore();

      ctx.restore();
    }
  }

  _renderPenguinCostumes(ctx, drawW, drawH) {
    const eq = this.equipped || {};
    const anchors = PENGUIN_ANCHORS[this.instrumentId] || PENGUIN_ANCHORS.flute;
    const order = ['scarf', 'bowtie', 'monocle', 'baton', 'hat'];

    for (const key of order) {
      if (!eq[key]) continue;
      const img = this.costumeImgs[key];
      const a = anchors[key];
      if (!a || !img || !img.complete || !img.naturalWidth) continue;

      const ch = drawH * a.h;
      const cw = ch * (img.naturalWidth / img.naturalHeight);
      const ax = -drawW / 2 + drawW * a.x;
      const ay = -drawH + drawH * a.y;

      ctx.save();
      ctx.translate(ax, ay);
      if (a.rot) ctx.rotate((a.rot * Math.PI) / 180);
      ctx.shadowColor = 'rgba(0, 0, 0, 0.42)';
      ctx.shadowBlur = 6;
      ctx.shadowOffsetY = 2;
      ctx.drawImage(img, -cw / 2, -ch / 2, cw, ch);
      ctx.restore();
    }
  }

  _renderJudgmentLine(ctx) {
    const xL = 118;
    const xR = 1162;
    const y = Y_NEAR;

    ctx.save();
    // Tight, warm candlelit golden-amber floor bloom hugging the judgment bar (matching refs/play-approved.jpg without yellowing the score paper)
    ctx.save();
    ctx.translate((xL + xR) * 0.5, y);
    ctx.scale(1.0, 0.062);
    const bloomR = (xR - xL) * 0.54;
    const bloom = ctx.createRadialGradient(0, 0, 18, 0, 0, bloomR);
    bloom.addColorStop(0, 'rgba(246, 184, 66, 0.34)');
    bloom.addColorStop(0.42, 'rgba(232, 154, 44, 0.18)');
    bloom.addColorStop(0.76, 'rgba(206, 122, 28, 0.06)');
    bloom.addColorStop(1, 'rgba(196, 112, 22, 0)');
    ctx.fillStyle = bloom;
    ctx.beginPath();
    ctx.arc(0, 0, bloomR, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();

    // Secondary tight warm-amber strip halo right along the bar edges
    ctx.save();
    const stripHalo = ctx.createLinearGradient(0, y - 14, 0, y + 14);
    stripHalo.addColorStop(0, 'rgba(242, 170, 56, 0)');
    stripHalo.addColorStop(0.38, 'rgba(248, 186, 70, 0.18)');
    stripHalo.addColorStop(0.5, 'rgba(255, 214, 114, 0.34)');
    stripHalo.addColorStop(0.62, 'rgba(248, 186, 70, 0.18)');
    stripHalo.addColorStop(1, 'rgba(242, 170, 56, 0)');
    ctx.fillStyle = stripHalo;
    ctx.beginPath();
    ctx.roundRect(xL - 8, y - 14, xR - xL + 16, 28, 14);
    ctx.fill();
    ctx.restore();

    // Soft grounded shadow directly beneath the sculpted golden rod
    ctx.beginPath();
    ctx.roundRect(xL + 2, y + 3.8, xR - xL - 4, 5.0, 2.5);
    ctx.fillStyle = 'rgba(22, 8, 1, 0.50)';
    ctx.fill();

    // Outer bronze-gold sculpted bar matching refs/play-approved.jpg
    ctx.shadowColor = 'rgba(255, 192, 58, 0.98)';
    ctx.shadowBlur = 26;
    const barGrad = ctx.createLinearGradient(0, y - 5.0, 0, y + 5.6);
    barGrad.addColorStop(0, '#fff5c2');
    barGrad.addColorStop(0.28, '#fac446');
    barGrad.addColorStop(0.68, '#c67814');
    barGrad.addColorStop(1, '#6c3405');

    ctx.beginPath();
    ctx.roundRect(xL, y - 4.8, xR - xL, 9.6, 4.8);
    ctx.fillStyle = barGrad;
    ctx.fill();

    // Inner bright warm-gold luminous specular filament
    ctx.shadowColor = 'rgba(255, 224, 118, 0.95)';
    ctx.shadowBlur = 12;
    ctx.beginPath();
    ctx.roundRect(xL + 5, y - 1.9, xR - xL - 10, 3.0, 1.5);
    ctx.fillStyle = 'rgba(255, 250, 214, 0.96)';
    ctx.fill();

    // Subtle warm end-cap sheen matching refs/play-approved.jpg (sleek rounded bar ends, no bulbous dots)
    for (const capX of [xL + 4, xR - 4]) {
      const capG = ctx.createRadialGradient(capX, y, 0.5, capX, y, 7.5);
      capG.addColorStop(0, 'rgba(255, 248, 212, 0.42)');
      capG.addColorStop(0.55, 'rgba(255, 206, 82, 0.18)');
      capG.addColorStop(1, 'rgba(255, 188, 56, 0)');
      ctx.fillStyle = capG;
      ctx.beginPath();
      ctx.arc(capX, y, 7.5, 0, Math.PI * 2);
      ctx.fill();
    }

    // Per-lane hit & hold luminous judgment-line contact flare
    for (let lane = 0; lane < 4; lane++) {
      const flash = Math.max(this.laneHitFlash[lane], this.lanePressed[lane] ? 0.55 : 0);
      if (flash <= 0.02) continue;
      const { u0, u1, uMid } = laneBoundsU(lane);
      const pL = projectPoint(u0, 1.0);
      const pR = projectPoint(u1, 1.0);
      const pM = projectPoint(uMid, 1.0);
      const isHolding = Boolean(this.activeHolds[lane]);

      // Radiant lane-segment surge directly along the gold judgment line
      const segGrad = ctx.createLinearGradient(pL.x, y, pR.x, y);
      segGrad.addColorStop(0, 'rgba(255, 245, 195, 0)');
      segGrad.addColorStop(0.16, `rgba(255, 236, 152, ${flash * 0.92})`);
      segGrad.addColorStop(0.5, `rgba(255, 254, 238, ${Math.min(1, flash * 1.15)})`);
      segGrad.addColorStop(0.84, `rgba(255, 236, 152, ${flash * 0.92})`);
      segGrad.addColorStop(1, 'rgba(255, 245, 195, 0)');

      ctx.shadowColor = isHolding ? 'rgba(255, 224, 96, 1)' : 'rgba(255, 212, 76, 1)';
      ctx.shadowBlur = isHolding ? 34 : 32;
      ctx.fillStyle = segGrad;
      ctx.beginPath();
      ctx.roundRect(pL.x - 12, y - 9, pR.x - pL.x + 24, 18, 9);
      ctx.fill();

      // Core starburst jewel centered on the hit point (warm golden glow without washing out the concentric halo rings)
      const orbR = isHolding ? 46 : 36;
      const orbG = ctx.createRadialGradient(pM.x, y, 2, pM.x, y, orbR);
      orbG.addColorStop(0, `rgba(255, 248, 214, ${Math.min(1, flash * (isHolding ? 0.92 : 0.72))})`);
      orbG.addColorStop(0.38, `rgba(250, 206, 92, ${flash * (isHolding ? 0.72 : 0.50)})`);
      orbG.addColorStop(0.75, `rgba(232, 152, 34, ${flash * 0.24})`);
      orbG.addColorStop(1, 'rgba(230, 150, 36, 0)');
      ctx.fillStyle = orbG;
      ctx.beginPath();
      ctx.ellipse(pM.x, y, orbR * 1.55, orbR * 0.54, 0, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.restore();
  }

  _renderRipples(ctx) {
    for (const r of this.ripples) {
      const k = r.age / r.maxAge;
      const alpha = Math.pow(1 - k, 1.28);
      const maxRx = r.strong ? 204 : r.isMiss ? 108 : 88;
      const rx = 34 + k * maxRx;
      const ry = rx * 0.36;

      ctx.save();
      if (r.isMiss) {
        const pool = ctx.createRadialGradient(r.x, r.y, 4, r.x, r.y, rx);
        pool.addColorStop(0, `rgba(148, 48, 32, ${alpha * 0.42})`);
        pool.addColorStop(0.6, `rgba(96, 28, 18, ${alpha * 0.20})`);
        pool.addColorStop(1, 'rgba(60, 16, 10, 0)');
        ctx.fillStyle = pool;
        ctx.beginPath();
        ctx.ellipse(r.x, r.y, rx, ry, 0, 0, Math.PI * 2);
        ctx.fill();

        ctx.setLineDash([12, 9]);
        ctx.strokeStyle = `rgba(186, 86, 66, ${alpha * 0.85})`;
        ctx.lineWidth = 2.6;
        ctx.beginPath();
        ctx.ellipse(r.x, r.y, rx * 0.82, ry * 0.82, 0, 0, Math.PI * 2);
        ctx.stroke();
        ctx.setLineDash([]);
        ctx.restore();
        continue;
      }

      const pool = ctx.createRadialGradient(r.x, r.y, 4, r.x, r.y, rx);
      pool.addColorStop(0, `rgba(255, 224, 134, ${alpha * (r.strong ? 0.22 : 0.16)})`);
      pool.addColorStop(0.52, `rgba(242, 168, 52, ${alpha * (r.strong ? 0.12 : 0.08)})`);
      pool.addColorStop(1, 'rgba(230, 148, 36, 0)');
      ctx.fillStyle = pool;
      ctx.beginPath();
      ctx.ellipse(r.x, r.y, rx, ry, 0, 0, Math.PI * 2);
      ctx.fill();

      // Crisp expanding concentric ripple rings (1 clean ring per ripple so stacked ripples never blur into a puddle)
      const lw = (r.strong ? 2.4 : 1.7) * (1 - k * 0.28);

      ctx.beginPath();
      ctx.ellipse(r.x, r.y, rx, ry, 0, 0, Math.PI * 2);
      ctx.shadowBlur = 0;
      ctx.strokeStyle = `rgba(116, 52, 6, ${alpha * 0.42})`;
      ctx.lineWidth = lw + 1.8;
      ctx.stroke();

      ctx.beginPath();
      ctx.ellipse(r.x, r.y, rx, ry, 0, 0, Math.PI * 2);
      ctx.strokeStyle = `rgba(255, 236, 164, ${alpha * 0.88})`;
      ctx.lineWidth = lw;
      ctx.shadowColor = 'rgba(248, 178, 48, 0.92)';
      ctx.shadowBlur = 10;
      ctx.stroke();
      ctx.restore();
    }
  }

  _renderNotes(ctx) {
    const visible = [];
    for (const n of this.notes) {
      if (n.state === 'hit' || n.state === 'missed') continue;
      const tHead = 1 - (n.hitTime - this.songTime) / APPROACH_SEC;
      const tTail = n.isHold ? 1 - (n.endTime - this.songTime) / APPROACH_SEC : tHead;
      if (tHead < -0.02 && tTail < -0.02) continue;
      if (tTail > 1.14) continue;
      visible.push({ note: n, tHead, tTail });
    }
    visible.sort((a, b) => a.tHead - b.tHead);

    for (const item of visible) {
      const { note, tHead, tTail } = item;
      const { u0, u1, uMid } = laneBoundsU(note.lane);
      const clampedHead = note.state === 'holding' ? 1.0 : tHead;
      const isHolding = note.state === 'holding';

      if (clampedHead >= 0 && clampedHead <= 1.1) {
        // Quick crisp entry fade-in (0 -> 0.015) so far notes on the sheet are 100% solid deep amber gold, never pale/ghostly
        const fadeIn = Math.min(1, clampedHead / 0.015);
        const fadeOut = clampedHead > 1.0 ? Math.max(0, 1 - (clampedHead - 1.0) / 0.1) : 1;
        if (note.isHold) {
          this._drawDimensionalLongNote(ctx, u0, u1, uMid, clampedHead, tTail, fadeIn * fadeOut, isHolding);
        } else {
          const pt = projectPoint(uMid, clampedHead);
          this._drawDimensionalGoldenNote(ctx, pt.x, pt.y, pt.scale, note.noteType, fadeIn * fadeOut, false, false);
        }
      }
    }

    // Recently hit short notes sit right on the judgment line inside crisp concentric golden halo rings
    // matched directly to refs/play-approved.jpg, keeping the existing hit sparkles around them!
    for (const hn of this.hitNotes) {
      const k = hn.age / hn.maxAge;
      const noteAlpha = k < 0.55 ? 1.0 : Math.max(0, 1 - (k - 0.55) / 0.45);
      const haloAlpha = Math.pow(Math.max(0, 1 - k), 0.72);
      const { uMid } = laneBoundsU(hn.lane);
      const pt = projectPoint(uMid, 1.0);
      const s = pt.scale;

      // 1. Crisp concentric golden halo rings centered around the note on the judgment line (matching refs/play-approved.jpg)
      ctx.save();
      ctx.globalAlpha = haloAlpha;
      const expand = 0.94 + k * 0.22;

      // Warm golden floor pool directly beneath the concentric rings
      const floorGlow = ctx.createRadialGradient(pt.x, pt.y, 4, pt.x, pt.y, 126 * s * expand);
      floorGlow.addColorStop(0, 'rgba(255, 224, 126, 0.52)');
      floorGlow.addColorStop(0.38, 'rgba(244, 174, 52, 0.28)');
      floorGlow.addColorStop(0.74, 'rgba(218, 134, 28, 0.10)');
      floorGlow.addColorStop(1, 'rgba(206, 120, 20, 0)');
      ctx.fillStyle = floorGlow;
      ctx.beginPath();
      ctx.ellipse(pt.x, pt.y, 126 * s * expand, 48 * s * expand, 0, 0, Math.PI * 2);
      ctx.fill();

      // 5 distinct, cleanly separated luminous perspective concentric golden rings matching refs/play-approved.jpg
      const ringSpecs = [
        { r: 30, lw: 2.6, stroke: 'rgba(255, 250, 224, 0.98)', under: 0.28 },
        { r: 49, lw: 2.6, stroke: 'rgba(255, 238, 170, 0.96)', under: 0.24 },
        { r: 70, lw: 2.3, stroke: 'rgba(255, 218, 124, 0.90)', under: 0.20 },
        { r: 93, lw: 1.9, stroke: 'rgba(250, 192, 88, 0.76)', under: 0.15 },
        { r: 117, lw: 1.5, stroke: 'rgba(240, 168, 62, 0.52)', under: 0.10 },
      ];
      for (const spec of ringSpecs) {
        const rx = spec.r * s * expand;
        const ry = rx * 0.38;

        // Subtle warm-amber contrast bed so each glowing ring separates cleanly over the illuminated lane
        ctx.beginPath();
        ctx.ellipse(pt.x, pt.y, rx, ry, 0, 0, Math.PI * 2);
        ctx.shadowBlur = 0;
        ctx.strokeStyle = `rgba(110, 50, 6, ${spec.under})`;
        ctx.lineWidth = spec.lw + 1.8;
        ctx.stroke();

        // Luminous golden-amber ring matching refs/play-approved.jpg
        ctx.beginPath();
        ctx.ellipse(pt.x, pt.y, rx, ry, 0, 0, Math.PI * 2);
        ctx.strokeStyle = spec.stroke;
        ctx.lineWidth = spec.lw;
        ctx.shadowColor = 'rgba(255, 198, 66, 0.98)';
        ctx.shadowBlur = 12;
        ctx.stroke();
      }
      ctx.restore();

      // 2. The hit note itself still sitting cleanly on the judgment line (exact same size — never enlarged!)
      if (noteAlpha > 0.01) {
        this._drawDimensionalGoldenNote(ctx, pt.x, pt.y, pt.scale, hn.noteType, noteAlpha, false, false);
      }
    }

    // Recently missed notes keep the EXACT same gold color and note shape as before the miss
    // (including full stem & open flag for missed long notes), gently slipping past the judgment line.
    for (const m of this.missedNotes) {
      const k = m.age / m.maxAge;
      const alpha = Math.max(0, 1 - Math.pow(k, 1.65)) * 0.96;
      const tSlip = Math.min(1.06, m.tHead + k * 0.038);
      const { u0, u1, uMid } = laneBoundsU(m.lane);
      if (m.isHold) {
        const tTailSlip = Math.max(0.0, tSlip - Math.max(0.28, m.spanT || 0.48));
        this._drawDimensionalLongNote(ctx, u0, u1, uMid, tSlip, tTailSlip, alpha, false, true);
      } else {
        const pt = projectPoint(uMid, tSlip);
        ctx.save();
        ctx.translate(pt.x, pt.y);
        ctx.rotate((m.lane < 2 ? -1 : 1) * (0.10 + k * 0.14));
        ctx.translate(-pt.x, -pt.y);
        this._drawDimensionalGoldenNote(ctx, pt.x, pt.y, pt.scale, m.noteType, alpha, false, false);
        ctx.restore();
      }
    }
  }

  // Sculptural sweeping calligraphic golden eighth-note FLAG calibrated to refs/play-approved.jpg.
  // Rises to a crisp pointed crest at the top of the stem, swells into a fuller sculpted dimensional gold shoulder,
  // sweeps openly outward & down-right, and tapers to a delicate golden tip with warm backlit rim highlights.
  // For missed long notes (isMissed === true), preserves the exact verified open flag geometry, scale, and style unaltered.
  _drawClassicGoldFlag(ctx, stemX, stemTopY, stemW, scale, isHolding, isMissed = false, widthMul = 1.0, yOffset = 0) {
    const hw = stemW * 0.5;
    const leftX = stemX - hw;
    const rightX = stemX + hw;
    const y0 = stemTopY + yOffset * scale;
    const w = scale * widthMul;
    const h = scale;

    if (isMissed) {
      // Exact preserved missed long note open flag (verified in Review 07:35 & 07:41 — do NOT redraw, resize or restyle!)
      const flagGrad = ctx.createLinearGradient(leftX, y0, rightX + 42 * w, y0 + 58 * h);
      flagGrad.addColorStop(0, '#fce086');
      flagGrad.addColorStop(0.24, '#da921e');
      flagGrad.addColorStop(0.62, '#914807');
      flagGrad.addColorStop(1, '#5d2603');

      const buildPreservedFlagPath = () => {
        ctx.beginPath();
        ctx.moveTo(leftX + hw * 0.16, y0 + 0.5 * h);
        ctx.quadraticCurveTo(stemX + hw * 0.45, y0 - 2.8 * h, rightX + 6.0 * w, y0 + 3.0 * h);
        ctx.bezierCurveTo(
          rightX + 24 * w, y0 + 13.5 * h,
          rightX + 43 * w, y0 + 27 * h,
          rightX + 39.5 * w, y0 + 49 * h
        );
        ctx.bezierCurveTo(
          rightX + 37.5 * w, y0 + 58 * h,
          rightX + 28.5 * w, y0 + 65.5 * h,
          rightX + 20.0 * w, y0 + 68.5 * h
        );
        ctx.bezierCurveTo(
          rightX + 28.5 * w, y0 + 58.5 * h,
          rightX + 31.5 * w, y0 + 45.5 * h,
          rightX + 26.0 * w, y0 + 34.5 * h
        );
        ctx.bezierCurveTo(
          rightX + 19.5 * w, y0 + 24.0 * h,
          rightX + 7.5 * w, y0 + 18.5 * h,
          leftX + hw * 0.45, y0 + 17.8 * h
        );
        ctx.closePath();
      };

      ctx.save();
      ctx.shadowColor = 'rgba(255, 204, 82, 0.62)';
      ctx.shadowBlur = 9;
      ctx.shadowOffsetX = 0;
      ctx.shadowOffsetY = 2;

      buildPreservedFlagPath();
      ctx.fillStyle = flagGrad;
      ctx.fill();

      ctx.shadowColor = 'transparent';
      ctx.shadowBlur = 0;
      ctx.shadowOffsetX = 0;
      ctx.shadowOffsetY = 0;

      ctx.save();
      buildPreservedFlagPath();
      ctx.clip();
      const innerShine = ctx.createLinearGradient(rightX + 2 * w, y0 + 8 * h, rightX + 38 * w, y0 + 52 * h);
      innerShine.addColorStop(0, 'rgba(255, 238, 160, 0.46)');
      innerShine.addColorStop(0.55, 'rgba(236, 158, 38, 0.16)');
      innerShine.addColorStop(1, 'rgba(66, 26, 2, 0.24)');
      ctx.fillStyle = innerShine;
      ctx.fillRect(leftX - 4, y0 - 8, 58 * w, 84 * h);
      ctx.restore();

      ctx.beginPath();
      ctx.moveTo(stemX + hw * 0.25, y0 - 0.8 * h);
      ctx.quadraticCurveTo(rightX + 6.0 * w, y0 + 3.0 * h, rightX + 17 * w, y0 + 10.5 * h);
      ctx.bezierCurveTo(
        rightX + 30.5 * w, y0 + 19.5 * h,
        rightX + 42.5 * w, y0 + 32 * h,
        rightX + 39.0 * w, y0 + 49 * h
      );
      ctx.bezierCurveTo(
        rightX + 37.0 * w, y0 + 57.5 * h,
        rightX + 28.5 * w, y0 + 64.5 * h,
        rightX + 21.0 * w, y0 + 67.8 * h
      );
      ctx.strokeStyle = 'rgba(255, 242, 180, 0.94)';
      ctx.lineWidth = 1.65 * scale;
      ctx.lineCap = 'round';
      ctx.stroke();

      ctx.beginPath();
      ctx.moveTo(rightX + 1.5 * w, y0 + 18.8 * h);
      ctx.bezierCurveTo(
        rightX + 16.5 * w, y0 + 23.2 * h,
        rightX + 28.0 * w, y0 + 32.5 * h,
        rightX + 28.5 * w, y0 + 45.5 * h
      );
      ctx.strokeStyle = 'rgba(255, 230, 146, 0.64)';
      ctx.lineWidth = 1.05 * scale;
      ctx.lineCap = 'round';
      ctx.stroke();

      ctx.restore();
      return;
    }

    // Luminous metallic amber-gold face calibrated directly to refs/play-approved.jpg:
    // rich luminous warm amber with crisp sunlit rim & burnished bronze depth — never muddy brown, never pale yellow!
    const fw = w * 0.76;
    const fh = h * 0.76;
    const flagGrad = ctx.createLinearGradient(leftX, y0 - 2 * fh, rightX + 54 * fw, y0 + 82 * fh);
    if (isHolding) {
      flagGrad.addColorStop(0.00, '#fff7cc');
      flagGrad.addColorStop(0.20, '#fac868');
      flagGrad.addColorStop(0.50, '#de9434');
      flagGrad.addColorStop(0.80, '#a85e18');
      flagGrad.addColorStop(1.00, '#f2b85c');
    } else {
      flagGrad.addColorStop(0.00, '#ecaa48');
      flagGrad.addColorStop(0.22, '#c6781f');
      flagGrad.addColorStop(0.50, '#964f0d');
      flagGrad.addColorStop(0.76, '#672f04');
      flagGrad.addColorStop(1.00, '#b66c1d');
    }

    const buildFlagPath = () => {
      ctx.beginPath();
      // Smooth rounded cast-gold dome directly atop the stem (zero triangular wedge, zero hard seam),
      // swelling into a generous, full-bodied sweeping open flag that opens cleanly downward rather than curling tightly
      ctx.moveTo(leftX + hw * 0.04, y0 + 18.0 * fh);
      ctx.lineTo(leftX + hw * 0.04, y0 + 2.5 * fh);
      ctx.quadraticCurveTo(leftX + hw * 0.08, y0 - 4.8 * fh, stemX + hw * 0.42, y0 - 3.6 * fh);
      ctx.bezierCurveTo(
        rightX + 9.5 * fw, y0 + 5.5 * fh,
        rightX + 26.0 * fw, y0 + 18.5 * fh,
        rightX + 43.0 * fw, y0 + 34.0 * fh
      );
      ctx.bezierCurveTo(
        rightX + 56.5 * fw, y0 + 47.0 * fh,
        rightX + 56.0 * fw, y0 + 68.0 * fh,
        rightX + 44.5 * fw, y0 + 82.0 * fh
      );
      ctx.bezierCurveTo(
        rightX + 38.0 * fw, y0 + 89.5 * fh,
        rightX + 30.5 * fw, y0 + 93.5 * fh,
        rightX + 24.5 * fw, y0 + 94.8 * fh
      );
      ctx.bezierCurveTo(
        rightX + 34.5 * fw, y0 + 84.0 * fh,
        rightX + 40.5 * fw, y0 + 69.0 * fh,
        rightX + 35.8 * fw, y0 + 54.5 * fh
      );
      ctx.bezierCurveTo(
        rightX + 30.5 * fw, y0 + 40.0 * fh,
        rightX + 15.5 * fw, y0 + 33.0 * fh,
        leftX + hw * 0.45, y0 + 33.5 * fh
      );
      ctx.closePath();
    };

    ctx.save();
    // Warm backlit amber-gold halo matching refs/play-approved.jpg
    ctx.shadowColor = isHolding ? 'rgba(255, 206, 82, 0.96)' : 'rgba(232, 154, 42, 0.72)';
    ctx.shadowBlur = isHolding ? 20 : 12.5;
    ctx.shadowOffsetX = 0;
    ctx.shadowOffsetY = isHolding ? 0 : 1.8;

    buildFlagPath();
    ctx.fillStyle = flagGrad;
    ctx.fill();

    ctx.shadowColor = 'transparent';
    ctx.shadowBlur = 0;
    ctx.shadowOffsetX = 0;
    ctx.shadowOffsetY = 0;

    // Smooth sculpted 3D bevel sheen across the metallic amber-gold flag blade
    ctx.save();
    buildFlagPath();
    ctx.clip();
    const innerShine = ctx.createLinearGradient(rightX - 2 * fw, y0 - 2 * fh, rightX + 52 * fw, y0 + 80 * fh);
    innerShine.addColorStop(0.00, 'rgba(255, 212, 118, 0.20)');
    innerShine.addColorStop(0.30, 'rgba(216, 140, 48, 0.08)');
    innerShine.addColorStop(0.64, 'rgba(74, 32, 4, 0.10)');
    innerShine.addColorStop(0.86, 'rgba(92, 42, 8, 0.07)');
    innerShine.addColorStop(1.00, 'rgba(226, 152, 58, 0.16)');
    ctx.fillStyle = innerShine;
    ctx.fillRect(leftX - 8, y0 - 12, 86 * fw, 120 * fh);
    ctx.restore();

    // Warm luminous backlit amber-gold rim along the outer sweeping crest
    ctx.beginPath();
    ctx.moveTo(leftX + hw * 0.10, y0 + 1.5 * fh);
    ctx.quadraticCurveTo(leftX + hw * 0.12, y0 - 4.4 * fh, stemX + hw * 0.42, y0 - 3.3 * fh);
    ctx.bezierCurveTo(
      rightX + 9.5 * fw, y0 + 5.8 * fh,
      rightX + 26.0 * fw, y0 + 18.8 * fh,
      rightX + 42.6 * fw, y0 + 34.2 * fh
    );
    ctx.bezierCurveTo(
      rightX + 55.8 * fw, y0 + 47.0 * fh,
      rightX + 55.2 * fw, y0 + 67.5 * fh,
      rightX + 44.0 * fw, y0 + 81.5 * fh
    );
    ctx.bezierCurveTo(
      rightX + 37.8 * fw, y0 + 89.0 * fh,
      rightX + 30.8 * fw, y0 + 93.0 * fh,
      rightX + 25.2 * fw, y0 + 94.2 * fh
    );
    ctx.shadowColor = 'rgba(232, 152, 34, 0.72)';
    ctx.shadowBlur = 4.2;
    ctx.strokeStyle = isHolding ? 'rgba(255, 248, 200, 0.98)' : 'rgba(255, 214, 116, 0.96)';
    ctx.lineWidth = 1.65 * scale;
    ctx.lineCap = 'round';
    ctx.stroke();

    // Warm amber-gold inner-arch catchlight
    ctx.shadowBlur = 2.8;
    ctx.beginPath();
    ctx.moveTo(rightX + 1.0 * fw, y0 + 33.4 * fh);
    ctx.bezierCurveTo(
      rightX + 16.5 * fw, y0 + 34.5 * fh,
      rightX + 31.2 * fw, y0 + 42.2 * fh,
      rightX + 36.2 * fw, y0 + 55.5 * fh
    );
    ctx.bezierCurveTo(
      rightX + 39.8 * fw, y0 + 66.5 * fh,
      rightX + 35.8 * fw, y0 + 79.8 * fh,
      rightX + 26.2 * fw, y0 + 92.6 * fh
    );
    ctx.strokeStyle = isHolding ? 'rgba(255, 232, 150, 0.92)' : 'rgba(236, 168, 64, 0.78)';
    ctx.lineWidth = 1.25 * scale;
    ctx.lineCap = 'round';
    ctx.stroke();

    ctx.restore();
  }

  // Shared sturdy sculpted burnished-gold stem renderer used identically by BOTH short notes
  // and perspective-lengthened long notes. Smooth cross-stem 3D cast-gold side shading framed by
  // warm backlit golden rim edges matching refs/play-approved.jpg.
  _drawBeveledGoldStemQuad(ctx, pNearL, pNearR, pFarR, pFarL, scaleNear, scaleFar, isHolding, _isMissed = false) {
    const farW = Math.hypot(pFarR.x - pFarL.x, pFarR.y - pFarL.y);
    const farDx = (pFarR.x - pFarL.x) / Math.max(0.001, farW);
    const farDy = (pFarR.y - pFarL.y) / Math.max(0.001, farW);
    const axisDx = (pFarL.x + pFarR.x) * 0.5 - (pNearL.x + pNearR.x) * 0.5;
    const axisDy = (pFarL.y + pFarR.y) * 0.5 - (pNearL.y + pNearR.y) * 0.5;
    const axisLen = Math.max(0.001, Math.hypot(axisDx, axisDy));
    const ux = axisDx / axisLen;
    const uy = axisDy / axisLen;
    const cornerR = Math.min(farW * 0.22, 1.8 * scaleFar);

    const buildOuterPath = () => {
      ctx.beginPath();
      ctx.moveTo(pNearL.x, pNearL.y);
      ctx.lineTo(pFarL.x - ux * cornerR, pFarL.y - uy * cornerR);
      ctx.quadraticCurveTo(pFarL.x, pFarL.y, pFarL.x + farDx * cornerR, pFarL.y + farDy * cornerR);
      ctx.lineTo(pFarR.x - farDx * cornerR, pFarR.y - farDy * cornerR);
      ctx.quadraticCurveTo(pFarR.x, pFarR.y, pFarR.x - ux * cornerR, pFarR.y - uy * cornerR);
      ctx.lineTo(pNearR.x, pNearR.y);
      ctx.closePath();
    };

    // Smooth cross-stem perpendicular luminous amber cast-gold gradient matched to refs/play-approved.jpg
    const midLx = (pNearL.x + pFarL.x) * 0.5;
    const midLy = (pNearL.y + pFarL.y) * 0.5;
    const midRx = (pNearR.x + pFarR.x) * 0.5;
    const midRy = (pNearR.y + pFarR.y) * 0.5;
    const crossGrad = ctx.createLinearGradient(midLx, midLy, midRx, midRy);
    if (isHolding) {
      crossGrad.addColorStop(0.00, '#fff7cc');
      crossGrad.addColorStop(0.20, '#facb6c');
      crossGrad.addColorStop(0.48, '#e09634');
      crossGrad.addColorStop(0.76, '#ab601a');
      crossGrad.addColorStop(0.90, '#965014');
      crossGrad.addColorStop(1.00, '#f4bc60');
    } else {
      crossGrad.addColorStop(0.00, '#ecaa48');
      crossGrad.addColorStop(0.22, '#c5771e');
      crossGrad.addColorStop(0.48, '#944d0c');
      crossGrad.addColorStop(0.74, '#652d04');
      crossGrad.addColorStop(0.89, '#5c2803');
      crossGrad.addColorStop(1.00, '#b56a1c');
    }

    ctx.save();
    // 1. Cast-gold silhouette with warm backlit amber-gold halo & smooth 3D cross-stem metallic shading
    ctx.shadowColor = isHolding
      ? 'rgba(255, 206, 82, 0.96)'
      : 'rgba(232, 154, 42, 0.72)';
    ctx.shadowBlur = isHolding ? 18 : 11;
    ctx.shadowOffsetX = 0;
    ctx.shadowOffsetY = isHolding ? 0 : 1.8;

    buildOuterPath();
    ctx.fillStyle = crossGrad;
    ctx.fill();

    ctx.shadowColor = 'transparent';
    ctx.shadowBlur = 0;
    ctx.shadowOffsetX = 0;
    ctx.shadowOffsetY = 0;

    // 2. Subtle lengthwise studio reflection along the sculpted metallic face
    ctx.save();
    buildOuterPath();
    ctx.clip();
    const lenGrad = ctx.createLinearGradient(
      (pFarL.x + pFarR.x) * 0.5, (pFarL.y + pFarR.y) * 0.5,
      (pNearL.x + pNearR.x) * 0.5, (pNearL.y + pNearR.y) * 0.5
    );
    lenGrad.addColorStop(0.00, 'rgba(255, 212, 118, 0.18)');
    lenGrad.addColorStop(0.35, 'rgba(214, 138, 46, 0.07)');
    lenGrad.addColorStop(0.75, 'rgba(72, 30, 4, 0.09)');
    lenGrad.addColorStop(1.00, 'rgba(224, 148, 54, 0.15)');
    ctx.fillStyle = lenGrad;
    ctx.fill();
    ctx.restore();

    // 3. Soft warm luminous amber-gold backlit rim highlights along left & right sculpted stem edges
    ctx.shadowColor = 'rgba(232, 152, 34, 0.72)';
    ctx.shadowBlur = 3.8;
    ctx.beginPath();
    ctx.moveTo(pNearL.x, pNearL.y);
    ctx.lineTo(pFarL.x, pFarL.y);
    ctx.strokeStyle = isHolding ? 'rgba(255, 248, 202, 0.98)' : 'rgba(255, 214, 116, 0.96)';
    ctx.lineWidth = Math.max(1.2, 1.6 * scaleNear);
    ctx.lineCap = 'round';
    ctx.stroke();

    ctx.beginPath();
    ctx.moveTo(pNearR.x, pNearR.y);
    ctx.lineTo(pFarR.x, pFarR.y);
    ctx.strokeStyle = isHolding ? 'rgba(255, 232, 150, 0.92)' : 'rgba(236, 168, 64, 0.78)';
    ctx.lineWidth = Math.max(0.95, 1.25 * scaleNear);
    ctx.stroke();

    ctx.restore();
  }

  // Short-note vertical stem delegating directly to the shared beveled quad renderer.
  // Ends cleanly inside the tilted oval notehead so zero rectangular corner protrudes below the head!
  _drawSolidGoldStem(ctx, stemX, stemTopY, stemW, stemH, scale, isHolding, isMissed = false) {
    const hw = stemW * 0.5;
    const bottomY = stemTopY + stemH - 1.4 * scale;
    this._drawBeveledGoldStemQuad(
      ctx,
      { x: stemX - hw, y: bottomY },
      { x: stemX + hw, y: bottomY },
      { x: stemX + hw, y: stemTopY },
      { x: stemX - hw, y: stemTopY },
      scale,
      scale,
      isHolding,
      isMissed
    );
  }

  // Plump, sculpted 24k burnished-gold tilted-oval notehead matched 1:1 to refs/play-approved.jpg:
  // rich warm honey-bronze 3D dome, glowing upper-left specular crest, soft underside bounce, and warm backlit golden rim.
  _drawSolidGoldHead(ctx, x, headY, rx, ry, scale, isHolding, _isMissed = false) {
    ctx.save();
    ctx.translate(x, headY);
    ctx.rotate(NOTE_HEAD_ROT);

    // Warm backlit amber-gold halo matching refs/play-approved.jpg
    ctx.shadowColor = isHolding
      ? 'rgba(255, 206, 82, 0.96)'
      : 'rgba(232, 154, 42, 0.72)';
    ctx.shadowBlur = isHolding ? 22 : 12.5;
    ctx.shadowOffsetX = 0;
    ctx.shadowOffsetY = isHolding ? 0 : 1.8;

    const headGrad = ctx.createRadialGradient(-rx * 0.18, -ry * 0.54, 1.0 * scale, rx * 0.05, ry * 0.14, rx * 1.12);
    if (isHolding) {
      headGrad.addColorStop(0.00, '#fffbe2');
      headGrad.addColorStop(0.24, '#fcd074');
      headGrad.addColorStop(0.50, '#e49c3a');
      headGrad.addColorStop(0.76, '#ab621a');
      headGrad.addColorStop(0.91, '#dc9438');
      headGrad.addColorStop(1.00, '#f8c66c');
    } else {
      headGrad.addColorStop(0.00, '#ffedc0');
      headGrad.addColorStop(0.18, '#eba644');
      headGrad.addColorStop(0.42, '#b66514');
      headGrad.addColorStop(0.68, '#6d3305');
      headGrad.addColorStop(0.87, '#9a5312');
      headGrad.addColorStop(1.00, '#cc822d');
    }

    ctx.beginPath();
    ctx.ellipse(0, 0, rx, ry, 0, 0, Math.PI * 2);
    ctx.fillStyle = headGrad;
    ctx.fill();

    ctx.shadowColor = 'transparent';
    ctx.shadowBlur = 0;
    ctx.shadowOffsetX = 0;
    ctx.shadowOffsetY = 0;

    // Softly feathered warm amber underside bounce reflection (no flat sticker shape!)
    ctx.save();
    ctx.beginPath();
    ctx.ellipse(0, 0, rx, ry, 0, 0, Math.PI * 2);
    ctx.clip();
    const bounceG = ctx.createRadialGradient(rx * 0.10, ry * 0.78, 1.0 * scale, rx * 0.10, ry * 0.78, rx * 0.78);
    bounceG.addColorStop(0, isHolding ? 'rgba(255, 232, 148, 0.60)' : 'rgba(220, 142, 46, 0.22)');
    bounceG.addColorStop(0.55, 'rgba(176, 98, 22, 0.10)');
    bounceG.addColorStop(1, 'rgba(136, 68, 8, 0)');
    ctx.fillStyle = bounceG;
    ctx.fillRect(-rx, -ry, rx * 2, ry * 2);
    ctx.restore();

    // Warm luminous backlit amber-gold outer rim light (opens seamlessly at stem shoulder)
    ctx.shadowColor = 'rgba(232, 152, 34, 0.72)';
    ctx.shadowBlur = 4.2;
    ctx.beginPath();
    ctx.ellipse(0, 0, rx, ry, 0, 0.34, Math.PI * 2 - 0.14);
    ctx.strokeStyle = isHolding ? 'rgba(255, 248, 200, 0.98)' : 'rgba(255, 212, 114, 0.96)';
    ctx.lineWidth = 1.85 * scale;
    ctx.lineCap = 'round';
    ctx.stroke();
    ctx.shadowBlur = 0;

    // Warm luminous golden specular crest tucked along the upper dome like refs/play-approved.jpg
    const specG = ctx.createRadialGradient(-rx * 0.18, -ry * 0.52, 0.5 * scale, -rx * 0.16, -ry * 0.48, rx * 0.36);
    specG.addColorStop(0.00, isHolding ? 'rgba(255, 252, 234, 0.98)' : 'rgba(255, 242, 198, 0.96)');
    specG.addColorStop(0.36, 'rgba(246, 182, 82, 0.54)');
    specG.addColorStop(0.70, 'rgba(208, 126, 36, 0.14)');
    specG.addColorStop(1.00, 'rgba(148, 72, 6, 0)');
    ctx.fillStyle = specG;
    ctx.beginPath();
    ctx.ellipse(-rx * 0.18, -ry * 0.51, rx * 0.33, ry * 0.19, -0.06, 0, Math.PI * 2);
    ctx.fill();

    ctx.restore();
  }

  // ONE dimensional golden musical LONG NOTE rebuilt from the exact same parts as the short notes:
  // - Exact same compact tilted oval burnished-gold notehead at the near end
  // - Exact same slender sculpted cast-gold stem width & luminous rim edges as the short notes,
  //   running straight up the perspective lane from visHead -> visTail so its length reads as duration
  // - Exact same graceful sweeping calligraphic open golden flag at the far end aligned flush with the stem axis
  // - While HELD, stays solid metallic gold with clear judgment-line rings, glow, and visibly shortening stem.
  _drawDimensionalLongNote(ctx, u0, u1, uMid, tHead, tTail, alpha, isHolding, isMissed = false) {
    const visHead = Math.min(1.06, tHead);
    const tailEmerging = tTail < -0.02;
    const visTail = Math.max(0.0, Math.min(visHead - 0.004, tTail));

    const headPt = projectPoint(uMid, visHead);
    const sH = headPt.scale;

    // Exact same compact tilted oval notehead proportions as the short notes
    const rx = NOTE_HEAD_RX * sH;
    const ry = NOTE_HEAD_RY * sH;
    const headCx = headPt.x;
    const headCy = headPt.y - (isHolding ? 7.6 : 8.4) * sH;

    // Exact same right-rim stem attachment as short notes so the full tilted oval head is cleanly exposed
    const laneLeftAtHead = projectPoint(0, visHead).x;
    const laneRightAtHead = projectPoint(1, visHead).x;
    const totalSpanW = Math.max(1, laneRightAtHead - laneLeftAtHead);
    const stemAttachOffsetPx = rx * NOTE_STEM_ATTACH_RATIO;
    const uStem = uMid + stemAttachOffsetPx / totalSpanW;

    const stemNearX = headCx + stemAttachOffsetPx;
    const stemNearY = headCy - 1.4 * sH;

    // Far tip projected along the perspective lane surface at visTail so stem runs straight up the receding lane
    const tailStemPt = projectPoint(uStem, visTail);
    const sT = tailStemPt.scale;
    let stemFarX = tailStemPt.x;
    let stemFarY = tailStemPt.y - 6.0 * sT;

    let dx = stemFarX - stemNearX;
    let dy = stemFarY - stemNearY;
    let len = Math.hypot(dx, dy);

    // Keep clean perspective lane direction at the very end of a hold
    const refFarPt = projectPoint(uStem, Math.max(0, visHead - 0.25));
    const refDx = refFarPt.x - stemNearX;
    const refDy = (refFarPt.y - 6.0 * refFarPt.scale) - stemNearY;
    const refLen = Math.max(1, Math.hypot(refDx, refDy));
    const minStemLen = 36 * sH;
    if (len < minStemLen) {
      dx = (refDx / refLen) * minStemLen;
      dy = (refDy / refLen) * minStemLen;
      stemFarX = stemNearX + dx;
      stemFarY = stemNearY + dy;
      len = minStemLen;
    }

    const ux = dx / len;
    const uy = dy / len;
    // Perpendicular unit vector pointing RIGHT of the stem (since uy < 0, -uy > 0)
    const nx = -uy;
    const ny = ux;

    // Exact same slender stem width as short-note stems (NOTE_STEM_W * scale, true perspective taper)
    const stemWNear = NOTE_STEM_W * sH;
    const stemWFar = NOTE_STEM_W * sT;
    const hwNear = stemWNear * 0.5;
    const hwFar = stemWFar * 0.5;

    ctx.save();
    ctx.globalAlpha = Math.max(0, Math.min(1, alpha));

    // 1. Compact, soft grounded contact shadow beneath the perspective stem & notehead (like refs/play-approved.jpg)
    ctx.save();
    const shStartX = stemNearX + ux * (5 * sH);
    const shStartY = stemNearY + uy * (5 * sH) + 7 * sH;
    const shNearL = { x: shStartX - nx * (hwNear * 0.72) + 2 * sH, y: shStartY };
    const shNearR = { x: shStartX + nx * (hwNear * 0.92) + 3.0 * sH, y: shStartY + 1 * sH };
    const shFarR = { x: stemFarX + nx * (hwFar * 0.92) + 3.0 * sT, y: tailStemPt.y + 3.5 * sT };
    const shFarL = { x: stemFarX - nx * (hwFar * 0.72) + 1.5 * sT, y: tailStemPt.y + 2.5 * sT };
    ctx.beginPath();
    ctx.moveTo(shNearL.x, shNearL.y);
    ctx.lineTo(shFarL.x, shFarL.y);
    ctx.lineTo(shFarR.x, shFarR.y);
    ctx.lineTo(shNearR.x, shNearR.y);
    ctx.closePath();
    ctx.fillStyle = 'rgba(34, 14, 2, 0.24)';
    ctx.shadowColor = 'rgba(26, 10, 2, 0.36)';
    ctx.shadowBlur = 6;
    ctx.fill();

    // Compact soft oval contact shadow directly beneath the notehead (identical to short notes)
    ctx.shadowColor = 'transparent';
    ctx.shadowBlur = 0;
    const headShadowG = ctx.createRadialGradient(
      headPt.x + 1.5 * sH, headPt.y + 8 * sH, 1.5,
      headPt.x + 1.5 * sH, headPt.y + 8 * sH, rx * 1.28
    );
    headShadowG.addColorStop(0, 'rgba(28, 10, 1, 0.76)');
    headShadowG.addColorStop(0.56, 'rgba(28, 10, 1, 0.30)');
    headShadowG.addColorStop(1, 'rgba(28, 10, 1, 0)');
    ctx.fillStyle = headShadowG;
    ctx.beginPath();
    ctx.ellipse(headPt.x + 1.5 * sH, headPt.y + 8 * sH, rx * 1.26, ry * 0.72, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();

    // 2. Active-Hold Radiant Golden Floor Cradle & Crisp Concentric Rings on the judgment line
    if (isHolding) {
      const pulse = 0.95 + 0.05 * Math.sin(this.songTime * 18);
      ctx.save();
      const noteAura = ctx.createRadialGradient(
        headPt.x, headPt.y - 2 * sH, 10,
        headPt.x, headPt.y - 2 * sH, 166 * sH * pulse
      );
      noteAura.addColorStop(0, 'rgba(255, 232, 128, 0.82)');
      noteAura.addColorStop(0.36, 'rgba(255, 204, 72, 0.48)');
      noteAura.addColorStop(0.70, 'rgba(238, 158, 30, 0.18)');
      noteAura.addColorStop(1, 'rgba(238, 158, 30, 0)');
      ctx.fillStyle = noteAura;
      ctx.beginPath();
      ctx.ellipse(headPt.x, headPt.y - 1 * sH, 166 * sH * pulse, 70 * sH * pulse, 0, 0, Math.PI * 2);
      ctx.fill();

      for (let rIdx = 0; rIdx < 4; rIdx++) {
        const ringR = (42 + rIdx * 23 + 2.5 * Math.sin(this.songTime * 16 + rIdx)) * sH;
        ctx.beginPath();
        ctx.ellipse(headPt.x, headPt.y - 1 * sH, ringR, ringR * 0.35, 0, 0, Math.PI * 2);
        ctx.shadowColor = 'transparent';
        ctx.shadowBlur = 0;
        ctx.strokeStyle = `rgba(128, 62, 6, ${0.46 - rIdx * 0.08})`;
        ctx.lineWidth = (4.6 - rIdx * 0.7) + 2.0;
        ctx.stroke();

        ctx.beginPath();
        ctx.ellipse(headPt.x, headPt.y - 1 * sH, ringR, ringR * 0.35, 0, 0, Math.PI * 2);
        ctx.strokeStyle =
          rIdx === 0
            ? 'rgba(255, 248, 198, 0.98)'
            : rIdx === 1
              ? 'rgba(255, 224, 102, 0.94)'
              : rIdx === 2
                ? 'rgba(246, 184, 52, 0.80)'
                : 'rgba(234, 154, 34, 0.56)';
        ctx.lineWidth = 4.2 - rIdx * 0.72;
        ctx.shadowColor = 'rgba(255, 196, 56, 1)';
        ctx.shadowBlur = 18;
        ctx.stroke();
      }
      ctx.restore();
    }

    // 3. Exact same slender sculpted cast-gold stem as short notes (shared quad renderer!)
    const pNearL = { x: stemNearX - nx * hwNear, y: stemNearY - ny * hwNear };
    const pNearR = { x: stemNearX + nx * hwNear, y: stemNearY + ny * hwNear };
    const pFarR = { x: stemFarX + nx * hwFar, y: stemFarY + ny * hwFar };
    const pFarL = { x: stemFarX - nx * hwFar, y: stemFarY - ny * hwFar };
    this._drawBeveledGoldStemQuad(ctx, pNearL, pNearR, pFarR, pFarL, sH, sT, isHolding, false);

    // 4. Exact same graceful sweeping open golden FLAG as the short eighth notes:
    // Aligned flush with the stem axis so the open stem-to-flag angle & sweeping arc match short notes 100%!
    // When isMissed is true, keeps the exact verified open flag size/shape/style unchanged.
    if (!tailEmerging) {
      const flagScale = isMissed
        ? Math.min(sH * 0.88, Math.max(sT * 1.18, sT * 0.56 + sH * 0.40), len / 42)
        : Math.min(sH * 0.96, Math.max(sT * 1.26, sT * 0.60 + sH * 0.44), len / 42);
      const stemWForFlag = isMissed ? 12.0 * sT : stemWFar;
      const stemTilt = Math.atan2(dy, dx) + Math.PI / 2;
      const flagRot = Math.max(-0.20, Math.min(0.14, stemTilt));
      ctx.save();
      ctx.translate(stemFarX, stemFarY);
      ctx.rotate(flagRot);
      this._drawClassicGoldFlag(ctx, 0, 0, stemWForFlag, flagScale, isHolding, isMissed, 1.0, 0);
      ctx.restore();
    }

    // 5. Exact same compact tilted oval 3D golden notehead at the near end
    this._drawSolidGoldHead(ctx, headCx, headCy, rx, ry, sH, isHolding, false);

    // 6. Unmistakable Active-Hold Vibrating Golden Resonance Arcs & Flanking Glints
    if (isHolding) {
      ctx.save();
      const vibCenterY = headCy - 6 * sH;
      for (const side of [-1, 1]) {
        for (let k = 0; k < 3; k++) {
          const arcR = (36 + k * 16) * sH;
          ctx.beginPath();
          if (side < 0) {
            ctx.arc(headCx - 14 * sH, vibCenterY, arcR, Math.PI * 0.68, Math.PI * 1.32);
          } else {
            ctx.arc(headCx + 20 * sH, vibCenterY, arcR, -Math.PI * 0.32, Math.PI * 0.32);
          }
          ctx.strokeStyle =
            k === 0
              ? 'rgba(255, 246, 188, 0.98)'
              : k === 1
                ? 'rgba(255, 214, 78, 0.86)'
                : 'rgba(240, 168, 36, 0.56)';
          ctx.lineWidth = (3.8 - k * 0.85) * sH;
          ctx.lineCap = 'round';
          ctx.shadowColor = 'rgba(255, 196, 48, 1)';
          ctx.shadowBlur = 16;
          ctx.stroke();
        }
      }

      // Flanking golden acoustic glints outside the solid gold stem (shows live sustain without washing out stem)
      const flowPhase = (this.songTime * 2.2) % 1;
      for (let w = 0; w < 2; w++) {
        const f = 0.25 + ((w * 0.45 + (1 - flowPhase)) % 0.62);
        const cx = stemNearX + dx * f;
        const cy = stemNearY + dy * f;
        const hwAtF = hwNear + (hwFar - hwNear) * f;
        const side = w % 2 === 0 ? -1 : 1;
        const gx = cx + nx * side * (hwAtF + 14 * sH);
        const gy = cy + ny * side * (hwAtF + 14 * sH);
        const r = (5.8 + (1 - f) * 2.0) * sH;
        ctx.fillStyle = '#ffe985';
        ctx.shadowColor = 'rgba(255, 194, 48, 0.96)';
        ctx.shadowBlur = 10;
        ctx.beginPath();
        ctx.moveTo(gx, gy - r * 1.4);
        ctx.lineTo(gx + r * 0.44, gy - r * 0.44);
        ctx.lineTo(gx + r * 1.4, gy);
        ctx.lineTo(gx + r * 0.44, gy + r * 0.44);
        ctx.lineTo(gx, gy + r * 1.4);
        ctx.lineTo(gx - r * 0.44, gy + r * 0.44);
        ctx.lineTo(gx - r * 1.4, gy);
        ctx.lineTo(gx - r * 0.44, gy - r * 0.44);
        ctx.closePath();
        ctx.fill();
      }
      ctx.restore();
    }

    ctx.restore();
  }

  _drawDimensionalGoldenNote(ctx, x, y, scale, noteType, alpha, isHolding, isMissed = false) {
    ctx.save();
    ctx.globalAlpha = Math.max(0, Math.min(1, alpha));

    const rx = NOTE_HEAD_RX * scale;
    const ry = NOTE_HEAD_RY * scale;
    const stemH = (noteType === 'eighth' ? 104 : 90) * scale;
    const stemW = NOTE_STEM_W * scale;

    // 1. Compact, soft grounded contact shadow on the parchment sheet (like refs/play-approved.jpg)
    const shadowG = ctx.createRadialGradient(x + 1.5 * scale, y + 6.5 * scale, 1.5, x + 1.5 * scale, y + 6.5 * scale, rx * 1.28);
    shadowG.addColorStop(0, 'rgba(28, 10, 1, 0.76)');
    shadowG.addColorStop(0.56, 'rgba(28, 10, 1, 0.30)');
    shadowG.addColorStop(1, 'rgba(28, 10, 1, 0)');
    ctx.fillStyle = shadowG;
    ctx.beginPath();
    ctx.ellipse(x + 1.5 * scale, y + 6.5 * scale, rx * 1.26, ry * 0.72, 0, 0, Math.PI * 2);
    ctx.fill();

    // Stand upright off the parchment surface just like refs/play-approved.jpg
    const headY = y - 8.4 * scale;
    const stemX = x + rx * NOTE_STEM_ATTACH_RATIO;
    const stemTopY = headY - stemH;

    // 2. Slender sculpted burnished-gold stem (exact same width & rim light as long notes!)
    this._drawSolidGoldStem(ctx, stemX, stemTopY, stemW, stemH, scale, isHolding, false);

    // 3. Note-duration specific top shape (eighth gets fuller sweeping open flag, quarter gets smooth domed cast-gold cap)
    if (noteType === 'eighth') {
      this._drawClassicGoldFlag(ctx, stemX, stemTopY, stemW, scale, isHolding, false, 1.0, 0);
    } else {
      ctx.save();
      const capR = stemW * 0.5;
      const capGrad = ctx.createLinearGradient(stemX - capR, stemTopY - capR * 0.7, stemX + capR, stemTopY + capR * 0.4);
      capGrad.addColorStop(0, '#ecaa48');
      capGrad.addColorStop(0.45, '#a25710');
      capGrad.addColorStop(1, '#652d04');
      ctx.beginPath();
      ctx.ellipse(stemX, stemTopY + 0.6 * scale, capR, capR * 0.62, 0, Math.PI, Math.PI * 2);
      ctx.fillStyle = capGrad;
      ctx.fill();
      ctx.beginPath();
      ctx.ellipse(stemX, stemTopY + 0.6 * scale, capR, capR * 0.62, 0, Math.PI * 1.06, Math.PI * 1.94);
      ctx.strokeStyle = 'rgba(255, 212, 114, 0.94)';
      ctx.lineWidth = Math.max(1.0, 1.4 * scale);
      ctx.stroke();
      ctx.restore();
    }

    // 4. Compact sculpted tilted-oval 3D golden notehead
    this._drawSolidGoldHead(ctx, x, headY, rx, ry, scale, isHolding, false);

    ctx.restore();
  }

  _renderHitBursts(ctx) {
    // Unmistakable perspective-aligned golden sunburst plumes + sculpted 8-point classical star-glint on the judgment line (zero neon!)
    for (const b of this.hitBursts) {
      const k = b.age / b.maxAge;
      const alpha = Math.pow(1 - k, 1.18);
      const flareW = (b.isHold ? 156 : 182) * (0.76 + k * 0.48);
      const flareH = (b.isHold ? 128 : 284) * (0.76 + k * 0.38);

      // Compute exact perspective lane angle so hit rays surge straight UP the struck sheet-music lane!
      let laneAxisRot = 0;
      if (!b.isHold && typeof b.lane === 'number' && b.lane >= 0) {
        const { uMid } = laneBoundsU(b.lane);
        const pN = projectPoint(uMid, 1.0);
        const pF = projectPoint(uMid, 0.0);
        laneAxisRot = Math.atan2(pF.y - pN.y, pF.x - pN.x) + Math.PI / 2;
      }

      ctx.save();
      ctx.globalAlpha = alpha;
      const g = ctx.createRadialGradient(b.x, b.y, 4, b.x, b.y, flareW);
      g.addColorStop(0, b.isHold ? 'rgba(255, 236, 148, 0.76)' : 'rgba(255, 228, 142, 0.22)');
      g.addColorStop(0.32, b.isHold ? 'rgba(255, 206, 86, 0.54)' : 'rgba(244, 184, 62, 0.14)');
      g.addColorStop(0.68, b.isHold ? 'rgba(238, 162, 38, 0.16)' : 'rgba(232, 152, 34, 0.06)');
      g.addColorStop(1, 'rgba(232, 152, 34, 0)');
      ctx.fillStyle = g;
      ctx.beginPath();
      ctx.ellipse(b.x, b.y, flareW, flareW * 0.40, 0, 0, Math.PI * 2);
      ctx.fill();

      // Graceful translucent fan of warm candlelight harmonic rays sweeping up the struck lane (never covers rings or note!)
      const tilts = b.isHold ? [-0.52, -0.28, 0.28, 0.52] : [-0.30, -0.14, 0, 0.14, 0.30];
      for (const tilt of tilts) {
        const isMain = !b.isHold && tilt === 0;
        const len = isMain ? flareH : Math.abs(tilt) < 0.22 ? flareH * 0.84 : flareH * 0.64;
        const spread = isMain ? 36 : Math.abs(tilt) < 0.22 ? 22 : 14;
        ctx.save();
        ctx.translate(b.x, b.y);
        ctx.rotate(laneAxisRot + tilt);
        const rayGrad = ctx.createLinearGradient(0, 0, 0, -len);
        rayGrad.addColorStop(0, isMain ? 'rgba(255, 236, 162, 0.20)' : b.isHold ? 'rgba(255, 224, 118, 0.42)' : 'rgba(255, 226, 134, 0.18)');
        rayGrad.addColorStop(0.45, b.isHold ? 'rgba(255, 198, 72, 0.18)' : 'rgba(248, 196, 78, 0.14)');
        rayGrad.addColorStop(1, 'rgba(244, 182, 58, 0)');
        ctx.fillStyle = rayGrad;
        ctx.beginPath();
        ctx.moveTo(-spread, 0);
        ctx.quadraticCurveTo(-spread * 0.28, -len * 0.55, 0, -len);
        ctx.quadraticCurveTo(spread * 0.28, -len * 0.55, spread, 0);
        ctx.closePath();
        ctx.fill();
        ctx.restore();
      }

      // Crisp jewel-like classical gold starburst tucked cleanly at the judgment line contact point
      // (keeps the concentric golden floor rings & note sitting on the line completely crisp and unobstructed!)
      const sx = (b.isHold ? 92 : 66) * (1 - k * 0.24);
      const sy = (b.isHold ? 54 : 30) * (1 - k * 0.24);

      // Secondary diagonal golden cross rays
      const dx = sx * 0.42;
      const dy = sy * 0.54;
      ctx.fillStyle = b.isHold ? 'rgba(255, 232, 134, 0.78)' : 'rgba(255, 220, 110, 0.44)';
      ctx.shadowColor = 'rgba(255, 196, 62, 0.86)';
      ctx.shadowBlur = 12;
      ctx.beginPath();
      ctx.moveTo(b.x - dx, b.y - dy);
      ctx.lineTo(b.x + 3.0, b.y - 3.0);
      ctx.lineTo(b.x + dx, b.y - dy);
      ctx.lineTo(b.x + 3.0, b.y + 3.0);
      ctx.lineTo(b.x + dx, b.y + dy * 0.8);
      ctx.lineTo(b.x - 3.0, b.y + 3.0);
      ctx.lineTo(b.x - dx, b.y + dy * 0.8);
      ctx.lineTo(b.x - 3.0, b.y - 3.0);
      ctx.closePath();
      ctx.fill();

      // Primary gleaming 4-point classical brass-gold star glint
      ctx.fillStyle = b.isHold ? 'rgba(255, 250, 220, 0.88)' : 'rgba(255, 242, 194, 0.56)';
      ctx.shadowColor = 'rgba(255, 206, 72, 0.96)';
      ctx.shadowBlur = 16;
      ctx.beginPath();
      ctx.moveTo(b.x, b.y - sy);
      ctx.quadraticCurveTo(b.x + 5, b.y - 5, b.x + sx, b.y);
      ctx.quadraticCurveTo(b.x + 5, b.y + 5, b.x, b.y + sy * 0.72);
      ctx.quadraticCurveTo(b.x - 5, b.y + 5, b.x - sx, b.y);
      ctx.quadraticCurveTo(b.x - 5, b.y - 5, b.x, b.y - sy);
      ctx.closePath();
      ctx.fill();

      ctx.restore();
    }
  }

  _drawSpacedText(ctx, text, cx, y, extraSpacing = 0, mode = 'fill') {
    const chars = Array.from(String(text));
    if (!chars.length) return;
    const widths = chars.map((ch) => ctx.measureText(ch).width);
    const totalW = widths.reduce((a, b) => a + b, 0) + extraSpacing * Math.max(0, chars.length - 1);
    let curX = cx - totalW * 0.5;
    const prevAlign = ctx.textAlign;
    ctx.textAlign = 'left';
    for (let i = 0; i < chars.length; i++) {
      if (mode === 'stroke') ctx.strokeText(chars[i], curX, y);
      else ctx.fillText(chars[i], curX, y);
      curX += widths[i] + extraSpacing;
    }
    ctx.textAlign = prevAlign;
  }

  _drawEngravedRule(ctx, cx, y, halfSpan, alpha = 1, tint = 'rgba(248, 218, 144, 0.92)') {
    ctx.save();
    ctx.globalAlpha *= alpha;
    const gap = 10;
    for (const side of [-1, 1]) {
      const xStart = cx + side * gap;
      const xEnd = cx + side * halfSpan;
      const g = ctx.createLinearGradient(xStart, y, xEnd, y);
      g.addColorStop(0, tint);
      g.addColorStop(0.68, tint);
      g.addColorStop(1, 'rgba(248, 218, 144, 0)');
      ctx.strokeStyle = g;
      ctx.lineWidth = 1.0;
      ctx.beginPath();
      ctx.moveTo(xStart, y - 0.9);
      ctx.lineTo(xEnd, y - 0.9);
      ctx.stroke();

      ctx.globalAlpha *= 0.55;
      ctx.lineWidth = 0.6;
      ctx.beginPath();
      ctx.moveTo(xStart, y + 1.2);
      ctx.lineTo(xEnd, y + 1.2);
      ctx.stroke();
      ctx.globalAlpha /= 0.55;
    }
    // Delicate center diamond ornament
    ctx.fillStyle = tint;
    ctx.beginPath();
    ctx.moveTo(cx, y - 3.2);
    ctx.lineTo(cx + 3.2, y);
    ctx.lineTo(cx, y + 3.2);
    ctx.lineTo(cx - 3.2, y);
    ctx.closePath();
    ctx.fill();
    ctx.restore();
  }

  _renderParticlesAndJudgments(ctx) {
    for (const p of this.particles) {
      const k = p.age / p.maxAge;
      const a = Math.max(0, 1 - Math.pow(k, 1.35));
      ctx.save();
      ctx.globalAlpha = a;
      if (p.isNote) {
        const fontSize = Math.round((p.size || 26) * (1 - k * 0.14));
        ctx.font = `700 ${fontSize}px "LXGW WenKai", Georgia, serif`;
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.lineWidth = 3.2;
        ctx.strokeStyle = 'rgba(72, 32, 4, 0.82)';
        ctx.strokeText(p.symbol || '♪', p.x, p.y);
        ctx.fillStyle = '#fff0a8';
        ctx.shadowColor = 'rgba(255, 198, 62, 0.96)';
        ctx.shadowBlur = 14;
        ctx.fillText(p.symbol || '♪', p.x, p.y);
      } else {
        // Sculpted 4-point warm gold diamond sparkle
        const r = p.size * (1 - k * 0.25);
        ctx.fillStyle = '#fff6ca';
        ctx.shadowColor = 'rgba(255, 200, 68, 0.95)';
        ctx.shadowBlur = 10;
        ctx.beginPath();
        ctx.moveTo(p.x, p.y - r * 1.45);
        ctx.lineTo(p.x + r * 0.52, p.y - r * 0.52);
        ctx.lineTo(p.x + r * 1.45, p.y);
        ctx.lineTo(p.x + r * 0.52, p.y + r * 0.52);
        ctx.lineTo(p.x, p.y + r * 1.45);
        ctx.lineTo(p.x - r * 0.52, p.y + r * 0.52);
        ctx.lineTo(p.x - r * 1.45, p.y);
        ctx.lineTo(p.x - r * 0.52, p.y - r * 0.52);
        ctx.closePath();
        ctx.fill();
      }
      ctx.restore();
    }

    // Brief floating printed concert-program judgment word & current combo right at the hit position
    // (fades cleanly after each hit; ZERO fixed side or corner display!)
    const paletteMap = {
      perfect: { top: '#fffef4', mid: '#ffebaa', bot: '#e8b552', rule: 'rgba(252, 226, 154, 0.94)' },
      good: { top: '#fffaf0', mid: '#f6d482', bot: '#d49a3c', rule: 'rgba(242, 206, 128, 0.90)' },
      off: { top: '#fdecd4', mid: '#e8ae6c', bot: '#c27b3a', rule: 'rgba(226, 166, 102, 0.86)' },
      miss: { top: '#fde6dc', mid: '#e69880', bot: '#bd5c48', rule: 'rgba(222, 134, 112, 0.86)' },
    };

    for (const j of this.judgments) {
      const k = Math.max(0, Math.min(1, j.age / j.maxAge));
      let alpha = 1;
      let scale = 1;
      if (k < 0.14) {
        const u = k / 0.14;
        alpha = u;
        scale = 0.90 + u * 0.12;
      } else if (k < 0.24) {
        const u = (k - 0.14) / 0.10;
        scale = 1.02 - u * 0.02;
      } else if (k > 0.60) {
        alpha = Math.pow(Math.max(0, 1 - (k - 0.60) / 0.40), 1.35);
      }
      if (alpha <= 0.01) continue;

      const hasCombo = j.combo >= 1;
      const riseY = j.isBelow ? k * 5 : -k * 20;
      const px = j.x;
      const py = j.y + riseY;
      const pal = paletteMap[j.rating] || paletteMap.perfect;

      ctx.save();
      ctx.globalAlpha = alpha;
      ctx.translate(px, py);
      ctx.scale(scale, scale);

      // Barely-perceptible warm atmospheric feather (ZERO dark oval pill/smudge over parchment!)
      const bedY = hasCombo ? 14 : 2;
      const bedRy = hasCombo ? 54 : 42;
      const inkBed = ctx.createRadialGradient(0, bedY, 10, 0, bedY, 108);
      inkBed.addColorStop(0, 'rgba(22, 8, 2, 0.30)');
      inkBed.addColorStop(0.55, 'rgba(22, 8, 2, 0.11)');
      inkBed.addColorStop(1, 'rgba(22, 8, 2, 0)');
      ctx.fillStyle = inkBed;
      ctx.beginPath();
      ctx.ellipse(0, bedY, 108, bedRy, 0, 0, Math.PI * 2);
      ctx.fill();

      const wordY = hasCombo ? -4 : 0;

      // Engraved warm serif judgment word with crisp dark-espresso ink contour (pure floating concert lettering!)
      ctx.font = '600 35px "LXGW WenKai", "Noto Serif CJK SC", Georgia, serif';
      ctx.textBaseline = 'middle';
      ctx.lineJoin = 'round';
      ctx.lineCap = 'round';

      // Crisp dark espresso contour + drop shadow for clean legibility directly on sunlit parchment
      ctx.shadowColor = 'rgba(14, 5, 1, 0.92)';
      ctx.shadowBlur = 12;
      ctx.shadowOffsetY = 2.5;
      ctx.strokeStyle = 'rgba(42, 16, 2, 0.92)';
      ctx.lineWidth = 4.6;
      this._drawSpacedText(ctx, j.label, 0, wordY, 10, 'stroke');

      // Luminous warm concert-program ink gradient fill
      const wordGrad = ctx.createLinearGradient(0, wordY - 18, 0, wordY + 18);
      wordGrad.addColorStop(0, pal.top);
      wordGrad.addColorStop(0.55, pal.mid);
      wordGrad.addColorStop(1, pal.bot);
      ctx.fillStyle = wordGrad;
      ctx.shadowColor = 'rgba(22, 8, 2, 0.72)';
      ctx.shadowBlur = 6;
      ctx.shadowOffsetY = 1;
      this._drawSpacedText(ctx, j.label, 0, wordY, 10, 'fill');

      // Delicate tapered hairline rule + center diamond ornament directly beneath the judgment word
      this._drawEngravedRule(ctx, 0, wordY + 24, 58, 0.94, pal.rule);

      // Brief floating current combo number directly under the judgment word at the hit position
      if (hasCombo) {
        const comboY = wordY + 46;
        const numStr = String(j.combo);
        const sufStr = '连奏';

        ctx.textAlign = 'left';
        ctx.textBaseline = 'middle';

        ctx.font = '700 25px "Cinzel", "Cormorant Garamond", Georgia, serif';
        const numW = ctx.measureText(numStr).width;
        ctx.font = '600 17px "LXGW WenKai", "Noto Serif CJK SC", Georgia, serif';
        const sufW = ctx.measureText(sufStr).width + 3.5;
        const gap = 7;
        const totalW = numW + gap + sufW;
        const startX = -totalW * 0.5;

        const comboGrad = ctx.createLinearGradient(0, comboY - 12, 0, comboY + 12);
        comboGrad.addColorStop(0, '#fffef6');
        comboGrad.addColorStop(0.55, '#ffeaa6');
        comboGrad.addColorStop(1, '#e5b04d');

        // Lining serif combo numeral
        ctx.font = '700 25px "Cinzel", "Cormorant Garamond", Georgia, serif';
        ctx.strokeStyle = 'rgba(42, 16, 2, 0.94)';
        ctx.lineWidth = 4.2;
        ctx.shadowColor = 'rgba(14, 5, 1, 0.94)';
        ctx.shadowBlur = 10;
        ctx.shadowOffsetY = 2;
        ctx.strokeText(numStr, startX, comboY);

        ctx.fillStyle = comboGrad;
        ctx.shadowColor = 'rgba(22, 8, 2, 0.72)';
        ctx.shadowBlur = 5;
        ctx.shadowOffsetY = 1;
        ctx.fillText(numStr, startX, comboY);

        // Warm Chinese serif suffix 「连奏」
        ctx.font = '600 17px "LXGW WenKai", "Noto Serif CJK SC", Georgia, serif';
        const sufCenterX = startX + numW + gap + sufW * 0.5;
        ctx.strokeStyle = 'rgba(42, 16, 2, 0.94)';
        ctx.lineWidth = 3.6;
        ctx.shadowColor = 'rgba(14, 5, 1, 0.94)';
        ctx.shadowBlur = 10;
        ctx.shadowOffsetY = 2;
        this._drawSpacedText(ctx, sufStr, sufCenterX, comboY + 0.5, 3.5, 'stroke');

        ctx.fillStyle = '#fce8b6';
        ctx.shadowColor = 'rgba(22, 8, 2, 0.72)';
        ctx.shadowBlur = 5;
        ctx.shadowOffsetY = 1;
        this._drawSpacedText(ctx, sufStr, sufCenterX, comboY + 0.5, 3.5, 'fill');
      }

      ctx.restore();
    }
  }
}
