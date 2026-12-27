extends "res://tests/unit/test_case.gd"
## The creatures' view: the drawn animals' states, a flinch when hit.

const CreaturesView := preload("res://src/client/game/creatures.gd")
const RemoteWildlife := preload("res://src/client/net/remote_wildlife.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")


func run() -> void:
	_test_animal_flinch()
	_test_boar_states()
	_test_bear_states()
	_test_drawn_states("animals:fox", "the fox")
	_test_drawn_states("animals:rabbit", "the hare")
	_test_wolf_states()
	_test_cattle_states()
	_test_grouse_states()
	for bird: Array in [["animals:sparrow", "the sparrow", false], ["animals:crow", "the crow", true],
			["animals:duck", "the duck", true], ["animals:owl", "the owl", false]]:
		_test_hand_bird_states(bird[0], bird[1], bird[2])
	_test_squirrel_states()
	_test_deer_states()
	_test_salmon_leap()
	_test_by_hull()


## An animal struck flinches as the blow lands, not before: its picture jerks up and away
## from the one who struck, flashes red, shakes back and stands where it was again; another player's
## blow is found by its point, only on an animal there within the striker's reach.
func _test_animal_flinch() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var w := RemoteWildlife.new()
	c.wildlife = w
	var a := RemoteWildlife.Animal.new()
	a.kind = "animals:deer"
	a.pos = Vector3(10.0, 3.0, 10.0)
	w.animals.append(a)
	c._on_born(a)
	var sprite := c.sprite_of(a)
	var rest := PixelView.snap(a.pos)
	var west := a.pos - Vector3(1.0, 0.0, 0.0)
	c.flinch(a, 0.1, west)
	c._process(0.05)
	_check(sprite != null and sprite.position == rest, "a struck animal stands still till the blow lands")
	c._process(0.051)
	var off := (sprite.position - rest) * PixelView.PIXELS_PER_UNIT
	var away := signf(PixelView.screen_dir(Vector2(1.0, 0.0)).x)
	var along := Vector2(off.x, off.z).dot(PixelView.right) * away
	_check(roundf(off.y) == CreaturesView.FLINCH_UP and roundf(along) == CreaturesView.FLINCH_PX,
		"as the blow lands it jerks up and away from the blow (%s)" % off)
	_check(PixelView.sprite_flash(sprite) == PixelView.FLASH_STEPS, "and flashes wholly red")
	# A fire's shadow on it meanwhile keeps the flash, and the flash the shade.
	PixelView.shade_sprite(sprite, 0.3)
	_check(PixelView.sprite_flash(sprite) == PixelView.FLASH_STEPS and absf(PixelView.sprite_shade(sprite) - 0.3) < 1e-4,
		"a fire's shadow on a flashing animal keeps the flash")
	c._process(0.15)
	var fading := PixelView.sprite_flash(sprite)
	_check(fading > 0 and fading < PixelView.FLASH_STEPS, "the red fades (%d)" % fading)
	for i in 10:
		c._process(0.05)
	_check(sprite.position == rest and c._flinching.is_empty(), "the flinch is over: it stands where it was")
	_check(PixelView.sprite_flash(sprite) == 0 and absf(PixelView.sprite_shade(sprite) - 0.3) < 1e-4, "red no more, the shade kept (%s)" % sprite.scale.z)
	PixelView.shade_sprite(sprite, 1.0)
	_check(sprite.scale.z == 1.0, "a sprite out of shadow and flash has its scale along z 1 (%s)" % sprite.scale.z)
	var cull := sprite.custom_aabb
	_check(cull.position.z <= 0.0 and is_equal_approx(cull.end.z, -cull.position.z),
		"its culling box is even about z, so a shade or a flash only grows it (%s)" % cull)
	# Another player's blow, by its point.
	var other := a.pos + Vector3(0.6, 0.0, 0.0)
	c.struck_at(a.pos + Vector3(0.0, CreaturesView.BLOW_HEIGHT, 0.0), 0.0, other)
	c.struck_at(a.pos + Vector3(2.0, CreaturesView.BLOW_HEIGHT, 0.0), 0.0, other)
	c.struck_at(a.pos + Vector3(0.0, CreaturesView.BLOW_HEIGHT, 0.0), 0.0, a.pos + Vector3(6.0, 0.0, 0.0))
	_check(c._blows.size() == 1, "another's blow lands on the animal at its point, within their reach (%d)" % c._blows.size())
	c._process(0.01)
	_check(c._flinching.size() == 1, "and it flinches")
	c._on_gone(a)
	c._process(0.05)
	_check(c._flinching.is_empty(), "one gone flinches no more")
	c.free()


