#!/usr/bin/env python3
"""Measures steps, splashes, blows of tools, leaves, ice and a stream in free recordings (RECORDINGS) and writes tools/sound/step_sounds.gd, what
tools/make_sounds.gd builds the player's steps, strokes, splashes and work from (_heard_step). Only these measurements go into
the repository, not the recordings.

  python3 tools/sound/step_sounds.py <folder with the recordings, named as in CUTS, as mono 22050 Hz WAV>

A step has no pitch: it is measured as how loud each narrow band of frequencies is every HOP seconds, less the hush of
the recording. Water is measured in narrower bands, as its bubbles ring. Needs numpy.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bird_voices import RATE, letters, read  # noqa: E402

HOP = 0.004
# A long sound that flows on is measured less often.
HOPS = {"stream": 0.01}
# Bands to an octave, and the lowest and highest edge (Hz): what is trodden on, and water.
DRY = (3, 70, 10500)
WET = (6, 110, 10500)

# All are CC0 or in the public domain, which asks for no author's name.
RECORDINGS = {
    "fantozzi_*": 'opengameart.org, "Fantozzi\'s Footsteps (Grass/Sand & Stone)", CC0',
    "rpg_*": 'opengameart.org, "50 RPG sound effects" by Kenney, footstepNN, CC0',
    "tiny_*": 'opengameart.org, "Different steps on wood, stone, leaves, gravel and mud", CC0',
    "sfx_wood_*": 'opengameart.org, "100 CC0 SFX #2", footstep_wood_NN, CC0',
    "sand": 'opengameart.org, "Water Splash and sand footsteps", sand_footsteps, CC0',
    "snow_*": 'opengameart.org, "42 Snow and Gravel Footsteps", CC0',
    "splash_*": 'opengameart.org, "40 CC0 water / splash / slime SFX", splash_NN, CC0',
    "hit_*": 'opengameart.org, "75 CC0 breaking / falling / hit SFX", CC0',
    "tree": 'opengameart.org, "Tree chop, fall, thud", CC0',
    "rock_break": 'opengameart.org, "Breaking rock", CC0',
    "shovel": 'opengameart.org, "Shovel sound", CC0',
    "stream": 'npm game-sound-effects, opengameart/water_flow-2, CC0',
    "ice_*": 'opengameart.org, "Ice breaking/shattering", CC0',
    "leaves_*": 'opengameart.org, "20 rustles (dry leaves)" and, _step, "Different steps on wood, stone, leaves, gravel and mud", CC0',
    "mud_*": 'opengameart.org, "25 CC0 mud SFX", CC0',
    "bathtub": "commons.wikimedia.org/wiki/File:Bathtub_water_splashes.ogg, public domain",
}

# kind: [bands, [recording, from, seconds (0 the whole of it), what is below this (Hz) is the recorder's rumble], ...]
CUTS = {
    "grass": [DRY] + [["fantozzi_Sand" + n, 0, 0.3, 90] for n in ("L1", "R1", "L2", "R2", "L3", "R3")],
    "dirt": [DRY] + [["rpg_" + n, 0, 0.26, 60] for n in ("00", "01", "02", "05", "06", "08")],
    "stone": [DRY] + [["fantozzi_Stone" + n, 0, 0.3, 90] for n in ("L1", "R1", "L2", "R2", "L3", "R3")],
    "sand": [DRY] + [["sand", t, 0.34, 120] for t in (0.18, 0.84, 1.42, 2.02, 2.64, 3.24)],
    "snow": [DRY] + [["snow_" + n, 0, 0.44, 160] for n in ("01", "02", "03", "06", "08", "ice_05")],
    "wood": [DRY] + [["tiny_wood01", 0, 0, 75], ["tiny_wood02", 0, 0, 75], ["tiny_wood03", 0, 0, 75],
                     ["sfx_wood_01", 0, 0, 75], ["sfx_wood_02", 0, 0, 75], ["sfx_wood_04", 0, 0, 75]],
    "wade": [WET] + [["splash_" + n, 0, 0.5, 110] for n in ("02", "03", "08", "12", "13", "14")],
    "chop": [DRY, ["tree", 0, 0.5, 75], ["hit_wood_hit_01", 0, 0, 75], ["hit_wood_hit_03", 0, 0, 75], ["hit_wood_hit_02", 0, 0, 75]],
    "rock": [DRY, ["rock_break", 0, 0, 90], ["hit_hit_08", 0, 0, 75], ["hit_rock_hit_01", 0, 0, 75], ["hit_hit_03", 0, 0, 75]],
    "chips": [DRY] + [["hit_rock_falling_" + n, 0, 0, 150] for n in ("04", "06", "07", "08")],
    "shovel": [DRY, ["shovel", 0, 0.28, 160]],
    "soil": [DRY] + [["hit_" + n, 0, 0.45, 75] for n in ("falling_06", "breaking_03", "misc_03")],
    "ice": [DRY, ["ice_1", 0, 0.5, 90], ["ice_3", 0, 0.7, 90], ["ice_4", 0.1, 0.7, 90], ["ice_5", 0.3, 0.45, 90]],
    "rustle": [DRY, ["leaves_15", 0.08, 0.5, 220], ["leaves_16", 0.1, 0.5, 220], ["leaves_17", 0, 0.5, 220], ["leaves_18", 0.05, 0.5, 220]],
    "leaves": [DRY, ["leaves_step01", 0, 0.38, 160], ["leaves_step02", 0, 0.38, 160], ["leaves_10", 0, 0.38, 220], ["leaves_09", 0, 0.38, 220],
               ["leaves_17", 0.06, 0.38, 220], ["leaves_15", 0.12, 0.38, 220]],
    "mud": [DRY] + [["mud_" + n, 0, 0.42, 75] for n in ("02", "04", "08", "12", "13", "20")],
    "stream": [WET, ["stream", 0, 0, 110]],
    "water": [WET] + [["bathtub", t, 1.25, 110] for t in (3.48, 6.56, 12.28, 20.86, 25.0, 30.26, 37.5, 42.08)],
}


def bands(spec):
    count, lo, hi = spec
    n = int(round(np.log2(hi / lo) * count))
    return lo * (hi / lo) ** (np.arange(n + 1) / n)


def loudness(x, edges, hop):
    """How loud each band of `x` is every `hop` seconds (bands × moments)."""
    size = len(x) + RATE // 5
    f = np.fft.rfft(x, size)
    fr = np.fft.rfftfreq(size, 1 / RATE)
    n = int(hop * RATE)
    win = np.hanning(2 * n + 1)[1:-1]
    win /= win.sum()
    rows = []
    for lo, hi in zip(edges[:-1], edges[1:]):
        b = np.fft.irfft(np.where((fr >= lo) & (fr < hi), f, 0), size)[:len(x)]
        rows.append(np.convolve(b * b, win, "same")[::n])
    return np.array(rows)


def main():
    out = ["extends RefCounted",
           "## Made by tools/sound/step_sounds.py from free recordings of steps, splashes and blows: how loud each band between two EDGES (Hz)",
           "## is every HOP seconds, a letter of LEVELS each (a dB a letter, the last is the loudest moment of the sound).",
           "## tools/make_sounds.gd builds the steps, the strokes, the splashes and the work from it (_heard_step).",
           "", "const HOP := %s" % HOP, "## Those measured less often.",
           "const HOPS := {%s}" % ", ".join('"%s": %s' % h for h in HOPS.items()), "const EDGES := {"]
    for kind, (spec, *_) in CUTS.items():
        out.append('\t"%s": [%s],' % (kind, ", ".join("%d" % e for e in bands(spec))))
    out += ["}", "const SOUNDS := {"]
    for kind, (spec, *cuts) in CUTS.items():
        edges = bands(spec)
        hop = HOPS.get(kind, HOP)
        out.append('\t"%s": [' % kind)
        for name, start, long, rumble in cuts:
            x = read(os.path.join(sys.argv[1], name + ".wav"))
            power = loudness(x, edges, hop)
            # The hush of a long recording lies between its sounds; a single step is cut too close to have one.
            hush = np.percentile(power, 20, axis=1) * 2.0 if len(x) > 2 * RATE else np.percentile(power, 4, axis=1)
            power = np.maximum(power - hush[:, None], 0.0)
            power[edges[:-1] < rumble] = 0.0
            if kind == "stream":
                # A loop must have no moment that is known again: no plunge stands out of its band.
                power = np.minimum(power, 4.0 * np.median(power, axis=1)[:, None])
            a = int(start / hop)
            power = power[:, a:a + int(long / hop)] if long else power[:, a:]
            # From the moment the foot is heard: 30 dB under the loudest.
            whole = power.sum(0)
            heard = np.nonzero(whole > whole.max() * 1e-3)[0]
            power = power[:, max(heard[0] - 1, 0):heard[-1] + 1]
            loud = np.sqrt(power)
            out.append("\t\t[")
            out += ['\t\t\t"%s",' % letters(row, loud.max()) for row in loud]
            out.append("\t\t],")
            print(kind, name, start, "%.2f s" % (power.shape[1] * hop))
        out.append("\t],")
    out.append("}")
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "step_sounds.gd"), "w").write("\n".join(out) + "\n")


main()
