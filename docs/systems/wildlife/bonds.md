# Trust, names and natures of tame animals

`src/shared/game/beasts/bonds.gd` (`Bonds`, statics on `Wildlife.Animal`), decision 375, backlog 2ав line 6; the user's picks
1А 2А 3А of 2026-12-28. The rest of a kept animal's life: [yard.md](yard.md).

**A wild one** (`Animal.trust` 0..1, looked at once a second by `ActionsTame._step_trust`):

- A feeding from the hand gives 1 / its species' `tame_feeds` (`fed`); at the whole it is tame. This took the place of the
  counter of feedings, so `tame_feeds` is the most of them.
- One who stands or steps quietly (`Character.quiet`) within `CALM_NEAR` 3 units with no weapon in hand gives the whole in
  `CALM_TIME` 120 s, but no more than `CALM_MOST` half of it, and never the last of it. Running or a weapon there takes the
  whole in `FRIGHT_TIME` 60 s; a blow takes it at once (`struck`).
- The more it trusts, the nearer it lets people (`wary` in `Wildlife.notice`, up to 70 % nearer).

**A tame one** begins at 0 as one of `STEPS`: 0 «Tame», 0.15 «Trusts you», 0.45 «Friend», 1.0 «Inseparable».

- `live` (from `Yard._look`, only the days one of the owner's team is in the world): `DAY` 0.04 a well kept day, ×1.5 when
  stroked, × its nature's `trust`: the last step in some twenty days. Hunger takes `HUNGER` 0.1 a day, a blow `BLOW` 0.2. It
  never goes wild again. A treat out of the hand gives `TREAT` 0.02 once in half a day.
- What it gives: from «Trusts you» the whistle is heard ×1.5 as far (`hears`, the card asks it too); from «Friend» wool, milk
  and eggs grow ×1.1 as fast (`gives` in `Yard.pace_of`) and a horse gallops ×1.2 as long (`wind`).

**The nature** (`Animal.nature`): a record of the content kind `natures` (`content/core/data/natures.yaml`, `Natures`), six of
them: shares of what is usual for `trust`, `eats`, `gives`, `speed`, `wind`, `raids` (how readily the beast of the night picks
it, `Yard._picked`) and `warns` (its owner is told that a beast is coming, `Yard._uneasy`). A young one has a parent's
`INHERITS` 0.5 of the time.

**The name** (`Animal.name`) is given by chance when tamed or born, out of `NAMES` by the species' `sex` ("" any), none that
another of the owner's has. It is a key, so each player reads it in their own language; a player's own word is cut and cleaned
by `clean_name` (no brackets, so never a key). The request `name_animal` [id, text] (`ActionsTame.name_animal`): the owner's
team, within the voice's reach; an empty text gives another of the names. The messages about an animal say its name
(`called`).

**Kept.** `begin`, `born`, `grown` give and hand on all of it (`since_day`, `born`, `mother`, `father` too). The save has it
under `bond` (`to_data`); an animal of a save without it begins at «Trusts you» with a name and a nature given at the load. In
the bag it is the last part of the item's text (`to_text`); let out by another player it keeps its name, nature and
parents and trusts anew.

**Seen.** `Bonds.shown` is the last part of `Yard.shown` (`Protocol.TAME`), told of a wild one that trusts at all too
(`Yard.told_of`). A heart that fills up stands over such a one (`YardMarks`, `trust1`..`trust4`). The card (`AnimalCard`) shows
the picture in a frame, the name with a pencil (`NameWindow`), the kind, five hearts with the step's word, the nature, the days
with the owner and the parents.

**Tests.** `tests/unit/beasts/bonds_test.gd`; the card and the heart in `yard_view_test.gd`, the request in `net_requests_test.gd` and
`security_test.gd`.
