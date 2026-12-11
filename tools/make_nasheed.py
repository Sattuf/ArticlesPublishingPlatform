#!/usr/bin/env python3
"""Render the background "aah" vocal track (no instruments) to assets/music/nasheed.ogg.

A calm call-and-response line in maqam Hijaz on D over a hummed drone.
Voices are synthesised: a soft glottal-like source shaped by vowel formant filters,
with vibrato, gentle glides between notes, a small unison choir and a simple reverb.
The loop is seamless: the tail that rings past the end is folded back onto the start.

Needs numpy, scipy and ffmpeg.   Run:  python3 tools/make_nasheed.py
"""
import os
import subprocess
import tempfile
import wave

import numpy as np
from scipy.signal import lfilter

SR = 32000
BPM = 66.0
BEAT = 60.0 / BPM
BARS = 16
LENGTH = BARS * 4 * BEAT
N = int(LENGTH * SR)
TAIL = int(4.0 * SR)
rng = np.random.default_rng(7)

# Vowel "aa" formants (frequency, bandwidth, gain) for lower and higher voices.
VOWEL_LOW = [(700, 130, 1.0), (1100, 160, 0.45), (2500, 220, 0.3), (3300, 280, 0.12)]
VOWEL_HIGH = [(880, 150, 1.0), (1250, 190, 0.4), (2850, 240, 0.32), (3600, 300, 0.12)]
VOWEL_HUM = [(300, 80, 1.0), (1000, 200, 0.12), (2400, 300, 0.04)]   # closed-mouth "mm"


