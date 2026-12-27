extends Control
## The asks of other players over the game (the owner's picks 2026-12-22, thread «Сделать
## всплывающие окна в UI-kit»): an invitation into a team (Team.invites), an asking to trade
## (Trade.asks) and a challenge to a duel (Duel.asks), each a card of the UI kit (AskCard) with
## its two answers, the player's own figure in its head when they stand near (else the kind's
## icon), and the line of time left. They stand in a list of their own (FadingList), the newest
## on top, at most MOST at once; the rest wait, told by a line «ещё N». Where the list stands is
## the setting «Запросы» («Интерфейс», `asks_place`, PLACES): at the top in the middle (default;
## under the minimap's column on an upright screen, beside it on a wide one), with the toasts on
## the left, or at the bottom over the hotbar; the HUD lays it out (place). A new ask sounds
## quietly and buzzes. An ask whose card ran out of time but the server still holds waits in the
## tab «Команда» («Запросы», TeamPage) and lights a dot on the bag's button (`missed`) until the player
## has seen it there (`saw`); so does every ask while the player fights a duel, whose fight no card
## covers. The game's own offers stand among them too, quiet (`offer`: the report of a long freeze, HudMenus). `game`
## is the Main node.

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const AskCard := preload("res://src/client/ui/kit/ask_card.gd")
const FadingList := preload("res://src/client/ui/kit/fading_list.gd")
const Vibration := preload("res://src/client/common/vibration.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## The width of a card, and so of the list.
const WIDTH := AskCard.WIDTH
## The places of the setting `asks_place`, in its order.
const PLACES := ["top", "left", "bottom"]
## The most cards shown at once.
const MOST := 3
## Seconds a card waits for an answer: an invitation (the server keeps it longer), an asking to
## trade (Trades.ASK_TIME), a challenge to a duel (Duels.ASK_TIME).
const INVITE_TIME := 30.0
const TRADE_TIME := 30.0
const DUEL_TIME := 30.0
const CARRY_TIME := 30.0
## The kinds of asks: [the card's line, its icon when the asker is not near].
const KINDS := {
	"team": ["[invites_you_to_their_team]", "team"],
	"trade": ["[offers_you_a_trade]", "swap"],
	"duel": ["[challenges_you_to_a_duel]", "duel"],
	"carry": ["[wants_to_carry_you]", "person"],
}
## The part of a figure's frame drawn in a card's head, 1 to 1 (FigureStage.CROP less the sides).
const FACE := Rect2i(6, 12, 20, 20)

## The asks shown or missed changed (the bag's dot, the tab «Команда»).
signal changed
## The list's size changed (the toasts under it on the left move).
signal resized_list

var game
var list: FadingList
## key ("team:<id>", "trade:<id>", "duel:<id>", an `offer`'s) -> {"card": AskCard, "holder": Control or null, "until":
## msec, "seconds", "offer": the game's own}
var _asks := {}
## The keys in the order they came.
var _order: Array[String] = []
## The asks the server still holds with no card (it ran out of time, or a duel goes on): key -> not seen since (`saw`).
var _missed := {}
var _more: Label
var _more_holder: Control


func _init(g) -> void:
	game = g
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	list = FadingList.new(4)
	add_child(list)
	list.minimum_size_changed.connect(_fit)


func _ready() -> void:
	if game.team != null:
		game.team.changed.connect(_on_team)
	if game.trade != null:
		game.trade.changed.connect(_on_trade)
	if game.duel != null:
		game.duel.changed.connect(_on_duel)
	if game.get("carry") != null:
		game.carry.changed.connect(_on_carry)
	if game.get("hidden") != null:
		game.hidden.changed.connect(_on_hidden)


## Where the setting puts the list (one of PLACES).
func place_name() -> String:
	var i := int(game.settings.value("asks_place", 0)) if game != null and game.settings != null else 0
	return PLACES[clampi(i, 0, PLACES.size() - 1)]


## The size the list takes now.
func _fit() -> void:
	list.reset_size()
	size = list.get_combined_minimum_size()
	_put()
	resized_list.emit()


## Whether an ask is on the screen.
func any_shown() -> bool:
	return not _order.is_empty()


## Whether an ask waits unanswered with its card gone and not seen since on the tab «Команда» (the bag's dot).
func missed() -> bool:
	return _missed.values().has(true)


## The asks waiting are on the screen (the tab «Команда» lists them): none is missed any more.
func saw() -> void:
	if not missed():
		return
	for key: String in _missed:
		_missed[key] = false
	changed.emit()


## The asks waiting now, newest first: [[kind, id, name]…] (the tab «Команда»).
func waiting() -> Array:
	var out := []
	if game.team != null:
		for e: Array in _seen(game.team.invites):
			out.append(["team", e[0], str(e[1])])
	if game.trade != null:
		for e: Array in _seen(game.trade.asks):
			out.append(["trade", e[0], str(e[1])])
	if game.duel != null:
		for e: Array in _seen(game.duel.asks):
			out.append(["duel", e[0], str(e[1])])
	if game.get("carry") != null:
		for e: Array in _seen(game.carry.asks):
			out.append(["carry", e[0], str(e[1])])
	return out


## The asks of `list` ([[id, name]…]) but those of the players hidden (Hidden).
func _seen(list: Array) -> Array:
	var hidden = game.get("hidden")
	return hidden.seen_of(list) if hidden != null else list


## A player was hidden (their asks go) or shown again (those the server still holds come back).
func _on_hidden(_id: int) -> void:
	if game.team != null:
		_on_team()
	if game.trade != null:
		_on_trade()
	if game.duel != null:
		_on_duel()
	if game.get("carry") != null:
		_on_carry()


## A card for ask `kind` (one of KINDS) from player `id` named `who`, with its answers; a challenge to a
## duel says its rules in a line under the player's stats.
func card_for(kind: String, id: int, who: String) -> AskCard:
	var st: Array = game.team.stats_of(id) if game.team != null else []
	var sub := Lang.f("[player_stats]", [st[0], st[1], st[2]]) if st.size() >= 3 else ""
	if kind == "duel":
		sub += ("\n" if sub != "" else "") + Lang.t("[duel_rules_short]")
	var face: Variant = face_of(id)
	var card := AskCard.new(face if face != null else KINDS[kind][1], Lang.f(KINDS[kind][0], [who]), sub)
	card.answers("[decline]", "[accept]", kind)
	card.answered.connect(answer.bind(kind, id))
	return card


## Player `id`'s figure standing facing the screen, cut 1 to 1 from the sheet their figure on the
## screen already has (no new picture is made); null when they are not near (no figure).
func face_of(id: int) -> Variant:
	var others = game.get("others") if game != null else null
	if others == null or not others.people.has(id):
		return null
	var f = others.people[id].figure
	var sheet = f.get("whole") if f != null else null
	if sheet == null or sheet.texture == null:
		return null
	var at: Vector3i = sheet.frame_at("s", "idle", 0.0) if sheet.animations.has("idle") else Vector3i.ZERO
	var tex := AtlasTexture.new()
	tex.atlas = sheet.texture
	tex.region = Rect2(Vector2(at.x * sheet.frame_size.x, at.y * sheet.frame_size.y) + Vector2(FACE.position), Vector2(FACE.size))
	return tex


## Answers ask `kind` of player `id`: `yes` takes it.
func answer(yes: bool, kind: String, id: int) -> void:
	match kind:
		"team":
			if yes:
				game.team.accept(id)
			else:
				game.team.decline(id)
		"trade":
			game.trade.answer(id, yes)
		"duel":
			game.duel.answer(id, yes)
		"carry":
			game.carry.answer(id, yes)
	_drop(kind + ":" + str(id))


func _on_team() -> void:
	_sync("team", _seen(game.team.invites), INVITE_TIME)


func _on_trade() -> void:
	_sync("trade", _seen(game.trade.asks), TRADE_TIME)


## A duel begun has the whole screen: the cards over it step aside, the asks wait in the tab.
func _on_duel() -> void:
	if _fighting():
		for key: String in _asks.keys():
			if not _asks[key].offer:
				_missed[key] = true
			_drop(key)
	_sync("duel", _seen(game.duel.asks), DUEL_TIME)


func _on_carry() -> void:
	_sync("carry", _seen(game.carry.asks), CARRY_TIME)


func _fighting() -> bool:
	return game.duel != null and game.duel.dueling()


## An offer of the game itself: `card` with its answers, for `seconds`. It does not sound or buzz, and nothing is missed
## when its time runs out or a duel begins; answered, it goes. One of the same `key` still there goes first.
func offer(key: String, card: AskCard, seconds: float) -> void:
	_drop(key)
	card.answered.connect(_drop.bind(key).unbind(1))
	_put_up(key, card, seconds, true)


## Shows the asks of `kind` that came (in a duel only notes them), takes away those gone (answered,
## given up, run out).
func _sync(kind: String, now: Array, seconds: float) -> void:
	var here := {}
	for e: Array in now:
		var key := kind + ":" + str(e[0])
		here[key] = true
		if _asks.has(key) or _missed.has(key):
			continue
		if _fighting():
			_missed[key] = true
		else:
			_come(key, card_for(kind, e[0], str(e[1])), seconds)
	for key: String in _asks.keys() + _missed.keys():
		if key.begins_with(kind + ":") and not here.has(key):
			_missed.erase(key)
			_drop(key)
	changed.emit()


func _come(key: String, card: AskCard, seconds: float) -> void:
	if game.sound != null:
		game.sound.play("ask", Vector3.INF, 0.6, 1.0, "UI")
	Vibration.play(game, "call")
	_put_up(key, card, seconds, false)


func _put_up(key: String, card: AskCard, seconds: float, own: bool) -> void:
	_asks[key] = {"card": card, "holder": null, "until": Time.get_ticks_msec() + int(seconds * 1000.0), "seconds": seconds,
		"offer": own}
	_order.append(key)
	card.ran_out.connect(_ran_out.bind(key))
	_show()


func _ran_out(key: String) -> void:
	if _asks.has(key) and not _asks[key].offer:
		_missed[key] = true
	_drop(key)
	changed.emit()


func _drop(key: String) -> void:
	if not _asks.has(key):
		return
	var a: Dictionary = _asks[key]
	_asks.erase(key)
	_order.erase(key)
	if a.holder != null:
		list.drop(a.holder)
	else:
		a.card.queue_free()
	_show()


## The newest MOST asks shown, newest on top, and the line «ещё N» under them for the rest.
func _show() -> void:
	var shown := 0
	for i in range(_order.size() - 1, -1, -1):
		var a: Dictionary = _asks[_order[i]]
		if shown < MOST:
			if a.holder == null:
				var left: float = float(a.until - Time.get_ticks_msec()) / (float(a.seconds) * 1000.0)
				a.card.timed(a.seconds, clampf(left, 0.05, 1.0))
				a.holder = list.add(a.card, list.get_child(0) if list.get_child_count() > 0 else null)
			shown += 1
		elif a.holder != null:
			# Pushed down by newer ones: it waits, told by «ещё N», and keeps its time.
			a.holder.remove_child(a.card)
			list.drop(a.holder)
			a.holder = null
	var rest := _order.size() - shown
	if rest > 0:
		if _more == null:
			var p := PanelContainer.new()
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_more = UiStyle.label("", UiStyle.MUTED)
			p.add_child(_more)
			_more_holder = list.add(p)
		_more.text = Lang.f("[n_more_asks]", [rest])
		list.move_child(_more_holder, list.get_child_count() - 1)
	elif _more != null:
		list.drop(_more_holder)
		_more = null
		_more_holder = null


## Lays the list out in the HUD's room: `top` its corner in the place «top» (Hud.place_asks picks it by the
## screen), `bottom` the y over the hotbar, `left` the top left corner of the toasts' column (the place «left»:
## the toasts move down under it, Hud), the HUD's width `w`.
func place(w: float, top: Vector2, bottom: float, left: Vector2) -> void:
	_room = [w, top, bottom, left]
	_put()


## How wide a card is drawn on a screen `across` HUD pixels wide less its margins: smaller where it
## has less room than a card takes (Kit.shrink).
func fit_across(across: float) -> float:
	scale = Vector2.ONE * Kit.shrink(WIDTH, across, Kit.up_of(get_parent() as CanvasItem))
	return WIDTH * scale.x


## The room given by place, and the list put into it again as its size changes.
var _room := []


func _put() -> void:
	if _room.is_empty():
		return
	var w: float = _room[0]
	match place_name():
		"top":
			position = _room[1]
		"bottom":
			position = Vector2(floorf((w - size.x * scale.x) * 0.5), _room[2] - size.y * scale.y)
		"left":
			position = _room[3]


## Whether cards stand now in the place «top» (the toasts beside them wrap short of them).
func at_top() -> bool:
	return place_name() == "top" and not _order.is_empty()


## The room the list takes under the toasts' column's top (the place «left»), 0 elsewhere.
func room_on_left() -> float:
	return size.y * scale.y + 4.0 if place_name() == "left" and not _order.is_empty() else 0.0
