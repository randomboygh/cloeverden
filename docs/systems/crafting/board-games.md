# Draughts and chess on a board

Part of [Crafting](../crafting.md). The game table and the board for a table, the party, its rules, clock and window (decisions 403, 421).

Cards are played the same way, with hands nobody else is told of: [card-games.md](card-games.md).

- **The things** (bundle `tools/board_games`, item field `board_game`). `game_table` is a table of its own (`prop`, two cells, its top the
  board); `game_board` lies on any table (`on_table`, `Placed.tap_top`), so a common table may have several. `Placed.is_board(e, slot)`
  tells where a board is: place 0 of a game table, a place of a table's `top`. A party is played by two players of a server, or by one and
  a bot called from «Testing»; there is no playing both sides on one device.
- **The party** (`src/shared/game/people/board_party.gd`) is plain data in the thing's record, `parties`: a list with one for each place, `{}`
  for none (fields in the file's head). So it is saved, goes with a table that is moved, and is told to everyone near like
  the rest of the thing: looking on needs nothing. The position is never kept: it is made of the moves (`Party.position`, the last
  few remembered). The seats, names and clocks are lists by side, for games of more players later.
- **The rules** (`chess_rules.gd`, `draughts_rules.gd`, both with `start`, `legal`, `after`, `written`, `ended`, `can_win`) are pure and shared by
  the server and the window. Chess: castling, taking in passing, promotion, mate, stalemate, nothing to mate with, fifty moves, the third
  repetition (these three end the game by themselves). Russian draughts: a man takes backwards, a king flies, a man that reaches the last row
  while taking goes on as a king. English: men take forwards only, kings go a step, the dark side begins. Taking is a must in both.
- **The server** (`src/shared/game/placed/board_games.gd`, `session.board_games`): `begin`, `join`, `move`, `say` (`resign`, `draw`, `no_draw`,
  `close`), each by a request of its own (`board_begin`, `board_join`, `board_move`, `board_say`: version 48, SPARING, in the hand's reach).
  Anyone may sit down, on anyone's land. A move names its number, so one sent twice is made once. Every change sets the thing
  anew (`Placed.set_party`).
- **The bots** (`src/shared/game/placed/board_bots.gd`) are called as those at cards, by the same switch «Testing → Player → Bots in table games» and only by one who may
  cheat (`Requests.may_cheat`; the user's pick 2027-01-01): a new game's page then has the row «Rival», and `board_begin` carries the bot's level, a
  place in `BoardParty.BOTS`, or -1 for whoever comes. A bot is only a seat of the party, its number `BOT_ID` and the level (`level_of`, `name_of`), so it
  is saved with the party. Hare, Fox and Owl look 1, 2 and up to 5 moves ahead at chess, 1, 4 and up to 9 at draughts (`LEVELS`); the Hare also makes a chance move now and then.
  A bot takes at least a second or two, and turns a draw down unless it stands badly or a long party is even.
- **How a bot thinks** (`src/shared/game/people/board_mind.gd`): alpha-beta a move deeper each round, takings followed to their end, its stack kept in lists so that
  it stops anywhere. `ServerRunner` gives all bots together `BoardGames.THINK_US` 3 ms a frame and `secs` ends the thinking, so on a slow phone the Owl
  looks less far ahead. `chess_mind.gd` and `draughts_mind.gd` find moves faster than the rules do; the first moves, and so what is sent, come from the rules.
- **The clock** is off, or 5, 10 or 30 minutes for each, picked before the game; it starts once both have made a move. It runs by the server's
  clock (`at`, of the program's run `run`): while the server is off nobody's time goes, `step` stamps the party anew afterwards. Whose time
  is out has lost, or it is a draw when the other has nothing to win with.
- **Left alone.** A party waits as long as it takes. After `STALE` 3 game days without a move anybody may close it, with nobody winning; one still
  waiting for a rival is closed by who began it at once. While two play, the board is not taken off its table.
- **In the world** (`src/client/view/models/board_model.gd`): the pieces stand on the board as columns of voxels, as high as they are strong, a
  king's top golden; a board nobody played on shows chess set up. A model a position: `Props` keeps the last `BOARDS_KEPT` 32 and lets go of
  the older ones with their meshes (`PropMeshes.forget`).
- **The window** (`src/client/ui/things/board_window.gd`, `Hud.open_board`, a tap on the board): a new game's page (which game, rival, clock, side), the empty
  seat, the game. On top the line of moves (`moves_line.gd`, the user's ask: as on lichess): numbered, a chess piece by its sign, the move shown
  lit; a tap on one or the arrows beside it show the board as it was then. Under it the board (`board_look.gd`) between the players'
  strips with what each has taken and their clocks. A tap picks a piece and lights where it may go, a second one or letting go there moves it; what
  must take in draughts is framed; a taking of several goes square by square, or at once to its end where one way leads there. The board
  is as large as the screen has room for (squares of 30 to 42 UI pixels), turned for who plays the dark side; on a landscape screen it
  stands left of the rest. The pieces are `assets/ui/board_pieces.png`, drawn by `tools/art/board/board_pieces.py`.
- **On the move** (`board_moves.gd`, over the board): a piece goes to its square, a long taking square by square, the rook of a castling along; one taken is lifted off as
  it is passed; a step back in the line goes back the same way; a piece picked follows the finger; the king of a lost game of chess falls. `BoardLook._go_to` asks the rules
  whether the position shown is one move away; any other is shown at once.
- **While the window is shut** (`src/client/game/board_play.gd`) a toast tells the player that a rival sat down, moved, offered a draw or ended the
  game; a piece set down on any board near is heard.
- **Tests**: `tests/unit/people/board_bots_test.gd` (the minds' moves against the rules', mates found, whole parties, a party on the server), `board_games_test.gd` (the moves counted against the known numbers, a whole party, the clock, the save, the
  window by touches), `security_test` `_test_requests_board`, `own_player_test`. Shots `board-games`, `board-window-*`.
