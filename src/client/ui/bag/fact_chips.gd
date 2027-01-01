extends HFlowContainer
## What a thing is, as small wells with a picture and a few letters in named groups laid
## side by side (a group that does not fit goes on the next line), a tooltip naming each
## well (plan/design/ui.md, section 5): the craft tab's recipe (the materials, have /
## need, the station, the tools, the time, what it makes, by-products) and the stack
## chosen in the bag (item_groups: weight, food, the tool's work, how long it lasts).
## Short ones read red. A finger held on a well shows its tooltip (TapWell).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const Items := preload("res://src/shared/content/items.gd")
const Quality := preload("res://src/shared/game/craft/quality.gd")
const Vitals := preload("res://src/shared/game/player/vitals.gd")
const Tools := preload("res://src/shared/content/tools.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Mat := preload("res://src/shared/content/materials.gd")
const AiRules := preload("res://src/shared/content/ai_rules.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Measure := preload("res://src/client/common/measure.gd")
const Marks := preload("res://src/shared/game/craft/marks.gd")
const Hallmarks := preload("res://src/client/common/hallmarks.gd")
const Illnesses := preload("res://src/shared/content/illnesses.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Body := preload("res://src/shared/game/player/body.gd")
const TapWell := preload("res://src/client/ui/kit/tap_well.gd")

const GAP := 4
## The space between groups.
const GROUP_GAP := 8
## Lines of groups the panel keeps room for, shown or not, so it keeps its height.
const LINES := 1

## The width the owner gives (0: whatever this container has). Without it the groups hold a container that was wider
## before (a phone turned) as wide as they were, and the window with it.
var most := 0.0:
	set(v):
		if v != most:
			most = v
			_fit()
var _line_height := 0.0


func _init() -> void:
	add_theme_constant_override("h_separation", GROUP_GAP)
	add_theme_constant_override("v_separation", GAP)
	sort_children.connect(_fit)


func _ready() -> void:
	var group := _group()
	_fill(group, ["[weight]", [[null, "0", false, ""]]])
	add_child(group)
	# The caption's height and a well's by themselves: a flow container knows its own only once laid out.
	_line_height = group.get_child(0).get_combined_minimum_size().y + group.get_theme_constant("separation") \
		+ group.get_child(1).get_child(0).get_combined_minimum_size().y
	keep_lines(LINES)
	remove_child(group)
	group.free()


## Keeps room for `n` lines of groups, shown or not.
func keep_lines(n: int) -> void:
	custom_minimum_size.y = n * _line_height + (n - 1) * GAP


## The height of a line of groups.
func line_height() -> float:
	return _line_height


## How many lines the groups shown take `wide` UI pixels across.
func lines_at(wide: float) -> int:
	var out := 1
	var x := 0.0
	for group: Control in get_children():
		if not group.visible:
			continue
		var need := minf(_need(group), wide)
		if x > 0.0 and x + GROUP_GAP + need > wide:
			out += 1
			x = 0.0
		x += need + (GROUP_GAP if x > 0.0 else 0)
	return out


## The width group `group` asks for with its wells in one line.
static func _need(group: VBoxContainer) -> float:
	var need := 0.0
	for well: Control in group.get_child(1).get_children():
		if well.visible:
			need += well.get_combined_minimum_size().x + GAP
	return maxf(maxf(need - GAP, 0.0), group.get_child(0).get_combined_minimum_size().x)


## Shows `groups`: [caption, wells] each, a well being [picture, letters, short, tooltip];
## a group without wells is left out.
func show_groups(groups: Array) -> void:
	var shown := groups.filter(func(g: Array) -> bool: return not g[1].is_empty())
	while get_child_count() < shown.size():
		add_child(_group())
	for i in get_child_count():
		var group: VBoxContainer = get_child(i)
		group.visible = i < shown.size()
		if group.visible:
			_fill(group, shown[i])


## Keeps each group as wide as its wells need but no wider than this container, so a
## group with more wells than fit in one line wraps them onto the next line (a flow
## container asks for the width of its widest child only, and would stack them all).
func _fit() -> void:
	var room := minf(size.x, most) if most > 0.0 else size.x
	for group: VBoxContainer in get_children():
		if not group.visible:
			continue
		var want := minf(_need(group), room) if room > 0.0 else 0.0
		if absf(group.custom_minimum_size.x - want) > 0.5:
			group.custom_minimum_size.x = want


## Group `group` (see _group) showing `g`: [caption, wells].
static func _fill(group: VBoxContainer, g: Array) -> void:
	var caption: Label = group.get_child(0)
	caption.text = g[0]
	caption.visible = g[0] != ""
	var row: HFlowContainer = group.get_child(1)
	var wells: Array = g[1]
	while row.get_child_count() < wells.size():
		row.add_child(_well())
	for j in row.get_child_count():
		row.get_child(j).visible = j < wells.size()
		if j < wells.size():
			_show(row.get_child(j), wells[j])


## Well `well` (see _well) showing `w`: [picture, letters, short, tooltip].
static func _show(well: PanelContainer, w: Array) -> void:
	var line := well.get_child(0)
	line.get_child(0).texture = w[0]
	# A thing not known yet has no picture: its «?» stands alone.
	line.get_child(0).visible = w[1] != "?"
	var label: Label = line.get_child(1)
	label.text = w[1]
	label.visible = w[1] != ""
	label.add_theme_color_override("font_color", UiStyle.DANGER if w[2] else UiStyle.INK)
	well.tooltip_text = w[3]


## One well by itself showing `w` (see show_groups): it stands beside words about it.
static func well(w: Array) -> PanelContainer:
	var out := _well()
	_show(out, w)
	return out


## A group: its caption over wells that wrap into lines.
static func _group() -> VBoxContainer:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 1)
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_child(UiStyle.label("", UiStyle.MUTED))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", GAP)
	row.add_theme_constant_override("v_separation", GAP)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_child(row)
	return group


## A small well with a picture and a few letters.
static func _well() -> TapWell:
	var p := TapWell.new()
	var box := UiStyle.slot()
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_content_margin(side, 4)
	p.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(row)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(12, 12)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var label := UiStyle.label()
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return p


## The wear item_groups is given for a thing made new (a recipe), not a stack in a bag.
const NEW := -(1 << 30)

## The groups every item has, for `count` of item `id` worn by `worn` swings (a stack in
## the bag; below none for one made by a skilled hand, with swings to spare) or made new
## (worn NEW, a recipe): its weight (`weight` when it holds more,
## a chest with things), what it feeds, how warm clothes keep, what a bag on the back adds, a tool's power, the
## time of its swing and its reach, and how many swings it lasts; how far a light reaches
## and how long one burns (`burn_left` of it when one of them is lit, a share 0..1);
## how long food keeps and how fresh a stack is (`fresh` 0..1, below 0 for one made new).
## What a weapon shoots, with `ammo` of it in the bag (-1: not counted, a recipe).
## The stack's quality `q` (below 0 for a recipe: not shown; a collectible card has its grade instead) and what it does
## to food, warmth, a tool's swing and its swings (Quality); beside it who made it, `maker` ("" none, Marks); `ground`
## strokes of it a whetstone has ground off (Inventory.ground_of).
static func item_groups(id: String, count: int, worn := NEW, weight := -1.0, burn_left := 1.0, fresh := -1.0, ammo := -1, q := -1, maker := "", ground := 0) -> Array:
	var it := Items.get_item(id)
	var k := Quality.lasts(q) if q >= 0 else 1.0
	var groups := [["[weight]", [[ItemIcons.picture("weight"), Lang.f("[kg]", [(weight if weight >= 0.0 else Items.weight(id) * count)]), false, "[weight]"]]]]
	if q >= 0 and not it.get("card", false):
		groups.append(["[a_masterpiece]" if q > Quality.MAX else "[quality]", [[UiStyle.icon("star"), "%d" % q, q < Quality.GRADES[0][0],
			Lang.f("[quality_of_affects_a_tools]", [Quality.grade_name(q), q, Quality.BEST if q > Quality.MAX else Quality.MAX])]]])
	if maker != "":
		# The maker's name beside the hallmark of their hand (Marks, Mastery).
		var name := Marks.name_in(maker)
		var hallmark := Marks.hallmark_in(maker)
		groups.append(["[maker]", [[UiStyle.icon("hammer") if hallmark == 0 else Hallmarks.icon(hallmark), name, false,
			Lang.f("[made_by_s]", [name]) if hallmark == 0 else Lang.f("[made_by_s_hallmark]", [name, Hallmarks.title(hallmark)])]]])
	if Items.get_item(id).get("masks", 0.0) > 0.0:
		groups.append(["[health_n2]", [[UiStyle.icon("clock"), Lang.f("[d]", [str(snappedf(Items.get_item(id).get("masks", 0.0), 0.1))]), false, "[hides_your_scent]"]]])
	if Items.food(id) > 0.0:
		var food := [[ItemIcons.picture("food"), "+%d" % roundi(Items.food(id) * k), false, "[satiety]"]]
		var keeps := Items.spoils(id)
		if keeps > 0.0:
			var days := Lang.f("[d]", [str(snappedf(keeps, 0.1))])
			food.append([UiStyle.icon("clock"), "%d%%" % roundi(fresh * 100.0) if fresh >= 0.0 else days, fresh >= 0.0 and fresh < 0.25,
				Lang.f("[freshness_spoils_in_longer_in]", [days])])
		_risk(id, fresh, food)
		if Items.heal(id) > 0.0:
			food.append([ItemIcons.picture("heart"), "+%d" % roundi(Items.heal(id) * k), false, "[health_n2]"])
		if Items.fortify(id) > 0.0:
			food.append([ItemIcons.picture("heart_gold"), "+%d" % roundi(Items.fortify(id) * k), false,
				Lang.f("[golden_health_for_min]", [roundi(Items.fortify_time(id) / 60.0)])])
		# A hot dish (a stew, a roast) warms for a while like a tea.
		if Items.warms(id) > 0.0:
			food.append([ItemIcons.picture("thermo"), Measure.warmer(Items.warms(id) * k), false,
				Lang.f("[feels_warmer_for_min]", [roundi(Items.warms_time(id) / 60.0)])])
		# A jam that eases an illness (Vitals.cure), as the teas below.
		if Items.cures(id) > 0.0 and Items.drink(id) <= 0.0:
			food.append([ItemIcons.picture("sick"), "-%d%%" % roundi(Items.cures(id) * 100.0), false, "[eases_an_illness]"])
		# Chocolate drives a little sleep off, as a tea below.
		if Items.wakes(id) > 0.0 and Items.food(id) >= Items.drink(id):
			food.append([ItemIcons.picture("sleep"), "+%d" % roundi(Items.wakes(id) * k), false, "[energy_at_once]"])
		# A dish counts for a varied table (Vitals.eat_dish).
		if Items.dish(id):
			food.append([ItemIcons.picture("hearty"), "", false, Lang.f("[a_dish_for_a_hearty_table]", [Vitals.TABLE_DISHES])])
		groups.append(["[food]", food])
	if Items.drink(id) > 0.0:
		var drink := [[ItemIcons.picture("water"), "+%d" % roundi(Items.drink(id) * k), false, "[water]"]]
		# A tea that warms or gives strength, for a while.
		if Items.warms(id) > 0.0 and Items.food(id) <= 0.0:
			drink.append([ItemIcons.picture("thermo"), Measure.warmer(Items.warms(id) * k), false,
				Lang.f("[feels_warmer_for_min]", [roundi(Items.warms_time(id) / 60.0)])])
		# A handful of snow cools the body (Vitals.chill).
		if Items.chills(id) > 0.0:
			drink.append([ItemIcons.picture("thermo"), "-%d" % roundi(Items.chills(id)), false, "[cools_the_body]"])
		if Items.vigor(id) > 0.0:
			drink.append([ItemIcons.picture("bolt"), "-%d%%" % roundi(Items.vigor(id) * 100.0), false,
				Lang.f("[work_tires_less_for_min]", [roundi(Items.vigor_time(id) * k / 60.0)])])
		# A tea that drives sleep off: the energy it gives back (Vitals.wake_up).
		if Items.wakes(id) > 0.0 and Items.food(id) < Items.drink(id):
			drink.append([ItemIcons.picture("sleep"), "+%d" % roundi(Items.wakes(id) * k), false, "[energy_at_once]"])
		# A herbal tea that eases an illness (Vitals.cure).
		if Items.cures(id) > 0.0:
			drink.append([ItemIcons.picture("sick"), "-%d%%" % roundi(Items.cures(id) * 100.0), false, "[eases_an_illness]"])
		if Items.food(id) <= 0.0:
			_risk(id, fresh, drink)
		groups.append(["[drinking]", drink])
	var clothing := _clothing(it, k)
	if not clothing.is_empty():
		groups.append(["[clothing]", clothing])
	# Bellows: how much faster the station beside them works and how much longer its coal lasts.
	if not it.get("bellows", {}).get("stations", []).is_empty():
		var at := Lang.t(Items.title(it.bellows.stations[0]))
		groups.append(["[blowing]", [[UiStyle.icon("hammer"), "×%s" % snappedf(it.bellows.pace, 0.1), false, Lang.f("[work_at_s_beside_goes_faster]", [at])],
			[UiStyle.icon("feed"), "-%d%%" % roundi((1.0 - it.bellows.fuel) * 100.0), false, Lang.f("[the_coal_of_s_beside_burns_slower]", [at])]]])
	# A bell: how far its peal is heard (metres) and how long the team sees where it rang (Placed.ring).
	if it.get("bell", {}).get("reach", 0.0) > 0.0:
		groups.append(["[peal]", [[UiStyle.icon("speaker"), Lang.f("[m]", [roundi(it.bell.reach * WorldData.CELL)]), false, "[heard_this_far_metres]"],
			[UiStyle.icon("team"), Lang.f("[s]", [roundi(it.get("bell", {}).get("call", 0.0))]), false, "[your_team_sees_where_it_rang]"]]])
	# What one lies or sits on: how many times faster sleep and strength come back.
	if it.get("bedding", 1.0) > 1.0:
		groups.append(["[field.items.bedding]", [[ItemIcons.picture("sleep"), "×%s" % _short(it.bedding), false, "[field.items.bedding.about]"]]])
	if it.get("seat", 1.0) > 1.0:
		groups.append(["[field.items.seat]", [[ItemIcons.picture("bolt"), "×%s" % _short(it.seat), false, "[field.items.seat.about]"]]])
	# A raft, a boat, a canoe: how fast it is rowed empty and how many cells of things it carries.
	if it.get("vessel", {}).get("speed", 0.0) > 0.0:
		var vessel := [[UiStyle.icon("go"), Lang.f("[m_s]", [_short(it.vessel.speed * Body.SPEED * WorldData.CELL)]), false, "[rowed_empty_m_s]"]]
		if int(it.get("cargo", {}).get("places", 0)) > 0:
			vessel.append([UiStyle.icon("bag"), str(int(it.cargo.places)), false, "[field.items.cargo.about]"])
		groups.append(["[field.items.vessel]", vessel])
	# A cup for the sap of a tree (Taps): how many portions it holds and in how long they run in.
	if int(it.get("taps", 0)) > 0:
		groups.append(["[field.items.taps]", [[ItemIcons.picture("water"), str(int(it.taps)), false, "[portions_of_sap_it_holds]"],
			[UiStyle.icon("clock"), Lang.f("[d]", [str(snappedf(it.tap_days, 0.1))]), false, "[the_sap_fills_it_in]"]]])
	# A clock: how far its strikes are heard (GardenDecor).
	if it.get("strikes", 0.0) > 0.0:
		groups.append(["[field.items.strikes]", [[UiStyle.icon("speaker"), Lang.f("[m]", [roundi(it.strikes * WorldData.CELL)]), false, "[strikes_heard_this_far_metres]"]]])
	# A ball: the fastest it is kicked (Balls).
	if it.get("ball", 0.0) > 0.0:
		groups.append(["[field.items.ball]", [[UiStyle.icon("go"), Lang.f("[m_s]", [_short(it.ball)]), false, "[fastest_kick_m_s]"]]])
	if Items.bag_slots(id) > 0:
		groups.append(["[bag]", [_bag_well(id)]])
	if Items.quiver_holds(id) > 0:
		groups.append(["[quiver]", [_quiver_well(id)]])
	if it.get("shot", {}).get("bursts", "") != "":
		# A snowball has no power: how far it flies and what it does to the one it hits.
		groups.append(["[tool]", [[UiStyle.icon("target"), str(it.range), false, "[reach_cells]"],
			[ItemIcons.picture("drop"), "+%d%%" % roundi(it.shot.wets * 100.0), false, "[field.items.hit_wets]"],
			[ItemIcons.picture("thermo"), "-%d" % roundi(it.shot.chills), false, "[field.items.hit_chills]"]]])
	elif it.get("guard", 0.0) > 0.0:
		# A shield strikes nothing: what it takes of a blow and what holding one off costs.
		groups.append(["[tool.shield]", [[UiStyle.icon("shield"), "%d%%" % roundi(it.guard * 100.0), false, "[takes_of_a_blow_from_before]"],
			[ItemIcons.picture("bolt"), "-%d" % roundi(Vitals.COSTS.block), false, "[strength_each_blow_costs]"]]])
	elif it.get("tool", "none") != "none":
		groups.append(["[tool]", [[UiStyle.icon("power"), str(it.power), false, power_hint(it)],
			[UiStyle.icon("hammer"), Lang.f("[s_n2]", [(it.swing / (Quality.faster(q) if q >= 0 else 1.0))]), false, "[stroke_seconds_the_skill_speeds]"],
			[UiStyle.icon("target"), str(it.reach), false, "[reach_cells]"]]])
	var shoots: String = it.get("ammo", "")
	if shoots != "" and it.get("tool", "") == "rod":
		var tip := Lang.f("[bait_one_per_cast_without]", [Lang.t(Items.title(shoots))])
		var left := "[no_n2]" if ammo == 0 else (str(ammo) if ammo > 0 else "")
		groups.append(["[bait]", [[ItemIcons.of_item(shoots), left, ammo == 0, tip]]])
	elif shoots != "":
		var tip := Lang.f("[shoots_one_per_shot]", [Lang.t(Items.title(shoots))])
		if ammo == 0:
			tip += Lang.t("[none_in_the_bag_nothing]")
		var left := "[no_n2]" if ammo == 0 else (str(ammo) if ammo > 0 else "")
		groups.append(["[ammo]", [[ItemIcons.of_item(shoots), left, ammo == 0, tip]]])
	if it.get("light", 0.0) > 0.0:
		var light := [[UiStyle.icon("sun"), str(snappedf(it.light, 0.1)), false, "[light_cells]"]]
		var burns: float = it.get("burns", 0.0)
		if burns > 0.0:
			var text := _minutes(burns)
			if burn_left < 1.0:
				text = "%s/%s" % [_minutes(burns * burn_left), text]
			light.append([UiStyle.icon("light"), text, burn_left < 0.25, "[one_burns_for_min_s]"])
		# A lamp that warms a little (Warmth.lamp_heat).
		if it.get("heats", 0.0) > 0.0:
			light.append([ItemIcons.picture("thermo"), Measure.warmer(it.heats), false, "[warms_beside_it]"])
		if it.get("scents", 0.0) > 0.0:
			light.append([ItemIcons.picture("sleep"), "×%d" % int(Vitals.SCENTED), false, "[the_rested_morning_lasts_longer]"])
		groups.append(["[light]", light])
	# A hearth (a fireplace, a stove): how long it burns full, and how long its stone warms on after that (Placed.stone_warmth).
	if it.get("fire", {}).get("here", false) and it.get("model", "") != "" and it.get("fire", {}).get("most", 0.0) > 0.0:
		var hearth := [[UiStyle.icon("light"), _minutes(it.fire.most), false, "[full_it_burns_for_min_s]"]]
		if it.get("fire", {}).get("keeps_heat", 0.0) > 0.0:
			hearth.append([ItemIcons.picture("thermo"), _minutes(it.fire.keeps_heat), false, "[its_stone_warms_on_for_min_s]"])
		groups.append(["[hearth_group]", hearth])
	# A crystal pendant: a faint glow round the one wearing it (Character.light_worn).
	if it.get("worn_light", 0.0) > 0.0:
		groups.append(["[light]", [_glow_well(it)]])
	var d: int = Quality.durability(it.get("durability", 0), q) if q >= 0 else it.get("durability", 0)
	if d > 0:
		# A whetstone lasts so many sharpenings, not strokes.
		var tip := Lang.t("[durability_strokes_until_it_breaks]" if it.get("sharpens", []).is_empty() else "[durability_sharpenings_until_it_breaks]")
		if worn == NEW:
			groups.append(["[durability]", [[UiStyle.icon("shield"), str(d), false, tip]]])
		else:
			var left := maxi(0, d - ground - worn)
			if worn < 0:
				tip += Lang.f("[strokes_held_back_by_a]", [-worn])
			var chips := [[UiStyle.icon("shield"), "%d/%d" % [left, d - ground], float(left) / d < 0.25, tip]]
			if ground > 0:
				chips.append([UiStyle.icon("act_sharpen"), "-%d" % ground, false, Lang.f("[strokes_ground_off]", [ground, d])])
			groups.append(["[durability]", chips])
	return groups


## What the clothes of record `it` give the one who wears them, their quality counted by `k` (Quality.lasts), as wells.
static func _clothing(it: Dictionary, k: float) -> Array:
	var clothing := []
	if it.get("warmth", 0.0) > 0.0:
		clothing.append([ItemIcons.picture("thermo"), Measure.warmer(it.warmth * k), false, "[warmer_by_this_many_degrees]"])
	# Snowshoes: how much less deep snow slows and tires (Body.snow_grip).
	if it.get("snow_walk", 0.0) > 0.0:
		clothing.append([UiStyle.icon("snow"), "-%d%%" % roundi(it.snow_walk * 100.0), false, "[deep_snow_slows_and_tires_less]"])
	# Skates: how much faster on ice (Body.skate).
	if it.get("skate", 0.0) > 0.0:
		clothing.append([UiStyle.icon("skate"), "+%d%%" % roundi((it.skate - 1.0) * 100.0), false, "[faster_on_ice]"])
	# Rubber boots: how much less shallow water and a bog slow (Body.wade_grip).
	if it.get("wade_walk", 0.0) > 0.0:
		clothing.append([ItemIcons.picture("drop"), "-%d%%" % roundi(it.wade_walk * 100.0), false, "[shallow_water_and_bog_slow_less]"])
	# A swimming vest: how much less swimming tires; with no strength left it holds one up (Vitals.floats).
	if it.get("buoys", 0.0) > 0.0:
		clothing.append([ItemIcons.picture("bolt"), "-%d%%" % roundi(it.buoys * 100.0), false, "[swimming_tires_less_never_drown]"])
	# A tarred cloak: how much less rain and snow wet the body (Character.rain_guard).
	if it.get("rain_guard", 0.0) > 0.0:
		clothing.append([UiStyle.icon("rain"), "-%d%%" % roundi(it.rain_guard * 100.0), false, "[rain_wets_less]"])
	elif it.get("rain_guard", 0.0) < 0.0:
		clothing.append([UiStyle.icon("rain"), "+%d%%" % roundi(-it.rain_guard * 100.0), false, "[rain_wets_more]"])
	# A straw hat: how many degrees of the sun's heat its shade takes off (Warmth.sun_shade).
	if it.get("sun_guard", 0.0) > 0.0:
		clothing.append([UiStyle.icon("sun"), Measure.warmer(-it.sun_guard), false, "[sun_heat_less_by_degrees]"])
	return clothing


## What thing `id` of quality `q` gives on the body, as wells (see show_groups): what clothes do, the slots of a bag on
## the back, the glow of a crystal.
static func worn_wells(id: String, q: int) -> Array:
	var it := Items.get_item(id)
	var out := _clothing(it, Quality.lasts(q))
	if Items.bag_slots(id) > 0:
		out.append(_bag_well(id))
	if Items.quiver_holds(id) > 0:
		out.append(_quiver_well(id))
	if it.get("worn_light", 0.0) > 0.0:
		out.append(_glow_well(it))
	return out


static func _bag_well(id: String) -> Array:
	return [UiStyle.icon("bag"), "+%d" % Items.bag_slots(id), false, "[slots_worn_on_the_back]"]


static func _quiver_well(id: String) -> Array:
	return [UiStyle.icon("quiver"), str(Items.quiver_holds(id)), false, "[arrows_the_quiver_holds]"]


static func _glow_well(it: Dictionary) -> Array:
	return [UiStyle.icon("sun"), str(snappedf(it.worn_light, 0.1)), false, "[glows_worn_cells]"]


## What the power of tool record `it` means, with the thing of its class the player meets
## most as the example (the first broad-leaved tree for an axe, stone for a pickaxe, the
## largest animal that can be hit for a weapon), by the same formulas the rules use
## (Tools.hits_to, Tools.swing_time): the chip tells the player what the number does.
static func power_hint(it: Dictionary) -> String:
	var p: int = it.get("power", 0)
	match it.get("tool", "none"):
		"axe":
			if not Trees.SPECIES.is_empty():
				var s: Dictionary = Trees.SPECIES[Trees.first(Trees.BROAD)]
				return Lang.f("[strike_power_this_much_durability]", [s.title, s.hits, Tools.hits_to(s.hits, p)])
		"pickaxe", "shovel":
			var m: int = Mat.STONE if it.tool == "pickaxe" else Mat.DIRT
			var t := Tools.toughness(m)
			var hardest := t
			for i in Mat.COUNT:
				if Tools.can_dig(it, i) and Tools.toughness(i) > hardest:
					hardest = Tools.toughness(i)
			return Lang.f("[power_a_cell_harder_than]", [
				Mat.NAMES[m], roundi(t), Tools.swing_time(it, m), roundi(hardest)])
		"sword", "knife", "spear", "sling", "bow":
			var big := {}
			for kind in AiRules.SPECIES:
				var a: Dictionary = AiRules.SPECIES[kind]
				if a.health > 0 and (big.is_empty() or a.health > big.health):
					big = a
			if not big.is_empty():
				return Lang.f("[strike_power_this_much_health]", [
					big.title, big.health, Tools.hits_to(big.health, p)])
	return "[strike_power]"


## Whether weapon `id` shoots something (arrows, sling stones) that bag `inv` has none
## of: it shows inactive then.
static func unarmed(inv, id: String) -> bool:
	var it := Items.get_item(id) if id != "" else {}
	var shoots: String = it.get("ammo", "")
	# A rod casts without bait too (the fish only bite seldom).
	return shoots != "" and it.get("tool", "") != "rod" and inv.count(shoots) == 0 and Tools.other_shot(it, inv.count) == ""


## Number `x` with one digit after the point, none for a whole one: "2.5", "3".
static func _short(x: float) -> String:
	return str(snappedf(x, 0.1)).trim_suffix(".0")


## Seconds `t` as minutes and seconds, "6:00".
static func _minutes(t: float) -> String:
	var s := ceili(t)
	return "%d:%02d" % [s / 60, s % 60]


## Warns in `chips` that food `id` at `fresh` of its freshness may make one ill: gone
## stale (Illnesses.stale) or raw (its `sickens`).
static func _risk(id: String, fresh: float, chips: Array) -> void:
	if (fresh >= 0.0 and Illnesses.stale(fresh)) or Items.sickens(id) > 0.0:
		chips.append([ItemIcons.picture("sick"), "", true, "[may_make_you_ill]"])
