extends RefCounted
## The far chunks' building budget a frame (ChunkStreamer.stream_budget) on a device whose
## frame has room to spare (the user's PC report, 2026-12-11: every chunk within reach stood
## 100 s after the world was ready, a far chunk at 3 ms a frame and a finishing part a frame
## while the frame waited ~15 ms for the GPU). Phones and tablets too (optimization row 12,
## WORLD-8A: the slow phone's frame is 45 of 55 ms drawing, the CPU waiting on the GPU), with
## more of the frame kept free and a lower top (`phone`): a phone heats, and its frame varies
## more.
##
## The room is what the frame waited on (the GPU, the screen's refresh, a frame-rate limit):
## its time less the game's code, the engine's work and the renderer's own time on the CPU
## (the viewports' measured render time, Main._note_slack). The budget grows by a share of
## the room left beyond KEEP_SHARE of the frame while the far chunks use all of it (`full`),
## and shrinks when the room is gone or the frame grew past the frame at BASE_US (GROWN):
## building then takes what the frame waited for anyway, not the frame's time.

const BASE_US := 3000
const MOST_US := 12000
const PHONE_MOST_US := 8000
## The part of the frame kept free (at least KEEP_LEAST_MS): the room a frame varies by.
const KEEP_SHARE := 0.25
const PHONE_KEEP_SHARE := 0.35
const KEEP_LEAST_MS := 2.0
## A frame's room (beyond what is kept) the budget grows by, at most GROW_MOST_US a frame,
## so it grows over a second or so and stops where the frame starts to grow.
const PULL := 0.1
const GROW_MOST_US := 400
## The share of the budget beyond BASE_US let go of in a frame with no room, or grown.
const SHRINK := 0.2
## The frame grew this much over the frame at BASE_US (and GROWN_MS more): the building is
## what makes it longer.
const GROWN := 1.15
const GROWN_MS := 1.0
## How fast the frame and its room are averaged (a frame's own jitter is not followed).
const AVERAGE_PULL := 0.1
## A frame this long is a freeze: not averaged in, and the budget is let go of.
const FREEZE_MS := 50.0

## Whether the budget may grow (not headless, see Main).
var on := false
## A phone or a tablet: PHONE_KEEP_SHARE kept, up to PHONE_MOST_US.
var phone := false
## The far chunks' budget for the next frame, microseconds.
var budget_us := BASE_US
## Whether the far chunks' building used its whole budget this frame (ChunkStreamer.run_jobs):
## only then does the budget grow, and only frames that built less set the base frame.
var full := false
## The frame and its room, averaged; the frame at BASE_US or not building (see GROWN).
var frame_ms := 0.0
var room_ms := 0.0
var base_ms := 0.0


## The frame before took `ms`, of which `busy_ms` the CPU's (the game's code, the engine, the
## renderer): the budget for the next one.
func note(ms: float, busy_ms: float) -> void:
	if not on:
		budget_us = BASE_US
		return
	if ms <= 0.0:
		return
	if ms > FREEZE_MS:
		budget_us = BASE_US + int((budget_us - BASE_US) * 0.5)
		return
	var room := ms - busy_ms
	if frame_ms == 0.0:
		frame_ms = ms
		room_ms = room
	else:
		frame_ms = lerpf(frame_ms, ms, AVERAGE_PULL)
		room_ms = lerpf(room_ms, room, AVERAGE_PULL)
	if not full or budget_us <= BASE_US:
		base_ms = frame_ms if base_ms == 0.0 else lerpf(base_ms, frame_ms, AVERAGE_PULL)
	var spare := room_ms - maxf(KEEP_LEAST_MS, frame_ms * (PHONE_KEEP_SHARE if phone else KEEP_SHARE))
	if spare < 0.0 or grown():
		budget_us = BASE_US + int((budget_us - BASE_US) * (1.0 - SHRINK))
	elif full:
		budget_us = mini(PHONE_MOST_US if phone else MOST_US, budget_us + mini(GROW_MOST_US, roundi(spare * 1000.0 * PULL)))


## Whether the frame grew past the frame at BASE_US.
func grown() -> bool:
	return base_ms > 0.0 and frame_ms > base_ms * GROWN + GROWN_MS


## Whether the budget is above BASE_US now.
func boosted() -> bool:
	return budget_us > BASE_US
