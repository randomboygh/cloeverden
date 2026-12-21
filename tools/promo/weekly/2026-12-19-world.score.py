# Composes tools/promo/weekly/2026-12-19-world.score.yaml: a section a scene (12 steps, 2.7 s), the map's 40.
# python3 tools/promo/weekly/2026-12-19-world.score.py tools/promo/weekly/2026-12-19-world.score.yaml
import sys
S = 12
SCENES = ["tundra", "taiga", "swamp", "birch", "glacier", "alpine", "lake", "crystal", "cliffs", "maple", "rapids", "canyon", "beach", "desert", "oasis", "salt", "redrocks", "savanna", "volcano", "jungle", "reef"]
LAST = 40
CH = {"I": [0, 2, 4], "IV": [3, 5, 7], "V": [4, 6, 8], "vi": [5, 7, 9], "ii": [1, 3, 5], "iii": [2, 4, 6]}
A = "2:2 4:2 7:2 6:3 5:1 4:2"
B = "7:2 6:2 4:2 5:4 -:2"
C = "4:2 5:1 6:1 7:2 9:4 7:2"
A_low = "-5:2 -3:2 0:2 -1:3 -2:1 -3:2"
A_min = "2:2 4:2 7:2 5:3 4:1 2b:2"
A_hi = "9:2 11:2 14:2 13:3 12:1 11:2"
D = "4:2 3:1 2:1 1:2 4:4 -:2"   # desert answer
tracks = {}

def put(track, sec, text):
    tracks.setdefault(track, {})[sec] = text

def bass(chords, octave_rows=-7):
    out = []
    for c in chords:
        r = CH[c][0] + octave_rows
        out.append(f"{r}:6")
    return " ".join(out)

def waltz(chords):
    # Root on 1, the chord on 2 and 3, two bars.
    out = []
    for c in chords:
        a, b, d = CH[c]
        out.append(f"{a - 7}:2 {b}+{d}?:2 {b}+{d}?:2")
    return " ".join(out)

def arp(chords, up=7):
    out = []
    for c in chords:
        a, b, d = (x + up for x in CH[c])
        out.append(f"{a}?:1 {b}?:1 {d}?:1 {b}?:1 {a + 7}?:1 {d}?:1")
    return " ".join(out)

def hold(chords):
    return " ".join(f"{CH[c][0]}:6" for c in chords)

def drum(pattern):
    return pattern

prog = {"birch": ["I", "V"], "maple": ["IV", "I"], "swamp": ["vi", "IV"], "lake": ["I", "V"], "rapids": ["IV", "V"], "cliffs": ["ii", "V"],
        "volcano": ["vi", "V"], "crystal": ["IV", "I"], "alpine": ["I", "IV"], "glacier": ["vi", "IV"], "taiga": ["I", "V"],
        "tundra": ["IV", "I"], "canyon": ["vi", "V"], "desert": ["vi", "V"], "savanna": ["I", "IV"],
        "jungle": ["vi", "IV"], "beach": ["IV", "V"], "reef": ["I", "I"],
        "waterfall": ["IV", "I"], "oasis": ["I", "IV"], "salt": ["ii", "V"], "redrocks": ["vi", "V"]}
for i, n in enumerate(SCENES):
    p = prog[n]
    put("pluck", i, waltz(p) if n not in ("crystal", "glacier", "reef", "swamp", "salt") else bass(p))
lead = {"birch": ("flute", A), "maple": ("flute", B), "swamp": ("flute_low", A_low), "lake": ("flute", C),
        "rapids": ("flute", A), "cliffs": ("pipe", B), "volcano": ("choir", "5:6 4:6"), "crystal": ("bell", A_hi), "alpine": ("pipe", A),
        "glacier": ("bell", "14:6 13:3 11:3"), "taiga": ("pipe", B), "tundra": ("flute", C), "canyon": ("gusli", A_min),
        "desert": ("flute", A_min), "savanna": ("pipe", C), "jungle": ("kalimba", A_hi),
        "beach": ("flute", C), "reef": ("bell", A_hi),
        "waterfall": ("flute", C), "oasis": ("kalimba", A), "salt": ("bell", "14:6 13:3 11:3"), "redrocks": ("pipe", D)}
