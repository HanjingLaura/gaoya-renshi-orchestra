// ============================================================================
// penguin orchestra — Sampled Multi-Instrument Web Audio & Ensemble Engine
// Uses local FluidR3_GM instrument samples (CC BY 3.0 via gleitz/midi-js-soundfonts)
// with warm wooden concert-hall convolution reverb & sample-accurate ensemble sync.
// ============================================================================

const SHARP_TO_FLAT = {
  'C#': 'Db',
  'D#': 'Eb',
  'F#': 'Gb',
  'G#': 'Ab',
  'A#': 'Bb',
};

function toGleitzNote(pitch) {
  if (!pitch || typeof pitch !== 'string') return null;
  const m = /^([A-G][#b]?)(-?\d)$/.exec(pitch);
  if (!m) return null;
  const name = SHARP_TO_FLAT[m[1]] || m[1];
  return `${name}${m[2]}`;
}

const SAMPLED_INSTRUMENTS = new Set([
  'flute',
  'clarinet',
  'trombone',
  'french-horn',
  'oboe',
  'violin',
  'cello',
  'piano',
]);

// Tailored concert-hall balance & envelope per orchestral instrument
// (FluidR3_GM MP3s sit around -19 dBFS peak, so ~3.5x-4.2x gain brings them to lush concert level)
const INSTRUMENT_MIX = {
  flute:         { gain: 3.85, reverb: 0.52, attack: 0.006, release: 0.22, sustainHold: false },
  clarinet:      { gain: 3.55, reverb: 0.48, attack: 0.006, release: 0.18, sustainHold: false },
  oboe:          { gain: 3.20, reverb: 0.48, attack: 0.008, release: 0.18, sustainHold: false },
  violin:        { gain: 3.45, reverb: 0.58, attack: 0.012, release: 0.24, sustainHold: false },
  cello:         { gain: 3.95, reverb: 0.54, attack: 0.014, release: 0.26, sustainHold: false },
  piano:         { gain: 4.15, reverb: 0.42, attack: 0.003, release: 0.62, sustainHold: true },
  'french-horn': { gain: 3.25, reverb: 0.60, attack: 0.012, release: 0.24, sustainHold: false },
  trombone:      { gain: 3.35, reverb: 0.55, attack: 0.010, release: 0.22, sustainHold: false },
};

class OrchestraAudio {
  constructor() {
    this.ctx = null;
    this.master = null;
    this.reverbSend = null;
    this.muted = false;
    this.ensembleTimers = [];
    this.ensembleNodes = [];
    this.ensemblePlaying = false;
    this.ensembleToken = 0;
    this.noiseBuffer = null;

    // FluidR3_GM sample bank caches
    this.manifest = null;
    this.manifestPromise = null;
    this.sampleBuffers = new Map();     // key: `${bank}:${note}` -> AudioBuffer
    this.samplePromises = new Map();    // key: `${bank}:${note}` -> Promise<AudioBuffer|null>
    this.loadedBanks = new Set();
  }

  ensureContext() {
    if (!this.ctx) {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return null;
      this.ctx = new AC();

      this.master = this.ctx.createGain();
      this.master.gain.value = this.muted ? 0 : 0.84;

      // Gentle warm concert-hall dynamics glue
      const comp = this.ctx.createDynamicsCompressor();
      comp.threshold.value = -12;
      comp.knee.value = 18;
      comp.ratio.value = 3.0;
      comp.attack.value = 0.008;
      comp.release.value = 0.22;

      // Warm wooden concert-hall impulse response reverb send
      const convolver = this.ctx.createConvolver();
      convolver.buffer = this._createHallImpulse(this.ctx, 1.55, 2.75);
      const wetGain = this.ctx.createGain();
      wetGain.gain.value = 0.25;
      const wetFilter = this.ctx.createBiquadFilter();
      wetFilter.type = 'lowpass';
      wetFilter.frequency.value = 3400;

      this.reverbSend = this.ctx.createGain();
      this.reverbSend.gain.value = 1.0;

      this.master.connect(comp);
      this.reverbSend.connect(convolver);
      convolver.connect(wetFilter);
      wetFilter.connect(wetGain);
      wetGain.connect(comp);
      comp.connect(this.ctx.destination);

      // Filtered noise buffer for snare wires & orchestral cymbals
      const sr = this.ctx.sampleRate;
      const buf = this.ctx.createBuffer(1, Math.floor(sr * 0.8), sr);
      const data = buf.getChannelData(0);
      for (let i = 0; i < data.length; i++) data[i] = Math.random() * 2 - 1;
      this.noiseBuffer = buf;
    }
    if (this.ctx.state === 'suspended') {
      this.ctx.resume().catch(() => {});
    }
    return this.ctx;
  }

  _createHallImpulse(ctx, seconds = 1.5, decay = 2.7) {
    const sr = ctx.sampleRate;
    const len = Math.floor(sr * seconds);
    const impulse = ctx.createBuffer(2, len, sr);
    for (let ch = 0; ch < 2; ch++) {
      const channel = impulse.getChannelData(ch);
      for (let i = 0; i < len; i++) {
        const t = i / len;
        const env = Math.pow(1 - t, decay);
        const early = i < sr * 0.032 ? 0.52 : 1.0;
        channel[i] = (Math.random() * 2 - 1) * env * early * 0.44;
      }
    }
    return impulse;
  }

  async _loadManifest() {
    if (this.manifest) return this.manifest;
    if (!this.manifestPromise) {
      this.manifestPromise = fetch('assets/soundfonts/manifest.json')
        .then((r) => (r.ok ? r.json() : null))
        .then((json) => {
          this.manifest = json || {};
          return this.manifest;
        })
        .catch(() => {
          this.manifest = {};
          return this.manifest;
        });
    }
    return this.manifestPromise;
  }

  async _loadSingleSample(bank, note) {
    const key = `${bank}:${note}`;
    if (this.sampleBuffers.has(key)) return this.sampleBuffers.get(key);
    if (this.samplePromises.has(key)) return this.samplePromises.get(key);

    const ctx = this.ensureContext();
    if (!ctx) return null;

    const p = fetch(`assets/soundfonts/${bank}/${note}.mp3`)
      .then((res) => {
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        return res.arrayBuffer();
      })
      .then((arr) => ctx.decodeAudioData(arr))
      .then((decoded) => {
        this.sampleBuffers.set(key, decoded);
        return decoded;
      })
      .catch(() => null);

    this.samplePromises.set(key, p);
    return p;
  }

  async preloadBank(bank) {
    if (this.loadedBanks.has(bank)) return;
    const manifest = await this._loadManifest();
    const notes = manifest[bank];
    if (!Array.isArray(notes) || notes.length === 0) return;
    await Promise.all(notes.map((n) => this._loadSingleSample(bank, n)));
    this.loadedBanks.add(bank);
  }

  async preloadInstrument(instrumentId) {
    if (!instrumentId) return;
    if (instrumentId === 'drum-kit' || instrumentId === 'snare-drum') {
      await Promise.all([
        this.preloadBank('timpani'),
        this.preloadBank('taiko_drum'),
        this.preloadBank('woodblock'),
      ]);
      return;
    }
    if (SAMPLED_INSTRUMENTS.has(instrumentId)) {
      await this.preloadBank(instrumentId);
    }
  }

  async preloadInstruments(instrumentIds) {
    const unique = [...new Set(instrumentIds || [])];
    await Promise.all(unique.map((id) => this.preloadInstrument(id)));
  }

  async preloadPiece(piece) {
    if (!piece || !Array.isArray(piece.instruments)) return;
    await this.preloadInstruments(piece.instruments);
  }

  getSampleStats() {
    return {
      decodedCount: this.sampleBuffers.size,
      loadedBanks: [...this.loadedBanks],
    };
  }

  setMuted(m) {
    this.muted = !!m;
    if (this.master && this.ctx) {
      this.master.gain.setTargetAtTime(this.muted ? 0 : 0.84, this.ctx.currentTime, 0.03);
    }
  }

  toggleMute() {
    this.setMuted(!this.muted);
    return this.muted;
  }

  _connectToHall(node, reverbAmount = 0.55) {
    node.connect(this.master);
    if (this.reverbSend && reverbAmount > 0) {
      const send = this.ctx.createGain();
      send.gain.value = this.muted ? 0 : reverbAmount;
      node.connect(send);
      send.connect(this.reverbSend);
    }
  }

  _playSampleBuffer(buffer, now, durationSec, volume, mix, playbackRate = 1.0, trackList = null) {
    const ctx = this.ctx;
    const src = ctx.createBufferSource();
    src.buffer = buffer;
    if (playbackRate !== 1.0) src.playbackRate.setValueAtTime(playbackRate, now);

    const env = ctx.createGain();
    const peak = Math.min(4.8, volume * (mix.gain || 3.5));
    const attack = mix.attack || 0.008;
    const release = mix.release || 0.2;
    const dur = Math.max(0.14, durationSec);
    const stopAt = Math.min(buffer.duration / playbackRate, dur + release + 0.06);

    env.gain.setValueAtTime(0.0001, now);
    env.gain.linearRampToValueAtTime(peak, now + attack);

    if (mix.sustainHold) {
      // Natural acoustic piano decay extending gently past note end
      const fadeStart = Math.max(now + attack + 0.05, now + dur * 0.85);
      env.gain.setValueAtTime(peak, fadeStart);
      env.gain.exponentialRampToValueAtTime(0.0001, now + Math.max(dur + release, 0.45));
    } else {
      const holdUntil = Math.max(now + attack + 0.03, now + dur * 0.92);
      env.gain.setValueAtTime(peak, holdUntil);
      env.gain.exponentialRampToValueAtTime(0.0001, now + dur + release);
    }

    src.connect(env);
    this._connectToHall(env, mix.reverb ?? 0.52);
    src.start(now);
    src.stop(now + Math.max(0.18, stopAt + 0.08));
    if (trackList) trackList.push(src);
    return true;
  }

  playNote(instrument, noteObj, durationSec = 0.45, volume = 0.65, startAt = null, trackList = null) {
    const ctx = this.ensureContext();
    if (!ctx || this.muted || !noteObj) return;
    const now = startAt !== null ? startAt : ctx.currentTime;

    if (instrument === 'drum-kit') {
      this._playDrum(noteObj.pitch, now, volume, durationSec, trackList);
      return;
    }
    if (instrument === 'snare-drum') {
      this._playSnarePart(noteObj.pitch, now, volume, durationSec, trackList);
      return;
    }

    // Prefer genuine FluidR3_GM sampled instrument recording
    if (SAMPLED_INSTRUMENTS.has(instrument)) {
      const gn = toGleitzNote(noteObj.pitch);
      if (gn) {
        const key = `${instrument}:${gn}`;
        const buf = this.sampleBuffers.get(key);
        if (buf) {
          const mix = INSTRUMENT_MIX[instrument] || { gain: 1.0, reverb: 0.52, attack: 0.008, release: 0.2 };
          this._playSampleBuffer(buf, now, durationSec, volume, mix, 1.0, trackList);
          return;
        }
        // Kick off lazy load in background if user tapped before preload finished
        this._loadSingleSample(instrument, gn);
      }
    }

    // Instant non-blocking warm fallback if a sample is still decoding on first tap
    this._playFallbackSynth(instrument, noteObj, durationSec, volume, now, trackList);
  }

  _playFallbackSynth(instrument, noteObj, durationSec, volume, now, trackList) {
    const ctx = this.ctx;
    const freq = noteObj.freq || 440;
    if (!freq || freq < 20) return;

    const dur = Math.max(0.14, durationSec);
    const out = ctx.createGain();
    this._connectToHall(out, 0.52);

    const osc = ctx.createOscillator();
    const lp = ctx.createBiquadFilter();
    osc.type = instrument === 'flute' ? 'sine' : instrument === 'violin' || instrument === 'cello' || instrument === 'trombone' ? 'sawtooth' : 'triangle';
    osc.frequency.setValueAtTime(freq, now);
    lp.type = 'lowpass';
    lp.frequency.setValueAtTime(instrument === 'cello' || instrument === 'trombone' ? 950 : 2100, now);

    osc.connect(lp);
    lp.connect(out);

    out.gain.setValueAtTime(0.0001, now);
    out.gain.linearRampToValueAtTime(volume * 0.34, now + 0.03);
    out.gain.setValueAtTime(volume * 0.28, now + Math.max(0.05, dur * 0.78));
    out.gain.exponentialRampToValueAtTime(0.0001, now + dur + 0.14);

    osc.start(now);
    osc.stop(now + dur + 0.16);
    if (trackList) trackList.push(osc);
  }

  _playSnareHit(now, volume, accent = 1.0, trackList = null) {
    const ctx = this.ctx;
    const out = ctx.createGain();
    this._connectToHall(out, 0.38);

    // Layer crisp acoustic snare-wire burst + warm drum shell resonance
    if (this.noiseBuffer) {
      const src = ctx.createBufferSource();
      src.buffer = this.noiseBuffer;
      const hp = ctx.createBiquadFilter();
      hp.type = 'highpass';
      hp.frequency.value = 1150;
      const bp = ctx.createBiquadFilter();
      bp.type = 'peaking';
      bp.frequency.value = 3200;
      bp.Q.value = 1.1;
      bp.gain.value = 5;

      const g = ctx.createGain();
      g.gain.setValueAtTime(0.0001, now);
      g.gain.linearRampToValueAtTime(volume * 0.54 * accent, now + 0.003);
      g.gain.exponentialRampToValueAtTime(0.0001, now + 0.165);
      src.connect(hp);
      hp.connect(bp);
      bp.connect(g);
      g.connect(out);
      src.start(now);
      src.stop(now + 0.19);
      if (trackList) trackList.push(src);
    }

    // Acoustic drum shell punch (FluidR3 taiko pitched up cleanly, or resonant membrane fallback)
    const taiko = this.sampleBuffers.get('taiko_drum:E2');
    if (taiko) {
      const s = ctx.createBufferSource();
      s.buffer = taiko;
      s.playbackRate.setValueAtTime(2.35, now);
      const sg = ctx.createGain();
      sg.gain.setValueAtTime(volume * 0.42 * accent, now);
      sg.gain.exponentialRampToValueAtTime(0.0001, now + 0.11);
      s.connect(sg);
      sg.connect(out);
      s.start(now);
      s.stop(now + 0.13);
      if (trackList) trackList.push(s);
    } else {
      const body = ctx.createOscillator();
      const bg = ctx.createGain();
      body.type = 'triangle';
      body.frequency.setValueAtTime(215, now);
      body.frequency.exponentialRampToValueAtTime(132, now + 0.065);
      bg.gain.setValueAtTime(volume * 0.34 * accent, now);
      bg.gain.exponentialRampToValueAtTime(0.0001, now + 0.095);
      body.connect(bg);
      bg.connect(out);
      body.start(now);
      body.stop(now + 0.11);
      if (trackList) trackList.push(body);
    }
  }

  _playSnarePart(type, now, volume, durationSec = 0.4, trackList = null) {
    const ctx = this.ctx;
    if (type === 'ROLL') {
      const steps = Math.max(5, Math.min(12, Math.round(durationSec / 0.068)));
      const dt = durationSec / steps;
      for (let i = 0; i < steps; i++) {
        const amp = i === steps - 1 ? 1.05 : 0.44 + (i / steps) * 0.48;
        this._playSnareHit(now + i * dt, volume * 0.88, amp, trackList);
      }
    } else if (type === 'RIM') {
      const wb = this.sampleBuffers.get('woodblock:G5');
      if (wb) {
        this._playSampleBuffer(
          wb,
          now,
          0.14,
          volume * 0.72,
          { gain: 1.0, reverb: 0.34, attack: 0.002, release: 0.12 },
          1.15,
          trackList
        );
      } else {
        const osc = ctx.createOscillator();
        const g = ctx.createGain();
        osc.type = 'triangle';
        osc.frequency.setValueAtTime(920, now);
        osc.frequency.exponentialRampToValueAtTime(480, now + 0.035);
        g.gain.setValueAtTime(volume * 0.36, now);
        g.gain.exponentialRampToValueAtTime(0.0001, now + 0.055);
        osc.connect(g);
        this._connectToHall(g, 0.25);
        osc.start(now);
        osc.stop(now + 0.065);
        if (trackList) trackList.push(osc);
      }
    } else if (type === 'FLAM') {
      this._playSnareHit(now, volume * 0.56, 0.72, trackList);
      this._playSnareHit(now + 0.028, volume, 1.08, trackList);
    } else {
      this._playSnareHit(now, volume, 1.0, trackList);
    }
  }

  _playDrum(type, now, volume, durationSec = 0.4, trackList = null) {
    const ctx = this.ctx;
    if (type === 'KICK') {
      const timp = this.sampleBuffers.get('taiko_drum:C2') || this.sampleBuffers.get('timpani:C2');
      if (timp) {
        this._playSampleBuffer(
          timp,
          now,
          0.26,
          volume * 0.92,
          { gain: 1.15, reverb: 0.26, attack: 0.002, release: 0.22 },
          0.78,
          trackList
        );
      } else {
        const osc = ctx.createOscillator();
        const g = ctx.createGain();
        osc.type = 'sine';
        osc.frequency.setValueAtTime(140, now);
        osc.frequency.exponentialRampToValueAtTime(44, now + 0.16);
        g.gain.setValueAtTime(volume * 0.74, now);
        g.gain.exponentialRampToValueAtTime(0.0001, now + 0.24);
        osc.connect(g);
        this._connectToHall(g, 0.22);
        osc.start(now);
        osc.stop(now + 0.26);
        if (trackList) trackList.push(osc);
      }
    } else if (type === 'SNARE') {
      this._playSnareHit(now, volume, 1.0, trackList);
    } else {
      const isCrash = type === 'CRASH';
      if (this.noiseBuffer) {
        const src = ctx.createBufferSource();
        src.buffer = this.noiseBuffer;
        const hp = ctx.createBiquadFilter();
        hp.type = 'highpass';
        hp.frequency.value = isCrash ? 3000 : 5800;
        const peak = ctx.createBiquadFilter();
        peak.type = 'peaking';
        peak.frequency.value = isCrash ? 6400 : 8800;
        peak.Q.value = 1.4;
        peak.gain.value = 4.5;

        const g = ctx.createGain();
        g.gain.setValueAtTime(0.0001, now);
        g.gain.linearRampToValueAtTime(volume * (isCrash ? 0.36 : 0.24), now + 0.004);
        g.gain.exponentialRampToValueAtTime(0.0001, now + (isCrash ? 0.65 : 0.085));
        src.connect(hp);
        hp.connect(peak);
        peak.connect(g);
        this._connectToHall(g, isCrash ? 0.5 : 0.22);
        src.start(now);
        src.stop(now + (isCrash ? 0.68 : 0.11));
        if (trackList) trackList.push(src);
      }
    }
  }

  // Pleasant acoustic UI & reward cues (prefers real piano sample if loaded!)
  playUI(kind = 'tap') {
    const ctx = this.ensureContext();
    if (!ctx || this.muted) return;
    const now = ctx.currentTime;

    if (kind === 'tap') {
      const wb = this.sampleBuffers.get('woodblock:C5');
      if (wb) {
        this._playSampleBuffer(wb, now, 0.08, 0.18, { gain: 0.7, reverb: 0.18, attack: 0.002, release: 0.08 }, 1.25);
        return;
      }
      const osc = ctx.createOscillator();
      const g = ctx.createGain();
      osc.type = 'sine';
      osc.frequency.setValueAtTime(520, now);
      osc.frequency.exponentialRampToValueAtTime(760, now + 0.055);
      g.gain.setValueAtTime(0.09, now);
      g.gain.exponentialRampToValueAtTime(0.0001, now + 0.085);
      osc.connect(g);
      g.connect(this.master);
      osc.start(now);
      osc.stop(now + 0.095);
    } else if (kind === 'claim' || kind === 'coin') {
      [523.25, 659.25, 783.99, 1046.5].forEach((f, i) => {
        const t = now + i * 0.065;
        const osc = ctx.createOscillator();
        const g = ctx.createGain();
        osc.type = 'triangle';
        osc.frequency.setValueAtTime(f, t);
        g.gain.setValueAtTime(0.0001, t);
        g.gain.linearRampToValueAtTime(0.15, t + 0.014);
        g.gain.exponentialRampToValueAtTime(0.0001, t + 0.34);
        osc.connect(g);
        this._connectToHall(g, 0.38);
        osc.start(t);
        osc.stop(t + 0.36);
      });
    } else if (kind === 'miss') {
      const osc = ctx.createOscillator();
      const g = ctx.createGain();
      osc.type = 'triangle';
      osc.frequency.setValueAtTime(165, now);
      osc.frequency.linearRampToValueAtTime(125, now + 0.12);
      g.gain.setValueAtTime(0.13, now);
      g.gain.exponentialRampToValueAtTime(0.0001, now + 0.14);
      osc.connect(g);
      g.connect(this.master);
      osc.start(now);
      osc.stop(now + 0.15);
    } else if (kind === 'fanfare') {
      [392, 523.25, 659.25, 783.99, 1046.5].forEach((f, i) => {
        const t = now + i * 0.09;
        const osc = ctx.createOscillator();
        const g = ctx.createGain();
        osc.type = 'triangle';
        osc.frequency.setValueAtTime(f, t);
        g.gain.setValueAtTime(0.0001, t);
        g.gain.linearRampToValueAtTime(0.17, t + 0.018);
        g.gain.exponentialRampToValueAtTime(0.0001, t + 0.56);
        osc.connect(g);
        this._connectToHall(g, 0.46);
        osc.start(t);
        osc.stop(t + 0.58);
      });
    }
  }

  // Sample-accurate aligned ensemble of unlocked parts (awaits sample decode first!)
  playEnsemble(piece, unlockedInstruments, onNoteCallback, onEndCallback) {
    this.stopEnsemble();
    if (!piece || !unlockedInstruments || unlockedInstruments.length === 0) return false;
    const ctx = this.ensureContext();
    if (!ctx) return false;

    this.ensemblePlaying = true;
    const myToken = ++this.ensembleToken;

    this.preloadInstruments(unlockedInstruments).then(() => {
      if (!this.ensemblePlaying || myToken !== this.ensembleToken) return;

      const secPerBeat = 60 / piece.bpm;
      const startOrigin = ctx.currentTime + 0.08;
      const firstBeat = 2; // every track aligns from beat 2
      let maxEndSec = 0;

      // Balanced multi-voice orchestral gain
      const voiceVol = unlockedInstruments.length >= 4 ? 0.42 : unlockedInstruments.length === 3 ? 0.48 : 0.56;

      for (const inst of unlockedInstruments) {
        const notes = piece.tracks[inst] || [];
        for (const n of notes) {
          const relSec = Math.max(0, (n.beat - firstBeat) * secPerBeat);
          const durSec = n.dur * secPerBeat;
          maxEndSec = Math.max(maxEndSec, relSec + durSec + 0.45);

          this.playNote(inst, n, durSec, voiceVol, startOrigin + relSec, this.ensembleNodes);

          if (onNoteCallback) {
            const t = setTimeout(() => {
              if (this.ensemblePlaying && myToken === this.ensembleToken) onNoteCallback(inst, n);
            }, Math.round(relSec * 1000));
            this.ensembleTimers.push(t);
          }
        }
      }

      const totalPieceSec = Math.max(maxEndSec, (piece.totalBeats - firstBeat) * secPerBeat + 0.45);
      const endTimer = setTimeout(() => {
        if (myToken !== this.ensembleToken) return;
        this.ensemblePlaying = false;
        this.ensembleNodes = [];
        if (onEndCallback) onEndCallback();
      }, Math.round(totalPieceSec * 1000) + 180);
      this.ensembleTimers.push(endTimer);
    });

    return true;
  }

  stopEnsemble() {
    this.ensemblePlaying = false;
    this.ensembleToken++;
    for (const t of this.ensembleTimers) clearTimeout(t);
    this.ensembleTimers = [];
    for (const node of this.ensembleNodes) {
      try {
        node.stop();
      } catch {}
    }
    this.ensembleNodes = [];
  }
}

export const audio = new OrchestraAudio();
