extends RefCounted
## The main options (the owner's ask of 2026-12-26): those most players look for or change more than once. A tab of
## «Настройки» and «Тестирование» and the rules of a server's window begin with these; every other option, a new one too
## until it is named here, waits folded under the strip «Дополнительные настройки» at the page's end (FoldPart). With
## «Показать все настройки» on («Настройки» → «Другое», Settings `all_settings`, off as the game comes) each stands in its
## own place and no strip shows. The windows ask it of each of their rows (SettingsMenu.split_rows, HostScreen._shows).
##
## MAIN names them by page, as the novelty marks do (NewsMarks): a tab of SettingsMenu ("settings/game", "test/world") or
## the rules of HostScreen ("host/settings"), then the keys of its rows without their brackets, the buttons' too. A page
## with none of them has no tab while the switch is off; one not named here shows whole.
const MAIN := {
	"settings/game": ["language", "day_length", "what_is_lost", "simple_mode", "auto_pickup"],
	"settings/controls": ["controls_card", "controls_size", "controls_hand", "stick_kind", "vibration", "two_finger_camera",
		"keys_title", "action_hints"],
	"settings/interface": ["interface_size", "minimap", "newcomer_hints"],
	"settings/graphics": ["quality", "screen_mode", "full_screen", "scale", "fps_limit", "screen_shake", "fight_effects"],
	"settings/sound": ["volume"],
	"settings/other": ["show_all_settings", "export_saves", "import_saves", "analytics", "help_improve", "privacy_policy",
		"detailed_data"],
	"test/world": ["season", "time_of_day", "flow_of_time", "weather"],
	"test/server": [],
	"test/player": ["player_speed", "noclip", "building", "free_items", "all_survival", "invulnerability", "give_tools",
		"autopilot_plays", "duel_rival", "call_to_a_duel", "to_the_place_of_the"],
	"test/caves": [],
	"test/debug": [],
	"host/settings": ["players_max", "cheats_allow", "day_length", "animals_attack", "what_is_lost", "PvP"],
}

## Every option shows (Settings.apply).
static var all := false


## Whether the option `key` of page `page` stands in its place there now, not in the folded part.
static func shows(page: String, key: String) -> bool:
	return all or not MAIN.has(page) or key in MAIN[page]


## Whether page `page` has a tab now: some of its options are main ones.
static func has_page(page: String) -> bool:
	return all or not MAIN.has(page) or not MAIN[page].is_empty()


## The text's key `name` without its brackets.
static func bare(name: String) -> String:
	return name.trim_prefix("[").trim_suffix("]")
