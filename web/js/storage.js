// ============================================================================
// penguin orchestra — LocalStorage Account & Progress Persistence
// Strictly real local accounts — ZERO mock friends or synthetic profiles
// ============================================================================

import {
  COSTUMES,
  COSTUME_SLOTS,
  DEFAULT_EQUIPPED,
  DEFAULT_OWNED_COSTUMES,
  PIECES,
  DEFAULT_SETTINGS,
  getThemeById,
  getAuraById,
} from './data.js';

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
    ownedCostumes: [...DEFAULT_OWNED_COSTUMES],
    equipped: { ...DEFAULT_EQUIPPED },
    ownedThemes: ['theme_classic'],
    equippedTheme: 'theme_classic',
    ownedAuras: ['aura_none'],
    equippedAura: 'aura_none',
    hasEquippedCostume: false,
    playsPassed: 0,
    bestCombo: 0,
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

const LEGACY_COSTUME_MAP = {
  baton: 'back_crest',
  crest: 'back_crest',
  cape: 'outfit_cape',
  feather: 'hat_plume',
  monocle: 'face_monocle',
  rose: 'outfit_tuxedo',
};

function migrateOwnedCostumes(ownedCostumes) {
  const valid = new Set(COSTUMES.map((c) => c.id));
  const out = [...DEFAULT_OWNED_COSTUMES];
  for (const raw of Array.isArray(ownedCostumes) ? ownedCostumes : []) {
    const id = LEGACY_COSTUME_MAP[raw] || raw;
    if (valid.has(id) && !out.includes(id)) out.push(id);
  }
  return out;
}

export function sanitizeEquipped(equipped, ownedCostumes) {
  const owned = new Set(migrateOwnedCostumes(ownedCostumes));
  const src = equipped && typeof equipped === 'object' ? equipped : {};
  const result = { ...DEFAULT_EQUIPPED };
  // Support new slot-map format ({ outfit, head, face, back }).
  for (const slot of COSTUME_SLOTS) {
    const val = src[slot.id];
    if (typeof val === 'string') {
      const mapped = LEGACY_COSTUME_MAP[val] || val;
      if (mapped && owned.has(mapped) && COSTUMES.some((c) => c.id === mapped && c.slot === slot.id)) {
        result[slot.id] = mapped;
      } else if (slot.id === 'back' && val === '') {
        result.back = '';
      }
    }
  }
  // Migrate legacy boolean-map saves ({ bowtie, hat, baton, cape, rose, feather, tie_clip, crest }).
  for (const [legacyKey, newId] of Object.entries(LEGACY_COSTUME_MAP)) {
    if (src[legacyKey] === true && owned.has(newId)) {
      const item = COSTUMES.find((c) => c.id === newId);
      if (item) result[item.slot] = newId;
    }
  }
  return result;
}

export function isDefaultEquipped(equipped) {
  const eq = equipped && typeof equipped === 'object' ? equipped : {};
  return (eq.outfit || DEFAULT_EQUIPPED.outfit) === DEFAULT_EQUIPPED.outfit
    && (eq.head || DEFAULT_EQUIPPED.head) === DEFAULT_EQUIPPED.head
    && (eq.face || DEFAULT_EQUIPPED.face) === DEFAULT_EQUIPPED.face
    && !eq.back;
}

