#!/usr/bin/env python3
"""Measures the calls of real birds in free recordings (RECORDINGS) and writes tools/sound/bird_voices.gd, what
tools/make_sounds.gd builds the voices of the flocks from: for each call, every HOP seconds, its pitch, how loud each
harmonic of it is and how loud the breath between them in each of BANDS. Only these measurements go into the
repository, not the recordings.

  python3 tools/sound/bird_voices.py <folder with the recordings as mono 22050 Hz WAV, named as in RECORDINGS>

A call is a sound of one voice: at each moment the pitch near the guessed one whose harmonics leave the least of the
sound behind (least squares over a few of its periods), going on smoothly; what they leave is the breath. Needs numpy.
"""
import os
import sys
import wave

import numpy as np

RATE = 22050
HOP = 0.005
BANDS = [(200, 700), (700, 1300), (1300, 2200), (2200, 3400), (3400, 5200), (5200, 8500)]
# Loudness as a letter: the first is nothing, the last the loudest harmonic of the call, a step is 1 dB.
LEVELS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
SIZE = 8192

# Where each comes from: its page on commons.wikimedia.org, who recorded it, the terms; how much of it is quiet (0..1), the
# recorder's own tones, taken out (Hz), and up to where the others' chorus lies over a single voice (Hz, 0 nowhere).
RECORDINGS = {
    "geese": ("File:Geese Honking (loud).ogg", "US Fish and Wildlife Service", "public domain", 0.05, [], 0),
    "cranes": ("File:Grus grus.ogg", "Vladislav Volkov, Central Forest Nature Reserve", "CC0", 0.5, [3900, 7800], 0),
    "swans": ("File:Tundra swans.ogg", "US Fish and Wildlife Service", "public domain", 0.3, [], 1140),
}
# Each call: the recording, from and to (seconds), the lowest and the highest pitch to look for (Hz), harmonics.
CALLS = {
    "goose": [
        ("geese", 2.72, 2.94, 350, 480, 20),
        ("geese", 3.04, 3.27, 350, 480, 20),
        ("geese", 3.53, 3.76, 350, 480, 20),
        ("geese", 5.27, 5.49, 350, 480, 20),
        ("geese", 6.10, 6.35, 330, 500, 20),
        ("geese", 7.06, 7.22, 350, 480, 20),
        ("geese", 7.235, 7.42, 360, 500, 20),
        ("geese", 8.925, 9.13, 350, 480, 20),
        ("geese", 9.75, 9.94, 350, 480, 20),
        ("geese", 10.63, 10.82, 350, 480, 20),
        ("geese", 14.91, 15.14, 350, 500, 20),
    ],
    "crane": [
        ("cranes", 0.24, 0.62, 950, 1350, 5),
        ("cranes", 1.20, 1.615, 780, 1000, 5),
        ("cranes", 1.665, 1.95, 950, 1250, 5),
        ("cranes", 1.96, 2.365, 950, 1250, 5),
        ("cranes", 2.385, 2.86, 780, 1000, 5),
        ("cranes", 5.71, 6.205, 850, 1100, 5),
        ("cranes", 6.245, 6.61, 950, 1300, 5),
        ("cranes", 12.41, 12.80, 800, 1000, 5),
        ("cranes", 12.83, 13.23, 950, 1300, 5),
        ("cranes", 13.49, 14.02, 780, 1000, 5),
    ],
    "swan": [
        ("swans", 5.775, 5.97, 600, 850, 6),
        ("swans", 7.56, 7.745, 600, 900, 6),
        ("swans", 9.28, 9.49, 680, 800, 6),
        ("swans", 10.49, 10.67, 660, 900, 6),
        ("swans", 12.53, 12.73, 600, 800, 6),
        ("swans", 13.53, 13.73, 600, 880, 6),
    ],
}


def read(path):
    w = wave.open(path)
    assert w.getframerate() == RATE and w.getnchannels() == 1, path
    return np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(float) / 32768


def piece(x, t, n):
    """`n` samples of `x` round the second `t`, silence past its ends."""
    a = int(round(t * RATE)) - n // 2
    out = np.zeros(n)
    lo, hi = max(a, 0), min(a + n, len(x))
    if hi > lo:
        out[lo - a:hi - a] = x[lo:hi]
    return out


def window(n):
    return np.hanning(n + 2)[1:-1]


def smooth(f, n):
    w = window(2 * n + 1)
    return np.convolve(np.concatenate([[f[0]] * n, f, [f[-1]] * n]), w / w.sum(), "valid")


