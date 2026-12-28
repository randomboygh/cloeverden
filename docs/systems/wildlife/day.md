# The day of a beast

Part of [Beasts](../wildlife.md). `src/shared/game/beasts/wildlife_day.gd`, a part of the chain between the coming to food and the homes.

**Purpose.** Hunger, water, rest and the weather give a beast's day a shape a player can learn, and a wary one shows that it has
noticed somebody before it runs. The rules are one for all walkers; a kind differs by its data (`hunger_days`, `waters`, `naps`,
`graze`: [data.md](data.md)).

- **Hunger** (`_live`, every step): from fed to ravenous in `hunger_days` (1) days of the game's clock, no slower than in
  `LONGEST_DAY` 2 hours (with the real time on). So a hunter hunts (over 0.5) once or twice a day. What eats plants grows less hungry
  as it stands (`GRAZES`); one that also eats meat (the bear, the crow) not so fast that it never hunts (`OMNIVORE_GRAZES`), and it is
  never hungrier than `OMNIVORE_MOST` 0.65, under `BOLD_HUNGER`: a bear does not hunt people.
- **A day** (`_day`, once nothing threatens and there is nothing to hunt; walkers alone, neither flyers nor swimmers): the lead of a
  flock, or one alone, decides, its mates within `FLOCK_GAP` do the same (`_with_lead`).
  - **To the water** (`_goes_to_water`): thirst goes from 0 to 1 in `DRINK_DAYS`; past `THIRSTY` it goes at dawn and at dusk
    (`Clock.day_part`), at 1 at any hour. The nearest low bank (`LOW_BANK`, no cliff) of fresh open water is looked for once, along `WATER_WAYS` rays within
    `WATER_REACH` 48 cells (`_water_near`); stopped on the way it steps aside, and after `WATER_WALK` s gives up. State `drink` for
    `DRINKS` s. Where there is no water it does without.
  - **Rain** (`_hides_from_rain`): from `RAIN_HIDES` on it stands under the nearest crown within `COVER_REACH`, unless very hungry.
  - **Lying up** (`_lies_up`, state `rest`): a hunter less hungry than `SATED`, a plant eater of the day at noon for `naps` of a day.
  - **In winter** a flock keeps closer (`HUDDLE`, `_follow`). Before a storm the beasts call seldom (`Voices.HUSH`).
- **Looking up** (`_alerted`, state `alert`): a person within `ALERT` 1.5 times the distance they would frighten it from
  (`Wildlife.notice`, which itself is as it was), or a beast that is a threat, not hunting, farther than `ALERT_FAR` of its sight,
  makes a wary one stop, its head up, turned to them. Who does not move for `ALERT_CALM` 3 s is let be, and for `EASED` 8 s more. One
  who goes on quietly while it looks is noticed `ALERT_NOTICE` 1.25 times farther off. Not on the hunt, at a meal, up a tree, nor fish.
- **A limp** (`Animal.limps`, `_see_limp`): a wild one with half its health or less goes at `LIMP` 0.6 of its speed, till it mends
  (`MEND_DAYS` 2 for the whole of it). No blood (the user's pick). Everybody, with no skill of hunting, reads its way from where it was
  lamed (`BeastWays.limped`, `BeastWay.hurt_from`), at most `BeastWay.LIMPING` points of it: [trails.md](trails.md). The client is told by the event
  `limp`.

**On the screen** (`Creatures._frame`): `alert` is the standing frame, turned to the player if they are within its sight; `drink` the
frames the kind names in `graze`, else its idle ones; a limping one walks in its `limp` frames, or without them goes a pixel lower on every other step (`_on_bad_leg`).

**Test.** `tests/unit/beasts/wildlife_day_test.gd`; the event and the trail: `net_requests_test.gd` (`_test_requests_trail`).
