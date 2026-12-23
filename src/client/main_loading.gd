extends "res://src/client/main_scene.gd"
## The game's scene, part 3 (see main.gd): how far the loading has gone and what it is
## doing, in a few words for the loading screens.


## While the land around is built, the loading screens name, each once, the kinds of work
## that took at least LOADING_SHARE of the time (ChunkStreamer.take_work), each caption
## kept LOADING_HOLD at least (msec) so it can be read.
const LOADING_HOLD := 1500
const LOADING_SHARE := 0.05
const LOADING_WORK := {
	"terrain": "[hills_rivers_caves]",
	"saved": "[saved_places]",
	"trees": "[growing_trees]",
	"shapes": "[slopes_and_bushes]",
	"meshes": "[earth_and_grass]",
}

## What start_world is doing before the chunks are built, for the loading screens, and
## how many of its steps are done of how many.
var loading_stage := ""
var _stages_done := 0
var _stages_count := 3
## The kind of work the loading screens name while the land is built, and since when
## (msec, see loading_phase).
var _work_shown := ""
var _work_since := 0
## When each kind of work was last named (msec).
var _work_named := {}

## Stages of generation the near chunks needed when the loading began (see loading_progress).
var _stages_total := 0


## The part of the loading going on, in a few words for the loading screens: what
## start_world does, then the work going on while the land around is built, each
## caption kept LOADING_HOLD at least so it can be read (see _next_work), then the
## shaders built ahead (see ShaderWarmup) and the first frames.
func loading_phase() -> String:
	if ready_to_play:
		return "[warming_up_shaders]" if warmup != null else "[first_frames_of_the_world]"
	if loading_stage != "":
		return loading_stage
	var now := Time.get_ticks_msec()
	if _work_shown == "" or now - _work_since >= LOADING_HOLD:
		var work := _next_work(chunks.take_work())
		if work != "":
			_work_shown = work
			_work_since = now
			_work_named[work] = now
	return LOADING_WORK.get(_work_shown, "[building_the_surroundings]")


## Of the kinds of work that took a fair share (LOADING_SHARE) of the time `spent`
## (usec by kind, see ChunkStreamer.take_work) and were not named yet, the one that
## took the most, so each caption is shown once, in the order the work comes; "" when
## there is none (the caption shown stays).
func _next_work(spent: Dictionary) -> String:
	var total := 0
	for kind: String in spent:
		total += spent[kind]
	var best := ""
	for kind: String in spent:
		if spent[kind] < LOADING_SHARE * total or _work_named.has(kind):
			continue
		if best == "" or spent[kind] > spent[best]:
			best = kind
	return best


## The part of the loading going on: "wait" (not asked for yet), "setup" (start_world's
## steps), "build" (the near chunks: the stages of their generation, then their meshes),
## "warm" (the shaders built ahead, see ShaderWarmup), "" once the world is ready.
func loading_part() -> String:
	if not world_started:
		return "wait"
	if ready_to_play:
		return "warm" if warmup != null else ""
	if loading_stage != "" or chunks.near_total == 0:
		return "setup"
	return "build"


## How far the part of the loading going on (loading_part) has gone, 0 to 1.
func loading_fraction() -> float:
	match loading_part():
		"wait":
			return 0.0
		"setup":
			return clampf(float(_stages_done) / _stages_count, 0.0, 1.0)
		"build":
			var stages: int = world_maker.stages_left(ChunkStreamer.NEAR_CHUNKS)
			if _stages_total == 0:
				_stages_total = stages
			var total: int = _stages_total + chunks.near_total
			var left: int = mini(stages, _stages_total) + mini(chunks.near_left(), chunks.near_total)
			return float(total - left) / total
		"warm":
			return warmup.progress()
	return 1.0


## How far the loading has gone, 0 to 1, for the words of the interface's own loading
## line (no menu: tests, tools); the loading screen weighs the parts itself (MainMenu).
func loading_progress() -> float:
	match loading_part():
		"wait":
			return 0.0
		"setup":
			return 0.1 * loading_fraction()
		"build":
			return 0.1 + 0.8 * loading_fraction()
		"warm":
			return 0.9 + 0.1 * loading_fraction()
	return 1.0


## Says what start_world does next (`text`) and lets it show for two frames.
func _loading_stage(text: String) -> void:
	if loading_stage != "":
		_stages_done += 1
	loading_stage = text
	Journal.trace("stage: %s" % text)
	hud.set_loading(Lang.line("%s…", [text]))
	await get_tree().process_frame
	if is_inside_tree():
		await get_tree().process_frame
	if rest != null:
		# A world begins: what the engine keeps read for the scripts still to come goes, the world needs its room.
		rest.let_go()
		rest = null
