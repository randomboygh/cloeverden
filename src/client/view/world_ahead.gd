extends RefCounted
## What every world needs, made behind the main menu once the rest of the game is there (rest.gd), so that a world asked for
## then has less to wait for: the materials it is drawn with (Main.materials_step), then in the browser the shaders, 20 of
## the 25 s a phone's took on the way into a world (Adreno 840, 2026-12-24). For these the hidden view of a warm-up
## (ShaderWarmup.ask) asks for what the materials alone bring, the ground, the water, the grass, the leaves and the trees (14
## of the 16 s their programs take), a few kinds a frame, under every mix of lights the settings may need. The page puts the
## programs of those frames off and has them built one at a time, the lightest first (tools/web_programs.js, `behind`).
## What is not made when a world is asked for its loading makes, as it does all of it without this (ShaderQueue).
##
## The menu's picture stands while a part is made or a phone builds a program: each waits till the menu is let be (Calm),
## the longer the more it takes (PATIENCE).

const Journal := preload("res://src/shared/log/journal.gd")
const Calm := preload("res://src/client/common/calm.gd")
const ShaderWarmup := preload("res://src/client/view/shader_warmup.gd")

## Once the menu is let be so long (msec), the time a program may be thought to take (msec), the longest first.
const PATIENCE := [[10000, 60000], [3000, 1500], [250, 150]]
## Kinds asked for a frame.
const KINDS := 2

## Nothing is drawn, so nothing is made for it, in the tests and the tools without a screen (a test turns it on).
static var on := DisplayServer.get_name() != "headless"
## What the last menu made, in one line, for «Подробные данные»; "" before it has made anything.
static var summary := ""

var game
## The page's part (window.cloeverden_ahead), null off the web; a stand-in in a test.
var page
## The ms the page was last told a program may take (`behind`), -1 before.
var may_take := -1
## The mixes of lights whose programs were asked for, once for the page's life: the shaders are the same in every scene
## (Main._copy, TreeVolumes.variant).
static var asked: Array = []
## The warm-up whose view asks, once the materials are there; what it is still to ask for, each [a mix, the first of KINDS
## kinds], and whether it is in the middle of that.
var asker
var asks: Array = []
var asking := false
## How long the materials took, in microseconds; when the first program was asked for (msec, 0 before).
var materials_us := 0
var asked_at := 0
## Whether all there is to make was made and told of (_tell).
var made := false


## The work behind the menu of `its_game`, null where there is none.
static func of(its_game) -> RefCounted:
	return new(its_game, JavaScriptBridge.get_interface("cloeverden_ahead") if OS.has_feature("web") else null) if on else null


func _init(its_game, its_page, its_asker = null) -> void:
	game = its_game
	page = its_page
	asker = its_asker


## The ms a program may take once the menu is let be for `calm` ms, 0 for none.
static func patience(calm: int) -> int:
	for p: Array in PATIENCE:
		if calm >= p[0]:
			return p[1]
	return 0


## A frame of the menu with nothing asked for, let be for `calm` ms: the next part, one a frame.
func behind(calm := Calm.ms(game.get_viewport())) -> void:
	var takes := patience(calm)
	if page != null:
		if takes != may_take:
			may_take = takes
			page.behind(takes)
		if asking:
			# What the last frame asked for is drawn no more: put off, it would be waited for.
			_put_off(false)
			asker.rest()
	if takes == 0:
		return
	var from := Time.get_ticks_usec()
	if game.materials_step():
		materials_us += Time.get_ticks_usec() - from
		made = false
	elif not (_can_ask() and _ask()) and not made and (asked_at == 0 or int(page.built) >= int(page.asked)):
		made = true
		_tell()


## A world is asked for (`going_in`), or the scene goes: what is not made yet is left to the loading, whose screen may stand.
func close(going_in: bool) -> void:
	if asking:
		_leave()
	if not made and materials_us > 0:
		_tell()
	if page != null and going_in:
		page.begin()
	elif page != null:
		page.behind(0)


## Whether programs are built here: in the browser, unless a page before this one died over one behind the menu.
func _can_ask() -> bool:
	return page != null and not page.died


## The hidden view's next frame, false when it has nothing to ask for: the shaders of the windows and of the picture's last
## pass one by one, which the engine builds itself, then a few kinds under a mix of lights, put off.
func _ask() -> bool:
	if not asking:
		if game.sky.sun == null:
			game.sky.build(game.world_root)
			game.settings.apply()
		if asker == null:
			asker = ShaderWarmup.new(game)
		# Other shadows chosen in the menu's settings bring other mixes.
		var left: Array = asker.wanted().filter(func(m: Array) -> bool: return not asked.has(m))
		if left.is_empty():
			return false
		if asked_at == 0:
			asked_at = Time.get_ticks_msec()
			page.begin()
			page.behind(may_take)
		asking = true
		made = false
		asker.ask(true)
		for mix: Array in left:
			asked.append(mix)
			for from in range(0, asker.copies.size(), KINDS):
				asks.append([mix, from])
		return true
	if asker.ask_window():
		return true
	if asks.is_empty():
		_leave()
		return false
	_put_off(true)
	var next: Array = asks.pop_front()
	asker.ask_for(next[0], next[1], KINDS)
	return true


## The hidden view goes. What it had still to ask for the loading asks for, or the next menu.
func _leave() -> void:
	_put_off(false)
	asker.leave()
	for a: Array in asks:
		asked.erase(a[0])
	asks.clear()
	asking = false


## Whether the page puts off the programs of the frame under way, which draws nothing with them.
func _put_off(off: bool) -> void:
	page.on = off
	page.asking = off


## Says what was made.
func _tell() -> void:
	summary = "Behind the menu: the materials in %.1f s" % (materials_us / 1000000.0)
	if asked_at > 0:
		summary += ", %d of %d programs in %.1f s" % [int(page.built), int(page.asked), (Time.get_ticks_msec() - asked_at) / 1000.0]
	elif page != null and page.died:
		summary += ", no shaders, as a page died over them there"
	Journal.info("start", summary)
