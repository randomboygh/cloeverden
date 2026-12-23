extends RefCounted
## How a server's fights read (ServerFacts: where players may fight, how long a newcomer is safe): the line in its row
## (ServerRow), the block under the address (ServerAbout) and the rules on its card (ServerCard) say the same in the
## same words; what a death takes (Rules.death_loss), here and in one's own world; and the small pictures and words
## those are made of, which let a tap through to the row.

const Lang := preload("res://src/shared/content/lang.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")

const MODES := {"off": "[no_pvp]", "land": "[pvp_by_territory]", "all": "[pvp_everywhere]"}
const MEANS := {"off": "[pvp_off_means]", "land": "[pvp_land_means]", "all": "[pvp_all_means]"}
## What a death takes, in the order of Rules.DEATH_LOSSES: the values of «Что теряется» in the settings and in a server's
## window, and what each means.
const LOSSES := {"nothing": "[nothing]", "bag": "[death_the_bag]", "all": "[everything]"}
const LOSSES_MEAN := {"nothing": "[death_takes_nothing]", "bag": "[death_takes_the_bag]", "all": "[death_takes_everything]"}
## How strong the picture of a rule is drawn when the rule is off.
const FADED := 0.45
## Between the parts of a row's line, and more before the shield.
const APART := 4
const SHIELD_GAP := 2


## The mode of fights `pvp` in two words, "" for one not told.
static func mode(pvp: String) -> String:
	return MODES.get(pvp, "")


## Its colour among words of colour `usual`: green where nobody fights, red where everyone may.
static func color(pvp: String, usual := UiStyle.INK) -> Color:
	return {"off": UiStyle.GOOD, "all": UiStyle.DANGER}.get(pvp, usual)


## `minutes` as the game says a while: «30 мин», «2 ч», «1 ч 30 мин».
static func span(minutes: int) -> String:
	if minutes < 60:
		return Lang.f("[min]", [minutes])
	return Lang.f("[h]", [minutes / 60]) if minutes % 60 == 0 else Lang.f("[h_min]", [minutes / 60, minutes % 60])


## The same in fewer letters: «90 мин», from ten hours on whole hours.
static func short_span(minutes: int) -> String:
	return Lang.f("[min]", [minutes]) if minutes % 60 != 0 and minutes < 600 else Lang.f("[h]", [roundi(minutes / 60.0)])


## The line of a row, `wide` at most: the mode and a newcomer's protection in as many words as there is room for
## («защита 1 ч 30 мин», «1 ч 30 мин», «90 мин»). Measured by the font (a label has no theme before it is in the tree).
static func line(pvp: String, minutes: int, wide: float) -> HBoxContainer:
	var r := row(APART)
	var swords := picture("duel")
	swords.modulate.a = FADED if pvp == "off" else 1.0
	r.add_child(swords)
	var fights := word(mode(pvp), color(pvp, UiStyle.MUTED))
	r.add_child(fights)
	if pvp == "off":
		return r
	r.add_child(gap(SHIELD_GAP))
	var shield := picture("shield")
	shield.modulate.a = 1.0 if minutes > 0 else FADED
	r.add_child(shield)
	var room := wide - swords.texture.get_width() - shield.texture.get_width() - SHIELD_GAP - 4 * APART
	var said: Array[String] = ["[newcomer_not_safe]", "[none]"]
	if minutes > 0:
		said = [Lang.f("[newcomer_safe_for]", [span(minutes)]), span(minutes), short_span(minutes)]
	while said.size() > 1 and UiStyle.text_width(mode(pvp)) + UiStyle.text_width(said[0]) > room:
		said.pop_front()
	r.add_child(word(said[0], UiStyle.MUTED))
	# A language with a longer word for the mode: that one is cut, not the time.
	var left := room - UiStyle.text_width(said[0])
	if UiStyle.text_width(mode(pvp)) > left:
		_cut(fights, left)
	return r


