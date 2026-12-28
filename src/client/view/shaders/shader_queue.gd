extends RefCounted
## In the browser the shaders are built while the world is made, not after it: a phone's graphics process builds them one
## after another for 16 s, and the page is free meanwhile (Adreno 840, 2026-12-23). As the making of the world begins, the
## hidden view of a warm-up (ShaderWarmup.ask) draws each kind of thing once under every mix of lights, the night's too;
## the page puts the programs asked for in those frames off and has them built in the background (tools/web_programs.js).
## The loading waits for the last one (done). The warm-up then draws with all of them (warm); what the things of the world
## brought by then is put off the same way, and it draws once more when that is built (warmed). What was asked for is kept
## for the next start, whose page builds it from its first seconds on; a first start has what comes with the build
## (tools/first_programs.mjs).

const Journal := preload("res://src/shared/log/journal.gd")
const ShaderWarmup := preload("res://src/client/view/shaders/shader_warmup.gd")

## Kinds drawn a frame as they are asked for.
const KINDS := 12

## The last loading's shaders in one line, for «Подробные данные»; "" before one.
static var summary := ""

var game
## The page's part (window.cloeverden_ahead), a stand-in in a test.
var page
## The ShaderWarmup whose view asks, null once it has asked for everything, and the frame it was made in: that frame draws
## the shaders of the windows (ShaderWarmup.WINDOWS), which are not put off. Not drawn, they would come only with the warm-up.
var asker
var made_frame := -1
## What is still to be drawn: [a mix, the first of KINDS kinds], and how many there were.
var asks: Array = []
var asks_total := 0
## The warm-up itself (warm), and whether it waits for what was put off in its frames.
var warmup
var waits := false
## The frame under way is one the browser will not show (step): it is not drawn.
var unseen := false
var began_ms := 0
## How long the land alone took, -1 before it is there.
var land_ms := -1
var frames := 0
var unseen_frames := 0


## The queue of a loading that begins, null where the page has none.
static func of(its_game) -> RefCounted:
	if not OS.has_feature("web"):
		return null
	var its_page := JavaScriptBridge.get_interface("cloeverden_ahead")
	return null if its_page == null else new(its_game, its_page)


func _init(its_game, its_page, its_asker = null) -> void:
	game = its_game
	page = its_page
	began_ms = Time.get_ticks_msec()
	page.begin()
	asker = its_asker if its_asker != null else ShaderWarmup.new(game)
	made_frame = Engine.get_process_frames()
	for mix: Array in asker.ask():
		for from in range(0, asker.copies.size(), KINDS):
			asks.append([mix, from])
	asks_total = asks.size()


## Every frame of the loading, first in it.
func step() -> void:
	frames += 1
	var first := Engine.get_process_frames() == made_frame
	var asks_now: bool = asker != null and (first or not asks.is_empty())
	# The browser shows no frame while its graphics process builds a program (the page's `loop`): one drawn then only
	# lengthens what that process has to do. One that asks is drawn, seen or not: it asks by drawing.
	unseen = bool(page.unseen) and not asks_now
	unseen_frames += int(unseen)
	RenderingServer.render_loop_enabled = not unseen
	game.chunks.unseen = unseen
	if land_ms < 0 and game.chunks.near_left() == 0:
		land_ms = Time.get_ticks_msec() - began_ms
	if asker == null or first:
		return
	if asks.is_empty():
		_stop_asking()
		return
	page.on = true
	page.asking = true
	var next: Array = asks.pop_front()
	asker.ask_for(next[0], next[1], KINDS)


## Whether every program asked for is built, in a frame that is drawn: what comes next needs one.
func done() -> bool:
	return asker == null and not unseen and int(page.left()) == 0


## How far they are, 0 to 1.
func progress() -> float:
	if done():
		return 1.0
	return (1.0 - asks.size() / maxf(asks_total, 1.0)) * float(page.done) / maxf(float(page.weight), 1.0)


## The world is ready: the warm-up `w` draws every kind, under the night's mixes too; not under those with `software`
## (GlWatch), where it is the first drawing with a program that takes long, not its building.
func warm(w, software: bool) -> void:
	warmup = w
	page.on = true
	warmup.start(software, not software, true)


## Every frame of the warm-up, for its own step: true once it has drawn every kind, and with every program built.
func warmed() -> bool:
	if waits:
		if done():
			waits = false
			warmup.again()
		return false
	if not warmup.step():
		return false
	page.on = false
	waits = not done()
	if not waits:
		page.light = not game.sky.sun_shadows()
		page.keep()
	return not waits


## The loading is over, or was left: the programs not given to the browser yet then wait for the next one.
func close() -> void:
	_stop_asking()
	page.behind(0)
	RenderingServer.render_loop_enabled = true
	game.chunks.unseen = false
	var all := (Time.get_ticks_msec() - began_ms) / 1000.0
	if land_ms < 0:
		summary = "Shaders beside the world: %d of %d programs built, the loading was left after %.1f s" % [int(page.built), int(page.asked), all]
	else:
		summary = "Shaders beside the world: %d of %d programs built in %.1f s, %d of them waited for, %d failed; the land alone %.1f s, all %.1f s; %d of %d frames unseen, the page held %d ms, %d draws left out" % [
			int(page.built), int(page.asked), maxf(float(page.ended) - float(page.began), 0.0) / 1000.0, int(page.forced), int(page.failed),
			land_ms / 1000.0, all, unseen_frames, frames, int(page.held), int(page.skipped)]
		if int(page.kept) > 0:
			summary += "; of the %s %d programs %d were given to the browser before the menu, %d were asked for, and %d others" % [
				"build's" if bool(page.shipped) else "last start's", int(page.kept), int(page.early), int(page.used), int(page.others)]
	Journal.info("view", summary)


func _stop_asking() -> void:
	page.on = false
	page.asking = false
	if asker != null:
		asker.leave()
		asker = null
