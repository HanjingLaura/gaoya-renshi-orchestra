// ============================================================================
// penguin orchestra — LocalStorage Account & Progress Persistence
// Strictly real local accounts — ZERO mock friends or synthetic profiles
// ============================================================================

import { PIECES } from './data.js';

const ACCOUNTS_KEY = 'penguin_orchestra_accounts_v2';
const LEGACY_ACCOUNTS_KEY = 'penguin_orchestra_accounts_v1';
const SESSION_KEY = 'penguin_orchestra_session_v1';

function ensureProgressSchema(progress) {
  const safe = progress && typeof progress === 'object' ? progress : {};
  for (const piece of PIECES) {
    if (!safe[piece.id]) safe[piece.id] = { parts: {} };
    if (!safe[piece.id].parts) safe[piece.id].parts = {};
    for (const inst of piece.instruments) {
      if (!safe[piece.id].parts[inst]) {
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
    coins: 0, // Coins are genuinely earned through performance stars and score-sheet tasks
    ownedCostumes: [],
    equipped: {
      bowtie: false,
      scarf: false,
      monocle: false,
      baton: false,
      hat: false,
    },
    hasEquippedCostume: false,
    bestCombo: 0,
    claimedTasks: {},
    progress: ensureProgressSchema({}),
    friendUsernames: [], // Strictly real local registered accounts added by nickname
    createdAt: Date.now(),
  };
}

function loadAccounts() {
  try {
    let raw = localStorage.getItem(ACCOUNTS_KEY);
    if (!raw) {
      // One-time clean migration from v1 if present (stripping any legacy mock friends)
      const legacy = localStorage.getItem(LEGACY_ACCOUNTS_KEY);
      if (legacy) {
        const parsed = JSON.parse(legacy) || {};
        for (const acc of Object.values(parsed)) {
          acc.progress = ensureProgressSchema(acc.progress);
          const validFriends = [];
          if (Array.isArray(acc.friendUsernames)) {
            for (const u of acc.friendUsernames) {
              if (parsed[u] && u !== acc.username && !validFriends.includes(u)) validFriends.push(u);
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
    return JSON.parse(raw) || {};
  } catch {
    return {};
  }
}

function saveAccounts(accounts) {
  try {
    localStorage.setItem(ACCOUNTS_KEY, JSON.stringify(accounts));
  } catch {
    // ignore storage quota error
  }
}

function sanitizeEquipped(equipped, ownedCostumes) {
  const owned = new Set(Array.isArray(ownedCostumes) ? ownedCostumes : []);
  const src = equipped && typeof equipped === 'object' ? equipped : {};
  return {
    bowtie: Boolean(src.bowtie) && owned.has('bowtie'),
    scarf: Boolean(src.scarf) && owned.has('scarf'),
    monocle: Boolean(src.monocle) && owned.has('monocle'),
    baton: Boolean(src.baton) && owned.has('baton'),
    hat: Boolean(src.hat) && owned.has('hat'),
  };
}

function normalizeUser(user, accounts) {
  user.progress = ensureProgressSchema(user.progress);
  if (!Array.isArray(user.ownedCostumes)) user.ownedCostumes = [];
  user.equipped = sanitizeEquipped(user.equipped, user.ownedCostumes);
  if (!user.claimedTasks || typeof user.claimedTasks !== 'object') user.claimedTasks = {};
  if (!Array.isArray(user.friendUsernames)) user.friendUsernames = [];
  // Prune any friend username that does not exist as a real local account
  user.friendUsernames = user.friendUsernames.filter(
    (u) => typeof u === 'string' && u !== user.username && Boolean(accounts[u])
  );
  delete user.friends;
  return user;
}

export const storage = {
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
    const user = accounts[uname];
    if (!user) return null;
    return normalizeUser(user, accounts);
  },

  saveUser(user) {
    if (!user || !user.username) return;
    const accounts = loadAccounts();
    accounts[user.username] = user;
    saveAccounts(accounts);
  },

  register({ username, password, nickname, avatar }) {
    const u = (username || '').trim();
    const p = (password || '').trim();
    const nick = (nickname || u).trim();
    if (!u) return { ok: false, error: '请输入乐手名字或账号' };
    if (p.length < 3) return { ok: false, error: '密码至少需要 3 位字符' };
    const accounts = loadAccounts();
    if (accounts[u]) return { ok: false, error: '该名字已被登记，请直接登录或更换名字' };

    const profile = createFreshProfile(u, p, nick || u, avatar || 'flute');
    accounts[u] = profile;
    saveAccounts(accounts);
    try {
      localStorage.setItem(SESSION_KEY, u);
    } catch {}
    return { ok: true, user: profile };
  },

  login({ username, password }) {
    const u = (username || '').trim();
    const p = (password || '').trim();
    if (!u) return { ok: false, error: '请输入名字' };
    const accounts = loadAccounts();
    const user = accounts[u];
    if (!user) return { ok: false, error: '尚未找到这位乐手，可点击「注册」登记入团' };
    if (user.password !== p) return { ok: false, error: '密码不正确，请再核对一下' };
    normalizeUser(user, accounts);
    try {
      localStorage.setItem(SESSION_KEY, u);
    } catch {}
    return { ok: true, user };
  },

  logout() {
    try {
      localStorage.removeItem(SESSION_KEY);
    } catch {}
  },

  recordPerformance(user, pieceId, instrumentId, result) {
    if (!user) return { newlyUnlocked: false };
    user.progress = ensureProgressSchema(user.progress);
    const part = user.progress[pieceId].parts[instrumentId];
    let newlyUnlocked = false;
    if (result.passed) {
      if (!part.unlocked) {
        part.unlocked = true;
        newlyUnlocked = true;
      }
      if (result.stars > (part.stars || 0)) part.stars = result.stars;
      if (result.score > (part.bestScore || 0)) part.bestScore = result.score;
      if (result.accuracy > (part.bestAccuracy || 0)) part.bestAccuracy = result.accuracy;
    }
    if (result.maxCombo > (user.bestCombo || 0)) {
      user.bestCombo = result.maxCombo;
    }
    user.coins = (user.coins || 0) + (result.coinsEarned || 0);
    this.saveUser(user);
    return { newlyUnlocked };
  },

  buyCostume(user, costume) {
    if (!user || !costume) return { ok: false, error: '无效装扮' };
    if (user.ownedCostumes.includes(costume.id)) return { ok: true, alreadyOwned: true };
    if ((user.coins || 0) < costume.price) return { ok: false, error: '游戏币不足，完成演奏与排练单即可获得' };
    user.coins -= costume.price;
    user.ownedCostumes.push(costume.id);
    user.equipped[costume.id] = true;
    user.hasEquippedCostume = true;
    this.saveUser(user);
    return { ok: true };
  },

  toggleEquipCostume(user, costumeId) {
    if (!user || !user.ownedCostumes.includes(costumeId)) return false;
    user.equipped[costumeId] = !user.equipped[costumeId];
    if (user.equipped[costumeId]) user.hasEquippedCostume = true;
    this.saveUser(user);
    return user.equipped[costumeId];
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
    const matched = Object.values(accounts).find(
      (acc) => acc.username !== user.username && (acc.nickname === clean || acc.username === clean)
    );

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
