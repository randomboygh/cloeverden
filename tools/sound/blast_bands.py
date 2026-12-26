#!/usr/bin/env python3
"""Measures a recorded blast that rolls away among hills and writes tools/sound/blast_bands.gd: how loud each band of
frequencies is every FRAME seconds. What tools/make_sounds.gd builds the meteor's booms from (_meteor_boom, _meteor_strike).
Only these measurements go into the repository, not the recording.

  python3 tools/sound/blast_bands.py <the recording as a mono 22050 Hz WAV>

The recording: File:Explosions-LS100155.ogg on commons.wikimedia.org by Fg2, public domain: gun salutes at the Toshogu
shrine in Nikko, 2009; the last shot is taken, alone till its echo dies in the hills. Needs numpy.
"""
import sys
import wave

import numpy as np

RATE = 22050
FRAME = 0.04
BANDS = [(30, 60), (60, 120), (120, 250), (250, 500), (500, 1000), (1000, 2000), (2000, 4000), (4000, 8000)]
# The last shot in the recording (seconds): from its crack till nothing is heard of it, and where birds sing over it.
SHOT = (4.93, 9.9)
BIRDS_FROM = 6.2


def main():
    w = wave.open(sys.argv[1])
    assert w.getframerate() == RATE and w.getnchannels() == 1
    x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(float) / 32768
    n = int(FRAME * RATE)
    f = np.fft.rfft(x)
    fr = np.fft.rfftfreq(len(x), 1 / RATE)
    rows = []
    for lo, hi in BANDS:
        g = f.copy()
        g[(fr < lo) | (fr >= hi)] = 0
        b = np.fft.irfft(g, len(x))[int(SHOT[0] * RATE):int(SHOT[1] * RATE)]
        r = np.array([np.sqrt((b[i:i + n] ** 2).mean()) for i in range(0, len(b) - n + 1, n)])
        if lo >= 1000:
            # The birds: there the band goes on dying as it did before they are heard.
            k = int((BIRDS_FROM - SHOT[0]) / FRAME)
            t = np.arange(8, k)
            slope, at = np.polyfit(t, np.log(r[8:k] + 1e-9), 1)
            r[k:] = np.exp(at + slope * np.arange(k, len(r)))
        rows.append(r)
    rows = np.array(rows)
    rows /= rows.max()
    out = ["extends RefCounted",
           "## Made by tools/sound/blast_bands.py from a recorded gun salute among hills: how loud each band of BANDS (Hz) of one",
           "## shot and its echo is every FRAME seconds (0..1). tools/make_sounds.gd builds the meteor's booms from it.",
           "",
           "const FRAME := %s" % FRAME,
           "const BANDS := %s" % [list(b) for b in BANDS],
           "const LEVELS := ["]
    for r in rows:
        out.append("\t[%s]," % ", ".join("%.4f" % v for v in r))
    out.append("]")
    open("tools/sound/blast_bands.gd", "w").write("\n".join(out) + "\n")
    for (lo, hi), r in zip(BANDS, rows):
        print(lo, hi, [round(float(v), 3) for v in r[[0, 1, 2, 4, 8, 16, 32, 64, 100, min(120, len(r) - 1)]]])


main()
