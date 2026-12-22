// ============================================================================
// penguin orchestra — Musical Data, 16 Concert Pieces, 16 Instruments,
// Calibrated Costume Anchors & Score-Sheet Tasks
// ============================================================================

export const INSTRUMENTS = {
  flute: {
    id: 'flute',
    name: '长笛',
    en: 'Flute',
    sprite: 'assets/penguins3d/flute.png',
    aspect: 0.79,
    accent: '#e8d5a3',
    role: '主旋律 · 木管',
  },
  clarinet: {
    id: 'clarinet',
    name: '单簧管',
    en: 'Clarinet',
    sprite: 'assets/penguins3d/clarinet.png',
    aspect: 0.617,
    accent: '#d4b483',
    role: '和声 · 木管',
  },
  trombone: {
    id: 'trombone',
    name: '长号',
    en: 'Trombone',
    sprite: 'assets/penguins3d/trombone.png',
    aspect: 0.799,
    accent: '#e0a94c',
    role: '低音 · 铜管',
  },
  'french-horn': {
    id: 'french-horn',
    name: '圆号',
    en: 'French Horn',
    sprite: 'assets/penguins3d/french-horn.png',
    aspect: 0.657,
    accent: '#f0b85a',
    role: '中音 · 铜管',
  },
  'drum-kit': {
    id: 'drum-kit',
    name: '爵士鼓',
    en: 'Drum Kit',
    sprite: 'assets/penguins3d/drum-kit.png',
    aspect: 1.009,
    accent: '#d97b54',
    role: '节拍 · 打击乐',
  },
  oboe: {
    id: 'oboe',
    name: '双簧管',
    en: 'Oboe',
    sprite: 'assets/penguins3d/oboe.png',
    aspect: 0.604,
    accent: '#d6b67c',
    role: '副旋律 · 木管',
  },
  violin: {
    id: 'violin',
    name: '小提琴',
    en: 'Violin',
    sprite: 'assets/penguins3d/violin.png',
    aspect: 0.869,
    accent: '#e69b53',
    role: '华彩 · 弦乐',
  },
  cello: {
    id: 'cello',
    name: '大提琴',
    en: 'Cello',
    sprite: 'assets/penguins3d/cello.png',
    aspect: 0.731,
    accent: '#c98642',
    role: '低音 · 弦乐',
  },
  piano: {
    id: 'piano',
    name: '钢琴',
    en: 'Piano',
    sprite: 'assets/penguins3d/piano.png',
    aspect: 0.873,
    accent: '#e5be78',
    role: '伴奏 · 键盘',
  },
  'snare-drum': {
    id: 'snare-drum',
    name: '小军鼓',
    en: 'Snare Drum',
    sprite: 'assets/penguins3d/snare-drum.png',
    aspect: 0.733,
    accent: '#d69054',
    role: '进行曲 · 打击乐',
  },
  guzheng: {
    id: 'guzheng',
    name: '古筝',
    en: 'Guzheng',
    sprite: 'assets/penguins3d/guzheng.png',
    aspect: 0.959,
    accent: '#8edbc1',
    role: '弹拨',
  },
  erhu: {
    id: 'erhu',
    name: '二胡',
    en: 'Erhu',
    sprite: 'assets/penguins3d/erhu.png',
    aspect: 0.754,
    accent: '#dc9562',
    role: '拉弦',
  },
  pipa: {
    id: 'pipa',
    name: '琵琶',
    en: 'Pipa',
    sprite: 'assets/penguins3d/pipa.png',
    aspect: 0.723,
    accent: '#ecc370',
    role: '弹拨',
  },
  saxophone: {
    id: 'saxophone',
    name: '萨克斯',
    en: 'Saxophone',
    sprite: 'assets/penguins3d/saxophone.png',
    aspect: 0.61,
    accent: '#d9aa51',
    role: '木管',
  },
  trumpet: {
    id: 'trumpet',
    name: '小号',
    en: 'Trumpet',
    sprite: 'assets/penguins3d/trumpet.png',
    aspect: 0.777,
    accent: '#f3cb66',
    role: '铜管',
  },
  marimba: {
    id: 'marimba',
    name: '马林巴',
    en: 'Marimba',
    sprite: 'assets/penguins3d/marimba.png',
    aspect: 0.779,
    accent: '#c98363',
    role: '键盘打击乐',
  },
};

export function getPenguinSprite(instrumentId) {
  return (INSTRUMENTS[instrumentId] || INSTRUMENTS.flute).sprite;
}

export const AVATAR_OPTIONS = [
  { id: 'flute', label: '长笛绅士', sprite: 'assets/penguins3d/flute.png' },
  { id: 'clarinet', label: '单簧管乐手', sprite: 'assets/penguins3d/clarinet.png' },
  { id: 'trombone', label: '铜管长号', sprite: 'assets/penguins3d/trombone.png' },
  { id: 'french-horn', label: '金色圆号', sprite: 'assets/penguins3d/french-horn.png' },
  { id: 'drum-kit', label: '节奏爵士鼓', sprite: 'assets/penguins3d/drum-kit.png' },
  { id: 'oboe', label: '木管双簧管', sprite: 'assets/penguins3d/oboe.png' },
  { id: 'violin', label: '首席小提琴', sprite: 'assets/penguins3d/violin.png' },
  { id: 'cello', label: '深沉大提琴', sprite: 'assets/penguins3d/cello.png' },
  { id: 'piano', label: '优雅钢琴家', sprite: 'assets/penguins3d/piano.png' },
  { id: 'snare-drum', label: '进行曲军鼓', sprite: 'assets/penguins3d/snare-drum.png' },
  { id: 'guzheng', label: '古筝乐手', sprite: INSTRUMENTS.guzheng.sprite },
  { id: 'erhu', label: '二胡乐手', sprite: INSTRUMENTS.erhu.sprite },
  { id: 'pipa', label: '琵琶乐手', sprite: INSTRUMENTS.pipa.sprite },
  { id: 'saxophone', label: '萨克斯乐手', sprite: INSTRUMENTS.saxophone.sprite },
  { id: 'trumpet', label: '小号乐手', sprite: INSTRUMENTS.trumpet.sprite },
  { id: 'marimba', label: '马林巴乐手', sprite: INSTRUMENTS.marimba.sprite },
];

// Stage customization: 4 zero-clipping procedural Hit FX styles (identical IDs & prices across Web & Godot).
export const CONDUCTOR_SKINS = [
  { id: 'skin_classic', name: '经典黑领带', price: 0, desc: '原味高雅人士企鹅：黑礼帽、方墨镜、纤细黑领带' },
  { id: 'skin_maestro_cape', name: '星空指挥披风', price: 60, desc: '深蓝鎏金指挥披风与酒红衬里，挥棒统领全团' },
  { id: 'skin_vienna_tux', name: '维也纳燕尾服', price: 85, desc: '经典黑金燕尾礼服配绯红领结与胸花' },
  { id: 'skin_guofeng', name: '青瓷鎏金长衫', price: 110, desc: '江南青瓷云纹对襟长衫配玉佩，演绎国风雅韵' },
  { id: 'skin_royal_gold', name: '皇家鎏金礼装', price: 140, desc: '象牙白金线礼服配金色肩章绶带，殿堂荣耀' },
  { id: 'skin_midnight_jazz', name: '午夜星爵西装', price: 170, desc: '午夜紫星辉亮片西装配冰蓝领带，霓虹焦点' },
];

export function getSkinById(id) {
  return CONDUCTOR_SKINS.find(item => item.id === id) || CONDUCTOR_SKINS[0];
}

export const BACK_ORNAMENTS = [
  { id: 'back_none', name: '素净无饰', price: 0, desc: '保留纯粹经典的剪影轮廓' },
  { id: 'back_crest', name: '金桂乐章纹章', price: 50, desc: '金桂花环与五线徽记在身后绽放，零遮挡' },
  { id: 'back_wings', name: '星辉交响羽翼', price: 90, desc: '对称展翼的星辉光羽，随演奏节拍律动' },
  { id: 'back_ink_fan', name: '水墨丹青扇轮', price: 110, desc: '东方折叠金扇与淡青水墨晕染' },
  { id: 'back_astrolabe', name: '巴洛克星盘', price: 140, desc: '精密旋转的鎏金黄道星盘光轮' },
];

export function getBackById(id) {
  return BACK_ORNAMENTS.find(item => item.id === id) || BACK_ORNAMENTS[0];
}

export const STAGE_PODIUMS = [
  { id: 'podium_star', name: '星空鎏金台', price: 0, desc: '经典午夜蓝金边交响独奏台座' },
  { id: 'podium_vienna', name: '维也纳大理石台', price: 65, desc: '象牙大理石纹与绯红丝绒地毯台座' },
  { id: 'podium_celadon', name: '青瓷莲纹玉台', price: 95, desc: '温润青瓷玉盘与鎏金莲瓣底座' },
  { id: 'podium_prism', name: '星轨棱镜台', price: 125, desc: '赛博极光霓虹声浪环绕台座' },
];

export function getPodiumById(id) {
  return STAGE_PODIUMS.find(item => item.id === id) || STAGE_PODIUMS[0];
}

export const HIT_EFFECTS = [
  {
    id: 'fx_prism',
    name: '星辉棱镜',
    price: 0,
    color: '#61deff',
    secondary: '#ff70bf',
    desc: '冰蓝与玫粉水晶光柱、双层星芒与棱镜碎片爆闪',
  },
  {
    id: 'fx_gold_notes',
    name: '金色乐章',
    price: 50,
    color: '#ffd670',
    secondary: '#fff5d1',
    desc: '击打迸发鎏金音符粒子、暖金五线波纹与香槟光柱',
  },
  {
    id: 'fx_petal',
    name: '绯红花雨',
    price: 75,
    color: '#ff6b8f',
    secondary: '#ffc77a',
    desc: '歌剧院绯红玫瑰花瓣、暖金星火与红金双环冲击波',
  },
  {
    id: 'fx_celestial',
    name: '银河星爆',
    price: 100,
    color: '#8accff',
    secondary: '#c28fff',
    desc: '璀璨星轨双环、极光彗星拖尾与钻石四角星爆',
  },
];

export const PERFORMANCE_THEMES = [
  {
    id: 'theme_classic',
    name: '金色大厅',
    price: 0,
    accent: '#f4c96b',
    secondary: '#9fd4ff',
    hold: '#f2728b',
    laneBg: '#16100c',
    desc: '经典维也纳暖金木纹剧场光韵',
  },
  {
    id: 'theme_swan',
    name: '月光天鹅',
    price: 60,
    accent: '#90d8ff',
    secondary: '#e0f2ff',
    hold: '#c3a4ff',
    laneBg: '#0c1424',
    desc: '幽蓝星夜映衬银辉冰晶音符',
  },
  {
    id: 'theme_crimson',
    name: '绯红歌剧',
    price: 80,
    accent: '#ff8b78',
    secondary: '#ffd18a',
    hold: '#ff4d6d',
    laneBg: '#1f0b12',
    desc: '天鹅绒红幕与暖琥珀华彩光泽',
  },
  {
    id: 'theme_jade',
    name: '青瓷茉莉',
    price: 100,
    accent: '#7ee8c4',
    secondary: '#e6f7b0',
    hold: '#ffd275',
    laneBg: '#0a1b18',
    desc: '江南青瓷玉色交织雅致金韵',
  },
];

export const STAGE_AURAS = [
  {
    id: 'aura_none',
    name: '素雅聚光',
    price: 0,
    color: '#f4c96b',
    desc: '经典暖金舞台顶光柔和烘托',
  },
  {
    id: 'aura_staff',
    name: '金色音符环',
    price: 45,
    color: '#f5ce74',
    desc: '金色五线乐环与律动音符环绕企鹅',
  },
  {
    id: 'aura_starlight',
    name: '星辉礼赞',
    price: 75,
    color: '#9bd8ff',
    desc: '璀璨星辰光束随演奏节拍绽放',
  },
  {
    id: 'aura_baroque',
    name: '殿堂金芒',
    price: 100,
    color: '#ffd670',
    desc: '巴洛克放射金轮与暖金光尘加冕独奏舞台',
  },
];

export const DEFAULT_SETTINGS = {
  audioOffsetMs: 0,
  scrollSpeed: 1.0,
  volume: 0.85,
  muted: false,
};

export function getHitFxById(id) {
  return HIT_EFFECTS.find((f) => f.id === id) || HIT_EFFECTS[0];
}

export function getThemeById(id) {
  return PERFORMANCE_THEMES.find((t) => t.id === id) || PERFORMANCE_THEMES[0];
}

export function getAuraById(id) {
  return STAGE_AURAS.find((a) => a.id === id) || STAGE_AURAS[0];
}

export const TASKS = [
  {
    id: 'first_play',
    title: '通关任意声部',
    reward: 30,
    icon: 'assets/art/levels.webp',
    target: 1,
    getProgress: (state) => Math.max(state.playsPassed || 0, countUnlockedParts(state) > 0 ? 1 : 0),
  },
  {
    id: 'unlock_part',
    title: '通关两个不同声部',
    reward: 35,
    icon: 'assets/art/friends.webp',
    target: 2,
    getProgress: (state) => countUnlockedParts(state),
  },
  {
    id: 'finish_piece',
    title: '通关一首曲子的全部声部',
    reward: 50,
    icon: 'assets/art/medal.webp',
    target: 1,
    getProgress: (state) => countCompletedPieces(state),
  },
  {
    id: 'equip_costume',
    title: '更换一次打击特效、演出皮肤或光环',
    reward: 30,
    icon: 'assets/art/costumes.webp',
    target: 1,
    getProgress: (state) => {
      const customFx = state.equippedHitFx && state.equippedHitFx !== 'fx_prism';
      const customTheme = state.equippedTheme && state.equippedTheme !== 'theme_classic';
      const customAura = state.equippedAura && state.equippedAura !== 'aura_none';
      return state.hasCustomizedStage || customFx || customTheme || customAura ? 1 : 0;
    },
  },
  {
    id: 'combo_12',
    title: '单场达到 12 连击',
    reward: 40,
    icon: 'assets/art/tasks.webp',
    target: 12,
    getProgress: (state) => Math.min(12, state.bestCombo || 0),
  },
  {
    id: 'three_stars',
    title: '任意声部获得三星',
    reward: 60,
    icon: 'assets/art/medal.webp',
    target: 1,
    getProgress: (state) => countThreeStarParts(state),
  },
  {
    id: 'master_clear',
    title: '完成一次大师挑战通关',
    reward: 80,
    icon: 'assets/art/medal.webp',
    target: 1,
    getProgress: (state) => Object.keys(state.partMasterCleared || {}).length,
  },
  {
    id: 'full_combo',
    title: '达成一次全连（FULL COMBO）',
    reward: 80,
    icon: 'assets/art/tasks.webp',
    target: 1,
    getProgress: (state) => state.fullComboClears || 0,
  },
  {
    id: 'accent_20',
    title: '累计命中 20 个黄金华彩重音',
    reward: 70,
    icon: 'assets/art/levels.webp',
    target: 20,
    getProgress: (state) => state.accentHitsTotal || 0,
  },
  {
    id: 'collector_6',
    title: '收藏 6 件装扮或舞台定制',
    reward: 90,
    icon: 'assets/art/costumes.webp',
    target: 6,
    getProgress: (state) => countOwnedCustomItems(state),
  },
  {
    id: 'six_pieces',
    title: '通关六首曲子的全部声部',
    reward: 120,
    icon: 'assets/art/friends.webp',
    target: 6,
    getProgress: (state) => countCompletedPieces(state),
  },
  {
    id: 'all_perfect',
    title: '达成一次全完美（ALL PERFECT）',
    reward: 150,
    icon: 'assets/art/medal.webp',
    target: 1,
    getProgress: (state) => state.allPerfectClears || 0,
  },
];

// Helper: MIDI note name to frequency
const NOTE_SEMITONES = {
  C: 0, 'C#': 1, Db: 1, D: 2, 'D#': 3, Eb: 3, E: 4,
  F: 5, 'F#': 6, Gb: 6, G: 7, 'G#': 8, Ab: 8, A: 9, 'A#': 10, Bb: 10, B: 11,
};

const PERCUSSION_TOKENS = new Set(['KICK', 'SNARE', 'HIHAT', 'CRASH', 'RIM', 'FLAM', 'ROLL']);

