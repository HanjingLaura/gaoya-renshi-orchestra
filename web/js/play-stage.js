import { assetURL, backURL, podiumURL } from './assets.js';
import { INSTRUMENTS } from './data.js';
import { audio } from './audio.js';
import { W, H, FAR_Y, LINE_Y, KEYS, clamp, projectY, rail, widthAt } from './play-geometry.js';
import { FEVER_COMBO } from './play-score.js';
import {
  TAU, GOLD, ERROR, WHITE, DRAW_FONT, ZH_FONT, buildTextures, buildBackdrop,
  accentCrown, rgba, gradient, polygon, diamond, ellipse, glow, glint, surface,
} from './play-art.js';

const GOLD_INK = '#ffe3a0';
const ICE_INK = '#99f8ff';
const DARK = '#060923';
const CX = W / 2;
const VENUES = {
  theme_classic: 'concert',
  theme_swan: 'swan',
  theme_crimson: 'crimson',
  theme_jade: 'jade',
};
export function getVenueImage(id) {
  return assetURL('assets/art/' + (VENUES[id] || VENUES.theme_classic) + '.webp');
}

const center = lane => rail(lane + 0.5, LINE_Y);
const pair = lane => lane < 2 ? 0 : 1;
const arc = (ctx, x, y, r, a, b, color, width) => {
  ctx.beginPath();
  ctx.arc(x, y, r, a, b);
  ctx.strokeStyle = color;
  ctx.lineWidth = width;
  ctx.stroke();
};

function type(ctx, text, x, y, size, color = WHITE, align = 'center', font = DRAW_FONT, outline = 0) {
  ctx.font = `700 ${size}px ${font}`;
  ctx.textAlign = align;
  ctx.textBaseline = 'middle';
  if (outline) {
    ctx.strokeStyle = '#050824dd';
    ctx.lineWidth = outline;
    ctx.strokeText(text, x, y);
  }
  ctx.fillStyle = color;
  ctx.fillText(text, x, y);
}

// All animation ages come from musical time, so a pause, replay or frame stall
// cannot leave a particle, score count or input highlight running by itself.
export class PlayStage {
  constructor(canvas) {
    this.canvas = canvas;
    this.ctx = canvas.getContext('2d', { alpha: false });
    this.images = new Map();
    this.hall = null;
    this.reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    this.onResize = () => { this.resizeDirty = true; };
    window.addEventListener('resize', this.onResize);
    this.reset();
  }

  _image(src) {
    if (!this.images.has(src)) {
      const img = new Image();
      img.onload = () => {
        if (img === this.nextHall) {
          this.hall = img;
          this.backdrop = null;
        }
        if (this.engine?.running && this.engine.previewMode) this.draw(this.engine);
      };
      img.src = assetURL(src);
      this.images.set(src, img);
    }
    return this.images.get(src);
  }

  destroy() {
    window.removeEventListener('resize', this.onResize);
    this.engine = null;
    this.backdrop = null;
    this.feverBackdrop = null;
    this.textures = null;
    this.images.clear();
  }

  reset() {
    this.hits = [];
    this.chordBursts = [];
    this.recentOffsets = [];
    this.pressedAt = Array(4).fill(-Infinity);
    this.lastHit = Array(4).fill(null);
    this.chain = [];
    this.lastIgnition = -Infinity;
    this.finale = null;
    this.meter = null;
  }

  start(engine) {
    this.reset();
    this.engine = engine;
    this.nextHall = this._image(getVenueImage(engine.theme.id));
    // Always refresh backdrop when switching themes or venues so old backgrounds never stick.
    if (this.hall !== this.nextHall) {
      this.hall = this.nextHall;
      this.backdrop = null;
      this.feverBackdrop = null;
    }
    this.podium = this._image(podiumURL(engine.podiumId));
    const back = backURL(engine.backId);
    this.back = back && this._image(back);
    this.performerImg = this._image((INSTRUMENTS[engine.instrumentId] || INSTRUMENTS.flute).sprite);
    if (engine.relayPartner) {
      const pInst = INSTRUMENTS[engine.relayPartner.instrumentId] || INSTRUMENTS.flute;
      this.partnerImg = this._image(pInst.sprite);
      this.partnerPodium = this._image(podiumURL(engine.relayPartner.podiumId));
      const pBack = backURL(engine.relayPartner.backId);
      this.partnerBack = pBack && this._image(pBack);
    } else {
      this.partnerImg = null;
      this.partnerPodium = null;
      this.partnerBack = null;
    }
    this._resize(engine.theme);
    this.draw(engine);
  }

  _resize(theme) {
    this.resizeDirty = false;
    const r = this.canvas.getBoundingClientRect();
    const width = (this.canvas.closest?.('.rotated') ? r.height : r.width) || W;
    const dpi = clamp(width * (window.devicePixelRatio || 1) / W, 1, 2);
    if (dpi === this.dpi && this.themeId === theme.id) return;
    this.dpi = dpi;
    this.themeId = theme.id;
    this.canvas.width = Math.round(W * dpi);
    this.canvas.height = Math.round(H * dpi);
    this.ctx.setTransform(this.canvas.width / W, 0, 0, this.canvas.height / H, 0, 0);
    this.ctx.lineJoin = 'round';
    this.ctx.lineCap = 'round';
    this.textures = buildTextures(theme, dpi);
    this.meter = null;
    this.backdrop = null;
  }

  press(lane, time) {
    this.pressedAt[lane] = time;
  }

  chordBurst(l1, l2, time, accent = false) {
    this.chordBursts.push({ l1: Math.min(l1, l2), l2: Math.max(l1, l2), time, accent });
  }

  hit(event) {
    this.hits.push(event);
    this.lastHit[event.lane] = event;
    if (!event.tail && event.rating !== 'miss') {
      this.recentOffsets.push({ ms: Math.round(event.delta * 1000), rating: event.rating, time: event.time });
      if (this.recentOffsets.length > 6) this.recentOffsets.shift();
    }
    if (!event.combo) this.chain.length = 0;
    else if (!event.tail) {
      this.chain.push(event);
      if (this.chain.length > 5) this.chain.shift();
    }
    if (event.ignite) this.lastIgnition = event.time;
  }

  draw(e) {
    const ctx = this.ctx;
    if (this.resizeDirty) this._resize(e.theme);
    this.fever = e.run.fever && !this.reduced;
    if (!this.backdrop) {
      this.backdrop = buildBackdrop(this.hall, this.textures, e.theme, this.dpi);
      this.feverBackdrop = null;
    }
    if (this.fever && !this.feverBackdrop) {
      this.feverBackdrop = surface(W, H, this.dpi, g => {
        g.drawImage(this.backdrop, 0, 0, W, H);
        g.globalCompositeOperation = 'lighter';
        g.globalAlpha = 0.74;
        for (const side of [0, 1]) {
          if (side) {
            g.translate(W, 0);
            g.scale(-1, 1);
          }
          g.drawImage(this.textures.lightBanks[side], 0, 0, 488, 540);
          g.drawImage(this.textures.staff, 0, 26, 488, 252);
        }
      });
    }
    this.time = e.songTime;
    this.judge = e._judgeTime();
    this.beat = (this.judge - e.firstTime) / e.secPerBeat;
    this.pulse = Math.pow(1 - (this.beat - Math.floor(this.beat)), 3);
    this.approach = e.approach;
    this.bars = audio.getSpectrumBars(16);
    while (this.hits.length && this.time - this.hits[0].time > 1.3) this.hits.shift();
    while (this.chordBursts.length && this.time - this.chordBursts[0].time > 0.45) this.chordBursts.shift();
    while (this.recentOffsets.length && this.time - this.recentOffsets[0].time > 2.2) this.recentOffsets.shift();
    this.latest = this.hits.at(-1);
    this.age = this.latest ? Math.max(0, this.time - this.latest.time) : Infinity;

    // Subtle damped visual micro-punch on Perfect or FEVER ignition (never alters hitboxes).
    let shakeX = 0;
    let shakeY = 0;
    if (!this.reduced && this.latest && this.latest.rating === 'perfect' && this.age < 0.14) {
      const decay = 1 - this.age / 0.14;
      const amp = this.latest.ignite ? 5.0 : 2.5;
      shakeX = Math.sin(this.time * 115) * amp * decay * 0.45;
      shakeY = Math.cos(this.time * 140) * amp * decay * 0.85;
    }

    ctx.drawImage(this.fever ? this.feverBackdrop : this.backdrop, 0, 0, W, H);
    ctx.save();
    if (shakeX || shakeY) ctx.translate(shakeX, shakeY);
    this._lights(ctx);
    this._performer(ctx, e);
    if (e.relayPartner) this._relayPartner(ctx, e);
    this._feverMeter(ctx, e);
    this._lanes(ctx, e);
    this._chain(ctx);
    this._impacts(ctx);
    this._chordBursts(ctx);
    this._notes(ctx, e);
    ctx.restore();
    this._hud(ctx, e);
    if (e.songDuration - this.time < 1.2 && e.combo === e.notes.length && !e.activeHolds.some(Boolean)) {
      this.finale ??= e.run.result(e.notes);
      if (this.finale.fullCombo) this._ovation(ctx, e);
    }
    if (e.resumeLeft) this._resume(ctx, e);
  }

