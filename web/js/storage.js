// ============================================================================
// penguin orchestra — LocalStorage Account & Progress Persistence
// Strictly real local accounts — ZERO mock friends or synthetic profiles
// ============================================================================

import {
  HIT_EFFECTS,
  PERFORMANCE_THEMES,
  PIECES,
  STAGE_AURAS,
  CONDUCTOR_SKINS,
  BACK_ORNAMENTS,
  STAGE_PODIUMS,
  DEFAULT_SETTINGS,
  getHitFxById,
  getThemeById,
  getAuraById,
  getTourById,
} from './data.js';
import { buildFriendCardCode, decodeShareCode, sanitizeRemoteCard } from './share-code.js';

const ACCOUNTS_KEY = 'penguin_orchestra_accounts_v2';
const LEGACY_ACCOUNTS_KEY = 'penguin_orchestra_accounts_v1';
const SESSION_KEY = 'penguin_orchestra_session_v1';

function hasOwn(obj, key) {
  return Boolean(obj && typeof obj === 'object' && Object.hasOwn(obj, key));
}

function clamp(v, min, max, fallback) {
  const n = Number(v);
  if (!Number.isFinite(n)) return fallback;
  return Math.max(min, Math.min(max, n));
}

function sanitizeSettings(raw) {
  const src = raw && typeof raw === 'object' ? raw : {};
  return {
    audioOffsetMs: Math.round(clamp(src.audioOffsetMs, -120, 120, DEFAULT_SETTINGS.audioOffsetMs)),
    scrollSpeed: Math.round(clamp(src.scrollSpeed, 0.75, 1.6, DEFAULT_SETTINGS.scrollSpeed) * 20) / 20,
    volume: Math.round(clamp(src.volume, 0, 1, DEFAULT_SETTINGS.volume) * 100) / 100,
    muted: Boolean(src.muted ?? DEFAULT_SETTINGS.muted),
  };
}

function ensureProgressSchema(progress) {
  const safe = progress && typeof progress === 'object' ? progress : {};
  for (const piece of PIECES) {
    if (!hasOwn(safe, piece.id) || !safe[piece.id] || typeof safe[piece.id] !== 'object') {
      safe[piece.id] = { parts: {} };
    }
    if (!safe[piece.id].parts || typeof safe[piece.id].parts !== 'object') {
      safe[piece.id].parts = {};
    }
    for (const inst of piece.instruments) {
      if (!hasOwn(safe[piece.id].parts, inst) || !safe[piece.id].parts[inst]) {
        safe[piece.id].parts[inst] = { unlocked: false, stars: 0, bestScore: 0, bestAccuracy: 0 };
      }
    }
  }
  return safe;
}

function createFreshProfile(username, password, nickname, avatar = 'flute') {
  return {
    username,
    password,
    nickname: nickname || username,
    avatar,
    coins: 80,
    ownedHitFx: ['fx_prism'],
    equippedHitFx: 'fx_prism',
    ownedThemes: ['theme_classic'],
    equippedTheme: 'theme_classic',
    ownedAuras: ['aura_none'],
    equippedAura: 'aura_none',
    ownedSkins: ['skin_classic'],
    equippedSkin: 'skin_classic',
    ownedBacks: ['back_none'],
    equippedBack: 'back_none',
    ownedPodiums: ['podium_star'],
    equippedPodium: 'podium_star',
    hasCustomizedStage: false,
    playsPassed: 0,
    bestCombo: 0,
    fullComboClears: 0,
    allPerfectClears: 0,
    accentHitsTotal: 0,
    duetClears: 0,
    partMasterCleared: {},
    tourRecords: {},
    remoteFriends: [],
    claimedTasks: {},
    settings: { ...DEFAULT_SETTINGS },
    progress: ensureProgressSchema({}),
    friendUsernames: [],
    createdAt: Date.now(),
  };
}

// Reads can fall back to an empty list. Writes must distinguish an empty
// installation from an unreadable save so auto-creating a guest never erases it.
let canSave = true;

