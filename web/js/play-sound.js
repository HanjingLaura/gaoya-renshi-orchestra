import { audio } from './audio.js';

// Strict solo gameplay audio: only the chosen instrument plays during play or
// demo. Count-in uses a quiet dry woodblock click; full ensemble audition is
// reserved for the Stage screen after parts are cleared.
export class PlaySound {
  constructor() {
    this.voices = [];
    this.events = [];
    this.cursor = 0;
  }

  prepare(piece, solo, firstTime, leadIn, demo, tempoScale = 1, relayPartner = null) {
    this.solo = solo;
    this.support = null;
    const beat = 60 / piece.bpm / tempoScale;
    const score = (instrument, level) => (piece.tracks[instrument] || []).map(note => ({
      instrument, level, time: leadIn + note.beat * beat, duration: note.dur * beat, note,
    }));
    this.events = [];
    if (demo) this.events.push(...score(this.solo, 0.80));
    else if (relayPartner && relayPartner.instrumentId && relayPartner.instrumentId !== solo) {
      const pInst = relayPartner.instrumentId;
      const mask = String(relayPartner.mask || '');
      const pTrack = piece.tracks[pInst] || [];
      pTrack.forEach((note, idx) => {
        if (idx < mask.length && mask[idx] === 'M') return;
        this.events.push({
          instrument: pInst,
          level: 0.58,
          time: leadIn + note.beat * beat,
          duration: note.dur * beat,
          note,
          partner: true,
        });
      });
    }
    // Dry woodblock count-in clicks only before the first note arrives.
    for (let i = -3; i < 0; i++) {
      this.events.push({ time: firstTime + i * beat, beat: i });
    }
    this.events.sort((a, b) => a.time - b.time);
    this.resume(0);
  }

  resume(time) {
    this.ctx = audio.ensureContext();
    if (!this.ctx) return;
    this.origin = this.ctx.currentTime - time;
    this.cursor = 0;
    while (this.cursor < this.events.length && this.events[this.cursor].time < time - 0.005) {
      const event = this.events[this.cursor++];
      const left = event.time + event.duration - time;
      if (event.note && left > 0.18) {
        this._voice(event.instrument, event.note, left, event.level * 0.85, this.ctx.currentTime);
      }
    }
  }

  stop() {
    for (const voice of this.voices) voice.handle.stop(0.035);
    this.voices.length = 0;
    this.ctx = null;
  }

  _voice(instrument, note, duration, level, at) {
    const handle = audio.playNote(instrument, note, duration, level, at);
    this.voices.push({ handle, until: at + duration + 0.8 });
    return handle;
  }

  lead(note, duration) {
    if (!this.ctx) return null;
    return this._voice(this.solo, note, Math.max(0.1, duration), 0.80, this.ctx.currentTime);
  }

  pump(time) {
    const ctx = this.ctx;
    if (!ctx) return;
    const now = ctx.currentTime;
    if (Math.abs(now - this.origin - time) > 0.065) this.origin = now - time;
    while (this.cursor < this.events.length && this.events[this.cursor].time <= time + 0.17) {
      const event = this.events[this.cursor++];
      if (event.time < time - 0.055) continue;
      const at = Math.max(now, event.time + this.origin);
      if (event.note) {
        this._voice(event.instrument, event.note, event.duration, event.level, at);
      } else if (event.beat < 0) {
        const wb = audio.sampleBuffers.get('ui_fx:77');
        if (wb) {
          this.voices.push({
            handle: audio._playSampleBuffer(wb, at, 0.09, 0.14, { gain: 0.9, reverb: 0.04, attack: 0.002, release: 0.05 }, 1.0),
            until: at + 0.25,
          });
        } else {
          this._tone(at, 980, 640, 0.06, 0.045, 'triangle');
        }
      }
    }
    for (let i = this.voices.length - 1; i >= 0; i--) {
      if (this.voices[i].until < now) this.voices.splice(i, 1);
    }
  }

  strike(_note, rating, _ignite, isTail = false) {
    if (!this.ctx || audio.muted) return;
    const t = this.ctx.currentTime;
    if (rating === 'miss' || rating === 'break') {
      const wb = audio.sampleBuffers.get('ui_fx:77');
      if (wb) {
        this.voices.push({
          handle: audio._playSampleBuffer(wb, t, 0.12, 0.18, { gain: 0.85, reverb: 0.02, attack: 0.002, release: 0.06 }, 0.62),
          until: t + 0.25,
        });
      } else {
        this._tone(t, 168, 92, 0.075, 0.12, 'triangle');
      }
      return;
    }
    // Non-melodic subtle acoustic key tap so solo instrument tone stays pure.
    if (!isTail && (rating === 'perfect' || rating === 'good')) {
      const gain = rating === 'perfect' ? 0.018 : 0.011;
      this._tone(t, 1320, 480, gain, 0.022, 'triangle');
    }
  }

  _tone(at, from, to, gain, duration, type = 'sine') {
    const ctx = this.ctx;
    const source = ctx.createOscillator();
    const envelope = ctx.createGain();
    source.type = type;
    source.frequency.setValueAtTime(from, at);
    source.frequency.exponentialRampToValueAtTime(to, at + duration * 0.66);
    envelope.gain.setValueAtTime(0.0001, at);
    envelope.gain.linearRampToValueAtTime(gain, at + 0.002);
    envelope.gain.exponentialRampToValueAtTime(0.0001, at + duration);
    source.connect(envelope);
    envelope.connect(audio.master);
    source.start(at);
    source.stop(at + duration + 0.01);
    this.voices.push({
      until: at + duration + 0.01,
      handle: {
        stop() {
          const now = ctx.currentTime;
          envelope.gain.cancelScheduledValues(now);
          envelope.gain.setTargetAtTime(0, now, 0.004);
          source.stop(now + 0.02);
        },
      },
    });
  }
}
