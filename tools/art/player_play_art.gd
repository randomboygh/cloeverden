extends RefCounted
## Playing an instrument (decision 210, Music): the pipe at the mouth in both hands, the
## fingers moving; a frame drum in the left hand at the chest, the right striking it; gusli
## hung at the belly, both hands plucking. Two frames for each drawn direction
## (PlayerArt.VIEW), the west ones mirrored, standing; an item's `play_anim` names its animation
## (player.yaml play_pipe, play_drum, play_gusli), played as a gesture while its music goes
## on (Gestures.of). The user's pick of 2026-12-14 (draft 1 of the library's
## cloeverden-builds/character/anim/play-poses-1.gif).
##
## A frame is the eat's (EatArt: `bob`, `top`, `neck`, `hips`, `hands`, `a`, `f`, `of`,
## `rows`) with `bare`: the hands hold nothing of the bag (the instrument is drawn in the
## frame), and the instrument in `oar` over the body or in `oar_back` behind it (the raft's
## oar's layers, PaddleArt): its rows of PlayerArt.INK's instrument letters from frame
## pixel `at`. Written by tools/art/character/gen_play_gd.py from a data module there.

const FormsArt := preload("res://tools/art/player_forms_art.gd")

## The frames by animation and drawn direction.
const FRAMES := {
	"play_pipe": {
		"s": [
			{"bob": 0, "top": 11, "neck": 11, "hips": 14, "hands": [[6, 12], [8, 13]], "a": -1, "f": true, "bare": true, "rows": [
				"....cVkkVc....",
				"...cc54CCcc...",
				"...cCCCC78c...",
				"....UUuuUU....",
				"....TT..TT....",
				"....tt..TT....",
				"....BB..BB....",
			],
			"oar": {"at": [16, 25], "rows": [
				"!",
				"!",
				"!",
				"!",
				"$",
			]},
			},
			{"bob": 0, "top": 11, "neck": 11, "hips": 14, "hands": [[6, 12], [8, 13]], "a": -1, "f": true, "bare": true, "rows": [
				"....cVkkVc....",
				"...cc55CCcc...",
				"...cCCCC88c...",
				"....UUuuUU....",
				"....TT..TT....",
				"....tt..TT....",
				"....BB..BB....",
			],
			"oar": {"at": [16, 25], "rows": [
				"!",
				"!",
				"!",
				"!",
				"$",
			]},
			},
		],
		"se": [
			{"bob": 1, "top": 12, "neck": 12, "hips": 15, "hands": [[6, 12], [8, 13]], "a": -1, "f": true, "of": true, "bare": true, "rows": [
				".....VkkVc....",
				"....cC54Cc....",
				"...cCCCC7.....",
				".....UUuUU....",
				".....TT.Tt....",
				".....KB.KB....",
			],
			"oar": {"at": [18, 25], "rows": [
				"!..",
				"!..",
				".!.",
				".!.",
				"..$",
			]},
			},
			{"bob": 1, "top": 12, "neck": 12, "hips": 15, "hands": [[6, 12], [8, 13]], "a": -1, "f": true, "of": true, "bare": true, "rows": [
				".....VkkVc....",
				"....cC55Cc....",
				"...cCCCC8.....",
				".....UUuUU....",
				".....TT.Tt....",
				".....KB.KB....",
			],
			"oar": {"at": [18, 25], "rows": [
				"!..",
				"!..",
				".!.",
				".!.",
				"..$",
			]},
			},
		],
		"e": [
			{"bob": 1, "top": 12, "neck": 12, "hips": 14, "hands": [[8, 12], [6, 14]], "a": -1, "f": true, "bare": true, "rows": [
				"......CVk4....",
				".....cCC54....",
				".....UU.......",
				".....ttt......",
				"......tTt.....",
				"......BBb.....",
			],
			"oar": {"at": [19, 24], "rows": [
				"!..",
				".!.",
				".!.",
				"..!",
				"..$",
			]},
			},
			{"bob": 1, "top": 12, "neck": 12, "hips": 14, "hands": [[8, 12], [6, 14]], "a": -1, "f": true, "bare": true, "rows": [
				"......CVk5....",
				".....cCC55....",
				".....UU.......",
				".....ttt......",
				"......tTt.....",
				"......BBb.....",
			],
			"oar": {"at": [19, 24], "rows": [
				"!..",
				".!.",
				".!.",
				"..!",
				"..$",
			]},
			},
		],
		"ne": [
			{"bob": 1, "top": 12, "neck": 12, "hips": 15, "hands": [[10, 13], [4, 14]], "a": -1, "f": false, "bare": true, "rows": [
				".....VVVC.....",
				"....ccccCC44..",
				"...88VcccC55..",
				"...88uuuuu....",
				".....mm.tt....",
				".....bb.BB....",
			],
			},
			{"bob": 1, "top": 12, "neck": 12, "hips": 15, "hands": [[10, 13], [4, 14]], "a": -1, "f": false, "bare": true, "rows": [
				".....VVVC.....",
				"....ccccCC45..",
				"...88VcccC55..",
				"...88uuuuu....",
				".....mm.tt....",
				".....bb.BB....",
			],
			},
		],
		"n": [
			{"bob": 1, "top": 12, "neck": 12, "hips": 15, "hands": [[10, 13], [3, 13]], "a": -1, "f": false, "bare": true, "rows": [
				"...CCVVVVCC...",
				"..77CccccC44..",
				"..88CccccC55..",
				"....uuuuuu....",
				"....mm..mm....",
				"....bb..bb....",
			],
			},
			{"bob": 1, "top": 12, "neck": 12, "hips": 15, "hands": [[10, 13], [3, 13]], "a": -1, "f": false, "bare": true, "rows": [
				"...CCVVVVCC...",
				"..78CccccC45..",
				"..88CccccC55..",
				"....uuuuuu....",
				"....mm..mm....",
				"....bb..bb....",
			],
			},
		],
	},
	"play_drum": {
		"s": [
			{"bob": 0, "top": 11, "neck": 11, "hips": 14, "hands": [[3, 13], [9, 13]], "a": -1, "f": true, "bare": true, "rows": [
				"....cVkkVc....",
				"...44CCCC7c...",
				"...5cCCCC8c...",
				"....UUuuUU....",
				"....TT..TT....",
				"....tt..TT....",
				"....BB..BB....",
			],
			"oar": {"at": [18, 25], "rows": [
				".!!.",
				"!??!",
				"!?^!",
				".!!.",
			]},
			},
			{"bob": 0, "top": 11, "neck": 11, "hips": 14, "hands": [[7, 13], [9, 12]], "a": -1, "f": true, "bare": true, "rows": [
				"....cVkkVc....",
				"...ccCCCC7c...",
				"...c5CC44.c...",
				"....UUuuUU....",
				"....TT..TT....",
				"....tt..TT....",
				"....BB..BB....",
			],
			"oar": {"at": [18, 25], "rows": [
				".!!.",
				"!??!",
				"!?^!",
				".!!.",
			]},
			},
		],
		"se": [
			{"bob": 1, "top": 12, "neck": 12, "hips": 15, "hands": [[3, 13], [9, 13]], "a": -1, "f": true, "bare": true, "rows": [
				".....VkkVc....",
				"...44CCCC7....",
				"...5cCCCC8....",
				".....UUuUU....",
				".....TT.Tt....",
				".....KB.KB....",
			],
			"oar": {"at": [18, 25], "rows": [
				".!!.",
				"!??!",
				"!?^!",
				".!!.",
			]},
			},
			{"bob": 1, "top": 12, "neck": 12, "hips": 15, "hands": [[7, 13], [9, 13]], "a": -1, "f": true, "bare": true, "rows": [
				".....VkkVc....",
				"....cCCCC7....",
				"....c5C448....",
				".....UUuUU....",
				".....TT.Tt....",
				".....KB.KB....",
			],
			"oar": {"at": [18, 25], "rows": [
				".!!.",
				"!??!",
				"!?^!",
				".!!.",
			]},
			},
		],
		"e": [
			{"bob": 1, "top": 12, "neck": 12, "hips": 14, "hands": [[5, 12], [6, 14]], "a": -1, "f": true, "bare": true, "rows": [
				"....44CVk.....",
				".....5CCc.....",
				".....UU.......",
				".....ttt......",
				"......tTt.....",
				"......BBb.....",
			],
			"oar": {"at": [19, 25], "rows": [
				"!.",
				"?!",
				"?!",
				"!.",
			]},
			},
			{"bob": 1, "top": 12, "neck": 12, "hips": 14, "hands": [[7, 12], [6, 14]], "a": -1, "f": true, "bare": true, "rows": [
				"......CVk.....",
				".....cC44.....",
				".....UU.......",
				".....ttt......",
				"......tTt.....",
				"......BBb.....",
			],
			"oar": {"at": [19, 25], "rows": [
				"!.",
				"?!",
				"?!",
				"!.",
			]},
			},
		],
		"ne": [
			{"bob": 1, "top": 12, "neck": 12, "hips": 15, "hands": [[2, 12], [10, 13]], "a": -1, "f": false, "bare": true, "rows": [
				".44..VVVC.....",
				"..5cccccCC77..",
				"...cVcccC.88..",
				"....uuuuu.....",
				".....mm.tt....",
				".....bb.BB....",
			],
			"oar_back": {"at": [19, 25], "rows": [
				".!!.",
				"!??!",
				"!?^!",
				".!!.",
			]},
			},
			{"bob": 1, "top": 12, "neck": 12, "hips": 15, "hands": [[3, 13], [10, 13]], "a": -1, "f": false, "bare": true, "rows": [
				".....VVVC.....",
				"...cccccCC77..",
				"..44VcccC.88..",
				"....uuuuu.....",
				".....mm.tt....",
				".....bb.BB....",
			],
			"oar_back": {"at": [19, 25], "rows": [
				".!!.",
				"!??!",
				"!?^!",
				".!!.",
			]},
			},
		],
		"n": [
			{"bob": 1, "top": 12, "neck": 12, "hips": 15, "hands": [[1, 12], [10, 13]], "a": -1, "f": false, "bare": true, "rows": [
				"44.CCVVVVCC...",
				".5CCCccccC77..",
				"...CCccccC88..",
				"....uuuuuu....",
				"....mm..mm....",
				"....bb..bb....",
			],
			"oar_back": {"at": [19, 25], "rows": [
				".!!.",
				"!??!",
				"!?^!",
				".!!.",
			]},
			},
			{"bob": 1, "top": 12, "neck": 12, "hips": 15, "hands": [[3, 13], [10, 13]], "a": -1, "f": false, "bare": true, "rows": [
				"...CCVVVVCC...",
				"...CCccccC77..",
				"..44CccccC88..",
				"....uuuuuu....",
				"....mm..mm....",
				"....bb..bb....",
			],
			"oar_back": {"at": [19, 25], "rows": [
				".!!.",
				"!??!",
				"!?^!",
				".!!.",
			]},
			},
		],
	},
	"play_gusli": {
		"s": [
			{"bob": 0, "top": 11, "neck": 11, "hips": 14, "hands": [[6, 13], [9, 13]], "a": -1, "f": true, "bare": true, "rows": [
				"....cVkkVc....",
				"...ccCCCCcc...",
				"...cC44CC77...",
				"....UUuuUU....",
				"....TT..TT....",
				"....tt..TT....",
				"....BB..BB....",
			],
			"oar": {"at": [11, 26], "rows": [
				".........!",
				"!~&~&~&~&!",
				".********.",
				"..!!!!!!..",
			]},
			},
			{"bob": 0, "top": 11, "neck": 11, "hips": 14, "hands": [[5, 13], [9, 13]], "a": -1, "f": true, "bare": true, "rows": [
				"....cVkkVc....",
				"...ccCCCCcc...",
				"...c44CCC77...",
				"....UUuuUU....",
				"....TT..TT....",
				"....tt..TT....",
				"....BB..BB....",
			],
			"oar": {"at": [11, 26], "rows": [
				".........!",
				"!~&~&~&~&!",
				".********.",
				"..!!!!!!..",
			]},
			},
		],
		"se": [
			{"bob": 1, "top": 12, "neck": 12, "hips": 15, "hands": [[6, 13], [9, 13]], "a": -1, "f": true, "bare": true, "rows": [
				".....VkkVc....",
				"....cCCCCc....",
				"....c44CC77...",
				".....UUuUU....",
				".....TT.Tt....",
				".....KB.KB....",
			],
			"oar": {"at": [13, 26], "rows": [
				"........!",
				"&~&~&~&~!",
				"********.",
				".!!!!!!..",
			]},
			},
			{"bob": 1, "top": 12, "neck": 12, "hips": 15, "hands": [[5, 13], [9, 13]], "a": -1, "f": true, "bare": true, "rows": [
				".....VkkVc....",
				"....cCCCCc....",
				"....44CCC77...",
				".....UUuUU....",
				".....TT.Tt....",
				".....KB.KB....",
			],
			"oar": {"at": [13, 26], "rows": [
				"........!",
				"&~&~&~&~!",
				"********.",
				".!!!!!!..",
			]},
			},
		],
		"e": [
			{"bob": 1, "top": 12, "neck": 12, "hips": 14, "hands": [[7, 12], [6, 14]], "a": -1, "f": true, "bare": true, "rows": [
				"......CVk.....",
				".....cC44.....",
				".....UU.......",
				".....ttt......",
				"......tTt.....",
				"......BBb.....",
			],
			"oar": {"at": [18, 26], "rows": [
				"...!",
				"~&~!",
				"***.",
			]},
			},
			{"bob": 1, "top": 12, "neck": 12, "hips": 14, "hands": [[8, 12], [6, 14]], "a": -1, "f": true, "bare": true, "rows": [
				"......CVk.....",
				".....cCC44....",
				".....UU.......",
				".....ttt......",
				"......tTt.....",
				"......BBb.....",
			],
			"oar": {"at": [18, 26], "rows": [
				"...!",
				"~&~!",
				"***.",
			]},
			},
		],
		"ne": [
			{"bob": 1, "top": 12, "neck": 12, "hips": 15, "hands": [[10, 13], [4, 14]], "a": -1, "f": false, "bare": true, "rows": [
				".....VVVC.....",
				"....ccccCCC...",
				"...88VcccC44..",
				"...88uuuuu....",
				".....mm.tt....",
				".....bb.BB....",
			],
			},
			{"bob": 1, "top": 12, "neck": 12, "hips": 15, "hands": [[10, 13], [4, 14]], "a": -1, "f": false, "bare": true, "rows": [
				".....VVVC.....",
				"....ccccCCC...",
				"...87VcccC45..",
				"...88uuuuu....",
				".....mm.tt....",
				".....bb.BB....",
			],
			},
		],
		"n": [
			{"bob": 1, "top": 12, "neck": 12, "hips": 15, "hands": [[10, 13], [3, 14]], "a": -1, "f": false, "bare": true, "rows": [
				"...CCVVVVCC...",
				"...CCccccCC...",
				"..77CccccC44..",
				"..88uuuuuu....",
				"....mm..mm....",
				"....bb..bb....",
			],
			},
			{"bob": 1, "top": 12, "neck": 12, "hips": 15, "hands": [[10, 13], [3, 14]], "a": -1, "f": false, "bare": true, "rows": [
				"...CCVVVVCC...",
				"...CCccccCC...",
				"..78CccccC45..",
				"..88uuuuuu....",
				"....mm..mm....",
				"....bb..bb....",
			],
			},
		],
	},
}


## Frame `i` of animation `anim` drawn in direction `dir` (a drawn one), or {}.
static func frame(anim: String, dir: String, i: int) -> Dictionary:
	var frames: Array = FRAMES.get(anim, {}).get(dir, [])
	return frames[i] if i >= 0 and i < frames.size() else {}


## The rows of frame `f` for a body of build `build` and figure `figure`
## (FormsArt.body) drawn in direction `dir`, from row `top`.
static func rows(f: Dictionary, dir: String, build: String, figure: String) -> Array:
	return FormsArt.body(f.rows, dir, build, figure, f.neck - f.top, f.hips - f.top)
