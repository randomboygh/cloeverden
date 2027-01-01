extends RefCounted
## What the client and the server say to each other (plan/architecture/server.md): the
## kinds of request the client makes of the rules and the shape of a message on the
## wire. A message is an Array, never an object, so the same bytes go through a loop in
## the game's own process (single player, LocalHost) and through a socket (a server
## far away): `[kind, seq, args]` for a request, `[seq, value]` for its reply. `seq`
## grows by one with each request of a player, so a request sent twice is answered
## twice the same way and done once (Requests). An event `[kind, args]` has no reply:
## the client's body each frame, the server's state for the client's copies (the
## player's own, the things placed, the clock, the animals). The bytes
## are var_to_bytes of the Array: Vector3i, Dictionary and String go through as they are.
## Over a socket (С3) each message is one binary WebSocket frame; the first request on
## it is HELLO, said in plain; from the server's answer on every message is sealed (Seal: a tag
## at its end), the first of them ENTER, and nothing else is read until the server has
## welcomed the player.

## The protocol's version: a client and a server of different versions do not play.
## 3: the client says PING when it has said nothing for a while (2026-11-27 audit NET-14).
## 4: who another player is (PERSON) apart from how they move (PEOPLE), the bag in YOU
## only when it changed (audit NET-12).
## 5: the server's clock (TIME) and a melody's start by it in MUSIC, so every client hears
## it at the same moment.
## 6: whether another player looks at the game (PRESENCE, the PERSON entry's presence).
## 7: every player in the world (ROSTER), and TEAM_INVITE reaches them however far.
## 8: a little of each player's doings in ROSTER and TEAM, since when a member is away (TEAM),
## the sacks of the teammates' deaths (MATES).
## 9: a call «Сюда» to the team (CALL_HERE, CALLED) and the markers shown to it (MARKS_SHARE,
## TEAM_MARKS).
## 10: the explored map passed to a teammate near (MAP_PIECE both ways).
## 11: trading between two players (TRADE_ASK, TRADE_ANSWER, TRADE_PUT, TRADE_READY, TRADE_CANCEL, TRADE).
## 12: a weapon drawn before the shot (DRAW, SHOOT; flag DRAWING in PEOPLE).
## 13: a crack's step and the build days of a chunk's cells in CRACKS.
## 14: duels by consent (DUEL_ASK, DUEL_ANSWER, DUEL_YIELD, DUEL, DUEL_OVER).
## 15: whether the player may cheat on the server (CHEATS_MAY), and CHEATS with only what changed.
## 16: a player is known by the key pair of their device (HELLO, ENTER, Seal), not by a key the server gave.
## 17: the far world is not told: things out of the chunks a client holds come as Placed.far_record (PROPS, PROP), and
## in full, with the lights, the cargo, the blueprint, the fires and the ice's holes there, with their chunk; animals
## once near.
## 18: the rare phenomena that run (PHENOMENA).
## 19: the things, the boats and the land of strangers come only with their chunk; the item in PROP_GONE, whose a vessel is
## in VESSEL.
## 20: who is not seen in the dark is not told of (Sight): a shape has no name and a number made up for the player told
## (PERSON's last field says whose it was once they are known), and music from the dark has a place of its own (MUSIC_AT).
## 21: what the player's game keeps its map of the world under (the welcome's `map`), and the chunks told whole (SEEN).
## 22: what a server tells of itself before the hello (ABOUT) and its message of the day (MOTD).
## 23: whose a tame animal is and how it is kept (TAME), and what is asked of it (TEND).
## 24: the bag spread over the chests near (BAG_SPREAD), and the ids BAG_ALL leaves in the bag.
## 25: the album of collectible cards (ALBUM, ALBUM_MAKE, ALBUM_WILD, ALBUM_TAKE, ALBUM_PUT, ALBUM_KIT).
## 26: the peaceful circle: the welcome's `start`, the protection after a death in FIGHT, flag SAFE in PEOPLE.
## 27: what is laid into a station lies raw in its slot till it is done (Inventory.works in PROP), and WORK_TURN.
## 30: how many claims the player holds and may hold, how long each is guarded and whose home it is (LAND).
## 31: a ball kicked (BALL), the sap in a cup hung on a trunk (PROP_WATER).
## 32: a player is known by the code of their character (ENTER, CharacterCode), so they may come in from another device.
## 33: the eclipse in the clock's snapshot (Clock.eclipse_at).
## 34: KNOWLEDGE has only the parts of what is known that changed.
## 35: the front of a downpour in the clock's snapshot (Clock.front_gone).
## 36: a player carried on another's back (CARRY_ASK, CARRY_ANSWER, CARRY_DOWN, CARRY; who carries them in PEOPLE).
## 37: what a closed room adds to its roof in the weather of EFFECTS (Character.felt).
## 38: riding (RIDE_OFF, RIDE, PACK; what a tame animal wears in TAME; whom others ride in PEOPLE).
## 39: the trust, the nature, the name and the parents of a tame animal in TAME, told of a wild one being tamed too; NAME_ANIMAL.
## 40: a shield held up (GUARD, BLOCKED; flag GUARDING in PEOPLE).
## 41: a dash (DASH), a pack's howl (HOWL), a beast run upon a spear (SPITTED).
## 42: a cart drawn by a tame animal, and how full it is, in TAME; whether one drives in RIDE.
## 43: a tame bird warns of a beast (WARNED), and what it has in its beak in TAME.
## 44: a thing set down, and a ghost one, is named by the first cell it fills (Placed.key_at), not by its north-west cell.
## 45: thanks for what another built (THANK, THANKS_READ, THANKS).
## 46: a pot of anything cooked over a fire (POT_COOK).
## 47: the names players give to mountains, lakes and islands (NAME_PLACE, UNNAME_PLACE, PLACE_NAMES, PLACE_HERE).
## 48: draughts and chess on a board (BOARD_BEGIN, BOARD_JOIN, BOARD_MOVE, BOARD_SAY, a thing's `parties`).
## 49: drawings in chalk on walls and floors (SKETCH, SKETCHED).
## 50: a picture of the photo mode put on a canvas (PHOTO_PRINT).
## 51: shutters on a window (`shutters` of a thing, PROP_OPEN and PROP_OPENED of a window).
## 52: a carved pole's beasts picked (CARVE).
## 53: zip lines (ZIP_TAP, ZIP_OFF, ZIP_TAKE, ZIP; `zip` of a post's record; flag ZIPPING in PEOPLE).
## 54: card games (CARD_BEGIN, CARD_JOIN, CARD_ACT, CARD_HAND, a party of cards among a thing's `parties`), bots at them (CARD_BOT). 55: a whale (WHALE).
## 56: music boxes (MUSIC_BOX_WIND, MUSIC_BOX_PUT, MUSIC_BOX_JOIN, a thing's `tunes`).
## 57: a quiver of its own for the arrows ("quiver" as the bag of BAG_PUT and the like, `shots` in the gear of a person).
## 58: outfits remembered and put on whole (OUTFIT_WEAR, OUTFIT_SAVE, OUTFIT_FORGET; `outfits` in the state of YOU).
## 59: a dog is told to drive the herd home ("drive" of TEND).
## 60: what waits at home (HOME_CHORES, STARVING).
## 61: a hedge trimmed (HEDGE_TRIM).
const VERSION := 61
## The environment variable a game started by the server (its bots) takes the server's
## password from, so it is never on a command line other users of the machine can read.
const PASSWORD_ENV := "CLOEVERDEN_PASSWORD"
## The port a server listens on when it is not told another (the address a player
## types without one goes there).
const PORT := 7777
## The close code of a server going over to another world (server_main.renew): the game
## joins it again by itself. The words with it when it is the same world, on a server started anew
## (server_main.leave_to_another).
const CLOSE_RENEW := 4010
const STARTS_AGAIN := "[the_server_starts_again]"
## The close codes of a connection the server heard nothing from for DEAD_AFTER seconds,
## and of one too slow to take what the server sends (its buffer full, audit NET-1): the
## game joins again by itself, as after a connection lost.
const CLOSE_SILENT := 4004
const CLOSE_SLOW := 4005
## The close code of a connection a message came over without the seal's right tag (Seal):
## changed or added on the way, or its sender has not the key they named. The game joins again.
const CLOSE_SEAL := 4006
## Seconds of silence after which either side takes a connection for dead (a phone gone
## off the network, a page hidden), and seconds a client says nothing before it says
## PING: the server sends its clock four times a second, so it is never this quiet.
const DEAD_AFTER := 20.0
const PING_EVERY := 5.0
## The file CI writes the build's version into (tools/build_info.py); "dev" without it.
const BUILD_INFO := "res://build_info.json"

## What a server tells of itself to a game that has not joined it, from «Присоединиться»: the one
## request answered instead of a HELLO, args []; the reply is ServerFacts.of's dictionary (a game takes the
## fields it knows, a later version may add some), and the one who asked closes. Its shape stays the same
## from version to version, since it is asked before the versions are compared. A server of before version 22
## closes with «hello first» instead.
const ABOUT := "about"
## The words a server closes with (CLOSE_REFUSED) when the first message is no hello.
const HELLO_FIRST := "hello first"

