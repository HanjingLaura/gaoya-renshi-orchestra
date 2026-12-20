import test, { beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { storage } from '../js/storage.js';
import { HIT_EFFECTS, PERFORMANCE_THEMES, STAGE_AURAS, isPartPlayable, isPieceUnlocked, PIECES, TASKS } from '../js/data.js';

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
