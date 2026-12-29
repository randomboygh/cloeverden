# Names of the land

Part of [Territory](../territory.md). The first player to reach a mountain, a lake or an island may name it, for everyone
(queue 2аг item 9, decision 418).

- The forms: `src/shared/world/landforms.gd` (`Landforms`), found by the server from the generator alone (`lay_out_apart`,
  a point every `STEP` 4 cells), never from the built world. A mountain is ground `HIGH` 9 levels or more over the sea and
  joined, a lake is the generator's `LAKE`, an island is land with sea all round it; `LEAST` and `MOST` bound their points (a
  larger land is the mainland). `find(kind, cell)` answers a `Form`, null for none, or false while it is not known; `step(us)`
  goes on with it a little a tick. The form and its middle are the same from whichever point it was found.
- The rules: `src/shared/game/people/place_names.gd` (`PlaceNames`, `Session.place_names`, a step of `step_players`). Once a
  second it looks what each player is at (`here`): a mountain is reached on its highest ground, a lake from `BY_LAKE` points
  off, an island by standing on it; nothing under a roof or in a cave. `name_it` names only that, once; who gave the name mends
  it for `MEND_DAYS` 1 game day; `A_DAY` 3 names a game day; `take_off` is the server's host's (`Requests.may_host`, a lone
  player is one). A name is kept by its form's middle; when a mended generator moves the middle, by a middle that lies in the
  form (`find`). Saved with the world (`place_names` of its meta). A made world without a generator's layout has no forms.
- The protocol: requests `NAME_PLACE`, `UNNAME_PLACE` (in `SPARING`); events `PLACE_NAMES` (all on joining, then the changed
  ones) and `PLACE_HERE` (the player's own forms with their points, so the map tells at once whether a tapped spot lies in one).
- The client: `src/client/game/place_names.gd`. Coming to a named place says its name, reaching one without a name says so (once
  each until the game is left, a hint every `HINT_EVERY` s at most). On the whole map `src/client/ui/map/land_names.gd` writes a
  name under its kind's picture where the player has explored the form's middle (a teammate's piece counts) and the form is wide
  enough on the screen (`LEAST`); the minimap has none. The switch «Имена мест» of `MapLayers` hides them.
- Naming goes through a marker's window ([maps](../ui/maps-settings-debug.md)): «Кому видно: Всем». Its marker goes once the
  server has given the name, and a pin passes to the name (`PlaceNames.PIN`, `PointWay`).

Tests: `tests/unit/people/place_names_test.gd`, `security_test.gd` `_test_requests_names`, `ui_test.gd` `_test_map_draft`.
