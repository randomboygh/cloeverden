extends RefCounted
## The fields of `sounds` records (content_schema.gd).
const FIELDS := {
	"variants": {"type": "int", "min": 1, "default": 1},
	# A note of an instrument recorded at several pitches: the semitones of each variant's file over the note the
	# sound is named for; one played takes the nearest file (Score.pick).
	"pitches": {"type": "list", "of": "int", "least": 0, "min": -48, "max": 48, "default": []},
	"volume": {"type": "float", "min": 0.0, "max": 4.0, "default": 1.0},
	"loop": {"type": "bool", "default": false},
}