## The boar (tools/art/boar_art.gd, from the user's reference): a row of 24 frames, the
## walk, attack, run, hurt and death four each; it gallops as it flees, walks about,
## plays its hurt frames as a blow lands and its idle as one animation. Killed, its carcass
## comes before its going and waits for it, takes its sprite and falls as the blow lands,
## then lies on its last frame of death till taken; one in a chunk coming in view lies dead
## at once.
func _test_boar_states() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var kind := "animals:boar"
	var k = c.looks.get(kind)
	_check(k != null and k.frames == 24 and k.walk == 4 and k.attack == 4 and k.run == 4 and k.hurt == 4 and k.death == 4 and k.idle_anim,
		"the boar's row: 24 frames, the walk, attack, run, hurt and death four each, the idle one animation")
	if k == null:
		c.free()
		return
	var w := RemoteWildlife.new()
	c.wildlife = w
	var a := RemoteWildlife.Animal.new()
	a.kind = kind
	a.pos = Vector3(10.0, 3.0, 10.0)
	w.animals.append(a)
	c._on_born(a)
	var look = c._looks[a]
	var now := Time.get_ticks_msec() * 0.001
	var seen := {}
	a.moving = true
	a.state = "flee"
	for i in 12:
		look.walked = i * 0.25
		seen[c._frame(a, look, 0.0, now)] = true
	_check(seen.size() == 4 and seen.keys().all(func(f: int) -> bool: return f >= 12 and f < 16),
		"it gallops through its run frames as it flees (%s)" % [seen.keys()])
	seen.clear()
	a.state = "wander"
	for i in 12:
		look.walked = i * 0.15
		seen[c._frame(a, look, 0.0, now)] = true
	_check(seen.size() == 4 and seen.keys().all(func(f: int) -> bool: return f >= 1 and f < 5),
		"it walks about in its walk frames (%s)" % [seen.keys()])
	a.moving = false
	a.state = "bite"
	var bite: Array[int] = []
	look.bite_at = now
	for i in 4:
		bite.append(c._frame(a, look, 0.0, now + (i + 0.5) * Wildlife.BITE_TIME / 4.0))
	_check(bite == [8, 9, 10, 11], "it leaps to bite through its four attack frames (%s)" % [bite])
	a.state = "warn"
	_check(c._frame(a, look, 0.0, now) == 8, "warning one off, it shows the first")
	a.state = "wander"
	look.hurt_at = now
	_check(c._frame(a, look, 0.0, now) == 16 and c._frame(a, look, 0.0, now + CreaturesView.HURT_FRAME * 2.5) == 18,
		"a blow landed: its hurt frames one after another")
	_check(c._frame(a, look, 0.0, now + CreaturesView.HURT_FRAME * 4.5) == 0 and look.hurt_at < 0.0, "then it stands again")
	var idle: Array[int] = []
	var t: float = look.change_at
	for i in 4:
		idle.append(c._frame(a, look, 0.0, t + i * (CreaturesView.IDLE_FRAME + 0.01) + 0.01))
	_check(idle == [5, 6, 7, 0], "its idle plays through and it stands again (%s)" % [idle])
	# Killed: the carcass, naming it, comes first (with the things on the ground).
	var key := Vector2i(0, 0)
	var drop := ["animals:carcass", a.pos + Vector3(0.2, 0.0, 0.0), 0.0, {"n": 1, "body": kind}]
	c._lay_bodies(key, [drop], false, now)
	var lying: Array = c._bodies.get(key, {}).values()
	_check(lying.size() == 1 and lying[0].dies_at == INF and lying[0].sprite == null and look.body == lying[0],
		"its body waits for the beast drawn there to go")
	var waits_falling := c.falling(key, drop)
	var b = lying[0]
	c.flinch(a, 0.3, a.pos - Vector3(1.0, 0.0, 0.0))
	var sprite: MeshInstance3D = look.sprite
	c._on_gone(a)
	_check(b.sprite == sprite and b.dies_at > now + 0.2 and c._dying.has(b), "it takes the beast's sprite, to fall as the blow lands")
	var was_falling := waits_falling and c.falling(key, drop)
	c._bodies_step(b.dies_at + CreaturesView.FLASH_HOLD * 0.5)
	_check(b.frame == 0 and PixelView.sprite_flash(sprite) == PixelView.FLASH_STEPS,
		"it flashes red as the blow that kills it lands, as a flinch does")
	c._bodies_step(b.dies_at + CreaturesView.DEATH_FRAME * 1.5)
	_check(b.frame == 1 and c._dying.has(b) and PixelView.sprite_flash(sprite) == 0, "it falls through its frames of death, the red gone")
	c._bodies_step(b.dies_at + CreaturesView.DEATH_FRAME * 10.0)
	_check(b.frame == 3 and c._dying.is_empty() and sprite.material_override == c.looks[kind].material(0, b.view * 24 + 23),
		"and lies on its last")
	_check(was_falling and not c.falling(key, drop) and not c.falling(key, ["animals:carcass", drop[1], 0.0, 1]),
		"the action button waits while it is to fall or falls, and takes it lying (Controls.front_body)")
	c._lay_bodies(key, [drop], false, now + 5.0)
	_check(c._bodies[key].values()[0] == b, "it lies on while the carcass does")
	c._lay_bodies(key, [], false, now + 6.0)
	_check(not c._bodies.has(key) and b.sprite == null, "taken up, it is gone")
	c._lay_bodies(key, [drop], true, now + 7.0)
	var old = c._bodies[key].values()[0]
	_check(old.frame == 3 and old.sprite != null and c._dying.is_empty(), "one that lay there before its chunk came in view lies dead at once")
	c.hide_bodies(key)
	_check(not c._bodies.has(key), "out of view, it is put away")
	# Killed by one's own blow, the beast goes before the reply naming the blow comes
	# (Controls._did): its body waits a moment, then falls as the reply says the blade lands.
	var other := RemoteWildlife.Animal.new()
	other.kind = kind
	other.id = 7
	other.pos = Vector3(20.0, 3.0, 10.0)
	w.animals.append(other)
	c._on_born(other)
	var there := Vector2i(1, 0)
	c._lay_bodies(there, [["animals:carcass", other.pos, 0.0, {"n": 1, "body": kind}]], false, now)
	var felled = c._bodies[there].values()[0]
	var gone_at := Time.get_ticks_msec() * 0.001
	c._on_gone(other)
	_check(felled.beast == 7 and felled.dies_at >= gone_at and felled.dies_at <= Time.get_ticks_msec() * 0.001 + CreaturesView.BLOW_WAIT,
		"gone with no blow on it known, its body waits a moment for the reply")
	c.felled(7, 0.25)
	_check(felled.dies_at >= Time.get_ticks_msec() * 0.001 + 0.2, "the reply tells when the blade meets it, and it falls then")
	c.hide_bodies(there)
	_check(c._dying.is_empty(), "put away, it dies no more")
	c.free()


