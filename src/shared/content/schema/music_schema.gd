extends RefCounted
## A theme of the music (src/client/audio/music_score.gd, music.gd plays it at its
## moment, by the id): a scale (semitones over the key), the keys a piece may be in, a
## beat's seconds (from, to), the chords' roots a bar each, the motif "degree:beats"
## ("-" a rest) and the notes that play it, how it is accompanied, the setting its moment
## plays from and its rest (see content/music/data/music.yaml).
const FIELDS := {
	"scale": {"type": "list", "of": "int", "least": 2, "min": 0, "max": 24, "default": [0, 2, 4, 7, 9]},
	"keys": {"type": "list", "of": "int", "least": 1, "min": -12, "max": 12, "default": [-5, -3, -2, 0]},
	"beat": {"type": "list", "of": "float", "len": 2, "min": 0.2, "max": 3.0, "default": [0.55, 0.7]},
	"chords": {"type": "list", "of": "int", "least": 1, "min": -12, "max": 24, "default": [0, 5, 9, 7]},
	"voice": {"type": "sound", "default": "note_pluck"},
	"answer": {"type": "sound", "default": ""},
	"bass": {"type": "sound", "default": "note_pluck"},
	"hold": {"type": "sound", "default": "pad"},
	"hold_level": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.35},
	"choir": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"sparkle": {"type": "sound", "default": ""},
	"sparkle_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"motif": {"type": "string", "default": ""},
	"phrases": {"type": "list", "of": "int", "len": 2, "min": 1, "max": 12, "default": [4, 6]},
	"rests": {"type": "float", "min": 0.0, "max": 0.9, "default": 0.25},
	"echo": {"type": "list", "of": "float", "min": 0.0, "max": 2.0, "default": []},
	"ritard": {"type": "float", "min": 0.5, "max": 2.0, "default": 1.0},
	# More motifs (one of `motif` and these a piece), each "[meter] [mode] | notes".
	"motifs": {"type": "list", "of": "string", "default": []},
	"meters": {"type": "list", "of": "enum", "values": ["4/4", "3/4", "6/8"], "least": 1, "default": ["4/4"]},
	"second": {"type": "sound", "default": ""},
	"second_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"strum": {"type": "sound", "default": ""},
	"strum_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"arp": {"type": "sound", "default": ""},
	"arp_chance": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"drum": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"drum_low": {"type": "sound", "default": "drum_boom"},
	"drum_high": {"type": "sound", "default": "drum_tap"},
	"drum_level": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.35},
	"modulate": {"type": "float", "min": 0.0, "max": 1.0, "default": 0.0},
	"shifts": {"type": "list", "of": "int", "least": 1, "min": -7, "max": 7, "default": [2, -3, -5]},
	# The setting «How often» from which its moment plays (0 rarely: always, 1 sometimes,
	# 2 often only), and minutes before that moment may come again (scaled by Music.RESTS).
	"tier": {"type": "int", "min": 0, "max": 2, "default": 1},
	"rest": {"type": "float", "min": 0.0, "max": 120.0, "default": 15.0},
}