  _lights(ctx) {
    const { halos, tints } = this.textures;
    const t = this.time;
    ctx.save();
    ctx.globalCompositeOperation = 'lighter';
    glow(ctx, halos[2], CX, 218, 100, 75, 0.1 + this.pulse * 0.29);
    for (const i of [0, 1]) {
      if (this.fever) this._feverLights(ctx, i);
      const direction = i ? 1 : -1;
      const startX = CX + direction * 128;
      const moving = this.reduced ? 0 : t * (this.fever ? 0.63 : 0.38);
      for (let j = 0; j < 7; j++) {
        const u = (j / 7 + moving) % 1;
        const v = Math.sin(u * Math.PI);
        const x = startX + direction * (u * 495);
        const y = 244 + u * (j % 2 ? 453 : 406);
        const strength = v * (0.25 + this.bars[j] * 0.62);
        if (this.fever) {
          polygon(ctx, [x, y, x - direction * u * 32, y - u * 29], null, rgba(GOLD, strength), u * 3);
        }
        glint(ctx, x, y, 2.2 + this.bars[j] * 6, rgba(tints[i], strength), 1.55);
      }
    }
    const since = t - this.lastIgnition;
    if (this.fever && since < 0.9) {
      const u = clamp(since / 0.9);
      for (const side of [-1, 1]) {
        glow(ctx, halos[2], CX + side * (188 + 520 * u), 262 + 266 * u, 176, 512, (1 - u) * 0.67);
      }
    }
    ctx.restore();
  }

  _feverLights(ctx, side) {
    const { tints, halos, beams } = this.textures;
    const entrance = clamp((this.time - this.lastIgnition) / 0.36);
    const swell = 0.8 + this.pulse * 0.2;
    const beat = this.beat;
    ctx.save();
    if (side) {
      ctx.translate(W, 0);
      ctx.scale(-1, 1);
    }
    ctx.globalAlpha = (0.42 + entrance * 0.44) * swell;
    ctx.save();
    ctx.translate(106, 478);
    ctx.rotate(0.34 + Math.sin(beat * 0.88 + 1.62) * 0.29);
    ctx.drawImage(beams[2], -74,-488,148,488);
    ctx.restore();
    const offset = 26;
    for (let i = 0; i < 4; i++) {
      const u = (i/4 + this.time * 0.21) % 1;
      const v = 1 - u;
      const line = i % 4;
      // Along the same cubic as the five staves in play-art.
      const x = 3*v*v*u*127 + 3*v*u*u*304 + u*u*u*488;
      const y = v**3*(60+line*11) + 3*v*v*u*(175+line*9) + 3*v*u*u*(224+line*5) + u**3*105 + offset;
      const scale = (1-u*0.65) * 1.16;
      ctx.save();
      ctx.globalAlpha *= clamp((1-u)*4);
      ctx.translate(x,y);
      ctx.rotate(0.42 - u * 0.86);
      ctx.scale(side ? -scale : scale,scale);
      ellipse(ctx, 0,0,7,5,GOLD_INK);
      polygon(ctx,[6,0,6,-24],null,GOLD_INK,2.6);
      ctx.beginPath();
      ctx.moveTo(5,-25);
      ctx.bezierCurveTo(10,-21,21,-19,13,-8);
      ctx.bezierCurveTo(15,-15,11,-15,5,-18);
      ctx.closePath();
      ctx.fillStyle = GOLD_INK;
      ctx.fill();
      ctx.restore();
    }
    for (let i = 0; i < 9; i++) {
      const u = (this.time * (0.31 + (i%3)*0.13) + i*0.491) % 1;
      const x = (i*83.1)%296 + Math.sin(u*5+i)*18;
      const y = 490 - u * 420;
      if (x > rail(0,y) - 48) continue;
      const power = Math.sin(u * Math.PI);
      const r = (2 + i%6) * power;
      const color = i%3 ? GOLD_INK : tints[side];
      glint(ctx,x,y,r,rgba(color,0.85),1.5);
      if (i%3 === 0) glow(ctx,halos[2],x,y,20,20,0.48*power);
    }
    ctx.restore();
  }

  _performer(ctx, e) {
    const { halos } = this.textures;
    const x = 157;
    const y = 424;
    const h = 223;
    const moving = !this.reduced;
    const age = moving ? this.age : Infinity;
    const beat = moving ? this.pulse : 0;
    const isMiss = this.latest?.rating === 'miss' || this.latest?.rating === 'break';
    const jump = age < 0.31 ? Math.sin(age / 0.31 * Math.PI) : 0;
    const shift = jump * ((this.latest?.lane ?? 1.5) - 1.5);
    const hold = e.activeHolds.some(Boolean);
    const planted = ['piano', 'snare-drum', 'drum-kit', 'cello', 'guzheng', 'marimba'].includes(e.instrumentId);
    const col = e.aura.color;
    const strength = this.fever || hold ? 0.7 : 0.32 + beat * 0.22;
    glow(ctx, halos[0], x, y + 23, 161, 45, 0.48);
    if (this.podium.naturalWidth) {
      ctx.drawImage(this.podium, x - 120, y - 32, 240, 240 * this.podium.naturalHeight / this.podium.naturalWidth);
    }
    glow(ctx, halos[0], x, y - h * 0.57, 175, 198, 0.52);
    glow(ctx, halos[2], x, y - h * 0.53, 132, 154, strength);
    ctx.save();
    ctx.translate(x, y - h * 0.5);
    if (e.aura.id === 'aura_staff') {
      ctx.rotate(moving ? this.time * 0.33 : 0);
      for (let i = 0; i < 5; i++) ellipse(ctx, 0, 0, 104 + i * 5, 104 + i * 5, null, rgba(col, 0.58));
      for (let i = 0; i < 6; i++) {
        ctx.rotate(TAU / 6);
        ellipse(ctx, 0, 116, 6.5, 4.5, WHITE);
        polygon(ctx, [5,116, 5,97, 13,101], null, WHITE, 2.1);
      }
    } else if (e.aura.id === 'aura_starlight') {
      ctx.rotate(moving ? this.time * 0.18 : 0);
      for (let i = 0; i < 12; i++) {
        ctx.rotate(TAU / 12);
        const r = (i % 2 ? 116 : 132) + beat * 8;
        polygon(ctx, [-22,0, 22,0, 1,r], rgba(col, 0.62));
        glint(ctx, 0, r, i % 2 ? 5 : 9, WHITE, 1.6);
      }
    } else if (e.aura.id === 'aura_baroque') {
      ctx.rotate(moving ? this.time * 0.12 : 0);
      for (let i = 0; i < 16; i++) {
        const longRay = i % 2 === 0;
        const innerR = longRay ? 64 : 74;
        const outerR = (longRay ? 136 : 112) + beat * 8;
        const hw = longRay ? 7 : 5;
        ctx.rotate(TAU / 16);
        polygon(ctx, [-hw, -innerR, 0, -outerR, hw, -innerR], rgba(longRay ? '#ffd670' : '#e09934', longRay ? 0.68 : 0.48));
      }
      ellipse(ctx, 0, 0, 102 + beat * 5, 102 + beat * 5, null, rgba('#ffd670', 0.72), 2.2);
      ellipse(ctx, 0, 0, 120 + beat * 6, 120 + beat * 6, null, rgba('#fff5d1', 0.48), 1.4);
      for (let i = 0; i < 8; i++) {
        ctx.rotate(TAU / 8);
        glint(ctx, 0, 120 + beat * 6, 7 + beat * 2, '#fffbe6', 1.5);
      }
    }
    ctx.restore();
    glow(ctx, halos[2], x, y - 1, 133, 17, strength * 0.6);
    glow(ctx, this.textures.shadow, x, y - 2, planted ? 105 : 79, 14, 0.88 - jump * 0.21);
    const lift = planted ? 0 : (isMiss ? -4 : 7) * jump + (hold ? 2 : 0) + beat * 1.8;
    if (this.back?.naturalWidth) {
      ctx.save();
      ctx.translate(x, y - h / 2);
      if (moving && e.backId === 'back_astrolabe') ctx.rotate(this.time * 0.16);
      const w = 300 + 4 * beat;
      const height = w * this.back.naturalHeight / this.back.naturalWidth;
      ctx.drawImage(this.back, -w / 2, -height / 2, w, height);
      ctx.restore();
    }
    const img = this.performerImg;
    if (img?.naturalWidth) {
      const asp = img.naturalWidth / img.naturalHeight;
      let drawH = 236;
      let drawW = drawH * asp;
      if (drawW > 240) {
        drawW = 240;
        drawH = drawW / asp;
      }
      ctx.save();
      ctx.translate(x, y + 5 - lift);
      if (!planted) {
        ctx.rotate(shift * 0.04 + (moving ? Math.sin(this.beat * Math.PI) * 0.018 : 0));
      }
      ctx.drawImage(img, -drawW / 2, -drawH * 0.97, drawW, drawH);
      ctx.restore();
    }
    if (jump && !isMiss) {
      for (let j = 0; j < 5; j++) {
        const a = (j / 4 * 0.9 + 0.05) * Math.PI;
        glint(ctx, x + 114 * Math.cos(a), y - 93 - 145 * Math.sin(a) - lift, jump * 8);
      }
    }
  }

