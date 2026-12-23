#!/usr/bin/env python3
"""Synthesize the original winter-event menu loop (no samples, no covers).

Music-box melody over a C-Am-F-G pad with sleigh bells, written for
Cubism 2's New Year event. Output: sounds/music/menu_winter_bells.ogg
(48 s, seamless loop point at the bar line). Run from the repo root:

    python3 tools/generate_winter_music.py
"""
from __future__ import annotations

import os
import subprocess
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SR = 44100
BPM = 100.0
BEAT = 60.0 / BPM
BARS = 20  # 20 bars * 4 beats * 0.6 s = 48 s
DUR = BARS * 4 * BEAT

# Chord roots (Hz) and triads per 2-bar group: C, Am, F, G, C, Am, F, G...
CHORDS = [
    (130.81, [261.63, 329.63, 392.00]),   # C
    (110.00, [220.00, 261.63, 329.63]),   # Am
    (87.31, [174.61, 220.00, 261.63]),    # F
    (98.00, [196.00, 246.94, 293.66]),    # G
]
# Original music-box melody, (beat offset in 8-bar phrase, midi note, beats).
# A bright pentatonic tune in C major; rests are simply missing notes.
MELODY = [
    (0.0, 76, 1), (1.0, 79, 1), (2.0, 84, 2), (4.0, 81, 1), (5.0, 79, 1),
    (6.0, 76, 2), (8.0, 74, 1), (9.0, 76, 1), (10.0, 79, 2), (12.0, 76, 1),
    (13.0, 74, 1), (14.0, 72, 2),
    (16.0, 76, 1), (17.0, 79, 1), (18.0, 84, 1), (19.0, 86, 1),
    (20.0, 84, 2), (22.0, 81, 2), (24.0, 79, 1), (25.0, 76, 1),
    (26.0, 74, 1), (27.0, 76, 1), (28.0, 72, 4),
]


def midi_hz(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


def add_tone(buf, start, freq, dur, amp, decay, harmonics=(1.0, 0.35, 0.12)):
    i0 = int(start * SR)
    n = int(dur * SR)
    if i0 >= len(buf):
        return
    n = min(n, len(buf) - i0)
    t = np.arange(n) / SR
    env = np.exp(-t / decay) * np.minimum(1.0, t / 0.005)
    sig = np.zeros(n)
    for k, h in enumerate(harmonics, start=1):
        sig += h * np.sin(2 * np.pi * freq * k * t)
    buf[i0:i0 + n] += amp * env * sig


def add_bell(buf, start, amp=0.05):
    # Sleigh bell: cluster of inharmonic high partials, very short.
    i0 = int(start * SR)
    n = int(0.18 * SR)
    if i0 >= len(buf):
        return
    n = min(n, len(buf) - i0)
    t = np.arange(n) / SR
    env = np.exp(-t / 0.045) * np.minimum(1.0, t / 0.002)
    sig = (np.sin(2 * np.pi * 6200 * t) + 0.7 * np.sin(2 * np.pi * 8400 * t)
           + 0.5 * np.sin(2 * np.pi * 10900 * t))
    buf[i0:i0 + n] += amp * env * sig


def main():
    rng = np.random.default_rng(20261223)
    left = np.zeros(int(DUR * SR))
    right = np.zeros(int(DUR * SR))

    for bar in range(BARS):
        root, triad = CHORDS[(bar // 2) % 4]
        bar_start = bar * 4 * BEAT
        # Soft bass on 1 and 3, pad triad across the bar.
        for beat in (0, 2):
            add_tone(left, bar_start + beat * BEAT, root, 1.6, 0.16, 0.7,
                     harmonics=(1.0, 0.2))
            add_tone(right, bar_start + beat * BEAT, root, 1.6, 0.16, 0.7,
                     harmonics=(1.0, 0.2))
        for j, freq in enumerate(triad):
            pan = 0.75 + 0.12 * j
            add_tone(left, bar_start, freq, 4 * BEAT, 0.045 * (2 - pan), 1.4,
                     harmonics=(1.0, 0.15))
            add_tone(right, bar_start, freq, 4 * BEAT, 0.045 * pan, 1.4,
                     harmonics=(1.0, 0.15))
        # Sleigh bells on every off-beat eighth, accent on the beat.
        for eighth in range(8):
            t = bar_start + eighth * BEAT / 2
            amp = 0.055 if eighth % 2 == 0 else 0.032
            add_bell(left, t, amp)
            add_bell(right, t + 0.012, amp * 0.9)

    # Melody repeats every 8 bars (32 beats); last phrase resolves early
    # so the loop point breathes.
    for phrase in range(3):
        offset = phrase * 32 * BEAT
        if offset >= DUR:
            break
        for beat, note, beats in MELODY:
            start = offset + beat * BEAT
            if start >= DUR - 0.1:
                continue
            freq = midi_hz(note)
            add_tone(left, start, freq, beats * BEAT + 0.9, 0.20, 0.55)
            add_tone(right, start, freq, beats * BEAT + 0.9, 0.17, 0.55)
            # Music-box octave sparkle, quieter and shorter.
            add_tone(left, start, freq * 2, 0.7, 0.045, 0.25)
            add_tone(right, start, freq * 2, 0.7, 0.045, 0.25)

    # Gentle stereo width + a whisper of room noise, then normalize.
    stereo = np.stack([left, right], axis=1)
    stereo += rng.normal(0, 0.0006, stereo.shape)
    peak = np.max(np.abs(stereo))
    stereo *= 0.82 / peak
    # 30 ms fade at both ends keeps the loop click-free.
    fade = int(0.03 * SR)
    stereo[:fade] *= np.linspace(0, 1, fade)[:, None]
    stereo[-fade:] *= np.linspace(1, 0, fade)[:, None]

    wav_path = "/tmp/menu_winter_bells.wav"
    with wave.open(wav_path, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes((stereo * 32767).astype(np.int16).tobytes())
    out = os.path.join(ROOT, "sounds", "music", "menu_winter_bells.ogg")
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", wav_path,
                    "-c:a", "libvorbis", "-q:a", "2", out], check=True)
    print("wrote", os.path.relpath(out, ROOT), os.path.getsize(out), "bytes")


if __name__ == "__main__":
    main()
