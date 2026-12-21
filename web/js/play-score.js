// Head judgments count once. A hold tail adds points and can break a chain,
// but never contributes a second note to the result or to the combo.
export const FEVER_COMBO = 12;
export const MODE_WINDOWS = {
  normal: { perfect: 0.095, good: 0.175, off: 0.265 },
  practice: { perfect: 0.095, good: 0.175, off: 0.265 },
  master: { perfect: 0.065, good: 0.125, off: 0.195 },
};
export const WINDOWS = MODE_WINDOWS.normal;
export const TAIL_LATE = 0.3;
const EPSILON = 1e-7;

export function rateHead(deltaSec, windows = WINDOWS) {
  const abs = Math.abs(deltaSec);
  if (abs <= windows.perfect + EPSILON) return 'perfect';
  if (abs <= windows.good + EPSILON) return 'good';
  if (abs <= windows.off + EPSILON) return 'off';
  return null;
}

export class RunScore {
  constructor() {
    this.score = 0;
    this.combo = 0;
    this.maxCombo = 0;
    this.counts = { perfect: 0, good: 0, off: 0, miss: 0 };
    this.feverHits = 0;
    this.feverCharge = 0;
    this.accentHits = 0;
    this.feverBonus = 0;
    this.brokenHolds = 0;
    this.perfectTails = 0;
    this.early = 0;
    this.late = 0;
    this.totalDelta = 0;
    this.events = [];
  }

  get feverProgress() {
    return this.combo + this.feverCharge;
  }

  get fever() {
    return this.feverProgress >= FEVER_COMBO;
  }

  get accuracy() {
    const { perfect, good, off, miss } = this.counts;
    const total = perfect + good + off + miss;
    if (!total) return 100;
    const points = perfect + good * 0.82 + off * 0.42 - this.brokenHolds * 0.35;
    return Math.max(0, Math.round(100 * points / total));
  }

  head(rating, deltaSec = 0, noteIndex = this.events.length, isAccent = false) {
    this.counts[rating]++;
    this.events[noteIndex] = {
      rating,
      deltaMs: rating === 'miss' ? null : Math.round(deltaSec * 1000) || 0,
    };
    // Only show a timing recommendation for non-perfect taps.
    this.totalDelta += rating === 'miss' ? 0 : deltaSec;
    if (rating === 'off' || rating === 'good') {
      if (deltaSec < 0) this.early++;
      else this.late++;
    }
    let points = 0;
    if (rating === 'perfect' || rating === 'good') {
      this.combo++;
      this.maxCombo = Math.max(this.maxCombo, this.combo);
      points = (rating === 'perfect' ? 300 : 200) + Math.min(180, this.combo * 12);
      if (isAccent) {
        this.accentHits++;
        this.feverCharge++;
        points *= 2;
      }
      if (this.fever) {
        this.feverHits++;
        this.feverBonus += points / 2;
        points *= 1.5;
      }
    } else {
      this.combo = 0;
      this.feverCharge = 0;
      points = rating === 'off' ? 80 : 0;
    }
    this.score += points;
    return points;
  }

  tail(deltaSec, durationSec, interrupted = false) {
    let rating;
    let points;
    if (deltaSec < -0.22 - EPSILON) {
      this.brokenHolds++;
      this.combo = 0;
      this.feverCharge = 0;
      rating = 'break';
      points = durationSec + deltaSec >= durationSec * 0.6 - EPSILON ? 60 : 0;
    } else if (interrupted || deltaSec > TAIL_LATE + EPSILON) {
      rating = 'auto';
      points = 100;
    } else if (Math.abs(deltaSec) <= 0.15 + EPSILON) {
      this.perfectTails++;
      rating = 'perfect';
      points = 180;
    } else {
      rating = 'good';
      points = 140;
    }
    this.score += points;
    return { rating, points };
  }

  result(notes) {
    const { perfect, good, off } = this.counts;
    const hits = perfect + good + off;
    const fullCombo = notes.length > 0 && this.brokenHolds === 0 && perfect + good === notes.length;
    const allPerfect = fullCombo && !good && this.perfectTails === notes.filter(n => n.isHold).length;
    const accuracy = notes.length ? this.accuracy : 0;
    const stars = accuracy >= 90 ? 3 : accuracy >= 75 ? 2 : accuracy >= 60 ? 1 : 0;
    return {
      score: this.score,
      accuracy,
      maxCombo: this.maxCombo,
      counts: { ...this.counts },
      passed: stars > 0,
      stars,
      coinsEarned: [5, 25, 45, 70][stars],
      grade: ['仍需排练', '顺利过关', '优秀合奏', '首席华彩'][stars],
      fullCombo,
      allPerfect,
      accentHits: this.accentHits,
      accentTotal: notes.filter(n => n.accent).length,
      feverHits: this.feverHits,
      feverBonus: this.feverBonus,
      brokenHolds: this.brokenHolds,
      timing: {
        early: this.early,
        late: this.late,
        meanMs: hits ? Math.round(this.totalDelta * 1000 / hits) : 0,
        events: this.events.slice(),
      },
    };
  }
}