## The first request over a socket, said in plain: [VERSION, the version of the code a client
## and a server share (code_version), the player's name, the public half of their device's key
## (Seal.PUBLIC bytes), Seal.SALT random bytes]. The first two keep their places from
## version to version, so a game and a server of different ones tell each other so. The reply is
## {"ok": true, "secret": the connection's secret hidden in that public half}, and from it on both
## seal every message; or the refusal WHY_VERSION (below), after which the server closes.
const HELLO := "hello"
## The first request sealed, right after: [what shows that the player knows the server's password
## (Seal.proof), the hash that names the mods' files the game plays with (Content.playing), the
## looks a new character takes (Looks; one the server knows keeps its own), the keys servers gave
## this player before protocol 16 (OldKeys.hide), who they are: that they hold the code of their
## character (CharacterCode.show)]. The reply is the welcome: {"ok": true, "id",
## "name" (as the server took it), "title" (the server's name), "seed",
## "settings", "mods" (the bundles of the world, in order), "materials" (the ids in the
## order the cells are numbered), "spawn", "start" (the columns the peaceful circle and its kept land go round,
## Peace.spots; none in a world without one), "at" (where the character is), "map" (WorldStore.map_name: what
## the player's game keeps its map of this world under, on their device)}; or the
## refusal {"ok": false, "why": one of the reasons below}, after which the server closes.
const ENTER := "enter"
## Why a server refuses a player (HELLO, ENTER): the protocol or the shared code is another (the
## refusal also has the server's "build" (build_version), "merged" (build_merged) and
## "protocol" (VERSION), so the game tells who of the two is to update), the
## password is wrong, the server is full, the name is empty.
const WHY_VERSION := "version"
const WHY_PASSWORD := "password"
const WHY_FULL := "full"
const WHY_NAME := "name"
## The host blocked the player, or lets in only the names on the server's list.
const WHY_BANNED := "banned"
const WHY_LIST := "list"
## Another player in the world goes by that name, or it is one only the server goes by.
const WHY_TAKEN := "taken"
## Too many tries in a short while (a wrong password, new players): come back later.
const WHY_WAIT := "wait"
## The code the player holds was given up for another one: the character goes on by that.
const WHY_CHANGED := "changed"
## The code was entered on this device lately, and the server has not met its character: it may know them by their
## other device alone (a game of before protocol 32), and learns the code as they come in from it. Asked again without
## CharacterCode.show's `asks` they begin anew.
const WHY_NEW := "new"
## The game plays with other mods' files than the server (decision 189): the refusal also
## has "mods" (the server's bundles, in order), "content" (the hash that names its files,
## ModFiles.digest) and "size" (their bytes), and the server does not close: the game asks
## for the files it lacks (MOD_LIST, MOD_FILES) and asks to be let in again with them.
const WHY_MODS := "mods"

