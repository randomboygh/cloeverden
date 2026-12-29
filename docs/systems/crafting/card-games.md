# Cards at a table

Part of [Crafting](../crafting.md). Durak for two to six players: the table and the pack, the party and its hidden hands, the rules, the
window, the looks of the deck (decision 403, the user's picks 2026-12-30). It goes the way of [board-games.md](board-games.md): the party lies in the thing's `parties`.

- **The things** (bundle `tools/board_games`, item field `card_game`). `card_table` is a table of its own (`prop`, four cells across, room for six);
  `card_deck` lies on any table (`on_table`). `Placed.is_card_place(e, slot)` tells where cards are played, `Placed.is_played` where
  anything is.
- **The party** (`src/shared/game/people/card_party.gd`, its fields in the file's head) goes from `seats` to `play` to `over`. A card is a number,
  its suit times 13 and its rank. **What nobody may know** (the order of the deck and every hand) lies in `hidden`: `Placed.record` keeps
  it for the save, `Placed.told` leaves it out of all that goes to players (`CardParty.open`), and each asks for their own cards alone by
  `card_hand` whenever `drawn[seat]` says they changed. Something new that sends a thing to a player goes through `told`; `security_test`
  `_test_requests_cards` and `card_games_test` `_test_told` hold it.
- **The rules** (`durak_rules.gd`): 36 cards, everyone for themself. `throw`: all but the one beating throw in cards of the ranks on the table;
  `pass` lets the one beating also hand the attack on with a card of its rank while nothing is beaten. Six cards at a time, five until the first are beaten
  off, no more than the one beating holds. The least trump leads the first party, the fool is led at in the next. What only asks (`can_throw`,
  `can_beat`, `can_pass`, `waits`) goes by the open part and one's own hand, so the window asks the same functions. Who has nothing to
  throw is passed over by itself.
- **The server** (`src/shared/game/placed/card_games.gd`, `session.card_games`): `begin`, `join`, `hand` and `act` with the words `ACTS`, by the requests
  `card_begin`, `card_join`, `card_act`, `card_hand` (version 49, SPARING, in the hand's reach). Anyone may sit down on anyone's land, anyone who sits may
  deal; who sat down and left the world is not dealt to. Who leaves a party for good is out of it with their cards.
- **The clock**: 60 or 30 seconds a move, or none, picked before the party. When it is out, who leads throws the least card, who beats takes, the
  others pass; from then on they are given `IDLE_SECS` 5 until they do something themself. A party nobody touched for 3 game days may be closed by anybody.
- **In the world** (`src/client/view/models/card_table_model.gd`, called by `BoardModel`): backs before each seat, the deck with its trump, the pairs face up in
  the colour of their suit. On a common table's place there is room for the deck and four pairs.
- **The window** (`src/client/ui/things/card_window.gd`, `Hud.open_board`): the page of a new party, the seats, the party, its end. The others stand on
  top with their cards' backs and what they do, then the cloth (`card_cloth.gd`), the player's strip with the clock, and the hand
  (`card_hand.gd`): what may be played stands higher, the rest is dim on one's turn, more than twelve lie in rows. A tap plays a card where there is one
  way to; one that could beat several cards, or both beat and pass on, is picked first. On a landscape screen the hand stands beside the table.
- **The looks** (`card_face.gd`, the setting `card_look`, everyone's own): plain; the usual suits with a hare, a fox and a bear for the court (default);
  the forest's suits. Drawn from parts in `assets/ui/playing_cards.png` (`tools/art/board/playing_cards.py`). The court's letters are those of the player's
  language (`[card_ranks]`, four letters out of `CardFace.SIGNS`).
- **While the window is shut** (`src/client/game/board_play.gd`) a toast tells that the cards are dealt, that it is one's turn, how it ended; a card laid down is heard.
- **Tests**: `tests/unit/people/card_games_test.gd` (rules, random parties, the server, what is told, the clock, the window by touches),
  `security_test`, `request_fuzz_test`, `own_player_test`. Shots `card-games`, `card-window-*`.
