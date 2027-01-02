extends "res://tests/unit/test_case.gd"
## The creatures' view: the drawn animals' states, a flinch when hit.

const CreaturesView := preload("res://src/client/game/creatures.gd")
const RemoteWildlife := preload("res://src/client/net/remote_wildlife.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const Flinch := preload("res://src/client/common/flinch.gd")
const Incline := preload("res://src/client/game/incline.gd")


func run() -> void:
	_test_animal_flinch()
	_test_ready_looks()
	_test_taken_whole()
	_test_boar_states()
	_test_bear_states()
	_test_drawn_states("animals:fox", "the fox")
	_test_drawn_states("animals:rabbit", "the hare")
	_test_drawn_states("animals:squirrel", "the squirrel", 0, "animals:small_carcass", 0)
	_test_drawn_states("animals:hedgehog", "the hedgehog", 0, "animals:small_carcass", 0)
	_test_drawn_states("animals:deer", "the deer", 6, "animals:carcass")
	_test_drawn_states("animals:cat", "the wildcat", 6)
	_test_frog_hops()
	_test_wolf_states()
	_test_cattle_states()
	_test_idle_times()
	_test_viper_coils()
	_test_grouse_states()
	for bird: Array in [["animals:sparrow", "the sparrow", false], ["animals:crow", "the crow", true],
			["animals:duck", "the duck", true], ["animals:owl", "the owl", false]]:
		_test_hand_bird_states(bird[0], bird[1], bird[2])
	_test_salmon_leap()
	_test_by_hull()
	_test_incline()
	_test_frames_kept()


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
	_check(roundf(off.y) == Flinch.UP and roundf(along) == Flinch.PX,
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


## One making ready for a blow looks at the player only when it is after them: a cat crouched before a mouse looks at the mouse,
## though the player stands behind it.
func _test_ready_looks() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	c.wildlife = RemoteWildlife.new()
	c.tracks = Focus.new()
	var a := RemoteWildlife.Animal.new()
	a.kind = "animals:house_cat"
	a.pos = Vector3(10.0, 3.0, 10.0)
	c.wildlife.animals.append(a)
	c._on_born(a)
	c.tracks.focus = a.pos - Vector3(2.0, 0.0, 0.0)
	var look = c._looks[a]
	var east := signf(PixelView.screen_dir(Vector2(1.0, 0.0)).x)
	a.state = "windup"
	a.facing = 1.0
	c._frame(a, look, 0.0, 1.0)
	_check(look.view == CreaturesView.SIDE and look.side == east, "a cat ready for a mouse looks at it, its back to the player (%s)" % look.side)
	a.after_me = true
	c._frame(a, look, 0.0, 1.1)
	_check(look.side == -east, "one after the player looks at them (%s)" % look.side)
	c.free()


## One swallowed or carried off is not seen any more at once; another that went waits for its body a moment.
func _test_taken_whole() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var w := RemoteWildlife.new()
	c.wildlife = w
	w.born.connect(c._on_born)
	w.gone.connect(c._on_gone)
	for id in [1, 2]:
		w.take_born([id, "animals:mouse", 0, Vector3(10.0 + id, 3.0, 10.0)])
	w.take_gone([1, true])
	_check(c._fallen.is_empty() and w.animals.size() == 1, "a mouse a cat took leaves no picture of it")
	w.take_gone([2])
	_check(c._fallen.size() == 1 and w.animals.is_empty(), "one that went waits for its body")
	c._bodies_step(INF)
	c.free()


class Focus:
	extends RefCounted
	var focus := Vector3.ZERO


## The boar (tools/art/animals/beasts.py): a row of 61 frames; it gallops as it flees, walks about, paws the ground as it warns, plays
## its hurt frames as a blow lands and lowers its head to the ground at peace. Killed, its carcass
## comes before its going and waits for it, takes its sprite and falls as the blow lands,
## then lies on its last frame of death till taken; one in a chunk coming in view lies dead
## at once.
func _test_boar_states() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var kind := "animals:boar"
	var k = c.looks.get(kind)
	_check(k != null and k.frames == 63 and k.walk == 12 and k.attack == 6 and k.limp == 12 and k.kneel == 2 and k.sit == 2 and k.run == 10 and k.hurt == 3 and k.death == 7 and k.breathes,
		"the boar's row: 63 frames, the walk and the limp twelve each, the run ten, the attack six, the hurt three, the death seven, lying down two, asleep two")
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
	var row := _row(k)
	var seen := {}
	_check(_going(c, a, look, "flee", now) == row.run, "it gallops through its run frames as it flees")
	_check(_going(c, a, look, "wander", now) == row.walk, "it walks about in its walk frames")
	look.stepping = false
	_check(_strike(c, a, look, 1.0, 3) == [row.attack.slice(0, 3), row.attack.slice(3)], "it paws the ground making ready, then runs its tusks in")
	a.state = "warn"
	seen.clear()
	for i in 12:
		seen[c._frame(a, look, 0.0, now + i * CreaturesView.WARN_FRAME)] = true
	_check(seen.size() == 3 and seen.has_all(row.attack.slice(0, 3)), "warning one off, it paws the ground (%s)" % [seen.keys()])
	a.state = "wander"
	look.hurt_at = now
	_check(c._frame(a, look, 0.0, now) == row.hurt[0] and c._frame(a, look, 0.0, now + CreaturesView.HURT_FRAME * 2.5) == row.hurt[2],
		"a blow landed: its hurt frames one after another")
	_check(c._frame(a, look, 0.0, now + CreaturesView.HURT_FRAME * 3.5) == 0 and look.hurt_at < 0.0, "then it stands again")
	_check_peace(c, a, look, "the boar", now + 10.0)
	a.state = "wander"
	look.stepping = false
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
	c._bodies_step(b.dies_at + Flinch.WHITE_TIME * 0.5)
	_check(b.frame == 0 and PixelView.sprite_flash(sprite) == PixelView.FLASH_WHITE, "it is white as the blow that kills it lands")
	c._bodies_step(b.dies_at + Flinch.WHITE_TIME * 1.1)
	_check(PixelView.sprite_flash(sprite) == PixelView.FLASH_STEPS, "then red, as a flinch is")
	b.dies_at = Time.get_ticks_msec() * 0.001
	_check(c.finish(0.2), "one's own blow kills it")
	c._bodies_step(b.dies_at - 0.1)
	_check(b.dies_at > Time.get_ticks_msec() * 0.001 + 0.15 and PixelView.sprite_flash(sprite) == PixelView.FLASH_WHITE, "it stands white before it falls")
	c._bodies_step(b.dies_at + CreaturesView.DEATH_FRAME * 1.5)
	_check(b.frame == 1 and c._dying.has(b), "it falls through its frames of death")
	c._bodies_step(b.dies_at + CreaturesView.DEATH_FRAME * 3.5)
	_check(b.frame == 3 and c._dying.has(b) and PixelView.sprite_flash(sprite) == 0, "the red gone before it lies")
	c._bodies_step(b.dies_at + CreaturesView.DEATH_FRAME * 10.0)
	_check(b.frame == 6 and c._dying.is_empty() and sprite.material_override == c.looks[kind].material(0, (b.view + 1) * k.frames - 1),
		"and lies on its last")
	_check(was_falling and not c.falling(key, drop) and not c.falling(key, ["animals:carcass", drop[1], 0.0, 1]),
		"the action button waits while it is to fall or falls, and takes it lying (Controls.front_body)")
	c._lay_bodies(key, [drop], false, now + 5.0)
	_check(c._bodies[key].values()[0] == b, "it lies on while the carcass does")
	c._lay_bodies(key, [], false, now + 6.0)
	_check(not c._bodies.has(key) and b.sprite == null, "taken up, it is gone")
	c._lay_bodies(key, [drop], true, now + 7.0)
	var old = c._bodies[key].values()[0]
	_check(old.frame == 6 and old.sprite != null and c._dying.is_empty(), "one that lay there before its chunk came in view lies dead at once")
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


## The bear (tools/art/animals/beasts.py): a row of 70 frames; it strikes through its thirteen attack frames and,
## killed, lies on its last frame of death.
func _test_bear_states() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var kind := "animals:bear"
	var k = c.looks.get(kind)
	_check(k != null and k.frames == 70 and k.walk == 12 and k.attack == 13 and k.limp == 12 and k.kneel == 2 and k.sit == 2 and k.run == 10 and k.hurt == 3 and k.death == 7 and k.breathes,
		"the bear's row: 70 frames, the walk and the limp twelve each, the run ten, the attack thirteen, the hurt three, the death seven, lying down two, asleep two")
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
	var row := _row(k)
	var now := Time.get_ticks_msec() * 0.001
	_check(_strike(c, a, look, 1.0, 7) == [row.attack.slice(0, 6), row.attack.slice(6)], "the bear rears up through the first half of its attack frames and strikes through the rest")
	a.state = "wander"
	look.hurt_at = now
	_check(c._frame(a, look, 0.0, now) == row.hurt[0], "a blow landed: the bear flinches")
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
	_check(b.frame == 6 and c._dying.is_empty() and sprite.material_override == c.looks[kind].material(0, (b.view + 1) * k.frames - 1),
		"killed, the bear lies on its last frame of death")
	c.hide_bodies(key)
	c.free()


## A beast of tools/art/animals/beasts.py that is no danger to a player (a doe keeps them off her fawn): the walk twelve frames, the run ten, `attack`
## of an attack, `limp` of a limp, two asleep; it runs as it flees, walks about, plays its hurt frames as a blow lands,
## stops, grazes and drinks without a jump (_check_peace), lies down to rest and gets up; killed, it falls through its frames of death and lies on
## the last.
func _test_drawn_states(kind: String, name: String, attack := 0, carcass := "animals:small_carcass", limp := 12) -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var k = c.looks.get(kind)
	_check(k != null and k.frames == 43 + k.bow + attack + limp and k.walk == 12 and k.attack == attack and k.limp == limp and k.kneel == 2 and k.sit == 2 and k.run == 10
		and k.hurt == 3 and k.death == 7 and k.breathes,
		"%s's row: the walk twelve, the run ten, %d of an attack, %d of a limp, lying down two, asleep two, the hurt three, the death seven" % [name, attack, limp])
	if k == null:
		c.free()
		return
	var row := _row(k)
	var w := RemoteWildlife.new()
	c.wildlife = w
	var a := RemoteWildlife.Animal.new()
	a.kind = kind
	a.pos = Vector3(10.0, 3.0, 10.0)
	w.animals.append(a)
	c._on_born(a)
	var look = c._looks[a]
	var now := Time.get_ticks_msec() * 0.001
	_check(_going(c, a, look, "flee", now) == row.run, "%s gallops through its run frames as it flees" % name)
	_check(_going(c, a, look, "wander", now) == row.walk, "%s walks about in its walk frames" % name)
	if limp > 0:
		a.limps = true
		_check(_going(c, a, look, "wander", now) == row.limp, "badly hurt %s limps" % name)
		a.limps = false
	look.stepping = false
	look.hurt_at = now
	_check(c._frame(a, look, 0.0, now) == row.hurt[0] and c._frame(a, look, 0.0, now + CreaturesView.HURT_FRAME * 2.5) == row.hurt[2],
		"a blow landed: %s's hurt frames one after another" % name)
	_check(c._frame(a, look, 0.0, now + CreaturesView.HURT_FRAME * 3.5) == 0 and look.hurt_at < 0.0, "then %s stands again" % name)
	_check_peace(c, a, look, name, now + 10.0)
	_check_sleep(c, a, look, name, now + 700.0)
	a.state = "wander"
	var key := Vector2i(0, 0)
	var drop := [carcass, a.pos + Vector3(0.2, 0.0, 0.0), 0.0, {"n": 1, "body": kind}]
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
	_check(b.frame == 6 and c._dying.is_empty() and sprite.material_override == c.looks[kind].material(0, b.view * k.frames + k.frames - 1),
		"and lies on its last")
	c.hide_bodies(key)
	c.free()


## The frog goes in leaps, the game lifting it (`hops`): it takes off, stretches out, falls and lands in the frames of its leap.
func _test_frog_hops() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var k = c.looks.get("animals:frog")
	_check(k != null and k.frames == 17 and k.walk == 8 and k.death == 0,
		"the frog's row: 17 frames, eight of the leap")
	if k == null:
		c.free()
		return
	var w := RemoteWildlife.new()
	c.wildlife = w
	var a := RemoteWildlife.Animal.new()
	a.kind = "animals:frog"
	a.pos = Vector3(10.0, 3.0, 10.0)
	w.animals.append(a)
	c._on_born(a)
	var look = c._looks[a]
	var leap: Array[int] = []
	for hop: float in [0.05, 0.2, 0.3, 0.45, 0.55, 0.7, 0.8, 0.95]:
		a.hop = hop
		leap.append(c._frame(a, look, 0.0, 0.0))
	_check(leap == [1, 2, 3, 4, 5, 6, 7, 8], "the frog leaps through its eight frames (%s)" % [leap])
	c.free()


## The wolf (tools/art/animals/write_small.py): a row of 56 frames for each view of each of its four coats. It howls while its
## voice lasts, the way it stands, and leaves off to go or to warn one off; a rooster turns sideways to crow.
func _test_wolf_states() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var kind := "animals:wolf"
	var k = c.looks.get(kind)
	_check(k != null and k.frames == 56 and k.walk == 12 and k.attack == 5 and k.cry == 6 and k.kneel == 2 and k.sit == 2 and k.run == 10 and k.hurt == 3
		and k.death == 7 and k.views == 3 and k.breeds == 4 and k.variants == 4 and k.coat_colors.size() == 4,
		"the wolf's row: 56 frames, the walk twelve, the run ten, the howl six, the attack five, the death seven, the hurt three, lying down two, asleep two, in four coats")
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
	var row := _row(k)
	_check(_going(c, a, look, "wander", now) == row.walk and _going(c, a, look, "hunt", now) == row.run,
		"it walks about in its walk frames and gallops after its prey")
	_check(_strike(c, a, look, 1.0, 3) == [row.attack.slice(0, 2), row.attack.slice(2)], "it crouches in the first two of its attack frames and leaps through the rest")
	a.state = "wander"
	_check_sleep(c, a, look, "the wolf", now)
	a.state = "wander"
	look.view = CreaturesView.FRONT
	c.cry(a, 3.0)
	var howl: Array[int] = []
	for i in 6:
		howl.append(c._frame(a, look, 0.0, look.cry_at + 0.25 + i * 0.5))
	_check(howl == row.cry and look.view == CreaturesView.FRONT, "it howls while its voice lasts, the way it stands (%s)" % [howl])
	_check(c._frame(a, look, 0.0, look.cry_at + 3.01) == 0 and look.cry_at < 0.0, "then it stands")
	c.cry(a, 3.0)
	a.state = "warn"
	_check(c._frame(a, look, 0.0, look.cry_at + 0.1) == row.attack[0] and look.cry_at < 0.0, "it leaves off howling to warn one off")
	c.cry(a, 3.0)
	_check(_going(c, a, look, "wander", now) == row.walk and look.cry_at < 0.0, "and as it goes")
	look.hurt_at = now
	_check(c._frame(a, look, 0.0, now) == row.hurt[0], "a blow landed: it flinches")
	var key := Vector2i(0, 0)
	c._lay_bodies(key, [["animals:carcass", a.pos, 0.0, {"n": 1, "body": kind, "tint": 3}]], false, now)
	c.flinch(a, 0.3, a.pos - Vector3(1.0, 0.0, 0.0))
	var b = c._bodies[key].values()[0]
	c._on_gone(a)
	c._bodies_step(b.dies_at + CreaturesView.DEATH_FRAME * 10.0)
	_check(b.frame == 6 and b.sprite.material_override == k.material(3, (b.view + 1) * k.frames - 1), "killed, a white one lies white on its last frame of death")
	c.hide_bodies(key)
	var rooster := RemoteWildlife.Animal.new()
	rooster.kind = "animals:rooster"
	w.animals.append(rooster)
	c._on_born(rooster)
	c._looks[rooster].view = CreaturesView.FRONT
	c.cry(rooster, 1.4)
	_check(c._looks[rooster].view == CreaturesView.SIDE, "a rooster, whose crow is drawn from the side alone, turns so to crow")
	c.free()


## The cattle (tools/art/animals/write_small.py): a row for each view of each of five coats, the cow's twice, her udder full
## and milked. A bull warning one off paws the ground, its two first attack frames to and fro, and its charge goes on from
## the second of them.
func _test_cattle_states() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	for one: Array in [["animals:cow", 49, 2], ["animals:bull", 54, 1], ["animals:calf", 49, 1]]:
		var k = c.looks.get(one[0])
		_check(k != null and k.frames == one[1] and k.walk == 12 and k.cry == 3 and k.kneel == 2 and k.sit == 3 and k.run == 10 and k.hurt == 3 and k.death == 7
			and k.views == 3 and k.breeds == 5 and k.wools == one[2] and k.variants == 5 and k.warns == (2 if one[1] == 54 else 1),
			"%s: the walk twelve frames, the run ten, the low and the flinch three, the fall seven, lying down two, in five coats" % one[0])
	var w := RemoteWildlife.new()
	c.wildlife = w
	var a := RemoteWildlife.Animal.new()
	a.kind = "animals:bull"
	a.pos = Vector3(10.0, 3.0, 10.0)
	w.animals.append(a)
	c._on_born(a)
	var look = c._looks[a]
	var row := _row(c.looks[a.kind])
	# It stood with its back to the one who struck it.
	look.view = CreaturesView.BACK
	look.side = 1.0
	a.facing = -1.0
	a.state = "warn"
	var paws: Array[int] = []
	for i in 5:
		paws.append(c._frame(a, look, 0.0, 10.0 + (i + 0.5) * CreaturesView.WARN_FRAME))
	_check(paws == [0, 1, 0, 1, 0].map(func(i: int) -> int: return row.attack[i]), "it paws the ground (%s)" % [paws])
	_check(look.view == CreaturesView.SIDE and look.side == signf(PixelView.screen_dir(Vector2(-1.0, 0.0)).x), "turned to the one it warns, not moving a step")
	_check(_strike(c, a, look, 20.0, 3) == [row.attack.slice(0, 2), row.attack.slice(2)], "and so as it makes ready; then it butts")
	c.free()


## The frames of each state in a row of kind `k`, in the order they are drawn in: `idle` is what the others leave.
static func _row(k) -> Dictionary:
	var parts := {"walk": k.walk, "idle": 0, "hop": k.hop, "attack": k.attack, "limp": k.limp, "cry": k.cry, "kneel": k.kneel,
		"sit": k.sit, "run": k.run, "hurt": k.hurt, "death": k.death, "leap": k.leap, "ridden": k.ridden, "sits_up": k.sits_up, "fetching": k.fetching, "root": k.root, "petted": k.petted}
	parts.idle = k.frames - 1
	for part: String in parts:
		if part != "idle":
			parts.idle -= parts[part]
	var out := {}
	var at := 1
	for part: String in parts:
		out[part] = range(at, at + parts[part])
		at += parts[part]
	return out


## The frames shown, sorted, as animal `a` goes three units in state `state`.
func _going(c, a, look, state: String, now: float) -> Array:
	var seen := {}
	a.moving = true
	a.state = state
	for i in 150:
		look.walked = i * 0.02
		seen[c._frame(a, look, 0.0, now)] = true
	a.moving = false
	a.state = "wander"
	var list := seen.keys()
	list.sort()
	return list


## The frames animal `a` shows one after another as it stands in state `state` for `seconds` from `from` on, looked at
## sixty times a second; the same one twice in a row is told once.
func _passing(c, a, look, state: String, from: float, seconds: float) -> Array:
	a.moving = false
	a.state = state
	var out := []
	for i in int(seconds * 60.0):
		var f: int = c._frame(a, look, 0.0, from + i / 60.0)
		if out.is_empty() or out[-1] != f:
			out.append(f)
	return out


## Animal `a`, stopped in the middle of a step, ends it and stands; for minutes at peace it shows every one of its idle
## frames, its head never at the ground (`graze`) nor up from it without the frames between (`bow`).
func _check_peace(c, a, look, name: String, now: float) -> void:
	var k = c.looks[a.kind]
	var row := _row(k)
	_going(c, a, look, "wander", now)
	var stop := _passing(c, a, look, "wander", now, 1.0)
	stop = stop.slice(0, stop.find(0) + 1)
	_check(not stop.is_empty() and stop.slice(0, -1).all(func(f: int) -> bool: return f in row.walk), "%s ends its step and stands (%s)" % [name, stop])
	var idle := _passing(c, a, look, "wander", now + 1.0, 600.0)
	var shown := {}
	var jumps := []
	var low := range(k.low, k.low + k.lows)
	var steps := [0] + range(k.low - k.bow, k.low)
	for i in idle.size():
		shown[idle[i]] = true
		if i == 0:
			continue
		var was: int = idle[i - 1]
		var f: int = idle[i]
		if f in low and not was in low and was != steps[-1] or was in low and not f in low and f != steps[-1]:
			jumps.append([was, f])
	_check(row.idle.all(func(f: int) -> bool: return shown.has(f)) and shown.size() == row.idle.size() + 1, "%s shows all its idle frames at peace (%s)" % [name, shown.keys()])
	_check(jumps.is_empty(), "%s lowers its head and lifts it through the frames between (%s)" % [name, jumps])
	# Its head up first, wherever the minutes at peace left it.
	_passing(c, a, look, "alert", now + 601.0, 1.0)
	var drinks := _passing(c, a, look, "drink", now + 602.0, 3.0)
	_check(drinks.size() > k.bow + 1 and drinks.slice(-2).all(func(f: int) -> bool: return f in low), "drinking, %s has its head down (%s)" % [name, drinks])
	var up := _passing(c, a, look, "alert", now + 605.0, 1.0)
	_check(up[-1] == 0, "come near, %s has its head up (%s)" % [name, up])


## Animal `a` lies down through its frames of kneeling, breathes asleep, and gets up the way it lay down.
func _check_sleep(c, a, look, name: String, now: float) -> void:
	var row := _row(c.looks[a.kind])
	look.stepping = false
	look.idle = 0
	look.change_at = now + 1.0
	var stands: int = c._frame(a, look, 0.0, now)
	var down := _passing(c, a, look, "rest", now, 6.0)
	_check(stands == 0 and down.slice(0, 2) == row.kneel and down.slice(2).all(func(f: int) -> bool: return f in row.sit.slice(-2)) and down.size() > 4,
		"at rest %s lies down and breathes asleep (%s)" % [name, down])
	var up := _passing(c, a, look, "wander", now + 6.0, 1.0)
	_check(up.slice(0, 3) == [row.kneel[1], row.kneel[0], 0], "%s gets up (%s)" % [name, up])


## The frames animal `a` shows from `now` on as it makes ready and as it strikes (`blows` moments of the blow), each once, in order.
func _strike(c, a, look, now: float, blows: int) -> Array:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	var out := [[], []]
	a.moving = false
	a.state = "windup"
	for i in 24:
		var f: int = c._frame(a, look, 0.0, now + i * float(spec.windup) / 24.0)
		if not f in out[0]:
			out[0].append(f)
	a.state = "bite"
	c._frame(a, look, 0.0, now + 5.0)
	for i in blows:
		out[1].append(c._frame(a, look, 0.0, now + 5.0 + (i + 0.5) * Wildlife.blow_time(spec) / blows))
	return out


## The black grouse (tools/art/animals/small_birds.py): a flyer whose wing beats are its walk frames and
## whose steps on the ground are its hop frames (`walks`), played by the path as a walker's.
func _test_grouse_states() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var kind := "animals:grouse"
	var k = c.looks.get(kind)
	_check(k != null and k.frames == 37 and k.walk == 12 and k.hop == 8 and k.attack == 0 and k.run == 0 and k.hurt == 4 and k.death == 6,
		"the grouse's row: 37 frames, the wing beat twelve, the steps eight, the hurt four, the death six")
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
	var row := _row(k)
	var seen := {}
	a.flying = true
	for i in 160:
		seen[c._frame(a, look, i / 16.0, now)] = true
	_check(seen.size() == 12 and seen.has_all(row.walk),
		"the grouse beats its wings in the air (%s)" % [seen.keys()])
	seen.clear()
	a.flying = false
	a.moving = true
	for i in 60:
		look.walked = i * 0.02
		seen[c._frame(a, look, 0.0, now)] = true
	_check(seen.size() == 8 and seen.has_all(row.hop),
		"the grouse walks on the ground in its steps, never sitting between them (%s)" % [seen.keys()])
	a.moving = false
	look.hurt_at = now
	_check(c._frame(a, look, 0.0, now) == row.hurt[0], "a blow landed: the grouse flinches")
	c.free()


## The birds drawn by hand (tools/art/<bird>_art.gd): a row of the wing beat, twelve, and
## the steps or hops on the ground, eight, no hurt (a struck one flashes red on its own frame) and
## six frames of death; the wing beats play in the air, the ground frames as it goes about.
func _test_hand_bird_states(kind: String, name: String, walks: bool) -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var k = c.looks.get(kind)
	_check(k != null and k.frames == (33 if k.bow > 0 else 30) and k.walk == 12 and k.hop == 8 and k.attack == 0 and k.run == 0 and k.hurt == 0 and k.death == 6,
		"%s's row: the wing beat twelve, the ground frames eight, no hurt, six of death" % name)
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
	var row := _row(k)
	var seen := {}
	a.flying = true
	for i in 160:
		seen[c._frame(a, look, i / 16.0, now)] = true
	_check(seen.size() == 12 and seen.has_all(row.walk),
		"%s beats its wings in the air (%s)" % [name, seen.keys()])
	seen.clear()
	a.flying = false
	a.moving = true
	for i in 150:
		look.walked = i * 0.01
		seen[c._frame(a, look, 0.0, now)] = true
	_check(seen.has_all(row.hop) and seen.size() == (8 if walks else 9) and (walks or seen.has(0)),
		"%s goes about on the ground in its %s (%s)" % [name, "steps" if walks else "hops", seen.keys()])
	a.moving = false
	look.hurt_at = now
	_check(c._frame(a, look, 0.0, now) in [0] + row.walk + row.idle, "a blow landed: %s keeps its own frame (no hurt frames)" % name)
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
		_check(c.leaps(a) and k.leap == 7 and k.views == 3, "%s leaps and is drawn from three sides" % kind)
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
		_check(shown == [row, row + 3, row + 6], "%s rises, turns over and falls in its leap's frames: %s" % [kind, shown])
		look.leaping = true
		a.pos -= Vector3(PixelView.up.x, 0.0, PixelView.up.y) * 0.1
		c._went(a, look, 1.0)
		_check(look.view == CreaturesView.BACK, "falling back it is not turned round")
	var perch := RemoteWildlife.Animal.new()
	perch.kind = "animals:perch"
	_check(not c.leaps(perch), "a perch has no leap of its own")
	c.free()


## A heron stands at its hunt far longer than it strikes: each of its idle frames is held for a time of its own (`idle_times`).
func _test_idle_times() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var k = c.looks.get("animals:heron")
	var w := RemoteWildlife.new()
	c.wildlife = w
	var a := RemoteWildlife.Animal.new()
	a.kind = "animals:heron"
	a.pos = Vector3(10.0, 3.0, 10.0)
	w.animals.append(a)
	c._on_born(a)
	var look = c._looks[a]
	var idle: Array = _row(k).idle.slice(0, k.idle_times.size())
	look.change_at = 1.0
	var held := {}
	var order := []
	for i in 600:
		var f: int = c._frame(a, look, 0.0, 1.0 + i / 100.0)
		if f == 0:
			break
		held[f] = held.get(f, 0.0) + 0.01
		if order.is_empty() or order[-1] != f:
			order.append(f)
	var off := 0.0
	for i in idle.size():
		off = maxf(off, absf(held.get(idle[i], 0.0) - float(k.idle_times[i])))
	_check(idle.size() == 9 and order == idle and off < 0.03, "a heron's idle frames show in order, each for its own time (%s, off by %.3f)" % [held, off])
	c.free()


## A viper goes into its rings through the frames it lies down by before it warns, strikes out of them, and glides out of them
## the same way; surprised into making ready at once it is in them at once.
func _test_viper_coils() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var k = c.looks.get("animals:viper")
	var row := _row(k)
	var w := RemoteWildlife.new()
	c.wildlife = w
	var a := RemoteWildlife.Animal.new()
	a.kind = "animals:viper"
	a.pos = Vector3(10.0, 3.0, 10.0)
	w.animals.append(a)
	c._on_born(a)
	var look = c._looks[a]
	_check(k.coils and k.kneel == 4 and c._frame(a, look, 0.0, 1.0) == 0, "a viper lies stretched out")
	var warns := _passing(c, a, look, "warn", 2.0, 2.0)
	_check(warns.slice(0, 4) == row.kneel and warns.slice(4).all(func(f: int) -> bool: return f in row.attack), "it draws into its rings to warn (%s)" % [warns])
	var out := _passing(c, a, look, "wander", 5.0, 1.0)
	var back: Array = row.kneel.duplicate()
	back.reverse()
	_check(out.slice(0, 5) == back + [0], "and out of them the same way (%s)" % [out])
	_check(_passing(c, a, look, "windup", 8.0, 0.1).all(func(f: int) -> bool: return f in row.attack), "making ready to strike at once, it is in them at once")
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


## Ground told by its height in cells at each column along x: water (its surface at 1) where `wet`.
class Hill:
	var height: Callable
	var wet: Callable = func(_x: int) -> bool: return false

	func ground_height(x: float, _z: float) -> float:
		return -1.0 if wet.call(floori(x)) else float(height.call(x))

	func water_col(x: int, _z: int) -> int:
		return 0b10 if wet.call(x) else 0


## A long body is drawn nearer by as much as the ground rises under its length, at the end that is uphill, none on the flat,
## down a slope or by a wall; and its flash, shade and mirroring keep that.
func _test_incline() -> void:
	var cell := WorldData.CELL
	var hill := Hill.new()
	var at := Vector3(10.0, 5.0 * cell, 10.0)
	hill.height = func(_x) -> float: return 5.0
	_check(Incline.lifts(hill, at, 1.25, 1.5) == Vector3.ZERO, "on the flat nothing is lifted")
	var middle := at.x / cell
	hill.height = func(x: float) -> float: return 5.0 + (x - middle) * 0.5
	var lift := Incline.lifts(hill, at, 1.25, 1.25)
	var up := lift.z if PixelView.right.x > 0.0 else lift.x
	var down := lift.x if PixelView.right.x > 0.0 else lift.z
	_check(up >= 0.625 and up < 0.75 and down <= lift.y and lift.y < 0.1, "up a slope the end uphill is lifted by its rise (%s)" % lift)
	hill.height = func(x: float) -> float: return 5.0 if x < middle + 1.0 else 9.0
	_check(Incline.lifts(hill, at, 1.25, 1.25) == Vector3.ZERO, "by a wall it is not drawn over it")
	hill.height = func(_x) -> float: return 2.0
	hill.wet = func(x: int) -> bool: return x < middle + 1.0
	var low := Vector3(at.x, 1.0 * cell, at.z)
	_check(Incline.lifts(hill, low, 1.25, 1.25).length() > cell, "in the water by the bank its end over the sand is lifted to it")
	var sprite := MeshInstance3D.new()
	PixelView.incline_sprite(sprite, Vector3(0.5, 0.125, 1.25))
	PixelView.flash_sprite(sprite, 2)
	PixelView.shade_sprite(sprite, 0.3)
	sprite.basis.x.x = -1.0
	_check(PixelView.sprite_incline(sprite) == Vector3(0.5, 0.125, 1.25) and PixelView.sprite_flash(sprite) == 2
		and absf(PixelView.sprite_shade(sprite) - 0.3) < 1e-4, "the lift, the flash and the shade are told side by side")
	sprite.free()


## The materials of the frames are kept while they are shown, and let go of after many others: every frame of every breed
## once shown stayed for good, and the game in a browser grew by the hour (WA-090).
func _test_frames_kept() -> void:
	var c := CreaturesView.new()
	c._build_looks()
	var frames: CreaturesView.Frames = c.looks["animals:sheep"].kept
	var deer: CreaturesView.Kind = c.looks["animals:deer"]
	var shown := deer.material(0, 1)
	_check(deer.material(0, 1) == shown and deer.material(0, 2) != shown, "a frame has one material, another frame its own")
	var gone: WeakRef = weakref(deer.material(0, 3))
	var most := 0
	var asked := 0
	var uvs := {}
	for kind in ["animals:sheep", "animals:ram", "animals:dog"]:
		var k: CreaturesView.Kind = c.looks[kind]
		for t in k.variants:
			for i in k.pictures:
				var m := k.material(t, i)
				uvs["%s %s %s" % [kind, m.get_shader_parameter("frame_uv"), m.get_shader_parameter("tint")]] = true
				asked += 1
				if asked % 100 == 0:
					deer.material(0, 1)
				most = maxi(most, frames.newer.size() + frames.older.size())
	_check(asked > 4 * CreaturesView.Frames.LOT and uvs.size() == asked, "each frame of each breed is its own picture: %d of %d" % [uvs.size(), asked])
	_check(most <= 2 * CreaturesView.Frames.LOT, "no more than two lots are kept: %d" % most)
	_check(deer.material(0, 1) == shown, "one shown all the while stays the same")
	_check(gone.get_ref() == null, "one not shown for long is let go of")
	c.free()