def best_way(cost, pitches, stiff):
    """The way through the moments with the least cost, a jump of the pitch costing `stiff` for each e times."""
    total = cost[0].copy()
    back = np.zeros(cost.shape, int)
    for i in range(1, len(cost)):
        jump = np.abs(np.log(pitches[i][:, None] / pitches[i - 1][None, :]))
        way = total[None, :] + stiff * jump
        back[i] = way.argmin(1)
        total = cost[i] + way.min(1)
    way = [int(total.argmin())]
    for i in range(len(cost) - 1, 0, -1):
        way.append(int(back[i][way[-1]]))
    return np.array([pitches[i][j] for i, j in enumerate(way[::-1])])


def guess(x, times, lo, hi):
    """A first guess of the pitch: the comb whose teeth stand highest over the gaps between them."""
    f = lo * 2 ** np.arange(0, np.log2(hi / lo), 1 / 96)
    fr = np.fft.rfftfreq(SIZE, 1 / RATE)
    n = int(0.022 * RATE) | 1
    cost = np.zeros((len(times), len(f)))
    for i, t in enumerate(times):
        loud = np.log(np.abs(np.fft.rfft(piece(x, t, n) * window(n), SIZE)) * 2 / window(n).sum() + 1e-5)
        for k in range(1, 11):
            tooth = np.interp(k * f, fr, loud) - 0.5 * np.interp((k - 0.5) * f, fr, loud) - 0.5 * np.interp((k + 0.5) * f, fr, loud)
            cost[i] -= np.where((k + 0.5) * f < 7000, 0.86 ** k * tooth, 0)
    return best_way(cost, [f] * len(times), 70.0)


