# Thanks for another's building

Part of [Teams and territory](../territory.md). «Спасибо»: who may thank whom, what the builder is told, the sheet (decision 401).

- **What it is.** A thing's card (`ThingCard`, a finger held on it) has the button «Say thanks» where another player set it down
  (`by`): a bench, a box for travellers, a lamp, a fire. Not on one's own, on nobody's, on a boundary post nor on a trap
  (`Thanks.may`). The player bows with a heart over the head (`Gestures.THANKS`, never asked for by a client). It gives
  nothing: no points, no things.
- **Bridges.** A block does not know who laid it, so a bridge is thanked for by what stands on it, its railing, a lamp, a sign:
  the button then says «for the bridge», and so does the builder's sheet (`Thanks.on_bridge`: a deck under the thing, and
  within `OVER_WATER` 8 cells under that water with only air between). A bare deck has nobody to thank (the user's pick 2026-12-29).
- **Once for a place.** One player thanks another once for all that stands within `NEAR` 16 cells of what they thanked for
  (`Thanks.say`, `one_place`); the button is then grey, «You have said thanks». `KEPT` 50 thanks are kept for a builder, `MOST`
  2000 in the world, the oldest go; how many a builder had in all is counted apart (`counts`).
- **The protocol.** `thank` [cell] asks (in the hand's reach, `Requests._near`; `SPARING`). `thanks` tells a player on joining and when it changes
  what was said to them and not shown yet, what they thanked for themselves and their count (`Thanks.view`). Their game says
  `thanks_read` [number] once it was shown, so thanks told to a game that closed at once come again.
- **The client** (`src/client/game/thanks.gd`, `game.thanks`): what comes with the entry, or more than `TOASTS` 3 at once, waits for a
  sheet in the line of the entry's cards (`EntryCards.THANKS`, after the server's card; `ThanksCard`): a row for each kind of
  thing with the names, the newest first. One said while the builder plays is a toast. Those of a hidden player are not shown.
- **Saved** in `world.json` as `thanks` (`to_saved`), in single player too: a world let to guests shows them when it is opened alone.
  `OwnPlayer.renumber` changes the players' numbers in it.
- **Tests**: `tests/unit/people/thanks_test.gd`; `security_test` `_test_requests_thank`, `own_player_test`. Shots `thanks-bench`, `thanks-card`.
