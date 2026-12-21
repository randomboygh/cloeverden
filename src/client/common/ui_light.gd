extends RefCounted
## Where the sun or the moon stands as the screen sees it, for whatever on the interface
## catches its light: the glint on the wooden panels and buttons (PatchBox) now, the glass
## HUD later. The sky (sky.gd) aims it each time it aims its light (`aim`); a reader takes
## `side`, `height`, `color`, `strength`, which change only in whole steps (STEPS, the
## kinds of light, LEVELS), so the interface is drawn anew a few times a game hour and at a
## turn of the camera, never every frame. `version` grows at each change: whoever draws
## the light redraws when it differs from the one it drew (Hud.catch_light).
## Before a world is shown (the main menu) the light stands as at a clear morning.

## Steps of the light's place across the screen (from the left edge to the right).
const STEPS := 16
## Steps of its height and its strength.
const LEVELS := 4

## The kinds of light and their colours (whole pixel colours, no blend between them).
enum Kind { NONE, DAY, LOW, MOON }
const COLORS := {
	Kind.DAY: Color("#fff4d6"),
	Kind.LOW: Color("#ffc27a"),
	Kind.MOON: Color("#c9dcff"),
}
## The glint's own see-through at full strength: it lies over the frame's lighter band.
const MOST := 0.75

## Where the light is across the screen: 0 far left, 1 far right (in STEPS steps).
static var side := 0.3
## How high it is: 0 at the horizon, 1 overhead (in LEVELS steps).
static var height := 0.5
## How strong the glint is, 0..1 (in LEVELS steps); 0 draws none.
static var strength := 0.75
static var kind := Kind.DAY
## The glint's look (variants for the user's pick): 0 soft, 1 bright, 2 star, 3 lit edge.
static var look := 0

static func _static_init() -> void:
	if OS.get_environment("GLINT_LOOK") != "":
		look = int(OS.get_environment("GLINT_LOOK"))

## Grows at each change of the above.
static var version := 0


## The light's colour with the glint's see-through for its strength.
static func color() -> Color:
	return Color(COLORS.get(kind, Color.WHITE), MOST * strength)


## Whether a glint is drawn at all.
static func lit() -> bool:
	return kind != Kind.NONE and strength > 0.0


## Aims the light: `to_light` the direction to it in the camera's frame (Sky's `sun_view`:
## the view looks down on the land, so x is to the screen's right and y to its top), `elevation` its height over
## the horizon (the world's up part of the direction, 0..1), `light` how bright it is 0..1,
## `moon` whether it is the moon, `low` whether the sun is low and warm.
static func aim(to_light: Vector3, elevation: float, light: float, moon: bool, low: bool) -> void:
	# Across the screen by the light's bearing round the view, not its height: a sun
	# behind the viewer to the west lights the left edge as one ahead to the west does.
	var flat := Vector2(to_light.x, to_light.y)
	var s := 0.5
	if flat.length() > 0.001:
		s = 0.5 + 0.5 * flat.normalized().x
	var new_side := roundf(s * STEPS) / STEPS
	var new_height := roundf(clampf(elevation, 0.0, 1.0) * LEVELS) / LEVELS
	var new_strength := roundf(clampf(light, 0.0, 1.0) * LEVELS) / LEVELS
	var new_kind := Kind.NONE
	if new_strength > 0.0:
		new_kind = Kind.MOON if moon else (Kind.LOW if low else Kind.DAY)
	if new_side == side and new_height == height and new_strength == strength and new_kind == kind:
		return
	side = new_side
	height = new_height
	strength = new_strength
	kind = new_kind
	version += 1
