import { assetURL } from './assets.js';

// ============================================================================
// penguin orchestra — Sampled Multi-Instrument Web Audio & Ensemble Engine
// Uses local FluidR3_GM instrument samples (CC BY 3.0 via gleitz/midi-js-soundfonts)
// with unified master mute/volume routing, analyser spectrum, lookahead
// ensemble scheduler, nearest-note pitch fallback & hold-voice stop handles.
// ============================================================================

const SHARP_TO_FLAT = {
  'C#': 'Db',
  'D#': 'Eb',
  'F#': 'Gb',
  'G#': 'Ab',
  'A#': 'Bb',
};

const NOTE_SEMITONES = {
  C: 0, 'C#': 1, Db: 1, D: 2, 'D#': 3, Eb: 3, E: 4,
  F: 5, 'F#': 6, Gb: 6, G: 7, 'G#': 8, Ab: 8, A: 9, 'A#': 10, Bb: 10, B: 11,
};

function toGleitzNote(pitch) {
  if (!pitch || typeof pitch !== 'string') return null;
  const m = /^([A-G][#b]?)(-?\d)$/.exec(pitch);
  if (!m) return null;
  const name = SHARP_TO_FLAT[m[1]] || m[1];
  return `${name}${m[2]}`;
}

function noteToMidi(pitch) {
  if (!pitch || typeof pitch !== 'string') return null;
  const m = /^([A-G][#b]?)(-?\d)$/.exec(pitch);
  if (!m) return null;
  const semi = NOTE_SEMITONES[m[1]];
  if (semi === undefined) return null;
  return (parseInt(m[2], 10) + 1) * 12 + semi;
}

const SAMPLED_INSTRUMENTS = new Set([
  'flute',
  'clarinet',
  'trombone',
  'french-horn',
  'oboe',
  'violin',
  'cello',
  'guzheng',
  'erhu',
  'pipa',
  'saxophone',
  'trumpet',
  'marimba',
  'piano',
]);

const WAV_BANKS = new Set(['drum-kit', 'snare-drum', 'ui_fx']);

const INSTRUMENT_PAN = {
  violin: -0.34,
  guzheng: -0.26,
  erhu: -0.08,
  pipa: 0.16,
  saxophone: -0.12,
  trumpet: 0.22,
  marimba: -0.14,
  piano: -0.22,
  flute: -0.18,
  clarinet: -0.06,
  oboe: 0.12,
  'snare-drum': 0.08,
  'drum-kit': 0.0,
  'french-horn': 0.24,
  cello: 0.28,
  trombone: 0.32,
};

const INSTRUMENT_MIX = {
  marimba:       { gain: 0.96, reverb: 0.16, attack: 0.003, release: 0.48, sustainHold: true },
  trumpet:       { gain: 0.86, reverb: 0.17, attack: 0.012, release: 0.18, sustainHold: false },
  saxophone:     { gain: 0.90, reverb: 0.16, attack: 0.012, release: 0.18, sustainHold: false },
  pipa:          { gain: 0.92, reverb: 0.14, attack: 0.003, release: 0.28, sustainHold: true },
  erhu:          { gain: 0.94, reverb: 0.19, attack: 0.020, release: 0.24, sustainHold: false },
  guzheng:       { gain: 0.96, reverb: 0.18, attack: 0.004, release: 0.72, sustainHold: true },
  flute:         { gain: 1.92, reverb: 0.16, attack: 0.012, release: 0.18, sustainHold: false },
  clarinet:      { gain: 1.80, reverb: 0.15, attack: 0.012, release: 0.18, sustainHold: false },
  oboe:          { gain: 1.62, reverb: 0.15, attack: 0.012, release: 0.18, sustainHold: false },
  violin:        { gain: 1.75, reverb: 0.20, attack: 0.020, release: 0.24, sustainHold: false },
  cello:         { gain: 1.98, reverb: 0.19, attack: 0.020, release: 0.24, sustainHold: false },
  piano:         { gain: 2.05, reverb: 0.14, attack: 0.005, release: 0.58, sustainHold: true },
  'french-horn': { gain: 1.64, reverb: 0.22, attack: 0.012, release: 0.18, sustainHold: false },
  trombone:      { gain: 1.70, reverb: 0.20, attack: 0.012, release: 0.18, sustainHold: false },
};

const NOOP_HANDLE = { stop() {} };

class OrchestraAudio {
  constructor() {
    this.ctx = null;
    this.master = null;
    this.reverbSend = null;
    this.analyser = null;
    this._fftData = null;

    this.muted = false;
    this.volume = 0.85;

    this.ensembleSchedulerId = null;
    this.ensembleTimers = new Set();
    this.ensembleVoices = new Set();
    this.ensembleMutedParts = new Set();
    this.ensembleParts = [];
    this.ensemblePieceId = null;
    this.ensemblePlaying = false;
    this.ensembleTempoScale = 1.0;
    this.ensembleToken = 0;
    this.motifTimers = new Set();
    this.motifHandles = [];
    this.motifToken = 0;
    this.noiseBuffer = null;

    this.manifest = null;
    this.manifestPromise = null;
    this.sampleBuffers = new Map();     // key: `${bank}:${note}` -> AudioBuffer
    this.samplePromises = new Map();    // key: `${bank}:${note}` -> Promise<AudioBuffer|null>
    this.loadedBanks = new Set();
  }

  _targetMasterGain() {
    return this.muted ? 0 : Math.max(0, Math.min(1, this.volume)) * 0.92;
  }

  ensureContext() {
    if (!this.ctx) {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return null;
      this.ctx = new AC({ latencyHint: 'interactive' });

      this.master = this.ctx.createGain();
      this.master.gain.value = this._targetMasterGain();

      // Intimate wooden chamber room reverb (subtle natural space, not cavern hall!)
      const convolver = this.ctx.createConvolver();
      convolver.buffer = this._createHallImpulse(this.ctx, 0.68, 3.4);
      const wetGain = this.ctx.createGain();
      wetGain.gain.value = 0.12;
      const wetFilter = this.ctx.createBiquadFilter();
      wetFilter.type = 'lowpass';
      wetFilter.frequency.value = 2500;

      this.reverbSend = this.ctx.createGain();
      this.reverbSend.gain.value = 1.0;

      this.reverbSend.connect(convolver);
      convolver.connect(wetFilter);
      wetFilter.connect(wetGain);
      wetGain.connect(this.master);

      const warmth = this.ctx.createBiquadFilter();
      warmth.type = 'peaking';
      warmth.frequency.value = 280;
      warmth.Q.value = 0.9;
      warmth.gain.value = 1.5;

      const toneShelf = this.ctx.createBiquadFilter();
      toneShelf.type = 'highshelf';
      toneShelf.frequency.value = 5200;
      toneShelf.gain.value = -2.6;

      const comp = this.ctx.createDynamicsCompressor();
      comp.threshold.value = -10;
      comp.knee.value = 16;
      comp.ratio.value = 2.5;
      comp.attack.value = 0.010;
      comp.release.value = 0.18;

      this.analyser = this.ctx.createAnalyser();
      this.analyser.fftSize = 64;
      this.analyser.smoothingTimeConstant = 0.76;
      this._fftData = new Uint8Array(this.analyser.frequencyBinCount);

      this.master.connect(warmth);
      warmth.connect(toneShelf);
      toneShelf.connect(comp);
      comp.connect(this.analyser);
      this.analyser.connect(this.ctx.destination);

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

  getSpectrumBars(count = 12) {
    const out = new Array(count).fill(0);
    if (!this.analyser || !this._fftData || this.muted) return out;
    this.analyser.getByteFrequencyData(this._fftData);
    const bins = Math.min(this._fftData.length, 24);
    for (let i = 0; i < count; i++) {
      const idx = Math.min(bins - 1, Math.floor((i / count) * bins));
      out[i] = this._fftData[idx] / 255;
    }
    return out;
  }

  async _loadManifest() {
    if (this.manifest) return this.manifest;
    if (!this.manifestPromise) {
      this.manifestPromise = fetch(assetURL('assets/soundfonts/manifest.json'))
        .then((r) => (r.ok ? r.json() : null))
        .then((json) => {
          this.manifest = json || {};
          return this.manifest;
        })
        .catch(() => {
          this.manifestPromise = null;
          return {};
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

    const ext = WAV_BANKS.has(bank) ? 'wav' : 'mp3';
    const p = fetch(assetURL(`assets/soundfonts/${bank}/${note}.${ext}`))
      .then((res) => {
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        return res.arrayBuffer();
      })
      .then((arr) => ctx.decodeAudioData(arr))
      .then((decoded) => {
        this.sampleBuffers.set(key, decoded);
        return decoded;
      })
      .catch(() => {
        // Never cache transient network/decode failure forever
        this.samplePromises.delete(key);
        return null;
      });

    this.samplePromises.set(key, p);
    return p;
  }

  async preloadBank(bank) {
    if (this.loadedBanks.has(bank)) return;
    const manifest = await this._loadManifest();
    const notes = manifest[bank];
    if (!Array.isArray(notes) || notes.length === 0) return;
    const results = await Promise.all(notes.map((n) => this._loadSingleSample(bank, n)));
    if (results.every(Boolean)) {
      this.loadedBanks.add(bank);
    }
  }

  async preloadInstrument(instrumentId) {
    if (!instrumentId) return;
    if (instrumentId === 'drum-kit') {
      await Promise.all([this.preloadBank('drum-kit'), this.preloadBank('ui_fx')]);
      return;
    }
    if (instrumentId === 'snare-drum') {
      await Promise.all([this.preloadBank('snare-drum'), this.preloadBank('ui_fx')]);
      return;
    }
    if (SAMPLED_INSTRUMENTS.has(instrumentId) || WAV_BANKS.has(instrumentId)) {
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
    this.muted = Boolean(m);
    if (this.master && this.ctx) {
      this.master.gain.setTargetAtTime(this._targetMasterGain(), this.ctx.currentTime, 0.025);
    }
  }

  setVolume(v) {
    const num = Number(v);
    this.volume = Number.isFinite(num) ? Math.max(0, Math.min(1, num)) : 0.85;
    if (this.master && this.ctx) {
      this.master.gain.setTargetAtTime(this._targetMasterGain(), this.ctx.currentTime, 0.025);
    }
  }

  toggleMute() {
    this.setMuted(!this.muted);
    return this.muted;
  }

  _connectToHall(node, reverbAmount = 0.16, pan = 0.0) {
    let target = node;
    if (pan && typeof this.ctx.createStereoPanner === 'function') {
      const panner = this.ctx.createStereoPanner();
      panner.pan.value = pan;
      node.connect(panner);
      target = panner;
    }
    target.connect(this.master);
    if (this.reverbSend && reverbAmount > 0) {
      const send = this.ctx.createGain();
      send.gain.value = reverbAmount;
      target.connect(send);
      send.connect(this.reverbSend);
    }
  }

  _trackActiveNode(src, trackSet) {
    if (!trackSet) return;
    trackSet.add(src);
    src.onended = () => {
      trackSet.delete(src);
    };
  }

  _makeStopHandle(pairs) {
    const ctx = this.ctx;
    let stopped = false;
    return {
      stop(fadeSec = 0.08) {
        if (stopped || !ctx) return;
        stopped = true;
        const now = ctx.currentTime;
        const fade = Math.max(0.02, fadeSec);
        for (const { src, env } of pairs) {
          try {
            if (env && env.gain) {
              if (env.gain.cancelAndHoldAtTime) {
                env.gain.cancelAndHoldAtTime(now);
              } else {
                const cur = Math.max(0.0001, env.gain.value || 0.0001);
                env.gain.cancelScheduledValues(now);
                env.gain.setValueAtTime(cur, now);
              }
              env.gain.exponentialRampToValueAtTime(0.0001, now + fade);
            }
            if (src) src.stop(now + fade + 0.02);
          } catch {
            // already ended
          }
        }
      },
    };
  }

  _findNearestBufferedSample(instrument, targetPitch) {
    const targetMidi = noteToMidi(targetPitch);
    if (targetMidi === null) return null;
    const prefix = `${instrument}:`;
    let bestBuf = null;
    let bestRate = 1.0;
    let bestDiff = Infinity;
    for (const [key, buf] of this.sampleBuffers.entries()) {
      if (!key.startsWith(prefix) || !buf) continue;
      const sampleMidi = noteToMidi(key.slice(prefix.length));
      if (sampleMidi === null) continue;
      const diff = Math.abs(targetMidi - sampleMidi);
      if (diff < bestDiff) {
        bestDiff = diff;
        bestBuf = buf;
        bestRate = Math.pow(2, (targetMidi - sampleMidi) / 12);
        if (diff === 0) break;
      }
    }
    return bestBuf ? { buffer: bestBuf, playbackRate: bestRate } : null;
  }

  _playSampleBuffer(buffer, now, durationSec, volume, mix, playbackRate = 1.0, trackSet = null, pan = 0.0) {
    const ctx = this.ctx;
    const src = ctx.createBufferSource();
    src.buffer = buffer;
    if (playbackRate !== 1.0) src.playbackRate.setValueAtTime(playbackRate, now);

    const env = ctx.createGain();
    const peak = Math.min(2.6, volume * (mix.gain || 1.8));
    const attack = mix.attack || 0.008;
    const release = mix.release || 0.18;
    const dur = Math.max(0.10, durationSec);
    const stopAt = Math.min(buffer.duration / playbackRate, dur + release + 0.06);

    env.gain.setValueAtTime(0.0001, now);
    env.gain.linearRampToValueAtTime(peak, now + attack);

    if (mix.sustainHold) {
      const fadeStart = Math.max(now + attack + 0.04, now + dur * 0.85);
      env.gain.setValueAtTime(peak, fadeStart);
      env.gain.exponentialRampToValueAtTime(0.0001, now + Math.max(dur + release, 0.35));
    } else {
      const holdUntil = Math.max(now + attack + 0.02, now + dur * 0.90);
      env.gain.setValueAtTime(peak, holdUntil);
      env.gain.exponentialRampToValueAtTime(0.0001, now + dur + release);
    }

    src.connect(env);
    this._connectToHall(env, mix.reverb ?? 0.16, pan);
    src.start(now);
    src.stop(now + Math.max(0.14, stopAt + 0.08));
    this._trackActiveNode(src, trackSet);
    return this._makeStopHandle([{ src, env }]);
  }

  playNote(instrument, noteObj, durationSec = 0.45, volume = 0.65, startAt = null, trackSet = null) {
    const ctx = this.ensureContext();
    if (!ctx || !noteObj) return NOOP_HANDLE;
    const now = startAt !== null ? startAt : ctx.currentTime;

    if (instrument === 'drum-kit') {
      return this._playDrum(noteObj.pitch, now, volume, durationSec, trackSet);
    }
    if (instrument === 'snare-drum') {
      return this._playSnarePart(noteObj.pitch, now, volume, durationSec, trackSet);
    }

    if (SAMPLED_INSTRUMENTS.has(instrument)) {
      const gn = toGleitzNote(noteObj.pitch);
      const mix = INSTRUMENT_MIX[instrument] || { gain: 1.7, reverb: 0.16, attack: 0.008, release: 0.18 };
      const pan = INSTRUMENT_PAN[instrument] || 0.0;
      if (gn) {
        const key = `${instrument}:${gn}`;
        const buf = this.sampleBuffers.get(key);
        if (buf) {
          return this._playSampleBuffer(buf, now, durationSec, volume, mix, 1.0, trackSet, pan);
        }
        // Kick off exact sample decode in background and try nearest loaded pitch-shift immediately
        if (!this.manifest || this.manifest[instrument]?.includes(gn)) this._loadSingleSample(instrument, gn);
        const nearest = this._findNearestBufferedSample(instrument, gn);
        if (nearest) {
          return this._playSampleBuffer(nearest.buffer, now, durationSec, volume, mix, nearest.playbackRate, trackSet, pan);
        }
      }
    }

    return this._playFallbackSynth(instrument, noteObj, durationSec, volume, now, trackSet);
  }

  _playFallbackSynth(instrument, noteObj, durationSec, volume, now, trackSet) {
    const ctx = this.ctx;
    const freq = noteObj.freq || 440;
    if (!freq || freq < 20) return NOOP_HANDLE;

    const dur = Math.max(0.14, durationSec);
    const out = ctx.createGain();
    this._connectToHall(out, 0.52);

    const osc = ctx.createOscillator();
    const lp = ctx.createBiquadFilter();
    osc.type = instrument === 'flute'
      ? 'sine'
      : instrument === 'violin' || instrument === 'cello' || instrument === 'trombone'
        ? 'sawtooth'
        : 'triangle';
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
    this._trackActiveNode(osc, trackSet);
    return this._makeStopHandle([{ src: osc, env: out }]);
  }

  _playSnareHit(now, volume, accent = 1.0, trackSet = null) {
    const ctx = this.ctx;
    const out = ctx.createGain();
    this._connectToHall(out, 0.38);
    const pairs = [];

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
      this._trackActiveNode(src, trackSet);
      pairs.push({ src, env: g });
    }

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
      this._trackActiveNode(s, trackSet);
      pairs.push({ src: s, env: sg });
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
      this._trackActiveNode(body, trackSet);
      pairs.push({ src: body, env: bg });
    }
    return this._makeStopHandle(pairs);
  }

  _playSnarePart(type, now, volume, durationSec = 0.4, trackSet = null) {
    const code = type === 'ROLL' ? '41' : type === 'FLAM' ? '40' : type === 'RIM' ? '39' : '38';
    const buf = this.sampleBuffers.get(`snare-drum:${code}`);
    if (buf) {
      const dur = code === '41' ? Math.max(0.25, durationSec) : buf.duration;
      return this._playSampleBuffer(
        buf, now, dur, volume,
        { gain: 0.92, reverb: 0.14, attack: 0.002, release: 0.18, sustainHold: code === '41' },
        1.0, trackSet, INSTRUMENT_PAN['snare-drum']
      );
    }
    const ctx = this.ctx;
    if (type === 'ROLL') {
      const steps = Math.max(5, Math.min(12, Math.round(durationSec / 0.068)));
      const dt = durationSec / steps;
      const handles = [];
      for (let i = 0; i < steps; i++) {
        const amp = i === steps - 1 ? 1.05 : 0.44 + (i / steps) * 0.48;
        handles.push(this._playSnareHit(now + i * dt, volume * 0.88, amp, trackSet));
      }
      return {
        stop(fadeSec = 0.06) {
          for (const h of handles) h.stop(fadeSec);
        },
      };
    }
    if (type === 'RIM') {
      const wb = this.sampleBuffers.get('woodblock:G5');
      if (wb) {
        return this._playSampleBuffer(
          wb,
          now,
          0.14,
          volume * 0.72,
          { gain: 1.0, reverb: 0.34, attack: 0.002, release: 0.12 },
          1.15,
          trackSet
        );
      }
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
      this._trackActiveNode(osc, trackSet);
      return this._makeStopHandle([{ src: osc, env: g }]);
    }
    if (type === 'FLAM') {
      const h1 = this._playSnareHit(now, volume * 0.56, 0.72, trackSet);
      const h2 = this._playSnareHit(now + 0.028, volume, 1.08, trackSet);
      return {
        stop(fadeSec = 0.06) {
          h1.stop(fadeSec);
          h2.stop(fadeSec);
        },
      };
    }
    return this._playSnareHit(now, volume, 1.0, trackSet);
  }

  _playDrum(type, now, volume, _durationSec = 0.4, trackSet = null) {
    const code = type === 'KICK' ? '36' : type === 'SNARE' ? '38' : type === 'HIHAT' ? '42' : type === 'CRASH' ? '49' : null;
    if (code) {
      const buf = this.sampleBuffers.get(`drum-kit:${code}`);
      if (buf) {
        return this._playSampleBuffer(
          buf, now, buf.duration, volume,
          { gain: 0.94, reverb: type === 'CRASH' ? 0.18 : 0.12, attack: 0.002, release: 0.24 },
          1.0, trackSet, INSTRUMENT_PAN['drum-kit']
        );
      }
    }
    const ctx = this.ctx;
    if (type === 'KICK') {
      const timp = this.sampleBuffers.get('taiko_drum:C2') || this.sampleBuffers.get('timpani:C2');
      if (timp) {
        return this._playSampleBuffer(
          timp,
          now,
          0.26,
          volume * 0.92,
          { gain: 1.15, reverb: 0.26, attack: 0.002, release: 0.22 },
          0.78,
          trackSet
        );
      }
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
      this._trackActiveNode(osc, trackSet);
      return this._makeStopHandle([{ src: osc, env: g }]);
    }
    if (type === 'SNARE') {
      return this._playSnareHit(now, volume, 1.0, trackSet);
    }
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
      this._trackActiveNode(src, trackSet);
      return this._makeStopHandle([{ src, env: g }]);
    }
    return NOOP_HANDLE;
  }

  playUI(kind = 'tap') {
    const ctx = this.ensureContext();
    if (!ctx || this.muted) return;
    const now = ctx.currentTime;

    const pianoTap = (pitch, delay = 0, vol = 0.22, dur = 0.20) => {
      const buf = this.sampleBuffers.get(`piano:${pitch}`);
      if (buf) {
        this._playSampleBuffer(buf, now + delay, dur, vol, { gain: 1.5, reverb: 0.12, attack: 0.003, release: 0.28, sustainHold: true }, 1.0, null, 0.0);
        return true;
      }
      return false;
    };

    if (kind === 'start') {
      // Quiet single woodblock cue instead of synthetic harp arpeggio before gameplay.
      const wb = this.sampleBuffers.get('ui_fx:77');
      if (wb) {
        this._playSampleBuffer(wb, now, 0.09, 0.14, { gain: 0.85, reverb: 0.04, attack: 0.002, release: 0.05 }, 1.0);
      }
      return;
    }
    if (kind === 'tap') {
      if (pianoTap('E4', 0, 0.14, 0.14)) return;
      const wb = this.sampleBuffers.get('ui_fx:77') || this.sampleBuffers.get('woodblock:C5');
      if (wb) {
        this._playSampleBuffer(wb, now, 0.07, 0.12, { gain: 0.72, reverb: 0.04, attack: 0.002, release: 0.04 }, 1.15);
        return;
      }
      const osc = ctx.createOscillator();
      const g = ctx.createGain();
      osc.type = 'sine';
      osc.frequency.setValueAtTime(520, now);
      osc.frequency.exponentialRampToValueAtTime(640, now + 0.035);
      g.gain.setValueAtTime(0.05, now);
      g.gain.exponentialRampToValueAtTime(0.0001, now + 0.06);
      osc.connect(g);
      g.connect(this.master);
      osc.start(now);
      osc.stop(now + 0.07);
    } else if (kind === 'claim' || kind === 'coin') {
      if (pianoTap('G4', 0, 0.18, 0.18) && pianoTap('C5', 0.075, 0.19, 0.24)) return;
      ['G4', 'C5'].forEach((p, i) => {
        const f = i === 0 ? 392 : 523.25;
        const t = now + i * 0.075;
        const osc = ctx.createOscillator();
        const g = ctx.createGain();
        osc.type = 'sine';
        osc.frequency.setValueAtTime(f, t);
        g.gain.setValueAtTime(0.0001, t);
        g.gain.linearRampToValueAtTime(0.08, t + 0.008);
        g.gain.exponentialRampToValueAtTime(0.0001, t + 0.24);
        osc.connect(g);
        this._connectToHall(g, 0.12);
        osc.start(t);
        osc.stop(t + 0.26);
      });
    } else if (kind === 'miss') {
      const wb = this.sampleBuffers.get('ui_fx:77');
      if (wb) {
        this._playSampleBuffer(wb, now, 0.10, 0.16, { gain: 0.80, reverb: 0.02, attack: 0.002, release: 0.05 }, 0.65);
        return;
      }
      const osc = ctx.createOscillator();
      const g = ctx.createGain();
      osc.type = 'triangle';
      osc.frequency.setValueAtTime(165, now);
      osc.frequency.linearRampToValueAtTime(125, now + 0.10);
      g.gain.setValueAtTime(0.09, now);
      g.gain.exponentialRampToValueAtTime(0.0001, now + 0.12);
      osc.connect(g);
      g.connect(this.master);
      osc.start(now);
      osc.stop(now + 0.13);
    } else if (kind === 'fanfare' || kind === 'perfect') {
      const seq = kind === 'perfect' ? [['C4', 523.25], ['E4', 659.25], ['G4', 783.99], ['C4', 1046.5]] : [['C4', 523.25], ['E4', 659.25], ['G4', 783.99]];
      seq.forEach(([p, f], i) => {
        if (pianoTap(p, i * 0.09, 0.18, 0.34)) return;
        const t = now + i * 0.09;
        const osc = ctx.createOscillator();
        const g = ctx.createGain();
        osc.type = 'sine';
        osc.frequency.setValueAtTime(f, t);
        g.gain.setValueAtTime(0.0001, t);
        g.gain.linearRampToValueAtTime(0.075, t + 0.012);
        g.gain.exponentialRampToValueAtTime(0.0001, t + 0.34);
        osc.connect(g);
        this._connectToHall(g, 0.14);
        osc.start(t);
        osc.stop(t + 0.36);
      });
    }
  }

  playCalibrationTick() {
    const ctx = this.ensureContext();
    if (!ctx || this.muted) return;
    const now = ctx.currentTime;
    const wb = this.sampleBuffers.get('ui_fx:77');
    if (wb) {
      this._playSampleBuffer(wb, now, 0.08, 0.24, { gain: 0.9, reverb: 0.02, attack: 0.002, release: 0.04 }, 1.0);
      return;
    }
    const osc = ctx.createOscillator();
    const g = ctx.createGain();
    osc.type = 'sine';
    osc.frequency.setValueAtTime(880, now);
    g.gain.setValueAtTime(0.0001, now);
    g.gain.linearRampToValueAtTime(0.09, now + 0.004);
    g.gain.exponentialRampToValueAtTime(0.0001, now + 0.065);
    osc.connect(g);
    g.connect(this.master);
    osc.start(now);
    osc.stop(now + 0.075);
  }

  stopInstrumentMotif() {
    this.motifToken++;
    for (const t of this.motifTimers) clearTimeout(t);
    this.motifTimers.clear();
    for (const h of this.motifHandles) h?.stop?.(0.05);
    this.motifHandles = [];
  }

  playInstrumentMotif(instrumentId, volume = 0.42) {
    this.stopInstrumentMotif();
    const motifs = {
      flute: [[0, 'E5', 659.25, 0.16], [160, 'G5', 783.99, 0.16], [320, 'C6', 1046.5, 0.34]],
      clarinet: [[0, 'G4', 392.0, 0.17], [170, 'C5', 523.25, 0.17], [340, 'E5', 659.25, 0.32]],
      trombone: [[0, 'E3', 164.81, 0.18], [180, 'G3', 196.0, 0.18], [360, 'B3', 246.94, 0.36]],
      'french-horn': [[0, 'G3', 196.0, 0.20], [200, 'D4', 293.66, 0.18], [380, 'G4', 392.0, 0.36]],
      'drum-kit': [[0, 'KICK', 110, 0.14], [180, 'SNARE', 180, 0.12], [340, 'HIHAT', 400, 0.12], [460, 'KICK', 110, 0.18]],
      oboe: [[0, 'A4', 440.0, 0.18], [180, 'C5', 523.25, 0.18], [360, 'D5', 587.33, 0.32]],
      violin: [[0, 'G4', 392.0, 0.15], [150, 'B4', 493.88, 0.15], [300, 'D5', 587.33, 0.15], [450, 'G5', 783.99, 0.30]],
      cello: [[0, 'C3', 130.81, 0.20], [200, 'G3', 196.0, 0.20], [400, 'C4', 261.63, 0.36]],
      piano: [[0, 'C4', 261.63, 0.16], [120, 'E4', 329.63, 0.16], [240, 'G4', 392.0, 0.16], [360, 'C5', 523.25, 0.42]],
      'snare-drum': [[0, 'FLAM', 220, 0.11], [140, 'HIT', 220, 0.11], [260, 'RIM', 440, 0.11], [380, 'FLAM', 220, 0.18]],
      guzheng: [[0, 'C4', 261.63, 0.18], [120, 'D4', 293.66, 0.18], [240, 'E4', 329.63, 0.18], [360, 'G4', 392.0, 0.42]],
      erhu: [[0, 'D4', 293.66, 0.20], [200, 'E4', 329.63, 0.18], [380, 'A4', 440.0, 0.40]],
      pipa: [[0, 'A4', 440.0, 0.11], [100, 'A4', 440.0, 0.11], [200, 'C5', 523.25, 0.14], [340, 'E5', 659.25, 0.30]],
      saxophone: [[0, 'C4', 261.63, 0.18], [180, 'Eb4', 311.13, 0.16], [340, 'G4', 392.0, 0.36]],
      trumpet: [[0, 'G4', 392.0, 0.14], [140, 'C5', 523.25, 0.14], [280, 'E5', 659.25, 0.36]],
      marimba: [[0, 'G4', 392.0, 0.14], [130, 'C5', 523.25, 0.14], [260, 'E5', 659.25, 0.14], [390, 'G5', 783.99, 0.26]],
    };
    const notes = motifs[instrumentId];
    if (!notes) return;
    const token = this.motifToken;
    const ctx = this.ensureContext();
    if (!ctx || this.muted) return;
    this.preloadInstrument(instrumentId).then(() => {
      if (token !== this.motifToken) return;
      for (const [delayMs, pitch, freq, dur] of notes) {
        const trigger = () => {
          if (token !== this.motifToken) return;
          const h = this.playNote(instrumentId, { pitch, freq }, dur, volume);
          this.motifHandles.push(h);
        };
        if (delayMs <= 0) trigger();
        else {
          const id = setTimeout(() => {
            this.motifTimers.delete(id);
            trigger();
          }, delayMs);
          this.motifTimers.add(id);
        }
      }
    });
  }

  setEnsembleTempoScale(scale) {
    const n = Number(scale);
    if (!Number.isFinite(n)) return this.ensembleTempoScale;
    this.ensembleTempoScale = Math.max(0.75, Math.min(1.35, n));
    return this.ensembleTempoScale;
  }

  getEnsembleTempoScale() {
    return this.ensembleTempoScale || 1.0;
  }

  isEnsemblePartMuted(inst) {
    return this.ensembleMutedParts.has(inst);
  }

  setEnsemblePartMuted(inst, muted) {
    if (muted === this.isEnsemblePartMuted(inst)) return;
    if (muted) this.ensembleMutedParts.add(inst);
    else this.ensembleMutedParts.delete(inst);
    // The scheduler may already have queued the next beat. Reconcile those
    // voices too, keeping their original AudioContext start times.
    for (const voice of this.ensembleVoices) {
      if (voice.inst !== inst) continue;
      if (muted) this._releaseEnsembleVoice(voice);
      else if (voice.startAt > this.ctx.currentTime) voice.start();
    }
  }

  _releaseEnsembleVoice(voice) {
    if (voice.startAt > this.ctx.currentTime) {
      for (const node of voice.nodes) node.stop();
    } else {
      voice.handle?.stop(0.06);
    }
    voice.nodes.clear();
    voice.handle = null;
  }

  hasAnyMutedPart() {
    return this.ensembleMutedParts.size > 0;
  }

  getEnsembleProgress() {
    if (!this.ensemblePlaying || !this.ctx || !this.ensembleCycleDuration) return 0;
    const elapsed = this.ctx.currentTime - (this.ensembleCycleOrigin ?? this.ctx.currentTime);
    return Math.max(0, Math.min(1, elapsed / this.ensembleCycleDuration));
  }

  clearEnsembleMuteState() {
    for (const inst of this.ensembleMutedParts) this.setEnsemblePartMuted(inst, false);
  }

  setEnsembleSolo(inst) {
    const active = this.ensembleParts.filter(part => !this.isEnsemblePartMuted(part));
    if (!inst || (active.length === 1 && active[0] === inst)) {
      this.clearEnsembleMuteState();
      return;
    }
    if (!this.ensembleParts.includes(inst)) return;
    for (const part of this.ensembleParts) this.setEnsemblePartMuted(part, part !== inst);
  }

  // Lookahead scheduler (0.25s window) aligned ensemble player with optional seamless looping
  playEnsemble(piece, unlockedInstruments, onNoteCallback, onEndCallback, options = {}) {
    this.stopEnsemble();
    if (!piece || !unlockedInstruments || unlockedInstruments.length === 0) return false;
    const ctx = this.ensureContext();
    if (!ctx) return false;

    if (this.ensemblePieceId !== piece.id) this.clearEnsembleMuteState();
    this.ensemblePieceId = piece.id;
    this.ensembleParts = [...unlockedInstruments];
    const loop = Boolean(options && options.loop);
    this.ensemblePlaying = true;
    const myToken = ++this.ensembleToken;

    this.preloadInstruments(unlockedInstruments).then(() => {
      if (!this.ensemblePlaying || myToken !== this.ensembleToken) return;

      const secPerBeat = 60 / (piece.bpm * (this.ensembleTempoScale || 1.0));
      const firstBeat = 2;
      const events = [];
      let maxEndSec = 0;

      for (const inst of unlockedInstruments) {
        const notes = piece.tracks[inst] || [];
        for (const n of notes) {
          const relSec = Math.max(0, (n.beat - firstBeat) * secPerBeat);
          const durSec = n.dur * secPerBeat;
          maxEndSec = Math.max(maxEndSec, relSec + durSec + 0.35);
          events.push({ relSec, durSec, inst, note: n });
        }
      }
      events.sort((a, b) => a.relSec - b.relSec);
      if (events.length === 0) {
        this.ensemblePlaying = false;
        if (onEndCallback) onEndCallback();
        return;
      }

      const cycleDuration = Math.max(maxEndSec, (piece.totalBeats - firstBeat) * secPerBeat + 0.45);
      const voiceVol = unlockedInstruments.length >= 4 ? 0.42 : unlockedInstruments.length === 3 ? 0.48 : 0.56;
      const LOOKAHEAD_SEC = 0.25;

      let cycleOrigin = ctx.currentTime + 0.08;
      this.ensembleCycleOrigin = cycleOrigin;
      this.ensembleCycleDuration = cycleDuration;
      let cursor = 0;

      const tick = () => {
        if (!this.ensemblePlaying || myToken !== this.ensembleToken) return;
        const now = ctx.currentTime;
        const horizon = now + LOOKAHEAD_SEC;
        for (const voice of this.ensembleVoices) {
          if (voice.startAt <= now && !voice.nodes.size) this.ensembleVoices.delete(voice);
        }

        while (cursor < events.length) {
          const ev = events[cursor];
          const evTime = cycleOrigin + ev.relSec;
          if (evTime > horizon) break;

          const startAt = Math.max(now + 0.005, evTime);
          const voice = { inst: ev.inst, startAt, nodes: new Set(), handle: null };
          voice.start = () => {
            voice.handle = this.playNote(ev.inst, ev.note, ev.durSec, voiceVol, startAt, voice.nodes);
          };
          this.ensembleVoices.add(voice);
          if (!this.isEnsemblePartMuted(ev.inst)) voice.start();

          if (onNoteCallback) {
            const delayMs = Math.max(0, Math.round((startAt - now) * 1000));
            const t = setTimeout(() => {
              this.ensembleTimers.delete(t);
              if (this.ensemblePlaying && myToken === this.ensembleToken && voice.handle && !this.isEnsemblePartMuted(ev.inst)) {
                onNoteCallback(ev.inst, ev.note);
              }
            }, delayMs);
            this.ensembleTimers.add(t);
          }
          cursor++;
        }

        if (cursor >= events.length && now >= cycleOrigin + cycleDuration) {
          if (loop) {
            cycleOrigin = Math.max(cycleOrigin + cycleDuration, now + 0.08);
            this.ensembleCycleOrigin = cycleOrigin;
            cursor = 0;
          } else {
            this.stopEnsemble();
            if (onEndCallback) onEndCallback();
          }
        }
      };

      tick();
      this.ensembleSchedulerId = setInterval(tick, 55);
    });

    return true;
  }

  stopEnsemble() {
    this.ensemblePlaying = false;
    this.ensembleToken++;
    if (this.ensembleSchedulerId) {
      clearInterval(this.ensembleSchedulerId);
      this.ensembleSchedulerId = null;
    }
    for (const t of this.ensembleTimers) clearTimeout(t);
    this.ensembleTimers.clear();
    for (const voice of this.ensembleVoices) this._releaseEnsembleVoice(voice);
    this.ensembleVoices.clear();
  }
}

export const audio = new OrchestraAudio();
