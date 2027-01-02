extends "res://src/client/ui/kit/window.gd"
## «Персонаж» (decision 454): who plays. Opened by «Сменить» of the windows where a world or a server is chosen, and by itself
## while the device has no character yet, then with «Новый» alone. «Мои»: the character picked drawn big with what is known of it
## over all the worlds kept here (OwnCharacters, a world a frame: how many worlds and servers it has been in, how long, when last,
## where its skills are best), «Изменить…» (EditCharacter), «Сохранить…» (SaveCharacter), every character of the device in a row
## with its trash (two taps; the one who plays stays), «Загрузить…» (LoadCharacter) and «Выбрать». «Новый»: the name and the
## looks (CharacterPage over a draft) and «Создать». On a wide screen what is over the rows stands beside them.
## The one picked or made plays from then on, in every window.

const Lang := preload("res://src/shared/content/lang.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const Looks := preload("res://src/shared/content/looks.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const TabRow := preload("res://src/client/ui/kit/tab_row.gd")
const TwoTap := preload("res://src/client/ui/kit/two_tap.gd")
const Ago := preload("res://src/client/common/ago.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const OwnCharacters := preload("res://src/client/ui/character/own_characters.gd")
const CharacterRow := preload("res://src/client/ui/character/character_row.gd")
const CharacterPage := preload("res://src/client/ui/character/character_page.gd")
const EditCharacter := preload("res://src/client/ui/character/edit_character.gd")
const SavedCharacter := preload("res://src/client/ui/character/saved_character.gd")
const FigureStage := preload("res://src/client/ui/character/figure_stage.gd")
const SAVE_CHARACTER := "res://src/client/ui/character/save_character.gd"
const LOAD_CHARACTER := "res://src/client/ui/character/load_character.gd"

const ROW_H := 36
const TRASH := 34
const FIGURE_PIXELS := 6
## The rows seen at once at most and at least, the rest scrolled.
const ROWS_MOST := 5
const ROWS_LEAST := 2
const ROWS_GAP := 4

## It was left; `again`: the game has to start again for the character who plays now, for the world behind is another's.
signal closed(again: bool)

var game
## Every character of the device (OwnCharacters.all), the one picked among them, and what is known of each by now: {"worlds",
## "servers", "played" seconds, "last" unix seconds, "where" it was last, "best" skills together and "best_in" which world}.
var all: Array = []
var picked := 0
var lives: Array = []
var tab := 0
var page: CharacterPage
var _draft := {}
var _again := false
var _shown := false
## The worlds not looked at yet.
var _worlds: Array = []
var _tabs: HBoxContainer
var _mine: BoxContainer
var _new: VBoxContainer
var _top: HBoxContainer
var stage: FigureStage
var _facts: VBoxContainer
var _scroll: ScrollContainer
var _list: VBoxContainer
var rows: Array[Button] = []
var _told: Label
var _choose: Button
var _change: Button
var _create: Button
var _bins := TwoTap.new()


func _init(g) -> void:
	game = g


func _ready() -> void:
	build("[character]", 8, Kit.WIDTH)
	_tabs = TabRow.tabs([["[my_ones]", "", show_tab.bind(0)], ["[new_one]", "", show_tab.bind(1)]], Kit.BUTTON_H)
	for b: Button in _tabs.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_tabs)
	_make_mine()
	_make_new()
	_tabs.visible = OwnCharacters.any()
	_fill()
	show_tab(0 if _tabs.visible else 1)
	show_fitted()


func back() -> void:
	closed.emit(_again)


## Shows tab `i`: 0 «Мои», 1 «Новый».
func show_tab(i: int) -> void:
	tab = i
	for j in 2:
		TabRow.light(_tabs.get_child(j), j == i)
	_mine.visible = i == 0
	_new.visible = i == 1
	if is_inside_tree():
		fit()


# --- «Мои» ------------------------------------------------------------------------------------------

func _make_mine() -> void:
	_mine = BoxContainer.new()
	_mine.add_theme_constant_override("separation", 8)
	box.add_child(_mine)
	var left := Kit.column(8)
	var right := Kit.column(8)
	for half: VBoxContainer in [left, right]:
		half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		half.size_flags_stretch_ratio = 1.0
		_mine.add_child(half)
	_top = Kit.row(8)
	left.add_child(_top)
	stage = FigureStage.new()
	stage.preview.set_pixels(FIGURE_PIXELS)
	_top.add_child(stage)
	var well := PanelContainer.new()
	well.add_theme_stylebox_override("panel", UiStyle.well())
	well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_facts = Kit.column(5)
	well.add_child(_facts)
	_top.add_child(well)
	_list = Kit.column(ROWS_GAP)
	_scroll = Kit.scroll(_list, false)
	right.add_child(_scroll)
	_told = Kit.note("")
	_told.visible = false
	right.add_child(_told)
	_choose = Kit.accent_button("[choose_this]", choose, 0, ROW_H)
	var line := Kit.acts_row([["pencil", Kit.named("[change_dots]", "[change_character_tip]"), change],
		["to_file", Kit.named("[save_dots]", "[save_character_tip]"), save],
		["from_file", Kit.named("[load_dots]", "[load_character_tip]"), load_one]], _choose)
	_change = line.get_child(0).get_child(0)
	right.add_child(line)


## The rows made anew, the character who plays picked.
func _fill() -> void:
	all = OwnCharacters.all(game.link.own_keys())
	picked = 0
	lives = []
	rows = []
	Kit.clear(_list)
	_bins.disarm()
	for who: Dictionary in all:
		lives.append({"worlds": 0, "servers": ServerList.met_by(who.keys).size(), "played": 0.0, "last": Ago.local(int(who.until)) if who.until > 0 else 0, "where": "",
			"best": 0, "best_in": ""})
		var i := rows.size()
		var line := Kit.row(4)
		_list.add_child(line)
		rows.append(CharacterRow.button(OwnCharacters.bare(who), OwnCharacters.name_of(who), "", pick.bind(i)))
		line.add_child(rows[i])
		var bin := Kit.icon_button("trash", "[remove_the_character_tap]", Callable(), TRASH)
		bin.custom_minimum_size.y = CharacterRow.ROW_H
		if who.at < 0:
			bin.disabled = true
			bin.tooltip_text = "[this_character_plays]"
		else:
			bin.pressed.connect(_remove.bind(bin, i))
		line.add_child(bin)
	_worlds = WorldStore.list_worlds().filter(func(w: Dictionary) -> bool: return w.seed >= 0)
	set_process(true)
	pick(0)


## A world a frame: what each character has there.
func _process(_delta: float) -> void:
	if not _shown:
		# Laid out by now; the browser test taps the field and the button from this line.
		_shown = true
		Journal.info("ui", "characters shown: create %s, name %s" % [_create.get_global_rect(), page.name_field.get_global_rect()])
	if _worlds.is_empty():
		set_process(false)
		for i in rows.size():
			CharacterRow.tell(rows[i], _short(lives[i]))
		_show_facts()
		return
	var w: Dictionary = _worlds.pop_front()
	for i in all.size():
		var record := OwnCharacters.record_in(w.dir, all[i], all)
		if record.is_empty():
			continue
		var life: Dictionary = lives[i]
		life.worlds += 1
		life.played += float(record.get("played", w.played))
		var last := int(Time.get_unix_time_from_datetime_string(str(record.get("saved", w.saved))))
		if last >= life.last:
			life.last = last
			life.where = Lang.f("[seed]", [w.seed])
		var skills: int = OwnCharacters.skills_of(record).total
		if skills > life.best:
			life.best = skills
			life.best_in = Lang.f("[seed]", [w.seed])
		CharacterRow.tell(rows[i], _short(life))
	if picked >= 0:
		_show_facts()


## Where a character has been and when last, in a line.
func _short(life: Dictionary) -> String:
	var parts := PackedStringArray()
	if life.worlds > 0:
		parts.append(Lang.f("[worlds_d]", [life.worlds]))
	if life.servers > 0:
		parts.append(Lang.f("[servers_d]", [life.servers]))
	if parts.is_empty():
		return Lang.t("[has_been_nowhere]")
	var ago := Ago.unix(life.last, Ago.now())
	return ", ".join(parts) + (" · " + ago if ago != "" else "")


func pick(i: int) -> void:
	picked = i
	for j in rows.size():
		CharacterRow.light(rows[j], j == i)
	_bins.disarm()
	tell("")
	SavedCharacter.dress(stage.preview, OwnCharacters.bare(all[i]))
	# On a server the character is who it came in as.
	_choose.disabled = all[i].at >= 0 and game.link.on_server()
	if _choose.disabled:
		tell("[leave_the_server_first]", null)
	CharacterRow.tell(rows[i], _short(lives[i]))
	_show_facts()


func _show_facts() -> void:
	Kit.clear(_facts)
	var life: Dictionary = lives[picked]
	var name := UiStyle.label(OwnCharacters.name_of(all[picked]), UiStyle.ACCENT)
	name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_facts.add_child(name)
	var list := [["[worlds_n]", str(life.worlds)], ["[servers_n]", str(life.servers)]]
	if life.played >= 60.0:
		list.append(["[time_in_game]", Ago.span(life.played)])
	var ago := Ago.unix(life.last, Ago.now())
	if ago != "":
		list.append(["[was_played]", ago])
	var wide := Kit.WIDTH - stage.get_combined_minimum_size().x - 8 - 2 * UiStyle.WELL_PAD
	_facts.add_child(SavedCharacter.rows(list, wide))
	var words := PackedStringArray()
	if life.best > 0:
		words.append(Lang.f("[best_skills_in]", [life.best_in, life.best]))
	if life.where != "":
		words.append(Lang.t("[last_there_too]") if life.where == life.best_in else Lang.f("[last_there]", [life.where]))
	if not words.is_empty():
		_facts.add_child(Kit.note(" ".join(words)))


## «Выбрать»: the character picked plays from now on.
func choose() -> void:
	if _choose.disabled:
		return
	var at: int = all[picked].at
	if at >= 0:
		_again = game.save.change_player(func() -> bool: return PlayerCode.go_back(at, ServerList.player_name())) or _again
	closed.emit(_again)


func change() -> void:
	var w := EditCharacter.new(all[picked])
	w.closed.connect(func(kept: bool) -> void:
		_uncover(w)
		if kept:
			if all[picked].at < 0:
				game.link.looks_changed()
			_refill())
	_cover(w)


func save() -> void:
	var w: Control = load(SAVE_CHARACTER).new(all[picked])
	w.closed.connect(func() -> void: _uncover(w))
	_cover(w)


func load_one() -> void:
	if game.link.on_server():
		tell("[leave_the_server_first]", false)
		return
	var w: Control = load(LOAD_CHARACTER).new(game)
	w.closed.connect(func(came: bool) -> void:
		_uncover(w)
		if came:
			_again = _again or w.starts_again
			_tabs.visible = true
			_fill()
			show_tab(0))
	_cover(w)


## The rows made anew, the one picked before picked again.
func _refill() -> void:
	var at: int = all[picked].at
	_fill()
	for i in all.size():
		if all[i].at == at:
			pick(i)


## The trash of character `i`: the first tap says what goes with it, the second forgets it.
func _remove(bin: Button, i: int) -> void:
	if not _bins.ask(bin):
		pick(i)
		_bins.ask(bin)
		tell("[removing_a_character]", false)
		return
	PlayerCode.remove(all[i].at)
	_fill()
	fit.call_deferred()


func tell(text: String, ok: Variant = true) -> void:
	_told.text = text
	_told.visible = text != ""
	_told.add_theme_color_override("font_color", UiStyle.MUTED if ok == null else (UiStyle.GOOD if ok else UiStyle.DANGER))


# --- «Новый» ----------------------------------------------------------------------------------------

func _make_new() -> void:
	var first := not OwnCharacters.any()
	var looks := Looks.default_look()
	if not first:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		looks = Looks.random(rng)
	_draft = {"name": "", "made": true, "looks": looks}
	_new = Kit.column(8)
	box.add_child(_new)
	page = CharacterPage.new(Kit.ROW, true, true, _draft)
	_new.add_child(page)
	_create = Kit.accent_button("[create_the_character]", create, 0, ROW_H)
	_create.disabled = game.link.on_server() or not PlayerCode.has_room()
	_new.add_child(Kit.acts_row([["from_file", Kit.named("[load_dots]", "[load_character_tip]"), load_one]], _create))
	page.name_field.text_changed.connect(func(t: String) -> void:
		_create.disabled = t.strip_edges() == "" or game.link.on_server() or not PlayerCode.has_room())


## «Создать»: the new character plays from now on.
func create() -> void:
	if _create.disabled:
		return
	_again = game.save.change_player(func() -> bool:
		if not PlayerCode.add(str(_draft.name), Looks.clean(_draft.looks)):
			return false
		ServerList.set_player_name(str(_draft.name), _draft.get("made", false))
		return true) or _again
	closed.emit(_again)


# --- The window -------------------------------------------------------------------------------------

func layout(screen: Vector2) -> void:
	var double := Kit.double_fits(screen, MARGIN)
	box.custom_minimum_size.x = Kit.WIDTH_DOUBLE if double else Kit.WIDTH
	_mine.vertical = not double
	_mine.add_theme_constant_override("separation", Kit.COLUMN_GAP if double else 8)
	page.custom_minimum_size.y = 0.0
	if tab == 1:
		EditCharacter.stand_page(page, screen, panel)
		return
	# As many rows as the screen has room for, the rest scrolled.
	var most := clampi(rows.size(), 1, ROWS_MOST)
	for n in range(most, ROWS_LEAST - 1, -1):
		_scroll.custom_minimum_size.y = n * (CharacterRow.ROW_H + ROWS_GAP) - ROWS_GAP
		if panel.get_combined_minimum_size().y <= screen.y - 2 * MARGIN:
			break


## Up and down pick a character, Enter takes the one picked; on «Новый» the keys pick the looks (CharacterPage.key).
func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventKey and event.pressed:
		var k: int = event.physical_keycode
		var took := false
		if k == KEY_ENTER or k == KEY_KP_ENTER:
			took = not event.echo
			if took and tab == 0:
				choose()
			elif took:
				create()
		elif tab == 1:
			took = page.key(event)
		elif k == KEY_UP or k == KEY_DOWN:
			took = true
			pick(clampi(picked + (1 if k == KEY_DOWN else -1), 0, rows.size() - 1))
			_scroll.ensure_control_visible(rows[picked])
		if took:
			get_viewport().set_input_as_handled()
			return
	super(event)
