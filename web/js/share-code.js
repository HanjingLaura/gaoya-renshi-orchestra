// ============================================================================
// penguin orchestra — Cross-Device Share Code Codec (GAOYA3:)
// 100% wire-compatible with Godot GameData.gd (UTF-8 JSON in Base64URL).
// ============================================================================

import {
  BACK_ORNAMENTS,
  CONDUCTOR_SKINS,
  HIT_EFFECTS,
  INSTRUMENTS,
  PERFORMANCE_THEMES,
  PIECES,
  STAGE_AURAS,
  STAGE_PODIUMS,
} from './data.js';

export const SHARE_PREFIX = 'GAOYA3:';

function cleanText(raw, maxLen) {
  return String(raw ?? '')
    .replace(/[\u0000-\u001f\u007f]/g, '')
    .trim()
    .slice(0, maxLen);
}

function utf8ToBase64Url(str) {
  const bytes = new TextEncoder().encode(str);
  let bin = '';
  for (let i = 0; i < bytes.length; i++) bin += String.fromCharCode(bytes[i]);
  return btoa(bin).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

function base64UrlToUtf8(b64) {
  const normalized = String(b64 || '').trim().replace(/-/g, '+').replace(/_/g, '/');
  if (!normalized || normalized.length % 4 === 1) return null;
  const padded = normalized + '='.repeat((4 - (normalized.length % 4)) % 4);
  const bin = atob(padded);
  const bytes = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
  return new TextDecoder('utf-8', { fatal: false }).decode(bytes);
}

export function encodeRleHitMask(mask) {
  if (!mask) return '';
  let out = '';
  let prev = mask[0];
  let run = 1;
  for (let i = 1; i < mask.length; i++) {
    const ch = mask[i];
    if (ch === prev) run++;
    else {
      out += `${run}${prev}`;
      prev = ch;
      run = 1;
    }
  }
  return out + `${run}${prev}`;
}

export function decodeRleHitMask(rle, maxLen = 1024) {
  let out = '';
  let num = '';
  for (const ch of String(rle || '')) {
    if (ch >= '0' && ch <= '9') num += ch;
    else if (ch === 'P' || ch === 'G' || ch === 'O' || ch === 'M') {
      let count = num ? parseInt(num, 10) : 1;
      num = '';
      if (!Number.isFinite(count) || count < 1) count = 1;
      count = Math.min(count, maxLen - out.length);
      if (count > 0) out += ch.repeat(count);
      if (out.length >= maxLen) break;
    }
  }
  return out;
}

const VALID_SKINS = new Set(CONDUCTOR_SKINS.map((x) => x.id));
const VALID_BACKS = new Set(BACK_ORNAMENTS.map((x) => x.id));
const VALID_PODIUMS = new Set(STAGE_PODIUMS.map((x) => x.id));
const VALID_FX = new Set(HIT_EFFECTS.map((x) => x.id));
const VALID_THEMES = new Set(PERFORMANCE_THEMES.map((x) => x.id));
const VALID_AURAS = new Set(STAGE_AURAS.map((x) => x.id));

const instToWeb = (id) => {
  const s = String(id || 'flute').replace(/_/g, '-');
  return INSTRUMENTS[s] ? s : 'flute';
};
const instToGodot = (id) => String(id || 'flute').replace(/-/g, '_');

const clampInt = (v, lo, hi) => {
  const n = Math.round(Number(v) || 0);
  return Math.max(lo, Math.min(hi, n));
};

export function sanitizeRemoteCard(src) {
  if (!src || typeof src !== 'object') return null;
  const nickname = cleanText(src.nickname ?? src.n, 14);
  if (!nickname) return null;
  const finished = Array.isArray(src.finished ?? src.fin)
    ? [...new Set((src.finished ?? src.fin).map((x) => cleanText(x, 24)).filter(Boolean))].slice(0, PIECES.length)
    : [];
  const sk = String(src.equippedSkin ?? src.skin ?? src.sk ?? 'skin_classic');
  const bk = String(src.equippedBack ?? src.back ?? src.bk ?? 'back_none');
  const pd = String(src.equippedPodium ?? src.podium ?? src.pd ?? 'podium_star');
  const fx = String(src.equippedHitFx ?? src.hitFx ?? src.fx ?? 'fx_prism');
  const th = String(src.equippedTheme ?? src.theme ?? src.th ?? 'theme_classic');
  const au = String(src.equippedAura ?? src.aura ?? src.au ?? 'aura_none');
  return {
    username: `remote:${nickname}`,
    nickname,
    avatar: instToWeb(src.avatar ?? src.av),
    equippedSkin: VALID_SKINS.has(sk) ? sk : 'skin_classic',
    equippedBack: VALID_BACKS.has(bk) ? bk : 'back_none',
    equippedPodium: VALID_PODIUMS.has(pd) ? pd : 'podium_star',
    equippedHitFx: VALID_FX.has(fx) ? fx : 'fx_prism',
    equippedTheme: VALID_THEMES.has(th) ? th : 'theme_classic',
    equippedAura: VALID_AURAS.has(au) ? au : 'aura_none',
    stars: clampInt(src.stars ?? src.st, 0, 999),
    unlockedParts: clampInt(src.unlockedParts ?? src.cleared_parts ?? src.cp, 0, 200),
    masterClears: clampInt(src.masterClears ?? src.master_clears ?? src.mc, 0, 200),
    fullComboClears: clampInt(src.fullComboClears ?? src.fc_clears ?? src.fc, 0, 999),
    allPerfectClears: clampInt(src.allPerfectClears ?? src.ap_clears ?? src.ap, 0, 999),
    ownedCustoms: clampInt(src.ownedCustoms ?? src.owned_customs ?? src.oc, 0, 200),
    finishedPieces: finished,
    imported: true,
  };
}

export function buildFriendCardCode(user, summary) {
  const payload = {
    v: 3,
    t: 'card',
    n: cleanText(user.nickname || user.username, 14),
    av: instToGodot(user.avatar),
    sk: user.equippedSkin || 'skin_classic',
    bk: user.equippedBack || 'back_none',
    pd: user.equippedPodium || 'podium_star',
    fx: user.equippedHitFx || 'fx_prism',
    th: user.equippedTheme || 'theme_classic',
    au: user.equippedAura || 'aura_none',
    st: clampInt(summary.stars, 0, 999),
    cp: clampInt(summary.clearedParts, 0, 200),
    mc: clampInt(summary.masterClears, 0, 200),
    fc: clampInt(summary.fcClears, 0, 999),
    ap: clampInt(summary.apClears, 0, 999),
    oc: clampInt(summary.ownedCustoms, 0, 200),
    fin: (summary.finishedTitles || []).slice(0, PIECES.length),
  };
  return SHARE_PREFIX + utf8ToBase64Url(JSON.stringify(payload));
}

export function buildRelayCode(user, res) {
  const events = res?.timing?.events || [];
  let mask = '';
  for (const ev of events) {
    const r = ev?.rating;
    mask += r === 'perfect' ? 'P' : r === 'good' ? 'G' : r === 'off' ? 'O' : 'M';
  }
  const acc = clampInt(res?.accuracy, 0, 100);
  const g = res?.allPerfect ? 'SSS' : acc >= 95 ? 'SS' : acc >= 90 ? 'S' : acc >= 80 ? 'A' : acc >= 75 ? 'B' : 'C';
  const payload = {
    v: 3,
    t: 'relay',
    n: cleanText(user.nickname || user.username, 14),
    av: instToGodot(user.avatar),
    sk: user.equippedSkin || 'skin_classic',
    bk: user.equippedBack || 'back_none',
    pd: user.equippedPodium || 'podium_star',
    fx: user.equippedHitFx || 'fx_prism',
    th: user.equippedTheme || 'theme_classic',
    au: user.equippedAura || 'aura_none',
    pid: String(res?.piece?.id || 'twinkle'),
    inst: instToGodot(res?.instrumentId || 'flute'),
    acc,
    sc: clampInt(res?.score, 0, 9999999),
    stars: clampInt(res?.stars, 0, 3),
    g,
    hm: encodeRleHitMask(mask),
  };
  return SHARE_PREFIX + utf8ToBase64Url(JSON.stringify(payload));
}

export function decodeShareCode(raw) {
  const txt = String(raw || '').replace(/\s+/g, '');
  if (!txt.startsWith(SHARE_PREFIX)) {
    return { ok: false, error: '分享码格式不正确（应以 GAOYA3: 开头）' };
  }
  let parsed;
  try {
    const json = base64UrlToUtf8(txt.slice(SHARE_PREFIX.length));
    if (!json) return { ok: false, error: '分享码内容损坏，无法解码' };
    parsed = JSON.parse(json);
  } catch {
    return { ok: false, error: '分享码内容损坏，无法解码' };
  }
  if (!parsed || typeof parsed !== 'object' || Number(parsed.v) !== 3) {
    return { ok: false, error: '不支持的分享码版本' };
  }
  const card = sanitizeRemoteCard(parsed);
  if (!card) return { ok: false, error: '分享码缺少有效乐手昵称' };
  if (parsed.t === 'card') return { ok: true, type: 'card', card };
  if (parsed.t === 'relay') {
    const pid = String(parsed.pid || '');
    const inst = instToWeb(parsed.inst);
    const piece = PIECES.find((p) => p.id === pid);
    if (!piece || !piece.instruments.includes(inst)) {
      return { ok: false, error: '合奏接力码中的曲目或声部不存在' };
    }
    const rle = String(parsed.hm || '');
    return {
      ok: true,
      type: 'relay',
      card,
      relay: {
        nickname: card.nickname,
        avatar: card.avatar,
        skinId: card.equippedSkin,
        backId: card.equippedBack,
        podiumId: card.equippedPodium,
        auraId: card.equippedAura,
        pieceId: pid,
        instrumentId: inst,
        accuracy: clampInt(parsed.acc, 0, 100),
        score: clampInt(parsed.sc, 0, 9999999),
        stars: clampInt(parsed.stars, 0, 3),
        grade: cleanText(parsed.g || 'A', 4),
        hm: rle,
        mask: decodeRleHitMask(rle, 1024),
      },
    };
  }
  return { ok: false, error: '未知的分享码类型' };
}