## The requests, each with its args. The rules they reach are in src/shared/game/; what
## each gives back is what that rule returns (Requests._do).
## Works at a cell tapped on a face with the hand in use: [cell, normal] (WorldActions.dig_at).
const DIG := "dig"
## Places the block held with the brush around a cell, below the cut: [center, normal, top] (place_at).
const PLACE := "place"
## The action button: works in front of the player below the cut: [top] (act_in_front).
const FRONT := "front"
## Begins to draw the weapon that shoots in the hand (a bow's string), or lets it down unshot: [on] (draw).
const DRAW := "draw"
## Raises the shield in either hand before the body, or lowers it: [on] (Guards.raise); whether it is as asked.
const GUARD := "guard"
## Dashes: [the way over the ground (Vector2)] (Dashes.dash); whether it did.
const DASH := "dash"
## Lets go the weapon drawn (DRAW) toward a point: [aim] (shoot), as strong, far and true as long as it was drawn.
const SHOOT := "shoot"
## Asks something of a tame animal: [its id, "stroke" | "stay" | "follow" | "take" (into the bag) |
## "search" (a dog, for the nearest beast) | "drive" (a dog, the herd home)] (ask).
const TEND := "tend"
## Names a tame animal of one's own or of the team's: [its id, the name as typed ("": another of those given)] (name_animal).
const NAME_ANIMAL := "name_animal"
## Gathers what was tapped: [target] (gather), the target as WorldActions reads it.
const GATHER := "gather"
## Takes the things lying near the feet: [mode, past_limit] or [mode, past_limit, ids not to take] (pick_up_near).
const PICKUP := "pickup"
## Takes a raft or a boat no one sits in back up into the bag: [vessel id] (take_vessel).
const VESSEL_TAKE := "vessel_take"
## Sits in the raft or boat tapped, a seat of it free: [vessel id] (board_vessel).
const VESSEL_BOARD := "vessel_board"
## Leaps off the raft or boat sat in, onto the shore near or into the water: [] (jump_off;
## the jump button afloat).
const VESSEL_JUMP := "vessel_jump"
## Launches a raft or a boat from the bag on the water near and sits in it: [item id]
## (launch_from_bag; the inventory's button).
const VESSEL_LAUNCH := "vessel_launch"
## Plants or sows the item held in front: [id] (plant).
const PLANT := "plant"
## Plants or sows at the cell tapped: [id, cell] (plant_at).
const PLANT_AT := "plant_at"
## Eats from a slot of the bag, or puts on a bandage: [slot] (Character.eat).
const EAT := "eat"
## Refills the empty light in a slot of the bag (an empty lantern) with lamp oil from the
## bag: [slot] (Character.refuel).
const REFUEL := "refuel"
## Opens the thing in a slot of the bag (a message bottle): [slot] (Treasure.open).
const OPEN := "open"
## Throws the bottle in a slot of the bag into the sea near, with the note and the thing put in it: [slot]
## (SeaPost.cast).
const SEA_CAST := "sea_cast"
## Lets go a sky lantern: [slot of the bag, -1 for the one in the hand in use] (SkyLanterns.let_go).
const SKY_LANTERN := "sky_lantern"
## Buries the chest in a slot of the bag under the player and gives them its map: [slot] (ActionsDig.bury, OwnTreasure).
const BURY := "bury"
## Writes the hint on the map of the player's own treasure in a slot of the bag: [slot, words] (OwnTreasure.write).
const MAP_WRITE := "map_write"
## Throws out of a slot of the bag: [slot, n] (Character.throw_away).
const THROW := "throw"
## Sets a thing down from the bag in front, below the cut: [id, slot, top, (the camera's
## turn 0..3: a station, a chest, furniture face it, Placed.faces_view)] (Placed.put_from_bag).
const PROP_PUT := "prop_put"
## Sets a light (a torch, a candle) down from the bag in front, below the cut: [id, top]
## (Placed.put_light_from_bag); or, from the build mode's «Свет» tab, where it is carried: [id,
## cell, top, (turn 0..3), (hang: Placed.HANG_NONE, 1..4 on the wall of that side, HANG_CEILING)]
## (Placed.put_light_at).
const LIGHT_PUT := "light_put"
## Takes a thing placed, or a light set down, back into the bag: [cell, (its item: two may share a cell)] (Placed.take_up).
const PROP_TAKE := "prop_take"
## The build mode sets a thing from the bag down at the cell tapped: [item id, cell, (the
## camera's turn 0..3, as for PROP_PUT), (true: the turn is the one kept for its kind,
## taken by any thing), (the side of the wall's face tapped, Placed.SIDES index, -1 for
## none: a door or a window goes in the plane of that wall, Placed.plane_turn)]
## (Placed.put_at; a door or a window cuts its opening into a wall).
const PROP_PUT_AT := "prop_put_at"
## The build mode moves a thing placed, or turns it where it stands: [its cell, the
## north-west cell it goes to, its turn 0..3] (Placed.move; what it holds goes with it).
## A door, a window or a hatch goes along its wall: [its cell, the wall's cell pressed,
## its turn (the server finds it again), the side of the face pressed (-1 for none)], its
## old place filled with the blocks it had cut (Placed.move_opening); [its cell, its cell,
## its turn + 2] turns it the other way round where it stands, and nothing else of three.
const PROP_MOVE := "prop_move"
## Puts out a campfire, or lights it again or feeds it one piece of fuel: [cell, on]
## (Placed.put_out, Placed.feed); [cell, true] refills an empty lantern set down
## (Placed.refuel_light).
const PROP_FIRE := "prop_fire"
## Opens a door or shuts it: [cell] (Placed.swing).
const PROP_OPEN := "prop_open"
## Rings a bell: [cell] (Placed.ring).
const PROP_RING := "prop_ring"
## Draughts and chess at a board set down (BoardGames), each by [the thing's cell, the board's place on it, …]: sits down
## and waits for a rival [game, minutes, side], takes the empty seat [], moves [the move's number, the move] and says
## [one of BoardGames.SAYS].
const BOARD_BEGIN := "board_begin"
const BOARD_JOIN := "board_join"
const BOARD_MOVE := "board_move"
const BOARD_SAY := "board_say"
## Card games at a table or round a pack (CardGames), each by [the thing's cell, the place on it, …]: sits down to a new party
## [game, rule, seconds a move, chips], takes a free seat [chips], does something [the party's change number, one of CardGames.ACTS, a
## card or -1 or what a bet is raised to, the card on the table it goes on or -1], and asks for one's own cards [] (the reply: [the hand's number, the cards]).
const CARD_BEGIN := "card_begin"
const CARD_JOIN := "card_join"
const CARD_ACT := "card_act"
const CARD_HAND := "card_hand"
## One more seat of the party at [cell, place] the server plays itself (CardBots), called by one who sits there and may cheat here
## (Requests.may_cheat): true when it sat down.
const CARD_BOT := "card_bot"
## A music box on a table (MusicBoxes), each by [the table's cell, the box's place on it, …]: winds it up or stops it [on],
## puts one of the player's melodies in [its number], plays along with it on the instrument in the hand [].
const MUSIC_BOX_WIND := "music_box_wind"
const MUSIC_BOX_PUT := "music_box_put"
const MUSIC_BOX_JOIN := "music_box_join"
## Thanks the player who set a thing down: [cell] (Thanks.say).
const THANK := "thank"
## The player was shown the thanks said to them: [the number of the last] (Thanks.read).
const THANKS_READ := "thanks_read"
## What waits for the player at home: [] (HomeChores.list; [] when they have none).
const HOME_CHORES := "home_chores"
## Names the mountain, lake or island the player is at (PlaceNames.name_it): [kind, its middle (Vector2i), name].
const NAME_PLACE := "name_place"
## Takes a name of the land off, the server's host's right (Requests.may_host): [kind, its middle] (PlaceNames.take_off).
const UNNAME_PLACE := "unname_place"
## Drinks from a rain catcher, or fills the empty vessel in hand there: [cell]
## (Placed.draw_water); draws from a well (Placed.draw_from_well).
const PROP_DRINK := "prop_drink"
## Taps a cell of a table: sets the thing for a table in the hand in use on it, lights or puts out the
## candle there, or takes the thing there back into the bag: [the table's cell, the cell tapped]
## (Placed.tap_top).
const TOP_TAP := "top_tap"
## Takes back what sticks in a straw target into the bag, or the sap out of a cup hung on a trunk: [cell]
## (Placed.pluck, Placed.take_sap).
const PROP_PLUCK := "prop_pluck"
## Writes on a sign: [cell, text] (lines joined by "\n", Placed.write).
const SIGN_WRITE := "sign_write"
## Turns a sign a quarter: [cell] (Placed.turn_sign).
const SIGN_TURN := "sign_turn"
## Pins the insect in the hand into a case on a wall: [cell] (Placed.tap_pin); on a trophy board hangs the trophy fish of the
## kind in the hand (Placed.tap_trophy). With a place of the case (0 on a board) after the cell what is there goes back into
## the bag instead: [cell, place] (Placed.take_off). An aquarium: the same with live fish (tap_tank).
const PIN_TAP := "pin_tap"
## Cuts ivy off a cell of its wall with the blade in the hand: [the ivy's cell, the cells along the wall and up from its root]
## (Ivy.cut).
const IVY_CUT := "ivy_cut"
## Draws with chalk, charcoal or ochre on a wall or a floor, or rubs out: [the way its faces look (Drawings.WAYS), their
## cells, the points of each as they shall be, Drawings.BYTES a face]; true when drawn (Drawings.draw).
const SKETCH := "sketch"
## Changes the hair and the face at a mirror hung on a wall: [the mirror's cell, the look asked for] (only the
## fields Looks.MIRROR are taken; a new hair colour spends one dye, Placed.at_mirror).
const MIRROR_LOOKS := "mirror_looks"
## Paints a canvas hung on a wall: [cell, picture text] (Picture, Placed.paint).
const PAINT := "paint"
## Puts a picture of the photo mode on a canvas in the bag: [slot, picture text] (PhotoPrint.put).
const PHOTO_PRINT := "photo_print"
## Carves a pole anew: [cell, its beasts] (Carvings, Placed.carve).
const CARVE := "carve"
## Trims a hedge with the shears in the hand: [its cell, the form (Hedges.FORMS; "" as it was), the height (an index of
## Hedges.HEIGHTS), whether all that is joined to it too] (Hedges.trim).
const HEDGE_TRIM := "hedge_trim"
## Books (backlog 2г item 27, Books): writes in the book in a slot of the bag: [slot, title, text, page's
## picture] (Books.write); sets the written book of a slot on a bookcase: [the bookcase's cell, slot]
## (Placed.shelve); takes a book off a bookcase into the bag: [cell, its place there] (Placed.unshelve).
const BOOK_WRITE := "book_write"
const BOOK_SHELVE := "book_shelve"
const BOOK_TAKE := "book_take"
## Guest books (backlog 2о item 2): makes a book on a bookcase a guest book or not: [cell, its place there, on]
## (Placed.guest_book); writes one's own part in a guest book there: [cell, place, text, the writers whose parts
## go] (Placed.sign_book).
const BOOK_GUEST := "book_guest"
const BOOK_SIGN := "book_sign"
const BOOK_COPY := "book_copy"
const BOOK_COPY_SHELF := "book_copy_shelf"
## Notes of one's own (backlog 2о item 4): writes the words of the note in a slot of the bag: [slot, words]
## (Notes.write: a blank one, or one the player wrote).
const NOTE_WRITE := "note_write"
## A board for notes (backlog 2о item 9): pins the written note in a slot of the bag on it: [the board's cell, slot]
## (Placed.pin_note); takes one off it into the bag: [cell, its place there] (Placed.unpin_note).
const NOTE_PIN := "note_pin"
const NOTE_UNPIN := "note_unpin"
## Music (Music, decision 210): writes melody [slot, melody] into the player's place
## `slot` (Melody.clean; past the last: a new one); deletes their melody [slot]; plays the
## melody of [slot, from step] on the instrument in the hand; joins the melody player [id]
## plays (within Music.JOIN_REACH); stops the player's melody: []; holds a live key of
## [semitone above C4, true] or lets it go [semitone, false] (Music.note: paced, at most
## Music.MOST_KEYS held).
const MELODY_SAVE := "melody_save"
const MELODY_DELETE := "melody_delete"
## Puts together all the cards of one grade that can be (a place in Cards.GRADES): [card, grade] (Album.make).
const ALBUM_MAKE := "album_make"
## A part that fits any card goes to this one: [card] (Album.use_wild).
const ALBUM_WILD := "album_wild"
## Takes a card of a grade out of the album into the bag, as a thing: [card, grade] (CardThings.take_out).
const ALBUM_TAKE := "album_take"
## Puts the card in a slot of the bag into the album: [slot] (CardThings.put_in).
const ALBUM_PUT := "album_put"
const PLAY_MELODY := "play_melody"
const PLAY_JOIN := "play_join"
const PLAY_STOP := "play_stop"
const PLAY_NOTE := "play_note"
## The server's clock: [] → its seconds (Time.get_ticks_msec / 1000), answered at once;
## a client times the answer to tell the server's moments on its own clock (ServerTime). Once it has timed some, it says
## its ping with the next: [seconds] (ServerTime.ping), for the server's window alone (ServerLoad), at most PING_MOST.
const TIME := "time"
const PING_MOST := 10.0
## Work in a group (Crews, decision 210): joins the work player [id] does now (felling,
## digging, building, a station's job) within Crews.REACH, or leaves it when helping it
## already.
const CREW_JOIN := "crew_join"
## Launches the kite in the hand in use, or reels it in: [] (Kites.toggle).
const KITE := "kite"
## Throws the rope with a grappling hook in the hand in use at a cliff: [the cell tapped] (Ropes.throw).
const ROPE_THROW := "rope_throw"
## Makes a gesture: [name] (Gestures.LIST; "" stops the one going, Gestures.make), or thinks over the way of a walk by
## itself (Gestures.THINK).
const GESTURE := "gesture"
## Why the player does not look at the game now, when that changed: [why, ago] (Presence:
## STATES, the seconds it has been so).
const PRESENCE := "presence"
## Whether a bed the player reaps is sown again with seeds of its crop (the setting
## «Пересевать при сборе», ActionsFarm.resow): [on]; true. Told at the start and when it changes.
const RESOW := "resow"
## Draws a shape of the blueprint with the block held, or takes the ghost off the box
## round it: [kind, from, to, height, thickness, erase, form, level] (Plans.draw; the form
## of the blocks, WorldData.forms: a cube, a slope or stairs and the side they rise toward,
## and Plans.BAND for a band one block thick; `level`, which may be left out: the uneven
## ground under the figure is levelled with it, Plans.earthwork), and after it, each of
## which may be left out from the end, [replace, only, door, tab]: the blocks in the box marked
## to be rebuilt of the one held (Plans.replace), what the eraser touches (Plans.ONLY_*), a
## room («cube») drawn gets the ghost of a door of the bag in its wall (Plans.room_door), and
## the palette tab whose things the eraser touches (Plans.TABS).
const PLAN := "plan"
## Takes the blueprint's ghost off every cell near the player: [] (Plans.clear).
const PLAN_CLEAR := "plan_clear"
## Turns the slopes and stairs of the ghost column at a cell a quarter (the build mode's
## tap on a ghost slope): [cell] (Plans.turn_form).
const PLAN_TURN := "plan_turn"
## Sets the ghost of a thing of the bag into the blueprint where it would be set down (the
## build mode with things set down by the blueprint, the user's picks of 2026-11-26): [item,
## cell, the view's turn 0..3, kept, the side of the face -1..3], as PROP_PUT_AT
## (Plans.put_thing).
const PLAN_THING := "plan_thing"
## Moves the ghost thing filling a cell: [cell, to, turn 0..3, face -1..3] (Plans.move_thing:
## to a north-west cell turned so, its own and a quarter more turned where it stands; a door,
## a window or a hatch by the wall's cell pressed and the side of its face, or its own cell
## and its turn + 2: the other way round).
const PLAN_THING_MOVE := "plan_thing_move"
## Takes the ghost thing filling a cell off the blueprint: [cell] (Plans.erase_thing).
const PLAN_THING_TAKE := "plan_thing_take"
## Undoes the player's last change of the blueprint (the build mode's ↶, Ctrl+Z): []
## (PlanHistory.undo: how many cells and things changed back, -1 none within reach).
const PLAN_UNDO := "plan_undo"
## Does the last change undone again (↷, Ctrl+Y): [] (PlanHistory.redo).
const PLAN_REDO := "plan_redo"
## Lays a copy of a building into the blueprint (the build mode's shape «copy», backlog 2з item 7): [the cell
## its lowest corner goes to, items, blocks, things, level, sunk] (Plans.pack after the cell; level: the ground
## under it levelled as under a room; sunk: its lowest level in place of the top ground cell), Plans.read_copy
## then Plans.paste: how many cells and things it laid.
const PLAN_COPY := "plan_copy"
## Lays a ready blueprint (decision 231, Blueprints) into the blueprint as a ghost: [the cell its lowest corner goes
## to, its id, quarter turns (0..3), mirrored, how many times its middle is laid (0..Blueprints.MOST_REPEATS),
## swapped parts (part → block item), with its furniture, the ground levelled]; the server builds it from its own
## record (Plans.lay_ready) and lays only one the player has opened: how many cells and things it laid.
const PLAN_BLUEPRINT := "plan_blueprint"
## The build mode's action button: builds one ghost cell of the blueprint near the player,
## whatever the hand holds: [] (Plans.build).
const BUILD := "build"
## The farming mode (FarmMode): draws the marks of a work (Plans.WORKS; to sow what
## the hand holds) on the ground of a line or a filled square, or takes the marks off
## its columns: [work, from, to, square, erase] (Plans.mark).
const FARM := "farm"
## The farming mode's action button: does the work of one mark near the player with
## the tools of the bag: [] (Plans.farm).
const FARM_WORK := "farm_work"
## Takes the farming marks off every cell near the player: [] (Plans.clear).
const FARM_CLEAR := "farm_clear"
## Destroys a campfire put out: [cell] (Placed.destroy).
const PROP_DESTROY := "prop_destroy"
## Starts a recipe some times at the workshop: [recipe id, n] or [recipe id, n, dye id]
## for what it makes dyed, or [recipe id, n, dye id or "", parts] to make the parts it
## lacks first (Workshop.PARTS_WITH: the player's switch «Делать вместе с заготовками») or
## only them (PARTS_ONLY: the craft tab's «>|»; Workshop.start).
const CRAFT := "craft"
## Gives what a recipe makes for nothing, while the rules allow it (playtest
## «Бесплатные предметы»): [recipe id] (Workshop.give_free).
const CRAFT_FREE := "craft_free"
## One of every thing into a bag made wider for them, while the rules allow it (playtest
## «Бесплатные предметы» turned on), or the bag back to its own slots: [on]
## (Workshop.give_all, take_back_all).
const GIVE_ALL := "give_all"
## Cancels a job of the queue: [i] (Workshop.cancel), or with [i, true] the whole row it is in
## (one cell «×N», Workshop.cancel_row).
const CRAFT_CANCEL := "craft_cancel"
## Cancels every job (Workshop.cancel_all).
const CRAFT_CANCEL_ALL := "craft_cancel_all"
## Pauses the queue or lets it go on: [on] (Workshop.paused).
const CRAFT_PAUSE := "craft_pause"
## Mends the tool in a slot of the bag: [slot] (Workshop.repair).
const REPAIR := "repair"
## Sharpens the tool in a slot of the bag with a whetstone of the bag, anywhere: [slot] (Whetstone.sharpen); what it grinds
## off goes in the text of the slot (Marks.GROUND). It has no version of its own: it came right after 30, and builds are
## told apart by code_version anyway.
const SHARPEN := "sharpen"
## Dyes a thing in a slot of the bag anew at a dye vat near, or washes it back to its
## own colours ("" for the dye): [slot, dye] (Workshop.redye).
const REDYE := "redye"
## Dyes a thing set down near a dye vat anew where it stands, or washes it ("" for the dye):
## [cell, dye] (Workshop.redye_placed).
const REDYE_THING := "redye_thing"
## Puts a stack into a slot of the bag or a chest: [from, i, to, j] (Inventory.put_into);
## a bag or chest is null for the player's bag, the cell of the chest, (an int) the slot of
## the player's bag a bag or chest with things lies in (Inventory.open), or (a String: the
## id's digits) the cargo of a raft or boat (ActionsBoat.cargo), or "quiver" for the quiver worn (Inventory.quiver); so for the requests below.
const BAG_PUT := "bag_put"
## Into a station that works by itself (StationLoads) this and the two below lay in, out of one they take back.
## Moves a stack from a bag or a chest into another: [from, i, to] (Inventory.move_slot).
const BAG_MOVE := "bag_move"
## Moves every stack from a slot on into another bag or chest: [from, to, first, favourites?] (Inventory.move_all_to;
## favourites: the item ids which stay, at most Inventory.FAVOURITES_MAX taken).
const BAG_ALL := "bag_all"
## Spreads the player's bag from a slot on over the ordinary chests near, each thing to its like, what has none to its
## kind or into the nearest with room; or into the one store named alone, only what lies there already: [first,
## favourites, whether the tools go too, store?] (Inventory.spread_to; favourites as for BAG_ALL); what went (item id ->
## how many) and the ids of which some found no room there.
const BAG_SPREAD := "bag_spread"
## Sorts a bag or a chest from a slot on: [where, by, first, favourites?] (Inventory.sort; favourites: the item
## ids whose stacks go first, at most Inventory.FAVOURITES_MAX taken).
const SORT := "sort"
## Makes another thing of what lies unfinished in a station's slot: [cell, i, recipe id] (StationLoads.turn).
const WORK_TURN := "work_turn"
## Cooks a pot of whatever there is over a fire: [cell, [item id of each handful, at most Dishes.MOST]] (PotCook.cook); true
## when it stands there.
const POT_COOK := "pot_cook"
## Destroys the stack in a slot of a bag or a chest, the bin: [where, i]
## (Inventory.take_slot); the stack taken.
const BAG_DESTROY := "bag_destroy"
## Puts on what lies in a slot of the bag: [slot] (Character.wear); true when it went on.
const WEAR := "wear"
## Takes off what is worn in a slot of the body: [slot name] (Character.take_off).
const TAKE_OFF := "take_off"
## Puts on one of the player's outfits out of the bag and the ordinary chests near: [its number] (Outfits.put_on); the ids of
## the things found nowhere, false when nothing changed.
const OUTFIT_WEAR := "outfit_wear"
## Remembers an outfit: [its number, name, picture, whether what is worn now becomes it] (Outfits.save), one past the last a new one.
const OUTFIT_SAVE := "outfit_save"
## Forgets one: [its number].
const OUTFIT_FORGET := "outfit_forget"
## Lies down to sleep or wakes: [on] (Character.sleep); true when done.
const SLEEP := "sleep"
## Lies down in a bed set down (a mat, a bedroll) to sleep in it: [cell] (Character.lie_in);
## true when asleep there.
const LIE_IN := "lie_in"
## Sits down on a seat set down (a stool: an item with `seat`): [cell] (Character.sit_on);
## true when sitting there.
const SIT_ON := "sit_on"
## Comes back to life at a point: [at] (Character.revive).
const REVIVE := "revive"
## Has the world made ready where the player is about to go (Character.going): [at],
## a respawn point (or where they fell, as REVIVE takes it) while dead, a place of the
## test page while the playtest switches are taken (Requests.may_cheat); true when taken.
const PREPARE := "prepare"
## Says a line in the chat: [text]; true when it was said (the server hands it to the
## players within the chat's reach, HEARD; a line that begins with "/" is a command,
## done for the server's hosts only, its answer coming back as HEARD from the server).
const CHAT := "chat"
## Teams (Teams, decision 50): invites the player numbered [id] (one alive in the world,
## however far: the list of the tab «Команда», ROSTER); accepts the invitation of [id]; turns down that of [id] (0:
## all); leaves the team []; the lead puts out member [id]; the lead names the team
## [name]; says a line to the team wherever its members are [text]; takes invitations only
## from one near (within Requests.TEAM_REACH) [on] or from anyone in the world (on false;
## Teams.near_only, told back in INVITES). Each true when done.
## Trading (Trades, queue 2ж item 7): asks the player numbered [id] standing within
## Trades.REACH to trade; answers the asking of [id] [id, yes]; offers [slot, count] of the bag
## (0 takes the slot back); agrees to the trade as it stands [on] (both agreeing swap the things);
## breaks the trade or the player's asking off []. Each true when done.
const TRADE_ASK := "trade_ask"
const TRADE_ANSWER := "trade_answer"
const TRADE_PUT := "trade_put"
const TRADE_READY := "trade_ready"
const TRADE_CANCEL := "trade_cancel"
## Duels (Duels, queue 2ж item 8): challenges the player numbered [id] standing within
## Duels.REACH; answers the challenge of [id] [id, yes]; gives the duel up, or takes the
## player's challenge back []. Each true when done.
const DUEL_ASK := "duel_ask"
const DUEL_ANSWER := "duel_answer"
const DUEL_YIELD := "duel_yield"
## A rival of level [level] (Duels.BOTS) called to a duel by one who may cheat here (src/server/duel_bots.gd,
## Requests.may_cheat): true when it came and the duel counts down.
const DUEL_BOT := "duel_bot"
## One player on another's back (Carries): takes the player numbered [id] up, at once in one's own team, else asks them;
## answers the asking of [id] [id, yes]; puts down the one carried or gets off the one who carries: [].
const CARRY_ASK := "carry_ask"
const CARRY_ANSWER := "carry_answer"
const CARRY_DOWN := "carry_down"
## A zip line (Zips): taps the post [its key]: ties the rope in the hand there, strings it from the post it is tied to, unties
## it, or rides the line; lets go of the rope one hangs on: []; takes the rope off the post [its key], into the bag.
const ZIP_TAP := "zip_tap"
const ZIP_OFF := "zip_off"
const ZIP_TAKE := "zip_take"
## The player gets off the animal they ride (Riding): []. They get on one by TEND or ANIMAL_ASK.
const RIDE_OFF := "ride_off"
const TEAM_INVITE := "team_invite"
const TEAM_ACCEPT := "team_accept"
const TEAM_DECLINE := "team_decline"
const TEAM_LEAVE := "team_leave"
const TEAM_KICK := "team_kick"
const TEAM_NAME := "team_name"
const TEAM_CHAT := "team_chat"
const TEAM_NEAR_ONLY := "team_near_only"
## Calls the player's team to a column, the map's long press or the gesture «Указать» (queue 2ж
## item 5): [column (Vector2i x, z)] (Teams.call_here; in a team, not within Teams.CALL_GAP of
## the last call).
const CALL_HERE := "call_here"
## The markers the player shows their team (the map's «Видна команде»): [[[x, z, colour,
## picture id, name]…]], the whole list each time (Teams.share).
const MARKS_SHARE := "marks_share"
## A piece of the player's explored map for a teammate standing near (backlog 2к item 7; MapShare):
## [teammate's id, piece (Vector2i: chunks / MapShare.PIECE; or Vector3i: a piece of the map of the caves, cells /
## CaveMap.PIECE_PX, its band, backlog 2к item 9 — an older game ignores those, an older server refuses them), bytes
## (the piece's pixels, zstd)]
## (Teams.pass_map: in one team, within Teams.MAP_REACH, its budget). The teammate is told it as an
## event of the same kind: [passer's id, piece, bytes].
const MAP_PIECE := "map_piece"
## Territory (Territory, decision 15): paints a square of land for a claim of the
## player's or their team's [square (Vector2i), on] or clears it (on false); true when done.
const LAND_PAINT := "land_paint"
## What others may do in the player's land [team mask, others mask] (Territory.ACTIONS
## bits); true when it changed.
const LAND_RIGHTS := "land_rights"
## The colour the player picks for their land [number, 0..Territory.COLORS - 1]; true
## when it changed.
const LAND_COLOR := "land_color"
## The player gives up their protection as a newcomer (Fights.give_up) []; true when
## they had it.
const FIGHT_BRAVE := "fight_brave"
## Shows the player what the animals near have in mind, or stops (the AI's debug,
## decision 184): [on]; true when it is on now. Only in a single game and for one who may
## cheat on the server (Requests.may_debug).
const AI_DEBUG := "ai_debug"
## The playtest page's switches that changed, from one who may cheat here (src/server/cheats.gd,
## Requests.may_cheat, CHEATS_MAY): [{speed, air, skill, heavy, endless, hunger, thirst, fatigue, cold,
## free_build, tool_wear, instant_craft, free_items, animal_attacks, boost, and once:
## season, weather, moon, hour, at (a teleport: Vector3), world_back (the world's switches as the
## server has them)}]; true when taken.
const CHEATS := "cheats"
## The playtest kit put into the bag (Cheats.give_kit, «Выдать инструменты»), with the
## playtest switches' right (Requests.may_cheat) []; true when given.
const KIT := "kit"
## Every collectible card in each of its grades put into the album (Cheats.give_cards, «Выдать все карточки»), with the
## playtest switches' right []; true when given.
const ALBUM_KIT := "album_kit"
## Every square of land painted in the world taken back, each claim keeping its post's
## square (Territory.clear_painted, «Очистка территории»), with the playtest switches'
## right []; how many squares went, false when refused.
const CLEAR_LAND := "clear_land"
## One's own mod put on the server by its author (stage 2 item 3, step 7; the content
## editor of the server's owner or an author they named with `author`, Requests.may_author): [mod id, piece, pieces, bytes], the zip of the
## mod (ModZip.pack) cut in pieces of at most MOD_PIECE bytes sent in order; a piece taken
## is answered true, the last one with what was made of the whole ({"files", "skipped",
## "error": a key or ""}): the mod takes the place of what the server had of it, joins the
## world's bundles and every player takes its files (MODS); false when refused.
const MOD_PUT := "mod_put"
## Bytes of one piece of MOD_PUT (under the server's inbound buffer), and pieces at most.
const MOD_PIECE := 128 << 10
const MOD_PIECES := 64

