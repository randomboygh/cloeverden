# Rights and protection (Т3 and after)

Part of [Teams and territory](../territory.md). Rights, protection, the post, colour, the tab, the map.

**How it is built (Т3: rights and protection)**
- The owner of a claim decides what their team and the others may do, at once on all their land:
  `Territory.rights` {player: [the team's mask, the others' mask]}, the bits `ACTIONS` (walk, build and break,
  open doors, take from chests, gather the harvest, touch beasts, hit beasts, hit players; the words —
  `TITLES`). By default the team may do everything (`TEAM_DEFAULT`), the others only walk
  (`OTHERS_DEFAULT`). The owner may do everything themselves; outside claims everything may be done.
  `allowed(claim, id, action)`, `may(who, cell, action)` (with a word to the player), `set_rights`. Stored
  with the land (`to_dict`), comes to the client in `claims`.
- Where it is asked: `WorldActions` (`territory`, `_may`, `_allowed`): digging (`dig`), placing blocks
  (`place_at`), planting (`plant_at`) — «build»; chopping a tree (`chop`), gathering from a tree and a shrub
  (`gather`), mowing (`mow`) — «harvest»; a blow and a shot at a beast (`_wound`) — «hit beasts». `Placed`:
  placing and taking a thing, placing a light — «build»; `Requests`: taking a campfire apart — «build»,
  opening a chest (`_bag`, `Placed.may_open`; the client asks `Land.may_open`) — «chests», but a thing whose item is `open_to_all` (the box for travellers, `tools:travel_box`, queue 2о item 1) anyone opens and crafts from (`Placed.chests_near`), whatever the owner allows; a station in a claim crafts only for those with «chests»
  (`Placed.stations_near` with `who`, `Workshop.stations`; the owner's pick, audit GAME-114); a door opened by a
  tap (`Placed.swing`) or by walking into it (`Placed.walk_open`) — «doors»; the sleep button, a bed and a seat
  put a body only where it may open the doors and no wall stands between (`Placed.reaches`). Walking: `Territory.step_walk` from `Session.step_players` returns the
  player to where they last stood on land where they may walk. Blows at players are asked by `Fights` (Т5,
  below); tame beasts — the code that will introduce them.
- A thing set down is asked about at every cell it fills, not at the corner it is named by: a door in the wall on a
  claim's western or northern border has its corner in the neighbour's land (`Placed.lets(who, e, action)`, `stands_on`,
  `Territory.cell_of`: the first of those cells in another's claim). Setting one down or moving it takes the right at each
  cell it will fill and at its corner (`_may_stand`), so nothing of it hangs over a border. For a ghost thing of a
  blueprint the same is `Plans.lets_thing`; the client asks `Land.may_build_on` (by `Land.allowed`, which counts the claims
  of the player's team as the team's: the client's copy of the land knows no teams).
- On a server the land by the start is built on and dug by nobody and its camp taken by nobody, whoever holds a claim
  there (`Territory.may`, `Placed.lets`; the owners' rights alone are `Territory.owner_lets`):
  [respawn-pvp.md](respawn-pvp.md), the peaceful circle.
- The request `land_rights` [the team's mask, the others' mask]. The caption on entering another's land lists
  what may be done there (`Land.may_here`).

**How it is built (after Т3: the post, colour, the «Land» tab, the map)**
- There is no button with a flag any more: marking is turned on and off by a press on one's own boundary post
  (`Hud.open_prop` → `Hud.tap_post` → `Land.tap_post`) or in the column of its first 2×2 square
  from the ground to the post's height, if the world does not block it (`Controls._on_post_square`:
  `Land.is_post_square` by the cell and `Land.hits_post_square` by a ray; in `Controls.marks_land` and
  `_start_paint`). A thing there that answers a tap itself (a chest, a door, a thing on the ground:
  `Gathering.answers`) goes before the marking's start; while marking, all of the square ends it. A post just placed turns it on at once, but only if the player has just asked to place it
  themselves (`Land.expect_post` from `Props.put_from_bag` and build mode, 10 s; `Land.take_claims`: a new own
  claim at this time): a post that the server tells about at login or reconnection does not turn marking on.
  The caption — `Hud._on_painting_toggled`. On another's post — a caption with the name. While marking goes
  on, above the minimap «taken/can» is written in the land's colour (`Minimap.set_note`).
- The borders of one's own land in the world are seen only in marking, of another's — only while one stands on
  it (`land_view.gd`, `Land.here`). On the map and the minimap (`Minimap.draw_land`, also called by
  `map_view.gd`) the land is painted in the owner's colour: one's own always, another's — where the map is
  explored (`has_chunk`), on a server as the player saw it last (`KnownLand`, [server.md](../network/server.md) «The far
  land»).
- The land's colour: the owner chooses one of `Territory.COLORS` (8) — `colors` {player: number}, `color_of`,
  `set_color`, the request `land_color` [number]; stored with the land, comes to the client as the sixth field
  of `claims`. The colours themselves are `UiStyle.LAND_COLORS`; the «can» buttons are painted by them too
  (`UiStyle.tint`).
- The rights are the tab «Land» of the inventory window (`src/client/ui/people/land_page.gd`,
  `InventoryWindow`), seen only while the player stands on marked land (`Land.changed`), or opened from the card of one's
  own post («Права и цвет земли», `InventoryWindow.show_land`, `LandPage.asked` and `claim` until the window closes), then
  of that post's land wherever the player stands. On one's own (no
  title): the land's state (`_state`, decision 245: «Your home» or «Your land», for how many real days it is guarded
  without its owners, the posts and the plots held of those allowed, who of the team lives there, and in amber what
  a bed set down here would give); a row per action with «can» / «cannot» for the team and the others, at the bottom a
  row of colours. On a wide screen the state and the colours stand left of the rights (`set_side`, the user's pick
  2026-12-23). The captions that lead to it: marking finished with no home yet says that a bed makes one, and a bed
  that did tells how long the home stands (`HudMenus._on_painting_toggled`, `_on_settled`);
  «Take the post» — a button in the window's head by the cross (`head_buttons`, as at a chest; `prop_take` of
  the centre, one must stand near). For a member of the owner's team — the same rows with no pressing; on
  another's — the land's name and what may be done there. The rows of the tabs «Land» and «Team» keep off the
  edges, as in the settings (`UiStyle.inset`, `BAR_GAP`).