for i, n in enumerate(SCENES):
    t, text = lead[n]
    put(t, i, text)
for i, n in enumerate(SCENES):
    p = prog[n]
    if n in ("maple", "lake", "savanna", "beach", "reef", "crystal"):
        put("kalimba", i, arp(p))
    # The pad holds the chord's root under every scene (a held voice glides on, it has no rests).
    put("pad", i, hold(p))
    if n in ("volcano",):
        put("boom", i, "-7:6 -7:6")
    if n in ("canyon", "desert", "oasis", "redrocks", "savanna", "jungle"):
        put("tap", i, "0:2 0?:1 0?:1 0:2 0:2 0?:1 0?:1 0:2")
    if n in ("rapids", "waterfall"):
        put("gusli", i, arp(p, 0))
# The map: the theme whole, with all the voices, a chord to close.
m = len(SCENES)
put("flute", m, A + " " + C + " 7:16")
put("pipe", m, "-:12 " + C + " 7:16")
put("pluck", m, waltz(["I", "V"]) + " " + waltz(["IV", "I"]) + " 0:16")
put("choir", m, "0+2+4:6 4+6+8:6 3+5+7:6 0+2+4:6 0+2+4:16")
put("kalimba", m, arp(["I", "V"]) + " " + arp(["IV", "I"]) + " 14?:16")
put("boom", m, "-7:12 -7:12 -7!:16")
put("pad", m, "0:6 4:6 3:6 0:6 0:16")
put("bell", m, "-:24 14:16")

SOUND = {"flute": ("note_flute", {}), "flute_low": ("note_flute", {"octave": -1}), "pipe": ("pipe_note", {}),
         "bell": ("note_bell", {}), "choir": ("note_choir", {}), "gusli": ("gusli_note", {}), "kalimba": ("note_kalimba", {}),
         "pluck": ("note_pluck", {}), "pad": ("pad", {"held": True}), "boom": ("drum_boom", {}), "tap": ("drum_tap", {})}
LOUD = {"flute": 0.55, "flute_low": 0.5, "pipe": 0.5, "bell": 0.5, "choir": 0.35, "gusli": 0.5, "kalimba": 0.4,
        "pluck": 0.45, "pad": 0.25, "boom": 0.5, "tap": 0.35}
CUT = {"flute", "flute_low", "pipe"}

def length(text):
    return sum(int(t.split(":")[1]) for t in text.split())

lens = [S] * len(SCENES) + [LAST]
out = ["# The music of the video «A world without an edge» (2026-12-19-world.json), written out note by note and",
       "# played with the game's own notes by tools/music_preview.gd --score (made by a script, its idea here):",
       "# a walking waltz in D, 3/4, two bars a scene (12 steps, 2.7 s); the theme rises like a first step out.",
       "# The voice follows the land: flute in the home woods, a low flute over a pad in the swamp, kalimba",
       "# ripples on the lake, a drum and the choir at the volcano, bells in the crystal cave and on the ice,",
       "# the pipe on the heights, the choir's pad in the cold, gusli and drum taps over the dry lands (minor),",
       "# kalimba in the jungle and on the sea. The map: the theme whole with every voice, a chord to close.",
       "step: 0.225", "key: 2", "lead: 0.0", "tail: 3.0", "echo: [0.3, 0.18]",
       "sections: [" + ", ".join(str(x) for x in lens) + "]", "tracks:"]
for name, secs in tracks.items():
    snd, more = SOUND[name]
    out.append(f"  - sound: {snd}")
    for k, v in more.items():
        out.append(f"    {k}: {str(v).lower()}")
    out.append(f"    loud: {LOUD[name]}")
    if name in CUT:
        out.append("    cut: true")
    out.append("    notes:")
    for i, L in enumerate(lens):
        text = secs.get(i, f"-:{L}")
        if length(text) != L:
            sys.exit(f"{name} section {i}: {length(text)} != {L}: {text}")
        out.append(f'      - "{text}"')
open(sys.argv[1], "w").write("\n".join(out) + "\n")
