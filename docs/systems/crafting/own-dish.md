# A dish of anything

Part of [Crafting, stations and things on cells](../crafting.md). Up to four products go into the pot over a campfire or a
fireplace, whatever they are; the dish and what a bowl of it gives follow from them and are seen before it is cooked
(decision 401, line 5; no blind experiments, decision 202). It opens at Cooking 2, with the stews, for one who has a pot.

**The data.** `content/core/data/pot_kinds.yaml`: the kinds of products (meat, fish, egg, grain, mushroom, vegetable, berry,
milk, honey): how much more filling than raw a handful becomes (`food`), what it adds to each bowl (`heal`, `fortify`,
`wakes`, `warms`, `drink`), its `taste`, how a piece looks (`look`, `color`). An item is a product with

- `pot`: its kind; `pot.amount`: how many go in at once (a handful of grain is four);
- `pot.food`: what one is worth in the pot where its raw `food` does not say it (grain nobody eats raw);
- `pot.look`, `pot.color`: its piece in the bowl, where its kind's does not fit.

The dishes are items too (`content/tools/pot_dishes/`, `meal.made: true`). The first by `meal.rank` whose `meal.has` (kinds) and
`meal.tastes` are all in the pot is made: sweet with savoury is a strange brew (`meal.share` 0.6), meat with fish a solyanka, then
what is of meat, fish, grain, berries, milk, mushrooms, vegetables, eggs. `meal.bowls`, `meal.time`, `meal.level`, `meal.at`,
`meal.water` are its recipe. **A new food gets a `pot`** or it cannot be cooked so; the validator asks for a dish of any product
alone (`Dishes.check`).

**What a bowl gives** (`Dishes._item`): the sum of `food × pot.amount × the kind's food`, ×1.1 for each further kind, × the
dish's `meal.share`, by its bowls; golden health no more than 20. A ready recipe is usually more filling (the user's pick 2А),
and products equal to a recipe the character knows give that recipe's dish (3А, `PotCook.recipe`; a dye is never cooked so).

**A bowl's own id** (`src/shared/content/dishes.gd`). A slot keeps the dish's id and in its text the products, sorted, with
commas: equal bowls stack. Whoever needs the values of a bowl asks by its full id `<dish>#<products>`
(`Dishes.id_of(id, text)`): `Items.get_item` and `Crafting.get_recipe` know those, made when first asked for. By the plain id
it has the plain values of its record: enough to tell food from drink, not to tell how filling it is. A product gone from
the mods is left out of the text when it is read (`Inventory.read_text`).

**Cooking** (`src/shared/game/placed/pot_cook.gd`). The request `pot_cook` [cell, [ids]] is done by `PotCook.cook`: the
products come from the bag and the chests near, the pot hangs in a slot of the fire as any other work
([station-loads.md](station-loads.md)); it can be taken back whole, the points come when it is done and fade as one dish
whatever is in it (`Workshop.learn`). It is not remembered as what was made last.

**The window** (`src/client/ui/bag/station_pot.gd`, `StationPot`). Under the fire's own slots a strip «Pot»: four cells, an
arrow, the bowls. Things are moved as with any storage (the user, 2026-12-29): a tap chooses, the main button lays a handful in
or takes it out, a drag works both ways, and two taps while things are laid out by hand. What is laid in is only marked in the
window (`StationPot.bag`) and counted out of the bag's cells; it leaves the bag when the pot is put on the fire, so closing the
window loses nothing. The last cell chosen, the panel tells the water, the time and what a bowl gives, and the main button cooks.
While the strip is unfolded the main button lays products into the pot; folded, or by a drag onto the fire's slots, they roast.

**The look.** `src/client/common/dish_icons.gd` puts the bowl together of the pieces of its products over a broth of their
colour (`ItemIcons.of_item` of a full id, `of_stack`); the dishes' own pictures and models are of typical products
(`tools/art/things/dish_art.gd`). The pot over the fire has the same broth (`cooking_model.gd`).

**Tests**: `tests/unit/hands/pot_cook_test.gd`, `security_test.gd` (`_test_requests_pot`), `request_fuzz_test.gd`; the window
in `save_test.gd` (`_own_dish`).
