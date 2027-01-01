extends RefCounted
## A melody every new character finds in its music window's slots (Music.presets, decision 210), in the
## order loaded, at most Melody.MOST_MELODIES of them: its pace (seconds a step) and its tracks written as
## Melody.parse reads them ("row:length", "row+row:length" a chord, "-:length" a rest). The
## title is a translation key.
const FIELDS := {
	"beat": {"type": "float", "min": 0.1, "max": 0.6, "default": 0.25},
	"main": {"type": "string", "default": ""},
	"pipe": {"type": "string", "default": ""},
	"gusli": {"type": "string", "default": ""},
	"drum": {"type": "string", "default": ""},
	"flute": {"type": "string", "default": ""},
	"kalimba": {"type": "string", "default": ""},
	"lyre": {"type": "string", "default": ""},
	"bells": {"type": "string", "default": ""},
}
