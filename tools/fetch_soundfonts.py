"""Fetch FluidR3_GM (CC BY 3.0, see web/assets/soundfonts/LICENSE.txt).
Requires numpy and miniaudio, or imageio-ffmpeg in place of miniaudio.
"""
from concurrent.futures import ThreadPoolExecutor
from functools import partial
import json
from pathlib import Path
import subprocess
import time
from urllib.request import urlopen
import wave

import numpy as np

try:
    import miniaudio
except ImportError:
    import imageio_ffmpeg
    miniaudio = None

ROOT = Path(__file__).resolve().parents[1]
WEB = ROOT / "web/assets/soundfonts"
GODOT = ROOT / "godot/assets/audio/samples"
BASE = "https://raw.githubusercontent.com/gleitz/midi-js-soundfonts/gh-pages/FluidR3_GM"
BANKS = dict(guzheng="koto", erhu="fiddle", pipa="shamisen",
             saxophone="alto_sax", trumpet="trumpet", marimba="marimba")
NOTES = "C Db D Eb E F Gb G Ab A Bb B".split()
MIDIS = [48, 52, 55, 57, 60, 61, 62, 63, 64, 66, 67, 68, 69, 70, 72, 76, 79, 84]
RATE = 24000


def note(midi):
    return NOTES[midi % 12] + str(midi // 12 - 1)


def decode(data):
    if miniaudio:
        pcm = miniaudio.decode(data, output_format=miniaudio.SampleFormat.FLOAT32,
                               nchannels=1, sample_rate=RATE).samples
    else:
        pcm = subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-v", "error",
                              "-xerror", "-i", "-", "-ac", "1", "-ar", str(RATE),
                              "-f", "f32le", "-"], input=data, check=True,
                             stdout=subprocess.PIPE).stdout
    samples = np.frombuffer(pcm, dtype="<f4").copy()
    if len(samples) < RATE // 10 or not np.isfinite(samples).all() or samples.std() < 1e-6:
        raise ValueError("Invalid or silent audio")
    return samples


def convert(inst, midi):
    mp3 = WEB / inst / (note(midi) + ".mp3")
    wav = GODOT / inst / f"{midi}.wav"
    url = f"{BASE}/{BANKS[inst]}-mp3/{mp3.name}"
    for attempt in range(4):
        try:
            if attempt == 0 and mp3.exists():
                data = mp3.read_bytes()
            else:
                with urlopen(url, timeout=25) as response:
                    data = response.read()
            samples = decode(data)
            break
        except Exception as exc:
            if attempt == 3:
                raise RuntimeError(url) from exc
            time.sleep(1 + attempt)
    mp3.write_bytes(data)
    samples -= samples.mean()
    attack, release = int(RATE * 0.003), int(RATE * 0.008)
    samples[:attack] *= np.linspace(0, 1, attack)
    samples[-release:] *= np.linspace(1, 0, release)
    samples *= 10 ** (-1.5 / 20) / np.abs(samples).max()
    with wave.open(str(wav), "wb") as out:
        out.setparams((1, 2, RATE, 0, "NONE", "NONE"))
        out.writeframes(np.rint(samples * 32767).astype("<i2").tobytes())
    with wave.open(str(wav), "rb") as check:
        frames = check.readframes(check.getnframes())
        if len(frames) != 2 * len(samples):
            raise ValueError(wav)
    return len(data), wav.stat().st_size, np.dot(samples, samples), len(samples)


def main():
    with ThreadPoolExecutor(max_workers=8) as pool:
        for inst in BANKS:
            for base in (WEB, GODOT):
                (base / inst).mkdir(exist_ok=True)
            results = list(pool.map(partial(convert, inst), MIDIS))
            mp3, wav, energy, frames = map(sum, zip(*results))
            print(f"{inst}: {len(results)} MP3={mp3} WAV={wav} bytes RMS={(energy/frames)**0.5:.5f}")
    for base in (WEB, GODOT):
        path = base / "manifest.json"
        manifest = json.loads(path.read_text())
        for inst in BANKS:
            manifest[inst] = list(map(note, MIDIS)) if base == WEB else MIDIS
        manifest = {key: sorted(values) for key, values in manifest.items()}
        path.write_text(json.dumps(manifest, indent=2, sort_keys=True) + "\n", newline="\n")


if __name__ == "__main__":
    main()