function loadAccounts(onError = {}) {
  try {
    const raw = localStorage.getItem(ACCOUNTS_KEY);
    if (raw === null) {
      const legacy = localStorage.getItem(LEGACY_ACCOUNTS_KEY);
      if (legacy !== null) {
        const parsed = JSON.parse(legacy);
        if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) return onError;
        for (const key of Object.keys(parsed)) {
          const acc = parsed[key];
          if (!acc || typeof acc !== 'object') continue;
          acc.progress = ensureProgressSchema(acc.progress);
          const validFriends = [];
          if (Array.isArray(acc.friendUsernames)) {
            for (const u of acc.friendUsernames) {
              if (hasOwn(parsed, u) && u !== acc.username && !validFriends.includes(u)) {
                validFriends.push(u);
              }
            }
          }
          acc.friendUsernames = validFriends;
          delete acc.friends;
        }
        saveAccounts(parsed);
        return parsed;
      }
      return {};
    }
    const parsed = JSON.parse(raw);
    return parsed && typeof parsed === 'object' && !Array.isArray(parsed) ? parsed : onError;
  } catch {
    return onError;
  }
}

function saveAccounts(accounts) {
  try {
    localStorage.setItem(ACCOUNTS_KEY, JSON.stringify(accounts));
    canSave = true;
    return true;
  } catch {
    canSave = false;
    return false;
  }
}

function normalizeItem(user, key, catalog) {
  const owned = 'owned' + key + 's';
  const equipped = 'equipped' + key;
  const ids = Array.isArray(user[owned]) ? user[owned] : [];
  user[owned] = catalog.filter((item, i) => i === 0 || ids.includes(item.id)).map(item => item.id);
  if (!user[owned].includes(user[equipped])) user[equipped] = catalog[0].id;
}

function equipItem(user, key, id) {
  if (!user?.['owned' + key + 's']?.includes(id)) return false;
  user['equipped' + key] = id;
  user.hasCustomizedStage = true;
  storage.saveUser(user);
  return true;
}

function buyItem(user, key, catalog, selection) {
  const item = catalog.find(entry => entry.id === (selection?.id ?? selection));
  if (!user || !item) return { ok: false, error: '无效物品' };
  normalizeItem(user, key, catalog);
  const owned = user['owned' + key + 's'];
  const alreadyOwned = owned.includes(item.id);
  if (!alreadyOwned) {
    if ((user.coins || 0) < item.price) return { ok: false, error: '游戏币不足' };
    user.coins -= item.price;
    owned.push(item.id);
  }
  equipItem(user, key, item.id);
  return { ok: true, alreadyOwned };
}

function normalizeUser(user, accounts) {
  if (!user || typeof user !== 'object') return null;
  user.progress = ensureProgressSchema(user.progress);
  if (user.hasEquippedCostume) {
    user.hasCustomizedStage = true;
  }
  delete user.ownedCostumes;
  delete user.equipped;
  delete user.hasEquippedCostume;
  user.hasCustomizedStage = Boolean(user.hasCustomizedStage);
  if (!user.partMasterCleared || typeof user.partMasterCleared !== 'object' || Array.isArray(user.partMasterCleared)) {
    user.partMasterCleared = {};
  }
  normalizeItem(user, 'Skin', CONDUCTOR_SKINS);
  normalizeItem(user, 'Back', BACK_ORNAMENTS);
  normalizeItem(user, 'Podium', STAGE_PODIUMS);
  const validFx = new Set(HIT_EFFECTS.map((f) => f.id));
  user.ownedHitFx = ['fx_prism', ...(Array.isArray(user.ownedHitFx) ? user.ownedHitFx : []).filter((id) => validFx.has(id))];
  user.ownedHitFx = [...new Set(user.ownedHitFx)];
  if (!user.equippedHitFx || !user.ownedHitFx.includes(user.equippedHitFx)) {
    user.equippedHitFx = 'fx_prism';
  }
  const validThemes = new Set(PERFORMANCE_THEMES.map((t) => t.id));
  user.ownedThemes = ['theme_classic', ...(Array.isArray(user.ownedThemes) ? user.ownedThemes : []).filter((id) => validThemes.has(id))];
  user.ownedThemes = [...new Set(user.ownedThemes)];
  if (!user.equippedTheme || !user.ownedThemes.includes(user.equippedTheme)) {
    user.equippedTheme = 'theme_classic';
  }
  const validAuras = new Set(STAGE_AURAS.map((a) => a.id));
  user.ownedAuras = ['aura_none', ...(Array.isArray(user.ownedAuras) ? user.ownedAuras : []).filter((id) => validAuras.has(id))];
  user.ownedAuras = [...new Set(user.ownedAuras)];
  if (!user.equippedAura || !user.ownedAuras.includes(user.equippedAura)) {
    user.equippedAura = 'aura_none';
  }
  if (!Number.isFinite(Number(user.playsPassed))) user.playsPassed = 0;
  if (!Number.isFinite(Number(user.fullComboClears))) user.fullComboClears = 0;
  if (!Number.isFinite(Number(user.allPerfectClears))) user.allPerfectClears = 0;
  if (!Number.isFinite(Number(user.accentHitsTotal))) user.accentHitsTotal = 0;
  if (!Number.isFinite(Number(user.duetClears))) user.duetClears = 0;
  if (!user.tourRecords || typeof user.tourRecords !== 'object' || Array.isArray(user.tourRecords)) {
    user.tourRecords = {};
  }
  user.remoteFriends = Array.isArray(user.remoteFriends)
    ? user.remoteFriends.map(sanitizeRemoteCard).filter(Boolean)
    : [];
  user.settings = sanitizeSettings(user.settings);
  if (!user.claimedTasks || typeof user.claimedTasks !== 'object') user.claimedTasks = {};
  if (!Array.isArray(user.friendUsernames)) user.friendUsernames = [];
  user.friendUsernames = user.friendUsernames.filter(
    (u) => typeof u === 'string' && u !== user.username && hasOwn(accounts, u)
  );
  delete user.friends;
  return user;
}