  _relayPartner(ctx, e) {
    const p = e.relayPartner;
    const x = 1148;
    const y = 516;
    const h = 192;
    const moving = !this.reduced;
    const beat = moving ? this.pulse : 0;
    glow(ctx, this.textures.halos[1], x, y + 18, 130, 36, 0.42);
    if (this.partnerPodium?.naturalWidth) {
      ctx.drawImage(this.partnerPodium, x - 92, y - 24, 184, 184 * this.partnerPodium.naturalHeight / this.partnerPodium.naturalWidth);
    }
    if (this.partnerBack?.naturalWidth) {
      ctx.save();
      ctx.translate(x, y - h * 0.5);
      const w = 224 + 3 * beat;
      const bh = w * this.partnerBack.naturalHeight / this.partnerBack.naturalWidth;
      ctx.drawImage(this.partnerBack, -w / 2, -bh / 2, w, bh);
      ctx.restore();
    }
    if (this.partnerImg?.naturalWidth) {
      const asp = this.partnerImg.naturalWidth / this.partnerImg.naturalHeight;
      let dh = h;
      let dw = dh * asp;
      if (dw > 192) { dw = 192; dh = dw / asp; }
      ctx.drawImage(this.partnerImg, x - dw / 2, y + 2 - dh * 0.97, dw, dh);
    }
    ctx.fillStyle = '#12234ae8';
    ctx.fillRect(x - 86, y + 36, 172, 42);
    ctx.strokeStyle = '#ff70becc';
    ctx.lineWidth = 1.2;
    ctx.strokeRect(x - 86, y + 36, 172, 42);
    const pName = (p.nickname || '乐友').slice(0, 7);
    type(ctx, `搭档 · ${pName}`, x, y + 51, 14, WHITE, 'center', ZH_FONT);
    const pInstName = (INSTRUMENTS[p.instrumentId] || INSTRUMENTS.flute).name;
    type(ctx, `${pInstName} 接力中`, x, y + 68, 12, '#ff9bd0', 'center', ZH_FONT);
  }

  _feverMeter(ctx, e) {
    const progress = Math.min(FEVER_COMBO, e.run.feverProgress);
    if (!this.meter || progress !== this.meterValue) {
      this.meterValue = progress;
      this.meter = surface(280, 280, this.dpi, c => {
        c.translate(140, 140);
        this._paintMeter(c, e);
      });
    }
    const compact = Boolean(e.relayPartner);
    ctx.save();
    ctx.translate(compact ? 1148 : W - 158, compact ? 224 : 323);
    if (compact) ctx.scale(0.72, 0.72);
    ctx.drawImage(this.meter, -140, -140, 280, 280);
    if (e.combo) {
      const a = (this.fever ? this.time * 0.45 : progress / FEVER_COMBO) * TAU - Math.PI / 2;
      const x = 79 * Math.cos(a);
      const y = 79 * Math.sin(a);
      glow(ctx, this.textures.halos[e.run.fever ? 2 : 1], x, y, 25, 25, 0.86);
      glint(ctx, x, y, 8 + this.pulse * 4, WHITE, 1.42);
    }
    ctx.restore();
  }

  _paintMeter(ctx, e) {
    const { halos } = this.textures;
    const charged = e.run.fever;
    const c = charged ? '#ffcc56' : '#ff91ca';
    ctx.save();
    ctx.lineCap = 'butt';
    glow(ctx, halos[charged ? 2 : 1], 0, 0, 156, 156, charged ? 0.55 + this.pulse * 0.23 : 0.35);
    ctx.drawImage(this.textures.dial, -140, -140, 280, 280);
    if (charged) glow(ctx, halos[2], 0, 0, 80, 80, 0.42 + this.pulse * 0.2);
    for (let i = 0; i < FEVER_COMBO; i++) {
      const a = (i / FEVER_COMBO - 0.25) * TAU;
      const b = a + TAU / FEVER_COMBO;
      const on = i < e.run.feverProgress;
      arc(ctx, 0, 0, 78.5, a + 0.037, b - 0.037, on ? c : '#42446b', 10);
      if (on) {
        arc(ctx, 0, 0, 81, a + 0.053, b - 0.053, WHITE, 2);
        glow(ctx, halos[charged ? 2 : 1], 77*Math.cos(a+0.25), 77*Math.sin(a+0.25), 26, 26, 0.46);
      }
    }
    glint(ctx, 0, -44, charged ? 12 + this.pulse * 3 : 9, c, 1.37);
    type(ctx, 'F E V E R', 0, -20, 20, charged ? '#fff3c6' : '#ffd8e8');
    if (charged) {
      type(ctx, '×1.5', 0, 19, 44, GOLD_INK, 'center', DRAW_FONT, 3);
    } else {
      type(ctx, String(e.run.feverProgress), 0, 20, 40, WHITE, 'right');
      type(ctx, '/ 12', 6, 21, 24, '#cbc7e7', 'left');
    }
    polygon(ctx, [-20,46, 20,46], null, '#ffdb91', 1);
    diamond(ctx, 0, 46, 5, 4, GOLD_INK);
    ctx.restore();
  }

  _lanes(ctx, e) {
    const { tints, halos, targets } = this.textures;
    const tier = e.combo >= 40 ? 1 : e.combo >= 24 ? 0.5 : 0;
    const lastChord = this.chordBursts.at(-1);
    const chordFlash = !this.reduced && lastChord ? clamp(1 - (this.time - lastChord.time) / 0.28) : 0;
    if (tier > 0 || chordFlash > 0) {
      ctx.save();
      ctx.globalCompositeOperation = 'lighter';
      if (tier > 0) {
        const edgeAlpha = (0.14 + 0.1 * this.pulse) * tier;
        for (const side of [0, 1]) {
          const ux = side ? 4.08 : -0.08;
          polygon(ctx, [rail(ux, FAR_Y), FAR_Y, rail(ux, LINE_Y), LINE_Y], null, rgba(tints[side], edgeAlpha), 10 * tier);
        }
      }
      if (chordFlash > 0) {
        glow(ctx, halos[lastChord.accent ? 2 : 0], CX, LINE_Y, widthAt(LINE_Y) * 0.9, 64, chordFlash * 0.42);
      }
      ctx.restore();
    }
    const beat = Math.ceil(this.beat);
    for (let i = beat; (i - this.beat) * e.secPerBeat < this.approach; i++) {
      const y = projectY((i - this.beat) * e.secPerBeat, this.approach);
      const u = (y - FAR_Y) / (LINE_Y - FAR_Y);
      const a = Math.min(1, u * 4);
      const strong = i % 4 === 0;
      polygon(ctx, [rail(0,y),y, rail(4,y),y], null, rgba('#abcafa', a * (strong ? 0.24 : 0.13)), 0.8 + u);
      for (const side of [0, 1]) {
        const x = rail(side ? 4.08 : -0.08, y);
        const r = 4 + u * 6;
        glow(ctx, halos[side], x, y, 26, 26, a * 0.8);
        diamond(ctx, x, y, r, r, strong ? GOLD_INK : tints[side], '#fff', 1);
      }
    }

    for (let lane = 0; lane < 4; lane++) {
      const s = pair(lane);
      const x = center(lane);
      const event = this.lastHit[lane];
      const since = event ? this.time - event.time : Infinity;
      const held = e.activeHolds[lane];
      const miss = event && ['miss','break'].includes(event.rating) && since < 0.4;
      const color = miss ? ERROR : held ? tints[2] : tints[s];
      const depth = Math.max(
        clamp(1 - since / 0.37), clamp(1 - (this.time - this.pressedAt[lane]) / 0.16) * 0.42,
        held ? 0.72 + this.pulse * 0.24 : e.lanePressed[lane] ? 0.42 : 0,
      );
      if (depth > 0) {
        const y = FAR_Y + 50;
        const fg = gradient(ctx, 0, y, 0, LINE_Y, [
          [0, rgba(color, 0)], [0.58, rgba(color, depth * 0.085)], [1, rgba(color, depth * 0.54)],
        ]);
        polygon(ctx, [rail(lane,y),y, rail(lane+1,y),y, rail(lane+1,LINE_Y),LINE_Y, rail(lane,LINE_Y),LINE_Y], fg);
        for (const i of [lane, lane+1]) {
          polygon(ctx, [rail(i,y),y, rail(i,LINE_Y),LINE_Y], null, fg, 4.8);
        }
        glow(ctx, halos[miss ? 3 : held ? 2 : s], x, LINE_Y, 152, 87, depth * 0.8);
      }
      const keyY = LINE_Y + 75;
      if (e.lanePressed[lane]) {
        glow(ctx, halos[s], x, keyY, 81, 38, 0.9);
        polygon(ctx, [x-49,keyY, x-27,keyY-23, x+27,keyY-23, x+49,keyY, x+27,keyY+23, x-27,keyY+23],
          rgba(color, 0.7), WHITE, 2);
      }
      type(ctx, KEYS[lane], x, keyY + 2, 33, e.lanePressed[lane] ? DARK : WHITE);
      const recoil = !this.reduced && event && !miss && since < 0.16 ? (1 - since / 0.16) * (event.rating === 'perfect' ? 1 : 0.65) : 0;
      const rx = 1 + recoil * 0.08;
      const ry = 1 - recoil * 0.14;
      ctx.save();
      ctx.translate(x, LINE_Y + recoil * 5);
      ctx.scale(rx, ry);
      ctx.drawImage(targets[s], -129, -52, 258, 104);
      ctx.restore();
      if (this.pulse > 0.08) {
        const r = 1 - this.pulse;
        ellipse(ctx, x, LINE_Y, 86 + r * 18, 24 + r * 7, null, rgba(color, this.pulse * 0.6), 1.5);
      }
      if (held) {
        const fraction = clamp((this.judge - held.hitTime) / held.durSec);
        const ready = held.endTime - this.judge <= 0.15;
        ctx.save();
        ctx.translate(x, LINE_Y);
        ctx.scale(1, 0.32);
        arc(ctx, 0, 0, 95, -Math.PI/2, TAU * fraction - Math.PI/2, tints[2], 7);
        ctx.restore();
        glow(ctx, halos[2], x, LINE_Y, 121, 48, 0.75 + this.pulse * 0.22);
        type(ctx, ready ? '松开' : '按住', x, LINE_Y + 38, 20, ready ? WHITE : GOLD_INK, 'center', ZH_FONT, 3);
      } else if (since < 0.47 && event.points) {
        ctx.save();
        ctx.globalAlpha = clamp((0.47 - since) * 6);
        type(ctx, '+' + event.points, x, LINE_Y + 41, 25, event.fever ? GOLD_INK : WHITE,
          'center', DRAW_FONT, 4);
        ctx.restore();
      }
    }
  }

