extends RefCounted
## The benchmark's short check «Scale» (the user's ask 2026-12-29: zoomed out, the game slows down): what the smallest pixel
## («Масштаб», the most of the world on the screen) costs a frame against the normal one, in the forest by day, on a walk
## through new land and at the camp at night, and which parts of the picture a frame at that scale goes on.
## A check for one question (BenchPlans.SHORT): run with the waits and the turns of the quick check (BenchQuick), it leaves
## the list once its question is settled.

const Quick := preload("res://src/client/ui/bench/bench_quick.gd")

const KIND := "scale"
## The parts hidden by turns at the smallest pixel: RenderToggles' names, how the report calls them.
const PARTS := [[["chunks: trees"], "trees"], [["chunks: tree shadows"], "tree shadows"],
	[["chunks: grass", "chunks: bushes"], "grass and bushes"]]


## Its cases: the forest's (`here`) after the base there, the walk to the camp, the camp's night with `light` in hand. `s`: the
## settings. Without `cheats` no night. `kept`: the settings a whole case is timed with, its part hidden by turns or not.
static func cases(here: String, s, cheats: bool, light: String) -> Array:
	var now: int = s.values.pixel_scale
	var out := []
	for i in now:
		out.append(_case("graphics", "pixel ×%s against the normal one" % _size(s, i), here,
			{"values": {"pixel_scale": i}, "part": "with a pixel ×%s" % _size(s, i), "ref": "first"}))
	if out.is_empty():
		return out
	var least := _size(s, 0)
	var kept := {"kept": {"pixel_scale": 0}}
	out.append(_case("places", "%s, day, pixel ×%s" % [here, least], here,
		{"anchor": true, "ref": "first", "scene": "the forest by day, pixel ×%s" % least}.merged(kept)))
	for p: Array in PARTS:
		out.append(_case("hidden", "%s, pixel ×%s" % [p[1], least], here, {"hide": p[0], "part": "without " + p[1]}.merged(kept)))
	var small := {"values": {"pixel_scale": 0}, "part": "with a pixel ×%s" % least}
	out.append(_case("world", "walk %d s to the camp, pixel ×%s by turns" % [Quick.WALK_MS / 1000, least], here,
		{"walk": true, "to": Quick.CAMP, "ms": Quick.WALK_MS, "scene": "the walk, pixel ×%s" % least}.merged(small)))
	if cheats:
		var night := {"hour": 0.0, "hold": light}
		out.append(_case("camp", "night, torch in hand, normal pixel", Quick.CAMP,
			{"anchor": true, "ref": "first", "settle": Quick.NIGHT_SETTLE_MS, "scene": "the camp at night with a torch"}.merged(night)))
		out.append(_case("camp", "night, pixel ×%s against the normal one" % least, Quick.CAMP, small.merged(night)))
	return out


static func _case(group: String, name: String, place: String, more: Dictionary) -> Dictionary:
	return {"of": KIND, "group": group, "name": name, "place": place}.merged(more)


static func _size(s, i: int) -> String:
	return str(s.PIXEL_SIZES[i])
