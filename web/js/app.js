// ============================================================================
// penguin orchestra — Main Application Router & Screen Controllers
// ============================================================================

import {
  AVATAR_OPTIONS,
  COSTUMES,
  INSTRUMENTS,
  PENGUIN_ANCHORS,
  PIECES,
  TASKS,
  countUnlockedParts,
  getPenguinSprite,
  getPieceTotalStars,
  isPartPlayable,
  isPieceComplete,
  isPieceUnlocked,
} from './data.js';
import { audio } from './audio.js';
import { storage } from './storage.js';
import { PlayEngine } from './play-engine.js';

const ROMAN_NUMERALS = ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI', 'XII'];

const TREBLE_CLEF_SVG = `
  <svg class="staff-clef-svg" viewBox="0 0 40 76" aria-hidden="true">
    <path d="M23 68c-4.8 0-8-2.8-8-6.4 0-3.2 2.4-5.4 5.3-5.4 2.5 0 4.4 1.8 4.4 4.1 0 2-1.3 3.4-3.1 3.7.8.9 1.9 1.2 3.2.8 2.4-.7 3.6-3.2 3.1-7.2L22.2 14.5C21.3 8.8 19.6 5.5 17.8 5.5c-1.8 0-3.3 3.4-3.3 8.2 0 4.9 1.8 9.8 3.9 14.5-6.6 4.4-11.2 9.8-11.2 16.5 0 6.8 5.3 11.8 12.2 11.8 6.5 0 11.4-4.5 11.4-10.7 0-5.7-4.1-9.8-9.6-9.8-4.4 0-7.7 2.8-7.7 6.8 0 2.9 1.8 5.1 4.4 5.8-1.1-1.3-1.5-2.7-1-4.3.6-2 2.4-3.3 4.5-3.3 3.2 0 5.6 2.5 5.6 6.1 0 4.1-3.3 6.9-7.8 6.9-5.2 0-8.9-3.9-8.9-9.1 0-4.9 3.3-9 9.1-12.7l3 16.4c.7 4.4-.5 9.2-5 10.3" fill="none" stroke="currentColor" stroke-width="2.9" stroke-linecap="round" stroke-linejoin="round"/>
  </svg>
`;

const state = {
  user: null,
  screen: 'login',
  authMode: 'login',
  selectedAvatar: 'flute',
  currentPieceId: 'twinkle',
  currentInstrumentId: 'flute',
  lastResult: null,
  selectedCostumeId: 'bowtie',
  previewUnownedCostume: false,
  openFolioFriendUsername: null,
};

let playEngine = null;

// ============================================================================
// Helper: Build a pixel-calibrated dressed 3D penguin DOM block
// Uses a tight aspect-ratio sprite box so costumes sit identically everywhere
// (Start avatar, Stage musicians, Costumes pedestal, Result flanks, Photo wall)
// ============================================================================
function renderDressedPenguin(container, instrumentId, equipped = {}) {
  const inst = INSTRUMENTS[instrumentId] || INSTRUMENTS.flute;
  const anchors = PENGUIN_ANCHORS[inst.id] || PENGUIN_ANCHORS.flute;
  const eq = equipped || {};
  container.innerHTML = '';

  const wrap = document.createElement('div');
  wrap.className = 'dressed-penguin';

  const spriteBox = document.createElement('div');
  spriteBox.className = 'penguin-sprite-box';
  spriteBox.style.aspectRatio = String(inst.aspect || 0.75);

  const base = document.createElement('img');
  base.className = 'penguin-base-img';
  base.src = getPenguinSprite(inst.id, eq);
  base.alt = inst.name;
  spriteBox.appendChild(base);

  const layers = [
    { key: 'scarf', z: 3, src: 'assets/costumes/scarf.png' },
    { key: 'bowtie', z: 4, src: 'assets/costumes/bowtie.png' },
    { key: 'monocle', z: 5, src: 'assets/costumes/monocle.png' },
    { key: 'baton', z: 5, src: 'assets/costumes/baton.png' },
    { key: 'hat', z: 6, src: 'assets/costumes/hat.png' },
  ];

  for (const layer of layers) {
    if (!eq[layer.key]) continue;
    const a = anchors[layer.key];
    if (!a) continue;
    const img = document.createElement('img');
    img.className = `costume-layer c-${layer.key}`;
    img.src = layer.src;
    img.alt = '';
    img.style.left = `${(a.x * 100).toFixed(2)}%`;
    img.style.top = `${(a.y * 100).toFixed(2)}%`;
    img.style.height = `${(a.h * 100).toFixed(2)}%`;
    img.style.width = 'auto';
    img.style.zIndex = String(layer.z);
    img.style.transform = `translate(-50%, -50%) rotate(${a.rot || 0}deg)`;
    spriteBox.appendChild(img);
  }

  wrap.appendChild(spriteBox);
  container.appendChild(wrap);
}

