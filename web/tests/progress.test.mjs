import test, { beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { storage } from '../js/storage.js';
import { audio } from '../js/audio.js';
import {
  AVATAR_OPTIONS, BACK_ORNAMENTS, CONCERT_TOURS, CONDUCTOR_SKINS, INSTRUMENTS, STAGE_PODIUMS,
  getBackById, getPodiumById, getSkinById, noteNotation, countOwnedCustomItems,
  HIT_EFFECTS, PERFORMANCE_THEMES, STAGE_AURAS, isPartPlayable, isPieceUnlocked, PIECES, TASKS,
} from '../js/data.js';
import { buildRelayCode, decodeShareCode } from '../js/share-code.js';

const key = 'penguin_orchestra_accounts_v2';
let files;

beforeEach(() => {
  files = new Map();
  Object.defineProperty(globalThis, 'localStorage', {
    configurable: true,
    value: {
      getItem: k => files.get(k) ?? null,
      setItem: (k, v) => files.set(k, v),
      removeItem: k => files.delete(k),
    },
  });
});

test('entering as a guest preserves existing profiles and reuses the same local save', () => {
  const { user } = storage.register({ username: 'guest', password: 'test' });
  storage.logout();
  const visitor = storage.enterGuest();
  assert.notEqual(visitor.username, user.username);
  assert.equal(visitor.coins, 80);
  assert.equal(storage.getCurrentUsername(), visitor.username);
  visitor.coins += 12;
  storage.saveUser(visitor);
  storage.logout();
  assert.equal(storage.enterGuest().coins, 92);
  assert.deepEqual(storage.getAccounts().guest, user);
  assert.equal(Object.keys(storage.getAccounts()).length, 2);
});

test('an unreadable save is left intact even when the guest plays a song', () => {
  for (const bad of ['{', 'null', '[]']) {
    files.set(key, bad);
    const visitor = storage.enterGuest();
    assert.ok(visitor.guest);
    assert.equal(storage.saveUser(visitor), false);
    assert.equal(files.get(key), bad);
  }
});

test('a read-only browser can still continue with its existing guest', () => {
  const guest = storage.enterGuest();
  guest.coins = 103;
  storage.saveUser(guest);
  storage.logout();
  localStorage.setItem = () => { throw new Error('read only'); };
  const restored = storage.enterGuest();
  assert.equal(restored.coins, 103);
  assert.equal(storage.saveUser(restored), false);
});

test('a demonstration never grants points, coins or unlocks', () => {
  const visitor = storage.enterGuest();
  const initial = structuredClone(visitor);
  const song = PIECES[0];
  storage.recordPerformance(visitor, song.id, song.instruments[0], {
    demo: true, passed: true, score: 12345, stars: 3, accuracy: 100, maxCombo: 32, coinsEarned: 70,
  });
  assert.deepEqual(visitor, initial);
  assert.deepEqual(storage.getCurrentUser(), initial);
});

test('only real parts unlock in order, with a single first-pass bonus and one claim per task', () => {
  const visitor = storage.enterGuest();
  const [song, second] = PIECES;
  const [firstPart, secondPart] = song.instruments;
  assert.equal(isPartPlayable(visitor, song, 'invalid'), false);
  assert.equal(isPartPlayable(visitor, song, firstPart), true);
  assert.equal(isPartPlayable(visitor, song, secondPart), false);
  assert.equal(isPieceUnlocked(visitor, second), false);
  const play = score => storage.recordPerformance(visitor, song.id, firstPart, {
    passed: true, score, stars: 3, accuracy: 100, maxCombo: 32, coinsEarned: 70,
  });
  const first = play(18550);
  assert.equal(first.newlyUnlocked, true);
  assert.equal(visitor.coins, 170);
  assert.equal(isPartPlayable(visitor, song, secondPart), true);
  assert.equal(isPieceUnlocked(visitor, second), true);
  const again = play(17000);
  assert.equal(again.newlyUnlocked, false);
  assert.equal(again.isNewBest, false);
  assert.equal(visitor.coins, 240);
  const reward = TASKS.find(task => task.id === 'combo_12');
  assert.equal(storage.claimTask(visitor, reward), true);
  assert.equal(storage.claimTask(visitor, reward), false);
  const restored = storage.getCurrentUser();
  assert.equal(restored.coins, 240 + reward.reward);
  assert.equal(restored.progress[song.id].parts[firstPart].bestScore, 18550);
});

test('stage customization buys hit FX, themes, and auras and migrates legacy costume saves cleanly', () => {
  const visitor = storage.enterGuest();
  const goldNotes = HIT_EFFECTS.find(f => f.id === 'fx_gold_notes');
  const baroque = STAGE_AURAS.find(a => a.id === 'aura_baroque');
  const swan = PERFORMANCE_THEMES.find(t => t.id === 'theme_swan');
  assert.ok(goldNotes && baroque && swan);
  assert.equal(visitor.equippedHitFx, 'fx_prism');
  assert.equal(visitor.equippedTheme, 'theme_classic');
  assert.equal(visitor.equippedAura, 'aura_none');
  assert.equal(storage.buyHitFx(visitor, goldNotes).ok, true);
  assert.equal(visitor.coins, 30);
  assert.equal(visitor.equippedHitFx, 'fx_gold_notes');
  assert.equal(storage.buyAura(visitor, baroque).ok, false);
  visitor.coins += 160;
  assert.equal(storage.buyAura(visitor, baroque).ok, true);
  assert.equal(storage.buyTheme(visitor, swan).ok, true);
  assert.equal(visitor.equippedAura, 'aura_baroque');
  assert.equal(visitor.equippedTheme, 'theme_swan');
  const customTask = TASKS.find(t => t.id === 'equip_costume');
  assert.equal(customTask.getProgress(visitor), 1);

  // Legacy migration: drop obsolete dress-up keys while keeping coins, themes, auras & progress.
  files.set(key, JSON.stringify({
    legacy_player: {
      username: 'legacy_player',
      coins: 120,
      ownedCostumes: ['bowtie', 'hat', 'cape'],
      equipped: { bowtie: true, hat: true, cape: true },
      ownedThemes: ['theme_jade'],
      equippedTheme: 'theme_jade',
      ownedAuras: ['aura_staff'],
      equippedAura: 'aura_staff',
    },
  }));
  const loginRes = storage.login({ username: 'legacy_player', password: '' });
  assert.equal(loginRes.ok, true);
  const loaded = loginRes.user;
  assert.equal(loaded.coins, 120);
  assert.equal('ownedCostumes' in loaded, false);
  assert.equal('equipped' in loaded, false);
  assert.equal(loaded.equippedHitFx, 'fx_prism');
  assert.equal(loaded.equippedTheme, 'theme_jade');
  assert.equal(loaded.equippedAura, 'aura_staff');
  assert.ok(loaded.ownedThemes.includes('theme_classic'));
  assert.ok(loaded.ownedAuras.includes('aura_none'));
});

test('three concert paths start independently, with 20 pieces and 76 aligned parts', () => {
  const user = storage.enterGuest();
  assert.equal(PIECES.length, 20);
  assert.equal(CONCERT_TOURS.length, 3);
  assert.equal(PIECES.reduce((sum, p) => sum + p.instruments.length, 0), 76);
  assert.deepEqual(PIECES.filter(p => isPieceUnlocked(user, p)).map(p => p.id), ['twinkle', 'clouds', 'fate']);
  assert.equal(Object.keys(INSTRUMENTS).length, 16);
  assert.deepEqual(AVATAR_OPTIONS.map(a => a.id).sort(), Object.keys(INSTRUMENTS).sort());
  for (const piece of PIECES) {
    let chords = 0;
    for (const inst of piece.instruments) {
      assert.ok(INSTRUMENTS[inst]);
      const notes = piece.tracks[inst];
      assert.equal(notes[0].beat, 2);
      assert.equal(Math.max(...notes.map(n => n.beat + n.dur)), piece.totalBeats);
      if (piece.number < 12) continue;
      assert.ok(notes.some(n => n.accent));
      for (const [i, note] of notes.entries()) {
        assert.equal(note.notation, noteNotation(note.dur));
        assert.ok(note.freq > 0);
        if (notes[i - 1]?.beat === note.beat) {
          assert.notEqual(notes[i - 1].lane, note.lane);
          assert.notEqual(notes[i - 2]?.beat, note.beat);
          chords++;
        }
      }
    }
    if (piece.number >= 12) assert.ok(chords > 0);
  }
});

test('legacy profiles keep purchases, reject unknown items and equip each catalog without double charging', () => {
  files.set(key, JSON.stringify({ old: {
    username: 'old', coins: 200, ownedSkins: ['bad', 'skin_guofeng', 'skin_guofeng'],
    equippedSkin: 'skin_royal_gold', ownedBacks: null, partMasterCleared: [],
  } }));
  const { user } = storage.login({ username: 'old', password: '' });
  assert.deepEqual(user.ownedSkins, ['skin_classic', 'skin_guofeng']);
  assert.deepEqual(user.partMasterCleared, {});
  for (const [name, catalog, lookup, prices] of [
    ['Skin', CONDUCTOR_SKINS, getSkinById, [0, 60, 85, 110, 140, 170]],
    ['Back', BACK_ORNAMENTS, getBackById, [0, 50, 90, 110, 140]],
    ['Podium', STAGE_PODIUMS, getPodiumById, [0, 65, 95, 125]],
  ]) {
    assert.deepEqual(catalog.map(item => item.price), prices);
    const [free, item] = catalog;
    const field = 'equipped' + name;
    const buy = storage['buy' + name];
    const equip = storage['equip' + name];
    assert.equal(user[field], free.id);
    assert.equal(lookup(item.id), item);
    assert.equal(lookup('bad'), free);
    assert.equal(equip(user, item.id), false);
    assert.equal(buy(user, 'bad').ok, false);
    assert.equal(buy(user, { ...item, price: 0 }).ok, true);
    assert.equal(user[field], item.id);
    assert.equal(equip(user, free.id), true);
    assert.equal(buy(user, item.id).alreadyOwned, true);
    assert.equal(storage.getCurrentUser()[field], item.id);
  }
  assert.equal(user.coins, 25);
  assert.equal(storage.buyPodium(user, STAGE_PODIUMS[3]).ok, false);
  assert.equal(storage.getCurrentUser().hasCustomizedStage, true);
});

test('practice gives ten coins only, master multiplies base coins and grants the first clear once', () => {
  const user = storage.enterGuest();
  const result = { passed: true, stars: 2, accuracy: 80, score: 2000, maxCombo: 20, coinsEarned: 45 };
  const play = (mode, overrides) => storage.recordPerformance(user, 'clouds', 'guzheng', { ...result, ...overrides }, mode);
  const initial = structuredClone(user);
  assert.equal(play('practice', { accuracy: 59 }).passed, false);
  assert.equal(play('practice', { accuracy: 60 }).passed, true);
  assert.deepEqual(storage.getCurrentUser(), { ...initial, coins: 100 });
  assert.equal(isPieceUnlocked(user, PIECES[12]), false);
  assert.equal(play('master', { passed: false, accuracy: 40, coinsEarned: 5 }).coinsEarned, 8);
  assert.deepEqual(user.partMasterCleared, {});
  assert.equal(play('master').coinsEarned, 88);
  assert.equal(play('master').coinsEarned, 68);
  assert.equal(isPartPlayable(user, PIECES[11], 'flute'), true);
  assert.equal(isPieceUnlocked(user, PIECES[12]), true);
  assert.equal(isPieceUnlocked(user, PIECES[1]), false);
  assert.equal(isPieceUnlocked(user, PIECES[13]), false);
  assert.equal(play('practice', { score: 9000, stars: 3 }).coinsEarned, 10);
  const saved = storage.getCurrentUser();
  assert.equal(saved.playsPassed, 2);
  assert.deepEqual(saved.partMasterCleared, { 'clouds:guzheng': true });
  assert.equal(saved.progress.clouds.parts.guzheng.bestScore, 2000);
  assert.equal(saved.progress.clouds.parts.guzheng.stars, 2);
  assert.equal(play().playMode, 'normal');
});

test('live solo cancels queued notes, releases sounding voices and preserves the loop clock', async () => {
  const mixer = new audio.constructor();
  mixer.ctx = { currentTime: 0 };
  mixer.ensureContext = () => mixer.ctx;
  mixer.preloadInstruments = async () => {};
  const log = [];
  mixer.playNote = (inst, note, dur, volume, at, nodes) => {
    log.push([inst, at]);
    nodes.add({ stop: () => log.push(['cancel', inst]) });
    return { stop: fade => log.push(['fade', inst, fade]) };
  };
  const piece = { id: 'test', bpm: 120, totalBeats: 4, tracks: {
    flute: [{ beat: 2, dur: 1 }], erhu: [{ beat: 2, dur: 1 }],
  } };
  try {
    mixer.playEnsemble(piece, ['flute', 'erhu'], null, null, { loop: true });
    await Promise.resolve();
    const token = mixer.ensembleToken;
    mixer.setEnsembleSolo('flute');
    assert.deepEqual(log.at(-1), ['cancel', 'erhu']);
    mixer.setEnsembleSolo('flute');
    assert.deepEqual(log.at(-1), ['erhu', 0.08]);
    mixer.ctx.currentTime = 0.1;
    mixer.setEnsemblePartMuted('flute', true);
    assert.deepEqual(log.at(-1), ['fade', 'flute', 0.06]);
    assert.equal(mixer.ensembleToken, token);
    mixer.playEnsemble(piece, ['flute', 'erhu']);
    assert.equal(mixer.isEnsemblePartMuted('flute'), true);
    mixer.playEnsemble({ ...piece, id: 'next' }, ['flute', 'erhu']);
    assert.equal(mixer.isEnsemblePartMuted('flute'), false);
  } finally {
    mixer.stopEnsemble();
  }
});

test('12 tasks track v2 milestones, owned items, claimAllTasks and ensemble progress', async () => {
  const user = storage.enterGuest();
  assert.equal(TASKS.length, 12);
  assert.equal(countOwnedCustomItems(user), 0);
  user.coins = 500;
  for (const [fn, item] of [
    ['buySkin', CONDUCTOR_SKINS[1]], ['buyBack', BACK_ORNAMENTS[1]], ['buyPodium', STAGE_PODIUMS[1]],
    ['buyHitFx', HIT_EFFECTS[1]], ['buyTheme', PERFORMANCE_THEMES[1]], ['buyAura', STAGE_AURAS[1]],
  ]) {
    assert.equal(storage[fn](user, item).ok, true);
  }
  assert.equal(countOwnedCustomItems(user), 6);
  storage.recordPerformance(user, 'clouds', 'guzheng', {
    passed: true, stars: 3, accuracy: 100, score: 5000, maxCombo: 30, coinsEarned: 70,
    fullCombo: true, allPerfect: true, accentHits: 20,
  }, 'master');
  const saved = storage.getCurrentUser();
  assert.equal(saved.fullComboClears, 1);
  assert.equal(saved.allPerfectClears, 1);
  assert.equal(saved.accentHitsTotal, 20);
  const gained = storage.claimAllTasks(saved, TASKS);
  assert.ok(gained >= 80 + 80 + 70 + 90 + 150);
  assert.equal(storage.claimAllTasks(saved, TASKS), 0);

  const mixer = new audio.constructor();
  mixer.ctx = { currentTime: 0.5 };
  mixer.ensureContext = () => mixer.ctx;
  mixer.preloadInstruments = async () => {};
  mixer.playNote = () => ({ stop: () => {} });
  const piece = { id: 'p', bpm: 120, totalBeats: 4, tracks: { flute: [{ beat: 2, dur: 1 }], erhu: [{ beat: 2, dur: 1 }] } };
  try {
    mixer.playEnsemble(piece, ['flute', 'erhu'], null, null, { loop: true });
    await Promise.resolve();
    assert.equal(mixer.hasAnyMutedPart(), false);
    mixer.setEnsemblePartMuted('erhu', true);
    assert.equal(mixer.hasAnyMutedPart(), true);
    mixer.ctx.currentTime = mixer.ensembleCycleOrigin + mixer.ensembleCycleDuration * 0.5;
    assert.ok(Math.abs(mixer.getEnsembleProgress() - 0.5) < 0.01);
  } finally {
    mixer.stopEnsemble();
  }
});

test('v2.2 tempo scaling, instrument motif isolation and ranked friend career stats', () => {
  const mixer = new audio.constructor();
  assert.equal(mixer.setEnsembleTempoScale(2.5), 1.35);
  assert.equal(mixer.setEnsembleTempoScale(0.2), 0.75);
  assert.equal(mixer.setEnsembleTempoScale(1.15), 1.15);
  mixer.ensureContext = () => null;
  mixer.playInstrumentMotif('guzheng');
  assert.equal(mixer.ensemblePlaying, false);
  mixer.stopInstrumentMotif();

  const { user: a } = storage.register({ username: 'a', password: '', nickname: '低星乐手' });
  const { user: b } = storage.register({ username: 'b', password: '', nickname: '高星乐手' });
  b.partMasterCleared = { 'twinkle:flute': true };
  b.fullComboClears = 2;
  b.allPerfectClears = 1;
  b.progress.twinkle.parts.flute = { unlocked: true, stars: 3, bestScore: 9999, bestAccuracy: 100 };
  storage.saveUser(b);
  assert.equal(storage.addFriendByNickname(a, '低星乐手').ok, false);
  assert.equal(storage.addFriendByNickname(a, '高星乐手').ok, true);
  const { user: c } = storage.register({ username: 'c', password: '', nickname: '中星乐手' });
  c.progress.twinkle.parts.flute = { unlocked: true, stars: 1, bestScore: 4000, bestAccuracy: 70 };
  storage.saveUser(c);
  assert.equal(storage.addFriendByNickname(a, '中星乐手').ok, true);
  const ranked = storage.getResolvedFriends(a);
  assert.deepEqual(ranked.map(f => f.nickname), ['高星乐手', '中星乐手']);
  assert.equal(ranked[0].masterClears, 1);
  assert.equal(ranked[0].fullComboClears, 2);
  assert.equal(ranked[0].allPerfectClears, 1);
});

test('v3.0 share codes round-trip safely, remote friends persist, duet & tour records save', () => {
  const guest = storage.enterGuest();
  const cardCode = storage.exportFriendCardCode(guest);
  assert.ok(cardCode.startsWith('GAOYA3:'));
  const parsedCard = decodeShareCode(cardCode);
  assert.equal(parsedCard.ok, true);
  assert.equal(parsedCard.type, 'card');
  assert.equal(decodeShareCode('BAD').ok, false);
  const remoteCard = { ...parsedCard.card, nickname: '跨端二胡手', stars: 42 };
  assert.equal(storage.importRemoteFriend(guest, remoteCard).ok, true);
  const loaded = storage.getCurrentUser();
  assert.ok(storage.getResolvedFriends(loaded).some(f => f.nickname === '跨端二胡手' && f.imported));

  const relayCode = buildRelayCode(guest, {
    piece: PIECES[18],
    instrumentId: 'erhu',
    accuracy: 96,
    score: 18500,
    stars: 3,
    allPerfect: false,
    timing: { events: [{ rating: 'perfect' }, { rating: 'perfect' }, { rating: 'miss' }, { rating: 'good' }] },
  });
  const parsedRelay = decodeShareCode(relayCode);
  assert.equal(parsedRelay.ok, true);
  assert.equal(parsedRelay.type, 'relay');
  assert.equal(parsedRelay.relay.mask, 'PPMG');

  const duetRes = storage.recordDuetResult(loaded, 'fate', 'violin', 'cello', 25000, 93, 30, { score: 12500, accuracy: 92 }, { score: 12500, accuracy: 94 });
  assert.equal(duetRes.passed, true);
  assert.equal(duetRes.stars, 3);
  assert.equal(loaded.progress.fate.parts.violin.unlocked, true);
  assert.equal(loaded.progress.fate.parts.cello.unlocked, true);

  const tourRes = storage.recordTourResult(loaded, 'tour_vienna', 48000, 95, 42, true);
  assert.equal(tourRes.passed, true);
  assert.equal(tourRes.firstClear, true);
  assert.equal(loaded.tourRecords.tour_vienna.cleared, true);
});