## The events: `[kind, args]`, with no reply. From the client, each frame: where its
## body is and what it does. From the server: what the player's state became, for the
## client's copies (Mirror).
## The client's body, hands and screen: [position, feet cell, facing step, hands, active
## hand, brush, moving, swimming, jumped, air jumps, bumped, the way the screen's width
## lies over the ground (Vector2), half its width and height in world units (Vector2),
## on the ground, the work the hands do: its kind, its length in seconds, its count (one
## more at each swing) and the point it is turned to (INF for none), the share of the
## walking pace the stick asks (0..1: a slow one stalks, Character.quiet)]. Over a socket the
## server runs its own body towards the position told and puts the client where that
## got when the two part (С3.3, decision 153 3А: TELEPORT).
const INPUT := "input"
## How many fields an INPUT has (above); the server leaves out one of another size.
const INPUT_SIZE := 19
## The player's own state changed: {"inventory", "vitals", "state", "home",
## "held_back"} (each as to_dict gives it; vitals as VITALS).
const YOU := "you"
## What the player knows changed: [the parts of Knowledge.to_dict() that did], all of them on coming in.
const KNOWLEDGE := "knowledge"
## The points of the player's skills changed: [SkillSet.to_dict()] (at most every
## PlayerLink.SKILLS_EVERY seconds, at once when a level rose).
const SKILLS := "skills"
## The body's state, every tick it changes: [health, satiety, stamina, hunger, hurt_by, warmth,
## wet, water, energy, asleep, visions (whole seconds left), most health (Vitals.most),
## golden health (Vitals.extra), sway (whole seconds of a swaying walk left, Vitals.sway),
## spores (whole seconds of them in the eyes left, Vitals.spores), breath left and the most of it (whole seconds, Vitals.air)].
const VITALS := "vitals"
## What acts on the body (the person tab's state), when it changed, at most every
## PlayerLink.EFFECTS_EVERY seconds: Character.effects_now().
const EFFECTS := "effects"
## The workshop: {"queue", "paused"}.
const SHOP := "shop"
## A line for the player: [text].
const SAY := "say"
## A recipe was made: [recipe id].
const MADE := "made"
## Things lying on the ground changed in a chunk: [key] over the loop (the world is one
## object), [key, list] over a socket (the things as WorldData.drops keeps them).
const DROPS := "drops"
## The holes in the ice (Ice), on joining and when they change: [] over the loop (the world
## is one object), [[[x, z, open], …]] over a socket (Ice.to_list), those in the chunks the client holds.
const ICE_HOLES := "ice_holes"
## The cracked cells of a chunk (building decay, WorldData.cracks) and the days its built cells
## were set (WorldData.built), when the cracks changed and after the chunk: [key] over the loop
## (the world is one object, the chunk is drawn again), [key, PackedInt32Array x, y, z, step, …
## (WorldData.cracks_of), PackedInt32Array of the days (WorldData.built_of)] over a socket. A
## cell set later takes its day on the client itself (the clock's day is the server's).
const CRACKS := "cracks"
## Mend a cracked built cell (building decay, decision 6A: free, a swing of the hand's
## tool in build mode): [cell]; the swing (WorldActions._work) or {} back.
const MEND := "mend"
## Built cells that fell and things that fell apart of decay: [[cell, …], PackedInt32Array
## the material of each, -1 a thing] (Decay.crumbled), for the dust and the sound; the
## cells themselves come as CELLS, the things as PROP_GONE.
const CRUMBLED := "crumbled"
## The player's fishing line, when it changed: [where its float lies (INF: none in the
## water), a fish bites at it, which float it is (1..Fishing.FLOATS)] (Character.line, bite, line_float; Fishing). The
## last, and what PEOPLE says of the others' floats, came without a version of its own: builds are told apart by
## code_version.
const LINE := "line"
## The player's kite, when it was launched or reeled in: [up] (Kites.up).
const KITE_FLOWN := "kite_flown"
## The current of the river where the player's body is, when it changed: [cells a
## second, x east and y south] (Character.flow, Currents).
const FLOW := "flow"
## The body is put at a point (coming back to life, the playtest page): [at].
const TELEPORT := "teleport"
## The body is thrown (a burning campfire): [dir, speed, hop] (Body.knock).
const KNOCK := "knock"
## The animals the player ran into pushed the body, this tick: [by] (world units, Body.nudge).
const PUSH := "push"
## The things placed on cells, on joining: [list, first] (each as Placed.record gives
## it), nearest the body first, in pieces over a few flushes (PlayerLink.PROPS_PIECE,
## 2026-12-03 audit NET-101); the first piece (`first` true) clears what the copy held. Over a
## socket the player's own, their team's and the camp of the start are told so, from afar (Placed.far_record),
## and with each chunk sent what stands in it, others' things and the lights too, in full (`first` false).
const PROPS := "props"
## A thing was placed: [thing] (as Placed.to_list gives it; Placed.far_record out of the chunks the
## client holds, a light or a stranger's thing not at all).
const PROP := "prop"
## A thing placed was taken out of the world: [cell, item]; a stranger's out of the chunks the client holds
## once its chunk comes again.
const PROP_GONE := "prop_gone"
## A campfire was put out or lit: [cell, lit].
const PROP_LIT := "prop_lit"
## A door or a window's shutters were opened or shut: [cell, open] (Placed.opened).
const PROP_OPENED := "prop_opened"
## What a campfire has left to burn: [cell, seconds], and for a stove whose stone takes the heat in how many seconds
## it would warm on with no fire: [cell, seconds, seconds] (Placed.fuel_changed, stone_warmth).
const PROP_FUEL := "prop_fuel"
## What a rain catcher holds, or the portions of sap in a cup hung on a trunk: [cell, water] (Placed.water_changed).
const PROP_WATER := "prop_water"
## How far a thing of snow has melted: [cell, melt 0..1], at each new stage (Placed.melt_changed).
const PROP_MELT := "prop_melt"
## Every ghost cell of the blueprint, on joining: [list] (as Plans.to_list gives it, its
## ghost things too). Over a socket the list is empty: what lies in a chunk comes with the chunk
## (PLAN_CELLS, GHOST_THING) and goes with it (FORGET).
const PLANS := "plans"
## Ghost cells of the blueprint came with a block, or went: [cells, item ("" gone), the
## forms of the cells that came (Plans.forms_of)].
const PLAN_CELLS := "plan_cells"
## How many changes of the blueprint the player can undo and redo now: [undo, redo]
## (PlanHistory; the build mode's ↶ ↷ are dimmed at 0), to that player only.
const PLAN_HISTORY := "plan_history"
## A ghost thing of the blueprint was set or moved there: [Plans.thing_record].
const GHOST_THING := "ghost_thing"
## A ghost thing went (built, moved, taken off): [its key, the first cell it fills].
const GHOST_THING_GONE := "ghost_thing_gone"
## What a thing that stores holds changed: [cell, Inventory.to_dict()].
const CHEST := "chest"
## The time, the season and the weather: [Clock.snapshot()], on joining and then a few
## times a second (the client's copy runs the time of day between them).
const CLOCK := "clock"
## The rare phenomena that run now (Calendar.running), on joining and when one began or ended: [[[id, the share of
## its season it began at, below 0 for one held at its height], …]]; the client counts how far each has come by its clock.
const PHENOMENA := "phenomena"
## The rafts and boats on the water, on joining: [[[id, item, position, turn, whose]…]]
## (Vessels.record); one launched, moved or rowed by another: [id, item, position, turn, whose]; one taken up: [id].
## Over a socket the player's own and their team's wherever they are, a stranger's (Vessels.ANOTHER, not whose) in the
## chunks the client holds: VESSEL_GONE also tells of one that sailed out of them.
const VESSELS := "vessels"
const VESSEL := "vessel"
const VESSEL_GONE := "vessel_gone"
## What a raft or boat carries: [id, Inventory.to_dict()], on joining for each laden one and
## then at each change (Vessels.loaded); over a socket once it is in a chunk the client holds.
const VESSEL_CARGO := "vessel_cargo"
## An animal came into the world: [id, kind, tint, position]; over a socket, came near the player,
## and ANIMAL_GONE also tells of one gone far off (PlayerLink._snap).
const ANIMAL := "animal"
## An animal left the world: [id].
const ANIMAL_GONE := "animal_gone"
## Whose a tame animal is and how it is kept, once it is within the zone and when that changes: [id,
## its owner's number, the name the owner goes by ("" not known), whether it stays where it was told
## to (else it follows), how it is (Yard.shown)]; of a wild one that begins to trust people too (Yard.told_of), its owner -1.
const TAME := "tame"
## What the saddlebags of a tame animal hold (Tack), told to those who keep it, once it is within the zone and when that
## changes: [its id, Inventory.to_dict ({}: it has none)]. Its bags are named in the requests of a bag (BAG_PUT) "a<id>".
const PACK := "pack"
## Where the animals that moved are, every tick: [[id, position, lift, facing, flying,
## perched, moving, hop, left, near, state], …] (the fields of Wildlife.Animal).
const SNAP := "snap"
## What the animals near have in mind, a few times a second while the player asked for it
## (AI_DEBUG): [entry, …], each as Wildlife.mind gives it.
const MINDS := "minds"
## A paw of an animal came down: [id, at, dir, left, size] (Wildlife.stepped).
const STEP := "step"
## The way a wild beast near came by, as far back as the player's skill shows its trail (SkillSet.trail_reach): [id, the
## number of the first of the points told, the points (PackedVector3Array, BeastWay)]: from that number on its way is
## these, what came before stays. After its ANIMAL and as it walks on, a few times a second; the whole of it again
## when the skill shows more.
const TRAIL := "trail"
## A wild beast near limps from now on, or no more (Wildlife.limped), and after its ANIMAL when it does: [id, whether].
const LIMP := "limp"
## Who the other players in the zone are whom the player sees (Sight), when that changed or they came into sight (before
## their PEOPLE): [[id, name, what is worn (Inventory.gear), in the player's team, their
## looks (Character.looks: {} the default's, Looks), the dyes of what is worn
## (Inventory.gear_dye: {slot: dye id}), why they do not look at the game ("" they do,
## Presence.STATES), since when (the server's seconds, TIME), the number they were told under till now (0: this one)], …].
## One who is only a shape in the dark has no name ("") and, never known by it since they came into sight, a number made
## up for this player (PlayerLink._number) in place of their id, here and wherever else they are named.
const PERSON := "person"
## How the other players in the zone move, those that changed since last told (С3.3; 20 a
## second over a socket): [[id, position, facing step, hands, active hand, flags (MOVING,
## SWIMMING, ON_GROUND), work kind, work length, work count, work at, where the float of
## their fishing line lies (INF none), the vessel they sit in ("" none), the gesture they
## make ("" none, Gestures), the dye of their kite (Kites.dye_of, "" its own colours) while it
## is up (flag KITE_UP), which float is on their line (1..Fishing.FLOATS), on whose
## back they are carried (their number, 0 nobody: Carries), the animal they ride (its id, 0 none the player knows of: Riding);
## flag HELPING: they help another one's work (Crews), so their axe's
## blows do not decide the way a tree falls (TreeHits.fall), the lead's do; flag DRAWING: they draw the weapon
## that shoots in their hand (ActionsFight.draw); flag SAFE: nobody may hit them now (Fights.safe); flag BITING: a fish
## bites at their float; flag GUARDING: they hold a shield up (Guards);
## flag ZIPPING: they hang on a zip line (Zips)], …].
const PEOPLE := "people"
const MOVING := 1
const SWIMMING := 2
const ON_GROUND := 4
const KITE_UP := 8
const HELPING := 16
const DRAWING := 32
const SAFE := 64
const BITING := 128
const GUARDING := 256
const ZIPPING := 512
## Another player went out of the zone, out of the world or into the dark: [id].
const PERSON_GONE := "person_gone"
## Who sleeps, told to a player while they sleep and once when they wake ([] then):
## [[asleep, all living players, [names of those awake]]] (Session.sleepers).
const SLEEPERS := "sleepers"
## A line of chat heard: [id of who said it (0 the server), their name, the text, said
## to the team].
const HEARD := "heard"
## What the server tells its hosts (Server._note): a player joined, came back, lost the
## connection, left, was disconnected or not let in: [line (Lang.line)]. Only to a
## player the server holds a host (op, or the owner who made it in the game).
const NOTED := "noted"
## The player's team (Teams.view, PlayerLink.team_view): [{"id", "name", "lead", "members":
## [[id, name, whole seconds since they left the world (-1: in it, or not known), days lived,
## skills, squares of land (PlayerLink.stats_of)]…]}], {} for none; on joining, when it
## changes and when ROSTER does.
const TEAM := "team"
## Where the player's teammates are, for the map: [[[id, name, column (Vector2i x, z)]…],
## [[id, name, column]…]]: all of them alive in the world however far, sorted by id, and the
## sacks of their deaths still lying (Character.sacks, of those in the world) ([] in no
## team); on joining and when one moves to another column (twice a second at most over a socket).
const MATES := "mates"
## Every other player in the world, for the tab «Команда» to invite from (Teams; queue 2ж
## item 3): [[[id, name, in a team (bool), may be invited from here (bool: false when they
## take invitations only from one near, Teams.near_only, and are farther), days lived, skills,
## squares of land (ints, PlayerLink.stats_of)]…]], sorted by id; on joining and when one comes,
## goes, is renamed, joins or leaves a team or comes into or out of reach (checked as often as MATES).
const ROSTER := "roster"
## A teammate called the team to a column (CALL_HERE, Teams.call_here), told to each member
## within Teams.CALL_REACH of the column or of the caller, the caller too: [caller's id, name,
## column (Vector2i), seconds it is shown (Teams.CALL_TIME)].
const CALLED := "called"
## The markers the player's teammates show the team (MARKS_SHARE, Teams.shared_for): [[[owner,
## owner's name, x, z, colour, picture id, name]…]]; on joining and when they change (checked as
## often as MATES).
const TEAM_MARKS := "team_marks"
## The invitations to a team waiting for the player, and those the player sent that wait
## for an answer, and whether the player takes them only from one near (TEAM_NEAR_ONLY):
## [[[id, name]…], [[id, seconds left]…], near only]; when they change.
const INVITES := "invites"
## The player's trade (Trades.view): [askings waiting for them [[id, name]…], the trade ([] none:
## [other's id, other's name, own offer [[slot, count]…], the other's offer as stacks, own
## agreement, the other's]), whom they asked and wait for (0 none)]; when it changes.
const TRADE := "trade"
## The player's duel (Duels.view): [challenges waiting for them [[id, name]…], the duel ([] none:
## [other's id, other's name, seconds to its first blow, seconds left, the other's health and most]),
## whom they challenged and wait for (0 none)]; when it changes, and every second of a duel.
const DUEL := "duel"
## How the player's duel ended for them (Duels.over): ["won" | "lost" | "draw" | "off"].
const DUEL_OVER := "duel_over"
## Who carries the player and whom they carry (Carries.view): [askings waiting for them [[id, name]…], who carries them
## (0 nobody), that one's name, whom they carry (0 nobody)]; when it changes.
const CARRY := "carry"
## The player's zip line (Zips.view): [the tip of the post their rope is tied to ([] none, else [Vector3i of voxels]), their
## ride ([] none, else [from, to (tips), the cells gone])]; when it changes.
const ZIP := "zip"
## The thanks for what the player built (Thanks.view): [those not shown yet [[number, item, on a bridge, who thanked, their
## name]…], what the player thanked for [[whose, cell]…], how many they had in all]; on joining and when it changes.
const THANKS := "thanks"
## How many of the player's animals die of hunger soon: [how many] (Yard.dying); when it changes.
const STARVING := "starving"
## The names given to the land, all on joining, then those that change: [[PlaceNames.told]…, whether these are all].
const PLACE_NAMES := "place_names"
## The forms the player is at, when it changes: [[PlaceNames.here_of]…, whether they may take names off].
const PLACE_HERE := "place_here"
## The animal the player rides (Riding.view): [its id (0 none), its kind, its strength in twentieths, whether it is spent and
## only walks, the share of its gallop it keeps with its load, whether the player drives it from a cart]; when it changes.
const RIDE := "ride"
## The claims of land (Territory.claims_view): [[[id, centre cell, by, name, the owner's
## rights [team mask, others mask], the owner's colour]…]], all of them, on joining and
## when one is made or gone, a team changes or an owner sets their rights or colour.
const CLAIMS := "claims"
## Squares of land changed: [[[square, claim (0 none)]…], all] (all: these are every
## square there is, on joining).
const SQUARES := "squares"
## The land the player and their team hold (Territory.view_for): [squares held, squares they may hold, claims the
## player set, claims they may set (0: no limit), the hours a home of theirs is guarded without its owners, [[claim,
## the hours it is guarded so, the numbers of those whose home it is]…]]; when changed.
const LAND := "land"
## Fighting (Fights.view): [the server's mode "off" | "land" | "all", whole minutes of the
## player's protection as a newcomer left, whole seconds of their fight left, whole seconds of
## their protection after a death left]; when changed.
const FIGHT := "fight"
## A chunk of the world made, for the client's copy (С3.2; over a socket): [key, size,
## bytes], the record WorldGen.pack gives as var_to_bytes, zstd (`size` its length
## before); sent again when what the chunk shows changed (a bush picked, grass mown).
const CHUNK := "chunk"
## What is drawn on the walls and floors of a chunk, with the chunk and as it changes: [key, bytes] (Drawings.pack).
const SKETCHED := "sketched"
## The client may drop a chunk far from its body: [key], with the lights, the blueprint and the fires
## there (told again with the chunk); the things there stay for the map, as they were last told.
const FORGET := "forget"
## All that stands, floats and is claimed in these chunks is told by now: [key…], over a socket, once
## for each chunk that came. What the player's map remembered there of earlier visits gives way (Seen).
const SEEN := "seen"
## Cells of the world changed (dug, built, cut): [[cell, material | form << 8 | kind << KIND_SHIFT], …] (the
## form of a built slope or stairs, WorldData.forms; the kind of water, WorldData.water_kind: an older client passes it over).
const CELLS := "cells"
const KIND_SHIFT := 13
## Grass cells cut short, a plant on them picked or crushed (WorldData.turf ""): [cell, …].
const GRASS := "grass"
## A puffball breathed out its spores (ActionsGather.spores): [at].
const SPORES := "spores"
## The forest fire's columns changed (Wildfire, ActionsNature.fire_changed): [[col, [kind,
## level, struck] or [] when it went out], …], those in the chunks the client holds; those burning in
## a chunk after it is sent.
const FIRES := "fires"
## Lightning struck within the screen's reach (Wildfire, ActionsNature.struck): [at].
const STRIKE := "strike"
## A bell rang within its `bell_reach` of the player (Placed.ring): [where (world units, the bell's
## middle), how far it is heard (world units), seconds its mark is kept on the minimap: the bell's
## `bell_call` when the player or a teammate rang it, 0 when another did, its `bell_sound`].
const RANG := "rang"
## A shield met a blow (Guards.blocked): [whose (the number of a player seen, 0 the player's own), the shield's item id,
## where the blow came from (world units), whether it is held up still: one nobody has the strength for goes down].
const BLOCKED := "blocked"
## The lead of a hungry pack howls, heard far off (WildlifePack): [its id, where (world units), whether it is at the player].
const HOWL := "howl"
## A tame bird cries out, or a dog barks, at a beast that goes for people (Companions.warned): [its id, and to its owner alone the beast's id, its kind and
## where it is (world units); to others 0, "" and where the bird is].
const WARNED := "warned"
## A beast ran upon a spear held out (WildlifeStrikes), or was bitten by a dog, or a dog by it (WildlifeDog.nipped): [the id of the
## one struck, where the one who strikes stands (world units)].
const SPITTED := "spitted"
const WHALE := "whale"  # a whale swims near or goes another way: its course (Whales.record)
## A stone flies over the world and comes down (Meteorites.flew): [where (world units), whether that is the place itself].
## Told so only to those near it; the others learn no more than the side it goes down on (the middle of the circle their maps
## will show), so a client has no crater to give away.
const METEOR := "meteor"
## A sky lantern was let go near the player or by them (Session.lantern_flew): [its item, from where (world units), the wind
## (x east, y south), its number, its dye ("" its own colour), whether the rain wets it] (SkyLanterns.at).
const LANTERN_FLEW := "lantern_flew"
## A ball set down was kicked (Placed.kicked): [the cell of its record, where it is (world units, its middle on the
## ground), its speed (cells a second, x east, y south)]. Each client rolls it on as the server does (BallRoll); where
## it comes to rest is told as of a thing taken up and set down (PROP_GONE, PROP).
const BALL := "ball"
## The player's album of collectible cards (Album): [whether it is told whole (on joining) or only the cards that changed,
## {card: what is kept of it (Album.PARTS and on)}, the parts that fit any card, [[card ("" for a part that fits any),
## how many parts a deed brought since the last word], …]].
const ALBUM := "album"
## The things of the collections the player got since the last word (Knowledge.find): [[item id, its size (Specimens; 0 for one
## not measured), whether its card is new to them: the first of its kind, or of a richer grade than any before], …].
const FINDS := "finds"
## The most kinds told at once: a bag filled by a playtest is no find.
const FINDS_MOST := 6
## The player's own melodies, on joining and after one was written: [[melody, …]]
## (Music.mine).
const MELODIES := "melodies"
## A player within Music.HEARD of this one plays a melody: [id, item, melody, track,
## seconds since it started, whose melody they play along with (0 their own), the server's
## second it started at (Music `since`, on the clock of TIME)]; it stopped: [id] (MUSIC_STOP); a live key held or let go:
## [id, item, semitone, on]
## (MUSIC_NOTE). The player's own too, so their window shows what plays. One heard but not seen in the dark (no PERSON of
## them) plays about where MUSIC_AT says: [id, at].
const MUSIC := "music"
const MUSIC_STOP := "music_stop"
const MUSIC_NOTE := "music_note"
const MUSIC_AT := "music_at"
## Work in a group (Crews): what the player may join and does, when it changed: [the works
## near they may join, [[lead id, kind, at], …] nearest first (Crews.joinable), whom they
## help (0 nobody), how many times faster the job at their station goes (Crews.pace_of), how
## many help them]. And the player's figure swings along with the one they help: [work
## kind ("" the tool's own), seconds, at] (CREW_SWING).
const CREW := "crew"
const CREW_SWING := "crew_swing"
## Something was taken from the world by anyone, for the picture of it flying to the
## bag: [id, from] (WorldActions.taken).
const TAKEN := "taken"
## The mods' files (decision 189; events both ways, before the welcome too, after a
## refusal WHY_MODS). The client asks for the list of the server's files: []; the server
## answers with the same kind: [bytes before packing, the bytes] (ModFiles.pack).
const MOD_LIST := "mod_list"
## The client asks for files by their hashes: [[hash, …]] (ContentHost.ASK_MAX at most in
## one message); they come as MOD_DATA.
const MOD_FILES := "mod_files"
## Pieces of the files asked for, in the order asked, a file's pieces in order: [[hash,
## offset, the file's bytes, the piece's bytes before packing (0: not packed), the
## piece], …]; a file the server cannot give comes as one piece with -1 for its bytes.
const MOD_DATA := "mod_data"
## The server read its mods' data again and its files changed (the host's `reload`):
## [the hash that names them now, their bytes, the bundles]. The game asks for what
## changed and reads its data again without leaving the world (ModReload).
const MODS := "mods"
## The rules of play the server runs (Rules.to_dict): [rules]; after the welcome and
## whenever they change (a playtest switch, the host's window). A game joined over a
## socket shows by them what may be done (the craft tab's «get», free building).
const RULES := "rules"
## Whether the player may use the playtest switches here (CHEATS, KIT, CLEAR_LAND, AI_DEBUG), by the
## server's one setting (Config.cheats, Server.may_cheat): [may, the setting ("off", "host",
## "listed", "all"), the clock's own pace (Config.day_speed), which CHEATS' «boost» multiplies];
## after the welcome and whenever it changes.
const CHEATS_MAY := "cheats_may"
## The server's message of the day (Motd, Config.motd): [text], "" for none; after the welcome and whenever
## the host changes it.
const MOTD := "motd"
## The client leaves on purpose: [] (the server lets the character linger a while less).
const BYE := "bye"
## The client is still there: [], when it has sent nothing for PING_EVERY seconds.
const PING := "ping"
## The server puts the player out: [why] (words for the player); then it closes.
const KICK := "kick"