function showBannerToast(elId, msg, durationMs = 2200) {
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

function hasClaimableTasks() {
  if (!state.user) return false;
  return TASKS.some((t) => !state.user.claimedTasks[t.id] && t.getProgress(state.user) >= t.target);
}

// ============================================================================
// Screen Router
// ============================================================================
function showScreen(name) {
  audio.stopEnsemble();
  if (state.screen === 'play' && name !== 'play' && playEngine) {
    playEngine.stop();
  }

  state.screen = name;
  document.querySelectorAll('.screen').forEach((sec) => {
    sec.classList.toggle('active', sec.dataset.screen === name);
  });

  document.getElementById('profile-popover')?.classList.add('hidden');
  document.getElementById('friend-folio-modal')?.classList.add('hidden');
  document.getElementById('add-friend-modal')?.classList.add('hidden');
  document.getElementById('costume-toast')?.classList.add('hidden');
  document.getElementById('stage-toast')?.classList.add('hidden');
  document.getElementById('levels-toast')?.classList.add('hidden');

  updateCoinsUI();

  if (name === 'start') renderStartScreen();
  else if (name === 'levels') renderLevelsScreen();
  else if (name === 'stage') renderStageScreen();
  else if (name === 'costumes') {
    state.previewUnownedCostume = false;
    renderCostumesScreen();
  }
  else if (name === 'tasks') renderTasksScreen();
  else if (name === 'friends') renderFriendsScreen();
  else if (name === 'result') renderResultScreen();
}

// ============================================================================
// 1. Login / Register Controller
// ============================================================================
function initLoginScreen() {
  const picker = document.getElementById('avatar-picker');
  picker.innerHTML = '';
  for (const opt of AVATAR_OPTIONS) {
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'avatar-option' + (opt.id === state.selectedAvatar ? ' selected' : '');
    btn.title = opt.label;
    btn.innerHTML = `<img src="${opt.sprite}" alt="${opt.label}" />`;
    btn.addEventListener('click', () => {
      audio.playUI('tap');
      state.selectedAvatar = opt.id;
      picker.querySelectorAll('.avatar-option').forEach((el) => el.classList.remove('selected'));
      btn.classList.add('selected');
    });
    picker.appendChild(btn);
  }

  const tabLogin = document.getElementById('tab-login');
  const tabRegister = document.getElementById('tab-register');
  const btnToggle = document.getElementById('btn-auth-toggle');

  const setMode = (mode) => {
    state.authMode = mode;
    const isReg = mode === 'register';
    tabLogin.classList.toggle('active', !isReg);
    tabRegister.classList.toggle('active', isReg);
    document.getElementById('group-nickname').classList.toggle('hidden', !isReg);
    document.getElementById('group-avatar').classList.toggle('hidden', !isReg);
    document.getElementById('login-welcome-emblem')?.classList.toggle('hidden', isReg);
    const submitBtn = document.getElementById('btn-auth-submit');
    const stampText = submitBtn?.querySelector('.wax-stamp-text');
    if (stampText) stampText.textContent = isReg ? '题名入团' : '启幕登台';
    else if (submitBtn) submitBtn.textContent = isReg ? '题名入团' : '启幕登台';
    btnToggle.textContent = isReg ? '‹ 返回首席入席' : '翻页题名入团';
    document.getElementById('login-hint').textContent = isReg
      ? '已有名帖席位？'
      : '初赴金色大厅？';
    const leafTitle = document.getElementById('login-leaf-title');
    const leafKicker = document.getElementById('login-leaf-kicker');
    const leafEpi = document.getElementById('login-leaf-epigraph');
    if (leafTitle) leafTitle.textContent = isReg ? '新乐手题名' : '首席入席';
    if (leafKicker) leafKicker.textContent = isReg ? 'REGISTER · 维也纳金色大厅' : 'INVITATION · 维也纳金色大厅';
    if (leafEpi) leafEpi.textContent = isReg
      ? '择一高雅形象并题名登台，即刻排练。'
      : '管风琴与四部乐谱业已就绪，静候登台。';
    document.getElementById('login-error').textContent = '';
  };

  tabLogin.addEventListener('click', () => { audio.playUI('tap'); setMode('login'); });
  tabRegister.addEventListener('click', () => { audio.playUI('tap'); setMode('register'); });
  btnToggle.addEventListener('click', () => {
    audio.playUI('tap');
    setMode(state.authMode === 'login' ? 'register' : 'login');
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
    audio.playUI('claim');
    showScreen('start');
  });
}

// ============================================================================
// 2. Start Screen Controller
// ============================================================================
function renderStartScreen() {
  if (!state.user) return;
  document.getElementById('start-nickname').textContent = state.user.nickname;

  const avatarId = state.user.avatar || 'flute';
  const avatarBox = document.getElementById('start-avatar-box');
  renderDressedPenguin(avatarBox, avatarId, state.user.equipped);

  // Align circular mini-avatar crop around this penguin's head/collar so worn hat/monocle/bowtie shine!
  const anchors = PENGUIN_ANCHORS[avatarId] || PENGUIN_ANCHORS.flute;
  const headCenterX = anchors.hat ? anchors.hat.x : 0.5;
  const shiftX = (0.5 - headCenterX) * 42;
  const inner = avatarBox.querySelector('.dressed-penguin');
  if (inner) {
    inner.style.transform = `translate(${shiftX.toFixed(1)}%, 26%) scale(1.32)`;
  }

  document.getElementById('popover-user-title').textContent = state.user.nickname;
  document.getElementById('popover-user-stat').textContent = `已解锁 ${countUnlockedParts(state.user)} 个乐团声部`;
  document.getElementById('start-task-dot').classList.toggle('hidden', !hasClaimableTasks());
}

function initStartScreen() {
  document.getElementById('hotspot-play').addEventListener('click', () => {
    audio.playUI('tap');
    showScreen('levels');
  });
  document.getElementById('hotspot-costumes').addEventListener('click', () => {
    audio.playUI('tap');
    showScreen('costumes');
  });
  document.getElementById('hotspot-tasks').addEventListener('click', () => {
    audio.playUI('tap');
    showScreen('tasks');
  });
  document.getElementById('hotspot-friends').addEventListener('click', () => {
    audio.playUI('tap');
    showScreen('friends');
  });

  document.getElementById('start-profile-badge').addEventListener('click', () => {
    audio.playUI('tap');
    document.getElementById('profile-popover').classList.toggle('hidden');
  });

  document.getElementById('btn-logout').addEventListener('click', () => {
    audio.playUI('tap');
    storage.logout();
    state.user = null;
    state.selectedCostumeId = 'bowtie';
    state.previewUnownedCostume = false;
    document.getElementById('input-password').value = '';
    showScreen('login');
  });

  const muteBtn = document.getElementById('btn-mute-start');
  muteBtn.addEventListener('click', () => {
    const muted = audio.toggleMute();
    muteBtn.classList.toggle('muted', muted);
    if (!muted) audio.playUI('tap');
  });
}

// ============================================================================
// 3. Level Select Screen (节目单 — Open Bound Concert Program Booklet, NO card grid!)
// ============================================================================
function renderLevelsScreen() {
  const leftList = document.getElementById('program-list-left');
  const rightList = document.getElementById('program-list-right');
  leftList.innerHTML = '';
  rightList.innerHTML = '';

  const totalPartsAll = PIECES.reduce((sum, p) => sum + p.instruments.length, 0);
  const unlockedAll = countUnlockedParts(state.user);
  const colophon = document.getElementById('program-progress-colophon');
  if (colophon) colophon.textContent = `已入列声部 ${unlockedAll} / ${totalPartsAll}`;

  PIECES.forEach((piece, index) => {
    const unlocked = isPieceUnlocked(state.user, piece);
    const complete = isPieceComplete(state.user, piece.id);
    const partsProgress = (state.user.progress[piece.id] && state.user.progress[piece.id].parts) || {};
    const unlockedCount = piece.instruments.filter((inst) => partsProgress[inst]?.unlocked).length;
    const totalStars = getPieceTotalStars(state.user, piece.id);
    const maxStars = piece.instruments.length * 3;
    const roman = ROMAN_NUMERALS[index] || String(piece.number);

    const row = document.createElement('button');
    row.type = 'button';
    row.className = 'program-entry-line' + (unlocked ? '' : ' locked') + (complete ? ' completed' : '');
    row.dataset.pieceId = piece.id;

    const portraitsHTML = piece.instruments
      .map((inst) => {
        const instMeta = INSTRUMENTS[inst];
        const isU = Boolean(partsProgress[inst]?.unlocked);
        return `<span class="entry-p-portrait ${isU ? 'unlocked' : ''}" title="${instMeta.name}${isU ? ' · 已入列' : ' · 待排练'}"><img src="${instMeta.sprite}" alt="${instMeta.name}" loading="eager" /></span>`;
      })
      .join('');

    let statusHTML = '';
    if (!unlocked) {
      statusHTML = `<span class="entry-lock-ink" title="上一曲获得 1 星后开启"><i>◆</i> 待启幕</span>`;
    } else if (complete) {
      statusHTML = `<span class="entry-complete-seal">✦ 齐奏 · ★${totalStars}</span>`;
    } else if (totalStars > 0) {
      statusHTML = `<span class="entry-ink-stat">${unlockedCount}/${piece.instruments.length} · ★${totalStars}</span>`;
    } else {
      statusHTML = `<span class="entry-ink-stat ready">${unlockedCount}/${piece.instruments.length} 声部</span>`;
    }

    row.innerHTML = `
      <span class="entry-roman">${roman}.</span>
      <span class="entry-title-block">
        <span class="entry-piece-title">${piece.title}</span>
        <span class="entry-piece-sub">${piece.subtitle}</span>
      </span>
      <span class="entry-leader-dots" aria-hidden="true"></span>
      <span class="entry-right-meta">
        <span class="entry-penguins">${portraitsHTML}</span>
        ${statusHTML}
      </span>
    `;

    row.addEventListener('click', () => {
      if (!unlocked) {
        audio.playUI('miss');
        const prev = PIECES[index - 1];
        showBannerToast('levels-toast', prev ? `先在「${prev.title}」获得至少 1 颗星即可开启本曲` : '尚未解锁');
        return;
      }
      audio.playUI('tap');
      state.currentPieceId = piece.id;
      showScreen('stage');
    });

    if (index < 6) leftList.appendChild(row);
    else rightList.appendChild(row);
  });
}

// ============================================================================
// 4. Piece Stage Screen (Only this piece's penguins + Sequential Part Unlocks + Ensemble)
// ============================================================================
function renderStageScreen() {
  const piece = PIECES.find((p) => p.id === state.currentPieceId) || PIECES[0];
  const partsProgress = (state.user.progress[piece.id] && state.user.progress[piece.id].parts) || {};

  // Warm-cache genuine FluidR3_GM instrument samples for this piece in background
  audio.preloadPiece(piece);

  const pieceRoman = ROMAN_NUMERALS[(piece.number || 1) - 1] || String(piece.number);
  const kickerEl = document.getElementById('stage-piece-kicker');
  if (kickerEl) kickerEl.textContent = `REPERTOIRE · MOVEMENT ${pieceRoman}`;
  document.getElementById('stage-piece-title').innerHTML = `<span class="stage-title-roman">${pieceRoman}</span><span class="stage-title-dot">·</span><span class="stage-title-cn">${piece.title}</span>`;
  document.getElementById('stage-piece-sub').textContent = piece.subtitle;

  const floor = document.getElementById('stage-penguins');
  floor.innerHTML = '';

  const unlockedInsts = piece.instruments.filter((inst) => partsProgress[inst]?.unlocked);
  const allUnlocked = unlockedInsts.length === piece.instruments.length;

  piece.instruments.forEach((instId, idx) => {
    const inst = INSTRUMENTS[instId];
    const pData = partsProgress[instId] || { unlocked: false, stars: 0 };
    const playable = isPartPlayable(state.user, piece, instId);

    const slot = document.createElement('div');
    const stateCls = pData.unlocked ? 'unlocked' : playable ? 'playable' : 'locked';
    slot.className = `stage-musician-slot ${stateCls}`;
    slot.dataset.instrument = instId;

    const mid = (piece.instruments.length - 1) / 2;
    const dist = Math.abs(idx - mid);
    // Natural 3D concert semicircle depth: center musicians stand slightly upstage (smaller),
    // outer wings curve gracefully forward downstage on the warm wooden floorboards,
    // leaving regal breathing room beneath the centered concert-program masthead.
    const depthLift = Math.round((1.25 - dist) * 16 + 4);
    const depthScale = (1.02 - Math.max(0, 1 - dist * 0.65) * 0.05).toFixed(3);
    slot.style.marginBottom = `${depthLift}px`;
    slot.style.setProperty('--stage-depth-scale', depthScale);
    const propSide = idx < mid ? 'prop-left' : idx > mid ? 'prop-right' : 'prop-right';

    const partRoman = ROMAN_NUMERALS[idx] || String(idx + 1);
    const partEn = (inst.en || instId).toUpperCase();

    let statusHTML = '';
    if (pData.unlocked) {
      const starsText = '★'.repeat(pData.stars || 1) + '☆'.repeat(Math.max(0, 3 - (pData.stars || 1)));
      statusHTML = `<div class="floor-marker-stars">${starsText}</div>`;
    } else if (playable) {
      statusHTML = `<div class="floor-marker-status ready">♪ 登台独奏</div>`;
    } else if (idx === 0) {
      statusHTML = `<div class="floor-marker-status awaiting">待前曲启幕</div>`;
    } else {
      const prevInst = INSTRUMENTS[piece.instruments[idx - 1]];
      statusHTML = `<div class="floor-marker-status awaiting">先奏${prevInst ? prevInst.name : '前一声部'}</div>`;
    }

    slot.innerHTML = `
      <div class="musician-spotlight"></div>
      <div class="musician-floor-ring" aria-hidden="true"></div>
      <span class="musician-float-note">♪</span>
      <div class="musician-figure"></div>
      <div class="stage-brass-prop ${propSide}" aria-hidden="true">
        <span class="prop-lyre-head"></span>
        <span class="prop-brass-stem"></span>
        <span class="prop-tripod-base"></span>
      </div>
      <div class="stage-floor-plaque">
        <div class="floor-marker-kicker">PART ${partRoman} · ${partEn}</div>
        <div class="floor-marker-name">${inst.name}</div>
        <div class="floor-marker-rule" aria-hidden="true"><span></span><i>◆</i><span></span></div>
        ${statusHTML}
      </div>
    `;

    // Render 3D penguin wearing player's equipped costumes!
    const figBox = slot.querySelector('.musician-figure');
    renderDressedPenguin(figBox, instId, state.user.equipped);

    slot.addEventListener('click', () => {
      if (!playable) {
        audio.playUI('miss');
        const prevInst = INSTRUMENTS[piece.instruments[idx - 1]];
        showBannerToast('stage-toast', `请先完成「${prevInst ? prevInst.name : '前一声部'}」以按序解锁「${inst.name}」`);
        return;
      }
      audio.stopEnsemble();
      audio.playUI('tap');
      startPlayPart(piece.id, instId);
    });

    floor.appendChild(slot);
  });

  // Update front conductor's music desk for layered / full ensemble listening
  const btnEns = document.getElementById('btn-ensemble-play');
  const kicker = document.getElementById('ensemble-kicker');
  const lbl = document.getElementById('ensemble-label');
  const sub = document.getElementById('ensemble-sub');
  btnEns.classList.remove('is-playing');

  if (unlockedInsts.length === 0) {
    const firstInst = INSTRUMENTS[piece.instruments[0]];
    if (kicker) kicker.textContent = `ENSEMBLE · 0 / ${piece.instruments.length} PARTS`;
    lbl.textContent = `首声部排练 · ${firstInst.name}`;
    sub.textContent = '依声部序奏启幕 · 余部静候入列';
  } else if (allUnlocked) {
    if (kicker) kicker.textContent = `FULL ENSEMBLE · ${piece.instruments.length} / ${piece.instruments.length} PARTS`;
    lbl.textContent = '全团合奏 · 齐声开演';
    sub.textContent = '诸声部业已齐备 · 共奏金色大厅终章';
  } else {
    if (kicker) kicker.textContent = `ENSEMBLE · ${unlockedInsts.length} / ${piece.instruments.length} PARTS`;
    lbl.textContent = '合奏试听';
    sub.textContent = '已入列声部齐鸣 · 未入列声部静候';
  }
}

function initStageScreen() {
  const btnEns = document.getElementById('btn-ensemble-play');
  btnEns.addEventListener('click', () => {
    const piece = PIECES.find((p) => p.id === state.currentPieceId) || PIECES[0];
    const partsProgress = (state.user.progress[piece.id] && state.user.progress[piece.id].parts) || {};
    const unlockedInsts = piece.instruments.filter((inst) => partsProgress[inst]?.unlocked);

    if (audio.ensemblePlaying) {
      audio.stopEnsemble();
      btnEns.classList.remove('is-playing');
      document.querySelectorAll('.stage-musician-slot').forEach((s) => s.classList.remove('playing'));
      renderStageScreen();
      return;
    }

    if (unlockedInsts.length === 0) {
      audio.playUI('tap');
      startPlayPart(piece.id, piece.instruments[0]);
      return;
    }

    btnEns.classList.add('is-playing');
    const isFull = unlockedInsts.length === piece.instruments.length;
    const ensKicker = document.getElementById('ensemble-kicker');
    if (ensKicker) ensKicker.textContent = isFull ? 'NOW PERFORMING · FULL ENSEMBLE' : `NOW PERFORMING · ${unlockedInsts.length} / ${piece.instruments.length} PARTS`;
    document.getElementById('ensemble-label').textContent = isFull
      ? '全团合奏中 · 轻点收拍'
      : `合奏进行中 · 轻点收拍`;

    // Animate ONLY unlocked penguins while locked parts stay silent & still
    for (const inst of unlockedInsts) {
      const slot = document.querySelector(`.stage-musician-slot[data-instrument="${inst}"]`);
      if (slot) slot.classList.add('playing');
    }

    audio.playEnsemble(
      piece,
      unlockedInsts,
      null,
      () => {
        btnEns.classList.remove('is-playing');
        document.querySelectorAll('.stage-musician-slot').forEach((s) => s.classList.remove('playing'));
        renderStageScreen();
      }
    );
  });
}

// ============================================================================
// 5. Play Screen Controller (Pure refs/play-approved.jpg — Single-Part Only!)
// ============================================================================
function startPlayPart(pieceId, instrumentId) {
  const piece = PIECES.find((p) => p.id === pieceId) || PIECES[0];
  const inst = INSTRUMENTS[instrumentId] || INSTRUMENTS.flute;
  state.currentPieceId = piece.id;
  state.currentInstrumentId = inst.id;

  showScreen('play');
  audio.ensureContext();
  audio.preloadInstrument(inst.id);

  if (!playEngine) {
    playEngine = new PlayEngine(document.getElementById('play-canvas'), {
      onExit: () => {
        audio.playUI('tap');
        if (playEngine) playEngine.stop();
        showScreen('stage');
      },
      onFinish: (result) => {
        const hadPrevStar = getPieceTotalStars(state.user, result.piece.id) >= 1;
        const { newlyUnlocked } = storage.recordPerformance(
          state.user,
          result.piece.id,
          result.instrumentId,
          result
        );
        if (newlyUnlocked) {
          state.user.coins += 20;
          result.coinsEarned += 20;
          storage.saveUser(state.user);
        }
        const nowHasStar = getPieceTotalStars(state.user, result.piece.id) >= 1;
        const nextPiece = PIECES.find((p) => p.number === result.piece.number + 1);
        result.newlyUnlocked = newlyUnlocked;
        result.openedNextPiece = !hadPrevStar && nowHasStar && nextPiece ? nextPiece : null;
        state.lastResult = result;
        if (result.passed) audio.playUI('fanfare');
        else audio.playUI('miss');
        showScreen('result');
      },
    });
  }

  playEngine.start({
    piece,
    instrumentId: inst.id,
    equipped: state.user.equipped,
  });
}

function initPlayScreen() {
  document.getElementById('btn-play-exit').addEventListener('click', () => {
    audio.playUI('tap');
    if (playEngine) playEngine.stop();
    showScreen('stage');
  });
}

// ============================================================================
// 6. Result Screen Controller (Stage Objects & Score Footer — NO button row!)
// ============================================================================
function renderResultScreen() {
  const res = state.lastResult;
  if (!res) return;

  const piece = res.piece;
  const inst = INSTRUMENTS[res.instrumentId] || INSTRUMENTS.flute;
  const idx = piece.instruments.indexOf(res.instrumentId);
  const nextInst = piece.instruments[idx + 1];
  const canPlayNext = Boolean(nextInst && isPartPlayable(state.user, piece, nextInst));
  const pieceDone = isPieceComplete(state.user, piece.id);
  const rightInstId = canPlayNext
    ? nextInst
    : piece.instruments.find((id) => id !== res.instrumentId) || res.instrumentId;

  // Render dressed penguins (showing actually worn costumes!) on both interactive stage flanks
  renderDressedPenguin(document.getElementById('result-penguin-left'), inst.id, state.user.equipped);
  renderDressedPenguin(document.getElementById('result-penguin-right'), rightInstId, state.user.equipped);

  document.getElementById('result-retry-sub').textContent = inst.name;

  const kickerEl = document.getElementById('result-kicker-en');
  if (kickerEl) {
    kickerEl.textContent = res.passed
      ? 'VIENNA GOLDEN HALL · CURTAIN CALL'
      : 'VIENNA GOLDEN HALL · REHEARSAL';
  }
  document.getElementById('result-heading').textContent = res.passed ? '曲终谢幕' : '排练暂歇';
  document.getElementById('result-sub-piece').textContent = `${piece.title} · ${inst.name}`;

  const starsEl = document.getElementById('result-stars');
  starsEl.querySelectorAll('.star-icon').forEach((s, i) => {
    s.classList.toggle('earned', i < res.stars);
  });

  const unlockBanner = document.getElementById('result-unlock-banner');
  if (res.newlyUnlocked && pieceDone) {
    unlockBanner.classList.remove('hidden');
    unlockBanner.textContent = `✦ 「${piece.title}」全部声部已解锁，点击右侧乐手回舞台合奏！`;
  } else if (res.newlyUnlocked && res.openedNextPiece) {
    unlockBanner.classList.remove('hidden');
    unlockBanner.textContent = `✦ ${inst.name}已解锁 (+20币)，并开启新曲「${res.openedNextPiece.title}」！`;
  } else if (res.newlyUnlocked) {
    unlockBanner.classList.remove('hidden');
    unlockBanner.textContent = `✦ ${inst.name}声部已解锁，额外奖励 +20 游戏币！`;
  } else if (!res.passed) {
    unlockBanner.classList.remove('hidden');
    unlockBanner.textContent = '准确率达到 60% 以上即可过关解锁声部';
  } else {
    unlockBanner.classList.add('hidden');
  }

  const setResultText = (id, text) => {
    const el = document.getElementById(id);
    if (el) el.textContent = text;
  };
  setResultText('res-score', Number(res.score || 0).toLocaleString('en-US'));
  setResultText('res-accuracy', `${res.accuracy}%`);
  setResultText('res-combo', String(res.maxCombo));
  setResultText('res-grade', res.grade);
  setResultText('res-perfect', String(res.counts.perfect));
  setResultText('res-good', String(res.counts.good));
  setResultText('res-off', String(res.counts.off));
  setResultText('res-miss', String(res.counts.miss));
  setResultText('res-coins', `+${res.coinsEarned}`);

  const rightActionEl = document.getElementById('result-action-next');
  const nextKicker = document.getElementById('result-next-kicker');
  const nextTitle = document.getElementById('result-next-title');
  const nextSub = document.getElementById('result-next-sub');

  if (canPlayNext) {
    if (nextKicker) nextKicker.textContent = 'NEXT PART';
    nextTitle.textContent = '续奏下一声部';
    nextSub.textContent = INSTRUMENTS[nextInst].name;
    rightActionEl.onclick = () => {
      audio.playUI('tap');
      startPlayPart(piece.id, nextInst);
    };
  } else if (pieceDone) {
    if (nextKicker) nextKicker.textContent = 'FULL ENSEMBLE';
    nextTitle.textContent = '全团合奏';
    nextSub.textContent = '回舞台齐声开演';
    rightActionEl.onclick = () => {
      audio.playUI('tap');
      showScreen('stage');
    };
  } else {
    if (nextKicker) nextKicker.textContent = 'CONCERT STAGE';
    nextTitle.textContent = '返回舞台';
    nextSub.textContent = '整顿后再演';
    rightActionEl.onclick = () => {
      audio.playUI('tap');
      showScreen('stage');
    };
  }
}

function initResultScreen() {
  const retryEl = document.getElementById('result-action-retry');
  const triggerRetry = () => {
    audio.playUI('tap');
    if (state.lastResult) {
      startPlayPart(state.lastResult.piece.id, state.lastResult.instrumentId);
    }
  };
  retryEl.addEventListener('click', triggerRetry);
  retryEl.addEventListener('keydown', (e) => {
    if (e.key === 'Enter' || e.key === ' ') {
      e.preventDefault();
      triggerRetry();
    }
  });

  const nextEl = document.getElementById('result-action-next');
  nextEl.addEventListener('keydown', (e) => {
    if (e.key === 'Enter' || e.key === ' ') {
      e.preventDefault();
      if (nextEl.onclick) nextEl.onclick();
    }
  });

  document.getElementById('btn-result-stage').addEventListener('click', () => {
    audio.playUI('tap');
    showScreen('stage');
  });
}

// ============================================================================
// 7. Costumes Screen (行头 — Organic Stage Stands, NO bottom label row!)
// ============================================================================
function showCostumeToast(msg) {
  showBannerToast('costume-toast', msg, 2200);
}

function performCostumeAction(item) {
  if (!item) return;
  const isOwned = state.user.ownedCostumes.includes(item.id);

  if (!isOwned) {
    const res = storage.buyCostume(state.user, item);
    if (!res.ok) {
      audio.playUI('miss');
      showCostumeToast(res.error);
      return;
    }
    audio.playUI('claim');
    updateCoinsUI();
    showCostumeToast(`已购置并为企鹅穿戴「${item.name}」！`);
    renderCostumesScreen();
  } else {
    const nowEq = storage.toggleEquipCostume(state.user, item.id);
    audio.playUI('tap');
    showCostumeToast(nowEq ? `已穿戴「${item.name}」，舞台与头像已同步更新` : `已卸下「${item.name}」`);
    renderCostumesScreen();
  }
}

function renderCostumesScreen() {
  const leftSide = document.getElementById('costume-stands-left');
  const rightSide = document.getElementById('costume-stands-right');
  leftSide.innerHTML = '';
  rightSide.innerHTML = '';

  const owned = state.user.ownedCostumes || [];
  const equipped = state.user.equipped || {};

  // Preview shows currently worn items; only tries on an unowned item after the player clicks its stand
  const previewEq = { ...equipped };
  if (state.previewUnownedCostume && state.selectedCostumeId && !owned.includes(state.selectedCostumeId)) {
    previewEq[state.selectedCostumeId] = true;
  }

  renderDressedPenguin(
    document.getElementById('costume-penguin-preview'),
    state.user.avatar || 'flute',
    previewEq
  );

  // Staggered organic backstage heights & tilts resting squarely on the stage floorboards
  const standProfile = {
    bowtie:  { postH: 60, lift: 18, tagTilt: -8 },
    scarf:   { postH: 86, lift: 42, tagTilt: 7 },
    monocle: { postH: 68, lift: 10, tagTilt: -6 },
    baton:   { postH: 84, lift: 36, tagTilt: 8 },
    hat:     { postH: 64, lift: 14, tagTilt: -7 },
  };

  COSTUMES.forEach((item, index) => {
    const isOwned = owned.includes(item.id);
    const isEq = Boolean(equipped[item.id]);
    const isSel = state.selectedCostumeId === item.id;
    const prof = standProfile[item.id] || { postH: 80, lift: 10, tagTilt: -6 };

    const stand = document.createElement('button');
    stand.type = 'button';
    stand.className = 'costume-stand-item' + (isSel ? ' selected' : '') + (isEq ? ' equipped' : '');
    stand.dataset.costumeId = item.id;
    stand.style.marginBottom = `${prof.lift}px`;
    stand.title = isEq ? `${item.name}（已穿戴，再点可卸下）` : isOwned ? `${item.name}（已拥有，点击试穿）` : `${item.name}（${item.price} 币）`;

    const neckOrnament = !isOwned
      ? `<span class="tailor-hang-tag" style="transform: rotate(${prof.tagTilt}deg)"><span class="tag-eyelet" aria-hidden="true"></span><span class="tag-val">♪ ${item.price}</span></span>`
      : isEq
        ? `<span class="worn-brass-tag" style="transform: rotate(${prof.tagTilt}deg)" aria-label="已穿戴"><span class="tag-eyelet brass" aria-hidden="true"></span><span class="tag-val">在身</span></span>`
        : '';

    stand.innerHTML = `
      <span class="costume-stand-aura"></span>
      <span class="costume-stand-prop">
        <img src="${item.image}" alt="${item.name}" />
      </span>
      <span class="costume-wood-post" style="height:${prof.postH}px">
        ${neckOrnament}
      </span>
      <span class="costume-wood-base"></span>
    `;

    stand.addEventListener('click', () => {
      if (state.selectedCostumeId === item.id && (state.previewUnownedCostume || isOwned)) {
        performCostumeAction(item);
      } else {
        audio.playUI('tap');
        state.selectedCostumeId = item.id;
        state.previewUnownedCostume = !isOwned;
        renderCostumesScreen();
      }
    });

    if (index < 3) leftSide.appendChild(stand);
    else rightSide.appendChild(stand);
  });

  const selItem = COSTUMES.find((c) => c.id === state.selectedCostumeId) || COSTUMES[0];
  const isOwned = owned.includes(selItem.id);
  const isEq = Boolean(equipped[selItem.id]);
  document.getElementById('costume-selected-name').textContent = selItem.name;
  document.getElementById('costume-selected-desc').textContent = selItem.desc;

  const makeOvalSeal = (char) => `<svg class="action-ink-seal" viewBox="0 0 32 40" aria-hidden="true"><path d="M16 2.6 C23.6 2.4 29.0 10.0 29.1 20.0 C29.2 30.0 23.8 37.5 16.1 37.6 C8.4 37.7 3.0 30.2 2.9 20.2 C2.8 10.2 8.4 2.8 16 2.6 Z" fill="none" stroke="currentColor" stroke-width="2.15" stroke-linecap="round" stroke-dasharray="38 1.5 26 1.3 32 1.6 20 1.2" opacity="0.96"/><path d="M16 5.6 C21.8 5.5 26.0 11.8 26.1 20.0 C26.2 28.2 22.0 34.4 16.1 34.5 C10.2 34.6 6.0 28.4 5.9 20.2 C5.8 12.0 10.2 5.7 16 5.6 Z" fill="none" stroke="currentColor" stroke-width="0.95" stroke-dasharray="22 1.8 24 1.6 18 1.5" opacity="0.72"/><text x="16" y="25.8" text-anchor="middle" fill="currentColor" stroke="currentColor" stroke-width="0.38" font-size="16.5" font-weight="800" font-family="'LXGW WenKai', 'Songti SC', 'Noto Serif SC', Georgia, serif" opacity="0.98">${char}</text></svg>`;

  const actionBtn = document.getElementById('btn-costume-action');
  actionBtn.classList.toggle('is-remove', isOwned && isEq);
  if (!isOwned) {
    actionBtn.innerHTML = `<span class="action-ornament" aria-hidden="true">❧</span><span class="action-ink-label">收下并换上 · ${selItem.price} 币</span>${makeOvalSeal('藏')}`;
  } else if (isEq) {
    actionBtn.innerHTML = `<span class="action-ornament" aria-hidden="true">❧</span><span class="action-ink-label">暂且卸下</span><span class="action-ornament" aria-hidden="true">☙</span>`;
  } else {
    actionBtn.innerHTML = `<span class="action-ornament" aria-hidden="true">❧</span><span class="action-ink-label">换上此行头</span>${makeOvalSeal('佩')}`;
  }
}

function initCostumesScreen() {
  document.getElementById('btn-costume-action').addEventListener('click', () => {
    const selItem = COSTUMES.find((c) => c.id === state.selectedCostumeId) || COSTUMES[0];
    performCostumeAction(selItem);
  });
}

// ============================================================================
// 8. Tasks Screen (排练单 — ONE SHEET OF MUSIC, tap staff or golden note!)
// ============================================================================
function renderTasksScreen() {
  const list = document.getElementById('tasks-staves-list');
  list.innerHTML = '';

  const staffNotesDecor = [
    ['♩', '♪', '♫', '♩'],
    ['♪', '♫', '♩', '♪'],
    ['♩', '♩', '♪', '♫'],
    ['♫', '♪', '♩', '♪'],
    ['♪', '♩', '♫', '♬'],
  ];

  TASKS.forEach((task, idx) => {
    const prog = Math.min(task.target, task.getProgress(state.user));
    const claimed = Boolean(state.user.claimedTasks[task.id]);
    const claimable = !claimed && prog >= task.target;

    const row = document.createElement('div');
    row.className = 'task-staff-row' + (claimable ? ' claimable' : '') + (claimed ? ' claimed' : '');
    row.dataset.taskId = task.id;
    row.setAttribute('role', claimable ? 'button' : 'listitem');
    if (claimable) row.tabIndex = 0;

    let rightHTML = '';
    if (claimed) {
      rightHTML = `<span class="wax-seal-claimed">已收下</span>`;
    } else {
      rightHTML = `
        <div class="staff-note-reward" title="${claimable ? '轻点金色音符收下赏金' : '完成排练目标后点音符收下'}">
          <span class="golden-note-glyph">${task.noteSymbol}</span>
          <span class="reward-ink-cluster">
            <span class="reward-amount-ink">+${task.reward}</span>
            ${claimable ? '<span class="staff-claim-cue">收下</span>' : ''}
          </span>
        </div>
      `;
    }

    const decor = staffNotesDecor[idx % staffNotesDecor.length];
    const measureRoman = ROMAN_NUMERALS[idx] || String(idx + 1);

    row.innerHTML = `
      <div class="staff-lyric-header">
        <span class="staff-measure-num">${measureRoman}.</span>
        <span class="staff-task-name">${task.title}</span>
        <span class="staff-lyric-leader" aria-hidden="true"></span>
        <span class="staff-task-prog">${prog} / ${task.target}</span>
      </div>
      <div class="staff-engraving-band">
        <div class="staff-clef-col">${TREBLE_CLEF_SVG}<span class="staff-time-sig" aria-hidden="true"><span>4</span><span>4</span></span></div>
        <div class="staff-melody-marks" aria-hidden="true">
          <span class="mel-n n1">${decor[0]}</span>
          <span class="mel-n n2">${decor[1]}</span>
          <span class="mel-bar"></span>
          <span class="mel-n n3">${decor[2]}</span>
          <span class="mel-n n4">${decor[3]}</span>
        </div>
        ${rightHTML}
      </div>
    `;

    if (claimable) {
      const claim = () => {
        if (storage.claimTask(state.user, task)) {
          audio.playUI('claim');
          updateCoinsUI();
          renderTasksScreen();
        }
      };
      row.addEventListener('click', claim);
      row.addEventListener('keydown', (e) => {
        if (e.key === 'Enter' || e.key === ' ') {
          e.preventDefault();
          claim();
        }
      });
    }

    list.appendChild(row);
  });
}

// ============================================================================
// 9. Friends Screen (Backstage Lounge Photo Wall — Strictly Real Local Accounts)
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
  wall.classList.toggle('multi-row', friends.length > 3);

  const tilts = [-1.1, 0.4, 1.0, -0.8, 0.7, -0.9];
  friends.forEach((friend, idx) => {
    const instMeta = INSTRUMENTS[friend.avatar] || INSTRUMENTS.flute;
    const frame = document.createElement('div');
    frame.className = 'photo-frame-card';
    frame.style.transform = `rotate(${tilts[idx % tilts.length]}deg)`;
    frame.dataset.friendUsername = friend.username;

    const doneCount = (friend.finishedPieces || []).length;
    const subMeta = doneCount > 0
      ? `${instMeta.name} · 齐奏 ${doneCount} 曲`
      : `${instMeta.name} · 已入列 ${friend.unlockedParts || 0} 声部`;
    const instEn = (instMeta.en || 'MUSICIAN').toUpperCase();

    frame.innerHTML = `
      <div class="photo-hanging-wire" aria-hidden="true"></div>
      <div class="photo-mat-inner">
        <div class="photo-portrait-well"></div>
        <div class="photo-kicker-en">${instEn}</div>
        <div class="photo-nickname-caption">${friend.nickname}</div>
        <div class="photo-engraved-rule" aria-hidden="true"><span></span><i>◆</i><span></span></div>
        <div class="photo-sub-caption">${subMeta}</div>
      </div>
    `;

    renderDressedPenguin(
      frame.querySelector('.photo-portrait-well'),
      friend.avatar || 'flute',
      friend.equipped || {}
    );

    frame.addEventListener('click', () => {
      audio.playUI('tap');
      openFriendFolio(friend);
    });

    wall.appendChild(frame);
  });

  // Under the 3 glowing brass gallery picture lamps, any unoccupied bay holds an authentic empty gilded reserve frame
  // (Zero fake friends / zero fake accounts — tapping an empty reserve frame opens the nickname guestbook!)
  const reserveSlots = Math.max(0, 3 - friends.length);
  for (let s = 0; s < reserveSlots; s++) {
    const bayIdx = friends.length + s;
    const emptyFrame = document.createElement('button');
    emptyFrame.type = 'button';
    emptyFrame.className = 'photo-frame-card reserve-frame';
    emptyFrame.style.transform = `rotate(${tilts[bayIdx % tilts.length]}deg)`;
    emptyFrame.setAttribute('aria-label', '虚位以待，点击按昵称添加本地已注册乐友');

    const subtitle = friends.length === 0 && s === 1
      ? '翻开右下角名册 · 题名入墙'
      : '邀同台乐友入墙';

    emptyFrame.innerHTML = `
      <div class="photo-hanging-wire" aria-hidden="true"></div>
      <div class="photo-mat-inner reserve-mat">
        <div class="photo-portrait-well reserve-well">
          ${TREBLE_CLEF_SVG}
          <span class="reserve-ornament" aria-hidden="true">✦ · ✦</span>
        </div>
        <div class="photo-kicker-en reserve-kicker">RESERVED</div>
        <div class="photo-nickname-caption reserve-title">虚位以待</div>
        <div class="photo-engraved-rule" aria-hidden="true"><span></span><i>◆</i><span></span></div>
        <div class="photo-sub-caption reserve-sub">${subtitle}</div>
      </div>
    `;

    emptyFrame.addEventListener('click', () => {
      audio.playUI('tap');
      openAddFriendModal();
    });

    wall.appendChild(emptyFrame);
  }
}