  _chain(ctx) {
    if (this.chain.length < 2) return;
    const { halos } = this.textures;
    // A short comet sweeps between consecutive receptors. The path stays
    // below the hit line and clears before the next note reaches the keys.
    ctx.save();
    ctx.globalCompositeOperation = 'lighter';
    for (let i = 1; i < this.chain.length; i++) {
      const from = this.chain[i - 1];
      const to = this.chain[i];
      const age = this.time - to.time;
      if (age > 0.68 || age < 0) continue;
      const x0 = center(from.lane);
      const x1 = center(to.lane);
      const y = LINE_Y + 5;
      const power = clamp(1 - age / 0.68);
      const c = to.fever ? GOLD : '#a5eaff';
      const t = clamp(age / 0.12);
      const mid = (x0 + x1) / 2;
      const peak = 24 + Math.abs(x1 - x0) * 0.027;
      ctx.globalAlpha = power;
      if (x0 === x1) {
        ellipse(ctx, x1, y, 59 + age * 73, 22 + age * 31, null, rgba(c, 0.72), 2.4);
      } else {
        const endX = x0 + (x1 - x0) * t;
        const endY = y + 4 * peak * t * (1 - t);
        ctx.beginPath();
        ctx.moveTo(x0, y);
        ctx.quadraticCurveTo(x0 + (mid - x0)*t, y + peak*2*t, endX, endY);
        ctx.strokeStyle = rgba(c, 0.23);
        ctx.lineWidth = 10;
        ctx.stroke();
        ctx.strokeStyle = c;
        ctx.lineWidth = 2;
        ctx.stroke();
        glow(ctx, halos[2], endX, endY, 42, 20, 0.9);
        glint(ctx, endX, endY, 15);
        for (let k = 1; k <= 4; k++) {
          const f = k / 5;
          if (f < t) diamond(ctx, x0 + (x1 - x0)*f, y+4*peak*f*(1-f), 4, 3, WHITE);
        }
      }
    }
    ctx.restore();
  }

  _chordBursts(ctx) {
    const { halos, tints } = this.textures;
    ctx.save();
    ctx.globalCompositeOperation = 'lighter';
    for (const cb of this.chordBursts) {
      const age = this.time - cb.time;
      if (age < 0 || age > 0.42) continue;
      const p = age / 0.42;
      const k = 1 - Math.pow(1 - p, 2.4);
      const fade = Math.pow(1 - p, 1.45);
      const x1 = center(cb.l1);
      const x2 = center(cb.l2);
      const mid = (x1 + x2) * 0.5;
      const col = cb.accent ? GOLD : tints[0];
      glow(ctx, halos[cb.accent ? 2 : 0], mid, LINE_Y, Math.abs(x2 - x1) * 0.62 + 64 * k, 30 + 36 * (1 - k), 0.65 * fade);
      ctx.beginPath();
      for (let i = 0; i <= 24; i++) {
        const u = i / 24;
        const x = x1 + (x2 - x1) * u;
        const y = LINE_Y - Math.sin(u * Math.PI) * (16 + 26 * k);
        if (i === 0) ctx.moveTo(x, y);
        else ctx.lineTo(x, y);
      }
      ctx.strokeStyle = rgba(col, 0.44 * fade);
      ctx.lineWidth = 16 * (1 - k * 0.45);
      ctx.stroke();
      ctx.strokeStyle = rgba(WHITE, 0.9 * fade);
      ctx.lineWidth = 3.2 * (1 - k * 0.4);
      ctx.stroke();
      glint(ctx, x1, LINE_Y, (22 + 16 * k) * fade, rgba(WHITE, fade), 1.4);
      glint(ctx, x2, LINE_Y, (22 + 16 * k) * fade, rgba(WHITE, fade), 1.4);
    }
    ctx.restore();
  }