## An event message.
static func event(kind: String, args: Variant) -> Array:
	return [kind, args]


## A request message.
static func request(kind: String, seq: int, args: Array) -> Array:
	return [kind, seq, args]


## The reply to request `seq`.
static func reply(seq: int, value: Variant) -> Array:
	return [seq, value]


## Marks over and under a letter kept one after another by clean_text (written languages need three at most): a heap of them
## on one letter covers the lines round it.
const MARKS_MOST := 4


## Text a player typed (a name, a line of chat, a team's name), made safe to show and to
## log: control characters (a new line too) and every kind of space become spaces, the marks that turn text
## around or hide it and the letters drawn as nothing go (_unseen: a name of them alone would be no name), runs of
## spaces are one, no more than MARKS_MOST marks on a letter, the ends trimmed, at most `most` letters.
static func clean_text(text: String, most: int) -> String:
	var src := text.left(most * 4)
	var out := ""
	var space := false
	var marks := 0
	for i in src.length():
		var c := src.unicode_at(i)
		if _is_space(c):
			space = true
			continue
		if c >= 0xAD and _unseen(c):
			continue
		if _is_mark(c):
			# A mark has to stand on a letter.
			marks += 1
			if marks > MARKS_MOST or out == "" or space:
				continue
		else:
			marks = 0
		if space and out != "":
			out += " "
		space = false
		out += char(c)
	return out.left(most)