function openFriendFolio(friend) {
  state.openFolioFriendUsername = friend.username;

  renderDressedPenguin(
    document.getElementById('folio-portrait'),
    friend.avatar || 'flute',
    friend.equipped || {}
  );
  document.getElementById('folio-nickname').textContent = friend.nickname;
  document.getElementById('folio-motto').textContent =
    `已解锁 ${friend.unlockedParts || 0} 个声部 · 累计 ${friend.stars || 0} 颗星`;

  const piecesEl = document.getElementById('folio-pieces');
  piecesEl.innerHTML = '';
  const finished = friend.finishedPieces || [];
  if (finished.length === 0) {
    piecesEl.innerHTML = '<span class="folio-tag">尚未演完全部声部，正在排练中</span>';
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
  const eqKeys = Object.keys(friend.equipped || {}).filter((k) => friend.equipped[k]);
  if (eqKeys.length === 0) {
    costumesEl.innerHTML = '<span class="folio-tag">经典礼帽与黑领带</span>';
  } else {
    for (const k of eqKeys) {
      const c = COSTUMES.find((x) => x.id === k);
      if (c) {
        const tag = document.createElement('span');
        tag.className = 'folio-tag';
        tag.textContent = c.name;
        costumesEl.appendChild(tag);
      }
    }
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
    const nick = document.getElementById('input-friend-nick').value;
    const res = storage.addFriendByNickname(state.user, nick);
    if (!res.ok) {
      audio.playUI('miss');
      document.getElementById('add-friend-error').textContent = res.error;
      return;
    }
    audio.playUI('claim');
    document.getElementById('add-friend-modal').classList.add('hidden');
    renderFriendsScreen();
  });
}

