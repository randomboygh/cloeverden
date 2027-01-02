extends "res://tests/unit/test_case.gd"
## How a fight feels (FightFx): what a blow and a shot set going by the setting's strength, when the camera goes with a shot
## and what brings it back, the slow last blow, and that nothing of it stays once it is off.

const FightFx := preload("res://src/client/view/effects/fight_fx.gd")
const Settings := preload("res://src/client/ui/settings/settings.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const HurtFx := preload("res://src/client/view/effects/hurt_fx.gd")
const BlowMarks := preload("res://src/client/ui/hud/blow_marks.gd")
const Volumes := preload("res://src/client/common/volumes.gd")
const Flinch := preload("res://src/client/common/flinch.gd")

const FAR := Vector3(12.0, 0.0, 0.0)


class _View:
	var perspective := false
	var follow := Vector3.INF
	var aside := Vector2.ZERO
	var push := Vector2.ZERO
	var zoom := 1.0
	var image_size := Vector2i(200, 400)
	func set_zoom(to: float, _least := 0.82) -> void:
		zoom = to


class _Player:
	extends Node3D
	var work_kind := "slash"
	var held_for := 0.0
	var work_n := 0
	var swing := "slash"
	var work_length := 0.4
	var facing := "s"
	var held := {"active": "right"}
	func drawn_facing() -> String:
		return facing
	var blows := []
	var white := 0.0
	func whiten(seconds: float) -> void:
		white = seconds
	func hold_work(seconds: float) -> void:
		held_for = seconds
	func take_blow(_from: Vector3, power: float) -> void:
		blows.append(power)


class _Aim:
	var drawing := false
	var drawn := 0.0
	func share() -> float:
		return drawn
	func aim_point() -> Vector3:
		return Vector3(5.0, 0.0, 0.0)


class _Controls:
	var aim := _Aim.new()
	var thing := "tools:wooden_bow"
	func held() -> String:
		return thing
	func step() -> Vector2i:
		return Vector2i(1, 0)


class _Beast:
	var state := "idle"
	var gone := false
	var after_me := true
	var kind := "animals:deer"
	var pos := Vector3(3.0, 0.0, 0.0)


class _Wildlife:
	var animals: Array = []
	func by_id(id: int):
		return animals[id] if id < animals.size() else null


class _Creatures:
	var held := 0.0
	var whitens := true
	var bodies := true
	var finished := 0.0
	func finish(seconds: float) -> bool:
		finished = seconds
		return bodies
	func hold(_a, seconds: float) -> void:
		held = seconds
	func kind_of_dying(_id: int) -> String:
		return "animals:deer"


class _Link:
	var by_oneself := true
	func alone() -> bool:
		return by_oneself


class _Duel:
	var duel := {}
	func dueling() -> bool:
		return not duel.is_empty()
	func rival_id() -> int:
		return int(duel.get("with", 0))


class _Others:
	var people := {}
	var falling := []
	func figure_of(id: int):
		return people.get(id)
	func felled(id: int, _seconds: float) -> void:
		falling.append(id)


class _Sound:
	var played := []
	func play(id: String, _at := Vector3.INF, _loud := 1.0, _pitch := 1.0) -> void:
		played.append(id)


class _Hud:
	var struck_by := []
	func struck(_from: Vector3, power: float, mark: String) -> void:
		struck_by.append([power, mark])


class _World:
	func get_cell(_x: int, _y: int, _z: int) -> int:
		return 0


class _Game:
	var view := _View.new()
	var player := _Player.new()
	var controls := _Controls.new()
	var wildlife := _Wildlife.new()
	var creatures := _Creatures.new()
	var link := _Link.new()
	var duel := _Duel.new()
	var others := _Others.new()
	var world := _World.new()
	var world_root := Node3D.new()
	var effects = null
	var sound := _Sound.new()
	var hud := _Hud.new()
	var fight_fx


var game: _Game
var fx


func run() -> void:
	PixelView.set_view(0.0, 0.0)
	for part: Callable in [_test_setting, _test_blow, _test_trails, _test_struck_player, _test_chase, _test_streak, _test_no_chase, _test_brought_back, _test_draw,
			_test_wary, _test_last_blow, _test_duel, _test_off, _test_hurt, _test_hurt_other, _test_voices, _test_marks, _test_shove, _test_freeze, _test_freeze_people]:
		game = _Game.new()
		fx = FightFx.new(game)
		game.fight_fx = fx
		fx._ready()
		part.call()
		fx._pace_back()
		_check(Engine.time_scale == 1.0, "%s: the world goes at its pace after it" % part.get_method())
		fx.free()
		game.player.free()
		game.world_root.free()


func _go(seconds: float) -> void:
	for i in ceili(seconds * 30.0):
		fx.step(1.0 / 30.0)


## A shot from the player that hits `animal` at `to`; its model.
func _shoot(to: Vector3, animal := 99) -> Node3D:
	var node := Node3D.new()
	game.world_root.add_child(node)
	fx.struck({"shot": ["tools:arrow", Vector3.ZERO, to, 0.8], "at": to, "hit": true, "animal": animal}, 0.8, 0.0, node)
	return node


func _test_setting() -> void:
	_check(Settings.DEFAULTS.fight_fx == FightFx.SOFT, "soft as the game comes")
	_check(FightFx.LOOKS.size() == Settings._index_limits().fight_fx, "as many looks as the setting has values")
	for key: String in FightFx.LOOKS[FightFx.SOFT]:
		_check(FightFx.LOOKS[FightFx.BRIGHT].has(key), "the bright look has `%s` too" % key)


func _test_blow() -> void:
	var deer := _Beast.new()
	game.wildlife.animals = [deer]
	game.controls.thing = "tools:iron_sword"
	fx.struck({"at": Vector3(1.0, 0.0, 0.0), "hit": true, "animal": 0}, 0.1, 1.0)
	_check(fx._arcs.size() == 1 and fx._stars.is_empty(), "the arc goes as the blade is swung, the star waits for the blow")
	_go(0.2)
	_check(fx._stars.size() == 1 and not fx._sparks.is_empty(), "the blow lands with a star and sparks")
	_check(game.view.push != Vector2.ZERO and game.player.held_for > 0.0 and game.creatures.held > 0.0, "a jolt, and both stand still")
	_go(1.0)
	_check(fx._arcs.is_empty() and fx._stars.is_empty() and fx._sparks.is_empty() and game.view.push == Vector2.ZERO, "all gone in a second")
	fx.jolts = false
	fx.struck({"at": Vector3(1.0, 0.0, 0.0), "hit": true, "animal": 0}, 0.1)
	_go(0.2)
	_check(game.view.push == Vector2.ZERO and fx._stars.size() == 1, "no jolt with the shake switched off, the rest stays")
	_go(1.0)
	fx.struck({"at": Vector3(1.0, 0.0, 0.0), "hit": false}, 0.1)
	_go(0.2)
	_check(fx._stars.is_empty(), "no star for a blow at the air")


## The trail of a swing (the user's picks of 2026-12-27): a blade leaves one by a strong blow only, a tool now and then by
## itself, along the way it is really swung.
func _test_trails() -> void:
	var at := {"at": Vector3(1.0, 0.0, 0.0), "hit": false}
	game.controls.thing = "tools:iron_sword"
	fx.struck(at, 0.1, 0.1)
	for i in 40:
		game.player.work_n += 1
		fx.step(0.0)
	_check(fx._arcs.is_empty(), "a sword's quick blows leave no trail")
	fx.struck(at, 0.1, 1.0)
	_check(fx._arcs.size() == 1, "a strong one does")
	fx._arcs.clear()
	game.controls.thing = "tools:iron_axe"
	game.player.work_kind = "chop"
	game.player.swing = "chop"
	for i in 200:
		game.player.work_n += 1
		fx.step(0.0)
	_check(fx._arcs.size() > 20 and fx._arcs.size() < 90, "an axe leaves one about every %d swings: %d of 200" % [FightFx.TOOL_TRAIL, fx._arcs.size()])
	fx._arcs.clear()
	game.controls.thing = "tools:iron_pickaxe"
	game.player.swing = "dig"
	for i in 40:
		game.player.work_n += 1
		fx.step(0.0)
	_check(fx._arcs.is_empty(), "digging leaves none")
	# Every blow has a trail for every way the body faces, the west ones flipped; so has the left hand.
	for swing: String in FightFx.TRAILS:
		for way: String in ["s", "se", "e", "ne", "n", "sw", "w", "nw"]:
			game.player.facing = way
			fx._swept(swing, 1.0, 0.0)
			_check(fx._arcs[-1].px.size() > 20 and fx._arcs[-1].flip == way.contains("w"), "%s facing %s has its trail" % [swing, way])
	game.player.held.active = "left"
	for way: String in ["s", "e", "w"]:
		game.player.facing = way
		fx._swept("chop", 1.0, 0.0)
	_check(fx._arcs.slice(-3).map(func(a: Dictionary) -> bool: return a.flip) == [true, false, true],
		"with the left hand in use the trail is the opposite way's, flipped as the figure is")
	fx._arcs.clear()


func _test_struck_player() -> void:
	var near := _Player.new()
	near.position = Vector3(1.0, 0.0, 0.0)
	var far := _Player.new()
	far.position = Vector3(4.0, 0.0, 0.0)
	game.others.people = {3: near, 4: far}
	fx.struck({"at": Vector3(1.0, 0.5, 0.0), "hit": true}, 0.0)
	_go(0.1)
	_check(near.held_for > 0.0 and far.held_for == 0.0, "the player struck stands still, the one farther off does not")
	near.free()
	far.free()


func _test_chase() -> void:
	var node := _shoot(FAR)
	_check(fx.away(), "the camera goes with a shot that kills far off")
	for i in 24:
		node.position = FAR * ((i + 1) / 24.0)
		fx.step(1.0 / 30.0)
	_check(game.view.follow.distance_to(FAR) < 0.5, "it is by the target as the shot lands: %s" % game.view.follow)
	node.free()
	_go(4.0)
	_check(not fx.away() and not game.view.follow.is_finite() and is_equal_approx(game.view.zoom, 1.0), "and comes back by itself")


func _test_streak() -> void:
	for what: String in ["tools:arrow", _burning()]:
		var node := Node3D.new()
		game.world_root.add_child(node)
		fx.trail(node, FAR, what)
		_go(0.1)
		_check(fx._streak.visible == (what == "tools:arrow"), "%s: %s" % [what, "a streak behind it" if what == "tools:arrow" else "its own fire's tail, no streak"])
		node.free()
		_go(1.0)
		_check(fx._shots.is_empty() and not fx._streak.visible, "%s: gone once it has landed" % what)


## A shot that burns, whatever it is called.
func _burning() -> String:
	for id: String in Items.IDS:
		if float(Items.get_item(id).get("shot", {}).get("burning", 0.0)) > 0.0:
			return id
	return ""


func _test_no_chase() -> void:
	_shoot(Vector3(3.0, 0.0, 0.0))
	_check(not fx.away(), "not for a near target")
	var deer := _Beast.new()
	game.wildlife.animals = [deer]
	_shoot(FAR, 0)
	_check(not fx.away(), "nor for one only wounded")
	var bear := _Beast.new()
	bear.state = "charge"
	game.wildlife.animals = [bear]
	_shoot(FAR)
	_check(not fx.away(), "nor with a beast after the player")
	bear.state = "idle"
	game.duel.duel = {"with": 2}
	_shoot(FAR)
	_check(not fx.away(), "nor in a duel")


func _test_brought_back() -> void:
	_shoot(FAR)
	_go(0.2)
	fx.let_go()
	_go(0.6)
	_check(not fx.away(), "a touch brings the camera back")
	_shoot(FAR)
	_go(0.1)
	var bear := _Beast.new()
	bear.state = "charge"
	game.wildlife.animals = [bear]
	_go(0.6)
	_check(not fx.away(), "a beast that attacks meanwhile does too")
	game.wildlife.animals = []
	_shoot(FAR)
	_go(0.1)
	game.player.position = Vector3(1.5, 0.0, 0.0)
	_go(0.6)
	_check(not fx.away(), "and so does the player walking off")


func _test_draw() -> void:
	game.controls.aim.drawing = true
	game.controls.aim.drawn = 0.5
	_go(0.1)
	var half: float = game.view.zoom
	game.controls.aim.drawn = 1.0
	_go(0.7)
	_check(half > 1.0 and game.view.zoom > half and game.view.aside.x > 0.0, "drawn, the view comes nearer and toward the aim")
	_check(fx._dark.visible, "with dark edges")
	game.controls.aim.drawing = false
	_go(3.0)
	_check(is_equal_approx(game.view.zoom, 1.0) and game.view.aside.length() < 0.01 and not fx._dark.visible, "all back once let go")


func _test_wary() -> void:
	var bear := _Beast.new()
	bear.state = "warn"
	game.wildlife.animals = [bear]
	_go(1.0)
	_check(is_equal_approx(game.view.zoom, fx.look.wary), "the camera backs off from a beast making ready: %.2f" % game.view.zoom)
	bear.state = "idle"
	_go(0.5)
	_check(is_equal_approx(game.view.zoom, fx.look.wary), "it stays so a moment, not to come and go")
	_go(3.0)
	_check(is_equal_approx(game.view.zoom, 1.0), "and comes back")
	bear.state = "warn"
	bear.pos = Vector3(FightFx.WARY_REACH + 1.0, 0.0, 0.0)
	_go(1.0)
	_check(is_equal_approx(game.view.zoom, 1.0), "a beast far off does not move it")
	bear.pos = Vector3(3.0, 0.0, 0.0)
	bear.after_me = false
	_go(1.0)
	_check(is_equal_approx(game.view.zoom, 1.0), "nor one near that is after another: a cat at its mouse")


func _test_last_blow() -> void:
	fx.last_blow(Vector3(1.0, 0.0, 0.0))
	fx.step(1.0 / 60.0)
	_check(Engine.time_scale < 1.0 and game.view.zoom > 1.0, "the last blow is slow and near")
	Engine.time_scale = 0.0
	fx.step(0.0)
	_check(Engine.time_scale == 0.0, "the photo mode's standstill is left alone")
	Engine.time_scale = 1.0
	_go(3.0)
	_check(Engine.time_scale == 1.0 and is_equal_approx(game.view.zoom, 1.0), "then all as it was")
	game.link.by_oneself = false
	fx.last_blow(Vector3(1.0, 0.0, 0.0))
	fx.step(1.0 / 60.0)
	_check(Engine.time_scale == 1.0 and game.view.zoom > 1.0, "with others in the world only near, never slow")


func _test_duel() -> void:
	var rival := _Player.new()
	rival.position = Vector3(2.0, 0.0, 0.0)
	game.others.people = {7: rival}
	for outcome: String in ["won", "lost", "draw", "off"]:
		game.duel.duel = {"with": 7}
		fx.step(1.0 / 30.0)
		# The server tells the duel gone before it tells how it ended.
		game.duel.duel = {}
		fx.step(1.0 / 30.0)
		fx.duel_over(outcome)
		_check((fx._last_left > 0.0) == (outcome in ["won", "lost"]), "a duel %s: the last blow %s" % [outcome, "shows" if outcome in ["won", "lost"] else "does not"])
		if outcome == "won":
			_check(fx._last_at == rival.position, "by the one who lost")
		fx._stop()
	rival.free()


func _test_off() -> void:
	_shoot(FAR)
	fx.last_blow(FAR)
	fx.struck({"at": Vector3(1.0, 0.0, 0.0), "hit": true, "animal": 9}, 0.0)
	_go(0.1)
	fx.set_strength(FightFx.OFF)
	_check(Engine.time_scale == 1.0 and game.view.zoom == 1.0 and not game.view.follow.is_finite() and not fx._dark.visible and not fx.away(),
		"switched off in the middle, nothing of it stays")
	_shoot(FAR)
	fx.struck({"at": Vector3(1.0, 0.0, 0.0), "hit": true, "animal": 9}, 0.0)
	fx.last_blow(FAR)
	_go(0.2)
	_check(fx._stars.is_empty() and fx._shots.is_empty() and not fx.away() and Engine.time_scale == 1.0, "off, a fight sets nothing going")
	fx.set_strength(FightFx.BRIGHT)
	fx.last_blow(FAR)
	_go(0.1)
	game.view.perspective = true
	fx.step(1.0 / 30.0)
	_check(game.view.zoom == 1.0 and Engine.time_scale == 1.0, "nor does any of it stay in a perspective view")


## A blow the player takes (Protocol.HURT): how strong it was and what it was by show; off, only the flinch and the thud stay.
func _test_hurt() -> void:
	_check(HurtFx.power_of(3) == 0.0 and HurtFx.power_of(18) == 1.0 and HurtFx.power_of(90) == 1.0, "from a light blow to a heavy one")
	for row: Array in [["animal:animals:bear", "claws"], ["animal:animals:boar", "dent"], ["animal:animals:wolf", "teeth"],
			["animal:gone:beast", "teeth"], ["player:tools:iron_sword", "cut"], ["player:tools:iron_axe", "dent"], ["player:", "dent"]]:
		_check(HurtFx.mark_of(row[0]) == row[1], "%s leaves %s: %s" % [row[0], row[1], HurtFx.mark_of(row[0])])
	fx.hurt(0, FAR, 4, "animal:animals:wolf")
	_check(Volumes._daze_time == INF, "a light blow does not dull the world")
	fx.hurt(0, FAR, 18, "animal:animals:bear")
	_check(game.player.blows.size() == 2 and game.sound.played == ["body_hit", "body_hit"] and game.hud.struck_by[1] == [1.0, "claws"],
		"the player flinches, the blow sounds, the screen has its mark: %s" % [game.hud.struck_by])
	_check(Volumes._daze_db < 0.0, "a heavy one dulls it")
	_go(2.0)
	_check(Volumes._daze_db == 0.0 and Volumes._daze_time == INF, "for a moment")
	fx.set_strength(FightFx.OFF)
	fx.hurt(0, FAR, 18, "animal:animals:bear")
	_check(Volumes._daze_db == 0.0 and game.player.blows.size() == 3 and game.sound.played.size() == 3, "effects off: a flinch and a thud alone")


## Another player struck flinches once: by the player's own blow as it lands, by anybody else's as the server tells it.
func _test_hurt_other() -> void:
	var near := _Player.new()
	near.position = Vector3(1.0, 0.0, 0.0)
	game.others.people = {3: near}
	fx.hurt(3, FAR, 10, "animal:animals:wolf")
	_go(0.1)
	_check(near.blows.size() == 1 and game.sound.played == ["body_hit"] and game.hud.struck_by.is_empty(), "bitten, they flinch and the screen stays as it is")
	fx.struck({"at": Vector3(1.0, 0.5, 0.0), "hit": true}, 0.1)
	fx.hurt(3, Vector3.ZERO, 10, "player:tools:iron_sword")
	_go(0.3)
	_check(near.blows.size() == 2, "struck by the player's own blow they flinch once, not twice (%d)" % near.blows.size())
	fx.hurt(77, FAR, 10, "animal:animals:wolf")
	_go(0.1)
	near.free()


func _test_voices() -> void:
	var beasts := [_Beast.new(), _Beast.new()]
	beasts[1].kind = "animals:turtle"
	game.wildlife.animals = beasts
	for row: Array in [["tools:iron_sword", 0, "hit_blade"], ["tools:iron_axe", 0, "hit_blunt"], ["", 0, "hit_fist"], ["tools:iron_sword", 1, "hit_shell"]]:
		var got: String = fx.voice({"at": Vector3.ZERO, "animal": row[1]}, row[0])
		_check(got == row[2], "`%s` at a %s: %s" % [row[0], beasts[row[1]].kind, got])
	_check(fx.voice({"at": Vector3.ZERO}, "tools:iron_sword") == "", "a dummy sounds as wood does")


## The marks on the glass: gone by themselves, MOST at a time, a picture for each.
func _test_marks() -> void:
	var marks := BlowMarks.new()
	_check(not marks.step(0.1), "nothing to draw till a blow")
	for i in BlowMarks.MOST + 2:
		marks.add("teeth", Vector2.RIGHT, 1.0, true)
	_check(marks._shown.size() == BlowMarks.MOST, "the newest %d are shown" % BlowMarks.MOST)
	_check(marks.step(BlowMarks.STAYS), "they stay")
	marks.step(BlowMarks.FADES)
	_check(marks._shown.is_empty(), "and fade away")
	for mark: String in ["claws", "teeth", "dent", "cut"]:
		var img := BlowMarks._picture(mark).get_image()
		_check(img.get_size() == Vector2i.ONE * BlowMarks.SIZE and img.get_used_rect().size.x > BlowMarks.SIZE / 2, "%s: drawn over most of its picture" % mark)


func _test_shove() -> void:
	_check(Flinch.px(Flinch.JERK, 1.0).x > Flinch.px(Flinch.JERK).x + 2.0, "a strong blow shoves farther than a plain one")
	_check(Flinch.px(Flinch.SHOVE_TIME, 1.0) == Vector2.ZERO and Flinch.px(Flinch.TIME) == Vector2.ZERO, "and both come back to where they were")


## A blow that kills stops everything for a moment as it lands (the user's ask 2027-01-02), and the one struck is white.
func _test_freeze() -> void:
	var at := {"at": Vector3(1.0, 0.0, 0.0), "hit": true, "animal": 5}
	fx.struck(at, 0.1)
	_check(not fx.still(), "not before it lands")
	while not fx._blows.is_empty():
		fx.step(1.0 / 60.0)
	_check(fx.still() and Engine.time_scale == FightFx.FREEZE_PACE and game.creatures.finished == fx.look.freeze, "it lands: all stands still, the beast white")
	var frames := 0
	while fx.still() and frames < 100:
		fx.step(Engine.time_scale / 60.0)
		frames += 1
	_check(absf(frames / 60.0 - fx.look.freeze) < 0.03 and Engine.time_scale == fx.look.last_pace, "for a moment of real time, then it falls slowly: %d frames" % frames)
	_go(2.0)
	var deer := _Beast.new()
	game.wildlife.animals = [deer]
	fx.struck({"at": Vector3(1.0, 0.0, 0.0), "hit": true, "animal": 0}, 0.0)
	_go(0.1)
	_check(not fx.still(), "one that only wounds stops nothing")
	game.link.by_oneself = false
	fx.struck(at, 0.0)
	fx.step(1.0 / 20.0)
	_check(fx.still() and Engine.time_scale == 1.0, "with others in the world only the picture stands")
	fx.thaw()
	game.creatures.bodies = false
	fx.struck(at, 0.0)
	fx.step(1.0 / 20.0)
	_check(not fx.still(), "nothing to whiten (it leaves no body): no standstill")
	game.creatures.bodies = true
	game.view.perspective = true
	fx.freeze()
	_check(not fx.still(), "nor in a perspective view")


func _test_freeze_people() -> void:
	fx.hurt(0, FAR, 10, "animal:animals:bear", true)
	fx.step(1.0 / 30.0)
	_check(fx.still(), "told before the frame's step, it is not over in it")
	fx.thaw()
	game.link.by_oneself = false
	fx.hurt(0, FAR, 10, "animal:animals:bear", true)
	_check(fx.still() and game.player.white > fx.look.freeze, "the blow that kills the player")
	fx.thaw()
	var foe := _Player.new()
	foe.position = Vector3(1.0, 0.0, 0.0)
	game.others.people = {3: foe}
	fx.struck({"at": Vector3(1.0, 0.5, 0.0), "hit": true}, 0.1)
	fx.hurt(3, Vector3.ZERO, 10, "player:tools:iron_sword", true)
	# The server tells them gone at once.
	game.others.people = {}
	fx.step(1.0 / 60.0)
	_check(game.others.falling == [3] and foe.white == 0.0 and not fx.still(), "one the player kills stands till the blow lands")
	while not fx._blows.is_empty():
		fx.step(1.0 / 60.0)
	_check(foe.white > 0.0 and fx.still(), "then is white, and all stands still")
	fx.thaw()
	foe.white = 0.0
	game.others.people = {3: foe}
	fx.hurt(3, FAR, 10, "animal:animals:wolf", true)
	fx.step(1.0 / 60.0)
	_check(foe.white > 0.0 and not fx.still(), "one killed by another is white, and the player's game goes on")
	fx.set_strength(FightFx.OFF)
	foe.white = 0.0
	fx.hurt(3, FAR, 10, "animal:animals:wolf", true)
	fx.step(1.0 / 60.0)
	_check(foe.white == 0.0 and not game.creatures.whitens, "effects off: nobody is")
	foe.free()