  _notes(ctx, e) {
    const { glyphs, reflections, halos } = this.textures;
    // Draw all sustain bodies before the next sculpted notehead on a shared beat.
    for (const n of e.notes) {
      if (!n.isHold || (n.state !== 'holding' && n.state !== 'pending')) continue;
      const held = n.state === 'holding';
      const remaining = n.hitTime - this.judge;
      if (remaining > this.approach) continue;
      const y = held ? LINE_Y : projectY(remaining, this.approach);
      const next = e.notes[n.id + 1];
      const joined = next && next.lane === n.lane && Math.abs(next.hitTime - n.endTime) < 0.001;
      ctx.save();
      ctx.globalAlpha = held ? (this.engine?.modifiers?.hidden ? 0.28 : 1) : this._noteAlpha(remaining);
      this._ribbon(ctx, n, y, held, joined);
      ctx.restore();
    }
    // Draw Trill crystal waves and Glissando diagonal ribbons behind sculpted noteheads.
    for (const n of e.notes) {
      if (n.special !== 'trill' && n.special !== 'gliss') continue;
      const isDone = n.state === 'done' || n.state === 'hit';
      const active = (n.special === 'trill' && e.activeTrills?.some(t => t.note === n)) ||
        (n.special === 'gliss' && e.activeGliss?.some(g => g.note === n));
      if (n.state !== 'pending' && !active) continue;
      const remHead = Math.max(0, n.hitTime - this.judge);
      const remEnd = n.endTime - this.judge;
      if (remHead > this.approach || remEnd < -0.1) continue;
      const hy = projectY(remHead, this.approach);
      const ty = projectY(Math.min(this.approach, Math.max(0, remEnd)), this.approach);
      const hx = rail(n.lane + 0.5, hy);
      const scH = widthAt(hy) / widthAt(LINE_Y);
      const scT = widthAt(ty) / widthAt(LINE_Y);
      const alpha = isDone ? 0.95 : this._noteAlpha(remHead);
      ctx.save();
      ctx.globalAlpha = alpha;
      if (n.special === 'trill') {
        const steps = 16;
        const leftW = [];
        const rightW = [];
        const midW = [];
        for (let i = 0; i <= steps; i++) {
          const u = i / steps;
          const y = hy + (ty - hy) * u;
          const sc = scH + (scT - scH) * u;
          const wave = Math.sin(u * 14 - this.time * 16) * (active ? 13 : 9) * sc;
          const hw = 30 * sc;
          leftW.push([hx - hw + wave * 0.4, y]);
          rightW.push([hx + hw + wave * 0.4, y]);
          midW.push([hx + wave, y]);
        }
        ctx.beginPath();
        ctx.moveTo(leftW[0][0], leftW[0][1]);
        for (const pt of leftW) ctx.lineTo(pt[0], pt[1]);
        for (let i = rightW.length - 1; i >= 0; i--) ctx.lineTo(rightW[i][0], rightW[i][1]);
        ctx.closePath();
        ctx.fillStyle = active ? 'rgba(98,255,212,0.34)' : 'rgba(98,255,212,0.22)';
        ctx.fill();
        ctx.strokeStyle = '#ffd96a';
        ctx.lineWidth = Math.max(1.2, 2.2 * scH);
        ctx.stroke();
        ctx.beginPath();
        midW.forEach((pt, idx) => idx ? ctx.lineTo(pt[0], pt[1]) : ctx.moveTo(pt[0], pt[1]));
        ctx.strokeStyle = WHITE;
        ctx.lineWidth = Math.max(1.2, 2.6 * scH);
        ctx.stroke();
        const remHits = Math.max(0, (n.trillHits || 3) - (n.trillDone || 0));
        if (remHits > 0) {
          ctx.fillStyle = '#0c3638f0';
          ctx.fillRect(hx - 24 * scH, hy - 68 * scH, 48 * scH, 22 * scH);
          ctx.strokeStyle = '#ffd96a';
          ctx.lineWidth = 1.2;
          ctx.strokeRect(hx - 24 * scH, hy - 68 * scH, 48 * scH, 22 * scH);
          type(ctx, `连打×${remHits}`, hx, hy - 57 * scH, Math.max(10, Math.round(13 * scH)), '#ffd96a', 'center', ZH_FONT);
        }
      } else {
        const tx = rail((n.glissTo ?? 3) + 0.5, ty);
        const dir = tx >= hx ? 1 : -1;
        const grad = ctx.createLinearGradient(hx, hy, tx, ty);
        grad.addColorStop(0, '#59ecff');
        grad.addColorStop(0.35, '#a98cff');
        grad.addColorStop(0.7, '#ff7ad6');
        grad.addColorStop(1, '#ffe27a');
        ctx.beginPath();
        ctx.moveTo(hx - 20 * scH, hy);
        ctx.bezierCurveTo(hx - 20 * scH, (hy + ty) * 0.5, tx - 20 * scT, (hy + ty) * 0.5, tx - 20 * scT, ty);
        ctx.lineTo(tx + 20 * scT, ty);
        ctx.bezierCurveTo(tx + 20 * scT, (hy + ty) * 0.5, hx + 20 * scH, (hy + ty) * 0.5, hx + 20 * scH, hy);
        ctx.closePath();
        ctx.fillStyle = grad;
        ctx.globalAlpha *= active ? 0.52 : 0.36;
        ctx.fill();
        ctx.globalAlpha = alpha;
        ctx.beginPath();
        ctx.moveTo(hx, hy);
        ctx.bezierCurveTo(hx, (hy + ty) * 0.5, tx, (hy + ty) * 0.5, tx, ty);
        ctx.strokeStyle = WHITE;
        ctx.lineWidth = Math.max(1.5, 3.0 * scH);
        ctx.stroke();
        diamond(ctx, tx, ty, 15 * scT, 10 * scT, WHITE, '#59ecff', 2);
        ctx.fillStyle = '#2a1746f0';
        ctx.fillRect(hx - 26 * scH, hy - 68 * scH, 52 * scH, 22 * scH);
        ctx.strokeStyle = '#ffe27a';
        ctx.lineWidth = 1.2;
        ctx.strokeRect(hx - 26 * scH, hy - 68 * scH, 52 * scH, 22 * scH);
        type(ctx, dir > 0 ? '滑扫→' : '←滑扫', hx, hy - 57 * scH, Math.max(10, Math.round(13 * scH)), '#ffe27a', 'center', ZH_FONT);
      }
      ctx.restore();
    }
    for (const [a, b] of e.chordBridges) {
      if (a.state !== 'pending' && a.state !== 'holding') continue;
      if (b.state !== 'pending' && b.state !== 'holding') continue;
      const remaining = a.state === 'holding' || b.state === 'holding' ? 0 : a.hitTime - this.judge;
      if (remaining > this.approach) continue;
      const y = projectY(remaining, this.approach);
      const scale = widthAt(y) / widthAt(LINE_Y);
      const line = [rail(a.lane + 0.5, y), y, rail(b.lane + 0.5, y), y];
      ctx.save();
      ctx.globalAlpha = this._noteAlpha(remaining);
      ctx.shadowColor = ICE_INK;
      ctx.shadowBlur = 14 * scale;
      polygon(ctx, line, null, '#5cdcffac', 10 * scale);
      polygon(ctx, line, null, WHITE, 3 * scale);
      ctx.restore();
    }
    for (let i = e.notes.length - 1; i >= 0; i--) {
      const n = e.notes[i];
      const held = n.state === 'holding';
      if (!held && n.state !== 'pending') continue;
      const remaining = n.hitTime - this.judge;
      if (remaining > this.approach) continue;
      const y = held ? LINE_Y : projectY(remaining, this.approach);
      const x = rail(n.lane + 0.5, y);
      const scale = widthAt(y) / widthAt(LINE_Y);
      const s = pair(n.lane);
      const notation = n.notation || (n.isHold ? 'half' : n.noteType === 'eighth' ? 'eighth' : 'quarter');
      const set = glyphs[notation] || glyphs.quarter;
      const img = set[n.isHold ? 2 : s];
      const pulse = held ? 1 + 0.06 * Math.sin(this.beat * Math.PI * 4) : 1;
      const sc = scale * pulse;
      const w = 248 * sc;
      const h = 216 * sc;
      ctx.globalAlpha = held ? 1 : this._noteAlpha(remaining);
      if (y < LINE_Y) {
        ctx.save();
        ctx.globalAlpha *= clamp((LINE_Y - y) / 42) * (this.fever ? 0.39 : 0.29);
        ctx.translate(x, y + 6 * scale);
        ctx.transform(1,0,(x-CX) / widthAt(y) * 1.8,1,0,0);
        ctx.drawImage(reflections[n.isHold ? 2 : s], -124 * scale, 0, 248 * scale, 83 * scale);
        ctx.restore();
      }
      const bloom = held ? 1 : clamp(1 - Math.abs(remaining) / 0.16);
      if (held) {
        glow(ctx, halos[2], x, y - 16 * sc, 96 * sc, 66 * sc, 0.78);
      } else if (bloom > 0.02) {
        glow(ctx, halos[n.isHold ? 2 : s], x, y, 104 * sc, 34 * sc, bloom * 0.45);
      }
      ctx.drawImage(img, x - 124 * sc, y - 160 * sc, w, h);
      if (n.accent) accentCrown(ctx, x, y, sc, this.reduced ? 0 : Math.sin(this.time * 11));
      else if (held) glint(ctx, x, y, 22 * sc, WHITE, 1.15);
      ctx.globalAlpha = 1;
    }
  }

  _noteAlpha(remaining) {
    let alpha = clamp((this.approach - remaining) / 0.14) * clamp(1 + remaining * 3.4);
    if (this.engine?.modifiers?.hidden) {
      alpha *= clamp((remaining - this.approach * 0.14) / (this.approach * 0.28));
    }
    return alpha;
  }

  _ribbon(ctx, n, head, held, joined) {
    const { tints, halos, tail } = this.textures;
    const color = tints[2];
    const remaining = n.endTime - this.judge;
    const end = clamp(projectY(remaining, this.approach), FAR_Y, head);
    const x = rail(n.lane + 0.5, end);
    const scale = widthAt(end) / widthAt(LINE_Y);
    const mid = n.lane + 0.5;
    if (head - end > 0.5) {
      const fog = clamp((remaining - this.approach) * 6);
      const edge = (c, alpha = 1) => gradient(ctx, 0, end, 0, end + 54, [
        [0, rgba(c, (1-fog) * alpha)], [1, rgba(c, alpha)],
      ]);
      const body = gradient(ctx, 0, end, 0, head, [
        [0, rgba(color, 0.59*(1-fog))], [0.15, '#ef7b362a'], [0.7, rgba(color, 0.5)], [1, rgba(color, 0.9)],
      ]);
      const ribbon = (half, fill, rim, width) => polygon(ctx, [
        rail(mid-half,end),end, rail(mid+half,end),end, rail(mid+half,head),head, rail(mid-half,head),head,
      ], fill, rim, width);
      ribbon(0.28, edge('#2e1d3d', 0.86), edge(color), 2.7);
      ribbon(0.248, body, edge('#fff6d9'), 1.8);
      ribbon(0.10, edge(color, held ? 0.52 : 0.29));
      for (const side of [-1, 1]) {
        const u = mid + side * 0.18;
        polygon(ctx, [rail(u,end),end, rail(u,head),head], null, edge(WHITE, 0.55), 1.2);
      }
      // Chevrons are spaced in beat time, not screen pixels.
      for (let left = remaining - this.engine.secPerBeat * 0.5;
        left > Math.max(0, n.hitTime - this.judge); left -= this.engine.secPerBeat * 0.5) {
        const y = projectY(left, this.approach);
        if (y < end + 10 || y > head - 10) continue;
        const cx = rail(mid, y);
        const r = widthAt(y) / widthAt(LINE_Y) * 22;
        polygon(ctx, [cx-r,y-r*0.43, cx,y, cx+r,y-r*0.43, cx,y+r*0.37], rgba(WHITE, held ? 0.95 : 0.68));
      }
      if (held) {
        const p = (this.time * 3.6) % 1;
        const y = end + (head - end) * p;
        glow(ctx, halos[2], rail(mid,y), y, 92 * widthAt(y)/920, 26, 0.8);
      }
    }
    if (remaining <= this.approach) {
      if (joined) {
        // Same-lane rearticulation: keep the next tap readable inside a
        // gold release bracket instead of stacking two opaque note heads.
        for (const s of [-1, 1]) {
          const off = scale * s;
          polygon(ctx, [x+86*off,end-16*scale, x+108*off,end, x+86*off,end+16*scale],
            null, color, 4.5 * scale);
          glint(ctx, x+108*off, end, 8*scale);
        }
      } else {
        ctx.drawImage(tail, x - 79*scale, end - 45*scale, 158*scale, 90*scale);
      }
    }
    if (held) {
      const cx = center(n.lane);
      glint(ctx, cx, LINE_Y, 38 + 17 * this.pulse, '#fff', 0.61);
      if (!this.reduced) for (let i = 0; i < 10; i++) {
        const p = (this.time * 2.5 + i * 0.31) % 1;
        const dx = (i % 2 ? 1 : -1) * (41 + p * (18 + i*2));
        glint(ctx, cx + dx, LINE_Y - p * 97, (1-p) * 9, WHITE, 1.7);
      }
    }
  }