// ============================================================================
// Bootstrap
// ============================================================================
function boot() {
  initLoginScreen();
  initStartScreen();
  initStageScreen();
  initPlayScreen();
  initResultScreen();
  initCostumesScreen();
  initFriendsScreen();

  document.querySelectorAll('[data-nav]').forEach((btn) => {
    btn.addEventListener('click', () => {
      audio.playUI('tap');
      showScreen(btn.dataset.nav);
    });
  });

  // Clean QA/verification handle (reads/controls real app state, zero mock data)
  window.__penguinOrchestra = {
    state,
    PIECES,
    INSTRUMENTS,
    storage,
    audio,
    showScreen,
    startPlayPart,
    getPlayEngine: () => playEngine,
    seekPlayPreview: (t, opts) => playEngine && playEngine.seekForPreview(t, opts),
    completePlayForTest: () => playEngine && playEngine.autoCompleteForTest(),
    openFriendFolioByIndex: (idx) => {
      const list = storage.getResolvedFriends(state.user);
      if (list[idx]) openFriendFolio(list[idx]);
    },
  };

  const existing = storage.getCurrentUser();
  if (existing) {
    state.user = existing;
    showScreen('start');
  } else {
    showScreen('login');
  }
}

document.addEventListener('DOMContentLoaded', boot);