## The bear (tools/art/bear_art.gd, the user's reference at x1): a row of 24 frames as the boar's, the
## walk (the reference's run played slower), attack, run, hurt and death four each; it strikes
## through its four attack frames and, killed, lies on its last frame of death.
func _test_bear_states() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var kind := "animals:bear"
	var k = c.looks.get(kind)
	_check(k != null and k.frames == 24 and k.walk == 4 and k.attack == 4 and k.run == 4 and k.hurt == 4 and k.death == 4 and k.idle_anim,
		"the bear's row: 24 frames, the walk, attack, run, hurt and death four each, the idle one animation")
	if k == null:
		c.free()
		return
	var w := RemoteWildlife.new()
	c.wildlife = w
	var a := RemoteWildlife.Animal.new()
	a.kind = kind
	a.pos = Vector3(10.0, 3.0, 10.0)
	w.animals.append(a)
	c._on_born(a)
	var look = c._looks[a]
	var now := Time.get_ticks_msec() * 0.001
	a.state = "bite"
	var bite: Array[int] = []
	look.bite_at = now
	for i in 4:
		bite.append(c._frame(a, look, 0.0, now + (i + 0.5) * Wildlife.BITE_TIME / 4.0))
	_check(bite == [8, 9, 10, 11], "the bear strikes through its four attack frames (%s)" % [bite])
	a.state = "wander"
	look.hurt_at = now
	_check(c._frame(a, look, 0.0, now) == 16, "a blow landed: the bear flinches")
	var key := Vector2i(0, 0)
	var drop := ["animals:carcass", a.pos + Vector3(0.2, 0.0, 0.0), 0.0, {"n": 1, "body": kind}]
	c._lay_bodies(key, [drop], false, now)
	var lying: Array = c._bodies.get(key, {}).values()
	_check(lying.size() == 1, "the bear's body waits for it to go")
	if lying.size() != 1:
		c.free()
		return
	var b = lying[0]
	c.flinch(a, 0.3, a.pos - Vector3(1.0, 0.0, 0.0))
	var sprite: MeshInstance3D = look.sprite
	c._on_gone(a)
	c._bodies_step(b.dies_at + CreaturesView.DEATH_FRAME * 10.0)
	_check(b.frame == 3 and c._dying.is_empty() and sprite.material_override == c.looks[kind].material(0, b.view * 24 + 23),
		"killed, the bear lies on its last frame of death")
	c.hide_bodies(key)
	c.free()


