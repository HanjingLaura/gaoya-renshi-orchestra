// ============================================================================
// penguin orchestra — Free Jam Studio Controller (All 16 Sampled Instruments)
// ============================================================================

import { INSTRUMENTS } from './data.js';
import { audio } from './audio.js';

const WHITE_KEYS = [
  { code: 'KeyA', label: 'A', semi: 0, name: 'C' },
  { code: 'KeyS', label: 'S', semi: 2, name: 'D' },
  { code: 'KeyD', label: 'D', semi: 4, name: 'E' },
  { code: 'KeyF', label: 'F', semi: 5, name: 'F' },
  { code: 'KeyG', label: 'G', semi: 7, name: 'G' },
  { code: 'KeyH', label: 'H', semi: 9, name: 'A' },
  { code: 'KeyJ', label: 'J', semi: 11, name: 'B' },
  { code: 'KeyK', label: 'K', semi: 12, name: 'C' },
  { code: 'KeyL', label: 'L', semi: 14, name: 'D' },
];
const BLACK_KEYS = [
  { code: 'KeyW', label: 'W', semi: 1, slot: 0 },
  { code: 'KeyE', label: 'E', semi: 3, slot: 1 },
  { code: 'KeyT', label: 'T', semi: 6, slot: 3 },
  { code: 'KeyY', label: 'Y', semi: 8, slot: 4 },
  { code: 'KeyU', label: 'U', semi: 10, slot: 5 },
  { code: 'KeyO', label: 'O', semi: 13, slot: 7 },
];
const NOTE_NAMES = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'];
const ALL_KEYS = [...WHITE_KEYS, ...BLACK_KEYS];

