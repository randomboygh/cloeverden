extends RefCounted
## The player's settings and playtest switches set aside while the benchmark runs, and back after (the user's ask
## 2026-12-28): a run plays with those of the game as it comes, so that runs are set side by side whatever a player has
## turned on. `s` is the game's Settings; nothing here applies them (Settings.apply is the caller's).

## The settings left as the player has them, with the new worlds' («world_»): they cost a frame nothing or belong to the
## device (the window). Every other one, a new one too, is as the game comes for the run.
const KEPT := ["language", "units", "clock_format", "date_format", "window_mode", "music_volume", "sound_volume",
	"nature_volume", "ui_volume", "music_often", "vibration", "controls_due", "freeze_quiet", "first_steps", "pickup_skip",
	"favourites", "bag_types_folded", "duel_bot", "duel_bot_fought", "duel_bot_won", "favorite_worlds"]

## The benchmark's world starts next (leave): the settings are set aside before it is made (SaveChoice.choose_world).
static var next := false
## The playtest switches (Settings.TEST_SAVED) as they were where the run was started, saved or not, and the AI's debug:
## the game starting again would lose those not saved (give_back).
static var _left := {}
static var _ai_debug_left := false
## The player's playtest switches while the settings are aside.
static var _aside := {}


## The settings of `s` with those that tell on the frames as the game comes.
static func values_of(s) -> Dictionary:
	var v: Dictionary = s.values.duplicate(true)
	for k: String in s.DEFAULTS:
		if not k.begins_with("world_") and not k in KEPT:
			v[k] = s.DEFAULTS[k]
	return v


## Before the game starts again in the benchmark's world.
static func leave(s) -> void:
	next = true
	_left = _switches(s)
	_ai_debug_left = s.ai_debug


## Sets the player's aside, the game's own in their places; once, until take_back. A save meanwhile keeps the player's
## (Settings.saved_over).
static func set_aside(s) -> void:
	next = false
	if not s.saved_over.is_empty():
		return
	_aside = _switches(s) if _left.is_empty() else _left
	s.saved_over = s.values.duplicate(true)
	s.values.merge(values_of(s), true)
	s._use_test(s._test_defaults)


## The player's back in their places.
static func take_back(s) -> void:
	if s.saved_over.is_empty():
		return
	s.values.merge(s.saved_over, true)
	s.saved_over = {}
	s._use_test(_aside)
	_aside = {}


## What of the player's own is set aside and otherwise than in play: {setting or switch: the player's}.
static func differing(s) -> Dictionary:
	var d := {}
	for k: String in s.saved_over:
		if s.values[k] != s.saved_over[k]:
			d[k] = s.saved_over[k]
	for k: String in _aside:
		if s.get(k) != _aside[k]:
			d[k] = _aside[k]
	return d


## The playtest switches as they were before the benchmark's world (leave), once the game is back where the run was
## started: these are applied.
static func give_back(s) -> void:
	var d := _left
	_left = {}
	if d.is_empty() or not s.testing_unlocked:
		return
	s._use_test(d)
	if not s.game.menu.alone:
		s.apply()
	if _ai_debug_left:
		s.set_ai_debug(true)


static func _switches(s) -> Dictionary:
	var d := {}
	for k: String in s.TEST_SAVED:
		d[k] = s.get(k)
	return d
