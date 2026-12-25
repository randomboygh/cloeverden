extends RefCounted
## The first minutes after a death on a dark night (backlog 2р item 5, the user's pick): for TIME seconds of play the
## player come back has a soft light of their own (Sky._update_torch: where no light is held) and, while a sack of
## theirs lies off, amber sparks like those over the sack itself (Effects.sack_glow) hang in the air along their way,
## drawn towards it (Effects.lead). Both are worked out here from what the client knows (Character.born, deaths) and seen on the
## player's own screen alone: others do not see them by it (Sight), no beast fears it. `game` is the Main node.

## Seconds of play it lasts, and over how many of them it goes out.
const TIME := 300.0
const FADE := 30.0
## The light: how far it reaches (world units), how strong it is beside a torch's TORCH_ENERGY, its colour.
const REACH := 5.5
const ENERGY := 0.75
const TINT := Color(1.0, 0.8, 0.52)
## The sparks lead no nearer to the sack than this (world units), and only where it is darker than this (Sky.lamp_gain).
const NEAR := 4.0
const DARK := 0.5

## Held on for the benchmark and the pictures: the light full, the sparks led to this world point; INF: as the game has it.
var pin := Vector3.INF

var game
## Seconds of it left.
var left := 0.0
var _born := -1.0


func _init(g) -> void:
	game = g


## A frame of play, `dark` how dark it is round the player (Sky.lamp_gain). Returns how strong the light is, 0..1.
func step(delta: float, dark: float) -> float:
	var c = game.character
	if c == null:
		return 0.0
	if pin.is_finite():
		game.effects.lead(game.player.position, pin, 1.0, delta)
		return 1.0
	if c.born != _born:
		_born = c.born
		left = TIME - _gone() if c.deaths > 0 else 0.0
	left = maxf(0.0, left - delta)
	var share := 0.0 if c.is_dead() else clampf(left / FADE, 0.0, 1.0)
	var to := _sack() if share > 0.0 and dark >= DARK else Vector3.INF
	game.effects.lead(game.player.position, to, share, delta)
	return share


## Real seconds since this life began, by the world's clock; none while that stands still.
func _gone() -> float:
	var second: float = game.clock.days(1.0)
	return maxf(0.0, (game.clock.now() - _born) / second) if second > 0.0 else 0.0


## Where the newest sack of the player's lies whose mark they have not put away (Markers.sack_off), INF for none or
## one by them.
func _sack() -> Vector3:
	var c = game.character
	for i in range(c.sacks.size() - 1, -1, -1):
		var ends: float = c.sack_ends[i] if i < c.sack_ends.size() else INF
		if game.markers != null and game.markers.sack_off(ends):
			continue
		return c.sacks[i] if c.sacks[i].distance_to(game.player.position) > NEAR else Vector3.INF
	return Vector3.INF
