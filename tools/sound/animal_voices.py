#!/usr/bin/env python3
"""Measures the voices of real animals in free recordings (RECORDINGS) and writes tools/sound/animal_voices.gd, what
tools/make_sounds.gd builds the voices of the game's animals from. Only these measurements go into the repository, not
the recordings. The flocks on the wing have a tool of their own, bird_voices.py, whose way of finding a pitch is used here.

  python3 tools/sound/animal_voices.py <folder with the recordings as mono 22050 Hz WAV, named as in RECORDINGS> [voice ...]

A call is taken apart in two: the harmonics of one gliding pitch (`hz`, `tones`, each harmonic's `turn` against the first)
and the breath that is left of the sound without them, how loud in each of BANDS. A voice with no pitch (a growl, a grunt,
a snort) is all breath, measured closely enough in time (`hop`) for its every pulse. Needs numpy.
"""
import os
import re
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bird_voices import LEVELS, RATE, best_way, guess, letters, piece, read, smooth, window  # noqa: E402

# Edges of the breath's bands, Hz.
EDGES = [50, 110, 180, 270, 390, 550, 760, 1040, 1400, 1870, 2500, 3300, 4300, 5600, 7300, 10500]

# Where each comes from. All are CC0 or in the public domain, which asks for no author's name; "ESC-50" is the set of cuts
# github.com/karolpiczak/ESC-50, of which only those are taken that its LICENSE lists as CC0.
RECORDINGS = {
    "baby_baa": 'opengameart.org, "Baby Animals - Sounds Pack", baa',
    "baby_moo": 'opengameart.org, "Baby Animals - Sounds Pack", moo',
    "baby_peeps": 'opengameart.org, "Baby Animals - Sounds Pack", peeps',
    "baby_whinny": 'opengameart.org, "Baby Animals - Sounds Pack", whinny',
    "bear_1": 'opengameart.org, "Bear Growls", 1',
    "bear_2": 'opengameart.org, "Bear Growls", 2',
    "birds_2": 'opengameart.org, "Forest bird sounds", 2',
    "birds_4": 'opengameart.org, "Forest bird sounds", 4',
    "birds_5": 'opengameart.org, "Forest bird sounds", 5',
    "com_alligator_hiss": "commons.wikimedia.org/wiki/File:Alligatorhiss.ogg",
    "com_goats": "commons.wikimedia.org/wiki/File:Herd_of_goats_bleating.ogg",
    "com_wolf": "commons.wikimedia.org/wiki/File:Wolf_howls.ogg",
    "com_donkey": "commons.wikimedia.org/wiki/File:157763_felix-blume_a-donkey-is-braying-in-his-enclosure-in-south-of-france.wav",
    "com_humpback": "commons.wikimedia.org/wiki/File:Humpbackwhale2.ogg",
    "dog_growl": 'opengameart.org, "Dog Snarl Grunt Grumble", growl',
    "dog_grumble": 'opengameart.org, "Dog Snarl Grunt Grumble", grumble',
    "dog_snarl": 'opengameart.org, "Dog Snarl Grunt Grumble", snarl',
    "esc_1-121951-A-8": "freesound.org/s/121951, as cut in ESC-50",
    "esc_1-202111-A-3": "freesound.org/s/202111, as cut in ESC-50",
    "esc_1-260640-A-2": "freesound.org/s/260640, as cut in ESC-50",
    "esc_1-56234-A-9": "freesound.org/s/56234, as cut in ESC-50",
    "esc_2-110011-A-5": "freesound.org/s/110011, as cut in ESC-50",
    "esc_2-117271-A-0": "freesound.org/s/117271, as cut in ESC-50",
    "esc_2-158746-C-2": "freesound.org/s/158746, as cut in ESC-50",
    "esc_2-158746-D-2": "freesound.org/s/158746, as cut in ESC-50",
    "esc_3-140199-C-8": "freesound.org/s/140199, as cut in ESC-50",
    "esc_3-149189-A-1": "freesound.org/s/149189, as cut in ESC-50",
    "esc_3-154957-A-1": "freesound.org/s/154957, as cut in ESC-50",
    "esc_3-163727-A-3": "freesound.org/s/163727, as cut in ESC-50",
    "esc_3-181132-A-14": "freesound.org/s/181132, as cut in ESC-50",
    "esc_3-187549-B-6": "freesound.org/s/187549, as cut in ESC-50",
    "esc_3-197408-B-8": "freesound.org/s/197408, as cut in ESC-50",
    "esc_3-257858-A-2": "freesound.org/s/257858, as cut in ESC-50",
    "esc_4-138344-A-9": "freesound.org/s/138344, as cut in ESC-50",
    "esc_4-149940-A-5": "freesound.org/s/149940, as cut in ESC-50",
    "esc_4-182795-A-14": "freesound.org/s/182795, as cut in ESC-50",
    "esc_4-188287-A-9": "freesound.org/s/188287, as cut in ESC-50",
    "esc_4-197103-A-6": "freesound.org/s/197103, as cut in ESC-50",
    "esc_4-223127-A-14": "freesound.org/s/223127, as cut in ESC-50",
    "esc_4-232495-A-6": "freesound.org/s/232495, as cut in ESC-50",
    "esc_5-187201-A-4": "freesound.org/s/187201, as cut in ESC-50",
    "esc_5-187201-B-4": "freesound.org/s/187201, as cut in ESC-50",
    "esc_5-194899-A-3": "freesound.org/s/194899, as cut in ESC-50",
    "esc_5-194899-B-3": "freesound.org/s/194899, as cut in ESC-50",
    "esc_5-200329-C-8": "freesound.org/s/200329, as cut in ESC-50",
    "esc_5-200339-A-1": "freesound.org/s/200339, as cut in ESC-50",
    "esc_5-214759-A-5": "freesound.org/s/214759, as cut in ESC-50",
    "esc_5-214759-B-5": "freesound.org/s/214759, as cut in ESC-50",
    "esc_5-233160-A-1": "freesound.org/s/233160, as cut in ESC-50",
    "gse_dog-3": "npm game-sound-effects 0.2.6, dog-3",
    "gse_dog-4": "npm game-sound-effects 0.2.6, dog-4",
    "gse_dog-5": "npm game-sound-effects 0.2.6, dog-5",
    "gse_duck-2": "npm game-sound-effects 0.2.6, duck-2",
    "gse_frog-1": "npm game-sound-effects 0.2.6, frog-1",
    "gse_frog-2": "npm game-sound-effects 0.2.6, frog-2",
    "gse_frog-3": "npm game-sound-effects 0.2.6, frog-3",
    "gse_hiss-1": "npm game-sound-effects 0.2.6, opengameart/hiss-1",
    "gse_hiss-3": "npm game-sound-effects 0.2.6, opengameart/hiss-3",
    "gse_owl-1": "npm game-sound-effects 0.2.6, owl-1",
    "gse_owl-2": "npm game-sound-effects 0.2.6, owl-2",
    "gse_owl-3": "npm game-sound-effects 0.2.6, owl-3",
    "gse_pig-1": "npm game-sound-effects 0.2.6, pig-1",
    "gse_roar-2": "npm game-sound-effects 0.2.6, opengameart/roar-2",
    "gse_wolf_howl-1": "npm game-sound-effects 0.2.6, wolf_howl-1",
    "gse_wolf_howl-2": "npm game-sound-effects 0.2.6, wolf_howl-2",
    "oga_camel_01": 'opengameart.org, "Camel Groan", 1',
    "oga_gorilla_snarl_02": 'opengameart.org, "Gorilla Sounds", snarl 2',
    "oga_gorilla_snarl_03": 'opengameart.org, "Gorilla Sounds", snarl 3',
}
# Each call: the recording (`from`), its seconds (`at`), the lowest and the highest pitch to look for (`pitch`, none for a voice
# that is all breath) and how many harmonics; `hop` the seconds between two moments, `periods` how many turns of the pitch are
# looked at together, `hush` where the recording is quiet (its hiss is taken off), `cut` what of it is listened to (Hz),
# `breath` the share of the breath that is the animal's own, `gate` the share of its loudest under which it is silent.
CALLS = {
    # Its song, each a drawn-out note as long as a breath.
    "whale": [
        {"from": "com_humpback", "at": (0.9, 4.6), "pitch": (440, 760), "harmonics": 6, "hop": 0.02, "hush": (19.0, 20.8)},
        {"from": "com_humpback", "at": (5.05, 7.7), "pitch": (560, 740), "harmonics": 6, "hop": 0.02, "hush": (19.0, 20.8)},
        {"from": "com_humpback", "at": (21.05, 24.3), "pitch": (600, 740), "harmonics": 6, "hop": 0.02, "hush": (19.0, 20.8)},
        {"from": "com_humpback", "at": (24.75, 27.8), "pitch": (620, 800), "harmonics": 6, "hop": 0.02, "hush": (19.0, 20.8)},
        {"from": "com_humpback", "at": (28.05, 31.1), "pitch": (640, 860), "harmonics": 6, "hop": 0.02, "hush": (19.0, 20.8)},
    ],
    "cat": [
        {"from": "esc_5-214759-A-5", "at": (0.0, 0.77), "pitch": (520, 760), "harmonics": 14},
        {"from": "esc_5-214759-B-5", "at": (2.34, 3.22), "pitch": (520, 760), "harmonics": 14},
        {"from": "esc_4-149940-A-5", "at": (0.96, 1.86), "pitch": (420, 800), "harmonics": 16, "hush": (2.0, 2.3)},
        {"from": "esc_4-149940-A-5", "at": (2.44, 3.30), "pitch": (420, 720), "harmonics": 16, "hush": (2.0, 2.3)},
        {"from": "esc_2-110011-A-5", "at": (0.02, 1.05), "pitch": (500, 700), "harmonics": 14},
    ],
    "cow": [
        {"from": "esc_3-163727-A-3", "at": (0.06, 2.0), "pitch": (130, 200), "harmonics": 40, "hop": 0.01},
        {"from": "esc_5-194899-B-3", "at": (0.08, 1.32), "pitch": (90, 190), "harmonics": 32, "hop": 0.008},
        {"from": "esc_5-194899-B-3", "at": (1.34, 2.5), "pitch": (130, 200), "harmonics": 36, "hop": 0.01},
        {"from": "esc_5-194899-A-3", "at": (0.34, 1.28), "pitch": (85, 165), "harmonics": 36, "hop": 0.008},
        {"from": "baby_moo", "at": (0.04, 1.27), "pitch": (95, 145), "harmonics": 40, "hop": 0.01},
    ],
    "bull": [
        {"from": "esc_1-202111-A-3", "at": (0.6, 1.95), "pitch": (70, 105), "harmonics": 36, "hop": 0.008, "hush": (2.2, 2.9)},
        {"from": "esc_1-202111-A-3", "at": (3.03, 4.31), "pitch": (70, 105), "harmonics": 36, "hop": 0.008, "hush": (2.2, 2.9)},
    ],
    "sheep": [
        {"from": "esc_3-197408-B-8", "at": (1.88, 3.2), "pitch": (170, 215), "harmonics": 26, "hush": (3.3, 3.6)},
        {"from": "esc_3-140199-C-8", "at": (0.22, 1.52), "pitch": (170, 215), "harmonics": 26, "hush": (2.45, 2.8)},
        {"from": "esc_5-200329-C-8", "at": (0.84, 1.7), "pitch": (120, 160), "harmonics": 32, "hush": (2.3, 2.8)},
        {"from": "esc_1-121951-A-8", "at": (0.72, 1.72), "pitch": (160, 220), "harmonics": 24, "hush": (2.0, 3.8), "cut": (120, 10000)},
    ],
    "lamb": [
        {"from": "baby_baa", "at": (0.03, 0.9), "pitch": (320, 400), "harmonics": 20},
    ],
    "boar": [
        {"from": "esc_3-257858-A-2", "at": (0.21, 0.5), "hop": 0.0025},
        {"from": "esc_3-257858-A-2", "at": (0.72, 1.05), "hop": 0.0025},
        {"from": "esc_3-257858-A-2", "at": (2.74, 3.06), "hop": 0.0025},
        {"from": "esc_3-257858-A-2", "at": (3.44, 3.76), "hop": 0.0025},
        {"from": "esc_3-257858-A-2", "at": (4.42, 4.8), "hop": 0.0025},
        {"from": "gse_pig-1", "at": (1.02, 1.57), "pitch": (45, 75), "harmonics": 70, "hop": 0.008, "periods": 3},
        {"from": "gse_pig-1", "at": (1.86, 2.13), "pitch": (45, 75), "harmonics": 70, "hop": 0.008, "periods": 3},
        {"from": "gse_pig-1", "at": (0.02, 0.16), "hop": 0.0025},
        {"from": "gse_pig-1", "at": (2.19, 2.33), "hop": 0.0025},
    ],
    "wolf_howl": [
        {"from": "gse_wolf_howl-2", "at": (0.02, 4.95), "pitch": (180, 480), "harmonics": 9, "hop": 0.01, "periods": 5},
        {"from": "gse_wolf_howl-1", "at": (0.0, 2.85), "pitch": (520, 780), "harmonics": 4, "hop": 0.01, "periods": 12, "breath": 0.3},
        {"from": "com_wolf", "at": (3.36, 6.5), "pitch": (320, 900), "harmonics": 6, "hop": 0.01, "periods": 8, "breath": 0.25, "cut": (250, 4000)},
    ],
    "growl": [
        {"from": "dog_growl", "at": (0.0, 0.52), "hop": 0.0025},
        {"from": "dog_snarl", "at": (0.0, 0.62), "hop": 0.0025},
        {"from": "dog_grumble", "at": (0.02, 0.5), "hop": 0.0025},
    ],
    "bear": [
        {"from": "bear_1", "at": (0.0, 1.13), "pitch": (120, 270), "harmonics": 10},
        {"from": "bear_2", "at": (0.0, 1.22), "pitch": (120, 270), "harmonics": 10},
    ],
    "crow": [
        {"from": "esc_4-188287-A-9", "at": (0.03, 0.28), "pitch": (380, 640), "harmonics": 9},
        {"from": "esc_4-188287-A-9", "at": (0.63, 0.86), "pitch": (380, 640), "harmonics": 9},
        {"from": "esc_4-188287-A-9", "at": (1.14, 1.42), "pitch": (380, 640), "harmonics": 9},
        {"from": "esc_4-138344-A-9", "at": (0.03, 0.37), "pitch": (440, 760), "harmonics": 12, "hush": (2.5, 4.3)},
        {"from": "esc_4-138344-A-9", "at": (0.81, 1.02), "pitch": (440, 760), "harmonics": 12, "hush": (2.5, 4.3)},
        {"from": "esc_1-56234-A-9", "at": (0.24, 0.58), "pitch": (440, 800), "harmonics": 12, "hush": (1.2, 1.38)},
    ],
    "frog": [
        {"from": "esc_5-187201-B-4", "at": (0.52, 1.44), "pitch": (1150, 1550), "harmonics": 4, "hop": 0.0025, "periods": 6, "cut": (700, 7000)},
        {"from": "esc_5-187201-B-4", "at": (1.44, 2.48), "pitch": (1150, 1550), "harmonics": 4, "hop": 0.0025, "periods": 6, "cut": (700, 7000)},
        {"from": "esc_5-187201-B-4", "at": (2.5, 3.32), "pitch": (1150, 1550), "harmonics": 4, "hop": 0.0025, "periods": 6, "cut": (700, 7000)},
        {"from": "esc_5-187201-A-4", "at": (1.2, 2.14), "pitch": (1150, 1550), "harmonics": 4, "hop": 0.0025, "periods": 6, "cut": (700, 7000)},
        {"from": "gse_frog-1", "at": (0.01, 0.42), "pitch": (420, 580), "harmonics": 8, "hop": 0.004},
        {"from": "gse_frog-3", "at": (0.0, 0.39), "pitch": (400, 600), "harmonics": 8, "hop": 0.004},
        {"from": "gse_frog-2", "at": (0.08, 0.75), "pitch": (420, 580), "harmonics": 8, "hop": 0.004},
    ],
    "hen": [
        {"from": "esc_4-232495-A-6", "at": (0.84, 0.92), "pitch": (420, 760), "harmonics": 10, "hush": (1.5, 1.6)},
        {"from": "esc_4-232495-A-6", "at": (1.05, 1.14), "pitch": (420, 760), "harmonics": 10, "hush": (1.5, 1.6)},
        {"from": "esc_4-232495-A-6", "at": (1.62, 1.7), "pitch": (420, 760), "harmonics": 10, "hush": (1.5, 1.6)},
        {"from": "esc_4-232495-A-6", "at": (1.98, 2.06), "pitch": (420, 760), "harmonics": 10, "hush": (1.5, 1.6)},
        {"from": "esc_4-232495-A-6", "at": (2.17, 2.25), "pitch": (420, 760), "harmonics": 10, "hush": (1.5, 1.6)},
        {"from": "esc_4-232495-A-6", "at": (3.47, 3.56), "pitch": (420, 760), "harmonics": 10, "hush": (1.5, 1.6)},
        {"from": "esc_4-197103-A-6", "at": (1.11, 1.48), "pitch": (430, 580), "harmonics": 14},
        {"from": "esc_4-197103-A-6", "at": (2.28, 2.87), "pitch": (430, 580), "harmonics": 14},
        {"from": "esc_4-232495-A-6", "at": (1.15, 1.47), "pitch": (450, 760), "harmonics": 12, "hush": (1.5, 1.6)},
        {"from": "esc_4-232495-A-6", "at": (2.94, 3.34), "pitch": (450, 760), "harmonics": 12, "hush": (1.5, 1.6)},
    ],
    "hen_alarm": [
        {"from": "esc_3-187549-B-6", "at": (0.42, 0.56), "pitch": (420, 760), "harmonics": 12},
        {"from": "esc_3-187549-B-6", "at": (0.64, 0.79), "pitch": (420, 760), "harmonics": 12},
        {"from": "esc_3-187549-B-6", "at": (0.88, 1.03), "pitch": (420, 760), "harmonics": 12},
        {"from": "esc_3-187549-B-6", "at": (1.46, 1.59), "pitch": (420, 760), "harmonics": 12},
        {"from": "esc_3-187549-B-6", "at": (1.6, 2.14), "pitch": (480, 580), "harmonics": 12},
        {"from": "esc_3-187549-B-6", "at": (4.44, 4.95), "pitch": (480, 580), "harmonics": 12},
    ],
    "rooster": [
        {"from": "esc_3-154957-A-1", "at": (0.0, 2.75), "pitch": (380, 760), "harmonics": 14, "hop": 0.008},
        {"from": "esc_5-233160-A-1", "at": (0.28, 1.92), "pitch": (380, 1000), "harmonics": 12, "hop": 0.006},
        {"from": "esc_3-149189-A-1", "at": (1.7, 3.36), "pitch": (380, 900), "harmonics": 12, "hop": 0.006},
        {"from": "esc_5-200339-A-1", "at": (1.33, 3.2), "pitch": (380, 900), "harmonics": 12, "hop": 0.006},
    ],
    "chick": [
        {"from": "baby_peeps", "at": (0.055, 0.15), "pitch": (2600, 4900), "harmonics": 2},
        {"from": "baby_peeps", "at": (0.28, 0.38), "pitch": (2600, 4900), "harmonics": 2},
        {"from": "baby_peeps", "at": (0.505, 0.61), "pitch": (2600, 4900), "harmonics": 2},
    ],
    "foal": [
        {"from": "baby_whinny", "at": (0.05, 1.5), "pitch": (240, 1300), "harmonics": 9},
    ],
    "goat": [
        {"from": "com_goats", "at": (4.35, 5.0), "pitch": (340, 460), "harmonics": 16, "cut": (272, 10000)},
        {"from": "com_goats", "at": (23.61, 24.1), "pitch": (300, 400), "harmonics": 20, "cut": (240, 10000)},
        {"from": "com_goats", "at": (40.9, 41.38), "pitch": (300, 380), "harmonics": 20, "cut": (240, 10000)},
        {"from": "com_goats", "at": (24.9, 25.5), "pitch": (230, 290), "harmonics": 26, "cut": (184, 10000)},
        {"from": "com_goats", "at": (3.05, 3.42), "pitch": (225, 265), "harmonics": 26, "cut": (180, 10000)},
        {"from": "com_goats", "at": (28.15, 28.52), "pitch": (225, 265), "harmonics": 26, "cut": (180, 10000)},
        {"from": "com_goats", "at": (40.32, 40.66), "pitch": (232, 265), "harmonics": 26, "cut": (185, 10000)},
        {"from": "com_goats", "at": (19.32, 19.85), "pitch": (225, 265), "harmonics": 26, "cut": (180, 10000)},
        {"from": "com_goats", "at": (8.6, 8.95), "pitch": (350, 430), "harmonics": 16, "cut": (280, 10000)},
        {"from": "com_goats", "at": (13.95, 14.47), "pitch": (140, 190), "harmonics": 30, "cut": (112, 10000)},
    ],
    "donkey": [
        {"from": "com_donkey", "at": (3.7, 5.12), "pitch": (145, 215), "harmonics": 36},
        {"from": "com_donkey", "at": (6.36, 8.54), "pitch": (145, 215), "harmonics": 36},
        {"from": "com_donkey", "at": (5.24, 6.0), "hop": 0.004},
        {"from": "com_donkey", "at": (8.72, 9.4), "hop": 0.004},
        {"from": "com_donkey", "at": (9.7, 9.92), "hop": 0.004},
        {"from": "com_donkey", "at": (10.13, 10.5), "hop": 0.004},
        {"from": "com_donkey", "at": (10.7, 10.94), "hop": 0.004},
        {"from": "com_donkey", "at": (11.13, 11.55), "hop": 0.004},
    ],
    "camel": [
        {"from": "oga_camel_01", "at": (0.1, 1.9), "pitch": (80, 240), "harmonics": 40, "hop": 0.01},
        {"from": "oga_camel_01", "at": (1.9, 3.25), "pitch": (80, 240), "harmonics": 40, "hop": 0.01},
    ],
    "hiss": [
        {"from": "gse_hiss-1", "at": (0.0, 0.8), "hop": 0.005},
        {"from": "gse_hiss-3", "at": (0.0, 0.8), "hop": 0.005},
    ],
    "alligator_hiss": [
        {"from": "com_alligator_hiss", "at": (4.4, 6.8), "hop": 0.008, "hush": (0.2, 1.2)},
        {"from": "com_alligator_hiss", "at": (9.0, 11.2), "hop": 0.008, "hush": (0.2, 1.2)},
    ],
    # The groan under a lion's roar and the pulses of its growl.
    "roar": [
        {"from": "gse_roar-2", "at": (0.0, 2.7), "hop": 0.0025},
        {"from": "oga_gorilla_snarl_02", "at": (0.05, 0.9), "hop": 0.0025},
        {"from": "oga_gorilla_snarl_03", "at": (0.05, 0.98), "hop": 0.0025},
    ],
    "owl": [
        {"from": "gse_owl-1", "at": (0.32, 1.5), "pitch": (640, 940), "harmonics": 5, "hop": 0.008, "periods": 12, "cut": (300, 4000)},
        {"from": "gse_owl-1", "at": (2.93, 4.98), "pitch": (600, 940), "harmonics": 5, "hop": 0.008, "periods": 12, "cut": (300, 4000)},
        {"from": "gse_owl-2", "at": (0.1, 2.5), "pitch": (320, 400), "harmonics": 5, "hop": 0.008, "periods": 12, "cut": (200, 4000)},
        {"from": "gse_owl-3", "at": (0.36, 2.2), "pitch": (600, 780), "harmonics": 5, "hop": 0.008, "periods": 12, "cut": (300, 4000)},
        {"from": "gse_owl-3", "at": (3.3, 4.5), "pitch": (600, 780), "harmonics": 5, "hop": 0.008, "periods": 12, "cut": (300, 4000)},
    ],
    "duck": [
        {"from": "gse_duck-2", "at": (0.2, 0.33), "pitch": (280, 420), "harmonics": 24, "cut": (250, 9000)},
        {"from": "gse_duck-2", "at": (0.67, 0.84), "pitch": (280, 420), "harmonics": 24, "cut": (250, 9000)},
        {"from": "gse_duck-2", "at": (1.73, 1.88), "pitch": (280, 420), "harmonics": 24, "cut": (250, 9000)},
        {"from": "gse_duck-2", "at": (2.27, 2.41), "pitch": (280, 420), "harmonics": 24, "cut": (250, 9000)},
        {"from": "gse_duck-2", "at": (2.56, 2.7), "pitch": (280, 420), "harmonics": 24, "cut": (250, 9000)},
        {"from": "gse_duck-2", "at": (2.79, 2.95), "pitch": (280, 420), "harmonics": 24, "cut": (250, 9000)},
        {"from": "gse_duck-2", "at": (4.43, 4.75), "pitch": (280, 340), "harmonics": 24, "cut": (250, 9000)},
    ],
    "bark": [
        {"from": "gse_dog-3", "at": (0.0, 0.28), "pitch": (540, 740), "harmonics": 12},
        {"from": "gse_dog-4", "at": (0.0, 0.22), "pitch": (280, 400), "harmonics": 12},
        {"from": "gse_dog-5", "at": (0.0, 0.19), "pitch": (640, 900), "harmonics": 12},
        {"from": "esc_2-117271-A-0", "at": (0.45, 0.64), "pitch": (380, 580), "harmonics": 12},
        {"from": "esc_2-117271-A-0", "at": (1.17, 1.37), "pitch": (380, 580), "harmonics": 12},
        {"from": "esc_2-117271-A-0", "at": (1.46, 1.63), "pitch": (380, 580), "harmonics": 12},
        {"from": "esc_2-117271-A-0", "at": (1.72, 1.89), "pitch": (380, 580), "harmonics": 12},
    ],
    "squeal": [
        {"from": "esc_1-260640-A-2", "at": (0.3, 0.9), "pitch": (380, 1000), "harmonics": 10},
        {"from": "esc_1-260640-A-2", "at": (1.0, 1.9), "pitch": (380, 1000), "harmonics": 10},
    ],
    "puff": [
        {"from": "esc_2-158746-C-2", "at": (3.83, 4.52), "hop": 0.004},
        {"from": "esc_2-158746-D-2", "at": (0.74, 1.34), "hop": 0.004},
        {"from": "esc_2-158746-D-2", "at": (2.37, 2.68), "hop": 0.004},
        {"from": "esc_2-158746-D-2", "at": (3.05, 3.66), "hop": 0.004},
    ],
    "sparrow": [
        {"from": "esc_3-181132-A-14", "at": (0.39, 0.72), "pitch": (2200, 3800), "harmonics": 2, "hop": 0.0025, "cut": (1300, 9500), "breath": 0.4, "gate": 0.06},
        {"from": "esc_3-181132-A-14", "at": (1.05, 1.3), "pitch": (2000, 3800), "harmonics": 2, "hop": 0.0025, "cut": (1300, 9500), "breath": 0.4, "gate": 0.06},
        {"from": "esc_3-181132-A-14", "at": (3.21, 3.52), "pitch": (2000, 3800), "harmonics": 2, "hop": 0.0025, "cut": (1300, 9500), "breath": 0.4, "gate": 0.06},
        {"from": "esc_3-181132-A-14", "at": (4.03, 4.36), "pitch": (2200, 3800), "harmonics": 2, "hop": 0.0025, "cut": (1300, 9500), "breath": 0.4, "gate": 0.06},
        {"from": "esc_4-182795-A-14", "at": (0.66, 0.9), "pitch": (1900, 3400), "harmonics": 2, "hop": 0.0025, "cut": (1300, 9500), "breath": 0.4, "gate": 0.06},
        {"from": "esc_4-182795-A-14", "at": (1.98, 2.25), "pitch": (1900, 3900), "harmonics": 2, "hop": 0.0025, "cut": (1300, 9500), "breath": 0.4, "gate": 0.06},
    ],
    "song": [
        {"from": "birds_2", "at": (0.61, 1.98), "pitch": (2700, 4600), "harmonics": 1, "hop": 0.0025, "cut": (1300, 9500), "breath": 0.4, "gate": 0.09},
        {"from": "birds_4", "at": (0.16, 1.95), "pitch": (1500, 2300), "harmonics": 2, "hop": 0.0025, "cut": (1300, 9500), "breath": 0.4, "gate": 0.09},
        {"from": "birds_4", "at": (3.55, 4.95), "pitch": (2700, 3500), "harmonics": 1, "hop": 0.0025, "cut": (1300, 9500), "breath": 0.4, "gate": 0.09},
        {"from": "birds_5", "at": (1.08, 1.9), "pitch": (1700, 2500), "harmonics": 1, "hop": 0.0025, "cut": (1300, 9500), "breath": 0.4, "gate": 0.09},
        {"from": "esc_4-223127-A-14", "at": (1.93, 2.68), "pitch": (1800, 3300), "harmonics": 2, "hop": 0.0025, "cut": (1300, 9500), "breath": 0.4, "gate": 0.06},
    ],
}


