extends RefCounted
const S := preload("res://tools/shot/shots.gd")
const SHOTS := {
	"x-tab-furniture": {"kit": S.BUILD_TAB_KIT, "time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "filter": "furniture", "touch": true},
	"x-tab-light": {"kit": S.BUILD_TAB_KIT, "time": 0.4, "season": 1, "plan": true, "build_mode": "draw", "filter": "light", "touch": true},
}