def midi(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


def bandpass(x, f, bw):
    """Two-pole resonator (constant peak gain) at f Hz with bandwidth bw Hz."""
    r = np.exp(-np.pi * bw / SR)
    a = [1.0, -2.0 * r * np.cos(2 * np.pi * f / SR), r * r]
    b = [(1 - r * r) * 0.5, 0.0, -(1 - r * r) * 0.5]
    return lfilter(b, a, x)


def formant(x, vowel):
    return sum(g * bandpass(x, f, bw) for f, bw, g in vowel)


def onepole(x, cutoff):
    k = np.exp(-2 * np.pi * cutoff / SR)
    return lfilter([1 - k], [1, -k], x)


def line(notes, vowel, unison=3, detune=7.0, vib=0.011, vol=1.0, glide=0.07, breath=0.04):
    """notes: list of (start_beat, midi, length_beats). Returns a mono signal of N+TAIL samples."""
    total = N + TAIL
    t = np.arange(total) / SR
    target = np.zeros(total)
    amp = np.zeros(total)
    since = np.full(total, 10.0)
    last = midi(notes[0][1])
    for start, m, dur in notes:
        s0 = int(start * BEAT * SR)
        s1 = int((start + dur) * BEAT * SR)
        att, rel = int(0.09 * SR), int(0.22 * SR)
        n = s1 - s0
        env = np.ones(n + rel)
        env[:att] = np.linspace(0, 1, att) ** 1.5
        env[n:] = np.linspace(1, 0, rel) ** 2
        swell = 1.0 + 0.12 * np.sin(np.linspace(0, np.pi, n + rel))
        idx = np.arange(s0, s0 + n + rel) % total
        amp[idx] = np.maximum(amp[idx], env * swell)
        target[s0:s1] = midi(m)
        since[s0:s1] = np.arange(n) / SR
        last = midi(m)
    # Hold the last pitch through rests so glides start from the previous note.
    held = target.copy()
    cur = last
    for i in range(total):
        if held[i] == 0:
            held[i] = cur
        else:
            cur = held[i]
    freq = onepole(held, 1.0 / (2 * np.pi * glide))
    depth = vib * np.clip((since - 0.25) / 0.5, 0, 1)
    rate = 5.3 + 0.4 * np.sin(2 * np.pi * 0.13 * t)
    vibr = 1.0 + depth * np.sin(np.cumsum(2 * np.pi * rate / SR))
    src = np.zeros(total)
    for u in range(unison):
        cents = 0.0 if unison == 1 else (u - (unison - 1) / 2) * detune
        jitter = 1.0 + 0.002 * onepole(rng.standard_normal(total), 3.0) * 30
        f = freq * vibr * 2 ** (cents / 1200) * jitter
        ph = np.cumsum(f / SR) + rng.random()
        saw = 2.0 * (ph % 1.0) - 1.0
        src += onepole(saw, 2400.0)
    src /= unison
    src += breath * onepole(rng.standard_normal(total), 4000.0)
    return formant(src * amp, vowel) * vol


def reverb(x, mix=0.32):
    out = np.zeros_like(x)
    for d, g in [(1557, 0.84), (1617, 0.83), (1491, 0.82), (1422, 0.81), (1277, 0.8), (1356, 0.8)]:
        d = int(d * SR / 25000)
        a = np.zeros(d + 1)
        a[0], a[d] = 1.0, -g
        out += lfilter([1.0], a, x)
    out /= 6.0
    for d, g in [(225, 0.5), (556, 0.5), (441, 0.5)]:
        d = int(d * SR / 25000)
        b = np.zeros(d + 1)
        a = np.zeros(d + 1)
        b[0], b[d] = -g, 1.0
        a[0], a[d] = 1.0, -g
        out = lfilter(b, a, out)
    return (1 - mix) * x + mix * onepole(out, 5000.0)


# ---- the tune: maqam Hijaz on D  (D Eb F# G A Bb C D) ----
D3, A2, D2 = 50, 45, 38
D, Eb, Fs, G, A, Bb, C, D5 = 62, 63, 66, 67, 69, 70, 72, 74


def phrase(at, notes, gap=0.12):
    out, b = [], at
    for m, d in notes:
        out.append((b, m, d - gap))
        b += d
    return out


P_A = [(A, 2), (Bb, 1), (A, 1), (G, 1.5), (Fs, 0.5), (G, 2)]
P_B = [(G, 1), (A, 1), (Bb, 2), (C, 1), (Bb, 1), (A, 2)]
P_C = [(A, 1.5), (G, 0.5), (Fs, 1), (Eb, 1), (D, 4)]
P_D = [(D, 1), (Eb, 1), (Fs, 1), (G, 1), (A, 4)]

lead = (phrase(8, P_A) + phrase(24, P_B) + phrase(40, P_C) + phrase(48, P_D))
answer = [(b, m - 12, d) for b, m, d in phrase(16, P_A) + phrase(32, P_B) + phrase(56, P_C)]
harmony = [(b, m - 12 - 5 if m - 17 >= 45 else m - 12, d) for b, m, d in phrase(56, P_C)]

hum = []
for bar in range(0, BARS, 4):
    hum.append((bar * 4, D3, 16 - 0.4))
drone_low = [(bar * 4, A2, 16 - 0.4) for bar in range(0, BARS, 4)]
drone_root = [(bar * 4, D2, 16 - 0.4) for bar in range(0, BARS, 4)]

mix = (
    line(lead, VOWEL_HIGH, unison=2, detune=6, vib=0.013, vol=1.0)
    + line(answer, VOWEL_LOW, unison=4, detune=9, vib=0.009, vol=0.9)
    + line(harmony, VOWEL_LOW, unison=3, detune=9, vib=0.008, vol=0.45)
    + line(hum, VOWEL_HUM, unison=4, detune=10, vib=0.003, vol=0.55, breath=0.0)
    + line(drone_low, VOWEL_HUM, unison=3, detune=8, vib=0.002, vol=0.35, breath=0.0)
    + line(drone_root, VOWEL_LOW, unison=3, detune=8, vib=0.002, vol=0.22, breath=0.0)
)
mix = reverb(mix)
# Fold the tail onto the start for a seamless loop.
mix[:TAIL] += mix[N:N + TAIL]
mix = mix[:N]
mix = np.tanh(mix / np.max(np.abs(mix)) * 1.3) / np.tanh(1.3) * 0.89

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
out = os.path.join(root, "assets", "music", "nasheed.ogg")
os.makedirs(os.path.dirname(out), exist_ok=True)
with tempfile.TemporaryDirectory() as tmp:
    wav_path = os.path.join(tmp, "n.wav")
    with wave.open(wav_path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((mix * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", wav_path,
                    "-c:a", "libvorbis", "-q:a", "3", out], check=True)
print("wrote", out, "%.1fs" % LENGTH)