  _impacts(ctx) {
    const { halos, bursts, tints } = this.textures;
    for (const hit of this.hits) {
      const elapsed = this.time - hit.time;
      const miss = hit.rating === 'miss' || hit.rating === 'break';
      const perfect = hit.rating === 'perfect';
      const duration = miss || !perfect || this.reduced ? 0.38 : 0.54;
      if (elapsed >= duration || elapsed < 0) continue;
      const x = center(hit.lane);
      const k = elapsed / duration;
      const power = (1 - k) ** 1.5;
      const index = hit.hold || hit.accent || hit.fever ? 2 : pair(hit.lane);
      const col = tints[index];
      ctx.save();
      ctx.translate(x, LINE_Y);
      if (hit.accent) {
        glow(ctx, halos[2], 0, -25, 145, 125, power);
        glint(ctx, 0, -26, 58 * power, GOLD, 1.45);
      }
      if (miss) {
        ctx.globalAlpha = power;
        glow(ctx, halos[3], 0, 0, 95, 43, 0.58);
        for (const s of [-1, 1]) {
          polygon(ctx, [s*13,-13, -s*13,13], null, '#ffe2e4', 4.5);
          polygon(ctx, [s*37,-12, s*67,0, s*37,12], null, ERROR, 3);
        }
        ctx.restore();
        continue;
      }
      const strength = perfect ? 1 : hit.rating === 'good' ? 0.67 : 0.43;
      const scale = this.reduced ? 0.52 : strength * (0.74 + k * 0.66);
      const fxId = this.engine?.hitFx?.id || 'fx_prism';
      if (fxId === 'fx_gold_notes') {
        const gold = '#ffd670';
        const champ = '#fff4cf';
        const pillarH = (perfect ? 275 : 180) * (1 - k * 0.30);
        const pillarW = (perfect ? 84 : 56) * (1 - k * 0.40);
        const pGrad = gradient(ctx, 0, -pillarH, 0, 0, [[0, rgba(gold, 0)], [1, rgba(gold, power * 0.42 * strength)]]);
        polygon(ctx, [-pillarW * 0.58, -pillarH, pillarW * 0.58, -pillarH, pillarW, 0, -pillarW, 0], pGrad);
        ctx.globalCompositeOperation = 'lighter';
        glow(ctx, halos[2], 0, -8, 165 * strength, 62, power * 0.88);
        for (let ri = 0; ri < 3; ri++) {
          const rr = (32 + ri * 18) + k * (74 + ri * 20);
          ellipse(ctx, 0, 0, rr, rr * 0.33, null, rgba(ri === 1 ? champ : gold, power * (0.95 - ri * 0.2)), (2.8 - ri * 0.6) * strength);
        }
        if (!this.reduced) {
          const ncount = perfect ? 10 : 6;
          for (let j = 0; j < ncount; j++) {
            const spread = (j - (ncount - 1) * 0.5) * (perfect ? 20 : 16);
            const lift = 22 + k * (92 + ((j * 19) % 72));
            const px = spread * (0.6 + k * 0.65) + Math.sin(k * 7 + j) * 8;
            type(ctx, j % 3 === 0 ? '♫' : '♪', px, -lift, j % 2 === 0 ? 24 : 19, rgba(j % 2 === 0 ? champ : gold, power), 'center', ZH_FONT);
          }
          for (let j = 0; j < 10; j++) {
            const a = -Math.PI * (0.08 + 0.84 * ((j * 0.618) % 1));
            glint(ctx, Math.cos(a) * (45 + k * 112), Math.sin(a) * (26 + k * 66), (7 + j % 4 * 2) * power, champ, 1.4);
          }
        }
        diamond(ctx, 0, 0, 38 * power * strength, 24 * power * strength, rgba(champ, power * 0.9));
        glint(ctx, 0, 0, 34 * power * strength, WHITE, 1.3);
      } else if (fxId === 'fx_petal') {
        const crimson = '#ff5c8a';
        const ruby = '#e62b5c';
        const warm = '#ffbe6b';
        const pillarH = (perfect ? 265 : 175) * (1 - k * 0.34);
        const pillarW = (perfect ? 82 : 56) * (1 - k * 0.44);
        const pGrad = gradient(ctx, 0, -pillarH, 0, 0, [[0, rgba(warm, 0)], [1, rgba(ruby, power * 0.38 * strength)]]);
        polygon(ctx, [-pillarW * 0.62, -pillarH, pillarW * 0.62, -pillarH, pillarW, 0, -pillarW, 0], pGrad);
        ctx.globalCompositeOperation = 'lighter';
        glow(ctx, halos[1], 0, -6, 155 * strength, 58, power * 0.82);
        ellipse(ctx, 0, 0, 48 + k * 96, 16 + k * 34, null, rgba(crimson, power), 3.4 * strength);
        ellipse(ctx, 0, 0, 30 + k * 124, 10 + k * 42, null, rgba(warm, power * 0.86), 2.2);
        if (!this.reduced) {
          const pcount = perfect ? 16 : 9;
          for (let j = 0; j < pcount; j++) {
            const ba = -Math.PI * (0.04 + 0.92 * ((j * 0.547) % 1));
            const drift = Math.sin(k * 8 + j * 1.3) * 14;
            const dist = (50 + ((j * 23.1) % 102)) * strength * k;
            const px = Math.cos(ba) * dist + drift;
            const py = Math.sin(ba) * dist * 0.78 + k * k * 42;
            const ps = (9 + (j % 4) * 2.5) * (0.65 + 0.35 * power);
            ctx.save();
            ctx.translate(px, py);
            ctx.rotate(ba + k * 2.8 * (j % 2 === 0 ? 1 : -1));
            ctx.scale(1, 0.58);
            polygon(ctx, [-ps, 0, -ps * 0.25, -ps * 0.85, ps * 1.15, 0, -ps * 0.25, ps * 0.85], rgba(j % 3 === 0 ? crimson : j % 3 === 1 ? ruby : warm, power));
            ctx.restore();
          }
        }
        glint(ctx, 0, 0, 30 * power * strength, '#fff9e4', 1.3);
      } else if (fxId === 'fx_celestial') {
        const cyan = '#80d8ff';
        const violet = '#b88cff';
        const starW = '#eef9ff';
        const pillarH = (perfect ? 310 : 200) * (1 - k * 0.28);
        const pillarW = (perfect ? 88 : 58) * (1 - k * 0.42);
        const pGrad = gradient(ctx, 0, -pillarH, 0, 0, [[0, rgba(violet, 0)], [1, rgba(cyan, power * 0.42 * strength)]]);
        polygon(ctx, [-pillarW * 0.5, -pillarH, pillarW * 0.5, -pillarH, pillarW, 0, -pillarW, 0], pGrad);
        ctx.globalCompositeOperation = 'lighter';
        glow(ctx, halos[0], 0, -8, 165 * strength, 64, power * 0.82);
        for (let oi = 0; oi < 3; oi++) {
          ctx.save();
          ctx.rotate(-0.28 + oi * 0.28);
          const orx = (48 + oi * 20) + k * (86 + oi * 20);
          ellipse(ctx, 0, 0, orx, orx * 0.30, null, rgba(oi % 2 === 0 ? cyan : violet, power * 0.9), 2.4 - oi * 0.3);
          const sa = k * 4.5 + oi * 2.1;
          glint(ctx, Math.cos(sa) * orx, Math.sin(sa) * orx * 0.30, 10 * power, starW, 1.3);
          ctx.restore();
        }
        if (!this.reduced) {
          const ccount = perfect ? 16 : 9;
          for (let j = 0; j < ccount; j++) {
            const a = -Math.PI * (0.04 + 0.92 * ((j * 0.635) % 1));
            const dx = Math.cos(a);
            const dy = Math.sin(a) * 0.82;
            const dist = (68 + ((j * 21.7) % 94)) * strength * k;
            const px = dx * dist;
            const py = dy * dist;
            const tl = (1 - k) * 42 + 10;
            polygon(ctx, [px - dx * tl, py - dy * tl, px, py], null, rgba(j % 2 === 0 ? cyan : violet, power * 0.82), 2.5);
            glint(ctx, px, py, (8 + j % 3 * 3) * power, starW, 1.35);
          }
        }
        glint(ctx, 0, 0, 42 * power * strength, WHITE, 1.3);
      } else {
        // Default: fx_prism
        const pillarH = (perfect ? 290 : 185) * (1 - k * 0.35);
        const pillarW = (perfect ? 86 : 58) * (1 - k * 0.45);
        const pGrad = gradient(ctx, 0, -pillarH, 0, 0, [[0, rgba(col, 0)], [1, rgba(col, power * 0.36 * strength)]]);
        polygon(ctx, [-pillarW * 0.65, -pillarH, pillarW * 0.65, -pillarH, pillarW, 0, -pillarW, 0], pGrad);
        ctx.globalAlpha = power * strength * 0.92;
        ctx.drawImage(bursts[index], -195*scale, -180*scale, 390*scale, 242*scale);
        ctx.globalCompositeOperation = 'lighter';
        const r = 52 + (1 - (1 - k) ** 3) * (perfect ? 104 : 66);
        ellipse(ctx, 0, 0, r, r * 0.34, null, col, 3.4);
        if (perfect) {
          ellipse(ctx, 0, 0, r * 0.81, r * 0.23, null, WHITE, 2.0);
          ellipse(ctx, 0, 0, r * 1.24, r * 0.40, null, rgba(tints[pair(hit.lane)], 0.72), 1.8);
          glow(ctx, halos[2], 0, -8, 128, 52, 0.44);
          for (const s of [-1, 1]) {
            polygon(ctx, [s * 18, -5 * power, s * (148 + k * 42), 0, s * 18, 5 * power], rgba(WHITE, power * 0.82));
          }
        }
        if (!this.reduced) {
          const count = perfect ? 20 : 9;
          for (let j = 0; j < count; j++) {
            const a = j * 2.39996 + hit.lane * 0.65;
            const spread = 0.65 + (j % 5) * 0.12;
            const radius = (18 + 156 * (1 - (1 - k) ** 2)) * spread * strength;
            const dx = radius * Math.cos(a);
            const dy = radius * (-0.38 + 0.74 * Math.sin(a)) + k*k * 72 - 12;
            const size = 4.5 + j % 7;
            if (j % 3 === 0) glint(ctx, dx, dy, size, WHITE, 1.45);
            else if (perfect && j % 5 === 0) type(ctx, '♪', dx, dy - 6, 17, rgba(GOLD_INK, power), 'center', ZH_FONT);
            else diamond(ctx, dx, dy, size * 0.34, size * 0.88, j % 2 ? col : GOLD_INK);
          }
        }
      }
      ctx.restore();
    }
  }

