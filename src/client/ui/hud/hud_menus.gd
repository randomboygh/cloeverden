extends "res://src/client/ui/hud/hud_layout.gd"
## The game screen's interface, part four (hud.gd): what its buttons open: the bag and a
## chest or a placed thing beside it, the statistics, the pause menu and its pages, the
## land and the team, the settings and «Тестирование», leaving for the main menu.

## The settings and the playtest page, compiled and made when first opened (settings_menu).

const SETTINGS_MENU := "res://src/client/ui/settings/settings_menu.gd"
## «Книга знаний», compiled and made when opened.
const KNOWLEDGE_BOOK := "res://src/client/ui/book/knowledge_book.gd"
const CARD_VIEWER := "res://src/client/ui/book/card_viewer.gd"
const BookMarks := preload("res://src/client/ui/book/book_marks.gd")
const SketchDesk := preload("res://src/client/ui/things/sketch_desk.gd")
const PhotoMode := preload("res://src/client/ui/photo/photo_mode.gd")
const Crafting := preload("res://src/shared/content/crafting.gd")
const StationLoads := preload("res://src/shared/game/placed/station_loads.gd")
const NearestSteps := preload("res://src/shared/game/player/nearest_steps.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const Dot := preload("res://src/client/ui/kit/dot.gd")
const AskCard := preload("res://src/client/ui/kit/ask_card.gd")
const GlWatch := preload("res://src/client/ui/debug/gl_watch.gd")
const TradeWindow := preload("res://src/client/ui/people/trade_window.gd")
const EntryCards := preload("res://src/client/ui/hud/entry_cards.gd")
const ControlsCard := preload("res://src/client/ui/hud/controls_card.gd")
const ThanksCard := preload("res://src/client/ui/people/thanks_card.gd")
const ServerCard := preload("res://src/client/ui/server/server_card.gd")
const ServerWords := preload("res://src/client/ui/server/server_words.gd")
const ServerList := preload("res://src/client/net/server_list.gd")
const Motd := preload("res://src/shared/net/motd.gd")
const Album := preload("res://src/shared/game/player/album.gd")
const CardThings := preload("res://src/shared/game/player/card_things.gd")
const OutfitWindow := preload("res://src/client/ui/things/outfit_window.gd")
const ErrandWindow := preload("res://src/client/ui/people/errand_window.gd")
const ErrandAskWindow := preload("res://src/client/ui/people/errand_ask_window.gd")
const NameWindow := preload("res://src/client/ui/things/name_window.gd")
const LandPage := preload("res://src/client/ui/people/land_page.gd")
## The group of the system windows (the pause menu, the settings and «Тестирование», «Книга
## знаний», the interface gallery): while one is shown the world behind is blurred and
## darkened (system_menu_open). The game's own windows (the bag, a chest, the map) are not in it.
const SYSTEM_MENU := "system_menu"
## «Отправить отчёт» after a long freeze, compiled when opened.
const REPORT_WINDOW := "res://src/client/ui/debug/report_window.gd"
const SAVE_CHARACTER := "res://src/client/ui/character/save_character.gd"
const OWN_CHARACTERS := "res://src/client/ui/character/own_characters.gd"
const RUN_REPORT := "res://src/client/ui/debug/run_report.gd"
## The page of the statistics, loaded when first asked for.
const PLAY_WINDOW := "res://src/client/ui/debug/play_window.gd"
const STATS_WINDOW := "res://src/client/ui/debug/stats_window.gd"
## Seconds the card of a long freeze waits for an answer.
const STALL_CARD_TIME := 20.0
## Seconds between two looks for a system window while nothing is blurred.
const MENU_LOOK_EVERY := 0.1
var _menu_look_left := 0.0
var _menu_seen := false
## «Книга знаний», kept hidden once closed (_show_book); null before it was first opened.
var book_window: Control = null
## The game stands still for the book (_show_book) till it closes.
var _book_holds := false
## A collectible card on the whole screen (show_card), and whether it holds a world of this device alone still.
var card_window: Control = null
var _card_holds := false
## What the book's nearest steps are counted over (NearestSteps.prepare_part) is still to be made ahead (_process).
var _book_waits := true
## The pause menu's steps of making ahead what its buttons open (_ahead) are all done.
var _ahead_done := false
## How many events the character had lived through when the dot on the book's button was last counted (mark_book).
var _book_events := -1
## The day the last part of each collectible card was told of (_on_card_part), by card id.
var _cards_told := {}
## keep_system_on_top is already asked for this frame.
var _on_top_asked := false
## The longest time the game stood still in this world, seconds, no report of it sent yet (offer_report); 0: none.
var froze := 0
## The freeze the card is still to tell of, seconds, 0 for none: it waits for the player to be in the world with nothing
## over it.
var _stall := 0
## When each shown system window was first seen shown (keep_system_on_top), by instance id: the
## latest stands on top.
var _shown_at := {}
var _shown_count := 0
## The photo mode (PhotoMode), made at its first use beside the HUD; null before.
var photo: Control = null
## Drawing on a wall (SketchDesk), made likewise.
var sketch: Control = null
## The cards over the game that open one at a time when the screen is free: the controls card, a server's rules.
var cards: EntryCards
## The shows of the collections' things as they are got (FindShows).
var finds
## The server joined has greeted the player (greet).
var _greeted := false
## The server's card was asked for by the player: it comes whole (open_server_card).
var _server_card_whole := false
## What the server's card said as it was made (ServerCard.stamp).
var _server_card_said := ""


## A trade started: its window opens (the bag closes); one ended: the window goes.
func _on_trade() -> void:
	if game.trade.trading() and trade_window == null:
		if bag.visible:
			toggle_bag()
		trade_window = TradeWindow.new(game)
		trade_window.closed.connect(func() -> void: trade_window = null)
		add_child(trade_window)
	elif not game.trade.trading() and trade_window != null:
		trade_window.close()


## The asks waiting changed: the bag's button carries a dot while one ran out of time unanswered (its
## tab «Команда» lists it) or an animal of the player's dies of hunger soon («Дела дома» tells which), and those tabs follow.
func _on_asks() -> void:
	Kit.dot(_bag_button, asks.missed() or game.home_chores.alarming())
	if bag != null:
		bag.refresh_team()
		bag.refresh_home()


## Opens the bag with the chest by the spawn beside it.
func open_chest() -> void:
	for e: Dictionary in game.placed.things:
		if e.items != null and e.items == game.placed.chest_items:
			open_prop(e)


## Opens the bag at placed thing `e` (see Props.placed): a chest beside the bag, the
## craft tab at a station. A storage lit by the search in the bag opens with that search.
func open_prop(e: Dictionary) -> void:
	if Items.get_item(e.item).get("claims", false):
		tap_post(e)
		return
	var sought: String = chest_marks.sought_in(e)
	if not bag.visible:
		toggle_bag()
	# A station that works by itself (StationLoads.takes: a kiln, a drying rack) opens its slots beside the bag, to lay
	# things into and take what is ready out of; one with nothing in it whose every recipe the player's skills keep closed
	# its recipes, which say what level they open at. A store a recipe lays things into (Crafting.put_store: a fermenting
	# barrel, a trap) opens its slots while anything is in them, else its recipes.
	if e.items != null and (not e.items.is_empty() or StationLoads.any_open(game.workshop, e) if StationLoads.takes(e)
			else not Crafting.put_store(e.item) or not e.items.is_empty()):
		bag.show_chest(e)
	else:
		bag.show_station(e)
	if sought != "":
		bag.look_for(sought)


## Opens the bag with the cargo of a raft or boat beside it (Boats.store_of: an entry
## like a chest's), or with the slots of a station (StationWork); with the search in the bag that lit it, as open_prop.
func open_store(e: Dictionary) -> void:
	var sought: String = chest_marks.sought_in(e)
	if not bag.visible:
		toggle_bag()
	bag.show_chest(e)
	if sought != "":
		bag.look_for(sought)


## The window that names tame animal `a` (its card's pencil).
func open_naming(a) -> void:
	if sign_window != null:
		sign_window.close()
	sign_window = NameWindow.new(game, a)
	sign_window.closed.connect(func() -> void: sign_window = null)
	add_child(sign_window)


## The window that names outfit `i` of the player, or a new one of what is worn now (OutfitWindow).
func open_outfit(i: int) -> void:
	if sign_window != null:
		sign_window.close()
	sign_window = OutfitWindow.new(game, i)
	sign_window.saved.connect(func(at: int) -> void:
		if bag.visible:
			bag.tell_of_outfit(at))
	sign_window.closed.connect(func() -> void: sign_window = null)
	add_child(sign_window)


## The window of line `id` of the list of needs (ErrandWindow).
func open_errand(id: int) -> void:
	_open_over_bag(ErrandWindow.new(game, id))


## The window that adds a line to the list of needs (ErrandAskWindow).
func open_errand_ask() -> void:
	_open_over_bag(ErrandAskWindow.new(game))


func _open_over_bag(window) -> void:
	if sign_window != null:
		sign_window.close()
	sign_window = window
	window.closed.connect(func() -> void: sign_window = null)
	add_child(window)


## Opens the window of sign `e` (Placed.is_sign): its text to read or write; of a canvas
## (Placed.is_canvas): its picture to paint; of a carved pole (Placed.is_carved): its beasts to pick; of a statue: its beast; of a hedge: its form.
func open_sign(e: Dictionary) -> void:
	if sign_window != null:
		sign_window.close()
	sign_window = PaintWindow.new(game, e) if Placed.is_canvas(e) else StatueWindow.new(game, e) if Placed.Statues.is_statue(e.item) else PoleWindow.new(game, e) if Placed.is_carved(e) else HedgeWindow.new(game, e) if Placed.Hedges.is_hedge(e) else SignWindow.new(game, e)
	sign_window.closed.connect(func() -> void: sign_window = null)
	add_child(sign_window)


## Opens the list of the books on bookcase `e` (Placed.is_bookcase, BookshelfWindow).
func open_bookcase(e: Dictionary) -> void:
	if sign_window != null:
		sign_window.close()
	sign_window = BookshelfWindow.new(game, e)
	sign_window.closed.connect(func() -> void: sign_window = null)
	add_child(sign_window)


## Opens board `e` with the notes on it (Placed.is_note_board, NoteBoardWindow).
func open_note_board(e: Dictionary) -> void:
	if sign_window != null:
		sign_window.close()
	sign_window = NoteBoardWindow.new(game, e)
	sign_window.closed.connect(func() -> void: sign_window = null)
	add_child(sign_window)


## Opens the board for draughts and chess at place `slot` of `e` (Placed.is_board, BoardWindow), or the cards there
## (Placed.is_card_place, CardWindow).
func open_board(e: Dictionary, slot: int) -> void:
	if sign_window != null:
		sign_window.close()
	sign_window = CardWindow.new(game, e, slot) if Placed.is_card_place(e, slot) else BoardWindow.new(game, e, slot)
	sign_window.closed.connect(func() -> void: sign_window = null)
	add_child(sign_window)


## Opens the window of the music box at place `slot` of `e` (Placed.is_music_box, MusicBoxWindow).
func open_music_box(e: Dictionary, slot: int) -> void:
	if sign_window != null:
		sign_window.close()
	sign_window = MusicBoxWindow.new(game, e, slot)
	sign_window.closed.connect(func() -> void: sign_window = null)
	add_child(sign_window)


## Opens the window of mirror `e` (Placed.is_mirror, MirrorWindow): the hair and the face to change.
func open_mirror(e: Dictionary) -> void:
	if sign_window != null:
		sign_window.close()
	sign_window = MirrorWindow.new(game, e)
	sign_window.closed.connect(func() -> void: sign_window = null)
	add_child(sign_window)


## Opens the book in slot `i` of the bag to read or write (BookWindow), the bag closed.
func open_written(i: int) -> void:
	if sign_window != null:
		sign_window.close()
	if bag.visible:
		bag.toggle()
	sign_window = BookWindow.of_slot(game, i)
	sign_window.closed.connect(func() -> void: sign_window = null)
	add_child(sign_window)


## Opens the window of a player's note (OwnNoteWindow, Notes): `place` a slot of the bag (an int, the bag closed),
## a drop on the ground ([chunk key, its place]) or a wall's cell (a Vector3i, Placed.is_note).
func open_own_note(place: Variant) -> void:
	if sign_window != null:
		sign_window.close()
	if place is int:
		if bag.visible:
			bag.toggle()
		sign_window = OwnNoteWindow.of_slot(game, place)
	elif place is Array:
		sign_window = OwnNoteWindow.on_ground(game, place[0], place[1])
	else:
		sign_window = OwnNoteWindow.hung(game, place)
	sign_window.closed.connect(func() -> void: sign_window = null)
	add_child(sign_window)


## Opens the window that reads the thing of slot array `s` in the bag (Treasure.reads): a
## note's words, the way to a map's cross, a sheet of notes' tune (TuneWindow). It stands in
## the sign window's place.
func open_note(s: Array) -> void:
	if sign_window != null:
		sign_window.close()
	sign_window = TuneWindow.new(game, s) if Treasure.is_tune(s[0]) else NoteWindow.new(game, s)
	sign_window.closed.connect(func() -> void: sign_window = null)
	add_child(sign_window)


## Opens the map of a player's own treasure in slot `i` of bag `bag_of` (OwnMapWindow), in the sign window's place.
func open_treasure_map(bag_of, i: int) -> void:
	if sign_window != null:
		sign_window.close()
	sign_window = OwnMapWindow.new(game, bag_of, i)
	sign_window.closed.connect(func() -> void: sign_window = null)
	add_child(sign_window)


## Play begins on a server the player joined (entered_world): its card is asked for when it has something new to say to
## them (ServerCard.news), after the controls card (EntryCards), else the server's message of the day goes to the chat,
## a line that fades. Once a game. The host is not told their own words; a game that joined again by itself, its
## connection lost, hears only what is new.
func greet() -> void:
	var link = game.link
	if _greeted or link.join_url == "" or not link.welcomed() or link.mine() != null or game.bot != null:
		return
	_greeted = true
	var now := _server_says()
	if true in ServerCard.news(ServerList.seen(link.join_url, now), now):
		cards.ask("server_rules", EntryCards.SERVER, _server_card, _server_card_read)
		return
	ServerList.set_seen(link.join_url, now)
	if link.motd != "" and not link.returned:
		chat.hear(0, "[server_name]", Motd.one_line(link.motd))


## The host changed how players fight while the player is here (Team.fights_changed): a line of the chat.
func _on_fights_changed(pvp: String) -> void:
	chat.hear(0, "[server_name]", Lang.line("[server_rules_changed]", [ServerWords.heading(pvp)]))


## The host changed what a death takes while the player is here (ServerLink.loss_changed): a line of the chat too.
func _on_loss_changed(loss: String) -> void:
	chat.hear(0, "[server_name]", Lang.line("[server_loss_changed]", [ServerWords.LOSSES[loss]]))


## On a computer: once a second, whether the hosted server has a new address from the internet (ServerLink.tunnel_news). The
## friends' games cannot learn it by themselves, so the host is told.
func _watch_tunnel() -> void:
	if not OS.has_feature("pc"):
		return
	var clock := Timer.new()
	clock.timeout.connect(func() -> void:
		var news: String = game.link.tunnel_news()
		if news != "":
			toast("[tunnel_link_ready]" if news == "first" else "[tunnel_link_new]"))
	add_child(clock)
	clock.start(1.0)


## Opens the whole card of the server the player is on for one who asks for it: the tab «Команда».
func open_server_card() -> void:
	_server_card_whole = true
	close_windows()
	cards.ask("server_rules", EntryCards.SERVER, _server_card, _server_card_read, true)
	# Seen with this very press (NewsMarks.watch): nothing leads to its button any more.
	paint_news.call_deferred()


## The sheet of the thanks said while the player was away (Thanks.waiting), as its turn comes.
func ask_thanks() -> void:
	cards.ask("thanks", EntryCards.THANKS, func() -> Control:
		var card := ThanksCard.new()
		card.rows = game.thanks.rows()
		card.total = game.thanks.total
		return card, game.thanks.close)


## What the card of the server says as things stand (ServerCard.stamp).
func _server_says() -> String:
	return ServerCard.stamp(game.link.server_title(), game.rules.pvp, game.rules.newcomer_minutes, game.link.motd,
		game.rules.peace_radius, game.rules.death_loss)


## The card of the server the player is on, made as its turn comes: with what is new to them alone, or whole the first
## time and when they asked for it.
func _server_card() -> Control:
	var link = game.link
	_server_card_said = _server_says()
	var seen := ServerList.seen(link.join_url, _server_card_said)
	var news := ServerCard.news(seen, _server_card_said)
	var card := ServerCard.new(self)
	card.title = link.server_title()
	if card.title == "":
		card.title = Lang.t("[server_name]")
	card.motd = link.motd
	card.pvp = game.rules.pvp
	card.newcomer = game.rules.newcomer_minutes
	card.circle = game.rules.peace_radius
	card.loss = game.rules.death_loss
	card.mine = game.team.protected > 0
	card.rules = _server_card_whole or news[0] or not news[1]
	card.fresh = news[1] and seen != ""
	return card


## The player closed the server's card: it comes by itself again only when it would say something else, and the first
## time a toast says where it is.
func _server_card_read() -> void:
	_server_card_whole = false
	var url: String = game.link.join_url
	if url == "":
		return
	if ServerList.seen(url, _server_card_said) == "":
		toast("[server_rules_again]")
	ServerList.set_seen(url, _server_card_said)


## Opens the music window of instrument `item` in the hand (decision 210): its keys and
## melodies go to the server (Protocol.PLAY_*, MELODY_*), what is heard is Main.instruments'.
func open_music(item: String) -> void:
	if music_window != null:
		# Out of the tree at once: the old strip is neither drawn nor tapped this frame.
		var old: Control = music_window
		remove_child(old)
		old.queue_free()
	_music_item = item
	var mine: Array = game.instruments.mine
	var it := Items.get_item(item)
	music_window = MusicWindow.new(it.get("instrument", {}).get("kind", "pipe"), mine.duplicate(true), ItemIcons.of_instruments())
	music_window.heading = Items.title(item)
	music_window.lowest = int(it.get("instrument", {}).get("lowest", music_window.lowest))
	music_window.highest = int(it.get("instrument", {}).get("highest", music_window.highest))
	music_window.dock = bottom_bar_rect
	music_window.heard = _music_heard
	music_window.key_down.connect(_music_key.bind(true))
	music_window.key_up.connect(_music_key.bind(false))
	music_window.try_down.connect(_music_try.bind(true))
	music_window.try_up.connect(_music_try.bind(false))
	music_window.play.connect(func(slot: int, from: int) -> void: game.net.request(Protocol.PLAY_MELODY, [slot, from]))
	music_window.stop.connect(_music_stop)
	music_window.hush.connect(func() -> void: game.instruments.stopped(game.instruments.LISTEN))
	music_window.save.connect(func(slot: int, m: Dictionary) -> void: game.net.request(Protocol.MELODY_SAVE, [slot, m]))
	music_window.remove.connect(func(slot: int) -> void: game.net.request(Protocol.MELODY_DELETE, [slot]))
	music_window.listen.connect(_music_listen)
	# Bound to this window: one replaced by a newer (Играть tapped again) leaves only after the
	# newer is kept, and must not forget it (two strips of keys stood one over the other).
	music_window.tree_exited.connect(_music_closed.bind(music_window))
	if not game.instruments.mine_changed.is_connected(_music_kept):
		game.instruments.mine_changed.connect(_music_kept)
	add_child(music_window)


## The server's melodies of the player came: the window tells a save it kept (green «Сохранить»).
func _music_kept() -> void:
	if music_window != null:
		music_window.kept(game.instruments.mine)


## A live key held (`on`) or let go: heard here at once, the server tells the others (Music.note).
func _music_key(semi: int, on: bool) -> void:
	var me: int = game.link.my_id(0)
	if on:
		game.instruments.hold(me, _music_item, semi)
		game.instruments.pose_live(_music_item)
	else:
		game.instruments.release(me, semi)
	game.net.request(Protocol.PLAY_NOTE, [semi, on])


## A cell of the editor's grid held or let go: heard only here.
func _music_try(semi: int, on: bool) -> void:
	if on:
		game.instruments.hold(game.instruments.LISTEN, _music_item, semi)
	else:
		game.instruments.release(game.instruments.LISTEN, semi)


func _music_stop() -> void:
	game.instruments.stopped(game.instruments.LISTEN)
	game.net.request(Protocol.PLAY_STOP, [])


func _music_listen(m: Dictionary, from: int) -> void:
	var part := "main"
	if music_window != null and m.tracks.has(music_window.instrument) and not m.tracks[music_window.instrument].is_empty():
		part = music_window.instrument
	game.instruments.listen(m, from, _music_item, part)


func _music_closed(w: Control) -> void:
	if w != music_window:
		return
	music_window = null
	game.instruments.stopped(game.instruments.LISTEN)
	game.instruments.release_all(game.link.my_id(0))
	game.instruments.release_all(game.instruments.LISTEN)


## What the music window shows playing: [the melody's name (or "" none), the step it is
## at, whose it is (MusicWindow.LISTENED, MINE, JOINED: another's played along with, NONE)].
func _music_heard() -> Array:
	var ins = game.instruments
	var kinds := [MusicWindow.LISTENED, MusicWindow.MINE]
	var ids := [ins.LISTEN, game.link.my_id(0)]
	# Playing along with another's melody tells first: the keys wait for its end.
	if int(ins.show_of(ids[1]).get("lead", 0)) != 0:
		kinds.reverse()
		ids.reverse()
	for i in ids.size():
		var show: Dictionary = ins.show_of(ids[i])
		if show.is_empty():
			continue
		var m: Dictionary = show.melody
		var title: String = m.title if m.title != "" else "[melody_untitled]"
		var kind: int = kinds[i]
		if kind == MusicWindow.MINE and int(show.get("lead", 0)) != 0:
			kind = MusicWindow.JOINED
		return [title, ins.step_of(ids[i]), kind]
	return ["", -1, MusicWindow.NONE]


## Opens the wheel of gestures, or closes it when open.
func toggle_gestures() -> void:
	if gesture_wheel != null:
		gesture_wheel.close()
		return
	gesture_wheel = GestureWheel.new(game)
	gesture_wheel.chosen.connect(_wheel_gesture)
	gesture_wheel.closed.connect(func() -> void:
		gesture_wheel = null
		_gesture_button.modulate = Color.WHITE)
	add_child(gesture_wheel)
	_gesture_button.modulate = UiStyle.ACCENT


## The player makes gesture `name` (Gestures.LIST): their figure at once, the others
## through the server (Protocol.GESTURE). «Указать» chosen in the wheel in a team makes the next
## tap on the world a call «Сюда» there (Controls.pointing).
func make_gesture(name: String) -> void:
	if name != game.player.gesture and not game.player.asleep:
		game.sound.gesture(name, game.player.position, game.controls.held())
	game.player.set_gesture(name)
	game.net.request(Protocol.GESTURE, [name])


## Gesture `name` chosen in the wheel (make_gesture); «Указать» in a team waits for a tap on the
## world to call the team there.
func _wheel_gesture(name: String) -> void:
	make_gesture(name)
	if name == "point" and game.team.has_team():
		game.controls.pointing = true
		toast("[tap_where_to_call_the_team]")


## Opens or closes the bag over the running game.
func toggle_bag() -> void:
	bag.toggle()


## The bag opened or closed: the button lit while it is open, the bag fitted to the screen
## and the hints of the keys shown or hidden.
func _on_bag_shown() -> void:
	_bag_button.modulate = UiStyle.ACCENT if bag.visible else Color.WHITE
	Dot.opened(_bag_button, bag.visible)
	# Only the bag and the hints of the keys change (2026-11-14 audit WA-063: the whole HUD
	# was laid out).
	if bag.visible:
		bag.fit()
		close_cards()
	else:
		paint_news()
	_place_keys()
	_place_toasts()


## The red dot on the button of «Книга знаний»: an article of the book is open and not read yet
## (BookMarks.new_articles). What else is new in the book, a thing, a recipe or an animal met, has its dots in the
## book itself: here they would be lit nearly always. Counted as the knowledge comes, as an event is lived through
## (_on_lived), and as the book closes.
func mark_book() -> void:
	var knows = game.workshop.knowledge
	_book_events = knows.events.size()
	Kit.dot(book_button, not BookMarks.new(game).new_articles(knows).is_empty())


func _on_card_part(id: String, n: int) -> void:
	when_seen(_tell_card_part.bind(id, n))


## A deed brought a part of collectible card `id` ("" one that fits any card): told when it is the card's first of the
## day or the last one the card needed, with a quiet sound for a card never met before and for one that can be put together.
func _tell_card_part(id: String, n: int) -> void:
	if id == "":
		card_note("", 0)
		return
	var album: Album = game.character.album
	var parts := album.parts(id)
	var day: int = game.clock.day
	var ready := parts >= Cards.PARTS and parts - n < Cards.PARTS
	if _cards_told.get(id, -1) == day and not ready:
		return
	_cards_told[id] = day
	card_note(id, parts)
	if ready or album.best(id) < 0 and parts == n:
		game.sound.play("discovery", Vector3.INF, 0.5, 1.2, "UI")


## The workshop's copy changed (at every thing taken or made): the dot is counted anew only for an event more. The line
## over the hotbar tells of the article needed at one (BookHint), which is new in the book again.
func _on_lived() -> void:
	var knows = game.workshop.knowledge
	var needed: bool = game.workshop.get("knowledge_in") and book_hint.lived(knows.events)
	if needed or knows.events.size() != _book_events:
		mark_book()


func toggle_stats() -> void:
	perf.visible = not perf.visible
	if stats_window != null:
		stats_window.back()
	stats_button.modulate = UiStyle.ACCENT if perf.visible else Color.WHITE
	if perf.visible:
		perf.refresh()
	_place_top()


## «Статистика игры» over the running game: a tap on the statistics (PerfPanel.opened).
func open_stats() -> void:
	if stats_window != null:
		return
	close_cards()
	stats_window = load(STATS_WINDOW).new(game)
	stats_window.closed.connect(func() -> void: stats_window = null)
	add_child(stats_window)


## «Как я играю» (PlayWindow) in place of the bag's window, whose tab «Персонаж» asked for it and comes back after it.
func open_play() -> void:
	if stats_window != null:
		return
	if bag.visible:
		bag.toggle()
	var w: Control = load(PLAY_WINDOW).new(game.play_log)
	stats_window = w
	w.closed.connect(func() -> void:
		if stats_window == w:
			stats_window = null
			game.hud.open_person())
	add_child(w)


## Whether the settings are open (any page, «Графика» too).
func settings_open() -> bool:
	return settings_window != null and settings_window.visible


## Whether a system window is open over the world (SYSTEM_MENU, or the main menu), so the
## world behind is blurred and darkened; not while the settings show «Графика» (a change
## there is looked at in the world).
func system_menu_open() -> bool:
	var menu = game.get("menu")
	var nodes := get_tree().get_nodes_in_group(SYSTEM_MENU)
	for n: Node in nodes:
		if n.has_method("shows_world") and n.shows_world():
			return false
	if menu != null and menu.is_open:
		return true
	for n: Node in nodes:
		if n is CanvasItem and n.is_visible_in_tree() and not (n.has_method("leaving") and n.leaving()):
			return true
	return false


## Whether a system window covers the world and its blur is whole, so the world's picture is not looked at: then over
## a paused game the 3D view need not be drawn (Main._still_behind_menu). Not on «Графика» (system_menu_open), nor
## while the blur grows or fades.
func world_covered() -> bool:
	var view = game.get("view")
	return _menu_seen and view != null and view.menu_blur >= 1.0


## Whether that is so behind a collectible card on the whole screen: there the 3D view is not drawn over a world that goes
## on either (a server's), the card alone being dear enough for a phone. The world itself, its sounds and what the server
## sends go on; the card on its way off, it is drawn again.
func card_covers() -> bool:
	return card_window != null and is_instance_valid(card_window) and not card_window.leaving() and world_covered()


func _process(delta: float) -> void:
	var view = game.get("view") if game != null else null
	if view == null:
		return
	# A part a frame as the game begins, the first of them still behind the loading screen: made whole at the book's
	# first opening, they stopped a phone's browser for a second or two.
	if _book_waits and game.ready_to_play:
		_book_waits = NearestSteps.prepare_part()
	# The pause stops Main's frame, which follows the visible part of the screen (a phone's
	# keyboard coming up or going, browser toolbars): a window opened over the pause follows
	# it from here.
	if get_tree().paused:
		view.poll_safe_rect(delta)
	# Not under the main menu's painted landscape: nothing of the world shows there.
	var menu = game.get("menu")
	# With nothing blurred, the windows are looked for only every MENU_LOOK_EVERY seconds:
	# an idle frame keeps its budget, and a blur starting that late is not seen.
	_menu_look_left -= delta
	if view.menu_blur > 0.0 or _menu_look_left <= 0.0:
		_menu_look_left = MENU_LOOK_EVERY
		# Or held on by «Эффекты и явления» (CameraRig.held).
		_menu_seen = (system_menu_open() and not (menu != null and menu.hides_world())) or view.held.has("menu_blur")
		if _stall > 0 and cards.free_now() and not cards.busy():
			if game.settings.asks_freezes():
				_show_stall_card()
			else:
				_stall = 0
	if view.menu_blur == 0.0 and not _menu_seen:
		return
	# The shades over the world (the pause's, a window's) follow it.
	Shade.world_blur = view.ease_menu_blur(_menu_seen, delta)
	_ahead()


## While the pause menu stands alone over a covered world (its blur whole, the world not drawn: world_covered), what
## its buttons open is made ahead, a step a frame: the settings' window (its script compiled: ~100 ms on a PC), then the
## sections of «Настройки» (SettingsMenu.build_ahead); a first tap then builds nothing (optimization row 18,
## UIAUDIO-4B). Once a session.
func _ahead() -> void:
	if _ahead_done or not pause_open() or not world_covered():
		return
	if settings_window == null:
		settings_menu()
	elif not settings_window.build_ahead():
		_ahead_done = true


## Whether the pause menu is open.
func pause_open() -> bool:
	return _shade.visible and game.menu != null and game.menu.is_open


## Whether any window but `but` stands over the world: the game's own (the bag, the map, a sign, the music, a trade, the
## wheel of gestures, a player's card, the chat being written) or the system's (the pause, the settings and what they
## open, the knowledge book).
func window_open(but: Control = null) -> bool:
	for c: Control in [bag, map_view, sign_window, music_window, trade_window, stats_window, gesture_wheel, person]:
		if c != null and is_instance_valid(c) and c != but and c.visible:
			return true
	return pause_open() or settings_open() or system_menu_open() or chat != null and chat.typing


func toggle_menu() -> void:
	if settings_window != null and settings_window.visible:
		settings_window.close()
		return
	var death = game.get("death_screen")
	if not _shade.visible and death != null and death.visible:
		# No pause over the death screen: it holds the game itself (DeathScreen).
		return
	var menu = game.menu_ready()
	if get_tree().paused and _shade.visible:
		menu.close()
		return
	_shade.visible = true
	# Over the hotbar and the touch buttons.
	_shade.move_to_front()
	close_cards()
	# A game on this device stops while the menu is open (a server's goes on). It is saved as the menu opens
	# (Main._watch_menu).
	get_tree().paused = true
	menu.open()
	_stats_on_menu(true)


## The main menu closed: the game stopped under it (toggle_menu) goes on, or the player comes into the world.
func menu_closed() -> void:
	_stats_on_menu(false)
	if _shade.visible:
		_shade.visible = false
		get_tree().paused = false
	else:
		entered_world()


## A window of the interface (the settings, a report, the character's code) opens in the place of the menu over the
## stopped game (`on`), the interface under it; closed, the menu is back.
func _menu_aside(on: bool) -> void:
	var menu = game.menu
	if menu != null and get_tree().paused and _shade.visible:
		_stats_on_menu(not on)
		menu.step_aside(on)


## The statistics go on being seen under the menu over the stopped game (the user's ask, 2026-12-22): the interface is
## hidden there, so their panel stands in the menu meanwhile, under its buttons, at its own place on the screen.
func _stats_on_menu(on: bool) -> void:
	var to: Node = game.menu if on else self
	if perf.get_parent() == to:
		return
	if on:
		_stats_at = perf.get_index()
	perf.reparent(to, false)
	to.move_child(perf, 0 if on else _stats_at)


## Whether `event` is the statistics' key, which the menu over the stopped game lets through.
func stats_key(event: InputEventKey) -> bool:
	return Keys.action_of(event.physical_keycode) == "stats"


## Into the photo mode (from its button by the camera cross, or its key): the pause and the windows close and
## the HUD hides behind it (PhotoMode). Not over the death screen or asleep.
func open_photo() -> void:
	var death = game.get("death_screen")
	var menu = game.get("menu")
	if (death != null and death.visible) or (menu != null and menu.is_open and not pause_open()) or game.character.is_dead() \
			or game.character.asleep() or not game.ready_to_play:
		return
	close_windows()
	if photo == null:
		photo = PhotoMode.new(game)
		get_parent().add_child(photo)
	photo.enter()


## Over the wall or the floor `cell` (the way `way` it looks, Drawings.WAYS) to draw on it with ink `ink` (SketchDesk). Not
## over the death screen or asleep.
func open_sketch(cell: Vector3i, way: int, ink: int) -> void:
	if photo_on() or sketch_on() or game.character.is_dead() or game.character.asleep() or not game.ready_to_play:
		return
	close_windows()
	if sketch == null:
		sketch = SketchDesk.new(game)
		get_parent().add_child(sketch)
	sketch.enter(cell, way, ink)


## Whether the player draws on a wall: they stand still meanwhile and are not shown.
func sketch_on() -> bool:
	return sketch != null and sketch.on


## Whether the photo mode is on: the player stands still meanwhile.
func photo_on() -> bool:
	return photo != null and photo.on


## The player enters the world (the main menu closed): one who never ran the game is shown the controls, once; a server
## joined greets them.
func entered_world() -> void:
	if game.bot == null and game.settings.value("controls_due"):
		cards.ask("controls", EntryCards.CONTROLS, ControlsCard.new.bind(self), _controls_read)
	greet()


## Opens the controls card (ControlsCard) for the player who asked for it: «Настройки → Управление», its key.
func open_controls() -> void:
	close_windows()
	cards.ask("controls", EntryCards.CONTROLS, ControlsCard.new.bind(self), _controls_read, true)


## The controls card was read: it does not open by itself any more, and the first time a toast says where it is.
func _controls_read() -> void:
	if not game.settings.value("controls_due"):
		return
	game.settings.keep("controls_due", false)
	var key := Keys.names("help")
	toast(Lang.line("[controls_card_again_key]", [key]) if not touch and key != "" else "[controls_card_again]")


## The key of the controls (H): puts the list of keys in the corner away while it shows, else opens the card.
func toggle_help() -> void:
	if game.controls.show_help and not touch:
		game.settings.set_value("show_help", false)
	else:
		open_controls()


## A tap on boundary post `e`: one's own turns painting the land on or off (taps on the
## ground then paint squares), another's says whose it is.
func tap_post(e: Dictionary) -> void:
	var land = game.land
	if not land.tap_post(e):
		var claim: Dictionary = land.copy.claim_at(e.cell)
		toast(Lang.line("[boundary_post]", [claim.get("name", "")]) if not claim.is_empty() \
			else "[a_boundary_post_with_no]")
		return


## Painting the land turned on or off (a tap on the post or its square, a post set down).
func _on_painting_toggled(on: bool) -> void:
	if on:
		toast("[marking_tap_the_ground_next]")
	else:
		var rules = game.rules
		var longer: bool = rules.territory_home_days * LandPage.DAY > rules.territory_abandon_hours
		toast("[marking_finished_no_home]" if game.land.home == 0 and longer else "[marking_finished]")


## While painting, how many squares are held and may be held, over the minimap.
func _show_land() -> void:
	var land = game.land
	minimap.set_note("%d/%d" % [land.used, land.budget] if land.painting else "", land.color(land.here()) if not land.here().is_empty() \
		else UiStyle.LAND_COLORS[land.my_color()])
	minimap.redraw()


## The player walked into a claim (or out of all): whose land it is.
func _on_land_entered(claim: Dictionary, own: bool) -> void:
	# The tab «Земля» came or went with what is new on it.
	paint_news()
	if claim.is_empty():
		return
	elif own:
		toast("[your_own_territory]")
	else:
		var may: Array = game.land.may_here(claim)
		var rights: String = Lang.f("[allowed]", [", ".join(may.map(Lang.t))]) if not may.is_empty() else Lang.t("[nothing_allowed]")
		toast(Lang.line("[territory_abandoned]" if int(claim.get("weak", 0)) > 0 else "[territory]",
			[claim.get("name", ""), rights]))


## The player set their bed down and the land they stand on has become their home: how long it is guarded now.
func _on_settled(claim: Dictionary) -> void:
	toast(Lang.line("[home_is_here_now]", [LandPage.time_words(game.land.hours_of(claim))]))


## The player walked into the peaceful circle round the start (`inside`) or out of it: what holds there, and how
## long a newcomer or one just back to life is still safe outside. On a server with no fights only the land in it
## is told of.
func _on_peace_crossed(inside: bool) -> void:
	var team = game.team
	if team.pvp == "off":
		if inside:
			toast("[peace_circle_in_calm]")
	elif inside:
		toast("[peace_circle_in]")
	elif team.protected > 0:
		toast(Lang.line("[peace_circle_out_newcomer]", [team.protected]))
	elif team.shield > 0:
		toast(Lang.line("[peace_circle_out_shield]", [team.shield]))
	else:
		toast("[peace_circle_out]")


## The protection after coming back to life began (`on`) or is over: run out, or given up by the player's own blow,
## shot or theft (Fights.drop_shield). Dying again ends it too, with nothing to tell.
func _on_shield_changed(on: bool) -> void:
	if on:
		toast(Lang.line("[nobody_hits_you_for]", [game.team.shield]))
	elif not game.character.is_dead():
		toast("[protection_after_death_over]")


## Opens the inventory window on the tab «Земля» with the land of boundary post `e`, wherever the player stands (its card,
## ThingMenu).
func open_land(e: Dictionary) -> void:
	var land = game.land
	if not bag.visible:
		toggle_bag()
	bag.show_land(land.copy.claim_at(e.cell).get("id", 0))


## The bag over the chests near, as its button «Разложить по сундукам» does (InventoryWindow.spread_out), from a chest's card;
## and whether anything of it would go.
func spread_bag() -> void:
	bag.spread_out()


func may_spread() -> bool:
	return bag.any_to_spread()


## Opens the inventory window on the tab «Команда» (on a server).
func open_team() -> void:
	close_cards()
	if not bag.visible:
		toggle_bag()
	bag.show_tab("team")


## Closes the cards a tap in the world opened (a person's, an animal's, a thing's, a mark's): a window opens over them, or
## something else was tapped. A thing still pressed opens none either (ThingPress).
func close_cards() -> void:
	var c = game.controls
	c.press.drop()
	if person != null:
		person.close()
		animal.close()
		thing.close()
		way_card.close()
		beast.close()
		build_menu.close()
		cell_menu.close()
		link_card.close()


## Closes every window over the game: the bag, the knowledge book, the pause menu, the settings and the main
## menu, the sign, the wheel of gestures, the chat and the cards opened by a tap.
func close_windows() -> void:
	# The menu first: the settings, closing over the stopped game, would bring it back.
	var menu = game.get("menu")
	if menu != null and menu.is_open:
		menu.close()
	get_tree().paused = false
	_shade.visible = false
	if settings_window != null and settings_window.play_window != null:
		settings_window.play_window.back()
	if settings_window != null and settings_window.visible:
		settings_window.close()
	if card_window != null:
		card_window.close(true)
	if book_open():
		book_window.close()
	if bag.visible:
		bag.toggle()
	if sign_window != null:
		sign_window.close()
	if gesture_wheel != null:
		gesture_wheel.close()
	if stats_window != null:
		# Let go of first: «Как я играю» brings the bag back only when the player closes it (open_play).
		var stats := stats_window
		stats_window = null
		stats.back()
	close_cards()
	if chat != null:
		chat.close()
	if cards != null:
		cards.put_away()


## Opens the settings or the playtest page in place of the pause menu.
func open_settings(page: String) -> void:
	_menu_aside(true)
	settings_menu().move_to_front()
	raise_system(settings_window)
	settings_window.open(page)


## Whether «Книга знаний» is shown now.
func book_open() -> bool:
	return book_window != null and is_instance_valid(book_window) and book_window.visible


## Opens «Книга знаний» over the bag on the card of `what` (KnowledgeBook.open_card) `id`: the name of what is chosen in
## the bag, on the figure or on the craft tab (ThingLink), a thing of the bag tapped twice, an article the hint tells of.
func open_book_at(what: String, id: String) -> Control:
	return _show_book([what, id])


## Opens «Книга знаний» over the bag with `typed` searched for in its first tab: the bag's search that found nothing.
func look_in_book(typed: String) -> Control:
	_show_book([])
	book_window.look_for(typed)
	return book_window


## Opens «Книга знаний» over the running game, and over the bag, which is there again once it closes: the button by the
## bag's and the key. On the article that came last when one is not read yet (the button's dot, mark_book), else on its
## first tab.
func open_book() -> Control:
	NewsMarks.see("hud/book")
	var fresh := BookMarks.new(game).new_articles(game.workshop.knowledge)
	return _show_book(["guide", fresh[0]] if not fresh.is_empty() else [])


## Shows collectible card `id` in grade `grade` on the whole screen, alive (CardViewer): from its page in the album, from
## a wall, from the bag. A system window, as the book: a world of this device alone stands still under it. `made`: how
## many of it were put together just now, which is shown first (CardMaking); `home` gives the rectangle of the canvas
## where it lies (Rect2() while it is not in sight): put away, it flies there.
func show_card(id: String, grade: int, made := 0, home := Callable()) -> Control:
	return _show_card(Cards.get_record(id), grade, made, home)


## The same for the thing `item` of a collection (Cards.OF): what it looks like as a card, `told` the line about this very one.
## `made` 1: it was got just now.
func show_specimen(item: String, grade: int, told := "", made := 0, home := Callable()) -> Control:
	return _show_card(Cards.of_item(item), grade, made, home, told)


## The same for the thing `item` of text `text` (a stack's, a case's: Specimens), looked at; whether it is one of a collection.
func show_find(item: String, text: String, home := Callable()) -> bool:
	var grade := Specimens.grade_of(item, text)
	if grade >= 0:
		show_specimen(item, grade, Specimens.line(item, text), 0, home)
	return grade >= 0


## Where the thing `item` lies in the bag, for its card to fly there: its slot of the hotbar where that is in sight, else the
## bag's button.
func place_in_bag(item: String) -> Rect2:
	var bag = game.character.inventory
	var i := Specimens.finest(bag.slots, item)
	var at := Kit.place_of(hotbar_slots[i]) if i >= 0 and i < hotbar_slots.size() else Rect2()
	return at if at.has_area() and hotbar.get_global_rect().encloses(at) else Kit.place_of(_bag_button)


func _show_card(card: Dictionary, grade: int, made: int, home: Callable, told := "") -> Control:
	if card_window != null and is_instance_valid(card_window):
		card_window.close(true)
	_let_go()
	if game.link.alone() and not get_tree().paused:
		_card_holds = true
		get_tree().paused = true
	card_window = load(CARD_VIEWER).new(card, grade, made, game, told)
	card_window.home = home
	card_window.add_to_group(SYSTEM_MENU)
	card_window.closed.connect(_card_closed)
	add_child(card_window)
	return card_window


## The fingers on the stick, the buttons and the world are let go of. What stands still under a card never hears of their
## lifts: the player would walk on by themselves after it.
func _let_go() -> void:
	for held: Control in [stick, action_button, _jump, dive_button, shield_button, dash_button]:
		held.let_go()
	game.controls.let_go()


## The same for the card that text `text` of a thing tells of (CardThings); whether it tells of one.
func show_card_of(text: String, home := Callable()) -> bool:
	var c := CardThings.read(text)
	if not c.is_empty():
		show_card(c[0], c[1], 0, home)
	return not c.is_empty()


func _card_closed() -> void:
	card_window = null
	if _card_holds:
		_card_holds = false
		get_tree().paused = false


## The book's key: opens it (open_book) and closes it when shown. Over the bag alone: not over another window of the
## game or the system's (the pause), the main menu, the death screen or the photo mode.
func toggle_book() -> void:
	if book_open():
		book_window.close()
		return
	var death = game.get("death_screen")
	if window_open(bag) or photo_on() or sketch_on() or (death != null and death.visible) or game.character.is_dead() \
			or not game.ready_to_play:
		return
	open_book()


## The bag's key over «Книга знаний» puts the bag in its place, open under it or not.
func _bag_for_book() -> void:
	book_window.close()
	if not bag.visible and not game.character.is_dead():
		toggle_bag()


## The book shown on the card of `start` ([] for none): the one kept from before (KnowledgeBook.reopen) while what
## it was built of holds, else a new one, kept hidden when it closes (optimization row 18, UIAUDIO-5A).
func _show_book(start: Array) -> Control:
	# A world of this device alone stands still meanwhile, as under the pause menu: nobody starves or is bitten over a
	# page, and a weak phone does not draw the world under the lists (Main._still_behind_menu). A server's goes on.
	if game.link.alone() and not get_tree().paused:
		_book_holds = true
		get_tree().paused = true
	# The bag is not drawn under it, the book's panels being see-through; it stays open and is there again after
	# (_book_closed). The book covers the screen, so nothing under it takes a tap.
	bag.modulate.a = 0.0
	close_cards()
	book_button.modulate = UiStyle.ACCENT
	var made := book_window != null and is_instance_valid(book_window)
	if not (made and book_window.reopen(start)):
		if made:
			book_window.queue_free()
		book_window = load(KNOWLEDGE_BOOK).new(game)
		book_window.kept = true
		book_window.start_card = start
		book_window.add_to_group(SYSTEM_MENU)
		book_window.closed.connect(_book_closed)
		add_child(book_window)
	Dot.opened(book_button, true)
	return book_window


func _book_closed() -> void:
	if _book_holds:
		_book_holds = false
		get_tree().paused = false
	bag.modulate.a = 1.0
	bag.book_closed()
	book_button.modulate = Color.WHITE
	Dot.opened(book_button, false)
	paint_news()
	mark_book()


## The «Тестирование» buttons come out or go: the easter egg of the main menu found them, or the
## server lets the player cheat or no more (Settings.testing_here); its window follows.
func show_testing() -> void:
	_test_button.visible = game.settings.testing_here()
	_place()
	if settings_window != null and settings_window.visible and settings_window.page == "test":
		if game.settings.testing_here():
			settings_window.refresh()
		else:
			settings_window.close()


## The flask button: the playtest page over the running game, without the pause.
func toggle_test() -> void:
	if settings_window != null and settings_window.visible and settings_window.page == "test":
		settings_window.close()
	else:
		open_settings("test")


func _build_menu() -> void:
	# Over the whole window, the camera cutout too; taps stop at it.
	# Only stops taps: the world under it is blurred and darkened (system_menu_open), and
	# one darkening is enough.
	_shade = Shade.new(Color(0, 0, 0, 0))
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.visible = false
	add_child(_shade)
	# A game window lifts itself when it opens or refits (KitWindow.fit, the music window's
	# dock): the pause and what it opens are lifted back over it (keep_system_on_top).
	child_order_changed.connect(_ask_system_on_top)


## The game stood still for `seconds` (PerfPanel.stalled): the pause offers its report until it is sent, and the player is
## told of it. By a card with the button the first time; once a card was closed or left alone (`freeze_quiet`), by a line;
## by a card again after a report sent (the user's pick 2026-12-23). A world still loading (its first frames too, behind
## the menu's landscape), a benchmark or a browser drawing without the graphics card stands still by itself: nothing is told.
## Nor is one who takes no part in the testing (Settings.asks_freezes).
func offer_report(seconds: int) -> void:
	var coming: bool = not game.ready_to_play or game.warmup != null or game.menu != null and game.menu.is_open and not pause_open()
	if coming or not game.settings.asks_freezes() or game.benchmark != null and game.benchmark.running or GlWatch.software():
		return
	froze = maxi(froze, seconds)
	if pause_open() and game.menu.page_now == "top" and game.menu.setup_screen == null:
		game.menu.fill_page("top")
	if game.settings.value("freeze_quiet"):
		toast(Lang.line("[froze_toast]", [seconds]))
	else:
		_stall = seconds


## The card of the freeze waiting (offer_report). The next one is told by a line, unless this one's report is sent.
func _show_stall_card() -> void:
	var card := AskCard.new("warning", Lang.f("[froze_card]", [_stall]), "[report_helps]")
	_stall = 0
	card.answers("[close]", "[send_report]")
	card.answered.connect(func(yes: bool) -> void:
		if yes:
			if not _shade.visible:
				toggle_menu()
			open_report())
	asks.offer("stall", card, STALL_CARD_TIME)
	game.settings.keep("freeze_quiet", true)


## The report of this run after a long freeze, over the pause; sent, its button is gone.
func open_report() -> void:
	_menu_aside(true)
	var window: Control = load(REPORT_WINDOW).new(load(RUN_REPORT).new(game, froze))
	window.backdrop = Color.TRANSPARENT
	window.add_to_group(SYSTEM_MENU)
	window.told.connect(func() -> void:
		froze = 0
		_stall = 0
		game.settings.keep("freeze_quiet", false))
	window.closed.connect(func() -> void:
		window.visible = false
		_menu_aside(false)
		_place_toasts())
	add_child(window)
	raise_system(window)
	# The line that led here (offer_report) is still there: beside the window, not over its title.
	_place_toasts()


## «Сохранить персонажа» of the one who plays in the place of the pause (`yes`: the answer to the card of CodeReminder); closed, the game goes on.
func open_code(yes := true) -> void:
	if not yes:
		return
	if not _shade.visible:
		toggle_menu()
	_menu_aside(true)
	var window: Control = load(SAVE_CHARACTER).new(load(OWN_CHARACTERS).all(game.link.own_keys())[0])
	window.backdrop = Color.TRANSPARENT
	window.add_to_group(SYSTEM_MENU)
	window.closed.connect(func() -> void:
		window.queue_free()
		toggle_menu())
	add_child(window)
	raise_system(window)


## System window `c` was opened now (the pause, the settings): it stands over the others shown
## (keep_system_on_top); one that only shows again (the settings once the gallery closes)
## keeps its place.
func raise_system(c: Control) -> void:
	_shown_count += 1
	_shown_at[c.get_instance_id()] = _shown_count
	_ask_system_on_top()


## A child of the HUD moved: the system windows are put back on top, once the move is over.
func _ask_system_on_top() -> void:
	if _on_top_asked:
		return
	_on_top_asked = true
	keep_system_on_top.call_deferred()


## Puts the pause's tap-stopping shade, then the shown system windows (the pause menu, the
## windows it opens: settings, gallery; the knowledge book) over every other window of the HUD
## (the bag, the music window, the map, the gestures, a sign): while the pause stands, nothing
## of the game is drawn over it or takes a tap.
func keep_system_on_top() -> void:
	_on_top_asked = false
	if not is_inside_tree():
		return
	var lift: Array[Control] = []
	var shown: Array[Control] = []
	var here := {}
	for c: Node in get_children():
		if c is Control and c.is_in_group(SYSTEM_MENU):
			here[c.get_instance_id()] = true
			# One shown again in place (the pause back from «Настройки»)
			# moved nothing, and stood under the shade lifted while it was hidden: it took no tap.
			if not c.visibility_changed.is_connected(_ask_system_on_top):
				c.visibility_changed.connect(_ask_system_on_top)
			if c.visible:
				shown.append(c)
				if not _shown_at.has(c.get_instance_id()):
					_shown_count += 1
					_shown_at[c.get_instance_id()] = _shown_count
	for id: int in _shown_at.keys():
		if not here.has(id):
			_shown_at.erase(id)
	# The one shown last on top: a window lifting itself as it refits (a resize back from the
	# background) does not climb over the pause opened after it (user 2026-12-15).
	shown.sort_custom(func(a: Control, b: Control) -> bool:
		return _shown_at[a.get_instance_id()] < _shown_at[b.get_instance_id()])
	Dot.opened(menu_button, not shown.is_empty())
	if _shade.visible:
		lift.append(_shade)
	lift.append_array(shown)
	if lift.is_empty():
		return
	var n := get_child_count()
	var on_top := true
	for i in lift.size():
		if lift[i].get_index() != n - lift.size() + i:
			on_top = false
			break
	if on_top:
		return
	# These moves ask once more; that look finds them on top.
	for c: Control in lift:
		move_child(c, -1)


## The settings and the playtest page, made the first time they are opened.
func settings_menu() -> Control:
	if settings_window == null:
		settings_window = load(SETTINGS_MENU).new(game)
		settings_window.closed.connect(func() -> void:
			paint_news()
			_menu_aside(false))
		add_child(settings_window)
	return settings_window


## The novelty marks' dots on the way to the marked parts (NewsMarks): the menu button and the
## pause's «Настройки» and «Сервер» (the window of the server made here); the button of «Книга знаний», lit while it is
## new itself; the bag's, for its switches, the figure's slots, the tab «Команда», which is there on a server alone, and
## «Земля», on one's own land.
func paint_news() -> void:
	if menu_button != null:
		NewsMarks.paint(_bag_button, "bag|figure|home" + ("|team" if game.link.welcomed() else "") \
			+ ("|land" if game.land.own(game.land.here()) else ""), "dot")
		NewsMarks.paint(menu_button, "settings" + ("|host/settings|running" if game.link.mine() != null else ""), "dot")
		NewsMarks.paint(book_button, "hud/book")
		NewsMarks.paint(book_button, "book", "dot")


## Whether a tap at `screen_pos` (screen pixels) is on or within SAFE_ZONE of the
## buttons and panels on the screen: such a tap that just misses one is not a tap on
## the world (no digging, no «Слишком далеко»). A sign's window and a card over the game
## (EntryCards) cover the whole screen: nothing under them is touched.
func covers(screen_pos: Vector2) -> bool:
	if sign_window != null or cards != null and cards.card != null:
		return true
	var room := SAFE_ZONE * scale.x
	for c: Control in top_row.get_children() + [perf, level_box, minimap, camera_box, camera_fold, photo_side, level_fold, hotbar, build_bar, farm_bar, _bag_meter, clock_panel, vitals, stick, stick_zone, action_button, _jump, dive_button, shield_button, dash_button]:
		if c != null and c.is_visible_in_tree() and c.get_global_rect().grow(room).has_point(screen_pos):
			return true
	if book_hint != null and book_hint.takes_tap() and book_hint.get_global_rect().grow(room).has_point(screen_pos):
		return true
	return quick != null and quick.covers(screen_pos, room) or hand_tools != null and hand_tools.covers(screen_pos, room) \
		or bag != null and (bag.wear.covers(screen_pos, room) or bag.outfits.covers(screen_pos, room)) \
		or outfits != null and outfits.covers(screen_pos, room)


## Whether the mouse pointer is over some control other than the hotbar (a window, a
## panel, a button), whose the wheel is: it turns the hotbar only over the world or the bar.
func wheel_taken() -> bool:
	var c := get_viewport().gui_get_hovered_control()
	return c != null and c != hotbar and not hotbar.is_ancestor_of(c)


## Screen rectangles of the controls, for the F3 debug line and the browser smoke test.
func debug_rects() -> Dictionary:
	var out := {}
	var items := {"stick": stick, "buttons": action_button, "jump": _jump, "hotbar": hotbar, "menu": menu_button,
		"test": _test_button, "bag": _bag_button}
	for k in items:
		var c: Control = items[k]
		out[k] = c.get_global_rect() if c.is_visible_in_tree() else Rect2()
	# The "next" arrow of the season row while the playtest page is open.
	out["season"] = settings_window.debug_rects().get("[season]", Rect2()) if settings_window != null and settings_window.visible else Rect2()
	return out


# --- Helpers -----------------------------------------------------------------------