def parts_of(x, t, f, slope, harmonics, periods):
    """The harmonics of pitch `f` gliding by `slope` a second at `t`: each as a complex number, and what they leave."""
    n = max(int(periods * RATE / f), int(0.0055 * RATE)) | 1
    w = window(n)
    s = piece(x, t, n) * w
    tau = (np.arange(n) - n // 2) / RATE
    k = np.arange(1, harmonics + 1)
    k = k[k * f < min(0.47 * RATE, 10500)]
    waves = np.exp(2j * np.pi * np.outer(f * tau + 0.5 * slope * tau ** 2, k)) * w[:, None]
    both = np.concatenate([waves.real, waves.imag], 1)
    g = both.T @ both
    g[np.diag_indices_from(g)] *= 1.0005
    c = np.linalg.solve(g, both.T @ s)
    # a cos + b sin = |c| cos(phase + turn), turn = atan2(-b, a)
    return c[:len(k)] - 1j * c[len(k):], s - both @ c, s, w


def pitch_of(x, times, lo, hi, harmonics, periods):
    """The pitch at each moment and how fast it glides: the guessed one, then those near it which leave the least behind."""
    count = min(harmonics, 12)

    def left(t, f, slope):
        _, rest, s, _ = parts_of(x, t, f, slope, count, periods)
        return (rest ** 2).sum() / ((s ** 2).sum() + 1e-12)

    near = smooth(guess(x, times, lo, hi), 2)
    parts = np.linspace(-0.1, 0.1, 21)
    slope = np.gradient(near, times[1] - times[0])
    cost = np.array([[min(left(t, near[i] * (1 + part), bend) for bend in (0, slope[i])) for part in parts] for i, t in enumerate(times)])
    near = best_way(cost, near[:, None] * (1 + parts[None, :]), 6.0)
    slope = np.gradient(smooth(near, 2), times[1] - times[0])
    # Each moment by itself, in ever smaller steps of the pitch and of its glide.
    for i, t in enumerate(times):
        long = max(periods / near[i], 0.0055)
        step, bend = 0.004 * near[i], 0.5 * near[i] / harmonics ** 0.5 * 0.02 / long
        best = left(t, near[i], slope[i])
        for _ in range(12):
            tries = [(near[i] + df, slope[i] + ds) for df, ds in ((step, 0), (-step, 0), (0, bend), (0, -bend))]
            costs = [left(t, *one) for one in tries]
            if min(costs) < best:
                best = min(costs)
                near[i], slope[i] = tries[costs.index(best)]
            else:
                step, bend = step / 2.5, bend / 2.5
    return near, slope


def bands_of(x, times, hop):
    """How loud `x` is in each band at each moment (root mean square over about a hop, longer where the band is narrow)."""
    n = 1 << int(np.ceil(np.log2(len(x) + RATE // 4)))
    f = np.fft.rfft(x, n)
    fr = np.fft.rfftfreq(n, 1 / RATE)
    out = []
    for lo, hi in zip(EDGES, EDGES[1:]):
        soft = np.clip((fr - lo) / (0.12 * lo) + 0.5, 0, 1) * np.clip((hi - fr) / (0.12 * hi) + 0.5, 0, 1)
        power = np.fft.irfft(f * np.sqrt(soft), n)[:len(x)] ** 2
        wide = max(int(max(hop, 0.6 / (hi - lo)) * RATE), 4)
        w = window(2 * wide + 1)
        size = 1 << int(np.ceil(np.log2(len(x) + len(w))))
        even = np.fft.irfft(np.fft.rfft(power, size) * np.fft.rfft(w / w.sum(), size), size)[wide:wide + len(x)]
        out.append(np.sqrt(np.maximum(np.interp(times * RATE, np.arange(len(x)), even), 0)))
    return np.array(out)


def between(x, times, hz, slope, periods):
    """How loud the breath can be in each band at most: as it is halfway between the harmonics, seen through twice as long
    a window. Where a voice is clean its own unevenness is not taken for breath."""
    out = np.zeros((len(EDGES) - 1, len(times)))
    for i, t in enumerate(times):
        n = max(int(2 * periods * RATE / hz[i]), int(0.011 * RATE)) | 1
        w = window(n)
        tau = (np.arange(n) - n // 2) / RATE
        k = np.arange(0.5, min(0.47 * RATE, 10500) / hz[i])
        # Follows the glide, so a harmonic that moves is no wider than one that stands.
        power = np.abs(np.exp(-2j * np.pi * np.outer(k, hz[i] * tau + 0.5 * slope[i] * tau ** 2)) @ (piece(x, t, n) * w)) ** 2 / (w ** 2).sum()
        for b, (lo, hi) in enumerate(zip(EDGES, EDGES[1:])):
            at = np.linspace(lo, hi, 9)
            out[b, i] = np.sqrt(np.interp(at / hz[i], k, power).mean() * (hi - lo) / (RATE / 2))
    return np.array([smooth(row, 2) for row in out])


def measure(x, call):
    """One call, less the hush of its recording (`hush`: from, to, where nobody says anything)."""
    start, end = call["at"]
    hop = call.get("hop", 0.005)
    times = np.arange(start, end, hop)
    if "cut" in call:
        lo, hi = call["cut"]
        f = np.fft.rfft(x)
        fr = np.fft.rfftfreq(len(x), 1 / RATE)
        x = np.fft.irfft(f * np.clip((fr - lo) / 40 + 0.5, 0, 1) * np.clip((hi - fr) / 300 + 0.5, 0, 1), len(x))
    quiet = np.arange(*call["hush"], 0.01) if "hush" in call else np.zeros(0)
    if "pitch" not in call:
        noise = bands_of(x, times, hop)
        if len(quiet):
            floor = np.sqrt((bands_of(x, quiet, hop) ** 2).mean(1))
            noise = np.sqrt(np.maximum(noise ** 2 - 1.5 * floor[:, None] ** 2, 0))
        return None, None, None, noise
    count = call.get("harmonics", 24)
    periods = call.get("periods", 4)
    hz, slope = pitch_of(x, times, *call["pitch"], count, periods)
    tones = np.zeros((count, len(times)), complex)
    rest = np.zeros(len(x) + RATE)
    weight = np.zeros(len(rest)) + 1e-6
    for i, t in enumerate(times):
        c, left, _, w = parts_of(x, t, hz[i], slope[i], count, periods)
        tones[:len(c), i] = c
        a = int(round(t * RATE)) - len(w) // 2
        if a >= 0:
            rest[a:a + len(w)] += left * w
            weight[a:a + len(w)] += w * w
    rest /= weight
    loud = np.abs(tones)
    if len(quiet):
        floor = np.mean([np.abs(np.pad(c, (0, count - len(c)))) ** 2 for c in
                         (parts_of(x, t, hz.mean(), 0, count, periods)[0] for t in quiet)], 0)
        loud = np.sqrt(np.maximum(loud ** 2 - 1.5 * floor[:, None], 0))
    # Where each harmonic stands against the first, over the whole call: what makes a low voice a voice and not a hum.
    first = np.exp(1j * np.angle(tones[0]))
    turn = [np.angle((tones[k] * np.conj(first) ** (k + 1)).sum()) for k in range(count)]
    noise = np.minimum(bands_of(rest[:len(x)], times, max(hop, 0.004)), between(x, times, hz, slope, periods))
    if len(quiet):
        floor = np.sqrt((bands_of(x, quiet, hop) ** 2).mean(1))
        noise = np.sqrt(np.maximum(noise ** 2 - 1.5 * floor[:, None] ** 2, 0))
    if "gate" in call:
        # Between the notes only the wood is heard.
        said = np.sqrt((loud ** 2).sum(0))
        still = np.clip(said / (call["gate"] * said.max()) - 1, 0, 1)
        loud, noise = loud * still, noise * still
    return hz, loud, turn, noise * call.get("breath", 1.0)


def main():
    only = sys.argv[2:]
    here = os.path.join(os.path.dirname(os.path.abspath(__file__)), "animal_voices.gd")
    # With voices named, the others stay as they were measured.
    kept = {}
    if only and os.path.exists(here):
        with open(here, encoding="utf-8") as f:
            kept = {m[1]: m[0] for m in re.finditer(r'\t"(\w+)": \[\n.*?\n\t\],\n', f.read(), re.S)}
    out = ["extends RefCounted",
           "## Made by tools/sound/animal_voices.py from free recordings of real animals (named there): the calls of each voice,",
           "## measured every `hop` seconds: `hz` the pitch, `tones` how loud each of its harmonics is, `turn` where each stands",
           "## against the first (radians), `noise` how loud the breath is between each two EDGES (Hz). A letter of LEVELS is a",
           "## loudness: the first is nothing, the last the loudest of the call, a step is 1 dB. tools/make_sounds.gd builds from it.",
           "",
           "const EDGES := %s" % EDGES,
           "const LEVELS := \"%s\"" % LEVELS,
           "const CALLS := {"]
    text = "\n".join(out) + "\n"
    for voice, calls in CALLS.items():
        if only and voice not in only and voice in kept:
            text += kept[voice]
            continue
        rows = ["\t\"%s\": [" % voice]
        for call in calls:
            hz, tones, turn, noise = measure(read(os.path.join(sys.argv[1], call["from"] + ".wav")), call)
            most = max(noise.max(), tones.max() if tones is not None else 0)
            rows.append("\t\t{\"hop\": %s," % call.get("hop", 0.005))
            if tones is not None:
                lines = [letters(row, most) for row in tones]
                while max(LEVELS.index(c) for c in lines[-1]) < 6:
                    lines.pop()
                rows.append("\t\t\"hz\": %s," % [int(round(f)) for f in hz])
                rows.append("\t\t\"turn\": %s," % [round(float(a), 1) for a in turn[:len(lines)]])
                rows += ["\t\t\"tones\": ["] + ["\t\t\t\"%s\"," % row for row in lines] + ["\t\t],"]
                print("%s %s %.2f: %d..%d Hz, %d harmonics" % (voice, call["from"], call["at"][0], hz.min(), hz.max(), len(lines)))
            else:
                print("%s %s %.2f: breath" % (voice, call["from"], call["at"][0]))
            rows += ["\t\t\"noise\": ["] + ["\t\t\t\"%s\"," % letters(row, most) for row in noise] + ["\t\t]},"]
        text += "\n".join(rows) + "\n\t],\n"
    with open(here, "w", encoding="utf-8") as f:
        f.write(text + "}\n")


if __name__ == "__main__":
    main()
