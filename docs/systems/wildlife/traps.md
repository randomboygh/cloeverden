# Traps for large beasts

Part of [Beasts](../wildlife.md). `src/shared/game/beasts/wildlife_traps.gd`, a part of the chain between the dogs and `wildlife.gd`;
the baiting is `ActionsTame.step_traps`, the things themselves `Placed` (`is_big_trap`, `spring`, `set_again`).

**Purpose.** A hunter without a good weapon takes a deer, a boar, a wolf or a bear by digging and patience. The user's picks: the
plan's decision 375 (2ав line 8).

- **The things.** An item with `big_trap`: the cover of a pit (`pit`, bundle `tools/pit_trap`) and the big snare (`noose`, `tools/big_snare`). The
  player digs the pit, `PIT_WIDE` (3) cells a side and `PIT_DEEP` (2) deep, and lays the cover over it (the rest `OVER_PIT`; without a pit
  `[needs_a_pit]`). Set, the cover bears people and tame animals; a wild beast's way takes it for ground (`_floor`).
- **Who is caught.** A wild one of `AiRules.LARGE` (30 kg) and more that sets foot on it (`_treads_on`, on a cover `PIT_EDGE` inside its edges):
  come for the bait in it (the creature's `trap_bait`, else its `tame_food`; one is eaten), or by chance on its way, in flight, in a rush.
  No person and no tame one. The others near take fright; whoever set the trap is told of it within `TOLD_WITHIN`.
- **How long.** A pit holds any beast the item's `holds_days` (a game day), a snare as long as the creature's `tears_days` (the deer 0.5, the boar and
  the wolf 0.25, the bear 0.0125). Then it is out, on the side away from people, and runs. A pit filled up under it lets it out too.
- **Meanwhile** (`_held_step`) its state is `pit` or `held`: it treads about the bottom or tugs at the rope, oftener with somebody near, and
  one that bites strikes whoever is within `HELD_REACH`, wound up in plain sight ([strikes.md](strikes.md)). No beast hunts it.
- **After it** a cover is broken: a new one laid over the same pit replaces it. A snare is set again by laying bait into it, or by a hand
  in it.
- **Kept with the trap** (`held`: kind, tint, health, until; checked by `Placed.held_of`), so it is saved, and gone with its land it stands there again
  when somebody comes back (`_put_back`). Far from everybody a baited trap catches by the days, `trap_days` on average (`step_far_traps`, `catch_far`). A
  client is told only `sprung`, never who is in it.

**Drawing.** A sprung trap is its model `<model>_sprung` (`Props._prop_of`), going off with dust and a crack (`_go_off`). A beast in a pit is drawn from the front
(`Creatures._in_pit`): the rim hides its long side. The rope from the stem (`Placed.rope_from`) to the leg is `src/client/game/trap_ropes.gd`, looked for
among the caught ones within its reach; the caught one keeps to the east or the west of the stem, where the rope is in sight.

**Test.** `tests/unit/beasts/wildlife_traps_test.gd`.