function normalizeUser(user, accounts) {
  if (!user || typeof user !== 'object') return null;
  user.progress = ensureProgressSchema(user.progress);
  user.ownedCostumes = migrateOwnedCostumes(user.ownedCostumes);
  user.equipped = sanitizeEquipped(user.equipped, user.ownedCostumes);
  if (!Array.isArray(user.ownedThemes) || !user.ownedThemes.includes('theme_classic')) {
    user.ownedThemes = ['theme_classic', ...(Array.isArray(user.ownedThemes) ? user.ownedThemes : [])];
    user.ownedThemes = [...new Set(user.ownedThemes)];
  }
  if (!user.equippedTheme || !user.ownedThemes.includes(user.equippedTheme)) {
    user.equippedTheme = 'theme_classic';
  }
  if (!Array.isArray(user.ownedAuras) || !user.ownedAuras.includes('aura_none')) {
    user.ownedAuras = ['aura_none', ...(Array.isArray(user.ownedAuras) ? user.ownedAuras : [])];
    user.ownedAuras = [...new Set(user.ownedAuras)];
  }
  if (!user.equippedAura || !user.ownedAuras.includes(user.equippedAura)) {
    user.equippedAura = 'aura_none';
  }
  if (!Number.isFinite(Number(user.playsPassed))) user.playsPassed = 0;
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

  recordPerformance(user, pieceId, instrumentId, result) {
    if (!user || !result || result.demo) return { newlyUnlocked: false, isNewBest: false };
    user.progress = ensureProgressSchema(user.progress);
    const part = user.progress[pieceId]?.parts?.[instrumentId];
    if (!part) return { newlyUnlocked: false, isNewBest: false };

    let newlyUnlocked = false;
    let isNewBest = false;
    if (result.passed) {
      user.playsPassed = (user.playsPassed || 0) + 1;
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
    const coinsEarned = (result.coinsEarned || 0) + (newlyUnlocked ? 20 : 0);
    user.coins = (user.coins || 0) + coinsEarned;
    this.saveUser(user);
    return { newlyUnlocked, isNewBest, coinsEarned };
  },

  buyCostume(user, costume) {
    if (!user || !costume) return { ok: false, error: '无效装扮' };
    user.ownedCostumes = migrateOwnedCostumes(user.ownedCostumes);
    user.equipped = sanitizeEquipped(user.equipped, user.ownedCostumes);
    if (user.ownedCostumes.includes(costume.id)) {
      user.equipped[costume.slot] = costume.id;
      user.hasEquippedCostume = true;
      this.saveUser(user);
      return { ok: true, alreadyOwned: true };
    }
    if ((user.coins || 0) < costume.price) {
      return { ok: false, error: '游戏币不足，完成演奏与排练单即可获得' };
    }
    user.coins -= costume.price;
    user.ownedCostumes.push(costume.id);
    user.equipped[costume.slot] = costume.id;
    user.hasEquippedCostume = true;
    this.saveUser(user);
    return { ok: true };
  },

  toggleEquipCostume(user, costumeId) {
    if (!user) return false;
    user.ownedCostumes = migrateOwnedCostumes(user.ownedCostumes);
    user.equipped = sanitizeEquipped(user.equipped, user.ownedCostumes);
    const item = COSTUMES.find((c) => c.id === costumeId);
    if (!item || !user.ownedCostumes.includes(costumeId)) return false;
    const slotDef = COSTUME_SLOTS.find((s) => s.id === item.slot);
    const fallback = slotDef ? slotDef.defaultId : '';
    const isWearing = user.equipped[item.slot] === costumeId;
    if (isWearing) {
      if (costumeId === fallback && fallback) return true;
      user.equipped[item.slot] = fallback;
      this.saveUser(user);
      return false;
    }
    user.equipped[item.slot] = costumeId;
    user.hasEquippedCostume = true;
    this.saveUser(user);
    return true;
  },

  unequipAllCostumes(user) {
    if (!user) return;
    user.equipped = { ...DEFAULT_EQUIPPED };
    this.saveUser(user);
  },

  buyTheme(user, theme) {
    if (!user || !theme) return { ok: false, error: '无效皮肤' };
    if (!Array.isArray(user.ownedThemes)) user.ownedThemes = ['theme_classic'];
    if (user.ownedThemes.includes(theme.id)) {
      user.equippedTheme = theme.id;
      this.saveUser(user);
      return { ok: true, alreadyOwned: true };
    }
    if ((user.coins || 0) < theme.price) {
      return { ok: false, error: '游戏币不足，完成演奏与排练单即可获得' };
    }
    user.coins -= theme.price;
    user.ownedThemes.push(theme.id);
    user.equippedTheme = theme.id;
    this.saveUser(user);
    return { ok: true };
  },

  equipTheme(user, themeId) {
    if (!user || !Array.isArray(user.ownedThemes) || !user.ownedThemes.includes(themeId)) return false;
    user.equippedTheme = getThemeById(themeId).id;
    this.saveUser(user);
    return true;
  },

  buyAura(user, aura) {
    if (!user || !aura) return { ok: false, error: '无效光环' };
    if (!Array.isArray(user.ownedAuras)) user.ownedAuras = ['aura_none'];
    if (user.ownedAuras.includes(aura.id)) {
      user.equippedAura = aura.id;
      this.saveUser(user);
      return { ok: true, alreadyOwned: true };
    }
    if ((user.coins || 0) < aura.price) {
      return { ok: false, error: '游戏币不足，完成演奏与排练单即可获得' };
    }
    user.coins -= aura.price;
    user.ownedAuras.push(aura.id);
    user.equippedAura = aura.id;
    this.saveUser(user);
    return { ok: true };
  },

  equipAura(user, auraId) {
    if (!user || !Array.isArray(user.ownedAuras) || !user.ownedAuras.includes(auraId)) return false;
    user.equippedAura = getAuraById(auraId).id;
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
        equipped: sanitizeEquipped(acc.equipped, acc.ownedCostumes),
        equippedAura: acc.equippedAura || 'aura_none',
        finishedPieces,
        unlockedParts,
        stars: totalStars,
      });
    }
    return list;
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
    if (!user || !Array.isArray(user.friendUsernames)) return;
    user.friendUsernames = user.friendUsernames.filter((u) => u !== friendUsername);
    this.saveUser(user);
  },
};
