extends "res://tests/unit/test_case.gd"
## How the player plays (PlayLog, docs/systems/logs.md): what an ask counts as, why one was refused, the time and the first
## times, what was left or never tried, nothing kept without the consent, no name kept, the files past a new start.

const PlayLog := preload("res://src/client/game/play_log.gd")
const Protocol := preload("res://src/shared/net/protocol.gd")
const MessageLog := preload("res://src/client/game/message_log.gd")
const PlayPage := preload("res://src/client/ui/debug/play_page.gd")
const DIR := "user://play_test"
var FAR := Lang.line("[s_too_far]", ["[player_n2]"])


class Hero extends RefCounted:
	var hand := ""
	func held() -> String:
		return hand


class Agreed extends RefCounted:
	var improve := true


class Game extends RefCounted:
	var settings := Agreed.new()
	var character := Hero.new()
	var bot = null
	var world_seed := 5


func run() -> void:
	var game := Game.new()
	var log := PlayLog.new(game, DIR)
	log.forget()
	_test_asks(game, log)
	_test_refused(log)
	_test_died(log)
	_test_files(game, log)
	_test_consent(game, log)
	log.forget()


func _test_asks(game: Game, log: PlayLog) -> void:
	log.heard(Protocol.GATHER, [{}], true)
	log.heard(Protocol.FRONT, [0], true)
	_check(log.data.n.get("gather") == 2, "bare hands gather: %s" % [log.data.n])
	var rod := ""
	for id: String in Items.IDS:
		if Tools.of(id).get("tool", "") == "rod":
			rod = id
	game.character.hand = rod
	log.heard(Protocol.FRONT, [0], true)
	_check(log.data.n.get("fish") == 1 and log.data.first.has("fish"), "the action button fishes with a rod: %s" % [log.data.n])
	log.heard(Protocol.CRAFT, ["x", 1], true)
	log.heard(Protocol.CRAFT_CANCEL, [0], true)
	_check(log.data.crafts == 1 and log.data.dropped == 1, "a job started and one dropped")
	log.data.time = {"gather": 4000.0}
	_check(log.left() == ["craft", "fish"] or log.left() == ["gather", "craft", "fish"], "tried and left long ago: %s" % [log.left()])
	_check("boat" in log.untried() and not "walk" in log.untried() and not "others" in log.untried(), "never tried: %s" % [log.untried()])


func _test_refused(log: PlayLog) -> void:
	var said := {"kind": MessageLog.SAID, "text": Lang.line("[s_too_far]", ["Маша"])}
	log._on_told(said)
	_check(log.data.refused.is_empty(), "a message by itself is no refusal")
	log.heard(Protocol.FRONT, [0], false)
	_check(log.data.refused == {FAR: 1.0}, "the reason told just before the answer: %s" % [log.data.refused])
	log.heard(Protocol.FRONT, [0], false)
	log._on_told(said)
	log._on_told(said)
	_check(log.data.refused == {FAR: 2.0}, "why it was refused, without the name: %s" % [log.data.refused])
	log._said = ""
	log.heard(Protocol.FRONT, [0], false)
	log._on_told({"kind": MessageLog.SAID, "text": "Маша ушла"})
	_check(log.data.refused.size() == 1, "words that are no key are not kept")
	log.data.refused = {}
	for percent: float in [43.0, 51.0]:
		log._refuse(PlayLog.nameless(Lang.line("[not_ripe_yet]", ["[bag_is_full]", percent])))
	log._refuse(PlayLog.nameless(Lang.line("[not_ripe_yet]", ["[too_far]", 51.0])))
	_check(log.data.refused.values() == [2.0, 1.0] and "51" in log.data.refused.keys()[0],
		"a refusal is counted by what it is about, with the last numbers: %s" % [log.data.refused])
	_check(PlayLog.nameless(Lang.line("[territory_no_entry]", ["Маша"])) == "[this_is_someone_elses_territory]", "no name of a land")
	_check(PlayLog.nameless(Lang.line("[dog_is_hungry]", ["Маша"])).contains("dog]"), "no name of a dog")
	_check(PlayPage.whole("%s: больше ничего до весны") == "Больше ничего до весны" and PlayPage.whole("В сумке нет: %s") == "В сумке нет"
		and PlayPage.whole("Нечем стрелять: «%s»") == "Нечем стрелять" and PlayPage.whole("Ещё не созрело: %s, %d%%") == "",
		"one kept without its values reads whole or not at all")


func _test_died(log: PlayLog) -> void:
	log._died("player:Маша")
	_check(log.data.died == {"player:": 1.0}, "of a player only that it was one: %s" % [log.data.died])


func _test_files(game: Game, log: PlayLog) -> void:
	log._on_line([1000, "D", "act", "dig → true", true])
	log.write_lines()
	log.save()
	var again := PlayLog.new(game, DIR)
	_check(again.data.n == {"gather": 2.0, "fish": 1.0, "craft": 1.0} and again.data.visits.size() == 1 and again.data.died == {"player:": 1.0},
		"the numbers come back: %s" % [again.data])
	_check(again.lines().size() == 1 and again.lines()[0].contains("dig → true"), "so do the last actions: %s" % [again.lines()])
	var f := FileAccess.open(DIR.path_join("play.json"), FileAccess.WRITE)
	f.store_string("{\"version\": 1, \"time\": [], \"n\": {\"gather\": \"x\"}, \"visits\": [3]}")
	f.close()
	_check(PlayLog.new(game, DIR).data.n.is_empty(), "a broken file breaks nothing")


func _test_consent(game: Game, log: PlayLog) -> void:
	log.forget()
	_check(log.lines().is_empty() and not FileAccess.file_exists(DIR.path_join("play.json")), "forgotten: no file stays")
	game.settings.improve = false
	log.heard(Protocol.GATHER, [{}], true)
	log._on_line([1000, "D", "act", "dig → true", true])
	_check(log.data.n.is_empty() and log.lines().is_empty(), "nothing is kept without the consent")