export const storage = {
  get canSave() { return canSave; },

  enterGuest() {
    const accounts = loadAccounts(null);
    if (!accounts) {
      canSave = false;
      return { ...createFreshProfile('guest', '', '见习乐手'), guest: true };
    }
    const existing = Object.values(accounts).find(user =>
      user?.guest && !user.password && accounts[user.username] === user
    );
    if (existing) {
      try { localStorage.setItem(SESSION_KEY, existing.username); } catch { canSave = false; }
      return normalizeUser(existing, accounts);
    }

    let username = 'guest';
    for (let i = 2; hasOwn(accounts, username); i++) username = 'guest' + i;
    const guest = createFreshProfile(username, '', '见习乐手');
    guest.guest = true;
    accounts[username] = guest;
    if (saveAccounts(accounts)) {
      try { localStorage.setItem(SESSION_KEY, username); } catch { /* Session only. */ }
    }
    return guest;
  },

  getAccounts() {
    return loadAccounts();
  },

  getCurrentUsername() {
    try {
      return localStorage.getItem(SESSION_KEY) || null;
    } catch {
      return null;
    }
  },

  getCurrentUser() {
    const uname = this.getCurrentUsername();
    if (!uname) return null;
    const accounts = loadAccounts();
    if (!hasOwn(accounts, uname)) return null;
    return normalizeUser(accounts[uname], accounts);
  },

  saveUser(user) {
    if (!user || !user.username) return false;
    const accounts = loadAccounts(null);
    if (!accounts || (user.guest && hasOwn(accounts, user.username) && !accounts[user.username]?.guest)) {
      canSave = false;
      return false;
    }
    return saveAccounts({ ...accounts, [user.username]: user });
  },

  register({ username, password, nickname, avatar }) {
    const u = (username || '').trim();
    const p = (password || '').trim();
    const nick = (nickname || u).trim();
    if (!u) return { ok: false, error: '请输入乐手名字或账号' };
    if (u.length > 20) return { ok: false, error: '账号名称请控制在 20 个字符以内' };
    if (p.length > 0 && p.length < 2) {
      return { ok: false, error: '若设置密码请至少输入 2 位字符（也可留空免密）' };
    }
    const accounts = loadAccounts(null);
    if (!accounts) return { ok: false, error: '无法读取本机存档，请检查浏览器的存储权限' };
    if (hasOwn(accounts, u)) {
      return { ok: false, error: '该名字已被登记，请直接登录或更换名字' };
    }

    const dupNick = Object.keys(accounts).some(
      (k) => accounts[k] && accounts[k].nickname === (nick || u)
    );
    const profile = createFreshProfile(u, p, nick || u, avatar || 'flute');
    if (!saveAccounts({ ...accounts, [u]: profile })) {
      return { ok: false, error: '浏览器存储空间已满，无法保存档案' };
    }
    try {
      localStorage.setItem(SESSION_KEY, u);
    } catch {
      return { ok: false, error: '浏览器存储权限受限，无法写入登录状态' };
    }
    return {
      ok: true,
      user: profile,
      warning: dupNick ? '提示：已存在同名演出昵称的乐手档案' : '',
    };
  },

  login({ username, password }) {
    const u = (username || '').trim();
    const p = (password || '').trim();
    if (!u) return { ok: false, error: '请输入名字' };
    const accounts = loadAccounts();
    if (!hasOwn(accounts, u)) {
      return { ok: false, error: '尚未找到这位乐手，可点击「注册」登记入团' };
    }
    const user = accounts[u];
    const storedPwd = String(user.password || '');
    if (storedPwd && storedPwd !== p) {
      return { ok: false, error: '密码不正确，请再核对一下' };
    }
    normalizeUser(user, accounts);
    try {
      localStorage.setItem(SESSION_KEY, u);
    } catch {
      return { ok: false, error: '浏览器存储权限受限，无法写入登录状态' };
    }
    return { ok: true, user };
  },

  logout() {
    try {
      localStorage.removeItem(SESSION_KEY);
    } catch {
      // ignore storage access errors
    }
  },

  recordPerformance(user, pieceId, instrumentId, result, playMode = 'normal') {
    if (!user || !result || result.demo) return { newlyUnlocked: false, isNewBest: false };
    user.progress = ensureProgressSchema(user.progress);
    const part = user.progress[pieceId]?.parts?.[instrumentId];
    if (!part) return { newlyUnlocked: false, isNewBest: false };

    if (playMode === 'practice') {
      user.coins = (user.coins || 0) + 10;
      this.saveUser(user);
      return { playMode, passed: result.accuracy >= 60, newlyUnlocked: false, isNewBest: false, coinsEarned: 10 };
    }
    let newlyUnlocked = false;
    let isNewBest = false;
    user.accentHitsTotal = (user.accentHitsTotal || 0) + Number(result.accentHits || 0);
    if (result.passed) {
      if (playMode === 'master') {
        user.partMasterCleared ??= {};
        user.partMasterCleared[pieceId + ':' + instrumentId] = true;
      }
      user.playsPassed = (user.playsPassed || 0) + 1;
      if (result.fullCombo) user.fullComboClears = (user.fullComboClears || 0) + 1;
      if (result.allPerfect) user.allPerfectClears = (user.allPerfectClears || 0) + 1;
      if (!part.unlocked) {
        part.unlocked = true;
        newlyUnlocked = true;
      }
      if (result.stars > (part.stars || 0)) part.stars = result.stars;
      if (result.score > (part.bestScore || 0)) {
        part.bestScore = result.score;
        isNewBest = true;
      }
      if (result.accuracy > (part.bestAccuracy || 0)) part.bestAccuracy = result.accuracy;
    }
    if (result.maxCombo > (user.bestCombo || 0)) {
      user.bestCombo = result.maxCombo;
    }
    const base = result.coinsEarned || 0;
    const coinsEarned = (playMode === 'master' ? Math.round(base * 1.5) : base) + (newlyUnlocked ? 20 : 0);
    user.coins = (user.coins || 0) + coinsEarned;
    this.saveUser(user);
    return { playMode, passed: result.passed, newlyUnlocked, isNewBest, coinsEarned };
  },

  buySkin(user, item) {
    return buyItem(user, 'Skin', CONDUCTOR_SKINS, item);
  },

  equipSkin(user, id) {
    return equipItem(user, 'Skin', id);
  },

  buyBack(user, item) {
    return buyItem(user, 'Back', BACK_ORNAMENTS, item);
  },

  equipBack(user, id) {
    return equipItem(user, 'Back', id);
  },

  buyPodium(user, item) {
    return buyItem(user, 'Podium', STAGE_PODIUMS, item);
  },

  equipPodium(user, id) {
    return equipItem(user, 'Podium', id);
  },

  buyHitFx(user, fx) {
    if (!user || !fx) return { ok: false, error: '无效特效' };
    if (!Array.isArray(user.ownedHitFx)) user.ownedHitFx = ['fx_prism'];
    if (user.ownedHitFx.includes(fx.id)) {
      user.equippedHitFx = fx.id;
      if (fx.id !== 'fx_prism') user.hasCustomizedStage = true;
      this.saveUser(user);
      return { ok: true, alreadyOwned: true };
    }
    if ((user.coins || 0) < fx.price) {
      return { ok: false, error: '游戏币不足，完成演奏与排练单即可获得' };
    }
    user.coins -= fx.price;
    user.ownedHitFx.push(fx.id);
    user.equippedHitFx = fx.id;
    if (fx.id !== 'fx_prism') user.hasCustomizedStage = true;
    this.saveUser(user);
    return { ok: true };
  },

  equipHitFx(user, fxId) {
    if (!user || !Array.isArray(user.ownedHitFx) || !user.ownedHitFx.includes(fxId)) return false;
    user.equippedHitFx = getHitFxById(fxId).id;
    if (user.equippedHitFx !== 'fx_prism') user.hasCustomizedStage = true;
    this.saveUser(user);
    return true;
  },

  buyTheme(user, theme) {
    if (!user || !theme) return { ok: false, error: '无效皮肤' };
    if (!Array.isArray(user.ownedThemes)) user.ownedThemes = ['theme_classic'];
    if (user.ownedThemes.includes(theme.id)) {
      user.equippedTheme = theme.id;
      if (theme.id !== 'theme_classic') user.hasCustomizedStage = true;
      this.saveUser(user);
      return { ok: true, alreadyOwned: true };
    }
    if ((user.coins || 0) < theme.price) {
      return { ok: false, error: '游戏币不足，完成演奏与排练单即可获得' };
    }
    user.coins -= theme.price;
    user.ownedThemes.push(theme.id);
    user.equippedTheme = theme.id;
    if (theme.id !== 'theme_classic') user.hasCustomizedStage = true;
    this.saveUser(user);
    return { ok: true };
  },

  equipTheme(user, themeId) {
    if (!user || !Array.isArray(user.ownedThemes) || !user.ownedThemes.includes(themeId)) return false;
    user.equippedTheme = getThemeById(themeId).id;
    if (user.equippedTheme !== 'theme_classic') user.hasCustomizedStage = true;
    this.saveUser(user);
    return true;
  },

  buyAura(user, aura) {
    if (!user || !aura) return { ok: false, error: '无效光环' };
    if (!Array.isArray(user.ownedAuras)) user.ownedAuras = ['aura_none'];
    if (user.ownedAuras.includes(aura.id)) {
      user.equippedAura = aura.id;
      if (aura.id !== 'aura_none') user.hasCustomizedStage = true;
      this.saveUser(user);
      return { ok: true, alreadyOwned: true };
    }
    if ((user.coins || 0) < aura.price) {
      return { ok: false, error: '游戏币不足，完成演奏与排练单即可获得' };
    }
    user.coins -= aura.price;
    user.ownedAuras.push(aura.id);
    user.equippedAura = aura.id;
    if (aura.id !== 'aura_none') user.hasCustomizedStage = true;
    this.saveUser(user);
    return { ok: true };
  },

  equipAura(user, auraId) {
    if (!user || !Array.isArray(user.ownedAuras) || !user.ownedAuras.includes(auraId)) return false;
    user.equippedAura = getAuraById(auraId).id;
    if (user.equippedAura !== 'aura_none') user.hasCustomizedStage = true;
    this.saveUser(user);
    return true;
  },

  updateSettings(user, partial) {
    const next = sanitizeSettings({ ...(user?.settings || DEFAULT_SETTINGS), ...(partial || {}) });
    if (user) {
      user.settings = next;
      this.saveUser(user);
    }
    return next;
  },

  claimTask(user, task) {
    if (!user || !task) return false;
    if (user.claimedTasks[task.id]) return false;
    const progress = task.getProgress(user);
    if (progress < task.target) return false;
    user.claimedTasks[task.id] = true;
    user.coins = (user.coins || 0) + task.reward;
    this.saveUser(user);
    return true;
  },

  claimAllTasks(user, tasks) {
    if (!user || !Array.isArray(tasks)) return 0;
    let total = 0;
    for (const task of tasks) {
      if (!user.claimedTasks[task.id] && task.getProgress(user) >= task.target) {
        user.claimedTasks[task.id] = true;
        user.coins = (user.coins || 0) + task.reward;
        total += task.reward;
      }
    }
    if (total > 0) this.saveUser(user);
    return total;
  },

  // Resolve real local friend accounts live from localStorage so outfits & progress always stay true
  getResolvedFriends(user) {
    if (!user) return [];
    const accounts = loadAccounts();
    const list = [];
    for (const uname of user.friendUsernames || []) {
      if (!hasOwn(accounts, uname)) continue;
      const acc = accounts[uname];
      if (!acc || acc.username === user.username) continue;
      const prog = ensureProgressSchema(acc.progress);
      const finishedPieces = [];
      let unlockedParts = 0;
      let totalStars = 0;
      for (const piece of PIECES) {
        const parts = prog[piece.id]?.parts || {};
        const doneCount = piece.instruments.filter((inst) => parts[inst]?.unlocked).length;
        unlockedParts += doneCount;
        if (doneCount === piece.instruments.length) finishedPieces.push(piece.id);
        for (const inst of piece.instruments) {
          totalStars += parts[inst]?.stars || 0;
        }
      }
      list.push({
        username: acc.username,
        nickname: acc.nickname || acc.username,
        avatar: acc.avatar || 'flute',
        equippedTheme: acc.equippedTheme || 'theme_classic',
        equippedHitFx: acc.equippedHitFx || 'fx_prism',
        equippedAura: acc.equippedAura || 'aura_none',
        equippedSkin: acc.equippedSkin || 'skin_classic',
        equippedBack: acc.equippedBack || 'back_none',
        equippedPodium: acc.equippedPodium || 'podium_star',
        finishedPieces,
        unlockedParts,
        stars: totalStars,
        masterClears: Object.keys(acc.partMasterCleared || {}).length,
        fullComboClears: Number(acc.fullComboClears || 0),
        allPerfectClears: Number(acc.allPerfectClears || 0),
      });
    }
    list.sort((a, b) => (b.stars - a.stars) || a.nickname.localeCompare(b.nickname, 'zh-CN'));
    const seen = new Set(list.map((f) => f.nickname));
    for (const raw of user.remoteFriends || []) {
      const card = sanitizeRemoteCard(raw);
      if (!card || seen.has(card.nickname)) continue;
      list.push(card);
      seen.add(card.nickname);
    }
    list.sort((a, b) => (b.stars - a.stars) || a.nickname.localeCompare(b.nickname, 'zh-CN'));
    return list;
  },

  getProfileSummary(user) {
    if (!user) return { stars: 0, clearedParts: 0, masterClears: 0, fcClears: 0, apClears: 0, ownedCustoms: 0, finishedTitles: [] };
    const prog = ensureProgressSchema(user.progress);
    const finishedTitles = [];
    let clearedParts = 0;
    let stars = 0;
    for (const piece of PIECES) {
      const parts = prog[piece.id]?.parts || {};
      const doneCount = piece.instruments.filter((inst) => parts[inst]?.unlocked).length;
      clearedParts += doneCount;
      if (doneCount === piece.instruments.length) finishedTitles.push(piece.title);
      for (const inst of piece.instruments) stars += parts[inst]?.stars || 0;
    }
    let ownedCustoms = 0;
    for (const k of ['ownedSkins', 'ownedBacks', 'ownedPodiums', 'ownedHitFx', 'ownedThemes', 'ownedAuras']) {
      if (Array.isArray(user[k])) ownedCustoms += Math.max(0, user[k].length - 1);
    }
    return {
      stars,
      clearedParts,
      masterClears: Object.keys(user.partMasterCleared || {}).length,
      fcClears: Number(user.fullComboClears || 0),
      apClears: Number(user.allPerfectClears || 0),
      ownedCustoms,
      finishedTitles,
    };
  },

  exportFriendCardCode(user) {
    return buildFriendCardCode(user, this.getProfileSummary(user));
  },

  importRemoteFriend(user, cardRaw) {
    const card = sanitizeRemoteCard(cardRaw);
    if (!card) return { ok: false, error: '乐友名片信息无效' };
    if (card.nickname === user.nickname || card.nickname === user.username) {
      return { ok: false, error: '这是您自己的名片码' };
    }
    if (!Array.isArray(user.remoteFriends)) user.remoteFriends = [];
    const idx = user.remoteFriends.findIndex((r) => r?.nickname === card.nickname);
    const updated = idx >= 0;
    if (updated) user.remoteFriends[idx] = card;
    else user.remoteFriends.push(card);
    this.saveUser(user);
    return { ok: true, updated, friend: card };
  },

  decodeShareCode(raw) {
    return decodeShareCode(raw);
  },

  recordDuetResult(user, pieceId, p1Inst, p2Inst, teamScore, teamAcc, teamMaxCombo, p1Stats = {}, p2Stats = {}) {
    if (!user) return { passed: false, stars: 0, coinsEarned: 0 };
    user.progress = ensureProgressSchema(user.progress);
    const stars = teamAcc >= 90 ? 3 : teamAcc >= 75 ? 2 : teamAcc >= 60 ? 1 : 0;
    const passed = stars >= 1;
    const coinsEarned = passed ? 30 + stars * 20 : 10;
    user.coins = (user.coins || 0) + coinsEarned;
    if (passed) {
      user.duetClears = (user.duetClears || 0) + 1;
      for (const [instId, st] of [[p1Inst, p1Stats], [p2Inst, p2Stats]]) {
        const part = user.progress[pieceId]?.parts?.[instId];
        if (!part) continue;
        part.unlocked = true;
        part.stars = Math.max(part.stars || 0, stars);
        part.bestScore = Math.max(part.bestScore || 0, Number(st.score || 0));
        part.bestAccuracy = Math.max(part.bestAccuracy || 0, Math.round(Number(st.accuracy || 0)));
      }
      user.bestCombo = Math.max(user.bestCombo || 0, teamMaxCombo);
    }
    this.saveUser(user);
    return { passed, stars, coinsEarned, teamScore, teamAcc: Math.round(teamAcc), teamMaxCombo };
  },

  recordTourResult(user, tourId, totalScore, avgAcc, maxCombo, passed) {
    if (!user) return { passed: false, stars: 0, coinsEarned: 0 };
    const tour = getTourById(tourId);
    if (!user.tourRecords || typeof user.tourRecords !== 'object') user.tourRecords = {};
    const prev = user.tourRecords[tourId] || {};
    const firstClear = Boolean(passed && !prev.cleared);
    const stars = avgAcc >= 90 ? 3 : avgAcc >= 75 ? 2 : passed ? 1 : 0;
    const coinsEarned = firstClear ? tour.reward : passed ? Math.max(40, Math.floor(tour.reward / 3)) : 15;
    user.coins = (user.coins || 0) + coinsEarned;
    user.tourRecords[tourId] = {
      cleared: Boolean(prev.cleared || passed),
      bestScore: Math.max(Number(prev.bestScore || 0), totalScore),
      bestAcc: Math.max(Number(prev.bestAcc || 0), Math.round(avgAcc)),
      bestCombo: Math.max(Number(prev.bestCombo || 0), maxCombo),
      stars: Math.max(Number(prev.stars || 0), stars),
    };
    this.saveUser(user);
    return { tourId, tourName: tour.name, badge: tour.badge, passed, firstClear, stars, coinsEarned, totalScore, avgAcc: Math.round(avgAcc), maxCombo };
  },

  addFriendByNickname(user, nickname) {
    const clean = (nickname || '').trim();
    if (!clean) return { ok: false, error: '请输入已注册乐手的昵称' };
    if (clean === user.nickname || clean === user.username) {
      return { ok: false, error: '这位就是您自己呀' };
    }

    const accounts = loadAccounts();
    const matchedKey = Object.keys(accounts).find((k) => {
      const acc = accounts[k];
      return acc && acc.username !== user.username && (acc.nickname === clean || acc.username === clean);
    });
    const matched = matchedKey ? accounts[matchedKey] : null;

    if (!matched) {
      return {
        ok: false,
        error: `未找到名为「${clean}」的本地已注册乐手，请先注册该乐手账号后再添加`,
      };
    }

    if (!Array.isArray(user.friendUsernames)) user.friendUsernames = [];
    if (user.friendUsernames.includes(matched.username)) {
      return { ok: false, error: `「${matched.nickname}」已经在照片墙上了` };
    }

    user.friendUsernames.push(matched.username);
    this.saveUser(user);
    return { ok: true, username: matched.username, nickname: matched.nickname };
  },

  removeFriend(user, friendUsername) {
    if (!user) return;
    if (String(friendUsername || '').startsWith('remote:')) {
      const nick = String(friendUsername).slice(7);
      user.remoteFriends = (user.remoteFriends || []).filter((r) => r?.nickname !== nick);
    } else if (Array.isArray(user.friendUsernames)) {
      user.friendUsernames = user.friendUsernames.filter((u) => u !== friendUsername);
    }
    this.saveUser(user);
  },
};
