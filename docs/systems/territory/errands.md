# What the team needs

Part of [Teams and territory](../territory.md). The list on top of the tab «Chores» of the bag window: «planks, 40» with how
many are left, and errands in words (backlog 2аг item 23; the user's picks 2026-12-30: all А).

- **Whose list.** Everyone in a team has the team's list; a player in none, or alone in their world, has their own, which waits
  while they are in a team (`Errands.key_of`, `src/shared/game/people/errands.gd`). A team that is no more gives each line back to those who
  asked it.
- **A line** is a thing with how many of it should lie in the chests, or an errand of `WORDS` 48 letters. Of one thing there is one
  line: another's ask adds to it, the same player's takes the place of what they asked before. At most `MOST` 30 lines; a new one
  takes the place of the oldest done.
- **Gathered is counted by itself** (`step`, a list a second, only while somebody of it is in the world): what the ordinary chests (`Items.is_chest`) hold on the
  land of the team, where the first who asked may open them. With no land at all, the team's own chests within `HomeChores.ROUND` of the last
  beds they set down, on nobody's land. What is taken out is missed again; once all was there the line is done and stays so.
- **Who may what.** Anybody ticks an errand in words or takes the tick back. A line is taken off by who asked (only their share,
  where others asked too) and whole by the team's lead.
- **The protocol.** `errand_ask` [[[item, how many]…]], `errand_say` [text], `errand_tick` [number, on], `errand_drop` [number], all `SPARING`;
  the event `errands` tells the whole list on joining and when it changes. Kept in the world's save (`errands`).
- **The client.** `src/client/game/errands.gd` (`game.errands`) checks the lines and says what a teammate asked and what was gathered.
  `HomePage` shows them on top, on a wide screen beside the rest; a tap opens `errand_window.gd`, «Add» `errand_ask_window.gd` (the things the player
  had and those their recipes take). The craft tab's shield asks for all the chosen recipe lacks (`lacks`).
- **Pinned.** Each player pins lines on their own screen (`PINNED_MOST` 5, `user://pinned_errands.cfg`, a section per world and
  character, `WorldSection`): `src/client/ui/hud/pinned_errands.gd`, in the top left corner under the state and the pinned recipe.
- **Tests**: `tests/unit/people/errands_test.gd`; `security_test` `_test_requests_errands`; `request_fuzz_test`; `save_test` `_errands`.