## Whether character `c` shows as an empty place: a control character, a space of any width, a letter drawn blank.
static func _is_space(c: int) -> bool:
	return c <= 32 or (c >= 0x7F and c <= 0xA0) or c >= 0x1680 and (c == 0x1680 or (c >= 0x2000 and c <= 0x200A)
		or c == 0x2028 or c == 0x2029 or c == 0x202F or c == 0x205F or c == 0x2800 or c == 0x3000)


## Whether character `c` shows as nothing at all, or turns the text round it: joiners, direction marks, fillers, tags,
## codes that are no character.
static func _unseen(c: int) -> bool:
	return c == 0xAD or c == 0x34F or c == 0x61C or c == 0x115F or c == 0x1160 or c == 0x17B4 or c == 0x17B5 \
		or (c >= 0x180B and c <= 0x180F) or (c >= 0x200B and c <= 0x200F) or (c >= 0x202A and c <= 0x202E) \
		or (c >= 0x2060 and c <= 0x206F) or c == 0x3164 or (c >= 0xD800 and c <= 0xDFFF) or (c >= 0xFDD0 and c <= 0xFDEF) \
		or c == 0xFEFF or c == 0xFFA0 or (c >= 0xFFF0 and c <= 0xFFFB) or (c & 0xFFFE) == 0xFFFE or c >= 0xE0000


