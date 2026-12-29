# Work that goes on by itself

A page of the system [interaction.md](../interaction.md): the lock on the action button, what the body sees to by itself,
following a player. The user's ask of 2026-12-23, picks of 2026-12-25: every automation offered but walking on with no
finger on the stick, each with a switch of its own and one switch for all.

All of it is the client's own: each blow, cast and bandage is asked of the server as a tap's is, the body walks as
`TapWalk` walks it, and nothing is new in the protocol, so the server sees a player at work and trusts no one more.

## The switches

«Settings → Game», the section «[work_by_itself]» (`SettingsMenu._work_rows`; `Settings.WORKS`, with «Everything at once» over
them: `works_on`, `set_works`). What uses nothing up is on by default, what does is off.

| Setting | Default | What it does |
|---|---|---|
| `work_lock` | on | the lock itself: trees, ore, berries, any other work where the body stands |
| `work_quarry` | on | ground is dug as a quarry, level by level |
| `work_plants` | on | from plant to plant, mowing too |
| `work_seeds` | on | a seed of the bag goes in beside the stump |
| `work_fish` | on | the rod is cast again; sand is panned on |
| `auto_sharpen` | off | a worn tool is sharpened with a whetstone of the bag |
| `auto_torch` | off | a light goes into the free hand in the dark |
| `auto_bandage` | off | a wound is bound up out of a fight |
| `follow_player` | on | «Follow» in another player's menu |

The four of the lock's works are faded while the lock is off. One turned off while the lock is at that work opens it.

## The lock

`src/client/input/work/work_lock.gd` (`WorkLock`, `Controls.work_lock`), a chain: `work_base.gd` (what of the land it takes, tools, what stops
it, rest) ← `work_haul.gd` (what fell, the bag, the chest) ← `work_dig.gd` (ore, the quarry, the way out of a pit) ← `work_field.gd`
(plants, seeds, fishing) ← `work_lock.gd` (the work it is at, a frame of it). `work_search.gd` (`WorkSearch`) finds the nearest
tree, bush and ore and how high a body climbs out of a pit.