export function noteToFreq(noteStr) {
  if (!noteStr || noteStr === 'R') return 0;
  if (PERCUSSION_TOKENS.has(noteStr)) return 1;
  const m = /^([A-G][#b]?)(-?\d)$/.exec(noteStr);
  if (!m) return 440;
  const semi = NOTE_SEMITONES[m[1]];
  const oct = parseInt(m[2], 10);
  const midi = (oct + 1) * 12 + semi;
  return 440 * Math.pow(2, (midi - 69) / 12);
}

export function noteNotation(dur) {
  if (dur <= 0.35) return 'sixteenth';
  if (dur <= 0.65) return 'eighth';
  if (dur <= 0.85) return 'dotted_eighth';
  if (dur < 1.45) return 'quarter';
  if (dur < 1.85) return 'dotted_quarter';
  if (dur < 2.75) return 'half';
  if (dur < 3.5) return 'dotted_half';
  return 'whole';
}

// Convert compact score tuples [pitch, beat, dur, lane, accent?, extra?] into full note objects.
// dur <= 0.65 => 'eighth' (short tap), 0.65 < dur < 1.5 => 'quarter' (tap), dur >= 1.5 => 'half' (hold & release)
// extra may specify { special: 'trill', trillHits: 3 } or { special: 'gliss', glissTo: 3 }.
function buildTrack(tuples) {
  return tuples.map(([pitch, beat, dur, lane, accent = false, extra = null], idx) => {
    const special = extra?.special || null;
    const noteType = special ? special : (dur <= 0.65 ? 'eighth' : dur >= 1.5 ? 'half' : 'quarter');
    const note = {
      id: idx,
      pitch,
      freq: noteToFreq(pitch),
      beat,
      dur,
      lane: lane % 4,
      noteType,
      accent: Boolean(accent),
      notation: noteNotation(dur),
      isHold: !special && noteType === 'half',
    };
    if (special === 'trill') {
      note.special = 'trill';
      note.trillHits = Math.max(2, Number(extra.trillHits) || 3);
    } else if (special === 'gliss') {
      note.special = 'gliss';
      note.glissTo = Math.max(0, Math.min(3, Number(extra.glissTo) || 0));
    }
    return note;
  });
}

export const CONCERT_TOURS = [
  {
    id: 'tour_vienna',
    name: '维也纳经典序曲巡演',
    subtitle: '从童谣启程，直抵命运穹顶',
    difficulty: 1,
    difficultyLabel: '入门',
    reward: 120,
    badge: '金厅序曲徽章',
    accent: '#ffda87',
    pieces: ['twinkle', 'ode_to_joy', 'fate'],
  },
  {
    id: 'tour_guofeng',
    name: '东方国风雅韵巡演',
    subtitle: '水墨月夜，筝箫二胡共鸣',
    difficulty: 2,
    difficultyLabel: '进阶',
    reward: 180,
    badge: '青花国韵徽章',
    accent: '#7be8d0',
    pieces: ['clouds', 'jasmine_flower', 'butterfly'],
  },
  {
    id: 'tour_virtuoso',
    name: '殿堂大师炫技巡演',
    subtitle: '三首疾风名篇，加冕首席荣誉',
    difficulty: 3,
    difficultyLabel: '大师',
    reward: 260,
    badge: '黄金首席徽章',
    accent: '#ff9c4d',
    pieces: ['turkish_march', 'ambush', 'hungarian'],
  },
];

export function getTourById(id) {
  return CONCERT_TOURS.find((t) => t.id === id) || CONCERT_TOURS[0];
}

// ============================================================================
// 16 Concert Pieces with Aligned Multi-Instrument Split Parts
// Every part within a piece starts aligned at beat 2, shares the same BPM,
// shares the same totalBeats length, and has its own genuine orchestral line.
// ============================================================================
export const PIECES = [
  // 1. 小星星: flute, clarinet
  {
    id: 'twinkle',
    number: 1,
    title: '小星星',
    subtitle: '莫扎特变奏主题 · C大调',
    bpm: 108,
    totalBeats: 34,
    difficulty: 1,
    difficultyLabel: '入门',
    themeColor: '#f4c96b',
    themeBg: '#23170b',
    instruments: ['flute', 'clarinet'],
    tracks: {
      flute: buildTrack([
        ['C5', 2, 1, 0], ['C5', 3, 1, 0], ['G5', 4, 1, 2], ['G5', 5, 1, 2],
        ['A5', 6, 1, 3], ['A5', 7, 1, 3], ['G5', 8, 2, 2],
        ['F5', 10, 1, 1], ['F5', 11, 0.5, 1], ['E5', 11.5, 0.5, 0],
        ['E5', 12, 1, 0], ['D5', 13, 1, 1], ['D5', 14, 0.5, 1], ['E5', 14.5, 0.5, 2], ['C5', 15, 2, 0],

        ['G5', 18, 1, 3], ['G5', 19, 1, 3], ['F5', 20, 1, 2], ['F5', 21, 1, 2],
        ['E5', 22, 1, 1], ['E5', 23, 0.5, 1], ['F5', 23.5, 0.5, 2], ['D5', 24, 2, 1],

        ['C5', 26, 1, 0], ['C5', 27, 1, 0], ['G5', 28, 0.5, 2], ['A5', 28.5, 0.5, 3],
        ['G5', 29, 1, 2], ['F5', 30, 1, 1], ['E5', 31, 0.5, 0], ['D5', 31.5, 0.5, 1], ['C5', 32, 2, 0],
      ]),
      clarinet: buildTrack([
        ['C4', 2, 2, 0], ['E4', 4, 1, 1], ['G4', 5, 1, 2],
        ['F4', 6, 1, 2], ['A4', 7, 1, 3], ['E4', 8, 2, 1],
        ['D4', 10, 1, 1], ['F4', 11, 1, 2], ['C4', 12, 1, 0], ['G3', 13, 1, 0],
        ['B3', 14, 0.5, 1], ['D4', 14.5, 0.5, 2], ['C4', 15, 2, 0],

        ['E4', 18, 1, 2], ['C4', 19, 1, 0], ['D4', 20, 1, 1], ['B3', 21, 1, 0],
        ['C4', 22, 1, 1], ['E4', 23, 1, 2], ['G4', 24, 2, 3],

        ['E4', 26, 1, 1], ['G4', 27, 1, 2], ['E4', 28, 1, 1], ['C4', 29, 1, 0],
        ['D4', 30, 1, 1], ['G4', 31, 0.5, 3], ['F4', 31.5, 0.5, 2], ['E4', 32, 2, 1],
      ]),
    },
  },

  // 2. 欢乐颂: flute, clarinet, trombone
  {
    id: 'ode',
    number: 2,
    title: '欢乐颂',
    subtitle: '贝多芬第九交响曲 · C大调',
    bpm: 114,
    totalBeats: 34,
    difficulty: 1,
    difficultyLabel: '入门',
    themeColor: '#e8a54c',
    themeBg: '#25150a',
    instruments: ['flute', 'clarinet', 'trombone'],
    tracks: {
      flute: buildTrack([
        ['E5', 2, 1, 1], ['E5', 3, 1, 1], ['F5', 4, 1, 2], ['G5', 5, 1, 3],
        ['G5', 6, 1, 3], ['F5', 7, 1, 2], ['E5', 8, 1, 1], ['D5', 9, 1, 0],
        ['C5', 10, 1, 0], ['C5', 11, 1, 0], ['D5', 12, 1, 1], ['E5', 13, 1, 2],
        ['E5', 14, 1.5, 2], ['D5', 15.5, 0.5, 1], ['D5', 16, 2, 1],

        ['E5', 18, 1, 1], ['E5', 19, 1, 1], ['F5', 20, 1, 2], ['G5', 21, 1, 3],
        ['G5', 22, 1, 3], ['F5', 23, 1, 2], ['E5', 24, 1, 1], ['D5', 25, 1, 0],
        ['C5', 26, 1, 0], ['C5', 27, 1, 0], ['D5', 28, 0.5, 1], ['E5', 28.5, 0.5, 2],
        ['E5', 29, 1, 2], ['D5', 30, 1.5, 1], ['C5', 31.5, 0.5, 0], ['C5', 32, 2, 0],
      ]),
      clarinet: buildTrack([
        ['C4', 2, 2, 0], ['D4', 4, 1, 1], ['E4', 5, 1, 2],
        ['E4', 6, 1, 2], ['D4', 7, 1, 1], ['C4', 8, 1, 0], ['B3', 9, 1, 0],
        ['C4', 10, 1, 0], ['E4', 11, 1, 1], ['F4', 12, 1, 2], ['G4', 13, 1, 3],
        ['G4', 14, 1, 3], ['F4', 15, 1, 2], ['G4', 16, 2, 3],

        ['C4', 18, 1, 0], ['G4', 19, 1, 3], ['A4', 20, 1, 3], ['E4', 21, 1, 2],
        ['E4', 22, 1, 2], ['D4', 23, 1, 1], ['C4', 24, 1, 0], ['B3', 25, 1, 0],
        ['A3', 26, 1, 0], ['C4', 27, 1, 1], ['F4', 28, 1, 2], ['G4', 29, 1, 3],
        ['F4', 30, 1, 2], ['D4', 31, 0.5, 1], ['G4', 31.5, 0.5, 3], ['E4', 32, 2, 2],
      ]),
      trombone: buildTrack([
        ['C3', 2, 2, 0], ['G2', 4, 2, 1],
        ['C3', 6, 2, 2], ['G2', 8, 2, 1],
        ['A2', 10, 2, 0], ['F2', 12, 2, 1],
        ['G2', 14, 2, 2], ['G2', 16, 2, 3],

        ['C3', 18, 2, 0], ['G2', 20, 2, 1],
        ['C3', 22, 1, 2], ['B2', 23, 1, 1], ['A2', 24, 1, 0], ['G2', 25, 1, 1],
        ['F2', 26, 2, 1], ['D2', 28, 2, 2],
        ['G2', 30, 2, 3], ['C3', 32, 2, 0],
      ]),
    },
  },

  // 3. 铃儿响叮当: flute, french-horn, trombone
  {
    id: 'jingle',
    number: 3,
    title: '铃儿响叮当',
    subtitle: '冬日雪橇圆舞 · C大调',
    bpm: 126,
    totalBeats: 34,
    difficulty: 1,
    difficultyLabel: '入门',
    themeColor: '#68c89c',
    themeBg: '#0c2018',
    instruments: ['flute', 'french-horn', 'trombone'],
    tracks: {
      flute: buildTrack([
        ['E5', 2, 1, 1], ['E5', 3, 1, 1], ['E5', 4, 2, 2],
        ['E5', 6, 1, 1], ['E5', 7, 1, 1], ['E5', 8, 2, 2],
        ['E5', 10, 1, 1], ['G5', 11, 1, 3], ['C5', 12, 1.5, 0], ['D5', 13.5, 0.5, 1], ['E5', 14, 2, 2],

        ['F5', 18, 1, 2], ['F5', 19, 1, 2], ['F5', 20, 1.5, 2], ['F5', 21.5, 0.5, 2],
        ['F5', 22, 1, 2], ['E5', 23, 1, 1], ['E5', 24, 0.5, 1], ['E5', 24.5, 0.5, 1],
        ['E5', 25, 1, 1], ['G5', 26, 1, 3], ['G5', 27, 1, 3], ['F5', 28, 1, 2],
        ['D5', 29, 1, 1], ['E5', 30, 0.5, 2], ['D5', 30.5, 0.5, 1], ['C5', 32, 2, 0],
      ]),
      'french-horn': buildTrack([
        ['C4', 2, 1, 0], ['G4', 3, 1, 2], ['C4', 4, 2, 1],
        ['C4', 6, 1, 0], ['G4', 7, 1, 2], ['E4', 8, 2, 2],
        ['G4', 10, 1, 3], ['E4', 11, 1, 2], ['E4', 12, 1, 1], ['G4', 13, 1, 3], ['C5', 14, 2, 3],

        ['A4', 18, 1, 2], ['F4', 19, 1, 1], ['A4', 20, 2, 2],
        ['G4', 22, 1, 3], ['E4', 23, 1, 1], ['G4', 24, 1, 3], ['C4', 25, 1, 0],
        ['B4', 26, 1, 3], ['G4', 27, 1, 2], ['A4', 28, 1, 2], ['F4', 29, 1, 1],
        ['G4', 30, 1, 2], ['G4', 31, 1, 3], ['E4', 32, 2, 1],
      ]),
      trombone: buildTrack([
        ['C3', 2, 2, 0], ['G2', 4, 2, 1],
        ['C3', 6, 2, 0], ['G2', 8, 2, 1],
        ['C3', 10, 2, 2], ['G2', 12, 2, 1], ['C3', 14, 2, 0],

        ['F2', 18, 2, 1], ['F2', 20, 2, 2],
        ['C3', 22, 2, 0], ['C3', 24, 2, 1],
        ['G2', 26, 2, 2], ['G2', 28, 2, 3],
        ['G2', 30, 1, 2], ['B2', 31, 1, 3], ['C3', 32, 2, 0],
      ]),
    },
  },

  // 4. 拉德茨基进行曲: flute, clarinet, trombone, drum-kit
  {
    id: 'radetzky',
    number: 4,
    title: '拉德茨基进行曲',
    subtitle: '约翰·施特劳斯 · D大调',
    bpm: 124,
    totalBeats: 34,
    difficulty: 2,
    difficultyLabel: '进阶',
    themeColor: '#e8685c',
    themeBg: '#270e10',
    instruments: ['flute', 'clarinet', 'trombone', 'drum-kit'],
    tracks: {
      flute: buildTrack([
        ['F#5', 2, 0.5, 2], ['F#5', 2.5, 0.5, 2], ['F#5', 3, 1, 2],
        ['E5', 4, 0.5, 1], ['D5', 4.5, 0.5, 0], ['C#5', 5, 1, 0],
        ['B4', 6, 0.5, 0], ['C#5', 6.5, 0.5, 1], ['D5', 7, 1, 1], ['A4', 8, 2, 0],

        ['F#5', 10, 0.5, 2], ['F#5', 10.5, 0.5, 2], ['G5', 11, 1, 3],
        ['F#5', 12, 0.5, 2], ['E5', 12.5, 0.5, 1], ['D5', 13, 1, 0],
        ['E5', 14, 1, 1], ['A5', 15, 1, 3], ['A5', 16, 2, 3],

        ['D5', 18, 0.5, 0], ['E5', 18.5, 0.5, 1], ['F#5', 19, 1, 2],
        ['G5', 20, 0.5, 3], ['F#5', 20.5, 0.5, 2], ['E5', 21, 1, 1],
        ['F#5', 22, 1, 2], ['D5', 23, 1, 0], ['A5', 24, 2, 3],

        ['G5', 26, 0.5, 3], ['F#5', 26.5, 0.5, 2], ['E5', 27, 1, 1],
        ['F#5', 28, 0.5, 2], ['E5', 28.5, 0.5, 1], ['D5', 29, 1, 0],
        ['E5', 30, 1, 1], ['C#5', 31, 1, 0], ['D5', 32, 2, 1],
      ]),
      clarinet: buildTrack([
        ['D4', 2, 1, 0], ['A4', 3, 1, 2], ['G4', 4, 1, 1], ['E4', 5, 1, 0],
        ['F#4', 6, 1, 1], ['A4', 7, 1, 2], ['F#4', 8, 2, 1],
        ['D4', 10, 1, 0], ['B4', 11, 1, 3], ['A4', 12, 1, 2], ['F#4', 13, 1, 1],
        ['G4', 14, 1, 2], ['E4', 15, 1, 1], ['C#5', 16, 2, 3],

        ['F#4', 18, 1, 1], ['A4', 19, 1, 2], ['B4', 20, 1, 3], ['G4', 21, 1, 2],
        ['A4', 22, 1, 2], ['F#4', 23, 1, 1], ['E4', 24, 2, 0],
        ['B4', 26, 1, 3], ['G4', 27, 1, 2], ['A4', 28, 1, 2], ['F#4', 29, 1, 1],
        ['G4', 30, 1, 2], ['E4', 31, 1, 0], ['F#4', 32, 2, 1],
      ]),
      trombone: buildTrack([
        ['D3', 2, 1, 0], ['A2', 3, 1, 1], ['D3', 4, 1, 0], ['A2', 5, 1, 1],
        ['D3', 6, 1, 2], ['A2', 7, 1, 1], ['D3', 8, 2, 0],
        ['D3', 10, 1, 0], ['G2', 11, 1, 1], ['D3', 12, 1, 2], ['A2', 13, 1, 1],
        ['A2', 14, 1, 2], ['E2', 15, 1, 1], ['A2', 16, 2, 3],

        ['D3', 18, 2, 0], ['G2', 20, 2, 1],
        ['D3', 22, 2, 2], ['A2', 24, 2, 3],
        ['G2', 26, 2, 1], ['D3', 28, 2, 2],
        ['A2', 30, 1, 3], ['A2', 31, 1, 2], ['D3', 32, 2, 0],
      ]),
      'drum-kit': buildTrack([
        ['KICK', 2, 1, 0], ['SNARE', 3, 1, 2], ['KICK', 4, 1, 0], ['SNARE', 5, 1, 2],
        ['KICK', 6, 0.5, 0], ['HIHAT', 6.5, 0.5, 3], ['SNARE', 7, 1, 2], ['CRASH', 8, 2, 3],
        ['KICK', 10, 1, 0], ['SNARE', 11, 1, 2], ['KICK', 12, 1, 0], ['SNARE', 13, 1, 2],
        ['HIHAT', 14, 0.5, 3], ['SNARE', 14.5, 0.5, 2], ['SNARE', 15, 1, 1], ['CRASH', 16, 2, 3],

        ['KICK', 18, 1, 0], ['SNARE', 19, 1, 2], ['KICK', 20, 1, 0], ['SNARE', 21, 1, 2],
        ['KICK', 22, 0.5, 0], ['SNARE', 22.5, 0.5, 1], ['SNARE', 23, 1, 2], ['CRASH', 24, 2, 3],
        ['KICK', 26, 1, 0], ['SNARE', 27, 1, 2], ['KICK', 28, 1, 0], ['SNARE', 29, 1, 2],
        ['SNARE', 30, 0.5, 1], ['SNARE', 30.5, 0.5, 2], ['KICK', 31, 1, 0], ['CRASH', 32, 2, 3],
      ]),
    },
  },

  // 5. 四季·春: flute, oboe, violin, trombone
  {
    id: 'spring',
    number: 5,
    title: '四季·春',
    subtitle: '维瓦尔第协奏曲 · E大调',
    bpm: 118,
    totalBeats: 34,
    difficulty: 2,
    difficultyLabel: '进阶',
    themeColor: '#8bd674',
    themeBg: '#102111',
    instruments: ['flute', 'oboe', 'violin', 'trombone'],
    tracks: {
      flute: buildTrack([
        ['E5', 2, 1, 0], ['G#5', 3, 1, 2], ['G#5', 4, 1, 2], ['G#5', 5, 1, 2],
        ['F#5', 6, 0.5, 1], ['E5', 6.5, 0.5, 0], ['B5', 7, 2, 3],
        ['B5', 9, 0.5, 3], ['A5', 9.5, 0.5, 2], ['G#5', 10, 1, 2], ['G#5', 11, 1, 2],
        ['G#5', 12, 1, 2], ['F#5', 13, 0.5, 1], ['E5', 13.5, 0.5, 0], ['B5', 14, 2, 3],

        ['B5', 17, 0.5, 3], ['A5', 17.5, 0.5, 2], ['G#5', 18, 1, 2], ['A5', 19, 0.5, 3], ['B5', 19.5, 0.5, 3],
        ['A5', 20, 1, 2], ['G#5', 21, 1, 1], ['F#5', 22, 2, 1],
        ['E5', 25, 1, 0], ['G#5', 26, 0.5, 2], ['A5', 26.5, 0.5, 3], ['B5', 27, 1, 3],
        ['A5', 28, 1, 2], ['G#5', 29, 1, 1], ['F#5', 30, 1, 1], ['E5', 32, 2, 0],
      ]),
      oboe: buildTrack([
        ['B4', 2, 1, 0], ['E5', 3, 1, 2], ['E5', 4, 1, 2], ['B4', 5, 1, 1],
        ['A4', 6, 1, 0], ['G#4', 7, 2, 1],
        ['G#4', 10, 1, 1], ['B4', 11, 1, 2], ['E5', 12, 1, 3], ['D#5', 13, 1, 2], ['E5', 14, 2, 3],

        ['E5', 18, 1, 2], ['F#5', 19, 1, 3], ['E5', 20, 1, 2], ['B4', 21, 1, 1],
        ['B4', 22, 2, 1], ['G#4', 25, 1, 0], ['B4', 26, 1, 1], ['E5', 27, 1, 3],
        ['C#5', 28, 1, 2], ['B4', 29, 1, 1], ['A4', 30, 1, 0], ['G#4', 32, 2, 1],
      ]),
      violin: buildTrack([
        ['E5', 2, 0.5, 0], ['B4', 2.5, 0.5, 0], ['G#5', 3, 0.5, 2], ['E5', 3.5, 0.5, 1],
        ['G#5', 4, 1, 2], ['G#5', 5, 1, 2], ['F#5', 6, 0.5, 1], ['E5', 6.5, 0.5, 0], ['B5', 7, 2, 3],
        ['G#5', 10, 0.5, 2], ['B5', 10.5, 0.5, 3], ['G#5', 11, 1, 2], ['E5', 12, 1, 1],
        ['F#5', 13, 1, 1], ['G#5', 14, 2, 2],

        ['G#5', 18, 0.5, 1], ['A5', 18.5, 0.5, 2], ['B5', 19, 1, 3], ['A5', 20, 0.5, 2], ['G#5', 20.5, 0.5, 1],
        ['F#5', 21, 1, 1], ['D#5', 22, 2, 0],
        ['E5', 25, 0.5, 0], ['F#5', 25.5, 0.5, 1], ['G#5', 26, 1, 2], ['B5', 27, 1, 3],
        ['A5', 28, 1, 2], ['G#5', 29, 0.5, 1], ['F#5', 29.5, 0.5, 1], ['F#5', 30, 1, 1], ['E5', 32, 2, 0],
      ]),
      trombone: buildTrack([
        ['E3', 2, 2, 0], ['E3', 4, 2, 1],
        ['B2', 6, 1, 1], ['E3', 7, 2, 2],
        ['E3', 10, 2, 0], ['E3', 12, 2, 1], ['E3', 14, 2, 2],

        ['E3', 18, 2, 0], ['A2', 20, 2, 1],
        ['B2', 22, 2, 2], ['E3', 25, 2, 0],
        ['A2', 28, 2, 2], ['B2', 30, 2, 3], ['E3', 32, 2, 0],
      ]),
    },
  },

  // 6. 自新大陆: flute, clarinet, french-horn, trombone, drum-kit
  {
    id: 'newworld',
    number: 6,
    title: '自新大陆',
    subtitle: '德沃夏克第九交响曲 · 念故乡',
    bpm: 96,
    totalBeats: 32,
    difficulty: 2,
    difficultyLabel: '进阶',
    themeColor: '#d98c4a',
    themeBg: '#22130c',
    instruments: ['flute', 'clarinet', 'french-horn', 'trombone', 'drum-kit'],
    tracks: {
      flute: buildTrack([
        ['E5', 2, 1.5, 1], ['G5', 3.5, 0.5, 3], ['G5', 4, 2, 3],
        ['E5', 6, 1.5, 1], ['D5', 7.5, 0.5, 0], ['C5', 8, 2, 0],
        ['D5', 10, 1, 1], ['E5', 11, 1, 2], ['G5', 12, 1, 3], ['E5', 13, 1, 2], ['D5', 14, 2, 1],

        ['E5', 18, 1.5, 1], ['G5', 19.5, 0.5, 3], ['G5', 20, 2, 3],
        ['E5', 22, 1.5, 1], ['D5', 23.5, 0.5, 0], ['C5', 24, 2, 0],
        ['D5', 26, 1, 1], ['E5', 27, 1, 2], ['D5', 28, 1.5, 1], ['C5', 29.5, 0.5, 0], ['C5', 30, 2, 0],
      ]),
      clarinet: buildTrack([
        ['C4', 2, 2, 0], ['E4', 4, 2, 2],
        ['G4', 6, 1, 3], ['F4', 7, 1, 2], ['E4', 8, 2, 1],
        ['F4', 10, 1, 2], ['G4', 11, 1, 3], ['E4', 12, 2, 1], ['G4', 14, 2, 2],

        ['C4', 18, 2, 0], ['E4', 20, 2, 2],
        ['C4', 22, 1, 0], ['B3', 23, 1, 0], ['A3', 24, 2, 0],
        ['F4', 26, 1, 2], ['G4', 27, 1, 3], ['F4', 28, 1, 2], ['D4', 29, 1, 1], ['E4', 30, 2, 1],
      ]),
      'french-horn': buildTrack([
        ['G4', 2, 2, 2], ['C5', 4, 2, 3],
        ['G4', 6, 2, 2], ['G4', 8, 2, 1],
        ['A4', 10, 2, 2], ['G4', 12, 2, 1], ['G4', 14, 2, 2],

        ['G4', 18, 2, 2], ['C5', 20, 2, 3],
        ['G4', 22, 2, 2], ['E4', 24, 2, 0],
        ['A4', 26, 2, 3], ['G4', 28, 2, 2], ['G4', 30, 2, 1],
      ]),
      trombone: buildTrack([
        ['C3', 2, 2, 0], ['C3', 4, 2, 1],
        ['G2', 6, 2, 1], ['C3', 8, 2, 0],
        ['F2', 10, 2, 1], ['C3', 12, 2, 2], ['G2', 14, 2, 3],

        ['C3', 18, 2, 0], ['C3', 20, 2, 1],
        ['G2', 22, 2, 2], ['A2', 24, 2, 1],
        ['F2', 26, 2, 2], ['G2', 28, 2, 3], ['C3', 30, 2, 0],
      ]),
      'drum-kit': buildTrack([
        ['KICK', 2, 2, 0], ['HIHAT', 4, 1, 3], ['SNARE', 5, 1, 2],
        ['KICK', 6, 2, 0], ['CRASH', 8, 2, 3],
        ['KICK', 10, 1, 0], ['SNARE', 11, 1, 2], ['KICK', 12, 1, 0], ['SNARE', 13, 1, 2], ['CRASH', 14, 2, 3],

        ['KICK', 18, 2, 0], ['HIHAT', 20, 1, 3], ['SNARE', 21, 1, 2],
        ['KICK', 22, 2, 0], ['CRASH', 24, 2, 3],
        ['KICK', 26, 1, 0], ['SNARE', 27, 1, 2], ['KICK', 28, 1, 0], ['SNARE', 29, 1, 2], ['CRASH', 30, 2, 3],
      ]),
    },
  },

  // 7. 卡农 (Pachelbel's Canon in D): violin, cello, flute
  {
    id: 'canon',
    number: 7,
    title: '卡农',
    subtitle: '帕赫贝尔 · D大调弦乐与长笛',
    bpm: 92,
    totalBeats: 36,
    difficulty: 2,
    difficultyLabel: '进阶',
    themeColor: '#e2b66c',
    themeBg: '#21180d',
    instruments: ['violin', 'cello', 'flute'],
    tracks: {
      // Violin leads the iconic descending Canon theme & baroque eighth-note variations
      violin: buildTrack([
        // Cycle 1: Classic noble sustained theme (beats 2..18)
        ['F#5', 2, 2, 3], ['E5', 4, 2, 2], ['D5', 6, 2, 1], ['C#5', 8, 2, 0],
        ['B4', 10, 2, 0], ['A4', 12, 2, 1], ['B4', 14, 2, 2], ['C#5', 16, 2, 3],
        // Cycle 2: Flowing quarter & eighth-note baroque variation (beats 18..34)
        ['D5', 18, 1, 1], ['F#5', 19, 1, 3], ['A5', 20, 1, 3], ['G5', 21, 0.5, 2], ['F#5', 21.5, 0.5, 2],
        ['F#5', 22, 1, 2], ['D5', 23, 1, 1], ['F#5', 24, 0.5, 2], ['E5', 24.5, 0.5, 1], ['D5', 25, 1, 1],
        ['B4', 26, 1, 0], ['D5', 27, 1, 1], ['A4', 28, 1, 0], ['F#5', 29, 1, 3],
        ['G5', 30, 0.5, 3], ['F#5', 30.5, 0.5, 2], ['E5', 31, 0.5, 1], ['D5', 31.5, 0.5, 0],
        ['E5', 32, 1, 1], ['C#5', 33, 1, 0], ['D5', 34, 2, 1],
      ]),
      // Cello plays the timeless 8-note ground bass (D-A-B-F#-G-D-G-A) twice + final D cadence
      cello: buildTrack([
        ['D3', 2, 2, 0], ['A2', 4, 2, 1], ['B2', 6, 2, 2], ['F#2', 8, 2, 1],
        ['G2', 10, 2, 2], ['D2', 12, 2, 0], ['G2', 14, 2, 2], ['A2', 16, 2, 3],

        ['D3', 18, 1, 0], ['F#3', 19, 1, 1], ['A2', 20, 1, 1], ['E3', 21, 1, 2],
        ['B2', 22, 1, 2], ['D3', 23, 1, 3], ['F#2', 24, 1, 1], ['C#3', 25, 1, 2],
        ['G2', 26, 1, 2], ['B2', 27, 1, 3], ['D2', 28, 1, 0], ['A2', 29, 1, 1],
        ['G2', 30, 1, 2], ['B2', 31, 1, 2], ['A2', 32, 2, 3], ['D3', 34, 2, 0],
      ]),
      // Flute weaves the canonical upper-voice imitation & luminous baroque filigree
      flute: buildTrack([
        ['D5', 2, 2, 1], ['C#5', 4, 2, 0], ['D5', 6, 1, 1], ['F#5', 7, 1, 2], ['A5', 8, 2, 3],
        ['G5', 10, 1, 2], ['B5', 11, 1, 3], ['A5', 12, 1, 3], ['F#5', 13, 1, 2],
        ['G5', 14, 1, 2], ['D5', 15, 1, 1], ['E5', 16, 1, 1], ['A5', 17, 1, 3],

        ['F#5', 18, 0.5, 2], ['G5', 18.5, 0.5, 3], ['A5', 19, 1, 3], ['E5', 20, 0.5, 1], ['F#5', 20.5, 0.5, 2], ['G5', 21, 1, 2],
        ['D5', 22, 0.5, 1], ['E5', 22.5, 0.5, 1], ['F#5', 23, 1, 2], ['C#5', 24, 1, 0], ['A5', 25, 1, 3],
        ['B5', 26, 0.5, 3], ['A5', 26.5, 0.5, 3], ['G5', 27, 1, 2], ['F#5', 28, 0.5, 2], ['E5', 28.5, 0.5, 1], ['D5', 29, 1, 1],
        ['B4', 30, 1, 0], ['G5', 31, 1, 3], ['A5', 32, 1, 3], ['G5', 33, 1, 2], ['F#5', 34, 2, 2],
      ]),
    },
  },

  // 8. 致爱丽丝 (Für Elise, Beethoven): piano, flute, violin
  {
    id: 'furelise',
    number: 8,
    title: '致爱丽丝',
    subtitle: '贝多芬 · a小调浪漫小品',
    bpm: 102,
    totalBeats: 34,
    difficulty: 2,
    difficultyLabel: '进阶',
    themeColor: '#b896e8',
    themeBg: '#181124',
    instruments: ['piano', 'flute', 'violin'],
    tracks: {
      // Piano plays the warm classical arpeggiated accompaniment (NOT a copy of the lead!)
      piano: buildTrack([
        ['A3', 2, 1, 0], ['E4', 3, 1, 2], ['A4', 4, 1, 3], ['E3', 5, 1, 0],
        ['E4', 6, 1, 1], ['G#4', 7, 1, 2], ['A3', 8, 1, 0], ['E4', 9, 1, 2],
        ['A4', 10, 2, 3], ['E3', 12, 1, 0], ['B3', 13, 1, 1], ['E4', 14, 2, 2],

        ['A3', 16, 1, 0], ['E4', 17, 1, 2], ['A4', 18, 1, 3], ['E3', 19, 1, 0],
        ['G#4', 20, 1, 2], ['B4', 21, 1, 3], ['A3', 22, 2, 0],

        ['C3', 24, 1, 0], ['G3', 25, 1, 1], ['C4', 26, 1, 2], ['G2', 27, 1, 0],
        ['G3', 28, 1, 1], ['B3', 29, 1, 2], ['A2', 30, 1, 0], ['E3', 31, 1, 1], ['A3', 32, 2, 2],
      ]),
      // Flute carries the beloved Für Elise melody
      flute: buildTrack([
        ['E5', 2, 0.5, 2], ['D#5', 2.5, 0.5, 1], ['E5', 3, 0.5, 2], ['D#5', 3.5, 0.5, 1],
        ['E5', 4, 0.5, 2], ['B4', 4.5, 0.5, 0], ['D5', 5, 0.5, 1], ['C5', 5.5, 0.5, 0],
        ['A4', 6, 2, 0], ['C4', 8, 0.5, 0], ['E4', 8.5, 0.5, 1], ['A4', 9, 1, 2],
        ['B4', 10, 2, 2], ['E4', 12, 0.5, 1], ['G#4', 12.5, 0.5, 2], ['B4', 13, 1, 2], ['C5', 14, 2, 3],

        ['E5', 16, 0.5, 2], ['D#5', 16.5, 0.5, 1], ['E5', 17, 0.5, 2], ['D#5', 17.5, 0.5, 1],
        ['E5', 18, 0.5, 2], ['B4', 18.5, 0.5, 0], ['D5', 19, 0.5, 1], ['C5', 19.5, 0.5, 0],
        ['A4', 20, 2, 0], ['E4', 22, 0.5, 1], ['C5', 22.5, 0.5, 3], ['B4', 23, 1, 2],

        ['G4', 24, 0.5, 1], ['F5', 24.5, 0.5, 3], ['E5', 25, 1, 2], ['D5', 26, 1, 1],
        ['F4', 27, 0.5, 0], ['E5', 27.5, 0.5, 2], ['D5', 28, 1, 1], ['C5', 29, 1, 0],
        ['E5', 30, 0.5, 2], ['D5', 30.5, 0.5, 1], ['C5', 31, 0.5, 0], ['B4', 31.5, 0.5, 0], ['A4', 32, 2, 1],
      ]),
      // Violin sings a warm lyrical string countermelody and harmonic swells
      violin: buildTrack([
        ['C5', 2, 2, 1], ['B4', 4, 2, 0], ['C5', 6, 2, 1], ['A4', 8, 2, 0],
        ['G#4', 10, 2, 1], ['B4', 12, 1, 2], ['E5', 13, 1, 3], ['E5', 14, 2, 3],

        ['C5', 16, 2, 1], ['B4', 18, 2, 0], ['C5', 20, 1, 1], ['D5', 21, 1, 2], ['C5', 22, 2, 1],

        ['E5', 24, 1, 2], ['G5', 25, 1, 3], ['F5', 26, 1, 2], ['D5', 27, 1, 1],
        ['B4', 28, 1, 0], ['E5', 29, 1, 2], ['C5', 30, 1, 1], ['B4', 31, 1, 0], ['A4', 32, 2, 0],
      ]),
    },
  },

  // 9. 土耳其进行曲 (Rondo Alla Turca, Mozart): piano, flute, clarinet, snare-drum
  {
    id: 'turkish',
    number: 9,
    title: '土耳其进行曲',
    subtitle: '莫扎特第十一号奏鸣曲 · a小调',
    bpm: 124,
    totalBeats: 34,
    difficulty: 3,
    difficultyLabel: '大师',
    themeColor: '#f08050',
    themeBg: '#26110b',
    instruments: ['piano', 'flute', 'clarinet', 'snare-drum'],
    tracks: {
      // Piano provides Mozart's crisp rhythmic march chords & bass-chord propulsion
      piano: buildTrack([
        ['A3', 2, 1, 0], ['C4', 3, 1, 1], ['E4', 4, 1, 2], ['A3', 5, 1, 0],
        ['E3', 6, 1, 0], ['G#3', 7, 1, 1], ['B3', 8, 2, 2],
        ['C4', 10, 1, 1], ['E4', 11, 1, 2], ['G4', 12, 1, 3], ['C4', 13, 1, 1],
        ['D4', 14, 1, 2], ['E4', 15, 1, 2], ['A3', 16, 2, 0],

        ['A3', 18, 1, 0], ['C#4', 19, 1, 1], ['E4', 20, 1, 2], ['A4', 21, 1, 3],
        ['D4', 22, 1, 2], ['F#4', 23, 1, 3], ['E4', 24, 2, 2],
        ['A3', 26, 1, 0], ['E4', 27, 1, 2], ['D4', 28, 1, 1], ['B3', 29, 1, 0],
        ['E4', 30, 1, 2], ['G#4', 31, 1, 3], ['A4', 32, 2, 3],
      ]),
      // Flute plays the sparkling signature Mozart Turkish March melody
      flute: buildTrack([
        ['B4', 2, 0.5, 1], ['A4', 2.5, 0.5, 0], ['G#4', 3, 0.5, 0], ['A4', 3.5, 0.5, 1], ['C5', 4, 2, 2],
        ['D5', 6, 0.5, 2], ['C5', 6.5, 0.5, 1], ['B4', 7, 0.5, 1], ['C5', 7.5, 0.5, 2], ['E5', 8, 2, 3],
        ['F5', 10, 0.5, 3], ['E5', 10.5, 0.5, 2], ['D#5', 11, 0.5, 2], ['E5', 11.5, 0.5, 3],
        ['B5', 12, 0.5, 3], ['A5', 12.5, 0.5, 2], ['G#5', 13, 0.5, 2], ['A5', 13.5, 0.5, 3],
        ['C6', 14, 1, 3], ['A5', 15, 1, 2], ['E5', 16, 2, 1],

        // Heroic A-major Turkish refrain!
        ['A5', 18, 1, 2], ['B5', 19, 1, 3], ['C#6', 20, 1, 3], ['C#6', 21, 1, 3],
        ['D6', 22, 0.5, 3], ['C#6', 22.5, 0.5, 3], ['B5', 23, 0.5, 2], ['A5', 23.5, 0.5, 2], ['B5', 24, 2, 2],
        ['C#6', 26, 1, 3], ['A5', 27, 1, 2], ['B5', 28, 0.5, 2], ['A5', 28.5, 0.5, 1], ['G#5', 29, 1, 1],
        ['A5', 30, 0.5, 2], ['B5', 30.5, 0.5, 3], ['G#5', 31, 1, 1], ['A5', 32, 2, 2],
      ]),
      // Clarinet adds playful classical woodwind thirds & counter-rhythms
      clarinet: buildTrack([
        ['C4', 2, 1, 0], ['E4', 3, 1, 1], ['A4', 4, 2, 2],
        ['B4', 6, 1, 3], ['G#4', 7, 1, 2], ['C5', 8, 2, 3],
        ['A4', 10, 1, 2], ['G4', 11, 1, 1], ['E4', 12, 1, 0], ['C5', 13, 1, 3],
        ['A4', 14, 1, 2], ['G#4', 15, 1, 1], ['A4', 16, 2, 2],

        ['C#5', 18, 1, 2], ['D5', 19, 1, 3], ['E5', 20, 1, 3], ['A4', 21, 1, 1],
        ['F#4', 22, 1, 0], ['A4', 23, 1, 1], ['G#4', 24, 2, 1],
        ['E4', 26, 1, 0], ['C#5', 27, 1, 2], ['D5', 28, 1, 3], ['B4', 29, 1, 2],
        ['C#5', 30, 1, 2], ['B4', 31, 1, 1], ['C#5', 32, 2, 2],
      ]),
      // Snare drum plays authentic Janissary military march cadence
      'snare-drum': buildTrack([
        ['SNARE', 2, 0.5, 1], ['SNARE', 2.5, 0.5, 2], ['SNARE', 3, 1, 1], ['RIM', 4, 1, 3], ['SNARE', 5, 1, 2],
        ['SNARE', 6, 0.5, 1], ['SNARE', 6.5, 0.5, 2], ['SNARE', 7, 1, 1], ['ROLL', 8, 2, 2],
        ['SNARE', 10, 1, 1], ['RIM', 11, 1, 3], ['SNARE', 12, 0.5, 1], ['SNARE', 12.5, 0.5, 2], ['SNARE', 13, 1, 2],
        ['FLAM', 14, 1, 0], ['SNARE', 15, 1, 2], ['ROLL', 16, 2, 3],

        ['FLAM', 18, 1, 0], ['SNARE', 19, 1, 2], ['SNARE', 20, 0.5, 1], ['SNARE', 20.5, 0.5, 2], ['SNARE', 21, 1, 2],
        ['RIM', 22, 1, 3], ['SNARE', 23, 1, 1], ['ROLL', 24, 2, 2],
        ['FLAM', 26, 1, 0], ['SNARE', 27, 1, 2], ['SNARE', 28, 0.5, 1], ['SNARE', 28.5, 0.5, 2], ['RIM', 29, 1, 3],
        ['SNARE', 30, 0.5, 1], ['SNARE', 30.5, 0.5, 2], ['FLAM', 31, 1, 0], ['ROLL', 32, 2, 3],
      ]),
    },
  },

  // 10. 天鹅湖 (Swan Lake Theme, Tchaikovsky): violin, cello, flute, french-horn
  {
    id: 'swanlake',
    number: 10,
    title: '天鹅湖',
    subtitle: '柴可夫斯基芭蕾组曲 · b小调',
    bpm: 96,
    totalBeats: 34,
    difficulty: 3,
    difficultyLabel: '大师',
    themeColor: '#7ab8f5',
    themeBg: '#0c1626',
    instruments: ['violin', 'cello', 'flute', 'french-horn'],
    tracks: {
      // Violin sings Tchaikovsky's soaring, tragic Swan Lake theme
      violin: buildTrack([
        ['F#5', 2, 2, 3], ['B4', 4, 0.5, 0], ['C#5', 4.5, 0.5, 1], ['D5', 5, 0.5, 1], ['E5', 5.5, 0.5, 2],
        ['F#5', 6, 1.5, 3], ['D5', 7.5, 0.5, 1], ['F#5', 8, 1.5, 3], ['D5', 9.5, 0.5, 1],
        ['F#5', 10, 1.5, 3], ['B4', 11.5, 0.5, 0], ['D5', 12, 1, 1], ['B4', 13, 1, 0],
        ['G4', 14, 1, 0], ['D5', 15, 1, 2], ['B4', 16, 2, 0],

        // Dramatic soaring second phrase
        ['F#5', 18, 2, 3], ['B4', 20, 0.5, 0], ['C#5', 20.5, 0.5, 1], ['D5', 21, 0.5, 1], ['E5', 21.5, 0.5, 2],
        ['G5', 22, 2, 3], ['F#5', 24, 1, 2], ['E5', 25, 1, 2],
        ['D5', 26, 1.5, 1], ['C#5', 27.5, 0.5, 0], ['B4', 28, 1, 0], ['D5', 29, 1, 1],
        ['C#5', 30, 1, 1], ['F#5', 31, 1, 3], ['B4', 32, 2, 0],
      ]),
      // Cello plays lush romantic sweeping bass arpeggios
      cello: buildTrack([
        ['B2', 2, 1, 0], ['F#3', 3, 1, 1], ['B3', 4, 2, 2],
        ['B2', 6, 1, 0], ['F#3', 7, 1, 1], ['D3', 8, 2, 1],
        ['G2', 10, 1, 0], ['D3', 11, 1, 1], ['G3', 12, 2, 2],
        ['E2', 14, 1, 0], ['B2', 15, 1, 1], ['F#2', 16, 2, 1],

        ['B2', 18, 1, 0], ['F#3', 19, 1, 1], ['B3', 20, 2, 2],
        ['E2', 22, 1, 0], ['B2', 23, 1, 1], ['E3', 24, 2, 2],
        ['G2', 26, 1, 0], ['D3', 27, 1, 1], ['F#2', 28, 1, 1], ['B2', 29, 1, 2],
        ['F#2', 30, 1, 1], ['C#3', 31, 1, 2], ['B2', 32, 2, 0],
      ]),
      // Flute ripples like moonlight on the lake above the strings
      flute: buildTrack([
        ['D5', 2, 2, 1], ['F#5', 4, 2, 2],
        ['D5', 6, 1, 1], ['F#5', 7, 1, 2], ['B5', 8, 2, 3],
        ['B5', 10, 1, 3], ['G5', 11, 1, 2], ['F#5', 12, 1, 2], ['D5', 13, 1, 1],
        ['E5', 14, 1, 1], ['G5', 15, 1, 3], ['F#5', 16, 2, 2],

        ['D5', 18, 2, 1], ['F#5', 20, 2, 2],
        ['B5', 22, 1, 3], ['G5', 23, 1, 2], ['A5', 24, 1, 3], ['G5', 25, 1, 2],
        ['F#5', 26, 1, 2], ['E5', 27, 1, 1], ['D5', 28, 1, 1], ['F#5', 29, 1, 2],
        ['E5', 30, 1, 1], ['A#5', 31, 1, 3], ['B5', 32, 2, 3],
      ]),
      // French horn gives Swan Lake its unmistakable warm noble brass swells
      'french-horn': buildTrack([
        ['B3', 2, 2, 0], ['D4', 4, 2, 1],
        ['F#4', 6, 2, 2], ['B3', 8, 2, 0],
        ['D4', 10, 2, 1], ['G4', 12, 2, 3],
        ['E4', 14, 2, 2], ['F#4', 16, 2, 2],

        ['B3', 18, 2, 0], ['D4', 20, 2, 1],
        ['E4', 22, 2, 2], ['G4', 24, 2, 3],
        ['F#4', 26, 2, 2], ['D4', 28, 2, 1],
        ['F#4', 30, 2, 2], ['B3', 32, 2, 0],
      ]),
    },
  },

  // 11. 茉莉花 (Jasmine Flower): flute, oboe, violin, cello
  {
    id: 'jasmine',
    number: 11,
    title: '茉莉花',
    subtitle: '江南经典民谣 · C宫五声调式',
    bpm: 94,
    totalBeats: 34,
    difficulty: 3,
    difficultyLabel: '大师',
    themeColor: '#6fd6b6',
    themeBg: '#0b1e1a',
    instruments: ['flute', 'oboe', 'violin', 'cello'],
    tracks: {
      // Flute leads the pure, instantly recognizable Jiangnan Jasmine Flower melody
      flute: buildTrack([
        // 好一朵美丽的茉莉花 (beats 2..10)
        ['E5', 2, 1, 1], ['E5', 3, 0.5, 1], ['G5', 3.5, 0.5, 2], ['A5', 4, 0.5, 3], ['C6', 4.5, 0.5, 3],
        ['C6', 5, 0.5, 3], ['A5', 5.5, 0.5, 2], ['G5', 6, 1, 2], ['G5', 7, 0.5, 2], ['A5', 7.5, 0.5, 3], ['G5', 8, 2, 2],
        // 好一朵美丽的茉莉花 (beats 10..18)
        ['E5', 10, 1, 1], ['E5', 11, 0.5, 1], ['G5', 11.5, 0.5, 2], ['A5', 12, 0.5, 3], ['C6', 12.5, 0.5, 3],
        ['C6', 13, 0.5, 3], ['A5', 13.5, 0.5, 2], ['G5', 14, 1, 2], ['G5', 15, 0.5, 2], ['A5', 15.5, 0.5, 3], ['G5', 16, 2, 2],
        // 芬芳美丽满枝桠 (beats 18..26)
        ['G5', 18, 1, 2], ['G5', 19, 1, 2], ['G5', 20, 1, 2], ['E5', 21, 0.5, 1], ['G5', 21.5, 0.5, 2],
        ['A5', 22, 1, 3], ['A5', 23, 1, 3], ['G5', 24, 2, 2],
        // 又香又白人人夸 (beats 26..34)
        ['E5', 26, 1, 1], ['D5', 27, 0.5, 0], ['E5', 27.5, 0.5, 1], ['G5', 28, 1, 2], ['E5', 29, 0.5, 1], ['D5', 29.5, 0.5, 0],
        ['C5', 30, 1, 0], ['D5', 31, 0.5, 1], ['E5', 31.5, 0.5, 2], ['C5', 32, 2, 0],
      ]),
      // Oboe adds expressive pentatonic folk countermelody & gentle echoes
      oboe: buildTrack([
        ['C5', 2, 2, 0], ['E5', 4, 2, 2], ['D5', 6, 1, 1], ['E5', 7, 1, 2], ['D5', 8, 2, 1],
        ['C5', 10, 2, 0], ['E5', 12, 2, 2], ['D5', 14, 1, 1], ['E5', 15, 1, 2], ['D5', 16, 2, 1],
        ['E5', 18, 1, 1], ['D5', 19, 1, 0], ['E5', 20, 1, 1], ['C5', 21, 1, 0],
        ['D5', 22, 1, 1], ['E5', 23, 1, 2], ['D5', 24, 2, 1],
        ['C5', 26, 1, 0], ['A4', 27, 1, 0], ['D5', 28, 1, 1], ['C5', 29, 1, 0],
        ['A4', 30, 1, 0], ['G4', 31, 1, 0], ['E5', 32, 2, 2],
      ]),
      // Violin weaves silken pentatonic string lines
      violin: buildTrack([
        ['G4', 2, 1, 0], ['C5', 3, 1, 1], ['E5', 4, 1, 2], ['G5', 5, 1, 3],
        ['E5', 6, 1, 2], ['C5', 7, 1, 1], ['D5', 8, 2, 1],
        ['G4', 10, 1, 0], ['C5', 11, 1, 1], ['A5', 12, 1, 3], ['G5', 13, 1, 2],
        ['E5', 14, 1, 2], ['D5', 15, 1, 1], ['E5', 16, 2, 2],

        ['C5', 18, 1, 1], ['E5', 19, 1, 2], ['G5', 20, 1, 3], ['G5', 21, 1, 3],
        ['A5', 22, 1, 3], ['C6', 23, 1, 3], ['G5', 24, 2, 2],
        ['G5', 26, 1, 2], ['A5', 27, 1, 3], ['E5', 28, 1, 1], ['G5', 29, 1, 2],
        ['E5', 30, 1, 1], ['D5', 31, 1, 0], ['C5', 32, 2, 0],
      ]),
      // Cello anchors with gentle resonant pentatonic bass notes
      cello: buildTrack([
        ['C3', 2, 2, 0], ['A2', 4, 2, 1], ['G2', 6, 2, 2], ['G2', 8, 2, 2],
        ['C3', 10, 2, 0], ['A2', 12, 2, 1], ['C3', 14, 2, 0], ['G2', 16, 2, 2],
        ['C3', 18, 2, 0], ['E2', 20, 2, 1], ['A2', 22, 2, 2], ['G2', 24, 2, 3],
        ['A2', 26, 2, 1], ['G2', 28, 2, 2], ['D2', 30, 1, 1], ['G2', 31, 1, 2], ['C3', 32, 2, 0],
      ]),
    },
  },
  {
    id: 'clouds',
    number: 12,
    title: '彩云追月',
    subtitle: '任光',
    composer: '任光',
    bpm: 96,
    totalBeats: 42,
    difficulty: 1,
    difficultyLabel: '入门',
    themeColor: '#9ce5ca',
    themeBg: '#10293a',
    instruments: ['guzheng', 'flute', 'erhu'],
    tracks: {
      'guzheng': buildTrack([
        ['G3', 2, 1.5, 3, true], ['G4', 2, 1.5, 1], ['A3', 3.5, 0.5, 0], ['C4', 4, 0.5, 2],
        ['D4', 4.5, 0.5, 3], ['E4', 5, 0.5, 0], ['G4', 5.5, 0.5, 1],
        ['A4', 6, 4, 2],
        ['A4', 10, 0.5, 2, true], ['C5', 10.5, 0.5, 0], ['A4', 11, 1, 2], ['G4', 12, 1, 1],
        ['E4', 13, 0.5, 0], ['G4', 13.5, 0.5, 1],
        ['A4', 14, 0.5, 2], ['C5', 14.5, 0.5, 0], ['A4', 15, 1, 2], ['G4', 16, 1, 1],
        ['E4', 17, 0.5, 0], ['G4', 17.5, 0.5, 1],
        ['A4', 18, 0.5, 2, true], ['C5', 18.5, 0.5, 0], ['A4', 19, 1, 2], ['G4', 20, 0.5, 1],
        ['E4', 20.5, 0.5, 0], ['G4', 21, 0.5, 1], ['A4', 21.5, 0.5, 2],
        ['E4', 22, 4, 0], ['E5', 22, 4, 2],
        ['E4', 26, 0.5, 0, true], ['G4', 26.5, 0.5, 1], ['E4', 27, 1, 0], ['D4', 28, 1, 3],
        ['C4', 29, 0.5, 2], ['D4', 29.5, 0.5, 3],
        ['E4', 30, 0.5, 0], ['G4', 30.5, 0.5, 1], ['E4', 31, 1, 0], ['D4', 32, 1, 3],
        ['C4', 33, 0.5, 2], ['D4', 33.5, 0.5, 3],
        ['E4', 34, 0.5, 0, true], ['G4', 34.5, 0.5, 1], ['E4', 35, 1, 0], ['D4', 36, 0.5, 3],
        ['B3', 36.5, 0.5, 1], ['G3', 37, 0.5, 3], ['A3', 37.5, 0.5, 0],
        ['C4', 38, 4, 2, true], ['C5', 38, 4, 0],
      ]),
      'flute': buildTrack([
        ['G4', 2, 2, 1, true], ['G5', 2, 2, 3], ['C5', 4, 1, 0], ['E5', 5, 1, 2],
        ['A5', 6, 2, 0], ['G5', 8, 1, 3], ['E5', 9, 1, 2],
        ['E5', 10, 2, 2, true], ['G5', 12, 2, 3],
        ['A5', 14, 1, 0], ['C6', 15, 1, 2], ['A5', 16, 2, 0],
        ['E5', 18, 1, 2, true], ['G5', 19, 1, 3], ['E5', 20, 1, 2], ['D5', 21, 1, 1],
        ['C5', 22, 2, 0], ['G5', 22, 2, 2], ['D5', 24, 1, 1], ['E5', 25, 1, 2],
        ['G5', 26, 2, 3, true], ['E5', 28, 1, 2], ['D5', 29, 1, 1],
        ['E5', 30, 1, 2], ['G5', 31, 1, 3], ['E5', 32, 1, 2], ['D5', 33, 1, 1],
        ['C5', 34, 1, 0, true], ['B4', 35, 1, 3], ['G4', 36, 1, 1], ['A4', 37, 1, 2],
        ['C5', 38, 4, 0, true], ['G5', 38, 4, 2],
      ]),
      'erhu': buildTrack([
        ['C4', 2, 2, 2, true], ['C5', 2, 2, 0], ['E4', 4, 2, 0],
        ['E4', 6, 2, 0], ['C4', 8, 2, 2],
        ['A3', 10, 2, 0, true], ['C4', 12, 2, 2],
        ['E4', 14, 2, 0], ['C4', 16, 2, 2],
        ['A3', 18, 2, 0, true], ['D4', 20, 2, 3],
        ['C4', 22, 2, 2], ['C5', 22, 2, 0], ['G3', 24, 2, 3],
        ['C4', 26, 2, 2, true], ['G3', 28, 2, 3],
        ['A3', 30, 2, 0], ['D4', 32, 2, 3],
        ['G3', 34, 2, 3, true], ['B3', 36, 2, 1],
        ['C4', 38, 4, 2, true], ['C5', 38, 4, 0],
      ]),
    },
  },
  {
    id: 'danube',
    number: 13,
    title: '蓝色多瑙河',
    subtitle: '小约翰·施特劳斯',
    composer: '小约翰·施特劳斯',
    bpm: 114,
    totalBeats: 38,
    difficulty: 2,
    difficultyLabel: '进阶',
    themeColor: '#ffda87',
    themeBg: '#112e62',
    instruments: ['violin', 'flute', 'trumpet', 'marimba'],
    tracks: {
      'violin': buildTrack([
        ['D5', 2, 1, 1, true], ['A5', 2, 1, 3], ['Gb5', 3, 1, 3], ['A5', 4, 1, 0],
        ['A5', 5, 2, 0], ['A5', 7, 1, 0],
        ['A5', 8, 2, 0, true], ['Gb5', 10, 1, 3],
        ['Gb5', 11, 2, 3], ['D5', 13, 1, 1],
        ['D5', 14, 1, 1, true], ['Gb5', 15, 1, 3], ['A5', 16, 1, 0],
        ['B5', 17, 2, 1], ['B5', 19, 1, 1],
        ['B5', 20, 2, 1, true], ['B4', 20, 2, 3], ['G5', 22, 1, 3],
        ['G5', 23, 2, 3], ['E5', 25, 1, 2],
        ['Db5', 26, 1, 0, true], ['E5', 27, 1, 2], ['A5', 28, 1, 0],
        ['G5', 29, 1, 3], ['E5', 30, 1, 2], ['Db5', 31, 1, 0],
        ['D5', 32, 1, 1, true], ['Gb5', 33, 1, 3], ['A5', 34, 1, 0],
        ['D5', 35, 3, 1, true], ['A5', 35, 3, 3],
      ]),
      'flute': buildTrack([
        ['A4', 2, 3, 2, true], ['A5', 2, 3, 0],
        ['Gb5', 5, 1, 3], ['A5', 6, 1, 0], ['Gb5', 7, 1, 3],
        ['E5', 8, 1, 2, true], ['Gb5', 9, 1, 3], ['E5', 10, 1, 2],
        ['D5', 11, 3, 1],
        ['A4', 14, 3, 2, true],
        ['G5', 17, 1, 3], ['B5', 18, 1, 1], ['G5', 19, 1, 3],
        ['E5', 20, 1, 2, true], ['B5', 20, 1, 0], ['G5', 21, 1, 3], ['E5', 22, 1, 2],
        ['Db5', 23, 3, 0],
        ['A4', 26, 1, 2, true], ['Db5', 27, 1, 0], ['E5', 28, 1, 2],
        ['E5', 29, 1, 2], ['Db5', 30, 1, 0], ['A4', 31, 1, 2],
        ['A4', 32, 1, 2, true], ['D5', 33, 1, 1], ['Gb5', 34, 1, 3],
        ['Gb5', 35, 3, 3, true], ['Gb4', 35, 3, 1],
      ]),
      'trumpet': buildTrack([
        ['D4', 2, 3, 3, true], ['D5', 2, 3, 1],
        ['Gb4', 5, 2, 1], ['A4', 7, 1, 2],
        ['A4', 8, 2, 2, true], ['Gb4', 10, 1, 1],
        ['D4', 11, 3, 3],
        ['Gb4', 14, 2, 1, true], ['A4', 16, 1, 2],
        ['G4', 17, 3, 1],
        ['E4', 20, 2, 0, true], ['E5', 20, 2, 2], ['G4', 22, 1, 1],
        ['E4', 23, 3, 0],
        ['Db4', 26, 2, 2, true], ['E4', 28, 1, 0],
        ['G4', 29, 2, 1], ['E4', 31, 1, 0],
        ['Gb4', 32, 1, 1, true], ['E4', 33, 1, 0], ['D4', 34, 1, 3],
        ['D4', 35, 3, 3, true], ['D5', 35, 3, 1],
      ]),
      'marimba': buildTrack([
        ['D3', 2, 1, 1, true], ['D4', 2, 1, 3], ['A3', 3, 1, 0], ['Gb4', 4, 1, 1],
        ['D3', 5, 1, 1], ['A3', 6, 1, 0], ['Gb4', 7, 1, 1],
        ['D3', 8, 1, 1, true], ['A3', 9, 1, 0], ['Gb4', 10, 1, 1],
        ['D3', 11, 1, 1], ['A3', 12, 1, 0], ['Gb4', 13, 1, 1],
        ['D3', 14, 1, 1, true], ['A3', 15, 1, 0], ['Gb4', 16, 1, 1],
        ['D3', 17, 1, 1], ['B3', 18, 1, 1], ['G4', 19, 1, 1],
        ['E3', 20, 1, 2, true], ['E4', 20, 1, 0], ['A3', 21, 1, 0], ['E4', 22, 1, 0],
        ['E3', 23, 1, 2], ['A3', 24, 1, 0], ['E4', 25, 1, 0],
        ['E3', 26, 1, 2, true], ['A3', 27, 1, 0], ['G4', 28, 1, 1],
        ['E3', 29, 1, 2], ['A3', 30, 1, 0], ['G4', 31, 1, 1],
        ['D3', 32, 1, 1, true], ['A3', 33, 1, 0], ['Gb4', 34, 1, 1],
        ['D3', 35, 1, 1, true], ['D4', 35, 1, 3], ['A3', 36, 1, 0], ['Gb4', 37, 1, 1],
      ]),
    },
  },
  {
    id: 'carmen',
    number: 14,
    title: '卡门序曲',
    subtitle: '比才',
    composer: '比才',
    bpm: 124,
    totalBeats: 34,
    difficulty: 2,
    difficultyLabel: '进阶',
    themeColor: '#ffcb67',
    themeBg: '#501525',
    instruments: ['trumpet', 'violin', 'saxophone', 'drum-kit'],
    tracks: {
      'trumpet': buildTrack([
        ['C5', 2, 1.5, 0, true], ['C4', 2, 1.5, 2], ['D5', 3.5, 0.5, 1], ['C5', 4, 1, 0],
        ['A4', 5, 1, 2],
        ['A4', 6, 1, 2], ['G4', 7, 1, 1], ['F4', 8, 2, 0],
        ['G4', 10, 1.5, 1, true], ['A4', 11.5, 0.5, 2], ['G4', 12, 1, 1], ['E4', 13, 1, 0],
        ['E4', 14, 1, 0], ['D4', 15, 1, 3], ['C4', 16, 2, 2],
        ['C4', 18, 1, 2, true], ['C5', 18, 1, 0], ['F4', 19, 1, 0], ['F4', 20, 1, 0],
        ['G4', 21, 0.5, 1], ['A4', 21.5, 0.5, 2],
        ['Bb4', 22, 1, 3], ['A4', 23, 1, 2], ['G4', 24, 1, 1], ['C5', 25, 1, 0],
        ['A4', 26, 1, 2, true], ['G4', 27, 1, 1], ['F4', 28, 1, 0], ['E4', 29, 1, 0],
        ['F4', 30, 4, 0, true], ['F5', 30, 4, 2],
      ]),
      'violin': buildTrack([
        ['A5', 2, 0.5, 0, true], ['A4', 2, 0.5, 2], ['C6', 2.5, 0.5, 2], ['A5', 3, 0.5, 0],
        ['C6', 3.5, 0.5, 2], ['A5', 4, 1, 0], ['F5', 5, 1, 2],
        ['F5', 6, 1, 2], ['E5', 7, 1, 2], ['C5', 8, 0.5, 0], ['F5', 8.5, 0.5, 2],
        ['A5', 9, 1, 0],
        ['E5', 10, 0.5, 2, true], ['G5', 10.5, 0.5, 3], ['E5', 11, 0.5, 2], ['G5', 11.5, 0.5, 3],
        ['E5', 12, 1, 2], ['C5', 13, 1, 0],
        ['C5', 14, 1, 0], ['B4', 15, 1, 3], ['C5', 16, 0.5, 0], ['E5', 16.5, 0.5, 2],
        ['G5', 17, 1, 3],
        ['C5', 18, 1, 0, true], ['G5', 18, 1, 2], ['F5', 19, 1, 2], ['A5', 20, 1, 0],
        ['G5', 21, 0.5, 3], ['A5', 21.5, 0.5, 0],
        ['Bb5', 22, 1, 1], ['A5', 23, 1, 0], ['G5', 24, 1, 3], ['E5', 25, 1, 2],
        ['F5', 26, 1, 2, true], ['E5', 27, 1, 2], ['C5', 28, 1, 0], ['Bb4', 29, 1, 3],
        ['A4', 30, 1, 2, true], ['A5', 30, 1, 0], ['C5', 31, 1, 0], ['F5', 32, 2, 2],
      ]),
      'saxophone': buildTrack([
        ['F3', 2, 1.5, 2, true], ['F4', 2, 1.5, 0], ['C4', 3.5, 0.5, 2], ['F4', 4, 1, 0],
        ['C4', 5, 1, 2],
        ['F3', 6, 1.5, 2], ['C4', 7.5, 0.5, 2], ['A4', 8, 1, 2], ['C4', 9, 1, 2],
        ['C3', 10, 1.5, 0, true], ['G3', 11.5, 0.5, 3], ['E4', 12, 1, 0], ['G3', 13, 1, 3],
        ['C3', 14, 1.5, 0], ['G3', 15.5, 0.5, 3], ['E4', 16, 1, 0], ['G3', 17, 1, 3],
        ['C3', 18, 1.5, 0, true], ['C4', 18, 1.5, 2], ['G3', 19.5, 0.5, 3], ['E4', 20, 1, 0],
        ['G3', 21, 1, 3],
        ['C3', 22, 1.5, 0], ['G3', 23.5, 0.5, 3], ['E4', 24, 1, 0], ['G3', 25, 1, 3],
        ['F3', 26, 1.5, 2, true], ['C4', 27.5, 0.5, 2], ['A4', 28, 1, 2], ['C4', 29, 1, 2],
        ['F3', 30, 1.5, 2, true], ['F4', 30, 1.5, 0], ['C4', 31.5, 0.5, 2], ['F4', 32, 1, 0],
        ['C4', 33, 1, 2],
      ]),
      'drum-kit': buildTrack([
        ['KICK', 2, 1, 0, true], ['HIHAT', 3, 0.5, 2], ['HIHAT', 3.5, 0.5, 2], ['SNARE', 4, 1, 1],
        ['HIHAT', 5, 1, 2],
        ['KICK', 6, 1, 0], ['HIHAT', 7, 1, 2], ['SNARE', 8, 1, 1], ['CRASH', 9, 1, 3],
        ['KICK', 10, 1, 0, true], ['HIHAT', 11, 0.5, 2], ['HIHAT', 11.5, 0.5, 2], ['SNARE', 12, 1, 1],
        ['HIHAT', 13, 1, 2],
        ['KICK', 14, 1, 0], ['HIHAT', 15, 1, 2], ['SNARE', 16, 0.5, 1], ['SNARE', 16.5, 0.5, 1],
        ['CRASH', 17, 1, 3],
        ['KICK', 18, 1, 0, true], ['SNARE', 19, 1, 1], ['KICK', 20, 1, 0], ['SNARE', 21, 1, 1],
        ['KICK', 22, 1, 0], ['HIHAT', 23, 0.5, 2], ['HIHAT', 23.5, 0.5, 2], ['SNARE', 24, 1, 1],
        ['HIHAT', 25, 1, 2],
        ['KICK', 26, 1, 0, true], ['SNARE', 27, 1, 1], ['KICK', 28, 1, 0], ['SNARE', 29, 0.5, 1],
        ['SNARE', 29.5, 0.5, 1],
        ['CRASH', 30, 1, 3, true], ['SNARE', 31, 1, 1], ['KICK', 32, 2, 0],
      ]),
    },
  },
  {
    id: 'ambush',
    number: 15,
    title: '十面埋伏',
    subtitle: '古曲 · 琵琶名篇',
    composer: '古曲 · 琵琶名篇',
    bpm: 128,
    totalBeats: 34,
    difficulty: 3,
    difficultyLabel: '大师',
    themeColor: '#f4af50',
    themeBg: '#351918',
    instruments: ['pipa', 'guzheng', 'erhu', 'snare-drum'],
    tracks: {
      'pipa': buildTrack([
        ['E4', 2, 0.5, 0, true], ['E5', 2, 0.5, 2], ['E4', 2.5, 0.5, 1], ['E4', 3, 0.5, 2],
        ['E4', 3.5, 0.5, 3], ['E4', 4, 0.25, 0], ['E4', 4.25, 0.25, 1], ['E4', 4.5, 0.25, 2],
        ['E4', 4.75, 0.25, 3], ['E4', 5, 1, 0],
        ['Gb4', 6, 1.5, 1], ['D4', 7.5, 1.5, 2], ['E4', 9, 1, 3],
        ['Db4', 10, 2, 2, true], ['A3', 12, 0.5, 3], ['Ab3', 12.5, 0.25, 0], ['A3', 12.75, 0.25, 1],
        ['Db4', 13, 1, 2],
        ['A3', 14, 0.5, 3], ['Ab3', 14.5, 0.25, 0], ['A3', 14.75, 0.25, 1], ['Db4', 15, 1, 2],
        ['E4', 16, 0.5, 3], ['D4', 16.5, 0.5, 0], ['Db4', 17, 1, 1],
        ['D4', 18, 0.5, 0, true], ['D5', 18, 0.5, 2], ['E4', 18.5, 0.5, 1], ['Gb4', 19, 1, 2],
        ['B3', 20, 0.5, 3], ['D4', 20.5, 0.5, 0], ['A3', 21, 0.5, 1], ['B3', 21.5, 0.5, 2],
        ['D4', 22, 1, 1], ['B3', 23, 0.5, 2], ['A3', 23.5, 0.25, 3], ['B3', 23.75, 0.25, 0],
        ['G4', 24, 1, 1], ['A4', 25, 0.5, 2], ['B4', 25.5, 0.5, 3],
        ['G4', 26, 1, 2, true], ['G4', 27, 0.5, 3], ['A4', 27.5, 0.25, 0], ['B4', 27.75, 0.25, 1],
        ['A4', 28, 1, 2], ['A4', 29, 0.5, 3], ['B4', 29.5, 0.5, 0],
        ['D5', 30, 0.75, 3, true], ['D4', 30, 0.75, 1], ['Gb5', 30.75, 0.25, 0], ['E5', 31, 0.75, 1],
        ['Gb5', 31.75, 0.25, 2], ['D5', 32, 2, 3],
      ]),
      'guzheng': buildTrack([
        ['E3', 2, 1, 2, true], ['E4', 2, 1, 0], ['B3', 3, 0.5, 1], ['E4', 3.5, 0.5, 0],
        ['B3', 4, 0.5, 1], ['E4', 4.5, 0.5, 0], ['E3', 5, 1, 2],
        ['D3', 6, 1, 1], ['A3', 7, 0.5, 0], ['Gb4', 7.5, 0.5, 1], ['A3', 8, 0.5, 0],
        ['Gb4', 8.5, 0.5, 1], ['D3', 9, 1, 1],
        ['Db3', 10, 1, 0, true], ['Ab3', 11, 0.5, 0], ['Db4', 11.5, 0.5, 2], ['Ab3', 12, 0.5, 0],
        ['Db4', 12.5, 0.5, 2], ['Db3', 13, 1, 0],
        ['Db3', 14, 1, 0], ['Ab3', 15, 0.5, 0], ['Db4', 15.5, 0.5, 2], ['Ab3', 16, 0.5, 0],
        ['Db4', 16.5, 0.5, 2], ['Db3', 17, 1, 0],
        ['D3', 18, 1, 1, true], ['D4', 18, 1, 3], ['A3', 19, 0.5, 0], ['D4', 19.5, 0.5, 3],
        ['A3', 20, 0.5, 0], ['D4', 20.5, 0.5, 3], ['D3', 21, 1, 1],
        ['G3', 22, 1, 3], ['D4', 23, 0.5, 3], ['G4', 23.5, 0.5, 1], ['D4', 24, 0.5, 3],
        ['G4', 24.5, 0.5, 1], ['G3', 25, 1, 3],
        ['A3', 26, 1, 0, true], ['E4', 27, 0.5, 0], ['A4', 27.5, 0.5, 2], ['E4', 28, 0.5, 0],
        ['A4', 28.5, 0.5, 2], ['A3', 29, 1, 0],
        ['D3', 30, 1, 1, true], ['D4', 30, 1, 3], ['A3', 31, 0.5, 0], ['D4', 31.5, 0.5, 3],
        ['A3', 32, 0.5, 0], ['D4', 32.5, 0.5, 3], ['D3', 33, 1, 1],
      ]),
      'erhu': buildTrack([
        ['E4', 2, 2, 0, true], ['E5', 2, 2, 2], ['B4', 4, 2, 3],
        ['A4', 6, 1, 2], ['Gb4', 7, 1, 1], ['D4', 8, 1, 3], ['E4', 9, 1, 0],
        ['Ab4', 10, 2, 2, true], ['Db4', 12, 2, 2],
        ['Ab4', 14, 1, 2], ['Db4', 15, 1, 2], ['E4', 16, 1, 0], ['Db4', 17, 1, 2],
        ['Gb4', 18, 1, 1, true], ['Gb5', 18, 1, 3], ['A4', 19, 1, 2], ['D4', 20, 2, 3],
        ['G4', 22, 2, 1], ['B4', 24, 1, 3], ['A4', 25, 1, 2],
        ['A4', 26, 1, 2, true], ['B4', 27, 1, 3], ['Db5', 28, 2, 0],
        ['A4', 30, 1, 2, true], ['A5', 30, 1, 0], ['Gb4', 31, 1, 1], ['D4', 32, 2, 3],
      ]),
      'snare-drum': buildTrack([
        ['SNARE', 2, 0.5, 0, true], ['SNARE', 2.5, 0.5, 1], ['SNARE', 3, 0.5, 2], ['SNARE', 3.5, 0.5, 3],
        ['ROLL', 4, 2, 0],
        ['FLAM', 6, 1, 1], ['RIM', 7, 0.5, 2], ['SNARE', 7.5, 0.5, 3], ['FLAM', 8, 1, 0],
        ['SNARE', 9, 1, 1],
        ['ROLL', 10, 2, 2, true], ['RIM', 12, 0.5, 3], ['SNARE', 12.5, 0.5, 0], ['FLAM', 13, 1, 1],
        ['SNARE', 14, 1, 3], ['FLAM', 15, 1, 0], ['RIM', 16, 0.5, 1], ['SNARE', 16.5, 0.5, 2],
        ['FLAM', 17, 1, 3],
        ['SNARE', 18, 0.5, 0, true], ['RIM', 18.5, 0.5, 1], ['SNARE', 19, 1, 2], ['ROLL', 20, 2, 3],
        ['FLAM', 22, 1, 1], ['SNARE', 23, 0.5, 2], ['SNARE', 23.5, 0.5, 3], ['FLAM', 24, 1, 0],
        ['RIM', 25, 1, 1],
        ['ROLL', 26, 2, 2, true], ['SNARE', 28, 0.5, 3], ['SNARE', 28.5, 0.5, 0], ['FLAM', 29, 1, 1],
        ['FLAM', 30, 1, 3, true], ['RIM', 31, 1, 0], ['ROLL', 32, 2, 1],
      ]),
    },
  },
  {
    id: 'bumblebee',
    number: 16,
    title: '野蜂飞舞',
    subtitle: '里姆斯基-科萨科夫',
    composer: '里姆斯基-科萨科夫',
    bpm: 136,
    totalBeats: 34,
    difficulty: 3,
    difficultyLabel: '大师',
    themeColor: '#ffce48',
    themeBg: '#38240b',
    instruments: ['violin', 'flute', 'saxophone', 'marimba', 'piano'],
    tracks: {
      'violin': buildTrack([
        ['E5', 2, 0.25, 3, true], ['Eb5', 2.25, 0.25, 2], ['D5', 2.5, 0.25, 1], ['Db5', 2.75, 0.25, 0],
        ['C5', 3, 0.25, 3], ['F5', 3.25, 0.25, 2], ['E5', 3.5, 0.25, 1], ['Eb5', 3.75, 0.25, 0],
        ['E5', 4, 0.25, 3], ['Eb5', 4.25, 0.25, 2], ['D5', 4.5, 0.25, 1], ['Db5', 4.75, 0.25, 0],
        ['C5', 5, 0.25, 3], ['Db5', 5.25, 0.25, 2], ['D5', 5.5, 0.25, 1], ['Eb5', 5.75, 0.25, 0],
        ['E5', 6, 0.25, 3], ['Eb5', 6.25, 0.25, 2], ['D5', 6.5, 0.25, 1], ['Db5', 6.75, 0.25, 0],
        ['C5', 7, 0.25, 3], ['F5', 7.25, 0.25, 2], ['E5', 7.5, 0.25, 1], ['Eb5', 7.75, 0.25, 0],
        ['E5', 8, 0.25, 3], ['Eb5', 8.25, 0.25, 2], ['D5', 8.5, 0.25, 1], ['Db5', 8.75, 0.25, 0],
        ['C5', 9, 0.25, 3], ['Db5', 9.25, 0.25, 2], ['D5', 9.5, 0.25, 1], ['Eb5', 9.75, 0.25, 0],
        ['A5', 10, 0.25, 3, true], ['Ab5', 10.25, 0.25, 2], ['G5', 10.5, 0.25, 1], ['Gb5', 10.75, 0.25, 0],
        ['F5', 11, 0.25, 3], ['Bb5', 11.25, 0.25, 2], ['A5', 11.5, 0.25, 1], ['Ab5', 11.75, 0.25, 0],
        ['A5', 12, 0.25, 3], ['Ab5', 12.25, 0.25, 2], ['G5', 12.5, 0.25, 1], ['Gb5', 12.75, 0.25, 0],
        ['F5', 13, 0.25, 3], ['Gb5', 13.25, 0.25, 2], ['G5', 13.5, 0.25, 1], ['Ab5', 13.75, 0.25, 0],
        ['A5', 14, 0.25, 3], ['Ab5', 14.25, 0.25, 2], ['G5', 14.5, 0.25, 1], ['Gb5', 14.75, 0.25, 0],
        ['F5', 15, 0.25, 3], ['Bb5', 15.25, 0.25, 2], ['A5', 15.5, 0.25, 1], ['Ab5', 15.75, 0.25, 0],
        ['A5', 16, 0.25, 3], ['Ab5', 16.25, 0.25, 2], ['G5', 16.5, 0.25, 1], ['Gb5', 16.75, 0.25, 0],
        ['F5', 17, 0.25, 3], ['Gb5', 17.25, 0.25, 2], ['G5', 17.5, 0.25, 1], ['Ab5', 17.75, 0.25, 0],
        ['Gb5', 18, 0.25, 3, true], ['F5', 18.25, 0.25, 2], ['E5', 18.5, 0.25, 1], ['Eb5', 18.75, 0.25, 0],
        ['D5', 19, 0.25, 3], ['G5', 19.25, 0.25, 2], ['Gb5', 19.5, 0.25, 1], ['F5', 19.75, 0.25, 0],
        ['Gb5', 20, 0.25, 3], ['F5', 20.25, 0.25, 2], ['E5', 20.5, 0.25, 1], ['Eb5', 20.75, 0.25, 0],
        ['D5', 21, 0.25, 3], ['Eb5', 21.25, 0.25, 2], ['E5', 21.5, 0.25, 1], ['F5', 21.75, 0.25, 0],
        ['B5', 22, 0.25, 3], ['Bb5', 22.25, 0.25, 2], ['A5', 22.5, 0.25, 1], ['Ab5', 22.75, 0.25, 0],
        ['G5', 23, 0.25, 3], ['C6', 23.25, 0.25, 2], ['B5', 23.5, 0.25, 1], ['Bb5', 23.75, 0.25, 0],
        ['B5', 24, 0.25, 3], ['Bb5', 24.25, 0.25, 2], ['A5', 24.5, 0.25, 1], ['Ab5', 24.75, 0.25, 0],
        ['G5', 25, 0.25, 3], ['Ab5', 25.25, 0.25, 2], ['A5', 25.5, 0.25, 1], ['Bb5', 25.75, 0.25, 0],
        ['E5', 26, 0.25, 3, true], ['Eb5', 26.25, 0.25, 2], ['D5', 26.5, 0.25, 1], ['Db5', 26.75, 0.25, 0],
        ['C5', 27, 0.25, 3], ['F5', 27.25, 0.25, 2], ['E5', 27.5, 0.25, 1], ['Eb5', 27.75, 0.25, 0],
        ['E5', 28, 0.25, 3], ['Eb5', 28.25, 0.25, 2], ['D5', 28.5, 0.25, 1], ['Db5', 28.75, 0.25, 0],
        ['C5', 29, 0.25, 3], ['Db5', 29.25, 0.25, 2], ['D5', 29.5, 0.25, 1], ['Eb5', 29.75, 0.25, 0],
        ['A5', 30, 0.5, 3, true], ['A4', 30, 0.5, 1], ['Ab5', 30.5, 0.5, 2], ['G5', 31, 0.5, 1],
        ['Gb5', 31.5, 0.5, 0], ['F5', 32, 0.5, 3], ['E5', 32.5, 0.5, 2], ['A5', 33, 1, 1],
      ]),
      'flute': buildTrack([
        ['E5', 2, 1, 2, true], ['B5', 2, 1, 0], ['C5', 3, 1, 0], ['E5', 4, 1, 2],
        ['C5', 5, 1, 0],
        ['A5', 6, 0.5, 0], ['Ab5', 6.5, 0.5, 0], ['G5', 7, 0.5, 3], ['Gb5', 7.5, 0.5, 3],
        ['F5', 8, 0.5, 2], ['Gb5', 8.5, 0.5, 3], ['G5', 9, 0.5, 3], ['Ab5', 9.5, 0.5, 0],
        ['A5', 10, 1, 0, true], ['F5', 11, 1, 2], ['A5', 12, 1, 0], ['F5', 13, 1, 2],
        ['D5', 14, 0.5, 1], ['Db5', 14.5, 0.5, 0], ['C5', 15, 0.5, 0], ['B4', 15.5, 0.5, 3],
        ['Bb4', 16, 0.5, 3], ['B4', 16.5, 0.5, 3], ['C5', 17, 0.5, 0], ['Db5', 17.5, 0.5, 0],
        ['Gb5', 18, 1, 3, true], ['Gb4', 18, 1, 1], ['D5', 19, 1, 1], ['Gb5', 20, 1, 3],
        ['D5', 21, 1, 1],
        ['E5', 22, 0.5, 2], ['Eb5', 22.5, 0.5, 1], ['D5', 23, 0.5, 1], ['Db5', 23.5, 0.5, 0],
        ['C5', 24, 0.5, 0], ['Db5', 24.5, 0.5, 0], ['D5', 25, 0.5, 1], ['Eb5', 25.5, 0.5, 1],
        ['E5', 26, 1, 2, true], ['C5', 27, 1, 0], ['E5', 28, 1, 2], ['C5', 29, 1, 0],
        ['A5', 30, 1, 0, true], ['A4', 30, 1, 2], ['G5', 31, 1, 3], ['E5', 32, 1, 2],
        ['A5', 33, 1, 0],
      ]),
      'saxophone': buildTrack([
        ['A3', 2, 1.5, 0, true], ['A4', 2, 1.5, 2], ['C4', 3.5, 0.5, 2], ['E4', 4, 1, 0],
        ['C4', 5, 1, 2],
        ['A3', 6, 1.5, 0], ['C4', 7.5, 0.5, 2], ['E4', 8, 1, 0], ['C4', 9, 1, 2],
        ['D4', 10, 1.5, 3, true], ['F4', 11.5, 0.5, 0], ['A4', 12, 1, 2], ['F4', 13, 1, 0],
        ['D4', 14, 1.5, 3], ['F4', 15.5, 0.5, 0], ['A4', 16, 1, 2], ['F4', 17, 1, 0],
        ['B3', 18, 1.5, 1, true], ['B4', 18, 1.5, 3], ['D4', 19.5, 0.5, 3], ['Gb4', 20, 1, 1],
        ['D4', 21, 1, 3],
        ['E3', 22, 1.5, 2], ['Ab4', 23.5, 0.5, 2], ['B3', 24, 1, 1], ['Ab4', 25, 1, 2],
        ['A3', 26, 1.5, 0, true], ['C4', 27.5, 0.5, 2], ['E4', 28, 1, 0], ['C4', 29, 1, 2],
        ['A3', 30, 1.5, 0, true], ['A4', 30, 1.5, 2], ['C4', 31.5, 0.5, 2], ['E4', 32, 1, 0],
        ['C4', 33, 1, 2],
      ]),
      'marimba': buildTrack([
        ['A3', 2, 0.5, 0, true], ['A4', 2, 0.5, 2], ['C4', 2.5, 0.5, 2], ['E4', 3, 0.5, 0],
        ['C4', 3.5, 0.5, 2], ['A3', 4, 0.5, 0], ['C4', 4.5, 0.5, 2], ['E4', 5, 0.5, 0],
        ['C4', 5.5, 0.5, 2],
        ['A3', 6, 0.5, 0], ['C4', 6.5, 0.5, 2], ['E4', 7, 0.5, 0], ['C4', 7.5, 0.5, 2],
        ['A3', 8, 0.5, 0], ['C4', 8.5, 0.5, 2], ['E4', 9, 0.5, 0], ['C4', 9.5, 0.5, 2],
        ['D4', 10, 0.5, 3, true], ['F4', 10.5, 0.5, 0], ['A4', 11, 0.5, 2], ['F4', 11.5, 0.5, 0],
        ['D4', 12, 0.5, 3], ['F4', 12.5, 0.5, 0], ['A4', 13, 0.5, 2], ['F4', 13.5, 0.5, 0],
        ['D4', 14, 0.5, 3], ['F4', 14.5, 0.5, 0], ['A4', 15, 0.5, 2], ['F4', 15.5, 0.5, 0],
        ['D4', 16, 0.5, 3], ['F4', 16.5, 0.5, 0], ['A4', 17, 0.5, 2], ['F4', 17.5, 0.5, 0],
        ['B3', 18, 0.5, 1, true], ['B4', 18, 0.5, 3], ['D4', 18.5, 0.5, 3], ['Gb4', 19, 0.5, 1],
        ['D4', 19.5, 0.5, 3], ['B3', 20, 0.5, 1], ['D4', 20.5, 0.5, 3], ['Gb4', 21, 0.5, 1],
        ['D4', 21.5, 0.5, 3],
        ['E3', 22, 0.5, 2], ['Ab4', 22.5, 0.5, 2], ['B3', 23, 0.5, 1], ['Ab4', 23.5, 0.5, 2],
        ['E3', 24, 0.5, 2], ['Ab4', 24.5, 0.5, 2], ['B3', 25, 0.5, 1], ['Ab4', 25.5, 0.5, 2],
        ['A3', 26, 0.5, 0, true], ['C4', 26.5, 0.5, 2], ['E4', 27, 0.5, 0], ['C4', 27.5, 0.5, 2],
        ['A3', 28, 0.5, 0], ['C4', 28.5, 0.5, 2], ['E4', 29, 0.5, 0], ['C4', 29.5, 0.5, 2],
        ['A3', 30, 0.5, 0, true], ['A4', 30, 0.5, 2], ['C4', 30.5, 0.5, 2], ['E4', 31, 0.5, 0],
        ['C4', 31.5, 0.5, 2], ['A3', 32, 0.5, 0], ['C4', 32.5, 0.5, 2], ['E4', 33, 0.5, 0],
        ['C4', 33.5, 0.5, 2],
      ]),
      'piano': buildTrack([
        ['A3', 2, 1, 0, true], ['A4', 2, 1, 2], ['E4', 3, 1, 0], ['A3', 4, 1, 0],
        ['E4', 5, 1, 0],
        ['A3', 6, 1, 0], ['E4', 7, 1, 0], ['A3', 8, 1, 0], ['E4', 9, 1, 0],
        ['D4', 10, 1, 3, true], ['A4', 11, 1, 2], ['D4', 12, 1, 3], ['A4', 13, 1, 2],
        ['D4', 14, 1, 3], ['A4', 15, 1, 2], ['D4', 16, 1, 3], ['A4', 17, 1, 2],
        ['B3', 18, 1, 1, true], ['B4', 18, 1, 3], ['Gb4', 19, 1, 1], ['B3', 20, 1, 1],
        ['Gb4', 21, 1, 1],
        ['E3', 22, 1, 2], ['B3', 23, 1, 1], ['E3', 24, 1, 2], ['B3', 25, 1, 1],
        ['A3', 26, 1, 0, true], ['E4', 27, 1, 0], ['A3', 28, 1, 0], ['E4', 29, 1, 0],
        ['A3', 30, 1, 0, true], ['A4', 30, 1, 2], ['E4', 31, 1, 0], ['A3', 32, 1, 0],
        ['E4', 33, 1, 0],
      ]),
    },
  },
  // 17. 命运交响曲 (Beethoven Symphony No. 5, C minor -> C major, totalBeats = 36)
  {
    id: 'fate',
    number: 17,
    title: '命运交响曲',
    subtitle: '贝多芬 · 第五交响曲',
    composer: '贝多芬 · 第五交响曲',
    bpm: 112,
    totalBeats: 36,
    difficulty: 2,
    difficultyLabel: '进阶',
    themeColor: '#ffbf5e',
    themeBg: '#1d1530',
    instruments: ['violin', 'cello', 'french-horn', 'trombone'],
    tracks: {
      'violin': buildTrack([
        ['G4', 2, 0.5, 2, true], ['G4', 2.5, 0.5, 2], ['G4', 3, 0.5, 2], ['Eb4', 3.5, 2.5, 0, true],
        ['F4', 6, 0.5, 1, true], ['F4', 6.5, 0.5, 1], ['F4', 7, 0.5, 1], ['D4', 7.5, 2.5, 0, true],
        ['G4', 10, 0.5, 2], ['G4', 10.5, 0.5, 2], ['G4', 11, 0.5, 2], ['Eb4', 11.5, 0.5, 0],
        ['Ab4', 12, 0.5, 3], ['Ab4', 12.5, 0.5, 3], ['Ab4', 13, 0.5, 3], ['G4', 13.5, 0.5, 2],
        ['C5', 14, 1, 3], ['G4', 14, 1, 1], ['Bb4', 15, 0.5, 2], ['Ab4', 15.5, 0.5, 1],
        ['G4', 16, 1, 2, true], ['F4', 17, 1, 1], ['G4', 18, 2, 2, false, { special: 'trill', trillHits: 4 }],
        ['C5', 20, 0.5, 3, true], ['C5', 20.5, 0.5, 3], ['C5', 21, 0.5, 3], ['G4', 21.5, 1.5, 1],
        ['Ab4', 23, 0.5, 2], ['Ab4', 23.5, 0.5, 2], ['Ab4', 24, 0.5, 2], ['F4', 24.5, 1.5, 0],
        ['G4', 26, 1, 0, false, { special: 'gliss', glissTo: 3 }], ['C5', 27, 1, 3], ['D5', 28, 1, 2], ['Eb5', 29, 1, 3],
        ['E5', 30, 1, 3, true], ['G4', 30, 1, 1], ['D5', 31, 1, 2], ['C5', 32, 1, 0], ['B4', 33, 1, 1],
        ['C5', 34, 2, 2, true], ['E4', 34, 2, 0],
      ]),
      'cello': buildTrack([
        ['G3', 2, 0.5, 1, true], ['G3', 2.5, 0.5, 1], ['G3', 3, 0.5, 1], ['Eb3', 3.5, 2.5, 0],
        ['F3', 6, 0.5, 1, true], ['F3', 6.5, 0.5, 1], ['F3', 7, 0.5, 1], ['D3', 7.5, 2.5, 0],
        ['C3', 10, 2, 0], ['Eb3', 12, 2, 2],
        ['F3', 14, 2, 1], ['G3', 16, 2, 2],
        ['G3', 18, 2, 1, false, { special: 'trill', trillHits: 3 }],
        ['C3', 20, 2, 0, true], ['Eb3', 22, 2, 2],
        ['F3', 24, 2, 1], ['G3', 26, 2, 2],
        ['F3', 28, 1, 1], ['G3', 29, 1, 2],
        ['C3', 30, 2, 0, true], ['G3', 30, 2, 2], ['G3', 32, 2, 1],
        ['C3', 34, 2, 0, true], ['C4', 34, 2, 3],
      ]),
      'french-horn': buildTrack([
        ['G4', 2, 0.5, 2, true], ['G4', 2.5, 0.5, 2], ['G4', 3, 0.5, 2], ['Eb4', 3.5, 2.5, 0],
        ['F4', 6, 0.5, 1, true], ['F4', 6.5, 0.5, 1], ['F4', 7, 0.5, 1], ['D4', 7.5, 2.5, 0],
        ['C4', 10, 2, 0], ['Eb4', 12, 2, 1],
        ['F4', 14, 2, 2], ['G4', 16, 2, 3],
        ['G4', 18, 2, 2, true],
        ['G4', 20, 0.5, 2], ['G4', 20.5, 0.5, 2], ['G4', 21, 0.5, 2], ['Eb4', 21.5, 2.5, 0],
        ['F4', 24, 0.5, 1], ['F4', 24.5, 0.5, 1], ['F4', 25, 0.5, 1], ['D4', 25.5, 2.5, 0],
        ['C4', 28, 2, 0], ['E4', 30, 2, 2, true], ['G4', 32, 2, 3],
        ['C5', 34, 2, 3, true], ['C4', 34, 2, 1],
      ]),
      'trombone': buildTrack([
        ['G2', 2, 0.5, 0, true], ['G2', 2.5, 0.5, 0], ['G2', 3, 0.5, 0], ['Eb2', 3.5, 2.5, 1],
        ['F2', 6, 0.5, 0, true], ['F2', 6.5, 0.5, 0], ['F2', 7, 0.5, 0], ['D2', 7.5, 2.5, 1],
        ['C3', 10, 2, 2], ['G2', 12, 2, 0],
        ['F2', 14, 2, 1], ['G2', 16, 2, 2],
        ['G2', 18, 2, 0], ['C3', 20, 2, 2],
        ['G2', 22, 2, 1], ['F2', 24, 2, 0],
        ['G2', 26, 2, 2], ['C3', 28, 2, 1],
        ['C3', 30, 2, 0, true], ['G2', 32, 2, 2],
        ['C3', 34, 2, 0, true], ['G3', 34, 2, 3],
      ]),
    },
  },
  // 18. 康康舞曲 (Offenbach, D major, totalBeats = 34)
  {
    id: 'cancan',
    number: 18,
    title: '康康舞曲',
    subtitle: '奥芬巴赫 · 美好年代序曲',
    composer: '奥芬巴赫',
    bpm: 134,
    totalBeats: 34,
    difficulty: 2,
    difficultyLabel: '进阶',
    themeColor: '#ff7e9d',
    themeBg: '#361224',
    instruments: ['flute', 'trumpet', 'violin', 'drum-kit'],
    tracks: {
      'flute': buildTrack([
        ['D5', 2, 0.5, 0, true], ['D5', 2.5, 0.5, 1], ['E5', 3, 0.5, 2], ['Gb5', 3.5, 0.5, 3],
        ['G5', 4, 0.5, 2], ['Gb5', 4.5, 0.5, 1], ['E5', 5, 0.5, 0], ['D5', 5.5, 0.5, 1],
        ['D5', 6, 1, 0, true], ['Gb5', 7, 0.5, 2], ['G5', 7.5, 0.5, 3],
        ['A5', 8, 0.5, 3], ['A5', 8.5, 0.5, 3], ['G5', 9, 0.5, 2], ['Gb5', 9.5, 0.5, 1],
        ['E5', 10, 1, 0, true], ['E5', 11, 1.5, 2, false, { special: 'trill', trillHits: 4 }], ['D5', 12.5, 0.5, 1],
        ['E5', 13, 0.5, 2], ['Gb5', 13.5, 0.5, 3],
        ['G5', 14, 0.5, 2, true], ['Gb5', 14.5, 0.5, 1], ['E5', 15, 0.5, 0], ['Db5', 15.5, 0.5, 1],
        ['D5', 16, 1, 0], ['D5', 17, 1, 0, false, { special: 'gliss', glissTo: 3 }],
        ['D5', 18, 0.5, 0, true], ['A5', 18, 0.5, 2], ['D5', 18.5, 0.5, 0], ['E5', 19, 0.5, 1], ['Gb5', 19.5, 0.5, 2],
        ['G5', 20, 0.5, 3], ['Gb5', 20.5, 0.5, 2], ['E5', 21, 0.5, 1], ['D5', 21.5, 0.5, 0],
        ['A5', 22, 0.5, 3, true], ['A5', 22.5, 0.5, 3], ['B5', 23, 0.5, 2], ['A5', 23.5, 0.5, 1],
        ['G5', 24, 0.5, 0], ['Gb5', 24.5, 0.5, 1], ['E5', 25, 0.5, 2], ['D5', 25.5, 0.5, 3],
        ['G5', 26, 1.5, 2, false, { special: 'trill', trillHits: 3 }], ['Gb5', 27.5, 0.5, 1],
        ['E5', 28, 0.5, 0], ['Gb5', 28.5, 0.5, 1], ['G5', 29, 0.5, 2], ['A5', 29.5, 0.5, 3],
        ['A5', 30, 0.5, 3, true], ['D5', 30, 0.5, 1], ['G5', 30.5, 0.5, 2], ['Gb5', 31, 0.5, 1], ['E5', 31.5, 0.5, 0],
        ['D5', 32, 2, 0, true], ['D6', 32, 2, 3],
      ]),
      'trumpet': buildTrack([
        ['D4', 2, 1, 0, true], ['Gb4', 3, 1, 2], ['G4', 4, 1, 3], ['A4', 5, 1, 2],
        ['D4', 6, 1, 0, true], ['Gb4', 7, 1, 2], ['A4', 8, 1, 3], ['Gb4', 9, 1, 1],
        ['E4', 10, 1, 0], ['A4', 11, 1.5, 2, false, { special: 'trill', trillHits: 3 }], ['G4', 12.5, 0.5, 1],
        ['Gb4', 13, 1, 2], ['G4', 14, 1, 3], ['A4', 15, 1, 2],
        ['D4', 16, 1, 0, true], ['A4', 17, 1, 3],
        ['D4', 18, 1, 0, true], ['D5', 18, 1, 2], ['Gb4', 19, 1, 1], ['G4', 20, 1, 2], ['A4', 21, 1, 3],
        ['A4', 22, 0.5, 3], ['A4', 22.5, 0.5, 3], ['B4', 23, 0.5, 2], ['A4', 23.5, 0.5, 1],
        ['G4', 24, 1, 0], ['Gb4', 25, 1, 1],
        ['G4', 26, 1, 2, true], ['A4', 27, 1, 3], ['E4', 28, 1, 0], ['A4', 29, 1, 2],
        ['Gb4', 30, 1, 1, true], ['E4', 31, 1, 0],
        ['D4', 32, 2, 0, true], ['D5', 32, 2, 3],
      ]),
      'violin': buildTrack([
        ['D4', 2, 0.5, 0, true], ['A4', 2.5, 0.5, 2], ['Gb4', 3, 0.5, 1], ['A4', 3.5, 0.5, 2],
        ['G4', 4, 0.5, 3], ['A4', 4.5, 0.5, 2], ['E4', 5, 0.5, 0], ['A4', 5.5, 0.5, 2],
        ['D4', 6, 0.5, 0, true], ['A4', 6.5, 0.5, 2], ['Gb4', 7, 0.5, 1], ['A4', 7.5, 0.5, 2],
        ['A4', 8, 0.5, 3], ['Gb4', 8.5, 0.5, 1], ['G4', 9, 0.5, 2], ['A4', 9.5, 0.5, 3],
        ['E4', 10, 0.5, 0, true], ['A4', 10.5, 0.5, 2], ['E4', 11, 0.5, 0], ['A4', 11.5, 0.5, 2],
        ['E4', 12, 0.5, 0], ['A4', 12.5, 0.5, 2], ['Gb4', 13, 0.5, 1], ['A4', 13.5, 0.5, 2],
        ['G4', 14, 0.5, 3], ['Gb4', 14.5, 0.5, 1], ['E4', 15, 0.5, 0], ['Db4', 15.5, 0.5, 1],
        ['D4', 16, 1, 0, false, { special: 'gliss', glissTo: 3 }], ['D5', 17, 1, 3],
        ['D5', 18, 0.5, 0, true], ['Gb4', 18, 0.5, 2], ['D5', 18.5, 0.5, 0], ['E5', 19, 0.5, 1], ['Gb5', 19.5, 0.5, 2],
        ['G5', 20, 0.5, 3], ['Gb5', 20.5, 0.5, 2], ['E5', 21, 0.5, 1], ['D5', 21.5, 0.5, 0],
        ['A4', 22, 0.5, 3, true], ['A4', 22.5, 0.5, 3], ['B4', 23, 0.5, 2], ['A4', 23.5, 0.5, 1],
        ['G4', 24, 0.5, 0], ['Gb4', 24.5, 0.5, 1], ['E4', 25, 0.5, 2], ['D4', 25.5, 0.5, 3],
        ['G5', 26, 1, 3, false, { special: 'gliss', glissTo: 0 }], ['G4', 27, 1, 0],
        ['E4', 28, 0.5, 0], ['Gb4', 28.5, 0.5, 1], ['G4', 29, 0.5, 2], ['A4', 29.5, 0.5, 3],
        ['D5', 30, 1, 2, true], ['A4', 31, 1, 1],
        ['D4', 32, 2, 0, true], ['D5', 32, 2, 3],
      ]),
      'drum-kit': buildTrack([
        ['KICK', 2, 0.5, 0, true], ['HIHAT', 2.5, 0.5, 2], ['SNARE', 3, 0.5, 1], ['HIHAT', 3.5, 0.5, 2],
        ['KICK', 4, 0.5, 0], ['HIHAT', 4.5, 0.5, 2], ['SNARE', 5, 0.5, 1], ['HIHAT', 5.5, 0.5, 2],
        ['KICK', 6, 0.5, 0, true], ['HIHAT', 6.5, 0.5, 2], ['SNARE', 7, 0.5, 1], ['HIHAT', 7.5, 0.5, 2],
        ['KICK', 8, 0.5, 0], ['HIHAT', 8.5, 0.5, 2], ['SNARE', 9, 0.5, 1], ['CRASH', 9.5, 0.5, 3],
        ['KICK', 10, 0.5, 0], ['HIHAT', 10.5, 0.5, 2], ['SNARE', 11, 0.5, 1], ['SNARE', 11.5, 0.5, 1],
        ['KICK', 12, 0.5, 0], ['HIHAT', 12.5, 0.5, 2], ['SNARE', 13, 0.5, 1], ['HIHAT', 13.5, 0.5, 2],
        ['KICK', 14, 0.5, 0], ['HIHAT', 14.5, 0.5, 2], ['SNARE', 15, 0.5, 1], ['HIHAT', 15.5, 0.5, 2],
        ['CRASH', 16, 1, 3, true], ['SNARE', 17, 1, 1],
        ['KICK', 18, 0.5, 0, true], ['HIHAT', 18.5, 0.5, 2], ['SNARE', 19, 0.5, 1], ['HIHAT', 19.5, 0.5, 2],
        ['KICK', 20, 0.5, 0], ['HIHAT', 20.5, 0.5, 2], ['SNARE', 21, 0.5, 1], ['HIHAT', 21.5, 0.5, 2],
        ['KICK', 22, 0.5, 0, true], ['HIHAT', 22.5, 0.5, 2], ['SNARE', 23, 0.5, 1], ['HIHAT', 23.5, 0.5, 2],
        ['KICK', 24, 0.5, 0], ['HIHAT', 24.5, 0.5, 2], ['SNARE', 25, 0.5, 1], ['CRASH', 25.5, 0.5, 3],
        ['KICK', 26, 0.5, 0], ['HIHAT', 26.5, 0.5, 2], ['SNARE', 27, 0.5, 1], ['HIHAT', 27.5, 0.5, 2],
        ['KICK', 28, 0.5, 0], ['HIHAT', 28.5, 0.5, 2], ['SNARE', 29, 0.5, 1], ['SNARE', 29.5, 0.5, 1],
        ['KICK', 30, 0.5, 0, true], ['SNARE', 30.5, 0.5, 1], ['SNARE', 31, 0.5, 1], ['CRASH', 31.5, 0.5, 3],
        ['KICK', 32, 2, 0, true], ['CRASH', 32, 2, 3],
      ]),
    },
  },
  // 19. 梁祝 (Butterfly Lovers, G major pentatonic, totalBeats = 34)
  {
    id: 'butterfly',
    number: 19,
    title: '梁祝',
    subtitle: '何占豪 / 陈钢 · 国风协奏',
    composer: '何占豪 / 陈钢 · 国风协奏',
    bpm: 88,
    totalBeats: 34,
    difficulty: 2,
    difficultyLabel: '进阶',
    themeColor: '#7be8d0',
    themeBg: '#0f2735',
    instruments: ['violin', 'erhu', 'guzheng', 'flute'],
    tracks: {
      'violin': buildTrack([
        ['G4', 2, 2, 0, true], ['B4', 4, 1, 1], ['D5', 5, 1, 2],
        ['E5', 6, 1.5, 3, true], ['G5', 7.5, 0.5, 3], ['D5', 8, 2, 2],
        ['B4', 10, 1, 1], ['D5', 11, 1, 2], ['G4', 12, 1, 0], ['A4', 13, 1, 1],
        ['B4', 14, 2, 2, true], ['A4', 16, 2, 1, false, { special: 'trill', trillHits: 3 }],
        ['D5', 18, 1, 2, true], ['G4', 18, 1, 0], ['E5', 19, 1, 3], ['G5', 20, 1, 3, false, { special: 'gliss', glissTo: 0 }], ['D5', 21, 1, 2],
        ['B4', 22, 1, 1], ['A4', 23, 1, 0], ['G4', 24, 2, 1],
        ['A4', 26, 1, 1, true], ['B4', 27, 1, 2], ['D5', 28, 1, 3], ['B4', 29, 1, 2],
        ['A4', 30, 1, 1], ['G4', 31, 1, 0],
        ['G4', 32, 2, 0, true], ['G5', 32, 2, 3],
      ]),
      'erhu': buildTrack([
        ['G4', 2, 2, 0, true], ['A4', 4, 1, 1], ['B4', 5, 1, 2],
        ['D5', 6, 2, 3], ['B4', 8, 2, 2],
        ['G4', 10, 2, 0], ['E4', 12, 2, 1],
        ['G4', 14, 2, 0, true], ['D4', 16, 2, 2],
        ['B4', 18, 2, 2, true], ['E4', 18, 2, 0], ['D5', 20, 2, 3],
        ['A4', 22, 2, 1], ['G4', 24, 2, 0],
        ['A4', 26, 2, 1, false, { special: 'trill', trillHits: 3 }], ['B4', 28, 2, 2],
        ['A4', 30, 1, 1], ['E4', 31, 1, 0],
        ['G4', 32, 2, 0, true], ['D5', 32, 2, 2],
      ]),
      'guzheng': buildTrack([
        ['G3', 2, 1, 0, false, { special: 'gliss', glissTo: 3 }], ['D4', 3, 1, 1], ['G4', 4, 1, 2], ['B4', 5, 1, 3],
        ['C4', 6, 1, 0, true], ['G4', 7, 1, 2], ['D4', 8, 1, 1], ['G4', 9, 1, 2],
        ['G3', 10, 1, 0], ['D4', 11, 1, 1], ['A3', 12, 1, 2], ['E4', 13, 1, 3],
        ['B3', 14, 1, 3, false, { special: 'gliss', glissTo: 0 }], ['G4', 15, 1, 1], ['D4', 16, 1, 2], ['A4', 17, 1, 3],
        ['G3', 18, 1, 0, true], ['G4', 18, 1, 2], ['D4', 19, 1, 1], ['C4', 20, 1, 0, false, { special: 'gliss', glissTo: 3 }], ['G4', 21, 1, 2],
        ['B3', 22, 1, 1], ['D4', 23, 1, 2], ['G3', 24, 2, 0],
        ['A3', 26, 1, 0, true], ['E4', 27, 1, 1], ['G4', 28, 1, 2], ['B4', 29, 1, 3],
        ['D4', 30, 1, 1], ['G4', 31, 1, 2],
        ['G3', 32, 2, 0, true], ['G4', 32, 2, 3],
      ]),
      'flute': buildTrack([
        ['D5', 2, 2, 2], ['B4', 4, 2, 1],
        ['E5', 6, 2, 3], ['D5', 8, 2, 2],
        ['B4', 10, 2, 1], ['A4', 12, 2, 0],
        ['B4', 14, 2, 2, true], ['A4', 16, 2, 1],
        ['D5', 18, 2, 2, false, { special: 'trill', trillHits: 3 }], ['G5', 20, 2, 3],
        ['E5', 22, 2, 2], ['D5', 24, 2, 1],
        ['B4', 26, 2, 0], ['D5', 28, 2, 2],
        ['B4', 30, 1, 1], ['A4', 31, 1, 0],
        ['G4', 32, 2, 0, true], ['G5', 32, 2, 3],
      ]),
    },
  },
  // 20. 匈牙利舞曲第五号 (Brahms, G minor, totalBeats = 34)
  {
    id: 'hungarian',
    number: 20,
    title: '匈牙利舞曲第五号',
    subtitle: '勃拉姆斯 · 布达佩斯终章',
    composer: '勃拉姆斯',
    bpm: 126,
    totalBeats: 34,
    difficulty: 3,
    difficultyLabel: '大师',
    themeColor: '#ff9c4d',
    themeBg: '#331412',
    instruments: ['violin', 'clarinet', 'piano', 'cello', 'snare-drum'],
    tracks: {
      'violin': buildTrack([
        ['D4', 2, 1, 0, true], ['G4', 3, 0.5, 2], ['Bb4', 3.5, 0.5, 3],
        ['D5', 4, 1.5, 3], ['C5', 5.5, 0.5, 2],
        ['Bb4', 6, 0.5, 1, true], ['A4', 6.5, 0.5, 0], ['G4', 7, 1, 1],
        ['A4', 8, 0.5, 2], ['G4', 8.5, 0.5, 1], ['Gb4', 9, 1, 0],
        ['Bb4', 10, 1.5, 3, false, { special: 'trill', trillHits: 4 }], ['A4', 11.5, 0.5, 2],
        ['G4', 12, 1, 1], ['D4', 13, 1, 0],
        ['D5', 14, 0.5, 3, true], ['C5', 14.5, 0.5, 2], ['Bb4', 15, 0.5, 1], ['A4', 15.5, 0.5, 0],
        ['G4', 16, 1, 0, false, { special: 'gliss', glissTo: 3 }], ['G5', 17, 1, 3],
        ['G5', 18, 0.5, 3, true], ['Bb4', 18, 0.5, 1], ['G5', 18.5, 0.5, 3], ['F5', 19, 0.5, 2], ['Eb5', 19.5, 0.5, 1],
        ['D5', 20, 0.5, 0], ['Eb5', 20.5, 0.5, 1], ['D5', 21, 0.5, 0], ['C5', 21.5, 0.5, 2],
        ['Bb4', 22, 0.5, 1, true], ['D5', 22.5, 0.5, 3], ['C5', 23, 0.5, 2], ['Bb4', 23.5, 0.5, 1],
        ['A4', 24, 1, 0], ['D5', 25, 1.5, 3, false, { special: 'trill', trillHits: 4 }], ['C5', 26.5, 0.5, 2],
        ['Bb4', 27, 0.5, 1], ['A4', 27.5, 0.5, 0],
        ['G4', 28, 1, 0, false, { special: 'gliss', glissTo: 3 }], ['D5', 29, 1, 3],
        ['G5', 30, 0.5, 3, true], ['G4', 30, 0.5, 1], ['F5', 30.5, 0.5, 2], ['D5', 31, 0.5, 1], ['Bb4', 31.5, 0.5, 0],
        ['G4', 32, 2, 0, true], ['G5', 32, 2, 3],
      ]),
      'clarinet': buildTrack([
        ['D4', 2, 1, 0, true], ['G4', 3, 1, 2], ['Bb4', 4, 1, 3], ['A4', 5, 1, 2],
        ['G4', 6, 1, 1], ['D4', 7, 1, 0], ['Gb4', 8, 1, 1], ['A4', 9, 1, 2],
        ['Bb4', 10, 1, 3, true], ['G4', 11, 1, 1], ['D4', 12, 1, 0], ['Gb4', 13, 1, 1],
        ['G4', 14, 1, 2], ['Bb4', 15, 1, 3], ['A4', 16, 2, 2, false, { special: 'trill', trillHits: 3 }],
        ['Bb4', 18, 1, 3, true], ['D4', 18, 1, 1], ['A4', 19, 1, 2], ['G4', 20, 1, 1], ['Gb4', 21, 1, 0],
        ['G4', 22, 1, 1], ['Bb4', 23, 1, 3], ['A4', 24, 1, 2], ['Gb4', 25, 1, 0],
        ['G4', 26, 1, 1], ['Bb4', 27, 1, 3], ['D5', 28, 1, 3], ['A4', 29, 1, 2],
        ['G4', 30, 1, 1, true], ['Gb4', 31, 1, 0],
        ['G4', 32, 2, 1, true], ['D5', 32, 2, 3],
      ]),
      'piano': buildTrack([
        ['G3', 2, 1, 0, true], ['G4', 2, 1, 2], ['D4', 3, 1, 1], ['G3', 4, 1, 0], ['D4', 5, 1, 1],
        ['G3', 6, 1, 0], ['D4', 7, 1, 1], ['D3', 8, 1, 0], ['A3', 9, 1, 2],
        ['G3', 10, 1, 0, true], ['D4', 11, 1, 1], ['D3', 12, 1, 0], ['A3', 13, 1, 2],
        ['G3', 14, 1, 0, false, { special: 'gliss', glissTo: 3 }], ['G4', 15, 1, 3], ['D3', 16, 1, 0], ['A3', 17, 1, 2],
        ['G3', 18, 1, 0, true], ['G4', 18, 1, 2], ['D4', 19, 1, 1], ['Bb3', 20, 1, 2], ['D4', 21, 1, 1],
        ['G3', 22, 1, 0], ['D4', 23, 1, 1], ['D3', 24, 1, 0], ['A3', 25, 1, 2],
        ['G3', 26, 1, 0, false, { special: 'gliss', glissTo: 3 }], ['G4', 27, 1, 3], ['D3', 28, 1, 0], ['A3', 29, 1, 2],
        ['G3', 30, 1, 0, true], ['D4', 31, 1, 1],
        ['G3', 32, 2, 0, true], ['G4', 32, 2, 3],
      ]),
      'cello': buildTrack([
        ['G2', 2, 2, 0, true], ['Bb2', 4, 2, 1],
        ['D3', 6, 2, 2], ['A2', 8, 2, 1],
        ['G2', 10, 2, 0, true], ['Gb2', 12, 2, 0],
        ['G2', 14, 2, 1], ['D3', 16, 2, 2],
        ['G2', 18, 2, 0, true], ['D3', 18, 2, 2], ['Bb2', 20, 2, 1],
        ['G2', 22, 2, 0], ['D3', 24, 2, 2],
        ['G2', 26, 2, 1], ['D3', 28, 2, 2],
        ['G2', 30, 2, 0, true],
        ['G2', 32, 2, 0, true], ['G3', 32, 2, 3],
      ]),
      'snare-drum': buildTrack([
        ['SNARE', 2, 0.5, 0, true], ['RIM', 2.5, 0.5, 1], ['SNARE', 3, 0.5, 2], ['SNARE', 3.5, 0.5, 3],
        ['FLAM', 4, 1, 1], ['SNARE', 5, 1, 0],
        ['SNARE', 6, 0.5, 0], ['RIM', 6.5, 0.5, 1], ['SNARE', 7, 0.5, 2], ['SNARE', 7.5, 0.5, 3],
        ['ROLL', 8, 2, 2],
        ['FLAM', 10, 1, 0, true], ['SNARE', 11, 0.5, 1], ['SNARE', 11.5, 0.5, 2],
        ['FLAM', 12, 1, 3], ['SNARE', 13, 1, 1],
        ['SNARE', 14, 0.5, 0], ['SNARE', 14.5, 0.5, 1], ['RIM', 15, 0.5, 2], ['RIM', 15.5, 0.5, 3],
        ['ROLL', 16, 2, 0],
        ['FLAM', 18, 0.5, 0, true], ['SNARE', 18.5, 0.5, 1], ['RIM', 19, 0.5, 2], ['SNARE', 19.5, 0.5, 3],
        ['FLAM', 20, 1, 1], ['SNARE', 21, 1, 2],
        ['SNARE', 22, 0.5, 0], ['RIM', 22.5, 0.5, 1], ['SNARE', 23, 0.5, 2], ['SNARE', 23.5, 0.5, 3],
        ['ROLL', 24, 2, 2],
        ['FLAM', 26, 1, 0, true], ['SNARE', 27, 0.5, 1], ['SNARE', 27.5, 0.5, 2],
        ['FLAM', 28, 1, 3], ['SNARE', 29, 1, 1],
        ['SNARE', 30, 0.5, 0, true], ['SNARE', 30.5, 0.5, 1], ['FLAM', 31, 0.5, 2], ['FLAM', 31.5, 0.5, 3],
        ['ROLL', 32, 2, 1, true],
      ]),
    },
  },
];

// ============================================================================
// Progress & Progression Helpers (Whole-Game Progression Rules)
// - Pieces 1 and 12 are open from the start.
// - Piece N opens once Piece N-1 has at least 1 star.
// - Parts inside a piece unlock in order; finished parts stay unlocked.
// ============================================================================
export function countUnlockedParts(state) {
  if (!state || !state.progress) return 0;
  let total = 0;
  for (const piece of PIECES) {
    const p = state.progress[piece.id];
    if (!p || !p.parts) continue;
    for (const inst of piece.instruments) {
      if (p.parts[inst] && p.parts[inst].unlocked) total++;
    }
  }
  return total;
}

export function getPieceTotalStars(state, pieceId) {
  const piece = PIECES.find((p) => p.id === pieceId);
  if (!piece || !state || !state.progress || !state.progress[pieceId]) return 0;
  const parts = state.progress[pieceId].parts || {};
  let stars = 0;
  for (const inst of piece.instruments) {
    stars += (parts[inst] && parts[inst].stars) || 0;
  }
  return stars;
}

export function isPieceComplete(state, pieceId) {
  const piece = PIECES.find((p) => p.id === pieceId);
  if (!piece || !state || !state.progress || !state.progress[pieceId]) return false;
  const parts = state.progress[pieceId].parts || {};
  return piece.instruments.every((inst) => parts[inst] && parts[inst].unlocked);
}

export function countCompletedPieces(state) {
  return PIECES.filter((p) => isPieceComplete(state, p.id)).length;
}

export function countThreeStarParts(state) {
  if (!state || !state.progress) return 0;
  let total = 0;
  for (const piece of PIECES) {
    const p = state.progress[piece.id];
    if (!p || !p.parts) continue;
    for (const inst of piece.instruments) {
      if (p.parts[inst] && p.parts[inst].stars >= 3) total++;
    }
  }
  return total;
}

export function isPieceUnlocked(state, piece) {
  if (!piece) return false;
  if (piece.number === 1 || piece.number === 12 || piece.number === 17) return true;
  const prev = PIECES.find((p) => p.number === piece.number - 1);
  if (!prev) return true;
  return getPieceTotalStars(state, prev.id) >= 1;
}

export function isPartPlayable(state, piece, instrumentId) {
  if (!piece || !isPieceUnlocked(state, piece)) return false;
  const idx = piece.instruments.indexOf(instrumentId);
  if (idx <= 0) return idx === 0;
  const parts = (state && state.progress && state.progress[piece.id] && state.progress[piece.id].parts) || {};
  if (parts[instrumentId]?.unlocked) return true;
  const prevInst = piece.instruments[idx - 1];
  return Boolean(parts[prevInst]?.unlocked);
}

export function countOwnedCustomItems(state) {
  if (!state) return 0;
  let total = 0;
  for (const key of ['ownedSkins', 'ownedBacks', 'ownedPodiums', 'ownedHitFx', 'ownedThemes', 'ownedAuras']) {
    const arr = state[key];
    if (Array.isArray(arr)) total += Math.max(0, arr.length - 1);
  }
  return total;
}

export function getClearedParts(state, pieceOrId) {
  const piece = typeof pieceOrId === 'string' ? PIECES.find((p) => p.id === pieceOrId) : pieceOrId;
  if (!piece) return [];
  const parts = (state && state.progress && state.progress[piece.id] && state.progress[piece.id].parts) || {};
  return piece.instruments.filter((inst) => Boolean(parts[inst]?.unlocked));
}
