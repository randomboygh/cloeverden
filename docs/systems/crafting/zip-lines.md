# Zip lines and the long rope

Backlog 2аг line 13, decision 401; the user's picks of 2026-12-29: three posts of one use, the rider hangs by the hands, the
rope tied by walking over or carried by an arrow, down fast and up hand over hand, any player may ride.

## Overview

| What | Where |
|---|---|
| The line's geometry and a ride's pace, alike on both sides | `src/shared/game/placed/zip_line.gd` (`ZipLine`) |
| Tying, stringing, riding, taking off; the arrow come down | `src/shared/game/people/zips.gd` (`Zips`, a step of the session) |
| The posts' records (`zip`, `Placed.tie_line`), `posts` by their tips | `placed_kinds.gd`, `placed_store.gd`, `placed.gd` |
| The player's own ride and the end tied | `src/client/game/zip_ride.gd` (`main.zip`) |
| The ropes and the rollers drawn, their rattle | `src/client/game/zip_ropes.gd` (`Props.lines`) |
| Things | `content/tools/zip_line` (posts, rope), `rope_arrow`, `long_rope` |
| Tests | `run_tests -- zips ropes security request_fuzz` |

## Posts and the rope

An item with `zip_high` is a post: it holds the rope so many voxels over the ground over the middle of its square
(`ZipLine.tip`, whole voxels, so both ends name the same points). An item with `zip` is the rope: the most cells it spans (48).
A strung post's record has `zip`, the way in voxels to the other end's tip, in the save and in what the clients are told (far
land's records too); a rope tied or taken off sets the post down anew, its front turned along the rope where it has the room.
The rope itself is no thing: taken off, it is the shortest rope that spans the line. A post under a rope is neither taken up nor
moved; with a post gone the rope falls at the other one (`Zips._fall`, looked for every `LOOK_EVERY` s).

With the rope in the hand in use a tap on a post (`ZIP_TAP` [key]) ties its end there (`Zips.tied`, not saved; drawn to the
player's hand), a tap on another strings it, a tap on the same unties it. Both ends need the right to build, a clear way
(`ZipLine.clear`: no solid cell at the rope as it hangs laden, but crowns and the ground it lies on) and the length. Tied, it
comes off once its owner is farther than the rope is long. `ZIP_TAKE` [key] (the post's menu) puts it into the bag, never while
somebody rides.

**The rope arrow** (`sticks_as`) is shot by a bow while the other hand holds it and an end is tied (`ActionsFight.shoot`,
`_rope_shots`): it hits nobody and lands where it was aimed, within the bow's spread and reach. There `Zips.stuck` stands it up as
its `sticks_as`, a post of its own, if the ground is firm, the way clear and the rope long enough; else the arrow and the rope lie
there and have to be walked to.

## Riding

A tap on a strung post rides (`Zips.ride`), one player at a time: `who.zip` = {from, to, d (cells gone), v, long}. From a slope of
`GLIDE_FROM` down it goes by itself, up to `GLIDE_PACE` (three walks), braking before the end; on the level and up to
`CLIMB_MOST` hand over hand at `HANDS_PACE`, slower than a walk; steeper it only goes down. The server puts the rider where the
line has them each step (`Character.carry_to`; their game's claims are dropped, a friend on the back goes along by `Carries`), the
client works out the same by `ZipLine.step` between the server's words (`ZIP` [[tip], [from, to, d]]). At the end they stand by the
post. A jump or the action button lets go (`ZIP_OFF`): they fall as from any height. While they ride requests of the hands are
refused, `PARTS` let go. Others see it by the flag `ZIPPING` and hang the figure on the nearest line (`ZipRopes.hold`).

The figure hangs by one frame of its dances (`dance_hang` in `player.yaml`), built as the ride begins; for the moment before it is
there the reaching hand shows. Its feet are drawn `HANG_PIXELS` under the rope at any tilt (`Player._hung`). The cut that opens the
earth before the player stays shut on a rope (`StreamerCut._on_a_rope`), else the mountain would come and go under the rider.

## The long rope

`tools:long_rope` is a rope with a hook ([stations-size.md](stations-size.md)) of 16 cells with `rope.down`: hung only from the edge one
stands at (a level over or under the feet too), never thrown up. Down it the body slides `Body.SLIDE` times as fast as it
climbs (`WorldData.slides`).
