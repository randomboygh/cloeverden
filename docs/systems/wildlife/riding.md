# Riding: the horse

Part of [Beasts](../wildlife.md). How a tame horse is saddled, ridden and loaded (backlog 2х.13, decision 239).

**Purpose.** Late in the game the ways are long: a horse of one's own goes them faster than one's feet, does not tire its
rider and bears a second bag. The horse itself is a kept animal like the cow ([yard.md](yard.md)): it is tamed by hand, eats,
drinks, sleeps under a roof and has foals of six coats; only riding is code.

**Files.** `src/shared/game/riding.gd` (`Riding`, `session.riding`: who rides what, the pace, the strength, the bags, the end of
a ride), `src/shared/game/tack.gd` (`Tack`: what the animal wears, put on, taken off, saved), `actions_tame.gd` (the asking of
the animal), `Character.steed…`, `steed_pace`, `load_pace` (`character_hazards.gd`), `src/client/game/horseback.gd`
(`Horseback`: the player's own gallop, the horses under their riders, their hooves), `Creatures.astride` (the picture),
`Player.seat` (the figure astride), `RemoteWildlife.take_pack`, `stores_near` (the bags in the bag's window).

**The tack.** A saddle (an item's `saddle`) in the hand goes on a tame animal whose species `rides`, saddlebags (`pack_slots`)
on the saddle: the action button or a tap, `tend` [id, "hand"], as feeding. The animal's card takes them off again, the bags
first ("unsaddle"), with all they hold. Both are slots of a bag kept with the animal (`Animal.saddle`, `bag_slot`), the bags' things
an `Inventory` of its own (`Animal.bags`), into which neither laden chests nor boats go.

**The ride.** The owner and their team get on (`tend` [id, "mount"], the action button before a saddled one, the card), one at a time.
From then on the animal is where its rider's body is (`Riding.step`; `Wildlife.update` leaves it alone), and that body goes at
`Character.load_pace`: `ride_walk` 1.3 of a walker's pace, `ride_run` 1.7 at a gallop. What the rider bears does not slow it.

- **Strength.** `Animal.breath`, 0..1: `ride_wind` 40 s of a gallop, back in `REST` 60 s of walking, twice as fast standing. The
  server judges the pace by the way covered over `SPAN`; a horse spent below `GRACE` only walks till `FRESH` 0.3 of it is
  back. The rider's stamina is not touched.
- **The gallop** is the client's: the stick pushed to its end for `GALLOP_AFTER` 0.6 s, never while swimming. It counts the strength down
  between the server's words and stops a moment before the server would hold it.
- **The load.** The bags slow the gallop by up to `cargo_slow` at `cargo_full` kg, never below the walk.
- **From the saddle** one eats, drinks from the hand, lights the way and opens the bags. `Requests` refuses what is `PACED` or in
  `HANDS`, so no work and no fight; what is in `PARTS` (sitting, lying down, boarding) gets one off first.
- **The end.** The action button (`ride_off`), beside the animal where there is room (`_stands`); by itself with the rider's death,
  sleep, a ladder, a vessel, a leap, their leaving, and the animal's death. It then waits where it was left (`stay`).
- **A dead one's things** (the saddle, the bags, all they held) fall where it stood.

**The network** (version 38). `ride` [id, kind, strength in twentieths, spent, the share of the gallop its load leaves] to the rider;
the last field of `people` is the animal the other player rides; `tame` tells what an animal wears; `pack` [id, the bags] goes only to
those who keep it. In the requests of a bag its bags are "a" and its id (`Riding.bags` asks who, and how near). A horse whose
rider is only a shape in the dark is not told of at all (`PlayerLink._with_unknown`).

**The drawing.** From the side the horse goes by its own walk and run; from the front and the back it has columns of its own
(`ridden`), as the rider hides its back. From the front its head is drawn once more over the rider: the side's row of
those columns holds the head alone. The saddle and the bags are a sheet of their own (`tack`), one for all coats, laid over the
horse a hair nearer the camera (`TACK_LIFT` < `Player.SEAT_LIFT` < `HEAD_LIFT`). The figure sits `seat_up` pixels up and goes with the
frames of the steps (`seat_walk`, `seat_run`). The strength is a tile of the state's panel (`steed`), amber while spent.

**Saving.** With the tame ones (`Tack.to_data`): the saddle, the bags with what they hold, the strength. Who rides is not saved.

**Another beast to ride** is data: `rides`, `ride_walk`, `ride_run`, `ride_wind`, and for the picture `ridden`, `tack`, `seat_up`,
`seat_back`, `seat_walk`, `seat_run`.

**Tests.** `tests/unit/riding_test.gd`, `security_test.gd` (`_test_requests_ride`).