## Whether character `c` is a mark put on the letter before it (the accents of every script, a picture's variant).
static func _is_mark(c: int) -> bool:
	return c >= 0x300 and (c <= 0x36F or (c >= 0x483 and c <= 0x489) or (c >= 0x1AB0 and c <= 0x1AFF)
		or (c >= 0x1DC0 and c <= 0x1DFF) or (c >= 0x20D0 and c <= 0x20FF) or (c >= 0xFE00 and c <= 0xFE0F)
		or (c >= 0xFE20 and c <= 0xFE2F))


## A message as bytes for the wire.
static func encode(msg: Array) -> PackedByteArray:
	return var_to_bytes(msg)


## The game's name as players see it: `application/config/name` in project.godot, the
## one place it is written (docs/RENAMING.md). It also names the window, the web page
## and the builds; the saves' folder follows it (`config/custom_user_dir_name`, OldSaves).
static func game_name() -> String:
	return str(ProjectSettings.get_setting("application/config/name", "Cloeverden"))


## The version of this build ("0.2.253": the stage and the last PR merged, "0.2.253+pr7"
## a pull request's build, "dev" a run from the editor or a test), as players see it.
## Whether a client and a server play together is told by code_version, not by this.
static func build_version() -> String:
	var data := build_info()
	if data.get("version") is String and data.version != "":
		return data.version
	return "dev"


