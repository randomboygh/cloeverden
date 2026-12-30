extends "res://src/client/ui/kit/tap_card.gd"
## The card of a tame animal tapped (the yard; plan/design/livestock.md), over the finger (TapCard): its picture in a
## frame and beside it its name, with a pencil for its owner's team (NameWindow), its kind and breed, five hearts of its
## trust with the word for its step, its nature and how long it is with its owner (Bonds); under them its parents, whose
## it is when not the player's, and whether it stays or follows; for one kept in a yard
## bars of its food, its water and what it is busy with (its next egg, the eggs it sits on, its growth, its wool, the
## young one it carries) and a line on what it wants or in how many days it dies of hunger; then what the player may
## ask of it (WorldActions.ASKS): stroke it, leave it here or call it, take it into the bag; and, with more of the
## player's animals about, one button for them all: the whistle (ActionsTame.whistle). It is drawn anew as the animal
## is told otherwise (RemoteWildlife.tended), and closes by itself after SHOW_TIME seconds, by its buttons, by the next
## tap on the world, or when the animal is gone.

const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Items := preload("res://src/shared/content/items.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Tack := preload("res://src/shared/game/beasts/tack.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const CreaturePictures := preload("res://src/client/common/creature_pictures.gd")
const Bonds := preload("res://src/shared/game/beasts/bonds.gd")
const Natures := preload("res://src/shared/content/natures.gd")
const UiAtlas := preload("res://src/client/common/ui_atlas.gd")

## Seconds the card shows.
const SHOW_TIME := 10.0
## A bar's row: the room for its picture, for its word, the bar's height; and at how many tenths it turns red.
const PICTURE := 16
const WORD := 92
const BAR_H := 8
const LOW := 2
## The frame of its picture, how many times larger the picture is in it, and the room between it and the words.
const STAGE := Vector2(92, 72)
const LARGE := 2
const BESIDE := 10
## The hearts of the whole trust, those not won yet and one won by half; and the words of its steps (Bonds.STEPS).
const HEARTS := 5
const EMPTY := Color(0.32, 0.27, 0.24)
const HALF := Color(0.72, 0.5, 0.45)
const STEP_WORDS := ["[trust_tame]", "[trust_trusts]", "[trust_friend]", "[trust_close]"]
## The side of the pencil's button.
const PENCIL := 24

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
	var mine: bool = game.land.mine(a.owner)
	card = AskCard.new("", Lang.t(Bonds.called(a)), " · ".join(facts(a, mine)))
	add_child(card)
	_head(a, mine)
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


## The head of the card made of the kit's: the picture in its frame, and beside it the name and what is known of the animal.
func _head(a, mine: bool) -> void:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	var name_label := card.head()
	name_label.add_theme_color_override("font_color", UiStyle.ACCENT)
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var line: HBoxContainer = name_label.get_parent()
	line.remove_child(name_label)
	line.add_theme_constant_override("separation", BESIDE)
	line.add_child(_stage(picture_of(a)))
	var column := Kit.column(4)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(column)
	var named := Kit.row(AskCard.GAP)
	named.add_child(name_label)
	if mine:
		named.add_child(Kit.icon_button("pencil", "[name_the_animal]", _name, PENCIL))
	column.add_child(named)
	column.add_child(_line(kind_of(a)))
	column.add_child(_trust(a.trust))
	if a.nature != "":
		column.add_child(_line(Lang.f("[nature_s]", [Natures.title(a.nature)])))
	var with_you := age(a, int(game.clock.now())) if mine else ""
	if with_you != "":
		column.add_child(_line(with_you, UiStyle.MUTED))
	var kin := parents(a)
	if kin != "":
		var l := _line(kin, UiStyle.MUTED)
		Kit.text_room(l)
		card.box.add_child(l)
		card.box.move_child(l, 1)


## Picture `picture` in the frame of the card, LARGE as it fits.
static func _stage(picture: Texture2D) -> PanelContainer:
	var out := PanelContainer.new()
	out.add_theme_stylebox_override("panel", UiStyle.stage())
	out.custom_minimum_size = STAGE
	out.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if picture == null:
		return out
	var pic := TextureRect.new()
	pic.texture = picture
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var side := Vector2(picture.get_size())
	var large := LARGE if side.x * LARGE <= STAGE.x and side.y * LARGE <= STAGE.y else 1
	pic.custom_minimum_size = side * large
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.add_child(pic)
	return out


## The hearts of trust `trust` (0..1) and the word of its step.
static func _trust(trust: float) -> HBoxContainer:
	var row := Kit.row(AskCard.GAP)
	var hearts := Kit.row(2)
	for i in HEARTS:
		var heart := Kit.picture(ItemIcons.picture("heart"))
		var won := trust * HEARTS - i
		heart.modulate = EMPTY if won < 0.25 else (HALF if won < 0.95 else Color.WHITE)
		hearts.add_child(heart)
	row.add_child(hearts)
	var word := UiStyle.label(STEP_WORDS[Bonds.step_of(trust)], UiStyle.ACCENT)
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(word)
	return row


## A line of text of the card's column.
static func _line(text: String, color := UiStyle.INK) -> Label:
	var l := UiStyle.label(text, color)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## The kind of animal `a` in words, with its breed when it has one.
static func kind_of(a) -> String:
	var spec: Dictionary = AiRules.SPECIES[a.kind]
	var breed := AiRules.breed_of(spec, a.tint)
	return Lang.t(spec.title) if breed == "" else "%s, %s" % [Lang.t(spec.title), Lang.t(AiRules.breed_title(breed)).to_lower()]


## How long animal `a` is with its owner on day `today`, or how old one born to them is; "" when that is not known.
static func age(a, today: int) -> String:
	if a.since_day < 0:
		return ""
	var n := maxi(0, today - a.since_day)
	var days := "%d %s" % [n, Lang.t(Lang.counted(n, ["[day_1]", "[day_2]", "[day_5]"]))]
	return Lang.f("[born_to_you]" if a.born else "[with_you_for]", [days])


## The parents of animal `a` in words, "" for one not born to its owner.
static func parents(a) -> String:
	if a.mother == "":
		return ""
	return Lang.f("[mother_and_father]", [a.mother, a.father]) if a.father != "" else Lang.f("[mother_s]", [a.mother])


## The pencil: the window that names the animal.
func _name() -> void:
	var a = animal
	close()
	if a != null and not a.gone:
		game.hud.open_naming(a)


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


## What is said under the head of animal `a`: whose it is when not the player's (`mine`), whether it stays or follows.
static func facts(a, mine: bool) -> Array:
	var out := []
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
		"heal":
			return "[animal_lies_hurt]"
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
	if a.food >= 0 and (mine or lets(a)):
		out.append(["stroke", "[stroke]", not a.stroked])
	if mine:
		out.append(["follow", "[call]", true] if a.waits else ["stay", "[stay]", true])
		if float(AiRules.SPECIES[a.kind].searches) > 0.0:
			out.append(["search", "[dog_search]", a.food > 0 and a.wants != "heal"])
		if float(AiRules.SPECIES[a.kind].drives) > 0.0:
			out.append(["drive", "[dog_drive]", a.food > 0 and a.wants != "heal"])
		if Items.has(AiRules.SPECIES[a.kind].trapped):
			out.append(["take", "[take_into_the_bag]", true])
		if a.tack >= Tack.CARTED:
			if a.id == game.character.steed:
				return [["off", "[get_off]", true]] + ([["open", "[open_the_cart]", true]] if not a.store.is_empty() else [])
			out.append(["mount", "[get_on_the_cart]", game.character.steed == 0])
			if not a.store.is_empty():
				out.append(["open", "[open_the_cart]", true])
			out.append(["unsaddle", "[unhitch]", true])
		elif a.tack != Tack.BARE and (AiRules.SPECIES[a.kind].rides or AiRules.SPECIES[a.kind].packs):
			if a.id == game.character.steed:
				return [["off", "[dismount]", true]] + ([["open", "[open_the_bags]", true]] if not a.store.is_empty() else [])
			if Tack.carries(AiRules.SPECIES[a.kind], a.tack):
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
				<= Bonds.hears(o) * WorldData.CELL:
			hear += 1
			wait = wait or o.waits
	return "" if hear < 2 else ("[call_them_all]" if wait else "[all_wait_here]")


func _whistle() -> void:
	close()
	game.hud.make_gesture("whistle")


## Whether the owner of animal `a` lets the player look after it: on their land, by its rights.
func lets(a) -> bool:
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
