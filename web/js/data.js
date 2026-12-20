// ============================================================================
// penguin orchestra — Musical Data, 11 Concert Pieces, 10 Instruments,
// Calibrated Costume Anchors & Score-Sheet Tasks
// ============================================================================

export const INSTRUMENTS = {
  flute: {
    id: 'flute',
    name: '长笛',
    en: 'Flute',
    sprite: 'assets/penguins3d/flute.png',
    aspect: 0.764,
    accent: '#e8d5a3',
    role: '主旋律 · 木管',
  },
  clarinet: {
    id: 'clarinet',
    name: '单簧管',
    en: 'Clarinet',
    sprite: 'assets/penguins3d/clarinet.png',
    aspect: 0.591,
    accent: '#d4b483',
    role: '和声 · 木管',
  },
  trombone: {
    id: 'trombone',
    name: '长号',
    en: 'Trombone',
    sprite: 'assets/penguins3d/trombone.png',
    aspect: 0.845,
    accent: '#e0a94c',
    role: '低音 · 铜管',
  },
  'french-horn': {
    id: 'french-horn',
    name: '圆号',
    en: 'French Horn',
    sprite: 'assets/penguins3d/french-horn.png',
    aspect: 0.759,
    accent: '#f0b85a',
    role: '中音 · 铜管',
  },
  'drum-kit': {
    id: 'drum-kit',
    name: '爵士鼓',
    en: 'Drum Kit',
    sprite: 'assets/penguins3d/drum-kit.png',
    aspect: 0.988,
    accent: '#d97b54',
    role: '节拍 · 打击乐',
  },
  oboe: {
    id: 'oboe',
    name: '双簧管',
    en: 'Oboe',
    sprite: 'assets/penguins3d/oboe.png',
    aspect: 0.502,
    accent: '#d6b67c',
    role: '副旋律 · 木管',
  },
  violin: {
    id: 'violin',
    name: '小提琴',
    en: 'Violin',
    sprite: 'assets/penguins3d/violin.png',
    aspect: 0.841,
    accent: '#e69b53',
    role: '华彩 · 弦乐',
  },
  cello: {
    id: 'cello',
    name: '大提琴',
    en: 'Cello',
    sprite: 'assets/penguins3d/cello.png',
    aspect: 0.632,
    accent: '#c98642',
    role: '低音 · 弦乐',
  },
  piano: {
    id: 'piano',
    name: '钢琴',
    en: 'Piano',
    sprite: 'assets/penguins3d/piano.png',
    aspect: 0.957,
    accent: '#e5be78',
    role: '伴奏 · 键盘',
  },
  'snare-drum': {
    id: 'snare-drum',
    name: '小军鼓',
    en: 'Snare Drum',
    sprite: 'assets/penguins3d/snare-drum.png',
    aspect: 0.582,
    accent: '#d69054',
    role: '进行曲 · 打击乐',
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
];

// Stage customization: 4 zero-clipping procedural Hit FX styles (identical IDs & prices across Web & Godot).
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

// Convert compact score tuples [pitch, beat, dur, lane] into full note objects.
// dur <= 0.65 => 'eighth' (short tap), 0.65 < dur < 1.5 => 'quarter' (tap), dur >= 1.5 => 'half' (hold & release)
function buildTrack(tuples) {
  return tuples.map(([pitch, beat, dur, lane], idx) => {
    const noteType = dur <= 0.65 ? 'eighth' : dur >= 1.5 ? 'half' : 'quarter';
    return {
      id: idx,
      pitch,
      freq: noteToFreq(pitch),
      beat,
      dur,
      lane: lane % 4,
      noteType,
      notation: noteNotation(dur),
      isHold: noteType === 'half',
    };
  });
}

// ============================================================================
// 11 Public-Domain Concert Pieces with Aligned Multi-Instrument Split Parts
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
];

// ============================================================================
// Progress & Progression Helpers (Whole-Game Progression Rules)
// - Piece 1 is open from the start.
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
  if (piece.number === 1) return true;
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

export function getClearedParts(state, pieceOrId) {
  const piece = typeof pieceOrId === 'string' ? PIECES.find((p) => p.id === pieceOrId) : pieceOrId;
  if (!piece) return [];
  const parts = (state && state.progress && state.progress[piece.id] && state.progress[piece.id].parts) || {};
  return piece.instruments.filter((inst) => Boolean(parts[inst]?.unlocked));
}