## A beast drawn from the user's reference with no attack (the fox, tools/art/fox_art.gd; the hare,
## tools/art/rabbit_art.gd): a row of 20 frames, the walk, run, hurt and death four each and no
## attack (so the run follows the idle); it gallops as it flees, walks about, plays its hurt frames
## as a blow lands and its idle as one animation; killed, it falls through its frames of death and
## lies on the last.
func _test_drawn_states(kind: String, name: String) -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var k = c.looks.get(kind)
	_check(k != null and k.frames == 20 and k.walk == 4 and k.attack == 0 and k.run == 4 and k.hurt == 4 and k.death == 4 and k.idle_anim,
		"%s's row: 20 frames, the walk, run, hurt and death four each, no attack, the idle one animation" % name)
	if k == null:
		c.free()
		return
	var w := RemoteWildlife.new()
	c.wildlife = w
	var a := RemoteWildlife.Animal.new()
	a.kind = kind
	a.pos = Vector3(10.0, 3.0, 10.0)
	w.animals.append(a)
	c._on_born(a)
	var look = c._looks[a]
	var now := Time.get_ticks_msec() * 0.001
	var seen := {}
	a.moving = true
	a.state = "flee"
	for i in 12:
		look.walked = i * 0.25
		seen[c._frame(a, look, 0.0, now)] = true
	_check(seen.size() == 4 and seen.keys().all(func(f: int) -> bool: return f >= 8 and f < 12),
		"%s gallops through its run frames as it flees (%s)" % [name, seen.keys()])
	seen.clear()
	a.state = "wander"
	for i in 12:
		look.walked = i * 0.15
		seen[c._frame(a, look, 0.0, now)] = true
	_check(seen.size() == 4 and seen.keys().all(func(f: int) -> bool: return f >= 1 and f < 5),
		"%s walks about in its walk frames (%s)" % [name, seen.keys()])
	a.moving = false
	look.hurt_at = now
	_check(c._frame(a, look, 0.0, now) == 12 and c._frame(a, look, 0.0, now + CreaturesView.HURT_FRAME * 2.5) == 14,
		"a blow landed: %s's hurt frames one after another" % name)
	_check(c._frame(a, look, 0.0, now + CreaturesView.HURT_FRAME * 4.5) == 0 and look.hurt_at < 0.0, "then %s stands again" % name)
	var idle: Array[int] = []
	var t: float = look.change_at
	for i in 4:
		idle.append(c._frame(a, look, 0.0, t + i * (CreaturesView.IDLE_FRAME + 0.01) + 0.01))
	_check(idle == [5, 6, 7, 0], "%s's idle plays through and it stands again (%s)" % [name, idle])
	var key := Vector2i(0, 0)
	var drop := ["animals:small_carcass", a.pos + Vector3(0.2, 0.0, 0.0), 0.0, {"n": 1, "body": kind}]
	c._lay_bodies(key, [drop], false, now)
	var lying: Array = c._bodies.get(key, {}).values()
	_check(lying.size() == 1 and look.body == lying[0], "%s's body waits for it to go" % name)
	if lying.size() != 1:
		c.free()
		return
	var b = lying[0]
	c.flinch(a, 0.3, a.pos - Vector3(1.0, 0.0, 0.0))
	var sprite: MeshInstance3D = look.sprite
	c._on_gone(a)
	c._bodies_step(b.dies_at + CreaturesView.DEATH_FRAME * 1.5)
	_check(b.sprite == sprite and b.frame == 1 and c._dying.has(b), "killed, %s falls through its frames of death" % name)
	c._bodies_step(b.dies_at + CreaturesView.DEATH_FRAME * 10.0)
	_check(b.frame == 3 and c._dying.is_empty() and sprite.material_override == c.looks[kind].material(0, b.view * 20 + 19),
		"and lies on its last")
	c.hide_bodies(key)
	c.free()