  _hud(ctx, e) {
    const { tints, halos } = this.textures;
    const progress = clamp(this.time / e.songDuration);
    const x1 = 98;
    const x2 = W - x1;
    const x = x1 + (x2 - x1) * progress;
    const y = 10;
    polygon(ctx, [x1,y, x2,y], null, '#080e27', 6);
    polygon(ctx, [x1,y, x2,y], null, '#ffedbd57', 2);
    polygon(ctx, [x1,y, x,y], null, gradient(ctx,x1,0,x2,0, [
      [0,tints[0]], [0.52,WHITE], [1,tints[1]],
    ]), 3);
    for (let i = 0; i <= 4; i++) {
      diamond(ctx, x1 + (x2-x1)*i/4, y, 5, 5, i <= progress*4 ? WHITE : '#826e73');
    }
    glow(ctx, halos[2], x, y, 42, 15);
    glint(ctx, x, y, 14, WHITE, 0.61);

    const song = e.piece.title;
    type(ctx, song, x1, 46, song.length > 7 ? 28 : 33, WHITE, 'left', ZH_FONT, 4);
    const name = INSTRUMENTS[e.instrumentId].name;
    type(ctx, name, x1, 82, 21, GOLD_INK, 'left', ZH_FONT, 3);
    const split = x1 + ctx.measureText(name).width + 16;
    diamond(ctx, split, 82, 3.5, 4.5, GOLD);
    type(ctx, Math.round(60 / e.secPerBeat) + ' BPM', split + 13, 83, 21, '#d4ddff', 'left', DRAW_FONT, 3);
    if (e.demo) {
      polygon(ctx, [x1,108, x1+13,116, x1,124], ICE_INK, '#f6ffff', 1);
      type(ctx, '演奏示范', x1+22, 116, 21, ICE_INK, 'left', ZH_FONT, 3);
    }

    if (e.tourCtx) {
      ctx.fillStyle = '#192a54ee';
      ctx.fillRect(442, 24, 108, 30);
      ctx.strokeStyle = GOLD;
      ctx.lineWidth = 1.2;
      ctx.strokeRect(442, 24, 108, 30);
      type(ctx, `巡演 ${e.tourCtx.stage || 1}/${e.tourCtx.total || 3}`, 496, 39, 15, GOLD, 'center', ZH_FONT);
    }
    if (e.playMode !== 'normal') {
      const practice = e.playMode === 'practice';
      const y = e.demo ? 149 : 116;
      const ink = practice ? ICE_INK : GOLD_INK;
      ctx.fillStyle = DARK;
      ctx.fillRect(x1, y - 15, practice ? 130 : 190, 31);
      ctx.fillStyle = ink;
      ctx.fillRect(x1, y - 15, 3, 31);
      type(ctx, practice ? '排练 0.75×' : '大师挑战 MASTER', x1 + 10, y, 20, ink, 'left', ZH_FONT);
    }
    if (e.modifiers?.mirror || e.modifiers?.hidden) {
      const labels = [];
      if (e.modifiers.mirror) labels.push('镜像');
      if (e.modifiers.hidden) labels.push('渐隐');
      const my = (e.demo ? 149 : 116) + (e.playMode !== 'normal' ? 35 : 0);
      ctx.fillStyle = '#071636dd';
      ctx.fillRect(x1, my - 13, labels.length > 1 ? 106 : 58, 26);
      ctx.fillStyle = ICE_INK;
      ctx.fillRect(x1, my - 13, 3, 26);
      type(ctx, labels.join(' · '), x1 + 10, my, 16, ICE_INK, 'left', ZH_FONT);
    }

    // Keep six aligned digits. Awarded points roll into the score in 160 ms.
    let shown = e.score;
    if (!this.reduced) for (const h of this.hits) {
      shown -= h.points * (1 - clamp((this.time - h.time) / 0.16)) ** 3;
    }
    const digits = String(Math.round(shown)).padStart(6, '0');
    const lead = Math.min(5, (digits.match(/^0*/) || [''])[0].length);
    if (this.fever) glow(ctx, halos[2], x2 - 85, 48, 125, 40, 0.15 + this.pulse * 0.17);
    const scoreColor = gradient(ctx, 0, 30, 0, 74, [[0, WHITE], [0.35, '#fff'], [1, e.run.fever ? GOLD : '#b9e9ff']]);
    for (let i = 0; i < digits.length; i++) {
      type(ctx, digits[i], x2 - 13 - (digits.length-1-i)*28, 52, 53,
        i < lead ? '#a1b0d1ad' : scoreColor, 'center', DRAW_FONT, 4);
    }
    type(ctx, 'SCORE', x2-179, 53, 21, GOLD_INK, 'right', DRAW_FONT, 3);
    type(ctx, '准确度', x2-82, 91, 19, '#dae1f6', 'right', ZH_FONT, 3);
    type(ctx, e.run.accuracy + '%', x2, 92, 27, e.run.accuracy >= 90 ? GOLD_INK : WHITE, 'right', DRAW_FONT, 3);
    if (!e.demo && e.liveStatus?.total > 0) {
      const { isAP, isFC, liveRank } = e.liveStatus;
      const rCol = liveRank.startsWith('S') ? GOLD_INK : ICE_INK;
      ctx.fillStyle = '#0c1c3ee8';
      ctx.fillRect(x2 - 50, 112, 50, 23);
      ctx.strokeStyle = rgba(rCol, 0.85);
      ctx.lineWidth = 1.2;
      ctx.strokeRect(x2 - 50, 112, 50, 23);
      type(ctx, liveRank, x2 - 25, 124, 17, rCol, 'center', DRAW_FONT);
      if (isAP || isFC) {
        const gCol = isAP ? GOLD : ICE_INK;
        ctx.fillStyle = rgba(gCol, 0.2);
        ctx.fillRect(x2 - 98, 112, 42, 23);
        ctx.strokeStyle = rgba(gCol, 0.92);
        ctx.strokeRect(x2 - 98, 112, 42, 23);
        type(ctx, isAP ? 'AP' : 'FC', x2 - 77, 124, 16, gCol, 'center', DRAW_FONT);
      }
    }
    if (!e.demo && !e.resumeLeft && this.time >= 3.4) {
      const barW = 160;
      const cy = 702;
      const lx = CX - barW / 2;
      const rx = CX + barW / 2;
      const offW = e.windows.off;
      const pw = barW * 0.5 * (e.windows.perfect / offW);
      const gw = barW * 0.5 * (e.windows.good / offW);
      polygon(ctx, [lx, cy, rx, cy], null, '#3c558290', 3);
      polygon(ctx, [CX - gw, cy, CX + gw, cy], null, rgba(ICE_INK, 0.42), 3);
      polygon(ctx, [CX - pw, cy, CX + pw, cy], null, rgba(GOLD, 0.65), 3);
      polygon(ctx, [CX, cy - 6, CX, cy + 6], null, rgba(WHITE, 0.72), 1.6);
      type(ctx, 'EARLY', lx - 8, cy + 1, 12, '#a5bee088', 'right', DRAW_FONT);
      type(ctx, 'LATE', rx + 8, cy + 1, 12, '#a5bee088', 'left', DRAW_FONT);
      for (const rec of this.recentOffsets) {
        const a = clamp(1 - (this.time - rec.time) / 2.2);
        const ox = CX + clamp(rec.ms / (offW * 1000), -1, 1) * (barW / 2);
        const col = rec.rating === 'perfect' ? GOLD : rec.rating === 'good' ? ICE_INK : '#ffad69';
        polygon(ctx, [ox, cy - 6.5, ox, cy + 6.5], null, rgba(col, a), 2.2);
      }
    }

    if (this.judge < e.firstTime - 0.09 && !this.latest) {
      const beatLeft = (e.firstTime - this.judge) / e.secPerBeat;
      const count = Math.min(3, Math.ceil(beatLeft));
      const pulse = this.reduced ? 0 : Math.max(0, 1 - (count - beatLeft) * 3);
      type(ctx, '准备', CX, 38, 20, GOLD_INK, 'center', ZH_FONT, 4);
      type(ctx, count, CX, 98, 82 + pulse * 9, WHITE, 'center', DRAW_FONT, 6);
      type(ctx, e.demo ? '自动演奏 · 不计成绩' : '到线时按下 · 光带长按', CX, 158, 23, WHITE, 'center', ZH_FONT, 4);
      return;
    }
    const bounce = this.reduced ? 0 : clamp(1 - this.age / 0.16);
    const active = e.run.fever;
    const ink = active ? GOLD_INK : WHITE;
    type(ctx, 'C O M B O', CX, 38, 23, ink, 'center', DRAW_FONT, 4);
    for (const side of [-1, 1]) {
      const c = active ? GOLD_INK : tints[side > 0 ? 1 : 0];
      polygon(ctx, [CX+56*side,38, CX+103*side,38], null, c, 1.1);
      diamond(ctx, CX+65*side, 38, 5, 4, c);
    }
    if (active) glow(ctx, halos[2], CX, 90, 132, 53, 0.37 + bounce * 0.3);
    else if (e.combo >= 24) glow(ctx, halos[0], CX, 90, 146, 62, 0.24 + bounce * 0.22);
    const comboInk = gradient(ctx, 0, 62, 0, 119, [
      [0, '#fff'], [0.51, WHITE], [1, active ? '#ffb33b' : '#bee9ff'],
    ]);
    type(ctx, e.combo, CX, 93, 82 + 9 * bounce, comboInk, 'center', DRAW_FONT, 6);
    if (!e.demo && e.combo >= 24 && !(this.latest && this.age < 0.51)) {
      const tierTxt = e.combo >= 40 ? 'MAESTRO' : 'VIRTUOSO';
      type(ctx, tierTxt, CX, active ? 151 : 138, 19, e.combo >= 40 ? GOLD_INK : ICE_INK, 'center', DRAW_FONT, 3);
    }
    if (this.latest && this.age < 0.51) {
      // Preserve the star verdict even if the ordinary chord partner lands last.
      const previous = this.hits.at(-2);
      const chord = this.latest.chordBeat != null && previous?.chordBeat === this.latest.chordBeat;
      this._verdict(ctx, chord && previous.accent && this.latest.combo ? previous : this.latest);
    }
  }