- **Shutting it.** The button held and pulled down (`TouchButton.pulled`; a PC's key L, `toggle`). `at_work` tells the work: what
  the thing in the hand struck last (`Controls.last_works`: a cell dug is told by its middle, ground mown by its top), else the
  nearest it is for within `BESIDE` cells, else what is before the body (`_before`). Any other of `HOLDS` goes on where the body
  stands, as under a finger held down (`HOLD`), and so does a work whose switch is off.
- **A frame** (`step`): nothing while the stick or the keys push the body (then on from where it is); else what is next (`_next`), the
  way there (`_go`, `TapWalk.start`), the blow (`_work`). What was not reached or not done in `VAIN` blows is left alone (`_skip`).
- **What it leaves alone:** all over `ROUND` (60) cells from where the lock was shut, and in any claim but the one it was shut
  in (one's own garden too); young trees, trunks with a cup on them.
- **What fell** is walked to for the pickup to take it, after the pickup's settings (`_fallen`).
- **A full bag** goes to the nearest chest of one's own within `CHEST_FAR` cells with room for it: what the work brought goes
  into the chests there, each thing to its like (`Protocol.BAG_SPREAD`), what the bag held before and the favourites its lock keeps stay in it. The
  way is looked for farther round (`wide`), and gone back by, and to the chest again, as it is known (`TapWalk.trod`, `along`;
  not when it began elsewhere, the stick having led the body off: `_way_back`). With no such chest the lock opens.
- **It opens by itself**, with a word why: nothing left, no tool, no room, a wound, a beast near, nightfall (as `MarkerWalk`; not at
  nightfall while `auto_torch` has a light to take). Tired out, the body rests till `REST_TO` of its strength. A press of the button
  opens it and does nothing else.

What each work takes next:

- **Trees:** the nearest the axe fells. With `work_seeds` a seed of the bag is planted beside the stump first (`_seed_by`: one of the
  tree's own kind before any other, on the lattice trees grow on, not a favourite of the bag).
- **Ore:** a vein level by level, all that shows first, then what that laid bare, then the next vein. Only ore a player could see
  counts (`WorkSearch.seen`): the client's copy of the world holds what is under the ground too.
- **Berries:** the nearest bush with ripe ones.
- **The quarry** (`_begin_quarry`): a square of `HALF` × 2 + 1 (11) columns round the cell struck first, level by level, the nearest cell of the
  highest layer first. Begun in a slope it takes all that stands over the feet (`RISES` levels) and leaves even ground; begun in the
  ground, `DEEP` levels under them too; begun under rock or a roof, a hall `HALL` cells high. A shovel or bare hands dig down to the rock, a pickaxe
  through it. Not dug: what was built, laid or sown, what something grows, stands or hangs on, what would let
  water in (`flood_cells`) or open a cave (`_firm`). Its edge is drawn on the ground (`rim`, `Cursor.show_site`) while the finger pulls
  the lock down and as long as it is dug.
- **Plants** (`_begin_plants`): those that give what the first one does (`what_of`), found column by column in rings round the
  body for `AHEAD_USEC` a frame (`_look_for_plants`), so the body seldom waits. The hand takes a flower or a mushroom before grass,
  a scythe the other way round. Low grass, crops and what somebody sowed are left.
- **Fishing** (`_fish`): the line goes where it lay before, is pulled out once a bite is felt (`BITE_FELT`) and cast again; it ends with no
  bait left (when there was some), or `CASTS` casts with nothing. Panning goes on as `HOLD`.

**The way out of a pit.** A pit is always left with steps out of it (`_leaves_a_way`, `WorkSearch.climbs_to`): a cell whose digging would shut the body
in stays, tried once more at its layer's end; the quarry's steps are planned along its far side (`_is_step`). The walk about it is `careful`:
no drop it could not climb back. Wild ground dug turns into slopes, steeper between two columns than a step may be:
`TapWalk._up_slope` walks them in quarters of a cell, as the body does.

**On the button:** [hud.md](../ui/hud.md) «The lock on the action button».

## What the body sees to by itself

`src/client/input/work/self_care.gd` (`SelfCare`, `Controls.self_care`) looks round every `LOOK_EVERY` seconds, with the lock or without it, and does one
thing at a time, asked as the bag's own buttons ask:

- the whetstone (`dull`): the tool nearest to breaking with `WORN` (a fifth) of its strokes left or less, between two blows
  (`Protocol.SHARPEN`);
- the light: `DARK_FOR` seconds of darkness (`_dark`: how bright a torch would burn there, `Sky.darkness`; a night under a
  high moon is light enough, by a fire or a lamp it is light, a cave is dark by day), and the light of the bag that reaches farthest goes into
  the hand not in use, if it is empty; it is put away `LIGHT_FOR` seconds after it gets light. One the player took is theirs;
- the bandage (`medicine`): `CALM` seconds after the last wound, with no beast that means to bite within `BEAST_NEAR` cells; the
  strongest medicine that goes for nothing in no part, or any with little health left.

## Following a player

`src/client/input/pilot/follow_walk.gd` (`FollowWalk`, extends `marker_walk.gd`, the instance `Controls.tap_walk`): «Follow» on the
menu of a player tapped (`PersonMenu`) → `follow(id, name)`. The body goes in their steps (`_note`: their trail), stands within `KEEP` cells of
them and sets out at `AWAY`, slower as it comes up. The HUD's `walk_panel.gd` says after whom, its cross stops it, and so do the stick, a
jump, a tap, a wound and a beast that means to bite; not nightfall, nor a herd they pass: they lead. It ends when they are out of
sight for `LOST` seconds, or there is no way to them: `FAILS` tries in a row, or `VAIN` seconds with no headway.

## Tests

`work_lock_test.gd` (what is next, the ways between, the chest, the work the button is at), `work_field_test.gd` (the lock played with the real rules on a
small land: the quarry in the ground, in a slope and under a roof, plants, seeds, fishing, the switches), `self_care_test.gd` (the
care and following), `save_test.gd` (`_work_lock`, `_work_by_itself`: in the game), `server_test.gd` (`_run_follow`: two players).