## The wolf (tools/art/animals/write_wolf.py): a row of 39 frames for each view of each of its four coats: the walk, the
## idle, the howl and the run six each, the attack and the death five, the hurt three, one asleep. It howls while its
## voice lasts, the way it stands, and leaves off to go or to warn one off; a rooster turns sideways to crow.
func _test_wolf_states() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var kind := "animals:wolf"
	var k = c.looks.get(kind)
	_check(k != null and k.frames == 39 and k.walk == 6 and k.attack == 5 and k.cry == 6 and k.sit == 1 and k.run == 6 and k.hurt == 3
		and k.death == 5 and k.idle_anim and k.views == 3 and k.breeds == 4 and k.mats.size() == 4 and k.coat_colors.size() == 4,
		"the wolf's row: 39 frames, the walk, idle, howl and run six each, the attack and death five, the hurt three, one asleep, in four coats")
	if k == null:
		c.free()
		return
	var w := RemoteWildlife.new()
	c.wildlife = w
	var a := RemoteWildlife.Animal.new()
	a.kind = kind
	a.tint = 3
	a.pos = Vector3(10.0, 3.0, 10.0)
	w.animals.append(a)
	c._on_born(a)
	var look = c._looks[a]
	var now := Time.get_ticks_msec() * 0.001
	# The frames shown as it covers three rounds of the walk in state `state`.
	var going := func(state: String) -> Array:
		var seen := {}
		a.moving = true
		a.state = state
		for i in 60:
			look.walked = i * 0.05
			seen[c._frame(a, look, 0.0, now)] = true
		a.moving = false
		var list := seen.keys()
		list.sort()
		return list
	_check(going.call("wander") == [1, 2, 3, 4, 5, 6] and going.call("hunt") == [25, 26, 27, 28, 29, 30],
		"it walks about in its walk frames and gallops after its prey")
	a.state = "bite"
	var bite: Array[int] = []
	look.bite_at = now
	for i in 5:
		bite.append(c._frame(a, look, 0.0, now + (i + 0.5) * Wildlife.BITE_TIME / 5.0))
	_check(bite == [13, 14, 15, 16, 17], "it bites through its five attack frames (%s)" % [bite])
	a.state = "rest"
	_check(c._frame(a, look, 0.0, now) == 24, "asleep, it lies curled up")
	a.state = "wander"
	look.view = CreaturesView.FRONT
	c.cry(a, 3.0)
	var howl: Array[int] = []
	for i in 6:
		howl.append(c._frame(a, look, 0.0, look.cry_at + 0.25 + i * 0.5))
	_check(howl == [18, 19, 20, 21, 22, 23] and look.view == CreaturesView.FRONT, "it howls while its voice lasts, the way it stands (%s)" % [howl])
	_check(c._frame(a, look, 0.0, look.cry_at + 3.01) == 0 and look.cry_at < 0.0, "then it stands")
	c.cry(a, 3.0)
	a.state = "warn"
	_check(c._frame(a, look, 0.0, look.cry_at + 0.1) == 13 and look.cry_at < 0.0, "it leaves off howling to warn one off")
	c.cry(a, 3.0)
	_check(going.call("wander") == [1, 2, 3, 4, 5, 6] and look.cry_at < 0.0, "and as it goes")
	look.hurt_at = now
	_check(c._frame(a, look, 0.0, now) == 31, "a blow landed: it flinches")
	var key := Vector2i(0, 0)
	c._lay_bodies(key, [["animals:carcass", a.pos, 0.0, {"n": 1, "body": kind, "tint": 3}]], false, now)
	c.flinch(a, 0.3, a.pos - Vector3(1.0, 0.0, 0.0))
	var b = c._bodies[key].values()[0]
	c._on_gone(a)
	c._bodies_step(b.dies_at + CreaturesView.DEATH_FRAME * 10.0)
	_check(b.frame == 4 and b.sprite.material_override == k.material(3, b.view * 39 + 38), "killed, a white one lies white on its last frame of death")
	c.hide_bodies(key)
	var rooster := RemoteWildlife.Animal.new()
	rooster.kind = "animals:rooster"
	w.animals.append(rooster)
	c._on_born(rooster)
	c._looks[rooster].view = CreaturesView.FRONT
	c.cry(rooster, 1.4)
	_check(c._looks[rooster].view == CreaturesView.SIDE, "a rooster, whose crow is drawn from the side alone, turns so to crow")
	c.free()


## The cattle (tools/art/animals/write_cattle.py): a row for each view of each of five coats, the cow's twice, her udder full
## and milked. A bull warning one off paws the ground, its two first attack frames to and fro, and its charge goes on from
## the second of them.
func _test_cattle_states() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	for one: Array in [["animals:cow", 32, 2], ["animals:bull", 37, 1], ["animals:calf", 32, 1]]:
		var k = c.looks.get(one[0])
		_check(k != null and k.frames == one[1] and k.walk == 6 and k.cry == 3 and k.sit == 2 and k.run == 6 and k.hurt == 3 and k.death == 5
			and k.idle_anim and k.views == 3 and k.breeds == 5 and k.wools == one[2] and k.mats.size() == 5 and k.warns == (2 if one[1] == 37 else 1),
			"%s: the walk, the idle and the run six frames each, the low and the flinch three, the fall five, in five coats" % one[0])
	var w := RemoteWildlife.new()
	c.wildlife = w
	var a := RemoteWildlife.Animal.new()
	a.kind = "animals:bull"
	a.pos = Vector3(10.0, 3.0, 10.0)
	w.animals.append(a)
	c._on_born(a)
	var look = c._looks[a]
	# It stood with its back to the one who struck it.
	look.view = CreaturesView.BACK
	look.side = 1.0
	a.facing = -1.0
	a.state = "warn"
	var paws: Array[int] = []
	for i in 5:
		paws.append(c._frame(a, look, 0.0, 10.0 + (i + 0.5) * CreaturesView.WARN_FRAME))
	_check(paws == [13, 14, 13, 14, 13], "it paws the ground (%s)" % [paws])
	_check(look.view == CreaturesView.SIDE and look.side == signf(PixelView.screen_dir(Vector2(-1.0, 0.0)).x), "turned to the one it warns, not moving a step")
	a.state = "bite"
	var butt: Array[int] = []
	look.bite_at = 20.0
	for i in 4:
		butt.append(c._frame(a, look, 0.0, 20.0 + (i + 0.5) * Wildlife.BITE_TIME / 4.0))
	_check(butt == [14, 15, 16, 17], "and butts from there (%s)" % [butt])
	c.free()


