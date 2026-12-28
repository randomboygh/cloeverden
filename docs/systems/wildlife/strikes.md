# How beasts strike

Part of [Beasts](../wildlife.md). `src/shared/game/beasts/wildlife_strikes.gd` (the blows) over `wildlife_pack.gd` (the pack) over
`wildlife_fight.gd` (whom they go for, [rules.md](rules.md)); `src/shared/game/player/dashes.gd`, `src/client/input/work/dash.gd` (the dash).
Backlog 2ав.2, decision 375; the look approved by the user from a film on 2026-12-28.

**Purpose.** Each kind has a blow of its own, made ready in plain sight: whoever steps out of its way in time is whole. How much a
bite takes is as it was (`bite`). One with `bite_ill` (the scorpion) gives that illness too, unless a shield took all of it, and is done after one bite.

- **A blow** goes `charge` (gets near) → `windup` (`windup` seconds, turned to its foe, the first `rears` attack frames) → `rush`
  or `bite` → `spent` (out of breath). Its way (`Animal.aim`) is fixed `LOCKS` 0.2 s before the wind-up ends, a little ahead of one
  who walks (`LEADS`). A blow it takes does not break these states off (`hurt`). The kind's `strike`:
  - `rush` (the boar, the bull, the billy goat): begun within `RUSH_FROM`; it paws the ground, then runs straight on, `RUSH_PAST` beyond the one it
    aimed at, and hits whoever is in its way once; what stops it stuns it (`STUNNED`).
  - `sweep` (the bear): rears up, coming on slowly till `SWEEP_STOPS` from its foe (it pushes nobody), and strikes all within
    `SWEEP_REACH` before it (`SWEEP_CONE`).
  - `leap` (the wolf): goes round the person at `RING` (`circle`) and leaps from there; of a flock one at a time (`_its_turn`).
  - `lunge` (the crocodile, the golden eagle): throws itself straight at the person from `POUNCE_FROM`, a leap with no going round. With `ambush` it gives no
    warning, gets at those in the water and at its edge and lets go of one who went off from it ([bog.md](bog.md)).
  - none: bites where it stands, `BITE_REACH` past both bodies.
- **A spear held out** (`_spear_set`): one who stands with a spear drawn for `SPEAR_SET` 0.35 s and turned to the beast stops a rush
  or a leap: the beast is stunned and wounded by three blows' worth (`ActionsFight.spit`, wear 3). Event `spitted`.
- **The pack in winter** (`wildlife_pack.gd`): `PACK_LEAST` 3 or more hungry wolves go for a healthy person too. The lead howls at
  dusk (`_step_howls`) and as they set out (event `howl`; words to those near), all go round for `STALK` 9 s at `STALK_RING`, then
  close in. By a campfire, in the water or in a shut room (`_guarded`) nobody is bitten: they walk round for `SIEGE` 45 s and go. The
  lead killed or run, the rest run too and hunt nobody for `ROUTED` 90 s (`_rout`).
- **The dash**: a push of the whole body, about three cells, for `Vitals.COSTS.dash` 12 strength, once in `EVERY` 0.6 s; it guards
  from nothing on the way. Asked for by the stick pushed twice the same way (or a walking key pressed twice), or by a button shown
  only with an enemy near (`Shield.enemy`): the setting `dash_by`, among the detailed ones of «Controls»; the key N works with
  either. The client pushes its own body at once, the server (`Protocol.DASH`) pays and pushes the body it checks the walk with.

**On the screen.** `Creatures._frame`: `windup` plays the `rears` frames (one with `warns` paws the ground over and over), `bite` the
rest of the attack over `WildlifeStrikes.blow_time`, `spent` stands. A rush throws up the ground (`FightFx._step_kicks`), a dash too.

**Tests.** `wildlife_strikes_test.gd`, `view_creatures_test.gd` (`_strike`), `wildlife_test.gd` (`attacks`), `security_test.gd`
(the request).
