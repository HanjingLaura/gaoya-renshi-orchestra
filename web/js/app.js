// ============================================================================
// penguin orchestra — Main Application Router & Screen Controllers
// ============================================================================

import {
  AVATAR_OPTIONS,
  BACK_ORNAMENTS,
  CONCERT_TOURS,
  CONDUCTOR_SKINS,
  STAGE_PODIUMS,
  getSkinById,
  getBackById,
  getPodiumById,
  getTourById,
  DEFAULT_SETTINGS,
  HIT_EFFECTS,
  INSTRUMENTS,
  PERFORMANCE_THEMES,
  PIECES,
  STAGE_AURAS,
  TASKS,
  countUnlockedParts,
  getAuraById,
  getClearedParts,
  getHitFxById,
  getPieceTotalStars,
  getThemeById,
  isPartPlayable,
  isPieceComplete,
  isPieceUnlocked,
} from './data.js';
import { audio } from './audio.js';
import { assetURL, backURL, podiumURL } from './assets.js';
import { storage } from './storage.js';
import { buildRelayCode } from './share-code.js';
import { PlayEngine, getVenueImage } from './play-engine.js';
import { DuetEngine } from './duet-engine.js';
import { createStudioController } from './studio.js';
import { MODE_WINDOWS } from './play-score.js';

const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');

const ROMAN_NUMERALS = ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI', 'XII', 'XIII', 'XIV', 'XV', 'XVI', 'XVII', 'XVIII', 'XIX', 'XX'];

const state = {
  user: null,
  screen: 'login',
  authMode: 'login',
  selectedAvatar: 'flute',
  currentPieceId: 'twinkle',
  currentInstrumentId: 'flute',
  levelsSelectedInstId: 'flute',
  levelsAutoPreview: false,
  difficulty: 0,
  demo: false,
  lastResult: null,
  playMode: 'normal',
  modifiers: { mirror: false, hidden: false },
  stageJukebox: false,
  shopTab: 'skins',
  shopPreview: null,
  costumeView: 'conductor',
  costumePreviewInst: null,
  openFolioFriendUsername: null,
  playLoadToken: 0,
};

let playEngine = null;
let duetEngine = null;
let studioCtrl = null;
let tourState = null;
let pendingRelay = null;
let relayMyInst = null;
let duetP1 = null;
let duetP2 = null;
let eqRafId = null;
let resultAnimRaf = null;
let resultStarTimers = [];
let fxPreviewRaf = null;
let calRafId = null;
const CAL_INTERVAL_MS = 600;
const CAL_MAX_TAPS = 8;
const calState = { active: false, startMs: 0, lastBeat: -1, tapsMs: [], lastText: '' };
const STAGE_TEMPOS = [1.0, 1.15, 0.85];

// ============================================================================
// Viewport 16:9 Aspect-Locked Scaling (Fixed 1280x720 Stage Frame)
// ============================================================================
function updateStageScale() {
  const frame = document.getElementById('stage-frame');
  if (!frame) return;
  const vw = window.innerWidth;
  const vh = window.innerHeight;
  const portrait = vh > vw;
  const scale = portrait ? Math.min(vh / 1280, vw / 720) : Math.min(vw / 1280, vh / 720);
  frame.classList.toggle('rotated', portrait);
  frame.style.transform = (portrait ? 'rotate(90deg) ' : '') + 'scale(' + scale + ')';
}

// ============================================================================
// Shared stage layers. The performer is always one complete illustration.
// ============================================================================
function outfit(user) {
  return {
    skinId: user.equippedSkin, backId: user.equippedBack,
    podiumId: user.equippedPodium, auraId: user.equippedAura, showPodium: true,
  };
}

function skinURL(id) {
  return assetURL(`assets/skins/${id}.png`);
}

function renderPenguin(container, instOrSkinId, opts = {}) {
  if (!container) return;
  const { isConductor = false, skinId = null, backId = 'back_none',
    podiumId = null, auraId = 'aura_none', showPodium = false } = opts;
  const skin = isConductor || instOrSkinId?.startsWith('skin_') ? getSkinById(skinId || instOrSkinId) : null;
  const inst = INSTRUMENTS[instOrSkinId] || INSTRUMENTS.flute;
  const wrap = document.createElement('div');
  wrap.className = 'dressed-penguin';
  wrap.dataset.instrument = skin?.id || inst.id;
  function layer(className, src = null) {
    const el = document.createElement(src ? 'img' : 'div');
    el.className = className;
    if (src) {
      el.src = src;
      el.alt = '';
    }
    wrap.appendChild(el);
    return el;
  }
  if (showPodium) layer('penguin-podium', podiumURL(podiumId));
  if (auraId && auraId !== 'aura_none') layer(`penguin-inline-aura ${auraId}`);
  const back = backURL(backId);
  if (back) layer(`penguin-back ${backId}`, back);
  const spriteBox = layer('penguin-sprite-box');
  const img = document.createElement('img');
  img.className = 'penguin-base-img';
  img.src = skin ? skinURL(skin.id) : assetURL(inst.sprite);
  img.alt = skin?.name || inst.name;
  spriteBox.appendChild(img);
  container.replaceChildren(wrap);
}

function stopFxPreviewLoop() {
  if (fxPreviewRaf) {
    cancelAnimationFrame(fxPreviewRaf);
    fxPreviewRaf = null;
  }
  document.getElementById('shop-fx-preview')?.classList.add('hidden');
}

function drawPreviewSpark(ctx, x, y, r, color) {
  if (r < 1) return;
  ctx.beginPath();
  for (let i = 0; i < 8; i++) {
    const a = (Math.PI * i) / 4;
    const rad = i % 2 === 0 ? r : r * 0.22;
    const px = x + Math.cos(a) * rad * 0.8;
    const py = y + Math.sin(a) * rad;
    if (i === 0) ctx.moveTo(px, py);
    else ctx.lineTo(px, py);
  }
  ctx.closePath();
  ctx.fillStyle = color;
  ctx.fill();
}