  _verdict(ctx, event) {
    const kind = event.rating;
    const perfect = kind === 'perfect';
    const miss = kind === 'miss' || kind === 'break';
    const text = event.customLabel || (event.accent ? (perfect ? 'PERFECT ★' : 'BRILLIANT') : {
      perfect: 'PERFECT', good: 'GOOD', off: 'OFF', miss: 'MISS',
      break: '提前松手', auto: '长按完成',
    }[kind]);
    const color = perfect || event.accent ? GOLD : miss ? '#ff7384' : kind === 'off' ? '#ffad69' : ICE_INK;
    const y = (miss ? 164 : 151) - (this.reduced ? 0 : this.age * 9);
    const amp = this.reduced ? 1 : 1 + clamp(1 - this.age / 0.145) * 0.13;
    const a = clamp((0.51 - this.age) / 0.14);
    const chinese = kind === 'break' || kind === 'auto';
    ctx.save();
    ctx.globalAlpha = a;
    ctx.translate(CX, y);
    if (perfect) {
      glow(ctx, this.textures.halos[2], 0, 0, 191, 32, 0.45);
      for (const side of [-1, 1]) {
        polygon(ctx, [117*side,0, 186*side,-4, 136*side,4], GOLD_INK);
        diamond(ctx, 123*side, 0, 6, 7, WHITE);
        glint(ctx, 152*side, -2, 7);
      }
    }
    const fill = gradient(ctx, 0, -20, 0, 22, [
      [0, WHITE], [0.35, '#fff'], [0.72, color], [1, color],
    ]);
    ctx.save();
    ctx.scale(amp, amp);
    if (!chinese) ctx.transform(1, 0, -0.14, 1, 0, 0);
    const size = event.accent ? 39 : chinese ? 30 : perfect ? 52 : miss ? 37 : 43;
    type(ctx, text, 0, 3, size, '#5a321c', 'center', chinese ? ZH_FONT : DRAW_FONT, 6);
    type(ctx, text, 0, 0, size, fill, 'center', chinese ? ZH_FONT : DRAW_FONT);
    ctx.restore();
    if (this.engine.playMode === 'practice' && !miss) {
      const timings = event.chordBeat == null ? [event] : this.lastHit
        .filter(hit => hit?.chordBeat === event.chordBeat && hit.rating !== 'miss');
      timings.forEach((hit, i) => {
        const ms = Math.round(Math.abs(hit.delta) * 1000);
        const x = timings.length === 1 ? 0 : (i ? 80 : -80);
        type(ctx, (hit.delta < 0 ? 'EARLY ' : 'LATE ') + ms + ' ms', x, 36, 22, ICE_INK, 'center', DRAW_FONT, 4);
      });
    } else if (!event.tail && (kind === 'good' || kind === 'off')) {
      const ms = Math.round(Math.abs(event.delta) * 1000);
      type(ctx, (event.delta < 0 ? '偏早 ' : '偏晚 ') + ms + ' ms', 0, 34, 19, color, 'center', ZH_FONT, 4);
    } else if (event.tail && !miss) {
      type(ctx, '尾音 +' + event.points, 0, 34, 18, WHITE, 'center', ZH_FONT, 4);
    }
    ctx.restore();
  }

  _ovation(ctx, e) {
    const t = 1.2 - (e.songDuration - this.time);
    const k = this.reduced ? 1 : 1 - (1 - clamp(t / 0.42)) ** 3;
    const { halos, tints } = this.textures;
    const perfect = this.finale.allPerfect;
    const color = perfect ? GOLD : ICE_INK;
    ctx.save();
    ctx.translate(CX, 363);
    ctx.globalAlpha = clamp(t * 9) * clamp((1.2 - t) * 10);
    glow(ctx, this.textures.shadow, 0, 0, 480, 165, 0.94);
    glow(ctx, halos[perfect ? 2 : 0], 0, -8, 344, 92, 0.36);
    for (const s of [-1, 1]) {
      ctx.save();
      ctx.scale(s, 1);
      for (let i = 0; i < 3; i++) {
        const span = (360 - i*23) * k;
        polygon(ctx, [16,51+i*6, span*0.74,48+i*4, span,32+i*4], null,
          rgba(color, 0.94-i*0.25), i === 0 ? 2.2 : 1.2);
      }
      glint(ctx, 354*k, 32, 13);
      ctx.restore();
    }
    if (!this.reduced) for (let i = 0; i < 52; i++) {
      const a = i * 2.4;
      const r = (0.78 + 0.05*(i%7)) * (0.22 + 0.78*k);
      const x = r * 428 * Math.cos(a);
      const y = r * 177 * Math.sin(a) + 85*t*t - 48*t;
      const size = (3 + i%8) * (1 - t * 0.46);
      if (i%3 === 0) glint(ctx, x, y, size, WHITE, 1.5);
      else diamond(ctx, x, y, size*0.42, size, tints[i%3]);
    }
    diamond(ctx, 0, 52, 14, 13, DARK, color, 2);
    glint(ctx, 0, 52, 11, WHITE);
    ctx.scale(0.78 + 0.22*k, 0.78 + 0.22*k);
    ctx.transform(1,0,-0.125,1,0,0);
    const title = perfect ? 'ALL PERFECT' : 'FULL COMBO';
    const ink = gradient(ctx, 0,-37,0,26, [
      [0, '#fff'], [0.44, WHITE], [0.55, color], [1, perfect ? '#ff9e44' : '#76b5ff'],
    ]);
    type(ctx, title, 0, 1, 87, '#703815', 'center', DRAW_FONT, 10);
    type(ctx, title, 0, -4, 87, ink);
    ctx.restore();
  }

  _resume(ctx, e) {
    ctx.fillStyle = '#03072391';
    ctx.fillRect(0, 0, W, H);
    const count = Math.max(1, Math.ceil(e.resumeLeft / 0.4));
    const held = e.activeHolds.find(Boolean);
    type(ctx, count, CX, 321, 136, GOLD_INK, 'center', DRAW_FONT, 8);
    type(ctx, held && !e.demo ? '重新按住 ' + KEYS[held.lane] : '准备继续', CX, 418, 31, WHITE, 'center', ZH_FONT, 4);
  }
}
