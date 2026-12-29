extends "res://tests/unit/test_case.gd"
## The words at the controls of the darkened screen (Callouts, the kit's paper, caps and light) and the line of the
## cards over the game (EntryCards): the controls card once for a newcomer, a server's rules after it.

const Callouts := preload("res://src/client/ui/kit/callouts.gd")
const Shade := preload("res://src/client/ui/kit/shade.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const EntryCards := preload("res://src/client/ui/hud/entry_cards.gd")
const Settings := preload("res://src/client/ui/settings/settings.gd")
const Keys := preload("res://src/client/input/keys.gd")
const ControlsCard := preload("res://src/client/ui/hud/controls_card.gd")


func run() -> void:
	_test_spot()
	_test_balanced_text()
	_test_light()
	_test_callouts()
	_test_smaller_words()
	_test_tail()
	_test_entry_cards()
	_test_first_start()
	_test_keys_that_close()


## The room for a tag by a control: on the side asked for, by its middle, as little off it as what is in the way
## makes it, its line straight and not over another; nothing where there is none.
func _test_spot() -> void:
	var screen := Rect2(0, 0, 400, 800)
	var c := Rect2(180, 600, 40, 40)
	var s := Vector2(100, 20)
	var none: Array[Rect2] = []
	var got := Callouts.spot(c, s, "up", 10.0, none, screen)
	_check(got == [Vector2(150, 570), Vector2(200, 590), Vector2(200, 600)], "over a control, by its middle (%s)" % [got])
	got = Callouts.spot(c, s, "left", 10.0, none, screen)
	_check(got == [Vector2(70, 610), Vector2(170, 620), Vector2(180, 620)], "beside it on the left (%s)" % [got])
	got = Callouts.spot(c, s, "right", 10.0, none, screen)
	_check(got == [Vector2(230, 610), Vector2(230, 620), Vector2(220, 620)], "beside it on the right (%s)" % [got])
	got = Callouts.spot(c, s, "down", 10.0, none, screen)
	_check(got == [Vector2(150, 650), Vector2(200, 650), Vector2(200, 640)], "under it (%s)" % [got])
	# By the screen's edge it slides inside, its line still over the control.
	var edge := Rect2(350, 600, 40, 40)
	got = Callouts.spot(edge, s, "up", 10.0, none, screen)
	_check(got[0] == Vector2(300, 570) and got[1].x == 370.0, "by the edge it slides inside the screen (%s)" % [got])
	_check(Callouts.spot(edge, s, "up", 10.0, none, screen, false).is_empty(), "one that may not slide has no room there")
	_check(Callouts.spot(edge, s, "right", 10.0, none, screen).is_empty(), "and none past the edge")
	# Something in the way of its middle: just beside it, still over the control.
	var taken: Array[Rect2] = [Rect2(215, 560, 60, 30)]
	got = Callouts.spot(c, s, "up", 10.0, taken, screen)
	_check(got[0] == Vector2(115, 570) and got[1].x == 200.0, "beside what is in its way (%s)" % [got])
	taken = [Rect2(100, 560, 200, 30)]
	_check(Callouts.spot(c, s, "up", 10.0, taken, screen).is_empty(), "no room under something as wide")
	_check(not Callouts.spot(c, s, "up", 44.0, taken, screen).is_empty() == false, "nor past it: the line would cross it")
	_check(not Callouts.spot(c, s, "up", 44.0, taken, screen, true, false).is_empty(), "without a line it may stand past it")


## A tag's words broken into lines as even as they allow, in the player's language, no line longer than need be.
func _test_balanced_text() -> void:
	var text := "Tap a tree, a bush, the ground: the character walks up and does the work"
	var one := UiStyle.text_balanced(text, 1)
	_check(one == text, "one line is the text itself")
	var last := UiStyle.text_width(text)
	for lines in [2, 3, 4]:
		var got: String = UiStyle.text_balanced(text, lines)
		var parts := got.split("\n")
		var widest := 0.0
		for p in parts:
			widest = maxf(widest, UiStyle.text_width(p))
		_check(parts.size() == lines and " ".join(parts) == text, "%d lines, every word in its place" % lines)
		_check(widest < last and widest < UiStyle.text_width(text) / lines * 1.45, "%d lines are about even" % lines)
		last = widest
	_check(UiStyle.text_balanced("Walk", 3) == "Walk", "one word stays one line")


## The light in the shade is an octagon: its sides full, its corners cut, the same above and below.
func _test_light() -> void:
	for r in [26, 50, 90]:
		_check(Shade.octagon_half(r, 0) == r and Shade.octagon_half(r, r) == 0.0 and Shade.octagon_half(r, -r - 1) == 0.0,
			"the light of %d reaches its sides and no further" % r)
		var last: float = r
		for y in r:
			var half := Shade.octagon_half(r, y)
			_check(half == Shade.octagon_half(r, -y - 1) and half <= last and last - half <= 1.0 and half >= 0.0,
				"row %d of the light of %d is even and narrows by a pixel at most" % [y, r])
			last = half
	var shade := Shade.new(Color(0, 0, 0, 0.5))
	shade.light(Vector2(10.6, 20.2), 30)
	_check(shade.light_at == Vector2(10, 20) and shade.light_r == 30, "it stands on whole pixels")
	shade.free()


## A card of rects alone (out of the tree no control shows): what it says by each stands apart, on the screen, and by
## something said before; closed, it says so once and gives the lit controls their places back.
class _Card extends "res://src/client/ui/kit/callouts.gd":
	var spots: Array[Rect2] = []
	var words := "Look below and above"
	var bright: Control
	var tries := []

	func explain() -> void:
		light(bright)
		for i in spots.size():
			say("spot%d" % i, func(n: int) -> Control: return Kit.paper([words], n), spots[i], ["up", "left", "right", "down"])
		say("ok", func(_n: int) -> Control: return Kit.accent_button("[got_it]", close), "spot0", ["down", "up"], {"line": false})

	func attempts() -> Array:
		return tries if not tries.is_empty() else super()


func _card(wide: Vector2, spots: Array[Rect2]) -> _Card:
	var c := _Card.new()
	c.spots = spots
	c.bright = Control.new()
	c.bright.z_index = 3
	c._ready()
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.size = wide
	c.lay_out()
	return c


func _test_callouts() -> void:
	var spots: Array[Rect2] = [Rect2(40, 300, 40, 40), Rect2(320, 300, 40, 40), Rect2(320, 250, 40, 40)]
	var c := _card(Vector2(400, 800), spots)
	var rects: Array = c._rects.values()
	_check(rects.size() == 4, "all it says has room (%s)" % [c._rects])
	for i in rects.size():
		_check(Rect2(Vector2.ZERO, c.size).encloses(rects[i]), "what it says is on the screen (%s)" % [rects[i]])
		for k in i:
			_check(not (rects[i] as Rect2).intersects(rects[k]), "nothing said lies over another (%s, %s)" % [rects[i], rects[k]])
	_check(c._lines.size() == 3, "a line to each control, none to the button")
	_check(c.bright.z_index == Callouts.LIT_Z, "a control kept bright stands over the shade")
	# In its first moments no tap closes it (a finger still going through a menu), then any does, on its lift.
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	var gone := [0]
	c.closed.connect(func() -> void: gone[0] += 1)
	for down in [true, false]:
		tap.pressed = down
		c._gui_input(tap)
	_check(gone[0] == 0, "a tap in its first moments does not close it")
	c._process(Callouts.GRACE + 0.1)
	_check(c.modulate.a == 1.0, "it has come in")
	tap.pressed = false
	c._gui_input(tap)
	_check(gone[0] == 0, "nor does a finger let go that was pressed before")
	for down in [true, false]:
		tap.pressed = down
		c._gui_input(tap)
	_check(gone[0] == 1 and c.bright.z_index == 3, "a tap closes it, the control has its own place back")
	c.close()
	_check(gone[0] == 1, "and it closes once")
	c.bright.free()
	c.free()
	# Another window came: it goes without having been read.
	c = _card(Vector2(400, 800), spots)
	c.closed.connect(func() -> void: gone[0] += 1)
	c._process(0.1)
	_check(not c.takes(), "a tenth of a second after it came it takes no tap")
	c._stepped -= 2000000
	c._process(0.1)
	_check(c.takes(), "a frame of two seconds, told by the engine as a tenth of one, counts by the clock")
	c.put_away()
	_check(gone[0] == 1 and c.bright.z_index == 3, "put away it does not say it was closed")
	c.bright.free()
	c.free()


## On a small screen all is drawn smaller before anything is left out.
func _test_smaller_words() -> void:
	var spots: Array[Rect2] = [Rect2(30, 60, 20, 20)]
	var c := _card(Vector2(80, 140), spots)
	c.tries = [[1.0, 1.0, true]]
	c.words = "Embankment"
	c.lay_out()
	_check(not c._rects.has("spot0"), "at the usual size there is no room (%s)" % [c._rects])
	c.tries = [[1.0, 1.0, true], [0.5, 0.5, true]]
	c.lay_out()
	_check(c._rects.has("spot0") and c._rects.has("ok") and c._pen == 0.5, "half as large all has (%s)" % [c._rects])
	c.bright.free()
	c.free()


## A balloon over something by the screen's edge stands aside, its tail still over it, and never past its own corners.
class _Balloon extends "res://src/client/ui/kit/callouts.gd":
	func explain() -> void:
		say("words", func(n: int) -> Control: return Kit.balloon(["Look below and above"], n), Rect2(20, 60, 40, 40), ["up"],
			{"line": false, "lines": [1], "tail": true})


func _test_tail() -> void:
	var c := _Balloon.new()
	c._ready()
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.size = Vector2(400, 200)
	c.lay_out()
	var r: Rect2 = c._rects.words
	var made: Control = c._said[0].made[1]
	var room: MarginContainer = made.get_child(1)
	var off := (room.get_theme_constant("margin_left") - room.get_theme_constant("margin_right")) * 0.5
	_check(r.position.x == Callouts.MARGIN and absf(r.get_center().x + off - 40.0) <= 1.0,
		"moved aside, its tail is over what it speaks of (%s, the tail %s off its middle)" % [r, off])
	c.free()
	var b := Kit.balloon(["Look below and above"])
	var half: float = (b.get_child(0) as Control).get_combined_minimum_size().x * 0.5
	for want in [1000, -1000]:
		Kit.point_tail(b, want)
		var margin: int = b.get_child(1).get_theme_constant("margin_left") + b.get_child(1).get_theme_constant("margin_right")
		_check(margin * 0.5 <= half - Kit.TAIL_ROOM and margin > 0, "the tail keeps off the balloon's corners (%d of %d)" % [margin, half])
	b.free()


class _Game:
	class _Menu:
		var is_open := true
		var visible := true

	class _Body:
		var dead := false
		var sleeps := false

		func is_dead() -> bool:
			return dead

		func asleep() -> bool:
			return sleeps

	var ready_to_play := false
	var menu := _Menu.new()
	var world_seed := 5
	var benchmark = null
	var character := _Body.new()


class _Hud extends Control:
	var game := _Game.new()
	var dueling := false
	var window := false
	var photo := false

	func window_open() -> bool:
		return window

	func photo_on() -> bool:
		return photo

	func sketch_on() -> bool:
		return false


class _Told extends Control:
	signal closed

	func put_away() -> void:
		visible = false

	func close() -> void:
		closed.emit()


## The line of cards: none while the menu stands; the controls before the rules whatever was asked first, one at a
## time, a window puts the one shown away and it comes again, read once; a card with nothing to say is passed over.
func _test_entry_cards() -> void:
	var hud := _Hud.new()
	var cards := EntryCards.new(hud)
	hud.add_child(cards)
	cards._ready()
	var made := []
	var read := []
	var make := func(id: String) -> Control:
		made.append(id)
		return _Told.new()
	cards.ask("rules", EntryCards.SERVER, make.bind("rules"), func() -> void: read.append("rules"))
	cards.ask("controls", EntryCards.CONTROLS, make.bind("controls"), func() -> void: read.append("controls"))
	cards.ask("controls", EntryCards.CONTROLS, make.bind("controls"))
	var wait := func(seconds: float) -> void:
		for i in ceili(seconds / 0.1):
			cards._process(0.1)
	wait.call(2.0)
	_check(cards.card == null and made.is_empty(), "nothing opens before the world and under the main menu")
	hud.game.ready_to_play = true
	hud.game.menu.is_open = false
	wait.call(2.0)
	_check(cards.card == null, "nor while the menu still fades")
	hud.game.menu.visible = false
	cards._process(0.1)
	_check(cards.card == null, "the screen has to stay free a moment")
	wait.call(EntryCards.SETTLE)
	_check(cards.shown == "controls" and made == ["controls"], "the controls come first, alone (%s)" % [made])
	hud.window = true
	cards._process(0.1)
	_check(cards.card == null and read.is_empty(), "a window puts the card away, unread")
	wait.call(2.0)
	hud.window = false
	wait.call(EntryCards.SETTLE + 0.1)
	_check(cards.shown == "controls" and made == ["controls", "controls"], "it comes again once the screen is free")
	cards.close()
	_check(read == ["controls"] and cards.card == null and not cards.waits("controls"), "closed, it was read")
	wait.call(EntryCards.SETTLE + 0.1)
	_check(cards.shown == "rules", "the server's rules come next")
	cards.close()
	wait.call(1.0)
	_check(read == ["controls", "rules"] and cards.card == null, "each once")
	# Not over a death, a sleep, a duel, the photo mode or the benchmark's world.
	cards.ask("controls", EntryCards.CONTROLS, make.bind("controls"))
	for way: Array in [[hud.game.character, "dead"], [hud.game.character, "sleeps"], [hud, "dueling"], [hud, "photo"]]:
		way[0].set(way[1], true)
		wait.call(1.0)
		_check(cards.card == null, "no card over: %s" % way[1])
		way[0].set(way[1], false)
	hud.game.world_seed = WorldStore.BENCH_SEED
	wait.call(1.0)
	_check(cards.card == null, "none in the benchmark's world")
	hud.game.world_seed = 5
	# Asked for by hand: at once.
	cards.close()
	wait.call(EntryCards.SETTLE + 0.1)
	cards.close()
	cards.ask("controls", EntryCards.CONTROLS, make.bind("controls"), Callable(), true)
	cards._process(0.01)
	_check(cards.shown == "controls", "one asked for by the player opens at once")
	cards.close()
	cards.ask("nothing", EntryCards.SERVER, func() -> Control: return null, Callable(), true)
	cards.ask("rules", EntryCards.SERVER, make.bind("rules"), Callable(), true)
	wait.call(1.0)
	_check(cards.shown == "rules", "a card with nothing to say is passed over")
	hud.free()


## The first start of all is told by the settings: with no file kept the controls card is due and the list of keys in
## the corner is off; who has played keeps the list as it was and is not shown the card.
func _test_first_start() -> void:
	var was: String = Settings.path
	Settings.path = "user://test_first_start.cfg"
	var at := ProjectSettings.globalize_path(Settings.path)
	for p: String in [at, at + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	var quiet := GDScript.new()
	quiet.source_code = "extends \"res://src/client/ui/settings/settings.gd\"\nfunc apply() -> void:\n\tpass\n"
	quiet.reload()
	var s = quiet.new(null)
	s.load()
	_check(s.values.controls_due and not s.values.show_help, "a newcomer is due the card, without the list of keys")
	s.save()
	s = quiet.new(null)
	s.load()
	_check(s.values.controls_due, "still due at the next start if it was not read")
	s.keep("controls_due", false)
	s = quiet.new(null)
	s.load()
	_check(not s.values.controls_due, "read once, never due again")
	# A file of a game before the card: the list was on by default, saved as shown.
	var cfg := ConfigFile.new()
	_check(cfg.load(Settings.path) == OK, "the settings are kept")
	for section in cfg.get_sections():
		if cfg.has_section_key(section, "controls_due"):
			cfg.erase_section_key(section, "controls_due")
			cfg.set_value(section, "show_help", true)
	cfg.save(Settings.path)
	s = quiet.new(null)
	s.load()
	_check(not s.values.controls_due and s.values.show_help, "who played before keeps the list and is not shown the card")
	for p: String in [at, at + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	Settings.path = was


## Which keys close the controls card: Esc, Enter, Space and its own key; one of the game closes it and does its work;
## one that does nothing on the screen leaves it.
func _test_keys_that_close() -> void:
	var card := ControlsCard.new(null)
	for k: Array in [[KEY_ESCAPE, "close"], [KEY_ENTER, "close"], [KEY_SPACE, "close"], [KEY_H, "close"], [KEY_W, "pass"],
			[KEY_E, "pass"], [KEY_1, "pass"], [KEY_SHIFT, ""], [KEY_F12, ""]]:
		var e := InputEventKey.new()
		e.physical_keycode = k[0]
		e.pressed = true
		_check(card.key_does(e) == k[1], "the key %s: “%s” (%s)" % [OS.get_keycode_string(k[0]), k[1], card.key_does(e)])
	card.free()