function startFxPreviewLoop(fxId) {
  stopFxPreviewLoop();
  const canvas = document.getElementById('shop-fx-preview');
  if (!canvas) return;
  canvas.classList.remove('hidden');
  const ctx = canvas.getContext('2d');
  const fx = getHitFxById(fxId);
  const w = canvas.width;
  const h = canvas.height;
  const cx = w * 0.5;
  const cy = h - 38;
  const start = performance.now();

  const frame = (now) => {
    if (state.screen !== 'costumes' || state.shopTab !== 'hitfx') {
      stopFxPreviewLoop();
      return;
    }
    const prog = reducedMotion.matches ? 0.35 : ((now - start) % 850) / 850;
    const k = 1 - Math.pow(1 - prog, 2.3);
    const fade = Math.pow(1 - prog, 1.45);
    ctx.clearRect(0, 0, w, h);

    // Receptor base
    ctx.save();
    ctx.translate(cx, cy);
    ctx.fillStyle = 'rgba(10, 22, 56, 0.88)';
    ctx.beginPath();
    ctx.ellipse(0, 0, 74, 24, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = fx.color;
    ctx.lineWidth = 2.6;
    ctx.stroke();
    ctx.strokeStyle = 'rgba(255,255,255,0.72)';
    ctx.lineWidth = 1.2;
    ctx.beginPath();
    ctx.ellipse(0, 0, 62, 19, 0, 0, Math.PI * 2);
    ctx.stroke();

    // Vertical beam pillar
    const ph = 158 * (1 - k * 0.3);
    const pw = 64 * (1 - k * 0.42);
    const g = ctx.createLinearGradient(0, -ph, 0, 0);
    g.addColorStop(0, 'rgba(255,255,255,0)');
    g.addColorStop(1, fx.color);
    ctx.globalAlpha = fade * 0.42;
    ctx.fillStyle = g;
    ctx.beginPath();
    ctx.moveTo(-pw * 0.55, -ph);
    ctx.lineTo(pw * 0.55, -ph);
    ctx.lineTo(pw, 0);
    ctx.lineTo(-pw, 0);
    ctx.closePath();
    ctx.fill();

    // Expanding shockwaves & particles tailored to each FX ID
    ctx.globalAlpha = fade;
    ctx.globalCompositeOperation = 'lighter';
    const r = 42 + k * 78;
    ctx.strokeStyle = fx.color;
    ctx.lineWidth = 2.8;
    ctx.beginPath();
    ctx.ellipse(0, 0, r, r * 0.32, 0, 0, Math.PI * 2);
    ctx.stroke();
    ctx.strokeStyle = fx.secondary;
    ctx.lineWidth = 1.8;
    ctx.beginPath();
    ctx.ellipse(0, 0, r * 1.22, r * 0.38, 0, 0, Math.PI * 2);
    ctx.stroke();

    if (fx.id === 'fx_gold_notes') {
      ctx.font = '700 22px serif';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      for (let i = 0; i < 8; i++) {
        const sp = (i - 3.5) * 20;
        const px = sp * (0.55 + k * 0.65) + Math.sin(prog * 7 + i) * 7;
        const py = -18 - k * (75 + ((i * 19) % 52));
        ctx.fillStyle = i % 2 === 0 ? '#fff4cf' : '#ffd670';
        ctx.fillText(i % 3 === 0 ? '♫' : '♪', px, py);
      }
      drawPreviewSpark(ctx, 0, 0, 32 * fade, '#ffffff');
    } else if (fx.id === 'fx_petal') {
      for (let i = 0; i < 12; i++) {
        const ba = -Math.PI * (0.06 + 0.88 * ((i * 0.547) % 1));
        const dist = (38 + ((i * 19) % 72)) * k;
        const px = Math.cos(ba) * dist + Math.sin(prog * 8 + i) * 10;
        const py = Math.sin(ba) * dist * 0.72 + prog * prog * 28;
        ctx.save();
        ctx.translate(px, py);
        ctx.rotate(ba + prog * 2.8 * (i % 2 === 0 ? 1 : -1));
        ctx.scale(1, 0.58);
        ctx.fillStyle = i % 3 === 0 ? '#ff5c8a' : i % 3 === 1 ? '#e62b5c' : '#ffbe6b';
        ctx.beginPath();
        ctx.moveTo(-8, 0);
        ctx.lineTo(-2, -7);
        ctx.lineTo(10, 0);
        ctx.lineTo(-2, 7);
        ctx.closePath();
        ctx.fill();
        ctx.restore();
      }
      drawPreviewSpark(ctx, 0, 0, 28 * fade, '#fff9e4');
    } else if (fx.id === 'fx_celestial') {
      for (let oi = 0; oi < 2; oi++) {
        ctx.save();
        ctx.rotate(oi === 0 ? -0.25 : 0.25);
        ctx.strokeStyle = oi === 0 ? '#80d8ff' : '#b88cff';
        ctx.lineWidth = 2;
        ctx.beginPath();
        ctx.ellipse(0, 0, 48 + k * 78, (48 + k * 78) * 0.28, 0, 0, Math.PI * 2);
        ctx.stroke();
        ctx.restore();
      }
      for (let i = 0; i < 10; i++) {
        const a = -Math.PI * (0.06 + 0.88 * ((i * 0.635) % 1));
        const dx = Math.cos(a);
        const dy = Math.sin(a) * 0.76;
        const dist = (48 + ((i * 17) % 68)) * k;
        const px = dx * dist;
        const py = dy * dist;
        ctx.strokeStyle = i % 2 === 0 ? '#80d8ff' : '#b88cff';
        ctx.lineWidth = 2.2;
        ctx.beginPath();
        ctx.moveTo(px - dx * (1 - k) * 30, py - dy * (1 - k) * 30);
        ctx.lineTo(px, py);
        ctx.stroke();
        drawPreviewSpark(ctx, px, py, 8 * fade, '#eef9ff');
      }
      drawPreviewSpark(ctx, 0, 0, 38 * fade, '#ffffff');
    } else {
      for (let i = 0; i < 12; i++) {
        const a = -Math.PI * (0.06 + 0.88 * ((i * 0.58) % 1));
        const px = Math.cos(a) * (46 + ((i * 15) % 66)) * k;
        const py = Math.sin(a) * (36 + ((i * 13) % 52)) * k;
        drawPreviewSpark(ctx, px, py, (7 + (i % 3) * 2) * fade, i % 2 === 0 ? '#61deff' : '#ff70bf');
      }
      drawPreviewSpark(ctx, 0, 0, 34 * fade, '#ffffff');
    }
    ctx.restore();
    if (!reducedMotion.matches) fxPreviewRaf = requestAnimationFrame(frame);
  };
  fxPreviewRaf = requestAnimationFrame(frame);
}

function showBannerToast(elId, msg, durationMs = 2400) {
  const el = document.getElementById(elId);
  if (!el) return;
  el.textContent = msg;
  el.classList.remove('hidden');
  clearTimeout(el._timer);
  el._timer = setTimeout(() => el.classList.add('hidden'), durationMs);
}

function updateCoinsUI() {
  const coins = state.user ? state.user.coins || 0 : 0;
  document.querySelectorAll('[data-coin-value]').forEach((el) => {
    el.textContent = String(coins);
  });
}

function syncAudioSettingsFromUser() {
  const s = (state.user && state.user.settings) || DEFAULT_SETTINGS;
  audio.setVolume(s.volume);
  audio.setMuted(Boolean(s.muted));
  syncMuteButtons();
}

function syncMuteButtons() {
  const muted = audio.muted;
  document.querySelectorAll('.btn-mute-global').forEach((btn) => {
    btn.classList.toggle('muted', muted);
    btn.innerHTML = muted ? '<svg><use href="#mute"/></svg>' : '<svg><use href="#sound"/></svg>';
    btn.title = muted ? '取消静音' : '静音';
    btn.setAttribute('aria-label', btn.title);
  });
}

function hasClaimableTasks() {
  if (!state.user) return false;
  return TASKS.some((t) => !state.user.claimedTasks[t.id] && t.getProgress(state.user) >= t.target);
}

function getUserTotalStars(user) {
  if (!user) return { earned: 0, max: 0 };
  let earned = 0;
  let max = 0;
  for (const piece of PIECES) {
    earned += getPieceTotalStars(user, piece.id);
    max += piece.instruments.length * 3;
  }
  return { earned, max };
}

function stopEqLoop() {
  if (eqRafId) {
    cancelAnimationFrame(eqRafId);
    eqRafId = null;
  }
  document.querySelectorAll('.mini-eq-bars, .stage-eq-bars').forEach(bar => bar.classList.remove('active'));
  const fill = document.getElementById('stage-progress-fill');
  if (fill) fill.style.width = '0%';
}

function startEqLoop(containerId) {
  stopEqLoop();
  const container = document.getElementById(containerId);
  if (!container) return;
  if (reducedMotion.matches) return;
  container.classList.add('active');
  const bars = Array.from(container.querySelectorAll('span'));
  const step = () => {
    if (!audio.ensemblePlaying) {
      stopEqLoop();
      return;
    }
    const vals = audio.getSpectrumBars(bars.length);
    bars.forEach((b, idx) => {
      const v = Math.max(0.18, Math.min(1.0, (vals[idx] || 0) * 1.35 + 0.14 * Math.abs(Math.sin(performance.now() * 0.006 + idx))));
      b.style.transform = `scaleY(${v.toFixed(2)})`;
    });
    const fill = document.getElementById('stage-progress-fill');
    if (fill) fill.style.width = (audio.getEnsembleProgress() * 100).toFixed(2) + '%';
    eqRafId = requestAnimationFrame(step);
  };
  eqRafId = requestAnimationFrame(step);
}

function stopCalibration() {
  calState.active = false;
  if (calRafId) {
    cancelAnimationFrame(calRafId);
    calRafId = null;
  }
  document.getElementById('calibrate-card')?.classList.add('hidden');
  document.querySelector('#modal-pause .pause-card:not(#calibrate-card)')?.classList.remove('hidden');
}

function stopResultAnimations() {
  if (resultAnimRaf) {
    cancelAnimationFrame(resultAnimRaf);
    resultAnimRaf = null;
  }
  for (const t of resultStarTimers) clearTimeout(t);
  resultStarTimers = [];
}

// ============================================================================
// Screen Router
// ============================================================================
function showScreen(name) {
  audio.stopEnsemble();
  if (state.screen === 'stage') audio.clearEnsembleMuteState();
  stopEqLoop();
  stopResultAnimations();
  stopFxPreviewLoop();
  state.playLoadToken++;

  if (state.screen === 'play' && name !== 'play' && playEngine) {
    playEngine.stop();
  }
  if (state.screen === 'duet' && name !== 'duet' && duetEngine) {
    duetEngine.stop();
  }
  if (state.screen === 'studio' && name !== 'studio' && studioCtrl) {
    studioCtrl.close();
  }

  if (name !== 'levels') state.levelsAutoPreview = false;
  if (name !== 'play') state.demo = false;
  if (name === 'start') {
    state.difficulty = 0;
    const choice = state.user?.lastPerformance;
    if (state.screen === 'login' || !isPieceUnlocked(state.user, PIECES.find(p => p.id === state.currentPieceId))) {
      state.currentPieceId = choice?.pieceId || PIECES[0].id;
      state.levelsSelectedInstId = choice?.instrumentId || PIECES[0].instruments[0];
    }
  }
  state.screen = name;
  document.getElementById('screen-costumes')?.style.removeProperty('--venue');
  document.getElementById('stage-frame').style.setProperty('--venue',
    'url("' + new URL(getVenueImage(state.user?.equippedTheme), document.baseURI).href + '")');
  document.querySelectorAll('.screen').forEach((sec) => {
    sec.classList.toggle('active', sec.dataset.screen === name);
  });

  document.getElementById('profile-popover')?.classList.add('hidden');
  document.getElementById('friend-folio-modal')?.classList.add('hidden');
  document.getElementById('add-friend-modal')?.classList.add('hidden');
  stopCalibration();
  document.getElementById('modal-pause')?.classList.add('hidden');
  document.getElementById('play-loading-chip')?.classList.add('hidden');
  document.getElementById('costume-toast')?.classList.add('hidden');
  document.getElementById('stage-toast')?.classList.add('hidden');
  document.getElementById('levels-toast')?.classList.add('hidden');

  updateCoinsUI();
  syncMuteButtons();

  if (name === 'login') {
    document.getElementById('tab-login').click();
    renderLoginQuickAccounts();
  }
  else if (name === 'start') renderStartScreen();
  else if (name === 'levels') renderLevelsScreen();
  else if (name === 'stage') renderStageScreen();
  else if (name === 'costumes') {
    state.shopTab = 'skins';
    state.shopPreview = null;
    state.costumeView = 'conductor';
    state.costumePreviewInst = state.user.avatar || 'flute';
    renderCostumesScreen();
  } else if (name === 'tasks') renderTasksScreen();
  else if (name === 'friends') renderFriendsScreen();
  else if (name === 'result') renderResultScreen();
  else if (name === 'tour') renderTourScreen();
  else if (name === 'studio') studioCtrl?.open();
}

// ============================================================================
// 1. Login / Register Controller
// ============================================================================
function renderLoginAvatarPreview() {
  const opt = AVATAR_OPTIONS.find((a) => a.id === state.selectedAvatar) || AVATAR_OPTIONS[0];
  renderPenguin(document.getElementById('login-avatar-preview'), opt.id);
  const lbl = document.getElementById('login-avatar-label');
  if (lbl) lbl.textContent = opt.label;
}

function renderLoginQuickAccounts() {
  const accounts = storage.getAccounts();
  const keys = Object.keys(accounts);
  const wrap = document.getElementById('quick-accounts-wrap');
  const list = document.getElementById('quick-accounts-list');
  if (!wrap || !list) return;
  list.innerHTML = '';

  if (keys.length === 0) {
    wrap.classList.add('hidden');
    return;
  }
  wrap.classList.remove('hidden');
  for (const uname of keys) {
    const acc = accounts[uname];
    if (!acc) continue;
    const chip = document.createElement('button');
    chip.type = 'button';
    chip.className = 'quick-acc-chip';
    chip.textContent = acc.nickname || uname;
    chip.addEventListener('click', () => {
      audio.ensureContext();
      audio.playUI('tap');
      document.getElementById('input-username').value = uname;
      if (!acc.password) {
        const res = storage.login({ username: uname, password: '' });
        if (res.ok) {
          state.user = res.user;
          syncAudioSettingsFromUser();
          showScreen('start');
          return;
        }
      }
      document.getElementById('tab-login').click();
      document.getElementById('input-password').focus();
    });
    list.appendChild(chip);
  }
}

function initLoginScreen() {
  const picker = document.getElementById('avatar-picker');
  picker.innerHTML = '';
  for (const opt of AVATAR_OPTIONS) {
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'avatar-option' + (opt.id === state.selectedAvatar ? ' selected' : '');
    btn.title = opt.label;
    const img = document.createElement('img');
    img.src = assetURL(opt.sprite);
    img.alt = opt.label;
    btn.appendChild(img);
    btn.addEventListener('click', () => {
      audio.playInstrumentMotif(opt.id);
      state.selectedAvatar = opt.id;
      picker.querySelectorAll('.avatar-option').forEach((el) => el.classList.remove('selected'));
      btn.classList.add('selected');
      renderLoginAvatarPreview();
    });
    picker.appendChild(btn);
  }
  renderLoginAvatarPreview();

  const tabLogin = document.getElementById('tab-login');
  const tabRegister = document.getElementById('tab-register');
  const setMode = (mode) => {
    state.authMode = mode;
    const isReg = mode === 'register';
    tabLogin.classList.toggle('active', !isReg);
    tabRegister.classList.toggle('active', isReg);
    document.getElementById('group-nickname').classList.toggle('hidden', !isReg);
    document.getElementById('auth-submit-text').textContent = isReg ? '创建乐手' : '登录';
    document.getElementById('login-error').textContent = '';
  };

  tabLogin.addEventListener('click', () => {
    audio.playUI('tap');
    setMode('login');
  });
  tabRegister.addEventListener('click', () => {
    audio.playUI('tap');
    setMode('register');
  });

  document.getElementById('login-form').addEventListener('submit', (e) => {
    e.preventDefault();
    audio.ensureContext();
    const username = document.getElementById('input-username').value;
    const password = document.getElementById('input-password').value;
    const nickname = document.getElementById('input-nickname').value;
    const errEl = document.getElementById('login-error');

    const res = state.authMode === 'register'
      ? storage.register({ username, password, nickname: nickname || username, avatar: state.selectedAvatar })
      : storage.login({ username, password });

    if (!res.ok) {
      errEl.textContent = res.error;
      audio.playUI('miss');
      return;
    }

    errEl.textContent = '';
    state.user = res.user;
    syncAudioSettingsFromUser();
    audio.playUI('claim');
    showScreen('start');
  });

  renderLoginQuickAccounts();
}

// ============================================================================
// 2. Start Lobby Controller
// ============================================================================
function renderStartScreen() {
  if (!state.user) return;
  document.getElementById('start-nickname').textContent = state.user.nickname;

  renderPenguin(document.getElementById('start-avatar-box'), state.user.equippedSkin);

  const unlockedCount = countUnlockedParts(state.user);
  const { earned } = getUserTotalStars(state.user);
  document.getElementById('start-meta-stat').textContent = storage.canSave
    ? `${unlockedCount} 声部 · ★ ${earned}` : '本次进度无法保存';
  document.getElementById('popover-user-title').textContent = state.user.nickname;
  const masterCnt = Object.keys(state.user.partMasterCleared || {}).length;
  const fcCnt = Number(state.user.fullComboClears || 0);
  const apCnt = Number(state.user.allPerfectClears || 0);
  document.getElementById('popover-user-stat').textContent =
    `已解锁 ${unlockedCount} 声部 · ★ ${earned} · 大师 ${masterCnt} · FC ${fcCnt} · AP ${apCnt}`;
  document.getElementById('start-task-dot').classList.toggle('hidden', !hasClaimableTasks());

  const piece = PIECES.find(p => p.id === state.currentPieceId && isPieceUnlocked(state.user, p)) || PIECES[0];
  state.currentPieceId = piece.id;
  if (!piece.instruments.includes(state.levelsSelectedInstId) ||
      !isPartPlayable(state.user, piece, state.levelsSelectedInstId)) {
    state.levelsSelectedInstId = piece.instruments[0];
  }
  document.getElementById('lobby-cover').src = assetURL(`assets/art/track-${piece.number}.webp`);
  const modeTag = state.playMode === 'master' ? '  [大师]' : state.playMode === 'practice' ? '  [排练]' : '';
  document.getElementById('lobby-song').textContent = piece.title + '  ·  ' + INSTRUMENTS[state.levelsSelectedInstId].name + modeTag;
}

function initStartScreen() {
  const full = document.getElementById('btn-fullscreen');
  full.hidden = !document.fullscreenEnabled;
  full.addEventListener('click', async () => {
    try {
      if (document.fullscreenElement) await document.exitFullscreen();
      else await document.documentElement.requestFullscreen();
    } catch {
      full.hidden = true;
    }
  });
  document.addEventListener('fullscreenchange', () => {
    full.querySelector('use').setAttribute('href', document.fullscreenElement ? '#shrink' : '#expand');
    full.title = document.fullscreenElement ? '退出全屏' : '全屏';
    full.setAttribute('aria-label', full.title);
    updateStageScale();
  });
  document.getElementById('hotspot-play').addEventListener('click', () => {
    startPlayPart(state.currentPieceId, state.levelsSelectedInstId);
  });

  // Match the fixed star glints on the conductor's baton and glasses.
  const sky = document.querySelector('.stardust');
  for (const [x,y] of [[59.7,3.9],[34.5,22],[22.3,26.5],[12.1,18.3],[56,78],[8,92],[95,11],[67,66],[86,79],[50,49]]) {
    const star = document.createElement('i');
    star.style.cssText = 'left:' + x + '%;top:' + y + '%;animation-delay:-' + (x % 4) + 's';
    sky.appendChild(star);
  }

  document.getElementById('start-profile-badge').addEventListener('click', () => {
    audio.playUI('tap');
    document.getElementById('profile-popover').classList.toggle('hidden');
  });

  document.getElementById('btn-logout').addEventListener('click', () => {
    audio.playUI('tap');
    storage.logout();
    state.currentPieceId = PIECES[0].id;
    state.levelsSelectedInstId = PIECES[0].instruments[0];
    state.user = null;
    state.playMode = 'normal';
    state.modifiers = { mirror: false, hidden: false };
    document.getElementById('login-form').reset();
    showScreen('login');
  });
}

// ============================================================================
// 3. Level Select Screen (Hero Music-Game UI: Song Card Deck + Live Showcase)
// ============================================================================
// Animate only on scheduled attacks. Keep the podium still during each accent.
function accentPerformer(instrumentId) {
  if (reducedMotion.matches) return;
  const figure = document.querySelector(`.screen.active .dressed-penguin[data-instrument="${instrumentId}"]`);
  if (!figure?.animate) return;
  if (['piano', 'snare-drum', 'drum-kit', 'cello', 'guzheng', 'marimba'].includes(instrumentId)) {
    figure.animate([{ filter: 'brightness(1.25)' }, { filter: 'brightness(1)' }], { duration: 310 });
    return;
  }
  figure.animate([
    { transform: 'scale(1, 1)' },
    { transform: 'scale(1.018, .963) rotate(-1deg)', offset: .18 },
    { transform: 'scale(.994, 1.012)', offset: .56 },
    { transform: 'none' },
  ], { duration: 305, easing: 'ease-out' });
  const slot = figure.closest('.stage-musician-slot');
  if (slot && !slot.classList.contains('muted')) {
    const note = document.createElement('span');
    note.className = 'stage-float-note';
    note.textContent = '♪';
    note.style.left = (42 + Math.random() * 16) + '%';
    slot.appendChild(note);
    setTimeout(() => note.remove(), 650);
  }
}

function startLevelPreview(piece) {
  audio.stopEnsemble();
  stopEqLoop();
  const instId = piece.instruments.includes(state.levelsSelectedInstId)
    ? state.levelsSelectedInstId : piece.instruments[0];
  const lbl = document.getElementById('levels-preview-label');
  const icon = document.getElementById('levels-preview-icon');
  if (icon) icon.textContent = '❚❚';
  if (lbl) lbl.textContent = `试听 ${INSTRUMENTS[instId]?.name || '声部'}`;

  audio.playEnsemble(piece, [instId], accentPerformer, null, { loop: true });
  startEqLoop('levels-eq-bars');
}

function stopLevelPreview() {
  audio.stopEnsemble();
  stopEqLoop();
  const icon = document.getElementById('levels-preview-icon');
  const lbl = document.getElementById('levels-preview-label');
  if (icon) icon.textContent = '▶';
  if (lbl) lbl.textContent = '试听旋律';
}

function renderLevelsShowcase(piece) {
  if (!piece) return;
  const themeColor = piece.themeColor || '#f4c96b';
  const themeBg = piece.themeBg || '#21160d';
  const screenEl = document.getElementById('screen-levels');
  if (screenEl) {
    screenEl.style.setProperty('--piece-accent', themeColor);
    screenEl.style.setProperty('--piece-bg', themeBg);
  }

  document.getElementById('showcase-num').textContent = String(piece.number).padStart(2, '0');
  const diffEl = document.getElementById('showcase-diff');
  diffEl.textContent = piece.difficultyLabel || '入门';
  diffEl.dataset.diff = String(piece.difficulty || 1);
  document.getElementById('showcase-bpm').textContent = `${piece.bpm} BPM`;

  const earnedStars = getPieceTotalStars(state.user, piece.id);
  const maxStars = piece.instruments.length * 3;
  document.getElementById('showcase-stars').textContent = `★ ${earnedStars} / ${maxStars}`;
  document.getElementById('showcase-title').textContent = piece.title;
  document.getElementById('showcase-sub').textContent = piece.subtitle;

  const partsProgress = (state.user.progress[piece.id] && state.user.progress[piece.id].parts) || {};

  // All parts can be demonstrated. Only unlocked parts can be played for credit.
  if (!piece.instruments.includes(state.levelsSelectedInstId)) {
    const nextUnfinished = piece.instruments.find(
      (id) => isPartPlayable(state.user, piece, id) && !partsProgress[id]?.unlocked
    );
    const firstPlayable = piece.instruments.find((id) => isPartPlayable(state.user, piece, id));
    state.levelsSelectedInstId = nextUnfinished || firstPlayable || piece.instruments[0];
  }

  // Render live penguins on Showcase Stage
  const row = document.getElementById('levels-stage-penguins');
  row.style.setProperty('--parts', piece.instruments.length);
  row.innerHTML = '';
  piece.instruments.forEach(instId => {
    const inst = INSTRUMENTS[instId] || INSTRUMENTS.flute;
    const pData = partsProgress[instId] || { unlocked: false, stars: 0 };
    const playable = isPartPlayable(state.user, piece, instId);
    const isSel = instId === state.levelsSelectedInstId;

    const card = document.createElement('button');
    card.type = 'button';
    card.className = 'showcase-penguin-card'
      + (pData.unlocked ? ' cleared' : playable ? ' playable' : ' locked')
      + (isSel ? ' active' : '');
    card.title = playable ? `选择演奏「${inst.name}」` : `查看${inst.name}示范`;
    card.setAttribute('aria-pressed', String(isSel));

    const fig = document.createElement('div');
    fig.className = 'showcase-penguin-fig';
    renderPenguin(fig, instId, { auraId: state.user.equippedAura });

    const nameEl = document.createElement('div');
    nameEl.className = 'showcase-inst-name';
    nameEl.textContent = inst.name;

    const badgeEl = document.createElement('div');
    badgeEl.className = 'showcase-inst-status';
    const isMaster = Boolean(state.user.partMasterCleared?.[piece.id + ':' + instId]);
    if (pData.unlocked) {
      badgeEl.textContent = '★'.repeat(pData.stars || 1) + '☆'.repeat(Math.max(0, 3 - (pData.stars || 1))) + (isMaster ? ' M' : '');
    } else if (playable) {
      badgeEl.textContent = isSel ? '已选择' : '可演奏';
    } else {
      badgeEl.textContent = isSel ? '仅限示范' : '未解锁';
    }

    card.appendChild(fig);
    card.appendChild(nameEl);
    card.appendChild(badgeEl);
    card.addEventListener('click', () => {
      audio.playUI('tap');
      state.levelsSelectedInstId = instId;
      renderLevelsShowcase(piece);
    });
    row.appendChild(card);
  });

  const record = partsProgress[state.levelsSelectedInstId];
  document.getElementById('part-record').textContent = record?.unlocked
    ? '最佳分数  ' + Number(record.bestScore).toLocaleString('en-US') + '   ·   准确度 ' + record.bestAccuracy + '%'
    : '选择乐手演奏，通关后解锁下一声部';

  const selInst = INSTRUMENTS[state.levelsSelectedInstId] || INSTRUMENTS.flute;
  const unlocked = isPieceUnlocked(state.user, piece);
  const playable = isPartPlayable(state.user, piece, selInst.id);
  const quickBtn = document.getElementById('btn-levels-quickplay');
  quickBtn.disabled = !playable;
  document.getElementById('btn-levels-stage').disabled = !unlocked;
  document.getElementById('levels-quickplay-label').textContent = playable ? `立即演奏 · ${selInst.name}` : '尚未解锁';
  if (!playable) {
    const previous = piece.instruments[piece.instruments.indexOf(selInst.id) - 1];
    document.getElementById('part-record').textContent = unlocked
      ? '先通关' + INSTRUMENTS[previous].name + '声部'
      : '先在《' + PIECES[piece.number - 2].title + '》获得一星';
  }

  const previewBtn = document.getElementById('btn-levels-preview');
  if (previewBtn && !audio.ensemblePlaying) {
    document.getElementById('levels-preview-icon').textContent = '▶';
    document.getElementById('levels-preview-label').textContent = '试听声部';
  }
}

function syncPlayMode() {
  for (const btn of document.querySelectorAll('.play-modes button')) {
    const selected = btn.dataset.mode === state.playMode;
    btn.classList.toggle('active', selected);
    btn.setAttribute('aria-pressed', selected);
  }
  const mBtn = document.getElementById('toggle-mod-mirror');
  const hBtn = document.getElementById('toggle-mod-hidden');
  if (mBtn) mBtn.setAttribute('aria-pressed', String(state.modifiers.mirror));
  if (hBtn) hBtn.setAttribute('aria-pressed', String(state.modifiers.hidden));
}

function pickRandomEncore() {
  const pool = [];
  for (const piece of PIECES) {
    if (!isPieceUnlocked(state.user, piece)) continue;
    for (const inst of piece.instruments) {
      if (isPartPlayable(state.user, piece, inst)) pool.push({ piece, inst });
    }
  }
  if (pool.length === 0) return;
  const filtered = pool.length > 1
    ? pool.filter(x => x.piece.id !== state.currentPieceId || x.inst !== state.levelsSelectedInstId)
    : pool;
  const pick = filtered[Math.floor(Math.random() * filtered.length)];
  audio.playUI('tap');
  state.currentPieceId = pick.piece.id;
  state.levelsSelectedInstId = pick.inst;
  if (state.difficulty && state.difficulty !== pick.piece.difficulty) state.difficulty = 0;
  renderLevelsScreen();
}

function renderLevelsScreen() {
  syncPlayMode();
  const list = document.getElementById('levels-song-list');
  list.innerHTML = '';

  const totalPartsAll = PIECES.reduce((sum, p) => sum + p.instruments.length, 0);
  const unlockedAll = countUnlockedParts(state.user);
  const { earned, max } = getUserTotalStars(state.user);
  document.getElementById('levels-total-stars').textContent = `★ ${earned} / ${max}`;
  document.getElementById('levels-total-parts').textContent = `${unlockedAll} / ${totalPartsAll} 声部`;

  for (const button of document.querySelectorAll('[data-difficulty]')) {
    button.setAttribute('aria-pressed', String(Number(button.dataset.difficulty) === state.difficulty));
  }
  const visible = PIECES.filter(piece => !state.difficulty || piece.difficulty === state.difficulty);
  const selectedPiece = visible.find(p => p.id === state.currentPieceId) || visible[0];
  if (selectedPiece.id !== state.currentPieceId) state.levelsSelectedInstId = null;
  state.currentPieceId = selectedPiece.id;

  visible.forEach(piece => {
    const unlocked = isPieceUnlocked(state.user, piece);
    const complete = isPieceComplete(state.user, piece.id);
    const partsProgress = (state.user.progress[piece.id] && state.user.progress[piece.id].parts) || {};
    const totalStars = getPieceTotalStars(state.user, piece.id);
    const isSel = piece.id === state.currentPieceId;

    const card = document.createElement('button');
    card.type = 'button';
    card.className = 'song-deck-card'
      + (isSel ? ' active' : '')
      + (unlocked ? '' : ' locked')
      + (complete ? ' completed' : '');
    card.style.setProperty('--card-accent', piece.themeColor || '#f4c96b');
    card.dataset.pieceId = piece.id;

    const dotsHTML = piece.instruments
      .map((inst) => `<span class="mini-dot ${partsProgress[inst]?.unlocked ? 'done' : ''}"></span>`)
      .join('');

    card.innerHTML = `
      <img class="deck-cover" src="${assetURL(`assets/art/track-${piece.number}.webp`)}" alt="" />
      <span class="deck-num">${String(piece.number).padStart(2, '0')}</span>
      <span class="deck-main">
        <span class="deck-title-row">
          <span class="deck-title">${piece.title}</span>
          <span class="deck-diff">${piece.difficultyLabel || '入门'}</span>
        </span>
        <span class="deck-sub">${piece.bpm} BPM  ·  ${piece.instruments.length} 声部</span>
      </span>
      <span class="deck-right">
        <span class="deck-star">${unlocked ? (complete ? `齐奏 ★${totalStars}` : `★ ${totalStars}`) : '<svg aria-label="待解锁"><use href="#lock"/></svg>'}</span>
        <span class="deck-dots">${dotsHTML}</span>
      </span>
    `;

    card.addEventListener('click', () => {
      if (state.currentPieceId !== piece.id) state.levelsSelectedInstId = null;
      audio.playUI('tap');
      state.currentPieceId = piece.id;
      list.querySelectorAll('.song-deck-card').forEach((c) => c.classList.toggle('active', c.dataset.pieceId === piece.id));
      renderLevelsShowcase(piece);
      if (state.levelsAutoPreview) startLevelPreview(piece);
    });

    list.appendChild(card);
  });

  renderLevelsShowcase(selectedPiece);
  const active = list.querySelector('.active');
  if (active) list.scrollTop = active.offsetTop - list.clientHeight * 0.35;
}

// Keep the four direction keys available for navigation until play begins.
// Focused controls keep native Enter and Space activation for keyboard users.
function handleMenuKey(event) {
  if (event.defaultPrevented || event.isComposing || event.altKey || event.ctrlKey || event.metaKey ||
      !['levels', 'start', 'costumes', 'stage'].includes(state.screen)) return;
  if (document.querySelector('.screen.active .profile-popover:not(.hidden)')) return;

  const { code } = event;
  const confirm = code === 'Enter' || code === 'NumpadEnter';
  if (event.repeat && !code.startsWith('Arrow')) return;
  if ((confirm || code === 'Space') && event.target.closest?.('button:focus-visible')) return;
  let action;
  if (state.screen === 'start') {
    if (confirm || code === 'Space') action = document.getElementById('hotspot-play');
    if (code === 'KeyL') action = document.getElementById('hotspot-levels');
  } else if (state.screen === 'levels') {
    if (code === 'KeyV') action = document.getElementById('btn-levels-demo');
    if (code === 'KeyX') action = document.getElementById('btn-levels-random');
    if (code === 'Space') action = document.getElementById('btn-levels-preview');
    if (confirm) action = document.getElementById('btn-levels-quickplay');
    if (code === 'ArrowUp' || code === 'ArrowDown') {
      const list = document.getElementById('levels-song-list');
      const current = list.querySelector('.active');
      action = code === 'ArrowUp' ? current.previousElementSibling : current.nextElementSibling;
      if (action) {
        const y = action.offsetTop;
        if (y < list.scrollTop) list.scrollTop = y;
        else if (y + action.offsetHeight > list.scrollTop + list.clientHeight) {
          list.scrollTop = y + action.offsetHeight - list.clientHeight;
        }
      }
    }
  } else if (state.screen === 'stage' && (code === 'Space' || confirm)) {
    action = document.getElementById('btn-ensemble-play');
  }
  if (code === 'ArrowLeft' || code === 'ArrowRight') {
    const selector = state.screen === 'levels' ? '#levels-stage-penguins' :
      state.screen === 'costumes' && state.costumeView === 'musician' ? '#costume-inst-switcher' : null;
    if (selector) {
      const buttons = [...document.querySelectorAll(selector + ' button')];
      const current = buttons.findIndex(b => b.classList.contains('active'));
      action = buttons[(current + (code === 'ArrowRight' ? 1 : -1) + buttons.length) % buttons.length];
    }
  }
  if (!action) return;
  event.preventDefault();
  if (code.startsWith('Arrow')) document.activeElement?.blur();
  action.click();
}

function initLevelsScreen() {
  for (const btn of document.querySelectorAll('.play-modes button')) {
    btn.onclick = () => {
      state.playMode = btn.dataset.mode;
      syncPlayMode();
      audio.playUI('tap');
    };
  }
  document.getElementById('difficulty-filter').addEventListener('click', e => {
    const btn = e.target.closest('[data-difficulty]');
    if (!btn) return;
    audio.playUI('tap');
    state.difficulty = Number(btn.dataset.difficulty);
    renderLevelsScreen();
    if (state.levelsAutoPreview) startLevelPreview(PIECES.find(p => p.id === state.currentPieceId));
  });
  document.getElementById('btn-levels-demo').addEventListener('click', () => {
    startPlayPart(state.currentPieceId, state.levelsSelectedInstId, true);
  });
  document.getElementById('btn-levels-random')?.addEventListener('click', pickRandomEncore);
  document.getElementById('toggle-mod-mirror')?.addEventListener('click', () => {
    state.modifiers.mirror = !state.modifiers.mirror;
    audio.playUI('tap');
    syncPlayMode();
  });
  document.getElementById('toggle-mod-hidden')?.addEventListener('click', () => {
    state.modifiers.hidden = !state.modifiers.hidden;
    audio.playUI('tap');
    syncPlayMode();
  });
  document.getElementById('btn-levels-preview').addEventListener('click', () => {
    const piece = PIECES.find((p) => p.id === state.currentPieceId) || PIECES[0];
    if (audio.ensemblePlaying) {
      state.levelsAutoPreview = false;
      stopLevelPreview();
    } else {
      audio.ensureContext();
      state.levelsAutoPreview = true;
      startLevelPreview(piece);
    }
  });

  document.getElementById('btn-levels-stage').addEventListener('click', () => {
    audio.playUI('tap');
    showScreen('stage');
  });

  document.getElementById('btn-levels-quickplay').addEventListener('click', () => {
    const piece = PIECES.find((p) => p.id === state.currentPieceId) || PIECES[0];
    if (!isPieceUnlocked(state.user, piece)) return;
    audio.playUI('tap');
    startPlayPart(piece.id, state.levelsSelectedInstId || piece.instruments[0]);
  });
}

// ============================================================================
// 4. Piece Stage Screen
// ============================================================================
function syncMixer() {
  const slots = [...document.querySelectorAll('.stage-musician-slot.unlocked')];
  const audible = slots.filter(slot => !audio.isEnsemblePartMuted(slot.dataset.instrument));
  document.getElementById('stage-conductor').classList.toggle('playing', audio.ensemblePlaying);
  document.getElementById('btn-stage-unmute-all')?.classList.toggle('hidden', slots.length === 0 || !audio.hasAnyMutedPart());
  for (const slot of slots) {
    const muted = audio.isEnsemblePartMuted(slot.dataset.instrument);
    const solo = !muted && audible.length === 1 && slots.length > 1;
    slot.classList.toggle('muted', muted);
    slot.classList.toggle('solo', solo);
    slot.classList.toggle('playing', !muted && audio.ensemblePlaying);
    if (muted) slot.querySelector('.dressed-penguin').getAnimations().forEach(a => a.cancel());
    const mute = slot.querySelector('.part-mute');
    mute.textContent = muted ? '🔇' : '🔊';
    mute.setAttribute('aria-pressed', muted);
    slot.querySelector('.part-solo').setAttribute('aria-pressed', solo);
  }
}

function mixerBar(inst, parts) {
  const bar = document.createElement('div');
  bar.className = 'part-mixer';
  bar.innerHTML = `<button type="button" class="part-mute" aria-label="${inst.name}静音"></button>
    <button type="button" class="part-solo" aria-label="${inst.name}独奏">SOLO</button>`;
  bar.onclick = event => {
    event.stopPropagation();
    if (event.target.matches('.part-mute')) {
      audio.setEnsemblePartMuted(inst.id, !audio.isEnsemblePartMuted(inst.id));
    } else if (event.target.matches('.part-solo')) {
      if (audio.ensemblePlaying) {
        audio.setEnsembleSolo(inst.id);
      } else {
        // Before playback the audio scheduler has no current roster.
        const all = bar.querySelector('.part-solo').getAttribute('aria-pressed') === 'true';
        for (const id of parts) audio.setEnsemblePartMuted(id, !all && id !== inst.id);
      }
    }
    syncMixer();
  };
  return bar;
}

function renderStageScreen() {
  renderPenguin(document.getElementById('stage-conductor'), state.user.equippedSkin);
  const piece = PIECES.find((p) => p.id === state.currentPieceId) || PIECES[0];
  const partsProgress = (state.user.progress[piece.id] && state.user.progress[piece.id].parts) || {};
  audio.preloadPiece(piece);

  const stageEl = document.getElementById('screen-stage');
  if (stageEl) stageEl.style.setProperty('--piece-accent', piece.themeColor || '#f4c96b');

  document.getElementById('stage-piece-kicker').textContent = `${piece.difficultyLabel}  ·  ${piece.bpm} BPM`;
  document.getElementById('stage-piece-title').textContent = piece.title;
  document.getElementById('stage-piece-sub').textContent = piece.subtitle;

  const floor = document.getElementById('stage-penguins');
  floor.style.setProperty('--parts', piece.instruments.length);
  floor.innerHTML = '';

  const unlockedInsts = getClearedParts(state.user, piece);
  const allUnlocked = unlockedInsts.length === piece.instruments.length;
  const unlockedPieces = PIECES.filter(p => isPieceUnlocked(state.user, p));
  document.getElementById('btn-stage-prev')?.classList.toggle('hidden', unlockedPieces.length < 2);
  document.getElementById('btn-stage-next')?.classList.toggle('hidden', unlockedPieces.length < 2);
  const tempoBtn = document.getElementById('btn-stage-tempo');
  const jukeBtn = document.getElementById('btn-stage-jukebox');
  if (tempoBtn) {
    tempoBtn.classList.toggle('hidden', unlockedInsts.length === 0);
    const s = audio.getEnsembleTempoScale();
    tempoBtn.textContent = `变速 ${Math.abs(s - 1) < 0.02 ? '1.0' : s.toFixed(2)}×`;
    tempoBtn.classList.toggle('active', Math.abs(s - 1) > 0.02);
  }
  if (jukeBtn) {
    jukeBtn.classList.toggle('hidden', unlockedInsts.length === 0);
    jukeBtn.textContent = state.stageJukebox ? '连播：开' : '连播：关';
    jukeBtn.setAttribute('aria-pressed', String(state.stageJukebox));
  }

  piece.instruments.forEach((instId, idx) => {
    const inst = INSTRUMENTS[instId];
    const pData = partsProgress[instId] || { unlocked: false, stars: 0 };
    const playable = isPartPlayable(state.user, piece, instId);

    const slot = document.createElement('div');
    const launch = document.createElement('button');
    launch.type = 'button';
    launch.className = 'part-launch';
    slot.appendChild(launch);
    const stateCls = pData.unlocked ? 'unlocked' : playable ? 'playable' : 'locked';
    slot.className = `stage-musician-slot ${stateCls}`;
    slot.dataset.instrument = instId;

    const partRoman = ROMAN_NUMERALS[idx] || String(idx + 1);
    const partEn = (inst.en || instId).toUpperCase();
    const isMaster = Boolean(state.user.partMasterCleared?.[piece.id + ':' + instId]);
    const statusText = pData.unlocked
      ? '★'.repeat(pData.stars || 1) + '☆'.repeat(Math.max(0, 3 - (pData.stars || 1))) + (isMaster ? ' · M' : '')
      : playable
        ? '♪ 点击登台演奏'
        : `先奏${INSTRUMENTS[piece.instruments[idx - 1]]?.name || '前部'}`;

    launch.innerHTML = `
      <div class="musician-spotlight"></div>
      <div class="musician-figure"></div>
      <div class="stage-floor-plaque">
        ${isMaster ? '<span class="master-badge" title="大师挑战已通关">M</span>' : ''}
        <div class="floor-marker-kicker">PART ${partRoman} · ${partEn}</div>
        <div class="floor-marker-name">${inst.name}</div>
        <div class="floor-marker-status ${pData.unlocked ? 'stars' : playable ? 'ready' : 'awaiting'}">${statusText}</div>
      </div>
    `;

    renderPenguin(slot.querySelector('.musician-figure'), instId, outfit(state.user));
    if (pData.unlocked) slot.appendChild(mixerBar(inst, unlockedInsts));

    launch.addEventListener('click', () => {
      if (!playable) {
        audio.playUI('miss');
        const prevInst = INSTRUMENTS[piece.instruments[idx - 1]];
        showBannerToast('stage-toast', `先通关${prevInst?.name || '前一声部'}，即可解锁${inst.name}`);
        return;
      }
      audio.stopEnsemble();
      audio.playUI('tap');
      startPlayPart(piece.id, instId);
    });

    floor.appendChild(slot);
  });

  syncMixer();
  const btnEns = document.getElementById('btn-ensemble-play');
  const kicker = document.getElementById('ensemble-kicker');
  const lbl = document.getElementById('ensemble-label');
  const sub = document.getElementById('ensemble-sub');
  btnEns.classList.remove('is-playing');

  kicker.textContent = `已通关 ${unlockedInsts.length} / ${piece.instruments.length} 声部`;
  if (unlockedInsts.length === 0) {
    const firstInst = INSTRUMENTS[piece.instruments[0]];
    lbl.textContent = `开始演奏 · ${firstInst.name}`;
    sub.textContent = '通关至少 1 个声部后，可试听乐团合奏';
  } else if (allUnlocked) {
    lbl.textContent = '试听全团合奏';
    sub.textContent = '选择乐手可重奏该声部';
  } else {
    lbl.textContent = `试听合奏 (${unlockedInsts.length}/${piece.instruments.length})`;
    sub.textContent = '试听仅播放已通关声部，选择乐手可单独演奏';
  }
}

function startStageEnsemble(piece, unlockedInsts) {
  const muted = unlockedInsts.filter(id => audio.isEnsemblePartMuted(id));
  const btnEns = document.getElementById('btn-ensemble-play');
  const onCycleEnd = state.stageJukebox ? () => {
    if (state.screen !== 'stage' || !state.stageJukebox) return;
    const playable = PIECES.filter(p => getClearedParts(state.user, p).length > 0);
    if (playable.length < 2) {
      startStageEnsemble(piece, unlockedInsts);
      return;
    }
    const idx = playable.findIndex(p => p.id === piece.id);
    const next = playable[(idx + 1) % playable.length];
    state.currentPieceId = next.id;
    renderStageScreen();
    startStageEnsemble(next, getClearedParts(state.user, next));
  } : null;
  if (!audio.playEnsemble(piece, unlockedInsts, accentPerformer, onCycleEnd, { loop: !state.stageJukebox })) return;
  for (const id of muted) audio.setEnsemblePartMuted(id, true);
  syncMixer();
  btnEns?.classList.add('is-playing');
  const lbl = document.getElementById('ensemble-label');
  if (lbl) lbl.textContent = '停止试听';
  startEqLoop('stage-eq-bars');
}

function initStageScreen() {
  const cyclePiece = (step) => {
    const pool = PIECES.filter(p => isPieceUnlocked(state.user, p));
    if (pool.length < 2) return;
    const wasPlaying = audio.ensemblePlaying;
    audio.stopEnsemble();
    stopEqLoop();
    const cur = Math.max(0, pool.findIndex(p => p.id === state.currentPieceId));
    const next = pool[(cur + step + pool.length) % pool.length];
    state.currentPieceId = next.id;
    audio.playUI('tap');
    renderStageScreen();
    if (wasPlaying) {
      const nextCleared = getClearedParts(state.user, next);
      if (nextCleared.length > 0) startStageEnsemble(next, nextCleared);
    }
  };
  document.getElementById('btn-stage-prev')?.addEventListener('click', () => cyclePiece(-1));
  document.getElementById('btn-stage-next')?.addEventListener('click', () => cyclePiece(1));
  document.getElementById('btn-stage-tempo')?.addEventListener('click', () => {
    const cur = audio.getEnsembleTempoScale();
    const idx = STAGE_TEMPOS.findIndex(v => Math.abs(v - cur) < 0.02);
    const next = STAGE_TEMPOS[((idx < 0 ? 0 : idx) + 1) % STAGE_TEMPOS.length];
    audio.setEnsembleTempoScale(next);
    audio.playUI('tap');
    const tempoBtn = document.getElementById('btn-stage-tempo');
    if (tempoBtn) {
      tempoBtn.textContent = `变速 ${Math.abs(next - 1) < 0.02 ? '1.0' : next.toFixed(2)}×`;
      tempoBtn.classList.toggle('active', Math.abs(next - 1) > 0.02);
    }
    if (audio.ensemblePlaying) {
      const piece = PIECES.find((p) => p.id === state.currentPieceId) || PIECES[0];
      startStageEnsemble(piece, getClearedParts(state.user, piece));
    }
  });
  document.getElementById('btn-stage-jukebox')?.addEventListener('click', () => {
    state.stageJukebox = !state.stageJukebox;
    audio.playUI('tap');
    const jukeBtn = document.getElementById('btn-stage-jukebox');
    if (jukeBtn) {
      jukeBtn.textContent = state.stageJukebox ? '连播：开' : '连播：关';
      jukeBtn.setAttribute('aria-pressed', String(state.stageJukebox));
    }
    if (audio.ensemblePlaying) {
      const piece = PIECES.find((p) => p.id === state.currentPieceId) || PIECES[0];
      startStageEnsemble(piece, getClearedParts(state.user, piece));
    }
  });
  document.getElementById('btn-stage-unmute-all')?.addEventListener('click', () => {
    audio.clearEnsembleMuteState();
    audio.playUI('tap');
    syncMixer();
  });
  document.getElementById('btn-stage-duet')?.addEventListener('click', () => {
    const piece = PIECES.find((p) => p.id === state.currentPieceId) || PIECES[0];
    if (piece.instruments.length < 2) return;
    duetP1 = piece.instruments[0];
    duetP2 = piece.instruments[1];
    renderDuetPicker(piece);
    document.getElementById('modal-duet-picker')?.classList.remove('hidden');
  });
  document.getElementById('btn-close-duet-picker')?.addEventListener('click', () => {
    document.getElementById('modal-duet-picker')?.classList.add('hidden');
  });
  document.getElementById('btn-start-duet-confirm')?.addEventListener('click', () => {
    const piece = PIECES.find((p) => p.id === state.currentPieceId) || PIECES[0];
    document.getElementById('modal-duet-picker')?.classList.add('hidden');
    launchDuet(piece, duetP1, duetP2);
  });
  document.getElementById('btn-stage-import-relay')?.addEventListener('click', () => {
    showScreen('friends');
    openAddFriendModal();
  });
  const btnEns = document.getElementById('btn-ensemble-play');
  btnEns.addEventListener('click', () => {
    const piece = PIECES.find((p) => p.id === state.currentPieceId) || PIECES[0];
    const unlockedInsts = getClearedParts(state.user, piece);

    if (audio.ensemblePlaying) {
      audio.stopEnsemble();
      stopEqLoop();
      document.querySelectorAll('.stage-musician-slot').forEach((s) => s.classList.remove('playing'));
      renderStageScreen();
      return;
    }

    if (unlockedInsts.length === 0) {
      audio.playUI('tap');
      startPlayPart(piece.id, piece.instruments[0]);
      return;
    }

    startStageEnsemble(piece, unlockedInsts);
  });
}

// ============================================================================
// 5. Play Screen & Pause Calibration Modal Controller
// ============================================================================
function syncPauseSettingsUI() {
  const s = (state.user && state.user.settings) || DEFAULT_SETTINGS;
  const offEl = document.getElementById('range-offset');
  const spdEl = document.getElementById('range-speed');
  const volEl = document.getElementById('range-volume');
  if (offEl) offEl.value = String(s.audioOffsetMs);
  if (spdEl) spdEl.value = String(s.scrollSpeed);
  if (volEl) volEl.value = String(Math.round(s.volume * 100));
  document.getElementById('val-offset').textContent = `${s.audioOffsetMs > 0 ? '+' : ''}${s.audioOffsetMs} ms`;
  document.getElementById('val-speed').textContent = `${Number(s.scrollSpeed).toFixed(2)}×`;
  document.getElementById('val-volume').textContent = `${Math.round(s.volume * 100)}%`;
}

function openPauseModal() {
  if (!playEngine?.running) return;
  if (!playEngine.paused) playEngine.pause();
  syncPauseSettingsUI();
  document.getElementById('modal-pause')?.classList.remove('hidden');
}

function closePauseModal(resumePlay = true) {
  stopCalibration();
  document.getElementById('modal-pause')?.classList.add('hidden');
  if (resumePlay && playEngine && playEngine.paused) playEngine.resume();
}

async function startPlayPart(pieceId, instrumentId, demo = false, relayPartner = null, tourCtx = null) {
  const piece = PIECES.find((p) => p.id === pieceId) || PIECES[0];
  const inst = INSTRUMENTS[instrumentId] || INSTRUMENTS.flute;
  if (!piece.instruments.includes(inst.id) || (!demo && !relayPartner && !tourCtx && !isPartPlayable(state.user, piece, inst.id))) return;
  state.demo = demo;
  if (!demo && !tourCtx) {
    state.user.lastPerformance = { pieceId: piece.id, instrumentId: inst.id };
    storage.saveUser(state.user);
  }
  document.getElementById('btn-play-exit').textContent = demo ? '结束示范' : (tourCtx ? '返回巡演' : '返回舞台');
  document.querySelector('.pause-title').textContent = demo ? '示范暂停' : '演出暂停';
  document.getElementById('btn-pause-resume').textContent = demo ? '继续示范' : '继续演奏';
  state.currentPieceId = piece.id;
  state.currentInstrumentId = inst.id;
  state.levelsSelectedInstId = inst.id;
  playEngine?.stop();

  showScreen('play');
  const loadToken = ++state.playLoadToken;
  document.getElementById('play-song-title').textContent = piece.title;
  document.getElementById('play-inst-name').textContent = inst.name;
  document.getElementById('hud-score').textContent = '0';
  document.getElementById('hud-acc').textContent = '100%';
  document.getElementById('hud-combo').textContent = String(tourCtx?.initialCombo || 0);
  document.getElementById('play-loading-chip')?.classList.remove('hidden');

  const pause = document.getElementById('btn-play-pause');
  pause.disabled = true;
  audio.ensureContext();
  audio.playUI('start');
  const backdrop = new Image();
  backdrop.src = getVenueImage(state.user.equippedTheme);
  const banks = [inst.id, 'ui_fx'];
  if (!demo && relayPartner?.instrumentId && relayPartner.instrumentId !== inst.id) {
    banks.push(relayPartner.instrumentId);
  }
  await Promise.all([
    backdrop.decode().catch(() => {}),
    audio.preloadInstruments(banks),
    document.fonts.load('700 32px Rajdhani').catch(() => {}),
  ]);
  if (state.screen !== 'play' || state.playLoadToken !== loadToken) return;
  pause.disabled = false;
  document.getElementById('play-loading-chip').classList.add('hidden');

  if (!playEngine) {
    playEngine = new PlayEngine(document.getElementById('play-canvas'), {
      onPause: () => {
        document.getElementById('modal-pause')?.classList.remove('hidden');
        syncPauseSettingsUI();
      },
      onResume: () => {
        document.getElementById('modal-pause')?.classList.add('hidden');
      },
      onRestart: () => {
        audio.playUI('tap');
        closePauseModal(false);
        startPlayPart(state.currentPieceId, state.currentInstrumentId, state.demo);
      },
      onHudUpdate: ({ score, combo, accuracy }) => {
        document.getElementById('hud-score').textContent = Number(score || 0).toLocaleString('en-US');
        document.getElementById('hud-acc').textContent = `${accuracy}%`;
        document.getElementById('hud-combo').textContent = String(combo || 0);
      },
      onFinish: (result) => {
        if (result.demo || state.demo) {
          showScreen('levels');
          return;
        }
        if (result.tourCtx && tourState) {
          handleTourLegDone(result);
          return;
        }
        const nextPiece = PIECES.find(p => p.number === result.piece.number + 1);
        const previouslyLocked = nextPiece && !isPieceUnlocked(state.user, nextPiece);
        const { newlyUnlocked, isNewBest, coinsEarned } = storage.recordPerformance(
          state.user,
          result.piece.id,
          result.instrumentId,
          result,
          result.playMode
        );
        let relayBonus = 0;
        if (result.relayPartner && result.playMode !== 'practice' && result.accuracy >= 60) {
          relayBonus = 25;
          state.user.coins = (state.user.coins || 0) + relayBonus;
          state.user.duetClears = (state.user.duetClears || 0) + 1;
          storage.saveUser(state.user);
        }
        result.relayBonus = relayBonus;
        result.coinsEarned = coinsEarned + relayBonus;
        result.newlyUnlocked = newlyUnlocked;
        result.isNewBest = isNewBest;
        result.openedNextPiece = previouslyLocked && isPieceUnlocked(state.user, nextPiece) ? nextPiece : null;
        state.lastResult = result;
        if (result.passed) audio.playUI(result.allPerfect ? 'perfect' : 'fanfare');
        else audio.playUI('miss');
        showScreen('result');
      },
    });
  }

  playEngine.start({
    demo,
    piece,
    instrumentId: inst.id,
    playMode: tourCtx ? 'normal' : state.playMode,
    modifiers: tourCtx ? { mirror: false, hidden: false } : state.modifiers,
    relayPartner: demo ? null : relayPartner,
    tourCtx,
    skinId: state.user.equippedSkin,
    backId: state.user.equippedBack,
    podiumId: state.user.equippedPodium,
    theme: getThemeById(state.user.equippedTheme),
    aura: getAuraById(state.user.equippedAura),
    hitFx: getHitFxById(state.user.equippedHitFx),
    settings: state.user.settings,
  });
  if (document.hidden) openPauseModal();
}

function computeCalOffsetMs(samples) {
  if (!samples.length) return 0;
  const sorted = [...samples].sort((a, b) => a - b);
  const mid = Math.floor(sorted.length / 2);
  const median = sorted.length % 2 ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2;
  return Math.max(-120, Math.min(120, Math.round(median / 5) * 5));
}

function renderCalUI() {
  const dots = document.getElementById('cal-dots');
  if (dots) {
    dots.replaceChildren(...Array.from({ length: CAL_MAX_TAPS }, (_, i) => {
      const d = document.createElement('span');
      d.className = 'cal-dot' + (i < calState.tapsMs.length ? ' filled' : '');
      return d;
    }));
  }
  const cnt = document.getElementById('cal-count');
  if (cnt) cnt.textContent = `${calState.tapsMs.length} / ${CAL_MAX_TAPS}`;
  const apply = document.getElementById('btn-cal-apply');
  const status = document.getElementById('cal-status');
  const cur = state.user?.settings?.audioOffsetMs || 0;
  if (calState.tapsMs.length >= 4) {
    const sug = computeCalOffsetMs(calState.tapsMs);
    if (apply) {
      apply.disabled = false;
      apply.textContent = `应用 ${sug > 0 ? '+' : ''}${sug} ms`;
    }
    if (status) status.textContent = `已采样 ${calState.tapsMs.length} / ${CAL_MAX_TAPS} · 建议偏移 ${sug > 0 ? '+' : ''}${sug} ms（${calState.lastText}）`;
  } else {
    if (apply) {
      apply.disabled = true;
      apply.textContent = '应用偏移';
    }
    if (status) status.textContent = calState.lastText
      ? `已采样 ${calState.tapsMs.length} / ${CAL_MAX_TAPS} · 最近一次：${calState.lastText}`
      : `跟随木鱼敲击 8 次（当前 ${cur > 0 ? '+' : ''}${cur} ms）`;
  }
}

function recordCalTap() {
  if (!calState.active || calState.tapsMs.length >= CAL_MAX_TAPS) return;
  const elapsed = performance.now() - calState.startMs;
  const nearest = Math.round(elapsed / CAL_INTERVAL_MS);
  const err = Math.max(-250, Math.min(250, Math.round(elapsed - nearest * CAL_INTERVAL_MS)));
  calState.tapsMs.push(err);
  calState.lastText = Math.abs(err) < 5 ? '节奏精准' : err < 0 ? `偏早 ${Math.abs(err)} ms` : `偏晚 ${err} ms`;
  renderCalUI();
}

function startCalibration() {
  calState.active = true;
  calState.startMs = performance.now();
  calState.lastBeat = -1;
  calState.tapsMs = [];
  calState.lastText = '';
  document.querySelector('#modal-pause .pause-card:not(#calibrate-card)')?.classList.add('hidden');
  document.getElementById('calibrate-card')?.classList.remove('hidden');
  renderCalUI();
  const ring = document.getElementById('btn-cal-tap');
  const step = () => {
    if (!calState.active) return;
    const beat = Math.floor((performance.now() - calState.startMs) / CAL_INTERVAL_MS);
    if (beat > calState.lastBeat) {
      calState.lastBeat = beat;
      audio.playCalibrationTick();
      if (ring) {
        ring.classList.remove('beat');
        void ring.offsetWidth;
        ring.classList.add('beat');
      }
    }
    calRafId = requestAnimationFrame(step);
  };
  if (calRafId) cancelAnimationFrame(calRafId);
  calRafId = requestAnimationFrame(step);
}

function initPlayScreen() {
  document.getElementById('btn-open-calibrate')?.addEventListener('click', () => {
    audio.playUI('tap');
    startCalibration();
  });
  document.getElementById('btn-cal-tap')?.addEventListener('click', recordCalTap);
  document.getElementById('btn-cal-reset')?.addEventListener('click', startCalibration);
  document.getElementById('btn-cal-back')?.addEventListener('click', stopCalibration);
  document.getElementById('btn-cal-apply')?.addEventListener('click', () => {
    if (calState.tapsMs.length < 4) return;
    const nextOff = computeCalOffsetMs(calState.tapsMs);
    const next = storage.updateSettings(state.user, { audioOffsetMs: nextOff });
    if (playEngine) playEngine.setSettings(next);
    syncPauseSettingsUI();
    audio.playUI('tap');
    stopCalibration();
  });
  window.addEventListener('keydown', (e) => {
    if (!calState.active || e.repeat) return;
    if (e.code === 'Escape') {
      e.preventDefault();
      e.stopPropagation();
      stopCalibration();
    } else if (['Space', 'KeyD', 'KeyF', 'KeyJ', 'KeyK'].includes(e.code)) {
      e.preventDefault();
      e.stopPropagation();
      recordCalTap();
    }
  }, true);
  document.getElementById('btn-play-pause').addEventListener('click', () => {
    audio.playUI('tap');
    openPauseModal();
  });

  document.getElementById('btn-pause-resume').addEventListener('click', () => {
    audio.playUI('tap');
    closePauseModal(true);
  });

  document.getElementById('btn-pause-restart').addEventListener('click', () => {
    audio.playUI('tap');
    closePauseModal(false);
    startPlayPart(state.currentPieceId, state.currentInstrumentId, state.demo);
  });

  document.getElementById('btn-play-exit').addEventListener('click', () => {
    audio.playUI('tap');
    closePauseModal(false);
    if (state.demo) {
      showScreen('levels');
    } else if (tourState) {
      tourState = null;
      showScreen('tour');
    } else {
      showScreen('stage');
    }
  });

  document.getElementById('range-offset').addEventListener('input', (e) => {
    const val = parseInt(e.target.value, 10) || 0;
    const next = storage.updateSettings(state.user, { audioOffsetMs: val });
    if (playEngine) playEngine.setSettings(next);
    document.getElementById('val-offset').textContent = `${next.audioOffsetMs > 0 ? '+' : ''}${next.audioOffsetMs} ms`;
  });

  document.getElementById('range-speed').addEventListener('input', (e) => {
    const val = parseFloat(e.target.value) || 1.0;
    const next = storage.updateSettings(state.user, { scrollSpeed: val });
    if (playEngine) playEngine.setSettings(next);
    document.getElementById('val-speed').textContent = `${next.scrollSpeed.toFixed(2)}×`;
  });

  document.getElementById('range-volume').addEventListener('input', (e) => {
    const val = (parseInt(e.target.value, 10) || 0) / 100;
    const next = storage.updateSettings(state.user, { volume: val });
    audio.setVolume(next.volume);
    document.getElementById('val-volume').textContent = `${Math.round(next.volume * 100)}%`;
  });
}

// ============================================================================
// 6. Result Screen Controller (Sequential Stars + Score Roll + Breakdown)
// ============================================================================
function renderResultScreen() {
  const res = state.lastResult;
  if (!res) return;
  stopResultAnimations();

  const piece = res.piece;
  const inst = INSTRUMENTS[res.instrumentId] || INSTRUMENTS.flute;
  const idx = piece.instruments.indexOf(res.instrumentId);
  const nextInst = piece.instruments[idx + 1];
  const canPlayNext = Boolean(nextInst && isPartPlayable(state.user, piece, nextInst));
  const pieceDone = isPieceComplete(state.user, piece.id);
  renderPenguin(document.getElementById('result-penguin-left'), res.instrumentId, { ...outfit(state.user), isConductor: false });
  const mode = document.getElementById('res-mode');
  mode.dataset.mode = res.playMode;
  const modeBits = [];
  if (res.playMode === 'practice') modeBits.push('排练 0.75×');
  else if (res.playMode === 'master') modeBits.push('MASTER');
  if (res.modifiers?.mirror) modeBits.push('镜像');
  if (res.modifiers?.hidden) modeBits.push('渐隐');
  mode.textContent = modeBits.join(' · ');
  document.getElementById('res-accents').textContent = res.accentTotal
    ? `★ 重音 ${res.accentHits} / ${res.accentTotal}` : '';

  const rank = res.allPerfect ? 'SSS' : res.accuracy >= 95 ? 'SS' : res.accuracy >= 90 ? 'S'
    : res.accuracy >= 80 ? 'A' : res.accuracy >= 75 ? 'B' : res.passed ? 'C' : 'D';
  document.getElementById('res-grade').textContent = rank;
  document.getElementById('screen-result').classList.toggle('passed', res.passed);
  document.getElementById('result-heading').textContent = res.allPerfect ? 'ALL PERFECT' :
    res.fullCombo ? 'FULL COMBO' : res.passed ? '演奏成功' : '再试一次';
  document.getElementById('res-fever').textContent = res.feverHits
    ? 'FEVER  +' + res.feverBonus.toLocaleString('en-US') + '  ·  ' + res.feverHits + ' 次' : '';
  const { early, late, meanMs } = res.timing;
  const bias = Math.abs(meanMs) < 8 ? '节奏精准' : meanMs < 0 ? `平均偏早 ${Math.abs(meanMs)} ms` : `平均偏晚 ${meanMs} ms`;
  document.getElementById('res-timing').textContent = `偏早 ${early}   偏晚 ${late}   长按中断 ${res.brokenHolds}   ·   ${bias}`;
  const calBtn = document.getElementById('btn-res-calibrate');
  if (calBtn) {
    const curOff = state.user?.settings?.audioOffsetMs || 0;
    const suggested = Math.max(-120, Math.min(120, curOff + Math.round(meanMs / 5) * 5));
    const nonMiss = (res.counts.perfect || 0) + (res.counts.good || 0) + (res.counts.off || 0);
    if (res.playMode !== 'practice' && nonMiss >= 8 && Math.abs(meanMs) >= 15 && suggested !== curOff) {
      calBtn.classList.remove('hidden');
      calBtn.disabled = false;
      calBtn.textContent = `一键校准延迟 (${suggested > 0 ? '+' : ''}${suggested} ms)`;
      calBtn.onclick = () => {
        const next = storage.updateSettings(state.user, { audioOffsetMs: suggested });
        if (playEngine) playEngine.setSettings(next);
        audio.playUI('tap');
        calBtn.disabled = true;
        calBtn.textContent = `已校准至 ${suggested > 0 ? '+' : ''}${suggested} ms`;
      };
    } else {
      calBtn.classList.add('hidden');
    }
  }
  const plot = document.getElementById('res-timing-plot');
  plot.replaceChildren();
  for (const { rating, deltaMs } of res.timing.events) {
    const point = document.createElement('i');
    point.className = rating;
    point.style.setProperty('--timing', 50 + (deltaMs || 0) * 45 / (MODE_WINDOWS[res.playMode].off * 1000) + '%');
    point.title = rating === 'miss' ? '漏击' : rating.toUpperCase() + '  ' + deltaMs + ' ms';
    plot.appendChild(point);
  }
  document.getElementById('result-sub-piece').textContent = `${piece.title} · ${inst.name}`;
  document.getElementById('res-new-best').classList.toggle('hidden', !res.isNewBest);
  const relayBtn = document.getElementById('btn-res-relay');
  if (relayBtn) {
    const canShare = Boolean(res.passed && res.playMode !== 'practice' && !res.demo);
    relayBtn.classList.toggle('hidden', !canShare);
    relayBtn.textContent = '复制合奏接力码';
    relayBtn.onclick = async () => {
      const code = buildRelayCode(state.user, res);
      try { await navigator.clipboard.writeText(code); } catch { /* clipboard fallback */ }
      audio.playUI('claim');
      relayBtn.textContent = '已复制接力码 ✓';
    };
  }
  const relayBadge = document.getElementById('res-relay-badge');
  if (relayBadge) {
    if (res.relayPartner) {
      relayBadge.classList.remove('hidden');
      relayBadge.textContent = `跨设备合奏通关 · 搭档 ${res.relayPartner.nickname}${res.relayBonus ? ` (+${res.relayBonus}♪)` : ''}`;
    } else {
      relayBadge.classList.add('hidden');
    }
  }

  // Sequential star animation
  const starNodes = document.querySelectorAll('#result-stars .star-icon');
  starNodes.forEach((s) => s.classList.remove('earned'));
  for (let i = 0; i < (res.stars || 0); i++) {
    const t = setTimeout(() => {
      starNodes[i]?.classList.add('earned');
    }, reducedMotion.matches ? 0 : 180 + i * 240);
    resultStarTimers.push(t);
  }

  // Rolling score counter animation
  const scoreEl = document.getElementById('res-score');
  scoreEl.textContent = '0';
  const targetScore = Number(res.score || 0);
  const startMs = performance.now();
  const animScore = (now) => {
    const p = reducedMotion.matches ? 1 : Math.max(0, Math.min(1, (now - startMs) / 620));
    const eased = 1 - Math.pow(1 - p, 3);
    scoreEl.textContent = Math.round(targetScore * eased).toLocaleString('en-US');
    if (p < 1) resultAnimRaf = requestAnimationFrame(animScore);
  };
  resultAnimRaf = requestAnimationFrame(animScore);

  document.getElementById('res-accuracy').textContent = `${res.accuracy}%`;
  document.getElementById('res-combo').textContent = String(res.maxCombo || 0);
  document.getElementById('res-perfect').textContent = String(res.counts.perfect || 0);
  document.getElementById('res-good').textContent = String(res.counts.good || 0);
  document.getElementById('res-off').textContent = String(res.counts.off || 0);
  document.getElementById('res-miss').textContent = String(res.counts.miss || 0);
  document.getElementById('res-coins').textContent = `+${res.coinsEarned || 0}`;

  const unlockBanner = document.getElementById('result-unlock-banner');
  if (res.playMode === 'practice') {
    unlockBanner.classList.remove('hidden');
    unlockBanner.textContent = '排练不计通关进度，切换到标准演奏或大师挑战可解锁声部';
  } else if (res.newlyUnlocked && pieceDone) {
    unlockBanner.classList.remove('hidden');
    unlockBanner.textContent = `《${piece.title}》全部声部已通关，可以试听合奏了`;
  } else if (res.newlyUnlocked && res.openedNextPiece) {
    unlockBanner.classList.remove('hidden');
    unlockBanner.textContent = `首次通关 +20 金币  ·  已解锁《${res.openedNextPiece.title}》`;
  } else if (res.newlyUnlocked) {
    unlockBanner.classList.remove('hidden');
    unlockBanner.textContent = '首次通关 +20 金币';
  } else if (!res.passed) {
    unlockBanner.classList.remove('hidden');
    unlockBanner.textContent = '准确度达到 60% 及以上即可通关并解锁下一声部';
  } else {
    unlockBanner.classList.add('hidden');
  }

  const nextBtn = document.getElementById('result-action-next');
  const nextTitle = document.getElementById('result-next-title');
  const nextSub = document.getElementById('result-next-sub');
  const retry = document.getElementById('result-action-retry');
  retry.classList.toggle('primary', !res.passed);
  retry.classList.toggle('subtle', res.passed);
  nextBtn.classList.toggle('primary', res.passed);
  nextBtn.classList.toggle('subtle', !res.passed);
  if (!res.passed || (!canPlayNext && !pieceDone)) {
    nextTitle.textContent = '演奏示范';
    nextSub.textContent = '';
    nextBtn.onclick = () => startPlayPart(piece.id, inst.id, true);
  } else if (canPlayNext) {
    nextTitle.textContent = '下一声部';
    nextSub.textContent = INSTRUMENTS[nextInst].name;
    nextBtn.onclick = () => {
      audio.playUI('tap');
      startPlayPart(piece.id, nextInst);
    };
  } else {
    nextTitle.textContent = '试听合奏';
    nextSub.textContent = '';
    nextBtn.onclick = () => {
      showScreen('stage');
      document.getElementById('btn-ensemble-play').click();
    };
  }
}

function initResultScreen() {
  // A short, deterministic shower around the medal never covers the data.
  const spotlight = document.querySelector('.result-spotlight');
  for (let i = 0; i < 22; i++) {
    const flake = document.createElement('i');
    flake.className = 'medal-spark';
    const angle = 2 * Math.PI * i / 22;
    flake.style.setProperty('--dx', (Math.cos(angle) * (203 + i % 4 * 13)) + 'px');
    flake.style.setProperty('--dy', (Math.sin(angle) * 166) + 'px');
    flake.style.setProperty('--delay', (170 + i % 5 * 80) + 'ms');
    spotlight.appendChild(flake);
  }
  document.getElementById('result-action-retry').addEventListener('click', () => {
    audio.playUI('tap');
    if (state.lastResult) startPlayPart(state.lastResult.piece.id, state.lastResult.instrumentId);
  });
  document.getElementById('btn-result-stage').addEventListener('click', () => {
    audio.playUI('tap');
    showScreen('stage');
  });
}

// ============================================================================
// 7. Dress-up and stage customization
// ============================================================================
const shopCategories = {
  skins: { items: CONDUCTOR_SKINS, key: 'Skin', image: skinURL },
  backs: { items: BACK_ORNAMENTS, key: 'Back', image: backURL },
  podiums: { items: STAGE_PODIUMS, key: 'Podium', image: podiumURL },
  hitfx: { items: HIT_EFFECTS, key: 'HitFx' },
  themes: { items: PERFORMANCE_THEMES, key: 'Theme', image: getVenueImage },
  auras: { items: STAGE_AURAS, key: 'Aura' },
};

function shopThumbnail(item, image) {
  if (image) {
    const src = image(item.id);
    if (!src) return '<span class="shop-card-thumb">无背饰</span>';
    if (state.shopTab === 'themes') return `<img class="shop-card-swatch" alt="" src="${src}">`;
    return `<span class="shop-card-thumb"><img alt="" src="${src}"></span>`;
  }
  if (state.shopTab === 'hitfx') {
    return `<span class="shop-card-fx-badge ${item.id}" style="--fx-col:${item.color};--fx-sec:${item.secondary}"><i></i></span>`;
  }
  return `<span class="shop-card-aura-icon"><span class="penguin-inline-aura ${item.id}"></span></span>`;
}

function renderCostumesScreen() {
  const { user, shopTab, costumeView, costumePreviewInst } = state;
  const { items, key, image } = shopCategories[shopTab];
  const equipped = user['equipped' + key];
  const owned = user[key === 'HitFx' ? 'ownedHitFx' : 'owned' + key + 's'];
  const selected = items.find(item => item.id === (state.shopPreview || equipped)) || items[0];
  // Only the current category can override the saved outfit in the preview.
  const preview = { ...user, ['equipped' + key]: selected.id };
  const theme = getThemeById(preview.equippedTheme);
  document.getElementById('screen-costumes').style.setProperty('--venue',
    'url("' + new URL(getVenueImage(theme.id), document.baseURI).href + '")');
  document.getElementById('costume-showcase-panel').style.setProperty('--showcase-accent', theme.accent);
  const conductor = costumeView === 'conductor';
  renderPenguin(document.getElementById('costume-penguin-preview'), costumePreviewInst,
    { ...outfit(preview), isConductor: conductor });
  if (shopTab === 'hitfx') startFxPreviewLoop(preview.equippedHitFx);
  else stopFxPreviewLoop();

  for (const btn of document.querySelectorAll('#shop-tabs button, #costume-view button')) {
    const active = btn.dataset.shopTab === shopTab || btn.dataset.view === costumeView;
    btn.classList.toggle('active', active);
    btn.setAttribute('aria-pressed', active);
  }
  const strip = document.getElementById('costume-inst-switcher');
  strip.classList.toggle('hidden', conductor);
  for (const btn of strip.children) {
    btn.classList.toggle('active', btn.dataset.instrument === costumePreviewInst);
  }

  const grid = document.getElementById('shop-items-grid');
  grid.dataset.tab = shopTab;
  grid.replaceChildren();
  for (const item of items) {
    const card = document.createElement('button');
    const inUse = equipped === item.id;
    card.type = 'button';
    card.className = 'shop-card' + (selected === item ? ' active' : '') + (inUse ? ' equipped' : '');
    card.setAttribute('aria-pressed', selected === item);
    card.innerHTML = `${shopThumbnail(item, image)}
      <span class="shop-card-name">${item.name}</span>
      <span class="shop-card-tag">${inUse ? '使用中' : owned.includes(item.id) ? '已拥有' : '♪ ' + item.price}</span>`;
    card.onclick = () => {
      audio.playUI('tap');
      state.shopPreview = item.id;
      if (shopTab === 'skins') state.costumeView = 'conductor';
      renderCostumesScreen();
    };
    grid.appendChild(card);
  }

  document.getElementById('costume-selected-name').textContent = selected.name;
  document.getElementById('costume-selected-desc').textContent = selected.desc;
  const action = document.getElementById('btn-costume-action');
  const purchased = owned.includes(selected.id);
  action.disabled = selected.id === equipped;
  action.textContent = action.disabled ? '使用中' : purchased ? '启用' : `购买并启用 · ${selected.price} 币`;
  action.onclick = () => {
    if (purchased) {
      storage['equip' + key](user, selected.id);
    } else {
      const res = storage['buy' + key](user, selected);
      if (!res.ok) {
        audio.playUI('miss');
        showBannerToast('costume-toast', res.error);
        return;
      }
      updateCoinsUI();
    }
    audio.playUI(purchased ? 'tap' : 'claim');
    showBannerToast('costume-toast', `已启用「${selected.name}」`);
    state.shopPreview = null;
    renderCostumesScreen();
  };
}

function initCostumesScreen() {
  for (const btn of document.querySelectorAll('#shop-tabs button')) {
    btn.onclick = () => {
      audio.playUI('tap');
      state.shopTab = btn.dataset.shopTab;
      state.shopPreview = null;
      if (state.shopTab === 'skins') state.costumeView = 'conductor';
      renderCostumesScreen();
    };
  }
  for (const btn of document.querySelectorAll('#costume-view button')) {
    btn.onclick = () => {
      state.costumeView = btn.dataset.view;
      renderCostumesScreen();
    };
  }
  const strip = document.getElementById('costume-inst-switcher');
  for (const inst of Object.values(INSTRUMENTS)) {
    const pill = document.createElement('button');
    pill.type = 'button';
    pill.className = 'inst-switch-pill';
    pill.textContent = inst.name;
    pill.dataset.instrument = inst.id;
    pill.onclick = () => {
      state.costumePreviewInst = inst.id;
      audio.playInstrumentMotif(inst.id);
      renderCostumesScreen();
      pill.scrollIntoView({ block: 'nearest', inline: 'nearest' });
    };
    strip.appendChild(pill);
  }
}

// ============================================================================
// 8. Tasks Screen Controller
// ============================================================================
function renderTasksScreen() {
  const list = document.getElementById('tasks-staves-list');
  list.innerHTML = '';
  let claimableTotal = 0;
  for (const t of TASKS) {
    if (!state.user.claimedTasks[t.id] && t.getProgress(state.user) >= t.target) claimableTotal += t.reward;
  }
  const claimAllBtn = document.getElementById('btn-tasks-claim-all');
  if (claimAllBtn) {
    claimAllBtn.hidden = claimableTotal === 0;
    claimAllBtn.textContent = `全部领取 +${claimableTotal} ♪`;
    claimAllBtn.onclick = () => {
      const gained = storage.claimAllTasks(state.user, TASKS);
      if (gained > 0) {
        audio.playUI('claim');
        updateCoinsUI();
        renderTasksScreen();
      }
    };
  }

  TASKS.forEach((task, idx) => {
    const prog = Math.min(task.target, task.getProgress(state.user));
    const claimed = Boolean(state.user.claimedTasks[task.id]);
    const claimable = !claimed && prog >= task.target;
    const pct = Math.round((prog / Math.max(1, task.target)) * 100);

    const card = document.createElement('div');
    card.className = 'task-card' + (claimable ? ' claimable' : '') + (claimed ? ' claimed' : '');

    card.innerHTML = `
      <img class="task-glyph" src="${assetURL(task.icon)}" alt="" />
      <div class="task-body">
        <div class="task-head">
          <span class="task-num">${ROMAN_NUMERALS[idx] || idx + 1}.</span>
          <span class="task-title">${task.title}</span>
        </div>
        <div class="task-bar-track"><div class="task-bar-fill" style="width:${pct}%"></div></div>
      </div>
      <div class="task-progress-text">${prog} / ${task.target}</div>
      <div class="task-action-col"></div>
    `;

    const actCol = card.querySelector('.task-action-col');
    if (claimed) {
      const donePill = document.createElement('span');
      donePill.className = 'task-done-pill';
      donePill.textContent = '已领取';
      actCol.appendChild(donePill);
    } else {
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = claimable ? 'game-btn primary compact' : 'game-btn subtle compact';
      btn.disabled = !claimable;
      btn.textContent = claimable ? `领取 +${task.reward} ♪` : `+${task.reward} ♪`;
      if (claimable) {
        btn.addEventListener('click', () => {
          if (storage.claimTask(state.user, task)) {
            audio.playUI('claim');
            updateCoinsUI();
            renderTasksScreen();
          }
        });
      }
      actCol.appendChild(btn);
    }

    list.appendChild(card);
  });
}

// ============================================================================
// 9. Friends Screen Controller (XSS-Safe Domestic DOM Creation)
// ============================================================================
function openAddFriendModal() {
  document.getElementById('add-friend-error').textContent = '';
  document.getElementById('input-friend-nick').value = '';
  document.getElementById('add-friend-modal').classList.remove('hidden');
  setTimeout(() => document.getElementById('input-friend-nick').focus(), 40);
}

function renderFriendsScreen() {
  const wall = document.getElementById('friends-photo-wall');
  wall.innerHTML = '';

  const friends = storage.getResolvedFriends(state.user);
  document.getElementById('btn-open-add-friend').hidden = friends.length === 0;
  if (friends.length === 0) {
    const emptyCard = document.createElement('div');
    emptyCard.className = 'friends-empty-card glass-panel';
    const h = document.createElement('h3');
    h.textContent = '还没有乐友';
    const p = document.createElement('p');
    p.textContent = '添加同设备乐手，或粘贴好友发来的 GAOYA3 跨设备名片码 / 合奏接力码。';
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'game-btn primary';
    btn.textContent = '添加乐友';
    btn.addEventListener('click', () => {
      audio.playUI('tap');
      openAddFriendModal();
    });
    const duo = document.createElement('img');
    duo.src = assetURL('assets/art/friends.webp');
    duo.alt = '';
    emptyCard.appendChild(duo);
    emptyCard.appendChild(h);
    emptyCard.appendChild(p);
    emptyCard.appendChild(btn);
    wall.appendChild(emptyCard);
    return;
  }

  friends.forEach((friend, rankIdx) => {
    const instMeta = INSTRUMENTS[friend.avatar] || INSTRUMENTS.flute;
    const card = document.createElement('button');
    card.type = 'button';
    card.className = 'friend-gallery-card glass-panel';
    if (friend.imported) {
      const rtag = document.createElement('span');
      rtag.className = 'friend-remote-badge';
      rtag.textContent = '跨设备';
      card.appendChild(rtag);
    }
    if (rankIdx < 3) {
      const rankBadge = document.createElement('span');
      rankBadge.className = `friend-rank-badge rank-${rankIdx + 1}`;
      rankBadge.textContent = `#${rankIdx + 1}`;
      card.appendChild(rankBadge);
    }

    const well = document.createElement('div');
    well.className = 'friend-portrait-well';
    renderPenguin(well, friend.equippedSkin, outfit(friend));

    const nickEl = document.createElement('div');
    nickEl.className = 'friend-nick';
    nickEl.textContent = friend.nickname; // Strict XSS-safe .textContent!

    const metaEl = document.createElement('div');
    metaEl.className = 'friend-meta';
    const doneCount = (friend.finishedPieces || []).length;
    metaEl.textContent = doneCount > 0
      ? `${instMeta.name} · 齐奏 ${doneCount} 曲 · ★${friend.stars || 0}`
      : `${instMeta.name} · ${friend.unlockedParts || 0} 声部 · ★${friend.stars || 0}`;

    card.appendChild(well);
    card.appendChild(nickEl);
    card.appendChild(metaEl);
    const look = document.createElement('small');
    look.className = 'friend-look';
    look.textContent = [getSkinById(friend.equippedSkin), getBackById(friend.equippedBack),
      getPodiumById(friend.equippedPodium)].map(item => item.name).join(' · ');
    card.appendChild(look);
    card.addEventListener('click', () => {
      audio.playUI('tap');
      openFriendFolio(friend);
    });
    wall.appendChild(card);
  });
}

function openFriendFolio(friend) {
  state.openFolioFriendUsername = friend.username;
  renderPenguin(document.getElementById('folio-portrait'), friend.equippedSkin, outfit(friend));
  document.getElementById('folio-nickname').textContent = friend.nickname;
  document.getElementById('folio-motto').textContent =
    `已解锁 ${friend.unlockedParts || 0} 个声部 · 累计 ${friend.stars || 0} 颗星`;
  const career = document.getElementById('folio-career-grid');
  if (career) {
    career.replaceChildren(...[
      ['总星数', `★${friend.stars || 0}`],
      ['大师通关', String(friend.masterClears || 0)],
      ['FC 全连', String(friend.fullComboClears || 0)],
      ['AP 全完美', String(friend.allPerfectClears || 0)],
    ].map(([label, val]) => {
      const box = document.createElement('div');
      box.className = 'folio-stat-box';
      const s = document.createElement('span');
      s.textContent = label;
      const b = document.createElement('strong');
      b.textContent = val;
      box.appendChild(s);
      box.appendChild(b);
      return box;
    }));
  }

  const piecesEl = document.getElementById('folio-pieces');
  piecesEl.innerHTML = '';
  const finished = friend.finishedPieces || [];
  if (finished.length === 0) {
    const tag = document.createElement('span');
    tag.className = 'folio-tag';
    tag.textContent = '尚未演完全部声部，正在排练中';
    piecesEl.appendChild(tag);
  } else {
    for (const pid of finished) {
      const p = PIECES.find((x) => x.id === pid);
      if (p) {
        const tag = document.createElement('span');
        tag.className = 'folio-tag';
        tag.textContent = `★ ${p.number}. ${p.title}`;
        piecesEl.appendChild(tag);
      }
    }
  }

  const costumesEl = document.getElementById('folio-costumes');
  costumesEl.innerHTML = '';
  const tags = [
    getSkinById(friend.equippedSkin).name,
    getBackById(friend.equippedBack).name,
    getPodiumById(friend.equippedPodium).name,
    `打击特效：${getHitFxById(friend.equippedHitFx).name}`,
    `演出皮肤：${getThemeById(friend.equippedTheme).name}`,
    `舞台光环：${getAuraById(friend.equippedAura).name}`,
  ];
  for (const label of tags) {
    const tag = document.createElement('span');
    tag.className = 'folio-tag';
    tag.textContent = label;
    costumesEl.appendChild(tag);
  }

  document.getElementById('friend-folio-modal').classList.remove('hidden');
}

function initFriendsScreen() {
  document.getElementById('btn-close-folio').addEventListener('click', () => {
    audio.playUI('tap');
    document.getElementById('friend-folio-modal').classList.add('hidden');
  });
  document.getElementById('friend-folio-modal').addEventListener('click', (e) => {
    if (e.target.id === 'friend-folio-modal') {
      document.getElementById('friend-folio-modal').classList.add('hidden');
    }
  });
  document.getElementById('btn-remove-friend').addEventListener('click', () => {
    if (!state.openFolioFriendUsername) return;
    audio.playUI('tap');
    storage.removeFriend(state.user, state.openFolioFriendUsername);
    state.openFolioFriendUsername = null;
    document.getElementById('friend-folio-modal').classList.add('hidden');
    renderFriendsScreen();
  });

  document.getElementById('btn-open-add-friend').addEventListener('click', () => {
    audio.playUI('tap');
    openAddFriendModal();
  });
  document.getElementById('btn-close-add-friend').addEventListener('click', () => {
    audio.playUI('tap');
    document.getElementById('add-friend-modal').classList.add('hidden');
  });
  document.getElementById('add-friend-modal').addEventListener('click', (e) => {
    if (e.target.id === 'add-friend-modal') {
      document.getElementById('add-friend-modal').classList.add('hidden');
    }
  });

  document.getElementById('add-friend-form').addEventListener('submit', (e) => {
    e.preventDefault();
    const raw = document.getElementById('input-friend-nick').value.trim();
    if (raw.startsWith('GAOYA3:')) {
      const decoded = storage.decodeShareCode(raw);
      if (!decoded.ok) {
        audio.playUI('miss');
        document.getElementById('add-friend-error').textContent = decoded.error;
        return;
      }
      const imp = storage.importRemoteFriend(state.user, decoded.card);
      if (!imp.ok) {
        audio.playUI('miss');
        document.getElementById('add-friend-error').textContent = imp.error;
        return;
      }
      audio.playUI('claim');
      document.getElementById('add-friend-modal').classList.add('hidden');
      renderFriendsScreen();
      if (decoded.type === 'relay') openRelayInviteModal(decoded.relay);
      return;
    }
    const res = storage.addFriendByNickname(state.user, raw);
    if (!res.ok) {
      audio.playUI('miss');
      document.getElementById('add-friend-error').textContent = res.error;
      return;
    }
    audio.playUI('claim');
    document.getElementById('add-friend-modal').classList.add('hidden');
    renderFriendsScreen();
  });
  document.getElementById('btn-copy-card-code')?.addEventListener('click', async (e) => {
    const code = storage.exportFriendCardCode(state.user);
    try { await navigator.clipboard.writeText(code); } catch { /* noop */ }
    audio.playUI('claim');
    const btn = e.currentTarget;
    btn.textContent = '已复制名片码 ✓';
    setTimeout(() => { btn.textContent = '复制名片码'; }, 1800);
  });
  document.getElementById('btn-relay-cancel')?.addEventListener('click', () => {
    document.getElementById('relay-invite-modal')?.classList.add('hidden');
  });
  document.getElementById('btn-relay-launch')?.addEventListener('click', () => {
    if (!pendingRelay) return;
    const r = pendingRelay;
    document.getElementById('relay-invite-modal')?.classList.add('hidden');
    startPlayPart(r.pieceId, relayMyInst, false, r, null);
  });
  document.getElementById('btn-duet-exit')?.addEventListener('click', () => {
    duetEngine?.stop();
    showScreen('stage');
  });
  document.getElementById('btn-duet-res-back')?.addEventListener('click', () => {
    document.getElementById('duet-result-modal')?.classList.add('hidden');
    showScreen('stage');
  });
  document.getElementById('btn-duet-res-retry')?.addEventListener('click', () => {
    const piece = PIECES.find((p) => p.id === state.currentPieceId) || PIECES[0];
    document.getElementById('duet-result-modal')?.classList.add('hidden');
    launchDuet(piece, duetP1, duetP2);
  });
}

function renderDuetPicker(piece) {
  const build = (hostId, selected, onPick) => {
    const host = document.getElementById(hostId);
    if (!host) return;
    host.replaceChildren(...piece.instruments.map((iid) => {
      const b = document.createElement('button');
      b.type = 'button';
      b.className = 'studio-ctrl-pill' + (iid === selected ? ' active' : '');
      b.textContent = (INSTRUMENTS[iid] || { name: iid }).name;
      b.onclick = () => onPick(iid);
      return b;
    }));
  };
  build('duet-p1-parts', duetP1, (iid) => {
    if (iid === duetP2) duetP2 = duetP1;
    duetP1 = iid;
    renderDuetPicker(piece);
  });
  build('duet-p2-parts', duetP2, (iid) => {
    if (iid === duetP1) duetP1 = duetP2;
    duetP2 = iid;
    renderDuetPicker(piece);
  });
}

function launchDuet(piece, p1Inst, p2Inst) {
  showScreen('duet');
  document.getElementById('duet-title').textContent = `双人同屏合奏 · ${piece.title}`;
  document.getElementById('duet-result-modal')?.classList.add('hidden');
  duetEngine ??= new DuetEngine(document.getElementById('duet-canvas'), {
    onExit: () => showScreen('stage'),
    onFinish: (res) => {
      const rec = storage.recordDuetResult(state.user, res.piece.id, res.p1Inst, res.p2Inst, res.teamScore, res.teamAcc, res.teamMaxCombo, res.p1, res.p2);
      document.getElementById('duet-res-title').textContent = rec.passed ? '双人同屏合奏 · 谢幕' : '差一点点 · 再接再厉';
      document.getElementById('duet-res-sub').textContent = `《${res.piece.title}》 · 团队总分 ${res.teamScore} · 团队准度 ${res.teamAcc}% · 最高连击 ${res.teamMaxCombo}`;
      document.getElementById('duet-res-stars').textContent = '★'.repeat(rec.stars) + '☆'.repeat(3 - rec.stars);
      document.getElementById('duet-res-players').innerHTML = `
        <div class="duet-p-box"><strong style="color:#55deff">P1 · ${INSTRUMENTS[res.p1Inst]?.name || res.p1Inst}</strong><div>得分 ${res.p1.score} · 准度 ${res.p1.accuracy}%</div></div>
        <div class="duet-p-box"><strong style="color:#ff70be">P2 · ${INSTRUMENTS[res.p2Inst]?.name || res.p2Inst}</strong><div>得分 ${res.p2.score} · 准度 ${res.p2.accuracy}%</div></div>`;
      document.getElementById('duet-res-coins').textContent = `+${rec.coinsEarned} 演出币${rec.passed ? ' · 双方声部已点亮！' : ''}`;
      document.getElementById('duet-result-modal')?.classList.remove('hidden');
    },
  });
  duetEngine.start(piece, p1Inst, p2Inst);
}

function openRelayInviteModal(relay) {
  pendingRelay = relay;
  const piece = PIECES.find((p) => p.id === relay.pieceId) || PIECES[0];
  const choices = piece.instruments.filter((i) => i !== relay.instrumentId);
  if (!choices.length) choices.push(relay.instrumentId);
  relayMyInst = choices[0];
  renderPenguin(document.getElementById('relay-invite-portrait'), relay.instrumentId, {
    isConductor: false, backId: relay.backId, podiumId: relay.podiumId, auraId: relay.auraId, showPodium: true,
  });
  document.getElementById('relay-invite-desc').textContent =
    `${relay.nickname} 已在《${piece.title}》完成 ${INSTRUMENTS[relay.instrumentId]?.name || relay.instrumentId}（${relay.grade} · ${relay.accuracy}%）`;
  const renderChoices = () => {
    document.getElementById('relay-invite-parts').replaceChildren(...choices.map((iid) => {
      const b = document.createElement('button');
      b.type = 'button';
      b.className = 'studio-ctrl-pill' + (iid === relayMyInst ? ' active' : '');
      b.textContent = INSTRUMENTS[iid]?.name || iid;
      b.onclick = () => { relayMyInst = iid; renderChoices(); };
      return b;
    }));
  };
  renderChoices();
  document.getElementById('relay-invite-modal')?.classList.remove('hidden');
}

const tourPicks = {};
function renderTourScreen() {
  const grid = document.getElementById('tour-cards-grid');
  if (!grid) return;
  document.getElementById('tour-stage-modal')?.classList.add('hidden');
  grid.replaceChildren(...CONCERT_TOURS.map((tour) => {
    tourPicks[tour.id] ??= tour.pieces.map((pid) => (PIECES.find((p) => p.id === pid) || PIECES[0]).instruments[0]);
    const rec = state.user?.tourRecords?.[tour.id] || {};
    const card = document.createElement('div');
    card.className = 'tour-card glass-panel';
    card.innerHTML = `
      <h3 style="color:${tour.accent}">${tour.name}</h3>
      <div class="tour-card-sub">${tour.subtitle}</div>
      <div class="tour-badges">
        <span class="tour-badge-pill">${rec.cleared ? '✓ ' : ''}${tour.badge}</span>
        <span class="tour-badge-pill">首通 +${tour.reward}♪</span>
      </div>
      <div class="tour-leg-list"></div>
      <div style="text-align:center;color:${rec.cleared ? '#ffe298' : '#c4d5f4'};font-size:14px;">
        ${rec.cleared ? `最佳 ${rec.bestScore} · 准度 ${rec.bestAcc}% · ★${rec.stars}` : `难度：${tour.difficultyLabel} · 三曲连续挑战`}
      </div>
      <button type="button" class="game-btn primary wide">启程巡演</button>`;
    const list = card.querySelector('.tour-leg-list');
    tour.pieces.forEach((pid, i) => {
      const piece = PIECES.find((p) => p.id === pid) || PIECES[0];
      const row = document.createElement('div');
      row.className = 'tour-leg-row';
      row.innerHTML = `<img src="${assetURL(`assets/art/track-${piece.number}.webp`)}" alt=""><div class="tour-leg-info"><strong>${i + 1}. ${piece.title}</strong><small>${piece.difficultyLabel} · ${piece.bpm} BPM</small></div>`;
      const pickBtn = document.createElement('button');
      pickBtn.type = 'button';
      pickBtn.className = 'studio-ctrl-pill';
      pickBtn.textContent = `${INSTRUMENTS[tourPicks[tour.id][i]]?.name || tourPicks[tour.id][i]} ↻`;
      pickBtn.onclick = () => {
        const cur = piece.instruments.indexOf(tourPicks[tour.id][i]);
        tourPicks[tour.id][i] = piece.instruments[(cur + 1) % piece.instruments.length];
        pickBtn.textContent = `${INSTRUMENTS[tourPicks[tour.id][i]]?.name || tourPicks[tour.id][i]} ↻`;
      };
      row.appendChild(pickBtn);
      list.appendChild(row);
    });
    card.querySelector('.game-btn').onclick = () => {
      tourState = {
        tourId: tour.id, pieces: [...tour.pieces], picks: [...tourPicks[tour.id]],
        stage: 0, totalScore: 0, accSum: 0, maxCombo: 0, carryCombo: 0, passedAll: true,
      };
      runTourLeg();
    };
    return card;
  }));
}

function runTourLeg() {
  if (!tourState) return;
  const pid = tourState.pieces[tourState.stage];
  const inst = tourState.picks[tourState.stage];
  startPlayPart(pid, inst, false, null, {
    tourId: tourState.tourId, stage: tourState.stage + 1, total: tourState.pieces.length, initialCombo: tourState.carryCombo,
  });
}

function handleTourLegDone(res) {
  tourState.totalScore += res.score;
  tourState.accSum += res.accuracy;
  tourState.maxCombo = Math.max(tourState.maxCombo, res.maxCombo);
  tourState.carryCombo = res.passed ? res.maxCombo : 0;
  tourState.passedAll = tourState.passedAll && res.passed;
  const nextIdx = tourState.stage + 1;
  showScreen('tour');
  const modal = document.getElementById('tour-stage-modal');
  const title = document.getElementById('tour-modal-title');
  const body = document.getElementById('tour-modal-body');
  const btn = document.getElementById('btn-tour-modal-go');
  if (nextIdx < tourState.pieces.length) {
    tourState.stage = nextIdx;
    const nextP = PIECES.find((p) => p.id === tourState.pieces[nextIdx]);
    title.textContent = `乐章 ${nextIdx} / 3 完成`;
    body.textContent = `《${res.piece.title}》得分 ${res.score} · 准度 ${res.accuracy}%\n累计总分 ${tourState.totalScore} · 继承连击 ${tourState.carryCombo}\n下一乐章：《${nextP?.title || ''}》`;
    btn.textContent = '奏响下一乐章 ›';
    btn.onclick = () => { modal.classList.add('hidden'); runTourLeg(); };
  } else {
    const fin = storage.recordTourResult(tourState.tourId, tourState.totalScore, tourState.accSum / tourState.pieces.length, tourState.maxCombo, tourState.passedAll);
    title.textContent = fin.passed ? '巡演凯旋颁奖台' : '巡演谢幕';
    body.textContent = `${fin.tourName}\n总分 ${fin.totalScore} · 平均准度 ${fin.avgAcc}% · 最高连击 ${fin.maxCombo}\n获得 +${fin.coinsEarned} 演出币${fin.passed ? `\n授予荣誉徽章：【${fin.badge}】` : ''}`;
    btn.textContent = '返回巡演厅';
    btn.onclick = () => { tourState = null; modal.classList.add('hidden'); renderTourScreen(); };
  }
  modal.classList.remove('hidden');
}

// ============================================================================
// Bootstrap
// ============================================================================
function boot() {
  updateStageScale();
  window.addEventListener('resize', updateStageScale);
  window.addEventListener('keydown', handleMenuKey);

  initLoginScreen();
  initStartScreen();
  initLevelsScreen();
  initStageScreen();
  initPlayScreen();
  initResultScreen();
  initCostumesScreen();
  initFriendsScreen();
  studioCtrl = createStudioController(renderPenguin, () => outfit(state.user));
  window.addEventListener('keydown', (e) => {
    if (state.screen !== 'start' || e.repeat || e.altKey || e.ctrlKey || e.metaKey) return;
    if (e.code === 'KeyT') showScreen('tour');
    else if (e.code === 'KeyJ') showScreen('studio');
  });

  document.querySelectorAll('[data-nav]').forEach((btn) => {
    btn.addEventListener('click', () => {
      audio.playUI('tap');
      showScreen(btn.dataset.nav);
    });
  });

  document.querySelectorAll('.btn-mute-global').forEach((btn) => {
    btn.addEventListener('click', () => {
      const muted = audio.toggleMute();
      if (state.user) storage.updateSettings(state.user, { muted });
      syncMuteButtons();
      if (!muted) audio.playUI('tap');
    });
  });

  // Global Esc handler for closing open modals or dismissing popovers
  window.addEventListener('keydown', (e) => {
    if (e.key !== 'Escape' || state.screen === 'play') return;
    if (!document.querySelector('.active .modal-backdrop:not(.hidden), .active .profile-popover:not(.hidden)')) {
      const back = document.querySelector('.active .back-pill');
      if (back) back.click();
      return;
    }
    document.getElementById('friend-folio-modal')?.classList.add('hidden');
    document.getElementById('add-friend-modal')?.classList.add('hidden');
    document.getElementById('profile-popover')?.classList.add('hidden');
  });

  if (new URLSearchParams(window.location.search).has('qa')) {
    window.__penguinOrchestra = {
      state,
      PIECES,
      INSTRUMENTS,
      storage,
      audio,
      showScreen,
      startPlayPart,
      getPlayEngine: () => playEngine,
    };
  }

  const existing = storage.getCurrentUser() || storage.enterGuest();
  if (existing) {
    state.user = existing;
    syncAudioSettingsFromUser();
    showScreen('start');
  } else {
    showScreen('login');
  }
}

document.addEventListener('DOMContentLoaded', boot);
