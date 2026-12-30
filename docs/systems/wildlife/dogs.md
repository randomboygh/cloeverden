# Dogs raised from a wolf's pup

- `src/shared/game/beasts/wildlife_dog.gd` (`WildlifeDog`, a part of the chain of `wildlife.gd`): all a dog does; `src/shared/game/beasts/dogs.gd` (`Dogs`):
  who is one, what a save keeps.
- `src/shared/game/hands/actions_tame.gd`: taking the pup (`pup_near`), the ask `search`, feeding a wounded one.
- `content/animals/dog/` (the bundle joins begun worlds); tests `tests/unit/beasts/dog_test.gd`, `security_test.gd` (another's dog).

A dog is any tame walker whose species has `heals_days`; the rest are fields of its own ([data.md](data.md)), so another such beast
is data. Decision 375, line 7 of queue 2ав; the user's picks of 2026-12-28 are marked «pick». Trust, the name and the card are those of
every tame animal ([bonds.md](bonds.md)), pups at home those of the yard ([yard.md](yard.md)).

- **The pup** (pick: carried off, not fed into trust). By a wolves' lair or a mother with her young the button is «Pick up the pup»; the pup
  goes into the bag as the thing `live_pup`, and the whole family goes for who has it for `ROBBED` seconds (`rob`). Let out it is
  its owner's. Which of the three looks it has (pick: laika, hanging ears, shepherd) falls by chance, the coat stays the pup's. It
  grows up in `grows_days` well kept days.
- **Goes along** (`_heel`). It trots by its owner, sits down when they stand (`SITS_AFTER`), runs after them, and comes to them by itself when it
and nobody sees it. It flees from nobody.
  Stopped by a fence or a wall it goes round by an open gate or door (`_round_to`, `DogWay`, looked for a few cells a tick from the
  dog outwards); with none it looks again every `LOOKS_AGAIN` seconds.
- **Fights for them** (pick; `_dog_fights`). It goes for a beast that is at its owner or their other dogs, or that comes for a tame one,
  within `guards` of its owner. No heavier than it `dares`, the beast is bitten and turns on the dog; round a heavier one the dog runs
  barking, and the beast minds it instead of its owner. One that runs away is seen off only as far as `guards`. A hungry dog does not fight.
  A beast fights a dog by the same strikes as a person ([strikes.md](strikes.md)); `Animal.foe` is either.
- **Guards the yard.** Told to stay, it guards round that spot: the fox and the wolf that `raid` are driven off, strangers are barked at and
  never bitten.
- **Warns.** It barks once at a beast that goes for people near its owner: the mark is the raven's ([companions.md](companions.md)).
- **Searches** (pick: a button on its card; `seek`). It takes the trail of the nearest wild beast with a `track` within `searches`, leads its
  owner, waits for them when they fall behind, and barks when the beast is near. Hungry, wounded or with nothing about, it says so.
- **Drives the herd home** (backlog 2аг line 20; the user's picks 1А–4А of 2026-12-30; `wildlife_drive.gd`, a button on its card and in its
  menu: the ask `drive`). It takes its owner's kept animals within `drives` of it, following or grazing, but the ridden, those in the
  shafts or on eggs, cats and dogs; each goes to where it last lived by a feeder, a nest or a coop (`Animal.lived_at`, set by
  `Yard._look`, saved; none known: beside the nearest feeder, `Yard.home_of_kept`) and is told to stay there. The dog runs round behind the
  last one, barks and weaves; those ahead go slower, one that stops for a mouthful is fetched.
  - The ways are one search a yard, from the yard outwards (`DriveWay`), each animal walking its own `Lane` over it. A shut wicket or
    gate of theirs counts as open (`WayIn.pushes`, `gate_on`): the dog runs ahead and pushes it. Doors of houses and others' gates are
    walls. At a gate they go one at a time and do not jostle (`Animal.squeezes`); behind the last it swings to (`Gates.behind`).
  - It ends with all home, after `DRIVE_TIME`, `DRIVE_STALLS` seconds without a step nearer home, the dog beaten or called, or who sent it
    gone: those not home stay where they stand. Seen by nobody, they are home at once. A save in between has them stay where they are.
    Hungry or wounded it does not go. Test: `tests/unit/beasts/drive_test.gd`.
- **Brings the kill** (`felled`, `_fetches`). A body no heavier than `fetches` is carried to its owner's feet; by a heavier one it sits and barks.
  What is in its mouth is `Animal.carries`, told by `TAME`, drawn by its `fetching` frames and the species' `tack` sheet.
- **Beaten** (pick: it does not die). It lies where it fell for `heals_days`, a feeding takes a quarter off (`FED_HEALS`), then gets up whole. A
  blow of its owner costs trust. A red cross stands over it.

The bitten one flinches and loses tufts by the event `SPITTED`. A save has `lies`, `hurt`, `carries` (`Dogs.to_data`).
