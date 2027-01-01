# Living hedges

Backlog 2ад line 13, decision 409; the user's picks of 2026-12-30: the small leaves trimmed even in the wild bush's own colours,
three bushes, three heights, six forms, shears for the whole hedge or one bush, overgrown to look at only.

| What | Where |
|---|---|
| The rules: growth, how overgrown, how solid, trimming | `src/shared/game/placed/hedges.gd` (`Hedges`, statics for both sides) |
| Joined to fences, `fence_at`, solid as it grows (`grow_hedges`, once a day) | `placed_store.gd` |
| The request `hedge_trim` (paced) | `protocol.gd`, `src/server/requests_things.gd` |
| The cards of a cell | `src/client/view/models/hedge_model.gd` (`HedgeModel`) |
| The hedges of a chunk in one mesh | `src/client/game/hedge_view.gd` (`HedgeView`, `Props.hedges`) |
| The tap, the window | `Gathering._tap_hedge`, `src/client/ui/things/hedge_window.gd` |
| Things | `content/plants/hedge` |
| Tests | `run_tests -- hedges security request_fuzz`; shots `hedges-*` |

## Rules

An item with `hedge` (the bush it is of) and `fence` is a piece of hedge. It is planted in the build mode in a line or a square
as a fence is, only in soil (`Ivy.earth`), and joins the fences beside it; a wicket or a gate is set into it as into a fence. Its
record holds the day it was planted (`set_day`) and in `text` "<form>|<height>|<day last trimmed>", "" while nobody chose a form
(flat, as high as a fence). All else is worked out from these and the day on both sides, nothing is told as it grows:

- it grows up in `hedge.grows` days (3) and is solid as high as it stands, `TOP` (two cells) at most; a low one is jumped over;
- `hedge.shags` days (3) after it grew up or was trimmed it is a little shaggy, after twice as many overgrown. Looks only: it does
  not die, spread or decay (`Decay.decays_thing`).

`Hedges.trim` needs shears in the hand and the «build» right. One hedge is all the bushes joined side by side, a level up or
down too, at most `WHOLE_MOST` of them; those on another's land and those with no room over them for a higher form are left. An
overgrown bush gives its `hedge.gives` every second time, a shaggy one every fourth; the shears wear one swing for four bushes.
A tap on an overgrown one with a form chosen trims the whole at once, each to its own form; any other tap with shears opens the
window. A piece taken up forgets its form.

## Drawing

`HedgeModel.spec` says what a cell looks like (form, height, how shaggy, how high its neighbours stand, where it is along the
waves); equal ones share one set of cards. The cards are clumps of the bush `hedge.leaf` over the faces of a box with the ramp of
the bush `hedge`, laid into a `TreeVolumes.PairJob` with that bush's year: the light, the autumn, the bare twigs, the berries
and the snow are those of `tree_volume.gdshader`. The spheroid the cards take their shade from is larger than the cell, else each
cell would be dark on its far side. The bushes' autumn hue goes smoothly over the land (`own_hue`), so a long hedge has no
seams. The flowers (`hedge.flower`, the first part of summer) are voxels over the leaves; the berries are not shown meanwhile.
A chunk's hedges are drawn anew in `BUDGET` microseconds a frame when one of them or of its neighbours changes, on a day
one of them grows or gets shaggier, and as the leaves come and go.