export function createStudioController(renderPenguinFn, getOutfitFn) {
  let instId = 'piano';
  let octave = 0;
  let sustain = true;
  let metroOn = false;
  let metroBpm = 100;
  let metroTimer = null;
  let activeVoices = new Map();
  let initialized = false;

  const stopMetro = () => {
    if (metroTimer) { clearInterval(metroTimer); metroTimer = null; }
  };

  const startMetro = () => {
    stopMetro();
    if (!metroOn) return;
    const tick = () => {
      audio.ensureContext();
      const wb = audio.sampleBuffers.get('ui_fx:77');
      if (wb) audio._playSampleBuffer(wb, audio.ctx.currentTime, 0.08, 0.22, { gain: 0.9, reverb: 0.03, attack: 0.002, release: 0.05 }, 1);
      const lamp = document.getElementById('studio-metro-lamp');
      if (lamp) {
        lamp.classList.add('pulse');
        setTimeout(() => lamp.classList.remove('pulse'), 140);
      }
    };
    tick();
    metroTimer = setInterval(tick, Math.round(60000 / metroBpm));
  };

  const midiToPitch = (midi) => `${NOTE_NAMES[midi % 12]}${Math.floor(midi / 12) - 1}`;

  const playKey = (semi) => {
    if (activeVoices.has(semi)) return;
    const midi = 60 + octave * 12 + semi;
    const pitch = midiToPitch(midi);
    const freq = 440 * Math.pow(2, (midi - 69) / 12);
    audio.ensureContext();
    const handle = audio.playNote(instId, { pitch, freq }, sustain ? 1.4 : 0.35, 0.72);
    activeVoices.set(semi, handle);
    document.querySelector(`.studio-key[data-semi="${semi}"]`)?.classList.add('pressed');
    const lbl = document.getElementById('studio-last-note');
    if (lbl) lbl.textContent = `${INSTRUMENTS[instId]?.name || instId} · ${pitch}`;
    const host = document.getElementById('studio-penguin-mount');
    if (host) {
      host.classList.remove('bounce');
      void host.offsetWidth;
      host.classList.add('bounce');
    }
  };

  const releaseKey = (semi) => {
    const h = activeVoices.get(semi);
    activeVoices.delete(semi);
    if (!sustain && h) h.stop?.(0.14);
    document.querySelector(`.studio-key[data-semi="${semi}"]`)?.classList.remove('pressed');
  };

  const selectInst = (id) => {
    instId = INSTRUMENTS[id] ? id : 'piano';
    audio.preloadInstrument(instId);
    audio.playInstrumentMotif(instId);
    document.querySelectorAll('.studio-inst-btn').forEach((b) => {
      b.classList.toggle('active', b.dataset.inst === instId);
    });
    renderPenguinFn(document.getElementById('studio-penguin-mount'), instId, getOutfitFn());
  };

  const init = () => {
    if (initialized) return;
    initialized = true;
    const strip = document.getElementById('studio-inst-strip');
    if (strip) {
      strip.replaceChildren(...Object.values(INSTRUMENTS).map((inst) => {
        const b = document.createElement('button');
        b.type = 'button';
        b.className = 'studio-inst-btn' + (inst.id === instId ? ' active' : '');
        b.dataset.inst = inst.id;
        b.textContent = inst.name;
        b.addEventListener('click', () => selectInst(inst.id));
        return b;
      }));
    }
    const kb = document.getElementById('studio-keyboard');
    if (kb) {
      kb.innerHTML = '';
      WHITE_KEYS.forEach((wk) => {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'studio-key white';
        btn.dataset.semi = wk.semi;
        btn.innerHTML = `<strong>${wk.name}</strong><span>${wk.label}</span>`;
        btn.addEventListener('pointerdown', (e) => { e.preventDefault(); playKey(wk.semi); });
        btn.addEventListener('pointerup', () => releaseKey(wk.semi));
        btn.addEventListener('pointerleave', () => releaseKey(wk.semi));
        kb.appendChild(btn);
      });
      BLACK_KEYS.forEach((bk) => {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'studio-key black';
        btn.dataset.semi = bk.semi;
        btn.style.left = `calc(${((bk.slot + 0.69) / WHITE_KEYS.length) * 100}%)`;
        btn.textContent = bk.label;
        btn.addEventListener('pointerdown', (e) => { e.preventDefault(); e.stopPropagation(); playKey(bk.semi); });
        btn.addEventListener('pointerup', () => releaseKey(bk.semi));
        btn.addEventListener('pointerleave', () => releaseKey(bk.semi));
        kb.appendChild(btn);
      });
    }
    document.getElementById('btn-studio-octave')?.addEventListener('click', (e) => {
      octave = octave === 1 ? -1 : octave + 1;
      e.currentTarget.textContent = `八度：C${4 + octave}`;
    });
    document.getElementById('btn-studio-sustain')?.addEventListener('click', (e) => {
      sustain = !sustain;
      e.currentTarget.textContent = sustain ? '延音：开' : '延音：关';
      e.currentTarget.classList.toggle('active', sustain);
    });
    document.getElementById('btn-studio-motif')?.addEventListener('click', () => {
      audio.playInstrumentMotif(instId);
    });
    document.getElementById('btn-studio-metro')?.addEventListener('click', (e) => {
      metroOn = !metroOn;
      e.currentTarget.textContent = metroOn ? '节拍器：开' : '节拍器：关';
      e.currentTarget.classList.toggle('active', metroOn);
      if (metroOn) startMetro(); else stopMetro();
    });
    document.getElementById('btn-studio-bpm-down')?.addEventListener('click', () => {
      metroBpm = Math.max(60, metroBpm - 10);
      document.getElementById('studio-bpm-val').textContent = `${metroBpm} BPM`;
      if (metroOn) startMetro();
    });
    document.getElementById('btn-studio-bpm-up')?.addEventListener('click', () => {
      metroBpm = Math.min(160, metroBpm + 10);
      document.getElementById('studio-bpm-val').textContent = `${metroBpm} BPM`;
      if (metroOn) startMetro();
    });
    window.addEventListener('keydown', (e) => {
      if (!document.getElementById('screen-studio')?.classList.contains('active') || e.repeat) return;
      const found = ALL_KEYS.find((k) => k.code === e.code);
      if (found) { e.preventDefault(); playKey(found.semi); }
    });
    window.addEventListener('keyup', (e) => {
      const found = ALL_KEYS.find((k) => k.code === e.code);
      if (found) releaseKey(found.semi);
    });
  };

  return {
    open() {
      init();
      audio.preloadInstruments([instId, 'ui_fx']);
      renderPenguinFn(document.getElementById('studio-penguin-mount'), instId, getOutfitFn());
    },
    close() {
      stopMetro();
      metroOn = false;
      const btn = document.getElementById('btn-studio-metro');
      if (btn) { btn.textContent = '节拍器：关'; btn.classList.remove('active'); }
      for (const h of activeVoices.values()) h?.stop?.(0.05);
      activeVoices.clear();
    },
  };
}
