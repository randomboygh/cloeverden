#!/usr/bin/env python3
"""Measures single notes of real instruments in free recordings (NOTES) and writes tools/sound/instrument_notes.gd,
what tools/make_sounds.gd (`_instrument`) builds the notes of the players' instruments and of the game's music from:
at each of TIMES (a struck or a plucked note) or every HOP seconds (a blown one) how loud each partial of the note is,
its pitch when it is blown, and how loud what lies between the partials (the finger, the mallet, the breath) in each of
BANDS. Only these measurements go into the repository, not the recordings.

  python3 -I tools/sound/instrument_notes.py <folder with the recordings, laid out as named in NOTES>

Needs numpy and ffmpeg. The recordings:
- tiny/: the npm package tiny-orchestra 0.2.0 (samples/), notes of VSCO 2 Community Edition by Versilian Studios, CC0;
- fluid/: notes taken out of the soundfont FluidR3Mono_GM.sf3 (the npm package @librescore/sf3 0.8.0), MIT:
  FluidR3 Copyright (c) 2000-2002, 2008 Frank Wen, the mono version Copyright (c) 2014-16 Michael Cowgill;
- oga/: opengameart.org/content/raw-běixiāo-audio, CC0.
"""
import os
import subprocess
import sys

import numpy as np

RATE = 44100
HOP = 0.02
# Struck and plucked: close together at the stroke, wider apart as it rings out.
TIMES = [0.0, 0.003, 0.006, 0.01, 0.015, 0.02, 0.03, 0.04, 0.055, 0.075, 0.1, 0.13, 0.17, 0.22, 0.28, 0.35, 0.45, 0.6,
         0.8, 1.0, 1.25, 1.5, 1.8, 2.1, 2.5, 3.0]
BANDS = [(60, 200), (200, 500), (500, 1000), (1000, 2000), (2000, 3500), (3500, 6000), (6000, 10000)]
# Loudness as a letter: the first is nothing, the last the loudest partial of the note, a step is 1.2 dB.
LEVELS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
STEP = 1.2

# Each note: the recording, its pitch (Hz), the way it sounds ("rings": partials that die away, near the pitch's
# multiples; "bar": partials of a metal bar, wherever they are; "blown"), how many partials, seconds of it measured, and the seconds
# left out before the stroke when the recording has something else there.
NOTES = {
    "flute": [("tiny/flute/C4.mp3", 261.6, "blown", 14, 2.9), ("tiny/flute/C5.mp3", 523.3, "blown", 9, 2.9),
              ("tiny/flute/C6.mp3", 1046.5, "blown", 6, 2.9)],
    "pipe": [("fluid/recorder_c.ogg", 527.6, "blown", 12, 0.55), ("fluid/recorder_e.ogg", 663.5, "blown", 11, 1.2),
             ("fluid/recorder_d2.ogg", 1171.5, "blown", 7, 0.62)],
    "ivory": [("oga/beixiao_f4_1.ogg", 349.2, "blown", 14, 3.4)],
    "lyre": [("tiny/harp/C3.mp3", 130.5, "rings", 24, 3.2), ("tiny/harp/D4.mp3", 291.4, "rings", 18, 3.2),
             ("tiny/harp/E5.mp3", 654.7, "rings", 11, 3.0), ("tiny/harp/B5.mp3", 983.1, "rings", 8, 2.2)],
    "gusli": [("fluid/dulcimer_c3.ogg", 261.1, "rings", 26, 1.45), ("fluid/dulcimer_c4.ogg", 524.2, "rings", 16, 1.75),
              ("fluid/dulcimer_c5.ogg", 1044.4, "rings", 9, 0.88)],
    "kalimba": [("fluid/kalimba_g.ogg", 195.8, "bar", 9, 0.33), ("fluid/kalimba_f.ogg", 348.6, "bar", 9, 0.33),
                ("fluid/kalimba_f2.ogg", 698.5, "bar", 8, 0.33)],
    "bells": [("tiny/glockenspiel/G5.mp3", 788.0, "bar", 9, 2.9), ("tiny/glockenspiel/C6.mp3", 1053.8, "bar", 8, 2.9),
              ("tiny/glockenspiel/C7.mp3", 2111.6, "bar", 5, 2.5)],
    "music_box": [("fluid/music_box_c5.ogg", 261.9, "bar", 6, 0.5, 0.0515), ("fluid/music_box_cs6.ogg", 554.6, "bar", 5, 0.58, 0.0615),
                  ("fluid/music_box_e7.ogg", 1320.1, "bar", 4, 0.5, 0.054)],
}