## The black grouse (tools/art/grouse_art.gd): a flyer whose wing beats are its walk frames and
## whose steps on the ground are its hop frames (`walks`), played by the path as a walker's.
func _test_grouse_states() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var kind := "animals:grouse"
	var k = c.looks.get(kind)
	_check(k != null and k.frames == 20 and k.walk == 4 and k.hop == 4 and k.attack == 0 and k.run == 0 and k.hurt == 4 and k.death == 4 and k.idle_anim,
		"the grouse's row: 20 frames, the wing beat, the steps, hurt and death four each, the idle one animation")
	if k == null:
		c.free()
		return
	var w := RemoteWildlife.new()
	c.wildlife = w
	var a := RemoteWildlife.Animal.new()
	a.kind = kind
	a.pos = Vector3(10.0, 3.0, 10.0)
	w.animals.append(a)
	c._on_born(a)
	var look = c._looks[a]
	var now := Time.get_ticks_msec() * 0.001
	var seen := {}
	a.flying = true
	for i in 8:
		seen[c._frame(a, look, float(i), now)] = true
	_check(seen.size() == 4 and seen.keys().all(func(f: int) -> bool: return f >= 1 and f < 5),
		"the grouse beats its wings in the air (%s)" % [seen.keys()])
	seen.clear()
	a.flying = false
	a.moving = true
	for i in 12:
		look.walked = i * 0.12
		seen[c._frame(a, look, 0.0, now)] = true
	_check(seen.size() == 4 and seen.keys().all(func(f: int) -> bool: return f >= 8 and f < 12),
		"the grouse walks on the ground in its steps, never sitting between them (%s)" % [seen.keys()])
	a.moving = false
	look.hurt_at = now
	_check(c._frame(a, look, 0.0, now) == 12, "a blow landed: the grouse flinches")
	c.free()


## The birds drawn by hand (tools/art/<bird>_art.gd): a row of 13 frames, the wing beat and the
## steps or hops on the ground four each, no hurt (a struck one flashes red on its own frame) and
## one frame of death; the wing beats play in the air, the ground frames as it goes about.
func _test_hand_bird_states(kind: String, name: String, walks: bool) -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var k = c.looks.get(kind)
	_check(k != null and k.frames == 13 and k.walk == 4 and k.hop == 4 and k.attack == 0 and k.run == 0 and k.hurt == 0 and k.death == 1 and k.idle_anim,
		"%s's row: 13 frames, the wing beat and the ground frames four each, no hurt, one of death, the idle one animation" % name)
	if k == null:
		c.free()
		return
	var w := RemoteWildlife.new()
	c.wildlife = w
	var a := RemoteWildlife.Animal.new()
	a.kind = kind
	a.pos = Vector3(10.0, 3.0, 10.0)
	w.animals.append(a)
	c._on_born(a)
	var look = c._looks[a]
	var now := Time.get_ticks_msec() * 0.001
	var seen := {}
	a.flying = true
	for i in 8:
		seen[c._frame(a, look, float(i), now)] = true
	_check(seen.size() == 4 and seen.keys().all(func(f: int) -> bool: return f >= 1 and f < 5),
		"%s beats its wings in the air (%s)" % [name, seen.keys()])
	seen.clear()
	a.flying = false
	a.moving = true
	for i in 24:
		look.walked = i * 0.06
		seen[c._frame(a, look, 0.0, now)] = true
	var ground: Array = seen.keys().filter(func(f: int) -> bool: return f >= 8 and f < 12)
	_check(ground.size() == 4 and seen.size() == (4 if walks else 5) and seen.keys().all(func(f: int) -> bool: return f == 0 or f >= 8 and f < 12),
		"%s goes about on the ground in its %s (%s)" % [name, "steps" if walks else "hops", seen.keys()])
	a.moving = false
	look.hurt_at = now
	_check(c._frame(a, look, 0.0, now) < 8, "a blow landed: %s keeps its own frame (no hurt frames)" % name)
	c.free()


