import test, { beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { storage } from '../js/storage.js';
import { COSTUMES, isPartPlayable, isPieceUnlocked, PIECES, TASKS } from '../js/data.js';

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

test('paper-doll costumes buy, swap by slot, revert to default, and migrate legacy saves', () => {
  const visitor = storage.enterGuest();
  const tuxedo = COSTUMES.find(c => c.id === 'outfit_tuxedo');
  const monocle = COSTUMES.find(c => c.id === 'face_monocle');
  assert.ok(tuxedo && monocle);
  assert.deepEqual(visitor.equipped, { outfit: 'outfit_classic', head: 'hat_fedora', face: 'face_shades', back: '' });
  assert.equal(storage.buyCostume(visitor, tuxedo).ok, true);
  assert.equal(storage.buyCostume(visitor, monocle).ok, true);
  assert.equal(visitor.coins, 0);
  assert.equal(visitor.equipped.outfit, 'outfit_tuxedo');
  assert.equal(visitor.equipped.face, 'face_monocle');
  // Toggling an equipped non-default item reverts its slot to the free classic default
  assert.equal(storage.toggleEquipCostume(visitor, 'outfit_tuxedo'), false);
  assert.equal(visitor.equipped.outfit, 'outfit_classic');
  assert.equal(storage.toggleEquipCostume(visitor, 'outfit_tuxedo'), true);
  assert.equal(visitor.equipped.outfit, 'outfit_tuxedo');
  storage.unequipAllCostumes(visitor);
  assert.deepEqual(visitor.equipped, { outfit: 'outfit_classic', head: 'hat_fedora', face: 'face_shades', back: '' });

  // Legacy migration: baton->back_crest, cape->outfit_cape, feather->hat_plume, monocle->face_monocle, obsolete dropped
  files.set(key, JSON.stringify({
    legacy_player: {
      username: 'legacy_player',
      coins: 120,
      ownedCostumes: ['bowtie', 'hat', 'scarf', 'monocle', 'baton', 'cape'],
      equipped: { bowtie: true, hat: true, baton: true, cape: true, monocle: true },
    },
  }));
  const loginRes = storage.login({ username: 'legacy_player', password: '' });
  assert.equal(loginRes.ok, true);
  const loaded = loginRes.user;
  assert.ok(loaded.ownedCostumes.includes('outfit_classic'));
  assert.ok(loaded.ownedCostumes.includes('back_crest'));
  assert.ok(loaded.ownedCostumes.includes('outfit_cape'));
  assert.ok(loaded.ownedCostumes.includes('face_monocle'));
  assert.equal(loaded.ownedCostumes.includes('bowtie'), false);
  assert.equal(loaded.ownedCostumes.includes('hat'), false);
  assert.deepEqual(loaded.equipped, { outfit: 'outfit_cape', head: 'hat_fedora', face: 'face_monocle', back: 'back_crest' });
});