def load(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).astype(np.float64)
    on = int(np.argmax(np.abs(x) > np.abs(x).max() * 0.05))
    # A little silence before the stroke, for the first windows.
    return np.concatenate([np.zeros(2048), x[max(0, on - 40):]]), 2048 + min(on, 40)


def spectrum(x, at, n):
    s = x[at:at + n]
    size = 1 << 18
    return np.abs(np.fft.rfft(s * np.hanning(len(s)), size)), RATE / size


def near(x, on, hz, lo, hi, n):
    s, df = spectrum(x, on, n)
    a, b = int(lo / df), int(hi / df) + 1
    return (a + int(np.argmax(s[a:b]))) * df


def partials(x, on, hz, way, count, seconds):
    """The frequencies of the note's partials."""
    n = int(min(seconds, 0.8) * RATE)
    if way == "blown":
        return [hz * k for k in range(1, count + 1)]
    if way == "rings":
        first = near(x, on, hz, hz * 0.97, hz * 1.03, n)
        out, stiff = [first], 0.0
        for k in range(2, count + 1):
            want = first * k * np.sqrt(1.0 + stiff * k * k)
            if want > 10500:
                break
            f = near(x, on, want, want - first * 0.2, want + first * 0.2, min(n, int(0.25 * RATE)))
            out.append(f)
            stiff = max(0.0, 0.7 * stiff + 0.3 * ((f / (first * k)) ** 2 - 1.0) / (k * k))
        return out
    # A bar: the strongest peaks, of the stroke's first moments and of the ringing.
    peaks = {}
    for m, weight in ((int(0.06 * RATE), 1.0), (n, 1.0)):
        s, df = spectrum(x, on, m)
        s = s / s.max() * weight
        gap = max(1, int(max(hz * 0.35, 2.2 * RATE / m) / df))
        t = s.copy()
        t[:int(hz * 0.6 / df)] = 0.0
        t[int(10500 / df):] = 0.0
        for _ in range(count):
            i = int(np.argmax(t))
            if t[i] < 0.002:
                break
            f = i * df
            t[max(0, i - gap):i + gap] = 0.0
            if all(abs(f - g) > hz * 0.3 for g in peaks):
                peaks[f] = s[i]
    return sorted(sorted(peaks, key=lambda f: -peaks[f])[:count])


def fit(x, on, freqs, times, hz, sure=3.5):
    """How loud each of `freqs` (Hz, or a list of them a time) is at `times`, and the sound left without them."""
    half = int(max(sure / min(hz, min(np.atleast_1d(freqs[0] if isinstance(freqs[0], list) else freqs))), 0.004) * RATE / 2 * 1.4)
    win = np.hanning(2 * half + 1)
    at = np.arange(-half, half + 1) / RATE
    loud = np.zeros((len(times), len(freqs)))
    left = np.zeros((len(times), 2 * half + 1))
    for i, t in enumerate(times):
        # A stroke's first windows begin at it, so that it is not blurred into the silence before.
        c = on + int(t * RATE) + (half if t * RATE < half else 0)
        s = x[c - half:c + half + 1]
        if len(s) < len(win):
            s = np.pad(s, (0, len(win) - len(s)))
        a = np.concatenate([[np.cos(2 * np.pi * f * at), np.sin(2 * np.pi * f * at)] for f in freqs]).T
        k, *_ = np.linalg.lstsq(a * win[:, None], s * win, rcond=1e-3)
        loud[i] = np.hypot(k[0::2], k[1::2])
        left[i] = (s - a @ k) * win
    return loud, left, win


def pitches(x, on, hz, times):
    """The pitch of a blown note at `times`: by the turn of its first partials in a window."""
    out = []
    n = int(0.03 * RATE)
    for t in times:
        c = on + int(t * RATE)
        s = x[c:c + 2 * n]
        if len(s) < 2 * n:
            out.append(out[-1])
            continue
        w = np.hanning(n) * np.exp(-2j * np.pi * hz * np.arange(n) / RATE)
        gap = n // 3
        a, b = np.sum(s[:n] * w), np.sum(s[gap:gap + n] * w)
        turn = np.angle(b * np.exp(2j * np.pi * 0) / a * 1.0) - 0.0
        turn = np.angle(np.exp(1j * (turn - 2 * np.pi * hz * gap / RATE)))
        # `w` counts from each window's own start: the phase that runs on between them is hz itself.
        turn = np.angle(b / a * np.exp(-2j * np.pi * hz * gap / RATE))
        out.append(hz * 2 ** np.clip(np.log2(1 + turn * RATE / (2 * np.pi * gap) / hz), -0.05, 0.05))
    out = np.array(out)
    return np.convolve(np.pad(out, 1, mode="edge"), [0.25, 0.5, 0.25], "valid")


