# Chores at home

Part of [Teams and territory](../territory.md). The tab «Chores» of the bag window: what waits for the player at
home, in one list, under [what the team needs](errands.md) (backlog 2аг item 22; the user's picks 2026-12-30: 1А 2А 3А 4А 5А).

- **The list** (`HomeChores.list`, `src/shared/game/people/home_chores.gd`) is worked out by the server from the world as it is
  when the player asks; nothing of it is kept or saved. A client knows only what is near it, so it cannot make the list itself.
  Three parts: `care` (what wants something, `NEEDS`, the most pressing first: an animal that dies of hunger, a hurt, a hungry, a
  thirsty one, one that slept in the open, dry beds, a fire gone out under its work), `take` (eggs, combs, sap, grapes, the fruit of trees in tubs, what
  stations made, ripe beds, bushes and fruit trees, wool and milk) and `soon` (what dries, burns, ferments or grows, with the
  days left and the share done). The same of one kind in one place is one line, led to the nearest of them; `MOST` 40 lines a part.
- **Home** is every claim of the player and of their team (`Territory.with`), wherever they stand. With no land at all it is
  what stands within `ROUND` 48 cells of the last bed they set down, on nobody's land, of the things only theirs and their team's, and
  without the wild bushes and trees. The player's own tame animals count anywhere, the team's on that land.
- **Known land.** Beds, bushes and trees are looked at only where the chunk is in memory: changed land stays there since somebody
  first came near it, so after a server's start a far garden shows once someone was by it (it does not grow before that either).
- **An animal that dies soon.** `Yard.dying` counts, each round of the yards, those of a player that die of hunger within
  `YardBase.STARVING` (`dies_in`); the event `STARVING` tells its owner the count when it changes.
- **The protocol.** `home_chores` [] asks for the lines (`SPARING`; it looks over a whole land), `starving` [how many].
- **The client.** `src/client/game/home_chores.gd` (`game.home_chores`) checks each line, keeps them and the one led to.
  `src/client/ui/people/home_page.gd` (`HomePage`) is the tab, always there; it asks when it opens and every `ASK_EVERY` 5 s while it
  shows. On a wide screen what can be taken stands beside the rest, or all of it beside the needs while there are any. A red dot on the bag's button and on the tab says only that
  an animal dies soon, till it was seen on the page.
- **The mark.** A tap on a line closes the window and puts one mark on the screen (`src/client/ui/map/chore_way.gd`, `ChoreWay`;
  [../ui/hud.md](../ui/hud.md)), whose card walks there or puts it away. It follows an animal the game knows, and is
  gone within `FOUND` of the place.
- **Tests**: `tests/unit/people/home_chores_test.gd`; `security_test` `_test_requests_home_chores`; `save_test` `_home_page`.