## The squirrel (tools/art/squirrel_art.gd, drawn by hand): a row of 13 frames, the walk and the
## run four each, no hurt and one frame of death; it bounds through its run as it flees, hops
## about in its walk, plays its idle as one animation.
func _test_squirrel_states() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var kind := "animals:squirrel"
	var k = c.looks.get(kind)
	_check(k != null and k.frames == 13 and k.walk == 4 and k.attack == 0 and k.run == 4 and k.hurt == 0 and k.death == 1 and k.idle_anim,
		"the squirrel's row: 13 frames, the walk and the run four each, no hurt, one of death, the idle one animation")
	if k == null:
		c.free()
		return
	var w := RemoteWildlife.new()
	c.wildlife = w
	var a := RemoteWildlife.Animal.new()
	a.kind = kind
	a.pos = Vector3(10.0, 3.0, 10.0)
	w.animals.append(a)
	c._on_born(a)
	var look = c._looks[a]
	var now := Time.get_ticks_msec() * 0.001
	var seen := {}
	a.moving = true
	a.state = "flee"
	for i in 12:
		look.walked = i * 0.25
		seen[c._frame(a, look, 0.0, now)] = true
	_check(seen.size() == 4 and seen.keys().all(func(f: int) -> bool: return f >= 8 and f < 12),
		"the squirrel bounds through its run frames as it flees (%s)" % [seen.keys()])
	seen.clear()
	a.state = "wander"
	for i in 12:
		look.walked = i * 0.15
		seen[c._frame(a, look, 0.0, now)] = true
	_check(seen.size() == 4 and seen.keys().all(func(f: int) -> bool: return f >= 1 and f < 5),
		"the squirrel hops about in its walk frames (%s)" % [seen.keys()])
	a.moving = false
	var idle: Array[int] = []
	look.change_at = now
	var t: float = now
	for i in 4:
		idle.append(c._frame(a, look, 0.0, t + i * (CreaturesView.IDLE_FRAME + 0.01) + 0.01))
	_check(idle == [5, 6, 7, 0], "the squirrel's idle plays through and it sits again (%s)" % [idle])
	c.free()


## The deer (tools/art/deer_art.gd, from the user's reference): a row of 20 frames, the walk,
## run, hurt and death four each and no attack (so the run follows the idle); it gallops as
## it flees, walks about, plays its hurt frames as a blow lands and its idle as one
## animation; killed, it falls through its frames of death and lies on the last.
func _test_deer_states() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var kind := "animals:deer"
	var k = c.looks.get(kind)
	_check(k != null and k.frames == 20 and k.walk == 4 and k.attack == 0 and k.run == 4 and k.hurt == 4 and k.death == 4 and k.idle_anim,
		"the deer's row: 20 frames, the walk, run, hurt and death four each, no attack, the idle one animation")
	if k == null:
		c.free()
		return
	var w := RemoteWildlife.new()
	c.wildlife = w
	var a := RemoteWildlife.Animal.new()
	a.kind = kind
	a.pos = Vector3(10.0, 3.0, 10.0)
	w.animals.append(a)
	c._on_born(a)
	var look = c._looks[a]
	var now := Time.get_ticks_msec() * 0.001
	var seen := {}
	a.moving = true
	a.state = "flee"
	for i in 12:
		look.walked = i * 0.25
		seen[c._frame(a, look, 0.0, now)] = true
	_check(seen.size() == 4 and seen.keys().all(func(f: int) -> bool: return f >= 8 and f < 12),
		"the deer gallops through its run frames as it flees (%s)" % [seen.keys()])
	seen.clear()
	a.state = "wander"
	for i in 12:
		look.walked = i * 0.15
		seen[c._frame(a, look, 0.0, now)] = true
	_check(seen.size() == 4 and seen.keys().all(func(f: int) -> bool: return f >= 1 and f < 5),
		"the deer walks about in its walk frames (%s)" % [seen.keys()])
	a.moving = false
	look.hurt_at = now
	_check(c._frame(a, look, 0.0, now) == 12 and c._frame(a, look, 0.0, now + CreaturesView.HURT_FRAME * 2.5) == 14,
		"a blow landed: the deer's hurt frames one after another")
	_check(c._frame(a, look, 0.0, now + CreaturesView.HURT_FRAME * 4.5) == 0 and look.hurt_at < 0.0, "then the deer stands again")
	var idle: Array[int] = []
	var t: float = look.change_at
	for i in 4:
		idle.append(c._frame(a, look, 0.0, t + i * (CreaturesView.IDLE_FRAME + 0.01) + 0.01))
	_check(idle == [5, 6, 7, 0], "the deer's idle plays through and it stands again (%s)" % [idle])
	var key := Vector2i(0, 0)
	var drop := ["animals:carcass", a.pos + Vector3(0.2, 0.0, 0.0), 0.0, {"n": 1, "body": kind}]
	c._lay_bodies(key, [drop], false, now)
	var lying: Array = c._bodies.get(key, {}).values()
	_check(lying.size() == 1 and look.body == lying[0], "the deer's body waits for it to go")
	if lying.size() != 1:
		c.free()
		return
	var b = lying[0]
	c.flinch(a, 0.3, a.pos - Vector3(1.0, 0.0, 0.0))
	var sprite: MeshInstance3D = look.sprite
	c._on_gone(a)
	c._bodies_step(b.dies_at + CreaturesView.DEATH_FRAME * 1.5)
	_check(b.sprite == sprite and b.frame == 1 and c._dying.has(b), "killed, the deer falls through its frames of death")
	c._bodies_step(b.dies_at + CreaturesView.DEATH_FRAME * 10.0)
	_check(b.frame == 3 and c._dying.is_empty() and sprite.material_override == c.looks[kind].material(0, b.view * 20 + 19),
		"and lies on its last")
	c.hide_bodies(key)
	c.free()


