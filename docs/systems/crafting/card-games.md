# Cards at a table

Part of [Crafting](../crafting.md). Durak and poker for two to six players: the table and the pack, the party and its hidden hands, the rules, the
chips, the window, the looks of the deck (decision 403, the user's picks 2026-12-30). It goes the way of [board-games.md](board-games.md): the party lies in the thing's `parties`.

- **The things** (bundle `tools/board_games`, item field `card_game`). `card_table` is a table of its own (`prop`, four cells across, room for six);
  `card_deck` lies on any table (`on_table`). `Placed.is_card_place(e, slot)` tells where cards are played, `Placed.is_played` where
  anything is.
- **The party** (`src/shared/game/people/card_party.gd`, its fields in the file's head) goes from `seats` to `play` to `over`. A card is a number,
  its suit times 13 and its rank. **What nobody may know** (the order of the deck and every hand) lies in `hidden`: `Placed.record` keeps
  it for the save, `Placed.told` leaves it out of all that goes to players (`CardParty.open`), and each asks for their own cards alone by
  `card_hand` whenever `drawn[seat]` says they changed. Something new that sends a thing to a player goes through `told`; `security_test`
  `_test_requests_cards` and `card_games_test` `_test_told` hold it.
- **Durak** (`durak_rules.gd`): 36 cards, everyone for themself. `throw`: all but the one beating throw in cards of the ranks on the table;
  `pass` lets the one beating also hand the attack on with a card of its rank while nothing is beaten. Six cards at a time, five until the first are beaten
  off, no more than the one beating holds. The least trump leads the first party, the fool is led at in the next. What only asks (`can_throw`,
  `can_beat`, `can_pass`, `waits`) goes by the open part and one's own hand, so the window asks the same functions. Who has nothing to
  throw is passed over by itself.
- **Poker** (`poker_rules.gd`): Texas Hold'em without a limit, the blinds 1 and 2, side banks where somebody had fewer chips. `free`: each sits down with any
  sum, also while a hand goes on (dealt in with the next), and stands up when they like; who has no chips, or was away or silent in the last hand, stands
  up by themself after it. `cup`: all have the same (20, 50 or 100), the blinds double every 6 hands, the last with chips takes them all, those of who
  left too. Where nobody can bet any more the cards of the middle come one by one; the hands compared lie open for 7 seconds, then the next is dealt.
  Who takes the bank because all others gave up shows nothing.
- **The chips are branches** one to one (the item field `chip`, asked for by `CardGames.chip()`): they leave the bag as one sits down and lie in the
  party (`chips`, `put`, `spare`), so the save has them; they come back as one stands up. None is ever made or lost (`Poker.total`,
  `poker_test`). A table broken, burned or taken up, or a party whose hidden part is lost, gives everyone what they had before the hand
  (`CardGames._stakes`, `Poker.refund`). Who is not in the world is given theirs on their return: `CardGames.owed`, `chips_owed` in the world's save.
  A table with chips on it is not cleared by a tap (`CardParty.busy`).
- **The server** (`src/shared/game/placed/card_games.gd`, `session.card_games`): `begin`, `join`, `hand` and `act` with the words `ACTS`, by the requests
  `card_begin`, `card_join`, `card_act`, `card_hand` (version 54, SPARING, in the hand's reach). Anyone may sit down on anyone's land, anyone who sits may
  deal; who sat down and left the world is not dealt to. Who leaves a party for good is out of it with their cards.
- **Bots** (`src/shared/game/placed/card_bots.gd`, the user's wish 2026-12-30): «Testing → Player → Bots at the card table» puts the button «Call a bot» beside
  «Deal», and `card_bot` [cell, place] seats one at durak or poker (only for one who may cheat, `Requests.may_cheat`, SPARING). A bot is a seat of the
  party and no player of the session: its number from `CardParty.BOT_ID` up, its name a key (`CardParty.BOTS`, read by `CardParty.name_of`). It speaks
  through `CardGames.act` as anybody, 1 to 2.4 s after the table changed, knowing only the open part and its own hand (`choose`): durak by the least
  card that does, trumps spared while the deck lasts; poker by how often its hand wins on 60 deals by chance, one a step. Its chips come from nowhere,
  so branches may be won from bots. They stay for the next party; with no player left at the table the party is taken off it.
- **The clock**: 60 or 30 seconds a move, or none, picked before the party. When it is out, who leads throws the least card, who beats takes, the
  others pass; at poker who is waited for checks, or gives the hand up where there is a bet. From then on they are given `IDLE_SECS` 5 until they do something themself. A party nobody touched for 3 game days may be closed by anybody.
- **In the world** (`src/client/view/models/card_table_model.gd`, called by `BoardModel`): backs before each seat, the deck with its trump, the pairs face up in
  the colour of their suit. On a common table's place there is room for the deck and four pairs.
  At poker: backs before who was dealt in, the cards of the middle, a pile of chips before each and one for the bank.
- **The window** (`src/client/ui/things/card_window.gd`, `Hud.open_board`): the page of a new party, the seats, the party, its end. The others stand on
  top with their cards' backs and what they do, then the cloth (`card_cloth.gd`), the player's strip with the clock, and the hand
  (`card_hand.gd`): what may be played stands higher, the rest is dim on one's turn, more than twelve lie in rows. A tap plays a card where there is one
  way to; one that could beat several cards, or both beat and pass on, is picked first. On a landscape screen the hand stands beside the table.
  What a party of poker shows and asks is `poker_page.gd`: the others' chips and bets, the bank, the player's own best five in words, the bet to raise to.
- **On the move** (`card_moves.gd`, drawn by `card_flights.gd`): cards and chips go from place to place. The window shows the party as it is
  at once; `CardMoves.became` tells from how it was and is what happened (dealt, thrown, beaten, taken, swept away, drawn; at poker bets, a hand given up, the
  cards of the middle, hands laid open, the bank) and sends each on its way, and its place leaves it out until it has come (`hides`). The player's own card sets out
  before the server answers and slides back when refused. Who got the bank is told after the cards have come (`tells_later`). The last card of an attack is never in
  a told `table`, so durak keeps the table as it lay in `off` (`off_to`: who took it). The hand's cards slide to their places (`CardHand`). Any act of the
  player's ends what still moves.
- **The looks** (`card_face.gd`, the setting `card_look`, everyone's own; round corners, `ROUND` in the generator): plain; the usual suits with a hare, a fox and a bear for the court (default);
  the forest's suits. Drawn from parts in `assets/ui/playing_cards.png` (`tools/art/board/playing_cards.py`). The court's letters are those of the player's
  language (`[card_ranks]`, four letters out of `CardFace.SIGNS`).
- **Names**: a world played alone knows its player by number only (`player_name` ""), so the windows read a party by `BoardPlay.party_of`, which gives such a seat
  the name of the «Character» page.
- **While the window is shut** (`src/client/game/board_play.gd`) a toast tells that the cards are dealt, that it is one's turn, how it ended; a card laid down is heard.
- **Tests**: `tests/unit/people/poker_test.gd` (hands, bets, side banks, random parties, the branches on the server, the window), `card_bots_test.gd` (whole parties of bots, one player with them), `card_games_test.gd` (rules, random parties, the server, what is told, the clock, the window by touches),
  `security_test`, `request_fuzz_test`, `own_player_test`. Shots `card-games`, `card-window-*`.
