# Person panel, skills, light in the hand

Part of [The character: bag, strengths, skills, body, death, sprite](../character.md). The «Character» tab, skills, light in the hand.

- `src/client/ui/character/person_panel.gd` — the tab «Character» of the inventory window (the figure drawn big and turned, `figure_stage.gd` as on the
  «Character» tab of a new game,
  with what it holds and its shadow, the slots of what is worn (out of the bag, with its quality grade) and of the hands round it, an empty one with a faint grey
  picture of what goes there, `slot_<place>`, an empty hand bare, `hand_left` / `hand`; under it, beside it on a wide screen, the section «State» and then the section «Skills», each
  under a `Kit.section` strip, in a column of its own scroll: on a wide screen the figure and its slots stand still and only
  that column scrolls, as tall as the window allows, `PersonPanel.side_height`, `InventoryWindow._place`); «State» is `src/client/ui/character/person_effects.gd`: what acts on the character now as small wells of a
  picture and a few letters, edged green for what helps and red for what hinders, a hint each naming it, what it does and how
  long it lasts, told in the window's panel on a tap ([ui/hud.md](../ui/hud.md) «A skill and a state in the panel»), looked at
  every 0.5 s while shown; the list is `src/client/ui/character/body_state.gd` (`BodyState.list`): the timed effects
  of food and drink (golden health, a poultice, a warming tea or stew, a tea of strength, calm, visions, each with the time left and
  the picture of the thing that gave it, `Character.sources`), the body (fed and healing, hungry, starving, thirsty, parched,
  sleepy, exhausted, out of breath, overloaded, asleep with the sleep's pace) and the weather (the felt temperature with the air's,
  comfortable, cold, freezing or hot; the clothes' warmth, a campfire's, a roof's; in the water; wet; walking into the weather).
  The server tells the client's copy what it cannot see by `Protocol.EFFECTS` (`Character.effects_now`, rounded, at most every
  `PlayerLink.EFFECTS_EVERY` 1 s when it changed; `take_effects` on the copy): the timed effects' seconds and strength, the
  sleep's pace, the felt parts of the last warmth step (`Character.felt`: air, fire, clothes as wet allows, roof, felt, swimming),
  the toil of walking into the weather (`walk_toil`) and what gave each timed effect (`sources`, set in `Character.eat`, not saved); `src/client/ui/hud/level_up.gd` — the effect of a skill's new level;
  `src/client/ui/hud/death_screen.gd`, `vitals_panel.gd`, `body_feedback.gd`, `src/client/common/vibration.gd` — the death screen,
  the strengths' strips, the screen's response to damage (and an icy blue frame growing while the body is cold, from
  `Vitals.COLD` to `CHILL_FULL` below `FREEZING`, breathing while it freezes; and below `LOW_HEALTH` a crimson vignette, heavy in the corners, and a red wash beating
  like a slow heart, faster the weaker: each beat the vignette jumps in `HEART_REACH` of the screen and eases back, and the
  picture darkens and hardens for that moment, grade `heart`), the phone's vibration: `Vibration.PATTERNS` holds each event's pulses,
  pauses and strength (the strength only in the Android build; the browser's Vibration API takes the pattern
  without it, Safari has none) and the step of the setting «Vibration» it needs (off, important only, usual,
  all; the default is all, and a saved choice is kept); `haptics.gd` (a child of the HUD) watches the character (a bite on the line, death, low health's heart,
  waking up), the season, team invitations, things made, picked up and fires lit near; the rest buzz where
  they happen (a strike, a felled tree, a shot that hits, a catch in `Controls._did`, a landing and water in
  `Steps`, thunder in `Nature` (the one heard is felt as a sharp pulse and a fading boom, at most once in 8 s, by its envelope in
  `src/client/common/thunder_shape.gd`; the six variants are built by `tools/make_sounds.gd` from band loudness measured off
  recorded peals, `tools/sound/thunder_bands.py` → `thunder_bands.gd`, then held by a limiter so they are loud; `Vibration.rumble`; a flash whose bolt is on the screen is heard at once from the peal's peak, `ThunderShape.peak`, with the strike's pulse, so flash, roar and buzz come together), a thing set down in `Props._land`, a thing taken up in the build mode in `BuildMode` (`lift`), a figure of the blueprint laid or taken off or a ghost thing set in it there (`lay`, «usual», on the request's answer, `BuildMode._laid`), a block set by the blueprint or the brush in `Controls._did` (`block`, «all» only; the user's picks 2026-11-27), a warning beast in `Voices`, buttons in
  `Sound`, a full bag and a broken tool in the client's `Character.say`, chat lines in `ChatBox.hear`).

**Skills** (decision 164). Thirteen skills are a mod's data (`content/core/data/skills.yaml`, the kind `skills`,
the registry `src/shared/content/skills.gd`): Gathering, Chopping, Digging, Crafting, Smithing, Building, Cooking,
Herbalism, Hunting, Fishing, Swimming, Farming, Physique; the engine asks for a skill by the work's role (`Skills.of_role`; a
skill's `also` names more works of it: Physique is the skill of `endure` and of `carry`). The «Character» tab shows
them in three groups, each under its section strip (a skill's `group`, `PersonPanel.GROUPS`): gathering, crafts, the
body. Smithing (role `smith`) is the skill of what is made at a station with `skill: smith` (the forge, the bloomery,
the anvil; `Crafting.work_role`, which `Workshop.role_of` and `Crafting.skill_role` follow; a recipe whose `skill` is
a skill of making, `group: make`, is that skill's work wherever it is made: the copper and bronze tools at the
workbench are the smith's, the dyes on a fire the craft's, salting the cook's), the craft's twin in
everything else; it was split off the craft (its `heir_of`), so a character saved before it starts it with the
craft's points, best and idle time (`SkillSet._inherit`; the save's `known` lists the skills there were). Physique
joined Hardiness and Strength (its `was`): a save's points under an old id are read as the skill it became, the
larger number of those that joined (`SkillSet._numbers`, `Content.canon`). Herbalism (role `heal`, decision 212
part 3) is the work of every recipe with `skill: heal` (the bandage, the poultice, the dried herbs, the teas and the
medicines), wherever made; it was split off cooking (`heir_of: cook`), so an old save starts it with cooking's
points and keeps its teas open. It grows also by a point for each health a medicine gives back
(`CharacterNeeds._medicine`); its `mend` (0.5) makes a medicine or a healing tea heal that share more at the last
level (`SkillSet.mend_boost`), its `cure` (0.3) adds that share of an illness's time left to what a cure takes off
(`SkillSet.cure_bonus`, on top of the item's `cures`), its `guard` (0.5) takes that share off the chance to fall
ill from stale or raw food and raw water (`SkillSet.guard`, `Illnesses.from_food` / `from_water`), its `seeds` (1.0) finds seeds and spores on wild plants up to twice as often (`SkillSet.seed_luck`, `Plants.harvest`'s `luck` on the finds that are some crop's or sapling's `gives`, `Plants.SEED_ITEMS`; mowing and picking, `ActionsDig.mow`; a felled tree's `seed_chance`, `Felling.fell`'s `luck`, and now and then a seed more picked off a tree in autumn, `ActionsGather._from_tree`), and it rolls the extra piece of what it makes
(`Workshop.yield_role`). A medicine with `cures` (the balm) cures as it heals; a drink with `heal` (a healing
tea) heals as it is drunk, over its `heal_time` when it has one (rosehip tea). What the
character has learned is `SkillSet` (`src/shared/game/player/skill_set.gd`, `Character.skills`): points by the
skill's id, 10 levels, the first for `first` (120) points, each next `growth` (1.45) times dearer (the tenth —
about three hours of pure work); Smithing's `first` is 30, a quarter (decision 255: what a smith smelts is dug and
felled first, which takes far longer). The points are seconds of useful work: a rule gives a stroke that did
something (`WorldActions.skilled`: digging, chopping, mowing and gathering, a blow at a beast), a
recipe by its time, at least its skill's `each` (`Workshop.points_of`: a dish teaches cooking 12, a smelt Smithing 12), `gain_recipe`:
a recipe made again gives less and less, `REPEAT_FADE`, while it is among the last `REPEAT_MEMORY` (4) recipes made,
so two made in turn fade too), swimming by the time on the way (`Character.update`), a whole thing by `each` (a
hunted beast, a caught fish), fishing also by the time a line was in the water (`Fishing.CAST_POINTS` a second, at
most `CAST_MOST` seconds a cast, paid as the line comes out, `Fishing._end`).
Building grows by the piece, not by the swing (decision 255): its `each` (1) for every new block, road, fence, thing
and light, by the blueprint and by hand alike (`WorldActions.building`: `place_at`, `Plans._built_swing`; a thing or a light
set down by hand, `Placed._by_hand`); the swings last as they did. Nothing is new where one was taken up in this run of
the server: a block or a road dug out (`_undone`), a thing or a light taken (`Placed.is_fresh`); a thing moved teaches
nothing either. The recipes of the trade (big doors, paving, windows) teach it by their time.
Physique (role `endure`) grows by `each` (4) points for every health lost (`Vitals.suffered`, golden too) and
`Character.ENDURE_HARDSHIP` a second hungry, thirsty, cold or hot (`Character._endure`); its `health` (50) adds
a cell of `Vitals.CELL` to the most health every second level (`SkillSet.health_bonus`).
It (role `carry` too) grows by a point a second of walking with at least `Character.CARRY_FROM` (70%) of the
carrying limit on the back, `CARRY_OVER` (2) past it; its `carry` (60) adds an even share, 6 kg a level, to
the limit (`SkillSet.carry_bonus`): 40 kg at none, 100 kg at the last. `Character._on_skills_changed` sets
`Inventory.weight_limit` whenever the points change, on the server and on a client's copy (told by `SKILLS`),
so the limit needs no field of its own on the wire or in the save.
Training things (backlog 2г item 13, the bundle `tools/training`): a blow of a weapon or the bare hand at a straw
dummy (`ActionsFight._strike_dummy`, after no player or beast was in front; a tap on it, `WorldActions.dig_at`) and a
shot that hits a straw target (`ActionsFight.shoot`: the first target on the shot's scattered way, `Placed.training_at`,
missed as a beast is) teach the skill of their item's `trains` (Hunting) `train_share` (0.5) of the
weapon's swing seconds, only while that skill is below level `train_until` (4) (`ActionsFight.train`). An arrow or a
stone sticks in the target (`Placed.stick`, its `stuck`, up to its item's `target`, saved and sent with it; drawn by
`src/client/game/target_look.gd`); a thrown spear, or a shot at a full target, falls at its foot. A touch with no
weapon that shoots takes them back into the bag (`Protocol.PROP_PLUCK`, `Placed.pluck`); taken up, the target gives
them back too.
Digging out a block placed by a player and placing it again where such a one was dug out give no experience
(`WorldActions._built`, `_undone`, not in the save). A skill makes the hand better, not the tool (the balance
model `docs/balance/GAME_BALANCE_DESIGN.md`): the time of a stroke and of a recipe × `pace` (down to 1 / (1 +
`speed`) at the last: with `speed` 1, by default, twice as fast), the speed in water × `boost` (swimming at
the last — twice) (`Body.swim_scale`); the price of a stroke in strength × (1 − `effort` × the share of
levels) (`Character.act(action, role)` → `Vitals.spend`); a stroke with the chance `care` × the share does not
wear the tool (`Workshop.use_tool`, the tool's role — `Tools.ROLE_OF`); a blow at a beast × (1 + `might` × the
share), rounded (`SkillSet.blow`; `might` only for Hunting, the number of blows at a tree and a cell a skill
does not change); the distance the wary beasts notice one stalking at × (1 − `stealth` × the share)
(`SkillSet.stealth`, `Wildlife.notice`; `stealth` only for Hunting, 0.3). The test «Player speed» (`Settings.player_speed`) speeds up both the step (`Body.speed_scale`,
in water too) and work: `Character.haste` divides the time of a stroke (`Requests._do` shortens the rule's
answer, the client's own strokes — `Controls._hasted`) and of a recipe (`Workshop.time_of`, `_pace`). One more
thing with a chance up to `yield` (`SkillSet.extra`): gathering (berries, fruit, seeds and twigs from trees, mowing),
chopping (a log at the stump), fishing (a second fish), cooking and butchering a carcass (`Workshop.yield_role`:
a recipe of cooking or with a beast's carcass, `AiRules.CARCASSES`). A skill decides quality too (decision
181, `src/shared/game/craft/quality.gd`): what is got (gathering, chopping, digging, hunting, fishing, reaping) is
better by the skill's `quality` at the last level (`SkillSet.quality_most`, 30 by default), what is made is no
better than the ceiling `Quality.skill_cap` (50 without a skill, for Crafting and Cooking up to 100). A reserve
of blows of a skilled hand (negative wear) stays at the things of old saves, new ones do not get it. The sum
of levels (`SkillSet.total`, the masteries below not counted) gives the reserve of territory cells (`Territory.skilled`, `docs/systems/territory.md`). It is stored
as the part `skills` of the player's save; the server sends the client `Protocol.SKILLS` no more often than
`PlayerLink.SKILLS_EVERY` and at once on a new level, the copy on the client (`SkillSet.take`) says `leveled`.
The tab «Character» of the inventory window (`person_panel.gd`) draws a strip per skill: a division per level (only the skill: a
tool's strength is in the item's chips, not on the scale), a thin line shows the way to the next; the hint —
the level, what it gives now (faster, cheaper in strength, an extra piece, a blow, the durability of things,
care), the tool in the hand that the skill leads, that it fades. A tap on the strip tells all of it in the window's panel,
with what the next level opens and the description ([ui/hud.md](../ui/hud.md) «A skill and a state in the panel»). The time in the crafting window is with the
skill (`Workshop.time_of`). A new level (`src/client/ui/hud/level_up.gd`, choice 7А with a notice in the corner):
the screen's edges briefly glow gold (`BodyFeedback.glow`), golden stars rise round the player
(`Effects.level_sparks`), `level_up` sounds (`sounds/ui`), in the list of notices at the top left — «★
Chopping: a new level» with the level and the speedup (`Hud.notice`). The first points that come from the
server at login do not raise a level. The test setting «Skill growth» (×1, ×2, ×20, ×200, `Settings.skill_rate`)
multiplies all points (`SkillSet.rate`).

**Masteries** (backlog 2х item 9; the rules are in `src/shared/game/craft/mastery.gd`, [workshop.md](../crafting/workshop.md)). Five more
records of `skills`, of the group `hand` (`Skills.HAND`, `is_hand`): tools, weapons, clothes, ornaments, furniture. They have points
and levels as the skills of the works have, so they are kept, sent and told with them and need nothing of their own on the
wire or in the save; but their points are things made, not seconds (`first` 5, `growth` 1.55: 5, 13, 25, 44 and 73 of the simplest
things in turn), their five levels are the hallmarks, and they do one thing, `quality`: 20 at the last level. They make no work faster, never fade, add no land
and open no recipes. A save from before them starts with none: what was made then was not counted. On the tab
«Character» they are a row of cells under the skills' bars (`PersonPanel._hands`, `_draw_hand`): the kind's picture (the record's `item`, in a world without it the first of the kind, `Mastery.sample`; no cell with none), a strip to the next hallmark
and the hallmark's coin, its name and what it gives in the hint (`SkillEffects`), by a held finger too (`TapWell.cancel_tap`: the hints
show over what can be let go of, `ButtonTips`). A new hallmark is told as a new level is (`level_up.gd`), with its
coin and by how much new things are better; the knowledge book has a card for each after the skills', and the article «Hallmarks and masterpieces».

**Levels open recipes, skills fade** (decision 202). A recipe's `level` (and `skill`, else crafting or cooking by its
`process`) is the level of that skill it opens at; the levels spread over all ten (the user's picks 2026-12-16), so that
the first days do not drown in recipes and the last levels are worth reaching (decision 407, the user's picks 2026-12-29):
what the road to the next material or tool needs opens early, comfort, looks and larger sizes of the same thing later.
Before giving a new recipe a level, look how many open there already (`docs/generated/content-recipes.md`, «Opens at»).
Smithing: 0 the copper bar, 1 tin and glass, 2 gold and silver bars (gold from six panned grains too), the copper gold pan, 3 the copper tools, 4 platinum, the bellows, the copper hoe, sickle and watering can,
5 the crucible, bronze and its tools, 6 the bloomery and the iron bloom, the bronze needle, the bronze and silver mirrors, 7 iron, its main tools, the sky iron knife and the anvil, 8 the other iron tools, iron skates, rings (the pearl ring too), the crystal and amethyst pendants, the iron
chair, the candlestick, the singing bowl, the piece of the sky, the compass, 9 steel and its main tools, with an ivory handle too, the topaz bracelet, the emerald ring, the gold and silver blocks, the iron bed, the pallasite lamp, 10 the steel needle, shears and shield, the goblets, the circlet, the ruby diadem, the platinum block and the
safe. Crafting: 0 the first tools and the simplest things of planks (chest, door, table, stool, barrel for rain, bucket), 1 the other plain furniture, the loom, leather, cloth and the first clothes of them, the bed, the pumpkin lantern (autumn), the gold pan (carved or of planks), the carved hare, 2 the kiln, the potter's wheel, their pottery and bricks, the forge, warm clothes (fur, felt, wool), the backpack, the hide tent, the straw target and dummy, the kite, the insect net, snowshoes, bone skates, the fermenting barrel, the wax candle, 3
the dye vat and the plain dyes, the fireplace, the canvas tent, the bookcase, the log hive and the smoker, the drum and the flute, wind chimes, the saddle, the sulphur torch, the ice lantern and swan, the game board, 4 the lantern, the pack of cards, the sulphur lantern, glow lamps, the tarred cloak, packs and saddlebags, the weather vane, floating lanterns (summer), rubber boots, the soapstone lamp, 5 the cart, the glass mirror, the pearl necklace, the insect case, the down jacket, the sky lanterns, the swimming vest, the kalimba, the ice deer, the game table, the
team banner, 6 the copper ring, the card table, the gusli, the rocking chair, the soapstone stove, the ball, 7 the boat, the great banner, the feather bed, the obsidian knife, 8 the composite bow and the bone glue for it, the canoe, the obsidian sword and mirror, the lyre, the ice mammoth, 9 the brick stove, the canopy bed, the bells, the ivory mammoth, 10 the bell, the tall clock, the arch of tusks. Along these levels go the seven carved figures (1 to 7), the canvases and the rugs
(1 the small ones, 8 the large, 9 and 10 the canvases as wide or tall as a wall), the rarer dyes (4 to 8) and the ivory figures (5 to 9).
Herbalism: 0 the bandage, 1 the poultice and the dried herbs, 2 the four teas, 3 rosehip tea and the tea of golden root, 4 puffball powder, 6
nettle salve, 8 the herbal blend, 10 the healing balm. Cooking: 0 jerky, 1 salting, drying (seaweed too), brining, honey from combs, baked pumpkin, roasted seeds, boiled crayfish, 2 stews and chowders, a dish of any products, flatbread, omelettes, butter, porridge, berries in ice, sunflower oil, 3 the smokehouse and smoking, pastila, raisins, shchi, kvass wort, 4 beer wort,
apple juice, pickled mushrooms, the marinade, the cheese press and young cheese, pancakes, crayfish soup, 5 grape juice, lemonade, apple, blueberry and raspberry jams, mead wort, borscht, syrniki, hot cocoa, 6 currant, cherry and plum jams, honey gingerbread, the poppy-seed roll, cocoa with milk, 7 pear, cranberry and rowan jams, the apple and berry pies, 8 rose hip and cloudberry jams, the fish and mushroom pies, the roast with truffle, 9 the goose with apples, 10 chocolate.
Building: 1 the feeder, the waterer and the haystack, boardwalk, big doors, the big hatch, 2 paving, roof tiles, the frame hive, 3 windows.
Gathering: 0 the bouquet and the wreath of wild flowers, 1 the wicker bag, bracelet, door wreath, the spruce wreath (winter), the vase with a bouquet, 2 the grass cape,
bast shoes and the spruce garland (winter), 3 the vase and flower frame, 5 the wicker armchair, 7 the folding screen, 9 the hanging baskets of flowers.
Chopping: 1 the log wall, the raft and charcoal, 3 tar, 5 the three parquets, 7 carved doors and shutters, 9 the carved pole. Digging: 1 cut stone, cut basalt and slate, 2 the well, 3 stone furniture, 4 the sundial, 6 the mosaic tiles and their pebbles, 9 the stone statue.
Fishing 2 the trap, winter rod and ice auger, 3 the crayfish trap, 5 the small cast net, 7 the middle one, 8 the aquarium and the fish bowl, 9 the big cast net, 10 the large aquarium; Hunting 2 the snare, 3 the big snare and the wicker quiver, 4 the trap pit, 5 the hide quiver, 7 the leather quiver, 8 the bear cloak; Farming 2 compost and the scarecrows, 4 the greenhouse, 5 the grape trellis and lattice, 7 the living hedges, 8 the grape arbour, 9 the three tubs for fruit trees.
A station opens together with its first recipe, so that whoever builds it can use it at once (decision 247): a new
station gets the skill and the level of that recipe (as the loom, the kiln, the potter's wheel, the smokehouse, the
bloomery and the anvil have), and a recipe never a lower level of the same skill than its station. The content graph
warns of both (`early_station`, `early_recipe`: `ContentGraph._levels`). It compares the levels written in the recipes
alone, so it sees neither the forge (Crafting 2) and the charcoal it burns, of another skill (Chopping 1; it waited for
Chopping 3 until decision 255), nor the fermenting barrel (Crafting 2, a store and no station) and the brines (Cooking 1).
What these levels add to the road to each metal and to a house is counted in `docs/balance/GAME_BALANCE_TABLES.md`
(«The price of a step»): look there before a recipe gets a level or a skill other points. The character tab's hint names
what the next level opens (`PersonHints.next_opens`: up to 4 recipes the things seen would open, `Knowledge.locked`,
and how many more), and the craft tab at a station with no recipe open yet shows those that wait for a level, pale, with
the level and the skill (`CraftPanel`, `docs/systems/ui/hud.md`): see
`docs/systems/crafting/workshop.md` (Knowledge). The best points ever (`SkillSet.best`, saved) decide it, so a
recipe once open stays open; a character loaded knows at once, with nothing said, what its levels open (`Workshop.settle`):
a save from when the levels cost more comes back with higher ones. A skill not grown for its `fade_after` (3) game days loses its `fade` (1%) share of
points each game day, never below `fade_floor` (half) of its best (`SkillSet.rest`, called by `Character.update`
with the warmth's step, only while the character is in the world; `idle` saved; a level lost says `fell`); the
strip's hint says «Fading unused» or «Faded unused, best level N». Other effects of decision 202: digging gets one
more piece of ore now and then from a vein the world grew (`yield` 0.4, `ActionsDig.dig`, never from a cell a
player placed), and the miner's sense (backlog 2л.4): from `sense_from` (3) a strike at stone (a material dug with
a pickaxe) now and then shows a star of the ore's own colour on the face of stone nearest to ore hidden behind it,
1 cell behind at level 3 up to `sense_reach` (3) at the last, with half of `sense_chance` (0.6) at level 3 and all of
it at the last (`SkillSet.ore_sense`). Only the digger's client draws it, from its own copy of the cells: `Controls._did`
→ `Props.ore_struck` → `OreSense.struck` (`src/client/game/ore_sense.gd`, owned by Props; ore that shows never glints, faces the camera sees
win; at most (2 × (reach + 1) + 1)³ cells a strike), nothing goes over the network. Hunting reads the trails of wild beasts:
from `trail_from` (1) their prints and the grass trodden on their way show `trail_first` (30) cells back, evenly up to
`trail_reach` (150) at the last level (`SkillSet.trail_cells`; [wildlife/trails.md](../wildlife/trails.md)). Fishing's `speed` (0.5) multiplies the rod's lure (`ActionsWater`), swimming's `effort` (0.4) cuts
the stamina swimming costs (`Vitals.swim_effort`), and a shot scatters within a wedge (`ActionsFight.spread`: half
angle `SPREAD_LOOSE` 0.42 rad for a weapon barely drawn down to `SPREAD_DRAWN` 0.1 drawn to the full, `TIRED_SPREAD` wider
with no stamina, `WALK_SPREAD` 0.2 rad wider at the whole walking pace, × (1 − `aim` × the share) of hunting, 0.8); the client draws that wedge while the weapon is drawn
(`WeaponAim`, `AimMarks`), narrower as the skill grows. Building has no «material saved» chance: a block placed for nothing
and dug out again would make blocks out of nothing. The book's article «Skills» opens at the first level (event
`skill`).

**Light in the hand.** A torch, a candle, an oil lamp, a lantern (an item with `light`) are consumables, like food: in the
bag a stack of whole ones, one taken into the hand burns `burns` seconds (`Character.burning`: how much each lit
one has burnt, in the save `character`), burnt down it is removed from the stack, and the next is lit; one put
away waits as much as it has left. A light with `burns_to` (the lantern, the oil lamp) is not used up: burnt down, in a hand or
set down, it becomes that item (an empty lantern, `Inventory.turn_one`: onto the stack of empties, else in the slot
it burned in; set down, it stands cold in its place), and an empty one (`refills_to`) is refilled with one item of
`lamp_oil` (tar, fat; `Items.lamp_oil_in`; one with `refill_with` only with that item: a candle into an empty pumpkin
lantern, sulphur into an empty sulphur lantern) by the bag's wide button (`Protocol.REFUEL`, `Character.refuel`) or by a
tap on one set down (`Protocol.PROP_FIRE` [cell, true], `Placed.refuel_light`). So full ones stack with the one
burning, empties with empties. Food that spoils stacks otherwise: a stack has one age, the average of what joined
(`Inventory.add`), and rots all at once. Light has no wear (`durability`), the bag drops it at old saves. The
character's copy on the client learns about burning once per `BURN_TELL` seconds and at burning down; the hand
on the panel shows the remainder by a strip (`HotbarSlot.fill`), the bag — by time. A cold light (`cold_light`, the
mushroom lamp: glowing mushrooms in a glass jar) burns the same way, but shines steady in its colour with no flame
(`Items.flame`, `Hands.look`), no shorter in water, and scares nothing; faded, its empty jar is not refilled with
lamp oil but filled again with fresh mushrooms by a recipe. Fireflies in a jar (`blinks`) are a cold light caught,
not made (`catches_to` of the empty jar, see interaction/hands.md); their motes blink on the glass
(`Effects.flame_style`), and burned down to the empty jar they fly off out of it (`Effects.release_fireflies`, from
`Props._arrive` set down and from `Sky` in the hand).

Stamina (`Vitals`): work priced from `WORK_COST` makes the body busy for `BUSY` seconds, rest at that time is
`WORK_REST` of `REST`: strength is spent on work, not on time (a steel axe tires in 15 s in a row, a stone one
in 88, hands in the ground — never).