## A salmon of the run seen from above: its back as it swims up the picture, its belly down it, its side across it; its
## ripples rise at its tail, behind it whichever way it is drawn. In a leap it shows the leap's own frames, and one that
## falls back from a fall drops tail first, not turned round.
func _test_salmon_leap() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var w := RemoteWildlife.new()
	c.wildlife = w
	for kind: String in ["animals:spawning_sockeye", "animals:roe_sockeye", "animals:spawning_atlantic", "animals:roe_atlantic",
			"animals:spawning_pink", "animals:roe_pink"]:
		var a := RemoteWildlife.Animal.new()
		a.kind = kind
		a.pos = Vector3(10.0, 3.0, 10.0)
		_check(c.tail(a) == a.pos, "one not drawn yet has its tail where it is")
		w.animals.append(a)
		c._on_born(a)
		var look = c._looks[a]
		var k = c.looks[kind]
		_check(c.leaps(a) and k.leap == 3 and k.views == 3, "%s leaps and is drawn from three sides" % kind)
		for way: Array in [[PixelView.up, CreaturesView.BACK], [-PixelView.up, CreaturesView.FRONT], [PixelView.right, CreaturesView.SIDE], [-PixelView.right, CreaturesView.SIDE]]:
			var d: Vector2 = way[0]
			a.pos += Vector3(d.x, 0.0, d.y) * 0.1
			c._went(a, look, 1.0)
			var behind: Vector3 = c.tail(a) - a.pos
			var off := Vector2(behind.x, behind.z)
			_check(look.view == way[1] and off.normalized().dot(d) < -0.99 and off.length() > 0.1 and off.length() < k.body.x,
				"%s going %s shows view %d, its tail %.2f behind" % [kind, d, look.view, off.length()])
		a.pos += Vector3(PixelView.up.x, 0.0, PixelView.up.y) * 0.1
		c._went(a, look, 1.0)
		var row: int = k.frames - k.leap
		var shown: Array[int] = []
		for hop: float in [0.1, 0.5, 0.9]:
			a.hop = hop
			shown.append(c._frame(a, look, 0.0, 1.0))
		_check(shown == [row, row + 1, row + 2], "%s rises, turns over and falls in its leap's frames: %s" % [kind, shown])
		look.leaping = true
		a.pos -= Vector3(PixelView.up.x, 0.0, PixelView.up.y) * 0.1
		c._went(a, look, 1.0)
		_check(look.view == CreaturesView.BACK, "falling back it is not turned round")
	var perch := RemoteWildlife.Animal.new()
	perch.kind = "animals:perch"
	_check(not c.leaps(perch), "a perch has no leap of its own")
	c.free()


## The hulls drawn (Boats.keels).
class Hulls:
	var by := []

	func keels() -> Array:
		return by


## A fish by a hull is told to its picture so, past how deep it swims (sprite_water.gdshader BY_HULL), and no more once the
## hull has gone on; one far from any is let be.
func _test_by_hull() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	c.wildlife = RemoteWildlife.new()
	c.boats = Hulls.new()
	var looks := []
	for x: float in [10.0, 30.0]:
		var a := RemoteWildlife.Animal.new()
		a.kind = "animals:spawning_sockeye"
		a.pos = Vector3(x, 3.0, 10.0)
		c.wildlife.animals.append(a)
		c._on_born(a)
		looks.append(c._looks[a])
		looks[-1].depth = 0.25
		c._tell_depth(looks[-1])
	var told := func() -> Array:
		c._under_hulls()
		return looks.map(func(look) -> float: return look.sprite.scale.y)
	_check(told.call() == [1.25, 1.25], "with no hull about a fish's picture is told how deep it swims: %s" % [told.call()])
	c.boats.by = [[Vector2(10.5, 10.0), Vector2.RIGHT, 0.6, 0.45]]
	_check(told.call() == [1.25 + CreaturesView.BY_HULL, 1.25], "and that a hull is by it: %s" % [told.call()])
	looks[0].leaping = true
	looks[0].sprite.scale.y = 1.0
	_check(told.call()[0] == 1.0, "out of the water nothing of that")
	looks[0].leaping = false
	c._tell_depth(looks[0])
	_check(told.call()[0] == 1.25 + CreaturesView.BY_HULL, "back in it by the hull it is told again")
	c.boats.by = []
	_check(told.call() == [1.25, 1.25], "the hull gone on, no more: %s" % [told.call()])
	_check(CreaturesView.UnderwaterShader.code.contains("const float BY_HULL = %.1f;" % CreaturesView.BY_HULL), "the shader reads the same scale")
	c.free()