## The rules of the fights, a line each: [icon ("" none), words, colour, how strong the icon is drawn].
static func about(pvp: String, minutes: int) -> Array:
	var out := [["duel", heading(pvp), color(pvp), FADED if pvp == "off" else 1.0], ["", MEANS.get(pvp, ""), UiStyle.MUTED, 1.0]]
	if pvp != "off":
		out.append(["shield", Lang.f("[newcomers_are_safe_for]", [span(minutes)]) if minutes > 0 else "[nothing_protects_newcomers]",
			UiStyle.INK, 1.0 if minutes > 0 else FADED])
	return out


## The rules of the server's card (ServerCard), a heading and its line each: [icon, heading, line, colour of the
## heading on paper, how strong the icon is drawn]. `mine`: the player is still safe as a newcomer; `sack`: seconds a
## sack is its owner's and their team's (Character.SACK_SAFE); `circle`: the radius of the peaceful circle round the
## start (Peace) in cells, 0 for none; `loss`: what a death takes (Rules.death_loss).
static func rules(pvp: String, minutes: int, mine: bool, sack: float, circle: int, loss := "bag") -> Array:
	var off := pvp == "off"
	var ink: Color = {"off": UiStyle.PAPER_GOOD, "all": UiStyle.DANGER_DARK}.get(pvp, UiStyle.DARK_INK)
	var out := [["duel", heading(pvp), MEANS.get(pvp, ""), ink, FADED if off else 1.0]]
	if not off and minutes <= 0:
		out.append(["shield", "[nothing_protects_newcomers]", "[you_may_be_struck_at_once]", UiStyle.DARK_INK, FADED])
	elif not off and mine:
		out.append(["shield", Lang.f("[you_are_safe_for]", [span(minutes)]), "[if_you_strike_nobody]", UiStyle.DARK_INK, 1.0])
	elif not off:
		out.append(["shield", Lang.f("[newcomers_are_safe_for]", [span(minutes)]), "[your_safety_is_over]", UiStyle.DARK_INK, 1.0])
	if circle > 0:
		out.append(["peace", Lang.f("[peaceful_circle_rule]", [Lang.f("[m]", [roundi(circle * WorldData.CELL)])]),
			"[no_claims_there]" if off else "[no_fights_nor_claims_there]", UiStyle.DARK_INK, 1.0])
	out.append(["land", "[boundary_post_rule]", "[the_post_keeps_strangers_out]", UiStyle.DARK_INK, 1.0])
	if loss == "nothing":
		out.append(["sack", "[a_death_takes_nothing]", "[all_you_have_stays]", UiStyle.DARK_INK, FADED])
	else:
		out.append(["sack", "[sack_with_what_is_worn]" if loss == "all" else "[sack_after_death]",
			Lang.f("[the_sack_is_yours_for]", [span(roundi(sack / 60.0))]), UiStyle.DARK_INK, 1.0])
	return out


## The mode as a rule's heading: «PvP выключен» rather than «Без PvP».
static func heading(pvp: String) -> String:
	return "[pvp_is_off]" if pvp == "off" else mode(pvp)


static func word(text: String, color_ := UiStyle.INK) -> Label:
	var l := UiStyle.label(text, color_)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## Words of the server's own (its name, its address): not the game's texts, cut with «…» where there is no room.
static func own_word(text: String, color_ := UiStyle.INK) -> Label:
	var l := word(text, color_)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_cut(l, 0.0)
	return l


## Lets the words of `l` be cut with «…» where they have less room than they take, `wide` at least theirs.
static func _cut(l: Label, wide: float) -> void:
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size.x = wide


static func picture(icon: String, side := 0.0) -> TextureRect:
	var p := TextureRect.new()
	p.texture = UiStyle.icon(icon)
	p.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size = Vector2(side, side)
	return p


static func row(apart: int) -> HBoxContainer:
	var r := Kit.row(apart)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Empty room `wide` across; 0 takes what is left of the line.
static func gap(wide := 0.0) -> Control:
	var g := Control.new()
	g.custom_minimum_size.x = wide
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wide == 0.0:
		g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return g