## The version of the code a client and a server must share to play together: the hash of
## src/shared/ and src/server/ CI writes (tools/build_info.py "code"; decision 227), so
## builds that differ only in the client (interface, drawing, sound) play together; the
## mods are matched apart (ENTER's hash, WHY_MODS). "dev" from the editor or a test; a
## build_info.json of before the hash gives its build's version, as then.
static func code_version() -> String:
	var data := build_info()
	if data.get("code") is String and data.code != "":
		return data.code
	var build := build_version()
	return "dev" if build == "dev" else "build:" + build


## When this build's pull request was merged (build_info "merged", an ISO time that sorts
## as text), "" when it tells none: a client and a server compare it to tell the older.
static func build_merged() -> String:
	var data := build_info()
	return data.merged if data.get("merged") is String else ""


## BUILD_INFO as written by CI ({} without one), read once: the file does not change
## while the game runs. Callers must not change it.
static func build_info() -> Dictionary:
	if _build_info == null:
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(BUILD_INFO)) \
			if FileAccess.file_exists(BUILD_INFO) else null
		_build_info = data if data is Dictionary else {}
	return _build_info


static var _build_info: Variant = null


## Whether message `bytes` is an INPUT event (Server counts them apart), told by its
## first bytes without decoding it: an array of two whose first is the word INPUT; one of
## more than INPUT_BYTES is none (reading it would be work nobody counts).
static func is_input(bytes: PackedByteArray) -> bool:
	return bytes.size() > _INPUT_HEAD.size() and bytes.size() <= INPUT_BYTES and bytes.slice(0, _INPUT_HEAD.size()) == _INPUT_HEAD


## Bytes an INPUT has at most (about 400 with the ids of two things in the hands).
const INPUT_BYTES := 1024


## The first bytes of every INPUT event (see is_input).
static var _INPUT_HEAD: PackedByteArray = var_to_bytes([INPUT, null]).slice(0, 16 + ((INPUT.length() + 3) & ~3))


## The message in `bytes`, or an empty Array when it is not one.
static func decode(bytes: PackedByteArray) -> Array:
	var v: Variant = bytes_to_var(bytes)
	return v if v is Array else []