def split(x, t, f, slope, harmonics):
    """The harmonics of a pitch `f` gliding by `slope` a second at `t`: how loud each is, and what they leave of the sound."""
    n = max(int(4 * RATE / f), int(0.0055 * RATE)) | 1
    w = window(n)
    s = piece(x, t, n) * w
    tau = (np.arange(n) - n // 2) / RATE
    k = np.arange(1, harmonics + 1)
    k = k[k * f < min(0.47 * RATE, 10500)]
    phase = 2 * np.pi * np.outer(f * tau + 0.5 * slope * tau ** 2, k)
    waves = np.concatenate([np.cos(phase), np.sin(phase)], 1) * w[:, None]
    g = waves.T @ waves
    g[np.diag_indices_from(g)] *= 1.0005
    c = np.linalg.solve(g, waves.T @ s)
    return np.hypot(c[:len(k)], c[len(k):]), s - waves @ c, s, w


def refine(x, times, near, harmonics):
    """The pitch within a tenth of `near` that leaves the least behind."""
    parts = np.linspace(-0.1, 0.1, 41)
    cost = np.zeros((len(times), len(parts)))
    for i, t in enumerate(times):
        for j, part in enumerate(parts):
            cost[i, j] = min((split(x, t, near[i] * (1 + part), slope, harmonics)[1] ** 2).sum()
                             for slope in (-3000, -1500, -600, 0, 600, 1500, 3000))
        cost[i] /= (split(x, t, near[i], 0, harmonics)[2] ** 2).sum() + 1e-12
    return smooth(best_way(cost, near[:, None] * (1 + parts[None, :]), 6.0), 1)


def breath(rest, w):
    """How loud `rest` is in each of BANDS (root mean square)."""
    power = np.abs(np.fft.rfft(rest, SIZE)) ** 2 / (w ** 2).sum()
    fr = np.fft.rfftfreq(SIZE, 1 / RATE)
    return np.sqrt([power[(fr >= lo) & (fr < hi)].mean() * (hi - lo) / (RATE / 2) for lo, hi in BANDS])


def clean(x, tones, chorus):
    """The recording without its recorder's own tones and without what the chorus covers."""
    f = np.fft.rfft(x)
    fr = np.fft.rfftfreq(len(x), 1 / RATE)
    for tone in tones:
        f[np.abs(fr - tone) < 25] = 0
    if chorus > 0:
        f *= np.clip((fr - chorus) / 120 + 0.5, 0, 1)
    return np.fft.irfft(f, len(x))


def hush(x, share):
    """The moments where nobody calls (the quietest `share` of the recording) and how loud it is in each of BANDS then."""
    n = int(0.012 * RATE) | 1
    w = window(n)
    times = np.arange(0.02, len(x) / RATE - 0.02, 0.01)
    parts = np.array([piece(x, t, n) * w for t in times])
    quiet = np.argsort((parts ** 2).sum(1))[:max(int(len(parts) * share), 3)]
    return times[quiet], np.sqrt(np.mean([breath(parts[i], w) ** 2 for i in quiet], 0))


def measure(x, start, end, lo, hi, harmonics, quiet):
    """The call of a voice from `start` to `end` seconds: its pitch, harmonics and breath every HOP, less what is there in the hush."""
    still, hiss = quiet
    times = np.arange(start, end, HOP)
    pitch = refine(x, times, smooth(guess(x, times, lo, hi), 2), harmonics)
    slope = np.gradient(pitch, HOP)
    floor = np.zeros(harmonics)
    for t in still[::max(len(still) // 40, 1)]:
        loud = split(x, t, pitch.mean(), 0, harmonics)[0]
        floor[:len(loud)] += loud ** 2 / len(still[::max(len(still) // 40, 1)])
    tones = np.zeros((harmonics, len(times)))
    noise = np.zeros((len(BANDS), len(times)))
    for i, t in enumerate(times):
        loud, rest, _, w = split(x, t, pitch[i], slope[i], harmonics)
        tones[:len(loud), i] = np.sqrt(np.maximum(loud ** 2 - 1.5 * floor[:len(loud)], 0))
        noise[:, i] = np.sqrt(np.maximum(breath(rest, w) ** 2 - 1.5 * hiss ** 2, 0))
    # The higher harmonics of a far voice come and go in the hiss: evened out over their neighbours.
    tones[2:] = np.sqrt([smooth(row ** 2, 2) for row in tones[2:]])
    # A twig that cracks near the microphone is no breath: the middle one of five moments.
    around = np.pad(noise, ((0, 0), (2, 2)), "edge")
    noise = np.median([around[:, i:i + len(times)] for i in range(5)], 0)
    return pitch, tones, np.sqrt([smooth(row ** 2, 3) for row in noise])


def letters(loud, most):
    level = np.round(20 * np.log10(np.maximum(loud, 1e-9) / most)) + len(LEVELS) - 1
    return "".join(LEVELS[int(v)] for v in np.clip(level, 0, len(LEVELS) - 1))


def main():
    sounds = {name: clean(read(os.path.join(sys.argv[1], name + ".wav")), about[4], about[5]) for name, about in RECORDINGS.items()}
    quiet = {name: hush(x, RECORDINGS[name][3]) for name, x in sounds.items()}
    out = ["extends RefCounted",
           "## Made by tools/sound/bird_voices.py from free recordings of real birds (named there): the calls of each kind,",
           "## measured every HOP seconds: `hz` the pitch, `tones` how loud each of its harmonics is, `noise` how loud the",
           "## breath in each of BANDS (Hz). A letter of LEVELS is a loudness: the first is nothing, the last the loudest",
           "## harmonic of the call, a step is 1 dB. tools/make_sounds.gd builds the voices of the flocks from it.",
           "",
           "const HOP := %s" % HOP,
           "const BANDS := %s" % [list(b) for b in BANDS],
           "const LEVELS := \"%s\"" % LEVELS,
           "const CALLS := {"]
    for kind, calls in CALLS.items():
        out.append("\t\"%s\": [" % kind)
        for name, start, end, lo, hi, harmonics in calls:
            pitch, tones, noise = measure(sounds[name], start, end, lo, hi, harmonics, quiet[name])
            if pitch.max() < RECORDINGS[name][5]:
                # The first harmonic is lost in the chorus: a swan's is nearly twice as loud as the loudest of the next.
                tones[0] = 1.8 * tones[1:4].max(0)
            most = tones.max()
            print("%s %s %.2f: %d..%d Hz, %d moments" % (kind, name, start, pitch.min(), pitch.max(), len(pitch)))
            out.append("\t\t{\"hz\": %s," % [int(round(f)) for f in pitch])
            for key, rows in (("tones", tones), ("noise", noise)):
                rows = [letters(row, most) for row in rows]
                while key == "tones" and max(LEVELS.index(c) for c in rows[-1]) < 8:
                    rows.pop()
                out.append("\t\t\"%s\": [" % key)
                out += ["\t\t\t\"%s\"," % row for row in rows]
                out.append("\t\t]" + ("," if key == "tones" else "},"))
        out.append("\t],")
    out.append("}")
    here = os.path.dirname(os.path.abspath(__file__))
    with open(os.path.join(here, "bird_voices.gd"), "w", encoding="utf-8") as f:
        f.write("\n".join(out) + "\n")


if __name__ == "__main__":
    main()
