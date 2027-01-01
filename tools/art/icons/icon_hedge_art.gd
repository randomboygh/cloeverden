extends RefCounted
## The pictures of the "Living hedge" bundle ("Plants"): a length of a trimmed hedge of each bush, drawn by
## tools/art/icons/icon_art.gd (its GROUPS and RAMPS explain the letters).

const SHRUB := [
	"............",
	"..AAAAAAAAA.",
	".AdcddcdcdA.",
	"AdcdccdcdbA.",
	"AAAAAAAAAbA.",
	"AccbcbccAbA.",
	"AbcbccbbAbA.",
	"AcbbcbbcAaA.",
	"AbcbbcbbAA..",
	"AabbabbaA...",
	".AAEAAEA....",
	"...E..E.....",
]
const ROSES := [
	"............",
	"..AAAAAAAAA.",
	".AdcIjIdcdA.",
	"AdcdIIcdcbA.",
	"AAAAAAAAAbA.",
	"AcIIccbcAbA.",
	"AIjIcbIIAbA.",
	"AbIIbIjIAaA.",
	"AbcbbcIIAA..",
	"AabbabbaA...",
	".AAEAAEA....",
	"...E..E.....",
]
const VARIANTS := {}
const ART := {
	"shrub_hedge": [["hedgeleaf", "bark"], SHRUB],
	"juniper_hedge": [["juniper", "bark"], SHRUB],
	"rosehip_hedge": [["leaf", "bark", "hedgerose"], ROSES],
}
