extends "res://src/client/ui/kit/tap_card.gd"
## The card of a tame animal tapped (the yard; plan/design/livestock.md), over the finger (TapCard): in its head
## its picture and name, under it its breed, whose it is and whether it stays or follows; for one kept in a yard
## bars of its food, its water and what it is busy with (its next egg, the eggs it sits on, its growth, its wool, the
## young one it carries) and a line on what it wants or in how many days it dies of hunger; then what the player may
## ask of it (WorldActions.ASKS): stroke it, leave it here or call it, take it into the bag; and, with more of the
## player's animals about, one button for them all: the whistle (ActionsTame.whistle). It is drawn anew as the animal
## is told otherwise (RemoteWildlife.tended), and closes by itself after SHOW_TIME seconds, by its buttons, by the next
## tap on the world, or when the animal is gone.

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Items := preload("res://src/shared/content/items.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Tack := preload("res://src/shared/game/tack.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const CreaturePictures := preload("res://src/client/common/creature_pictures.gd")
const UiAtlas := preload("res://src/client/common/ui_atlas.gd")

## Seconds the card shows.
const SHOW_TIME := 10.0
## A bar's row: the room for its picture, for its word, the bar's height; and at how many tenths it turns red.
const PICTURE := 16
const WORD := 92
const BAR_H := 8
const LOW := 2

## The animal whose card it is (RemoteWildlife.Animal), null while closed.
var animal = null


## Opens the card of tame animal `a` over `screen_pos` (screen pixels).
func show_animal(a, screen_pos: Vector2) -> void:
	animal = a
	_fill()
	var life = game.wildlife
	if not life.tended.is_connected(_on_tended):
		life.tended.connect(_on_tended)
		life.gone.connect(_on_gone)
	_open(screen_pos, SHOW_TIME)


func close() -> void:
	super()
	animal = null


func _on_tended(a) -> void:
	if a != animal or not visible:
		return
	_fill()
	card.minimum_size_changed.connect(_fit)
	_fit()


func _on_gone(a) -> void:
	if a == animal:
		close()


## The card made anew for the animal as it is now.
func _fill() -> void:
	_clear()
	var a = animal
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	card = AskCard.new(picture_of(a), Lang.t(spec.title), " · ".join(facts(a, game.land.mine(a.owner))))
	add_child(card)
	var words: Array[Label] = []
	for b: Array in bars(a):
		var line := _bar(b)
		card.box.add_child(UiStyle.inset(line))
		words.append(line.get_child(1))
	# The words of the bars are one column, as wide as the longest: the bars begin on one line.
	var wide := float(WORD)
	for l in words:
		wide = maxf(wide, l.get_minimum_size().x)
	for l in words:
		l.custom_minimum_size.x = wide
	var word := wanting(a) if game.land.mine(a.owner) else ""
	if word != "":
		var l := UiStyle.label(word, UiStyle.DANGER if a.dies >= 0 else UiStyle.ACCENT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		Kit.text_room(l)
		card.box.add_child(l)
	var row := Kit.row(AskCard.GAP)
	for ask: Array in asks(a):
		var b := Kit.button(ask[1], _ask.bind(ask[0]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not ask[2]
		row.add_child(b)
	if row.get_child_count() > 0:
		card.box.add_child(row)
	else:
		row.free()
	var all_word := whistled(a)
	if all_word != "":
		var all := Kit.button(all_word, _whistle)
		all.icon = UiStyle.icon("g_whistle")
		card.box.add_child(all)


## The picture of animal `a`: its breed's, as it is carried in the bag (its species' `trapped` item), or, never carried
## so, as it stands there, its wool grown as it is.
static func picture_of(a) -> Variant:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	if not Items.has(spec.trapped):
		return _drawn(spec, a.tint, a.wool, 0)
	return ItemIcons.of_breed(spec.trapped, AiRules.breed_of(spec, a.tint))


## The portrait of species `spec` in look `tint`, its wool in look `wool`, from the side (`view` 0) or the front (1: small
## enough for a bar's row); null without a picture.
static func _drawn(spec: Dictionary, tint: int, wool := 0, view := 1) -> Texture2D:
	var img := CreaturePictures.portrait(spec, tint, wool, view)
	return UiAtlas.add(img, "card:%s:%d:%d:%d" % [spec.id, tint, wool, view]) if img != null else null


## What is said under the name of animal `a`: its breed, whose it is when not the player's (`mine`), whether it
## stays or follows.
static func facts(a, mine: bool) -> Array:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	var out := []
	var breed := AiRules.breed_of(spec, a.tint)
	if breed != "":
		out.append(Lang.f("[breed_s]", [AiRules.breed_title(breed)]))
	if not mine and a.owner_name != "":
		out.append(Lang.f("[owner_s]", [a.owner_name]))
	out.append(Lang.t("[animal_lives_here]" if a.waits else ("[animal_follows_you]" if mine else "[animal_follows]")))
	return out


## The bars of animal `a`: [picture, word, tenths, colour] each, none for one that needs no keeping.
static func bars(a) -> Array:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	var grows := AiRules.grown(spec)
	var out := []
	if a.food >= 0:
		out.append([ItemIcons.picture("food"), "[satiety]", a.food, UiStyle.ACCENT])
	if a.water >= 0:
		out.append([ItemIcons.picture("water"), "[water]", a.water, UiStyle.COLD])
	if a.on_eggs():
		out.append([_icon(spec.lays), "[sits_on_eggs]", a.broods, UiStyle.INK])
	elif a.gives >= 0 and grows != "":
		out.append([_icon(grows), Items.title(grows), a.gives, UiStyle.INK])
	elif a.gives >= 0 and not spec.grows_to.is_empty():
		out.append([_grown(spec, a.tint), "[grows_up]", a.gives, UiStyle.INK])
	elif a.gives >= 0:
		out.append([_icon(spec.lays), "[next_egg]", a.gives, UiStyle.INK])
	if a.broods >= 0 and not a.on_eggs():
		var young: Dictionary = AiRules.SPECIES.get(spec.young, {})
		if not young.is_empty():
			out.append([_drawn(young, a.tint), "[carries_young]", a.broods, UiStyle.INK])
	return out


## The picture of what a young one of species `spec`, of look `tint`, grows up into.
static func _grown(spec: Dictionary, tint: int) -> Texture2D:
	var of: Dictionary = AiRules.SPECIES.get(spec.grows_to[0], {})
	if of.is_empty():
		return null
	return _icon(of.trapped) if Items.has(of.trapped) else _drawn(of, tint)


static func _icon(id: String) -> Texture2D:
	return ItemIcons.of_item(id) if Items.has(id) else null


## What animal `a` wants, in words for its owner, or in how many days it dies of hunger; "" for nothing.
static func wanting(a) -> String:
	if a.dies >= 0:
		return Lang.f("[animal_dies_in]", [maxi(1, a.dies)])
	match a.wants:
		"food":
			return "[animal_wants_food]"
		"water":
			return "[animal_wants_water]"
		"roof":
			return "[animal_wants_roof]"
	return ""


## What the player may ask of animal `a` (WorldActions.ASKS): [what, the button's word, whether now] each. Another
## player's is only stroked, where they let their animals be looked after.
func asks(a) -> Array:
	var mine: bool = game.land.mine(a.owner)
	var out := []
	if a.food >= 0 and (mine or _lets(a)):
		out.append(["stroke", "[stroke]", not a.stroked])
	if mine:
		out.append(["follow", "[call]", true] if a.waits else ["stay", "[stay]", true])
		if Items.has(AiRules.SPECIES[a.kind].trapped):
			out.append(["take", "[take_into_the_bag]", true])
		if a.tack != Tack.BARE:
			if a.id == game.character.steed:
				return [["off", "[dismount]", true]] + ([["open", "[open_the_bags]", true]] if not a.store.is_empty() else [])
			out.append(["mount", "[get_on]", game.character.steed == 0])
			if not a.store.is_empty():
				out.append(["open", "[open_the_bags]", true])
			out.append(["unsaddle", "[take_off_the_bags]" if a.tack == Tack.PACKED else "[unsaddle]", true])
	return out


## The word of the button that whistles to the player's own animals round `a`, what a whistle would do now
## (ActionsTame.whistle): call those that wait or leave them all here; "" where fewer than two would hear it.
func whistled(a) -> String:
	if a.owner != game.land.me():
		return ""
	var hear := 0
	var wait := false
	var me: Vector3 = game.player.position
	for o in game.wildlife.animals:
		if o.owner == a.owner and not o.gone and not o.on_eggs() and Vector2(o.pos.x - me.x, o.pos.z - me.z).length() \
				<= AiRules.SPECIES[o.kind].whistle_reach * WorldData.CELL:
			hear += 1
			wait = wait or o.waits
	return "" if hear < 2 else ("[call_them_all]" if wait else "[all_wait_here]")


func _whistle() -> void:
	close()
	game.hud.make_gesture("whistle")


## Whether the owner of animal `a` lets the player look after it: on their land, by its rights.
func _lets(a) -> bool:
	var land = game.land
	var claim: Dictionary = land.copy.claim_at(Vector3i((a.pos / WorldData.CELL).floor()))
	return not claim.is_empty() and claim.by == a.owner and land.copy.allowed(claim, land.me(), "animals")


func _ask(what: String) -> void:
	var a = animal
	close()
	if a == null or a.gone:
		return
	match what:
		"off":
			game.horseback.off()
		"open":
			game.hud.open_store(a.store)
		_:
			game.controls.tend(a, what)


## The row of bar `b` (bars): its picture, its word, how full it is.
func _bar(b: Array) -> HBoxContainer:
	var row := Kit.row(AskCard.GAP)
	var pic := TextureRect.new()
	pic.texture = b[0]
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.custom_minimum_size = Vector2(PICTURE, PICTURE)
	row.add_child(pic)
	var word := UiStyle.label(b[1])
	word.custom_minimum_size.x = WORD
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(word)
	var bar := Control.new()
	bar.custom_minimum_size.y = BAR_H
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var color: Color = UiStyle.DANGER if b[2] <= LOW and b[3] != UiStyle.INK else b[3]
	bar.draw.connect(_draw_bar.bind(bar, b[2] / 10.0, color))
	row.add_child(bar)
	return row


static func _draw_bar(bar: Control, share: float, color: Color) -> void:
	UiStyle.draw_bar(bar, Rect2(Vector2.ZERO, bar.size), share, color)