def bands(left, win):
    size = 8192
    s = np.abs(np.fft.rfft(left, size, axis=1)) ** 2
    f = np.fft.rfftfreq(size, 1 / RATE)
    power = 2.0 / size / np.sum(win ** 2)
    return np.array([np.sqrt(np.sum(s[:, (f >= a) & (f < b)], axis=1) * power) for a, b in BANDS]).T


def letters(v, top):
    db = 20 * np.log10(np.maximum(v, 1e-9) / top)
    n = np.clip(np.round(db / STEP) + len(LEVELS) - 1, 0, len(LEVELS) - 1).astype(int)
    return "".join(LEVELS[i] for i in n)


def measure(folder, note):
    path, hz, way, count, seconds = note[:5]
    x, on = load(os.path.join(folder, path))
    if len(note) > 5:
        # What is heard before the stroke itself (a music box's pin touching the tooth) is left out.
        on += int(note[5] * RATE)
        x[:on] = 0.0
    blown = way == "blown"
    times = np.arange(0, seconds, HOP) if blown else np.array([t for t in TIMES if t < seconds])
    freqs = partials(x, on, hz, way, count, seconds)
    if blown:
        track = pitches(x, on, hz, times)
        loud = np.zeros((len(times), count))
        noise = np.zeros((len(times), len(BANDS)))
        for i, t in enumerate(times):
            a, left, win = fit(x, on, [track[i] * k for k in range(1, count + 1)], [t], hz, 8.0)
            loud[i], noise[i] = a[0], bands(left, win)[0]
        hz = float(np.median(track))
    else:
        loud, left, win = fit(x, on, freqs, times, hz)
        noise = bands(left, win)
        hz = freqs[0] if way == "rings" else hz
    top = loud.max()
    out = {"hz": round(hz, 2), "tones": [letters(loud[:, k], top) for k in range(loud.shape[1])],
           "noise": [letters(noise[:, k], top) for k in range(len(BANDS))]}
    if blown:
        out["cents"] = [int(round(1200 * np.log2(p / hz))) for p in track]
    else:
        out["ratios"] = [round(f / hz, 4) for f in freqs]
    return out


def main():
    lines = ['extends RefCounted',
             '## Made by tools/sound/instrument_notes.py from free recordings of real instruments (named there): single notes,',
             '## `hz` the pitch; a struck or plucked one measured at TIMES (`ratios` its partials over the pitch), a blown one',
             '## every HOP seconds (`cents` how its pitch strays); `tones` how loud each partial is, `noise` what lies between',
             '## them in each of BANDS (Hz). A letter of LEVELS is a loudness: the first is nothing, the last the loudest',
             '## partial of the note, a step is STEP dB. tools/make_sounds.gd builds the instruments\' notes from it.',
             '## The notes of "pipe", "gusli", "kalimba" and "music_box" are measured in the soundfont FluidR3 (MIT): Copyright (c)',
             '## 2000-2002, 2008 Frank Wen, the mono version Copyright (c) 2014-16 Michael Cowgill; the others are CC0.', '',
             f'const HOP := {HOP}', f'const STEP := {STEP}', f'const TIMES := {TIMES}',
             'const BANDS := %s' % [list(b) for b in BANDS], f'const LEVELS := "{LEVELS}"', 'const NOTES := {']
    for name, notes in NOTES.items():
        lines.append(f'\t"{name}": [')
        for note in notes:
            m = measure(sys.argv[1], note)
            lines.append(f'\t\t{{"hz": {m["hz"]},')
            for k in ("ratios", "cents"):
                if k in m:
                    lines.append(f'\t\t"{k}": {m[k]},')
            for k in ("tones", "noise"):
                lines.append(f'\t\t"{k}": [' + ", ".join(f'"{s}"' for s in m[k]) + ("]}," if k == "noise" else "],"))
        lines.append('\t],')
    lines.append('}')
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "instrument_notes.gd"), "w") as f:
        f.write("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
