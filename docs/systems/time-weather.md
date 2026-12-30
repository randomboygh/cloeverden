# Time, seasons, weather

Status: ACTIVE. A Russian copy: [time-weather_RU.md](time-weather_RU.md).

**Purpose.** The time of day, days and seasons, the phases of the moon, the length of the day by season;
weather by season and terrain (the strength of rain, snow, hail, wind, snow on the ground, dampness, ice); the
wind's side, leaf fall; a storm breaks twigs, knocks off berries and now and then blows over an old tree, and washes things up on the
sea's sandy shore; a wind carries seeds downwind; by the setting «as in life» — the
device's time, the season by the calendar and real weather.

**Files**
- `src/shared/game/nature/clock.gd` — the world's clock: `step(delta)` (one weather for the whole world by the ordinary
  climate, audit SIM-107), `felt(biome)` / `felt_at(world, p)` (the weather felt there: in a biome with
  `sandstorms` a weather's `desert` takes the place of its rain, snow and fog: a dry clear, overcast or partly
  cloudy sky, a sand storm for a downpour, thunderstorm, hail or blizzard; `dry_in`, `dry_sand`, `dry_wind`: the
  server's rules where it matters, the walk's pace, getting wet and chilled, rain into the bag, fires and rain
  catchers, the events noticed), `daylight()` (what an eclipse leaves of it, `eclipse`: [phenomena.md](phenomena.md)), `day_share()`, `low_sun()`,
  `sun_time()`, `sunrise()` / `sunset()`, `moon_phase_light`, `moon()`, `overcast()`, `moonlight(of)`, `sky_light(of)` (how
  bright the open sky is, 0 on a night with no moon: `Sky` draws by it, and by it the server knows who is seen in the dark,
  `sight.gd`), `wind_dir()`, `set_weather`, `settle_weather`,
  `set_real_weather`, `ground_fog`, `ice`; snow on the ground (`snow`) grows only while snow falls harder than
  `SNOW_FALLS`, by `SNOW_LAYS` × snowfall² a day (a snowfall whitens the ground in a quarter of a day, a blizzard
  in about a tenth), stays in winter between snowfalls and melts out of winter by `SNOW_MELT` a game day (a full cover in a day, the ice
  going over about half a day, not in real seconds); `ice()` follows it: below `WorldCells.ICE_WHOLE`
  (0.8, `water_frozen`, all water ice) the water freezes column by column (`ice_spread`, `ice_margin`, `frozen_at`):
  from the shallows towards the deep with an edge wandering by a noise (`ICE_RAG`), and in patches on deep water
  (`ice_noise`, a 32-bit hash value noise); a frozen column is walked on, a boat, the current, fishing and the ice
  tool ask `frozen_at`; the rim within `ICE_THIN` of the ice's edge is thin ice (`thin_ice`, drawn dark and
  cracked by `water.gdshader`; the cracks' white fades by night, by the sky's `ambient_light`): it cracks under a player (`Steps` plays `ice_crack`) and gives way after
  `Ice.BREAK_SECONDS` (`Ice.step_thin`, holes round the feet, `PLUNGE` warmth lost; icy water feels
  `Warmth.ICE_WATER`), the book's article `thin_ice` opening; a client joined to a server freezes its world's
  water from the clock's snapshots (`RemoteClock`, `Clock.freeze_water`); `water.gdshader` `ice_here` draws the same rule per texel with a ragged edge, and a frozen waterfall's sheet as
  still columns of ice in three shades, streaks of frozen foam, frozen ripples, a frosted lip with icicles and a
  white foot (`frozen_fall`); `season_days` — the days of a season (`DAYS_PER_SEASON` 14 by default; «Season length» in the settings, a server's `Config.season_days`; in the snapshot); the table `WEATHERS` (16 kinds, new ones at the end: the index is
  stored by saves and the server; what each brings and how often by season); the signal `season_changed` (the
  session connects the spring reset `WorldActions.on_season` to it: shrubs, twigs, mown grass — only on the
  world's clock, not on a copy; `springs` counts the springs begun, the world takes it as `WorldData.spring` and
  `WorldActions.step_spring` clears the chunks held behind it `SPRING_CHUNKS` a step, a chunk away when it comes
  back: `unpack_chunk` by the chunk's saved `spring`, `put_light` by the light layer's; audit DATA-101, SIM-104); `warm_days` — how many days of non-winter have begun (nature grows by them,
  `WorldActions.step_nature`); `dripping` — how much water runs off roofs and crowns, full after `SOAKS` s of a downpour, going on for `DRIPS_ON` s after it (`Eaves` says where: barrels fill, who stands there gets wet, `RainSplashes` draws it); `soak` and `shrooms` — rain soaks the ground for `SOAK_DAYS`, once it stops the plants with `after_rain` (a puffball) grow on it in `SHROOM_GROW` days and wither `SHROOM_FADE` days after it dries (at once in the frost); `shroom_size(shrooms, x, z)` — how grown they are on a column, each column sooner or later (`grass.gdshader` sums the same); `autumn_wave(season, part)` — autumn's wave of the plants with `autumn` (honey fungus, porcini, chanterelles, fly agaric): it rises over the first `AUTUMN_UP` of autumn and goes over its last `AUTUMN_DOWN`, read by `shroom_size` as `shrooms` is (`Sky` sets the global `autumn_shrooms`); `to_dict` / `from_dict` (saving: the time, the season and also the weather by its id, `weather_left`, its strengths now, the clouds and what lies on the ground — `snow`, `wet`, `puddles`; a pin of the playtest page or the real weather is not kept), `snapshot` / `from_snapshot` (everything the
  clock shows, the fields `SNAPSHOT`, for the client's copy).
- The light snow (`light_snow`, winter only, a little rarer than the snowfall): hardly any wind, half the snowfall's strength,
  so it whitens the ground four times slower; the real weather's slight snow and snow showers (WMO 71, 85) are it. How the
  snow is drawn: `Snowfall` ([camera-effects.md](rendering/camera-effects.md)).
- Ash by a volcano (decision 323, item 14; `src/shared/game/nature/ashfall.gd`): once in `PERIOD` seconds of play (a game day of the
  default length) grey flakes fall for `FALLS` seconds and lie `GOES` more, on the volcanic land and ever less as far as `FAR`
  cells from it (`near`, by the biomes round the place). Nothing of it is kept or sent: `since` works it out of the clock,
  the same on the server and every client; rain washes it off. Under the open sky the stamina comes back `REST` slower while
  it falls (`Character.ash_rest`, the state «Ash in the air» of the person tab), and bare hands gather the ash that lies
  (`WorldActions.snow_gathered`). `src/client/view/effects/ash_fall.gd` (`Effects.ash_fall`) draws it over `HailGround`: two
  emitters of flakes and small flecks strewn a chunk at a time, thinner away from the volcanic land; `Sky.ash` hazes and dims the day.
  No two flecks are quite of one grey (`_tint`, by the fleck, the picture and the place). On the trees and the bushes it lies by
  the shader (the global `ash_lies`, `AshFall.on_trees`; `ash_over` of `tree_seasons.gdshaderinc`): flecks on what of a crown and
  of the wood faces up, some clumps with more than others, off again sooner than off the ground.
  `Effects.hold_ash` holds it on any land (the benchmark, the shot `volcano-ash`).
- Dew and spiders' webs (`src/shared/game/nature/dew.gd`, decision 323): after a clear still mild night dew lies from the evening
  till the sun dries it by mid-morning (`Dew.lies`: the clock and the air, the same on the server and the clients; none in
  winter, frost, rain, wind, under clouds). Bare feet walking on dewy grass get up to `WETS` (a quarter) wet
  (`Character._wade_dew`), anything worn on the feet keeps them dry. A web hangs between two bushes each the nearest to the
  other, for `SHARE` of such pairs by a chance of their cells (`webs_of`, nothing sent): one walking through tears it
  (`WorldActions.brush_webs`, a step of the session), a tap with a gathering hand takes it for a fibre (`GATHER` with
  `{"web": bush's cell}`); the torn ones are a light mark of the bush, `WorldCells.web_torn` (the morning it was torn), and
  are whole on the next dewy morning. Drawing: [rendering/camera-effects.md](rendering/camera-effects.md). Tests:
  `dew_test.gd`.
- The ground blizzard (`ground_blizzard`, winter only): a clear sky, no snowfall and a strong wind that drives the snow
  lying there. `blown_snow()` — how hard, 0..1, by the wind (`BLOWN_WIND`) and the snow on the ground, so in a blizzard
  too; `snow_fills()` — how fast the snow fills prints and trodden paths: the falling snow or `BLOWN_FILLS` of the blown,
  whichever is more (prints live some 40 s instead of two minutes, hence a trail is harder to follow). Against the wind one
  walks slower, with it a little faster (`Body.weather_pace`, the beasts' `snow_pace`), and its wind chills by some 3° in
  the open (`Warmth`). The trickles of snow are `BlownSnow` ([camera-effects.md](rendering/camera-effects.md)).
- Hail on the ground (decision 323, item 12): `hail_lies` 0..1 gathers in `HAIL_LIES` seconds of hail and melts in
  `HAIL_MELTS` after it (`_change_weather`; saved, in the snapshot), none in a land of sand storms (`hail_on`). While it
  lies the air is up to `Warmth.HAIL_CHILL` colder under the open sky, and bare hands gather it as snow
  (`WorldActions.snow_gathered`). `src/client/view/effects/hail_ground.gd` (held by `Effects.hail_ground`) draws it: a MultiMesh a
  chunk of upright clumps (`particle.gdshader`, no program of its own; `CLUMPS` pictures made by numbers, some mirrored),
  strewn `BUDGET_US` a frame, the nearest chunk first, looked over again every `LOOK_AGAIN` seconds for what was dug or
  built. Each clump shows from its own share on (`shown`) and melts through `MELT_STEPS` pictures (`flips`), so nothing is
  laid anew. Thicker in some places (`_lie`, a noise) and at the foot of steps, thinner on steep roofs and under crowns,
  none by a burning fire (`WARM`) and where the surf runs (`_washed`). `Effects.hail_hops`: stones hopping as they land.
  The shot `hail-ground`.
- `calendar` (`src/shared/game/nature/calendar.gd`) — the rare phenomena that run now, the steppe in bloom: looked at with each
  step of the clock (`look_at_calendar`), by the world's seed and the year (`springs`), saved by nothing (but for what fell from the
  sky: `Meteorites` keeps that and puts it there); `bloom_size`,
  `bloom_place` — how grown their plants are on a column. All of it in [phenomena.md](phenomena.md).
- Weather to come (ideas queue 2в, item 5): the weathers after this one are rolled `FORECAST_DAYS` ahead
  (`ahead`: [index, days] each, by the season they will come in, `_season_in`; `_fill_ahead`, `_roll`) and the next
  weather is the first of them (`_next_weather`; a season set by hand rolls them again); the save keeps them
  (`ahead` by weather id). The world's clock works out from them (`_forecast`, each step, none while the weather is
  pinned or real) `rain_in` (days to the next weather raining or snowing at least `SIGN_RAIN`), `storm_in` and
  `storm_kind` (the next weather marked `warn`: a downpour, a thunderstorm, hail, a blizzard, a dry thunderstorm);
  they go with the snapshots. `rain_coming()` (within `SIGN_DAYS`, nothing falling yet) and `storm_coming()`
  (within `WARN_DAYS`) are read by the signs of nature: the smoke of campfires in the open lies low and drifts
  downwind (`Effects.fan_fires` → `_lay_smoke`, `SMOKE_LOW_*`), flying animals keep under `Wildlife.CRUISE_LOW`,
  frogs croak in a misty land or by much water (`Nature`, `FROGS_BEFORE_RAIN`), and the evening before a storm the
  low sun, its rays, its path on the water, the light and the grade go red (`Sky.red_sky`, `RED_*`). A weather vane (an item's `vane`,
  `content/tools/weather_vane`) turns its arrow (`Props._turn_vanes`, the model's `_arrow` form) to where the wind
  comes from, and a tap tells the wind and a storm ahead in game hours (`Gathering.vane_reading`, a toast). The
  wind chime (an item's `chime`, `content/tools/wind_chime`) swings its tubes away from the wind and rings near the
  player (12 cells), from `chime_calm` to `chime_gale` rings a minute as `storm_wind` grows, silent in still air; a
  sundial (`sundial`, `content/tools/sundial`, 2×2, never turned) turns its shadow along `Sky.to_sun` and lengthens it
  as the sun goes down, none at night or under clouds of `GardenDecor.THICK_CLOUDS`; a tap tells the hour
  (`Gathering.sundial_reading`); a tall clock (`strikes`, `content/tools/mahogany`) swings its pendulum and strikes as the
  hour changes, the nearest one within `strikes` cells of the player alone, one stroke, at noon and midnight three, and not
  again within `STROKES_REST` seconds (a night slept through goes by fast). All are moved by `src/client/game/garden_decor.gd` (owned by Props). A kite
  (`kite_*` of an item, `content/tools/kite`) in the hand in use is launched and reeled in by a tap (`Protocol.KITE` →
  `Kites.toggle`, `Character.kite_up`; told to the others as the `KITE_UP` flag and the dye in `PEOPLE`); up, it is
  a light body of its own (`KiteView`, a child of each figure, `top_level`; every client moves its own, `_step`): the wind carries
  it, the cord (off the reel in the hand, `Player._reel_at` by `SpriteSheet.grips`) only keeps it from going farther; held against the wind by a
  taut cord it rises, its cord the steeper the stronger the wind it feels (`kite_low` → `kite_high` from `kite_lift` to
  `kite_full`), with the wind of its own way added, so one who runs in still air pulls it up behind them; a gale over
  `kite_full` presses it down to `kite_gale` and thrashes it about; now and then a gust tugs it. In too little wind, or under a roof
  (`KiteView.air_at` of its flyer, `_roofed` of its own place), it falls and lies where it fell until its cord drags it, kept out of the walls (`_land`).
  Launched it takes the cord off the reel, reeled in it comes back to the hand. It is drawn at the angle it leans at (`picture`, made as first
  needed), at night dim as the sky, its cord lit by the lamps near as a fishing line is (`fishing_line.gdshader`) and drawn before its figure near the
  hand; its shadow is drawn on the ground right under it (`kite_shadow.gdshader`; as dark as `Sky.sun_light`, none at night or over water), the sun casts none of it; its `cloth` panels take a dye. Sky lanterns
  (`sky_*` of an item, `content/tools/sky_lantern`) have a page of their own, [sky-lanterns.md](crafting/sky-lanterns.md). The
  first sign of rain or a vane had opens the book's article `weather_signs` (`Notice`).
- `src/client/net/remote_clock.gd` — the clock's copy on the client (`game.clock`): the server's snapshots
  every 0.25 s (the event `clock`, [network.md](network.md)), between them it leads only the time of day
  (`advance`) and shows the desert's own weather where its player stands (`biome` looked up every
  `BIOME_EVERY` s, blended over `DRY_BLEND` s; music reads its `biome`); the snow lying and the ice stay the
  world's; the season of the first snapshot is taken silently (no toast at loading), the following
  changes of season are shown by `Sky.on_season`. The world's clock is `game.session.clock`: saving, real
  weather (the server) and the «Testing» page write into it.
- `src/server/real_weather.gd` — a server service (decisions 153, 168): a node with `HTTPRequest`, the
  server's place by IP (ipapi.co, ipwho.is), Open-Meteo weather every 30 min (`REFRESH`, after a failure in 2
  min), `apply(data)` → `clock.set_real_weather` on the world's clock; the players get it with the clock's
  snapshots. The lines «real weather: …» go to the server's log (`report`). Who starts it: a server from a
  terminal or from the menu with `Config.real_weather` (`--real-weather`, `[server] real_weather`, the
  checkbox «Real weather outside» in «Create a server»; `server_main.gd`); the server inside the game
  (`LocalHost.real_weather`, a node under `ServerRunner`) — by the game's setting «Weather: as in life»
  (`Settings.apply`), that is the weather where the device is. For a player on another's server this setting
  is dimmed: the host decides the weather.
- `src/shared/game/nature/storms.gd` — what a strong wind does: by a chunk around a place per tick (`TICK` 0.25 s;
  `step_around(delta, places)` — the players in turn, `last_at`; called by the world session), the rules —
  `WorldActions.blow_branch` / `blow_berries`; the branches, the ripe fruit fallen (`drop_fruit`) and the berries a
  storm knocks off lie their item's `lies_days` (3 by default, `WorldActions.lies_until`; `expire_sacks` takes them, looking only at the chunks of `WorldData.timed`, audit SIM-102)
  and, with what was gathered from the trees and bushes, are light marks (`WorldData.note_light`, audit DATA-102):
  they keep no chunk as the players', a chunk nobody changed is forgotten as usual and its marks wait in the light
  layer `WorldData.nature` (`keep_light` in `WorldGen.forget`, `put_light` when it is made again, `lights_to_list`
  into world.json `nature`). Now and then (`FELL_RATE`, by the square of the wind's share) an old
  tree (`Storms.old_tree`: the largest size of its species' looks) off claimed land is blown over (`blow_down` →
  `Felling.blow_over`): its stump stays and it lies whole beside it as the species' fallen trunk (piece "fallen",
  in the column nearby whose trunk would lie nearest downwind (`Growth.piece_line`: as its bark is drawn, some 20° off `piece_dir`),
  `fallen_spot`, never into a thing set down nor on anybody; no room → felled as by an
  axe); the client lets it fall that way and draws the trunk once it lands (`TreeHits._fallen_by`,
  `TreeVolumes.unlanded`). A meteorite lays a whole wood the same way, each tree away from it, on gentle slopes too ([phenomena.md](phenomena.md)). Out of winter a wind from `SEED_FROM` carries seeds (`_sow`): bare natural dirt with
  grass within `SEED_REACH` upwind grows over in a chunk the players changed (`ActionsNature._bared`: the
  generator's own bare ground stays bare, as in nature's daily regrowth), cut grass with a clump of flowers upwind gets a flower
  (`WorldActions.blow_seeds`), and a grown tree's seed takes root downwind as its sapling (`SAPLING_RATE`,
  `blow_tree_seed`).
  On the sea's shore (`Storms.shore`: sand on top at most `WASH_LEVELS` over the sea, the sea's open water within
  `WASH_REACH` columns) the same wind share washes things up (`wash_up`): each column of the chunk is looked at once
  a day of full wind, and every item with `washes_up` (driftwood and seaweed of `resources/flotsam`, a seashell and
  amber of `materials/finds`) comes with that chance (`WorldActions.wash_up`, at most `WASH_MOST` a chunk). It is a
  drop with its day to go (`now + washed_days`), so `expire_sacks` takes it back as it does a death's sack; the
  content graph counts it as a source (`wash`). Rarely the sea brings a message bottle (`resources/bottle`): opened in the bag it gives a note (or, in a third, a sheet of notes with a tune, [audio.md](audio.md)) and a piece of a map whose cross lies `treasure_map` cells away on dry land the world grew, laid out by the generator, where the chest is buried (`src/shared/game/placed/treasure.gd`, `WorldData.buried`; whoever digs there first finds it). A thing lying there whose item has a `glint` (the bottle) twinkles now and then, a white star on its glass, while the player walks within `DropGlints.REACH` of it (`src/client/game/drop_glints.gd`, owned by `Props`; `Effects.glint`). A player sends a bottle of their own (`resources:post_bottle`, made by hand of an empty bottle and a branch; an empty bottle is blown of 2 glass in a forge): a written note and at most one thing of `cast_weight` (a book with its words too, unless they are more than a slot's text holds, `Inventory.TEXT_MOST`) dragged into it as into a little chest, «Бросить в море» in the bag within `SeaPost.REACH` columns of the sea's water throws it (`Protocol.SEA_CAST`, `SeaPost.cast`; once the server has taken it `Props.cast` turns the player to the water and swings the arm, the bottle leaving the hand at the strike, `Player.throw`, and coming down up to `SeaPost.OUT` columns past the nearest water, the most open way, `SeaPost.lands`; the others see the same by the work `throw` that `input` and `people` carry); it sails in `WorldData.sea_post` (saved as "sea_post" of world.json) and in the first storm (`Storms.GALE`) `sails_days` after, `Session.step_storms` washes it up (`SeaPost.step`, every `LOOK_EVERY` s) on the sand `NEAR`..`FAR` columns from a player other than its thrower (the thrower only after `sails_home_days` with nobody else in the world), lying as `resources:sealed_bottle` (outside like the traveller's bottle) `washed_days`; unpicked the sea takes it back and it sails again (`SeaPost.back` from `expire_sacks`); opened in the bag (through `Treasure.open`) it gives the empty bottle, the signed note and the thing. The first storm (`Notice.STORM`) opens the book's article `storm`.
- `src/shared/game/nature/wildfire.gd` — lightning and the forest fire (session step `step_fires`, server runner step
  «fires»). In a weather with `lightning` out of winter (a thunderstorm, the summer's `dry_storm` «Dry thunderstorm»:
  wind and lightning, hardly any rain) lightning strikes about `STRIKES` times a game day round each player, within
  `STRIKE_REACH` cells, on the tallest tree within `STRIKE_TREE` of where it falls (else the ground;
  `ActionsNature.struck` → the clients' bolt and thunder, `Sky.struck`); a struck tree catches fire by `dryness()`
  (the season's `SEASON_DRY`, the ground's `wet`, none in rain of `RAIN_STOPS` or with snow lying), and so does what a fire arrow falls on (`ActionsFight._set_light`, wildlife/rules.md). A burning column
  (`burning`: a standing tree or the grass on top, a material with a `scorch`) sets those round it alight each second
  with its rate (`GRASS_TO_GRASS`, `GRASS_TO_TREE`, `TREE_TO_TREE` within `TREE_SPREAD`, `TREE_TO_GRASS` within
  `UNDER`), up to `1 + WIND_PUSH` times faster downwind, slower upwind; grass burns `GRASS_BURNS` seconds and is
  scorched (`ActionsNature.scorch`: the material's `scorch`, core grass and moss into `resources:scorched`, noted in
  `WorldData.scorch`), a tree `TREE_BURNS` and
  burns down to its stump with the items of `after_fire` by it (charcoal, ash; `ActionsNature.burn_tree`); the
  struck one splits and falls as a storm blows one over. Rain puts grass out at once and a tree after `QUENCH`
  seconds; water beside a column, claimed land and anything built or set down within `PROTECT` cells keep it off
  (a tree's own trunk and crown count as nature). Bounded: at most `MOST_BURNING` columns at once, only within
  `REACH` of a player (farther they go out), slower the more it burnt, out after `MOST_BURNT`. Not saved (a fire is
  over in a game hour or two). The benchmark's fire (the cheat `wildfire`, case «forest fire» of the run «Weather»):
  `light_round` sets the trees nearest a column and the grass round them alight till `MOST_BURNING` burn (that column
  and the eight round it clear), `hold` keeps them as they burn (nothing more catches or burns out; rain still puts
  them out), `put_out` puts every column out with nothing burnt; the shots' `wildfire_set` holds its fire the same way. A body standing in burning grass is burnt and thrown back
  (`Character._touch_wildfire`); a fire within `Notice.FIRE_NEAR` opens the book's article `wildfire`. The burn
  comes back to life in stages (`ActionsNature._scorch_back`, from `overgrow`): each stage material's `regrow` after
  its `regrow_days` (resources/soil: `scorched` 2 days, `old_burn` 6 with morels, `green_burn` with fireweed), the
  last back into what burnt after its `overgrow_days`; entering a stage with `saplings`, that share of its cells
  (by the cell's hash) roots a sapling of the nearest tree within `BURN_SEED_REACH`, a burnt one's stump too.
  Plants with `on` (mushrooms' morel, herbal tea's fireweed) grow only on those materials (`Grass._custom`).
  The client (`effects_wildfire.gd`, from `fire_changed`) draws the fire with a campfire's own flames, sparks and
  smoke (`add_campfire`, `fire_strength`), neighbouring flames joined into one: the burning cells of grass in a
  square `GRASS_JOIN` (3) cells wide burn as one campfire just lit (`GRASS_STRENGTH`) grown by how many burn there,
  a tree as `TREE_FLAMES` (12) campfires fed in full at open leaf cells spread far apart over its crown, joined into
  `TREE_TONGUES` (4) tongues (drawn `FLAME_AHEAD` nearer the camera so the crown's cards do not hide them). A flame of
  m campfires' worth is a campfire's grown `sqrt(m)` times, wider and taller, with m times its particles
  (`_add_flame`: CPUParticles3D directed emission points, the normal's length the speed it rises by). Bounded: the
  `TREE_EMITTERS` trees and `GRASS_HOLDS * GRASS_SETS` (24) cells of grass nearest the view, a tree's tongues one
  set of emitters, the squares of grass sharing `GRASS_SETS` sets (a set's room not burning has its points out of
  sight; a square's points are made again only when its cells change), emitters handed round, one light without a
  shadow in the nearest burning crown.
- `src/client/view/light/sky.gd` — how it looks: light, colour correction, clouds, shader tints (see
  [rendering.md](rendering.md)); what moves on the screen goes every frame (the clouds, the wind's gusts, the surf, the drifting fog and haze, lightning, the torch's flames, the particles following the view: `_update_wind`, `Effects.update`), what changes over minutes `SLOW_STEP` (0.1 s) apart by the time gone since (the light and its colours, the torch's light, the grade, the fog's colour, the season's tints and the slow globals, the emitters turned on and off and lit: `_update_light`, `_slow_weather`, `Effects._slow_light`; optimization row 21, CPU-2), and at once when a switch changes (`slow_due`: a lightning flash, going under a roof, a cut level, the first-person view, the light held, the settings; `slow_now` asks for it; `every_frame` for the benchmark's `sky worked out every frame, as before`); a moonless night is dark blue, not black (the ambient light, the background and the
  grade's `shadow_tint` of `_update_light` / `_update_grade`), a moonlit one lighter and greyer blue; a night over snow is calmer (`SNOW_MOON`, `SNOW_AMBIENT`, `SNOW_TINT`; user 2026-12-26: the snow glared blue and a fire on it was lilac), its fires a little yellower (`Effects.SNOW_FLAME`); at dawn and dusk, while neither the sun nor the moon is high, the sun keeps its light and long shadows till it is nearly down (`SUN_SETS`), then a short, dim warm glow (`TWILIGHT_AMBIENT`, `TWILIGHT_GLOW`, `TWILIGHT_SPAN`, `twilight`) holds the night's blue off a while; a sun or a moon dimmer than `SHADOW_LEAST` (a moonless or clouded night, both near the horizon) casts from nothing (`Sky.sun_casters`: its caster mask 0, its shadow left on so the shaders stay those the warm-up built), where its pass drew the whole wood's casters for no shadow to be seen; at no light at all (a moonless night) it is put out on Compatibility (`Sky.hide_dark`, `dark`), where a light with a shadow costs a pass over everything a fire's real shadow lights whatever its energy, `sun_shadowed` staying 1 so the shaders take its light as before; a light of no energy and no shadow stands far under the world on Compatibility (`Sky.ever_light`, `keeps_ever_light`), so nothing is drawn without a positional light and the warm-up builds half the combinations (rendering pitfalls); while a fire, a light set down or the torch casts a real shadow (`Effects.casting`), the moon's shadow fades out over `MOON_FADE` and is put off on Compatibility under «Shadow quality» «high» (`Sky.moon_yields`, `moon_gives`, `_yield_moon`, `moon_yielded`; the moon keeps its light, `sun_shadowed` 0 so `compat_sun` adds it as the base pass does; the user's pick 2026-12-13: its shadow made the fire's the second light with a shadow, a pass over all the fire lights; on «high» and above it keeps its shadow (user 2026-12-13: not as pretty without it); `keep_moon_shadow` for the benchmark's `fire, full moon, shadows medium: moon's shadow kept`, shot `moon-fire-N[-kept]`); the settings set the sun's shadow through `Sky.set_shadows` (`shadows_on`, what `sun_shadows` tells); the environment's ambient light and background, the water's `ice_amount` and the torch flames' `behind` are written only when they change (each write reaches the renderer; a material's parameters are packed for the GPU whole again), the weather's emitters are pointed again only when the wind changed, and the fires near the player are looked at for the torch only in the dark; a rainbow away from the sun after rain (`AirEffects._rainbow`, by `after_rain`,
  [camera-effects](rendering/camera-effects.md)); `src/client/audio/nature.gd` — how it sounds. The sun is aimed in
  the drawn world for the view as it is (`PixelView.light_dir`), so after the camera turns the view each frame
  main.gd aims it again (`Sky.follow_view`): aimed by last frame's view, the light lagged behind the walls' shear
  in a turn and the shadows on the sides of a cliff's steps went out turning one way. Cloud shadows
  (`cloud_light` in `shaders/common.gdshaderinc`; none with «Shadow quality» off) fall along the light: `cloud_slant`, set by `_aim_sun`, moves the
  point looked up by its height (at most `CLOUD_SLANT`), so a shadow's edge goes down a wall at a slant. The more
  clouds close the sky (`overcast()` in `common.gdshaderinc`, as Sky's `overcast`), the lighter the sun's shadows
  (`SHADOW_DEEP` → `SHADOW_DEEP_OVERCAST`) and the softer their edge: `sun_reach` dithers the shadow map's soft rim
  instead of cutting it at half, and Sky draws the shadow map at a half and a quarter of 2048 (`SOFT_MAPS`,
  `SOFT_SIDE`, never finer than the settings ask; with a margin so it is not redrawn back and forth), which widens
  that rim to 3–4 pixels. A phone or a tablet (its browser or the app) starts with a 1024 map
  (`Settings.default_shadow_map`, the test setting «Карта теней»), anything else with 2048: a dense wood's shadows
  filled a phone's 2048 map at a cost of 10 FPS. Its overcast maps are the same as a desktop's. In the Android
  app (and any renderer drawing through the RenderingDevice, `Sky.needs_decoy`) a decoy light that casts and
  lights nothing joins the world before the sun and takes half the map, which is drawn twice as wide
  (`DECOY_MAP_MAX`): Godot 4.5.1 otherwise broke frames on camera turns there ([pitfalls](rendering/pitfalls.md)). A biome's
  own mist (`Biomes.mist`: swamps, bogs, mangroves) lies under the fog of the weather near the player (`_ease_mist`:
  the biome underfoot looked up every second, eased in at `MIST_EASE` a second): thin by day, thick at dawn and
  dusk, gone in rain, snow and storm wind.

**The front of a downpour** (`src/shared/game/nature/rain_front.gd`, decision 323, item 7). A downpour and a thunderstorm (the
weathers with `front`) do not begin everywhere at once: when the weather changes to one out of a dry one (not in winter, not
with nobody in the world), a line sets out `LEAD` world units upwind of the first of the players and goes with the wind at
`PACE`, a little slower than one runs; there is a line every `APART`, so those far apart wait two minutes at most. Before the
line `Clock.felt_at` gives the weather as it was (`front_was`), so nobody gets wet or cold of the rain, and the world's `rain`,
`haze`, `wet` and `puddles` wait till the first line has come (`waits`); right behind it, for ten seconds (`THICK`), the rain
wets a body, fills a barrel and puts out a fire in the open `THICK_RAIN` times as fast (`rain_share`). The wind does not turn
while a front is on its way. The clock carries it in its snapshot (`front_gone`, `front_from`, `front_way`, `front_was`) and
does not save it: a world loaded has the rain everywhere. A client's copy (`RemoteClock.FRONT_HOLDS`) keeps the rain and the
wet of the ground as they were till the line is past its player; the front is heard from `Nature.FRONT_HEARD` world units off.
Weather set at once (`settle_weather`: photos, the benchmark) has none. Drawing: `rain_wall.gd`
([camera-effects.md](rendering/camera-effects.md)).

**Heat lightning** (`src/shared/game/nature/heat_lightning.gd`, decision 323, item 8). `FORE` 0.1 of a day before a thunderstorm (the
dry one too) comes, and while its front is still on the way, the edge of the picture on the side it comes from flashes without a
sound. `HeatLightning.near` tells how near the storm is to a place, 0..1, out of the clock alone (`storm_in`, `storm_kind`, the
front), so nothing of it is saved or sent; none in winter, nor with the weather pinned (no storm is rolled then). The storm's own
lightning, its thunder and the strikes that set trees on fire (`Wildfire`) begin at a place once the front is within `SILENT`
world units of it (`waits`). While it plays (`plays`) the crops on wet ground grow `RIPENS` 3 times as fast (not the weeds nor the
saplings; `WorldActions._ripened`, caught up by the far beds as the days are), and a fish comes to a float `LURE` 1.2 times as
often; it opens the book's article `weather_signs`. Drawing: `heat_flashes.gd` ([camera-effects.md](rendering/camera-effects.md)).

**Whirls of wind** (`src/shared/game/nature/whirls.gd`). On a clear dry day dust devils wander over the dry lands (summer; in
the deserts spring and autumn too), and in autumn whirls of fallen leaves through the woods. Nothing of them is saved
or sent: the land is laid out in tiles of `TILE`, every `PERIOD` seconds of play a tile may give one, and its place, size
and strength follow from the world's clock alone, so the server and every client have the same whirl in the same place.
One lives `LIFE` 60 s, coming up over `RISE` and dying away over `FALL`; none at night, in winter, in rain or snow, in a
strong wind, over water, a roof or what is built, nor while the world's time stands still. Whoever stands in one is
carried round and along with it by about a cell a second at most, unhurt (`Whirls.push`, `Body.whirl_drift`,
[body.md](character/body.md)). Drawing: `whirl_air.gd` ([camera-effects.md](rendering/camera-effects.md)).

**A waterfall's rainbow** (`src/shared/game/nature/spray_bow.gd`). By day under a clear sky a small rainbow stands in the spray of
a waterfall (a drop of `Falls.DROP` 2 levels or more, `src/shared/world/falls.gd`); none at night, under clouds, in rain,
snow or fog, in an eclipse, nor over ice. `SprayBow.strength` tells it from the clock alone, so nothing of it is saved or sent. Who
stays within `BY` 8 cells of the fall for `STAY` 10 s grows calm as from a tea (`Vitals.calm`, `CALM` 180 s, kept up while
they stay: sleep rests faster), and a fish comes to a float that near `LURE` 1.15 times as often (`Fishing.step`).
Drawing: `fall_bow.gd` ([camera-effects.md](rendering/camera-effects.md)).

**Hot springs** (`WorldCells.water_heat`, the biome's field `water_heat`: the volcanic land's). Their water never freezes
(`frozen_at`, `ice_margin`; the mesh marks its faces for `water.gdshader`, `WaterMesher.HOT`, their falls too), the snow is
thawed round them (`fx.warm_water` in the heat map of `effects_fires.gd`), and steam stands over them all year, thin in
summer and thick in the cold: `hot_springs.gd` ([camera-effects.md](rendering/camera-effects.md)). Bathing:
[character/bag-vitals.md](character/bag-vitals.md).

**Steam after a summer rain** (`src/shared/game/nature/summer_steam.gd`, decision 323 item 9). When the sun comes out by day while water still
runs off the roofs (`Clock.dripping`, a little over two minutes after a summer rain), the ground and the roofs steam; none under
clouds, in rain, in a strong wind or in a land of sand storms. `SummerSteam.strength` tells it from the clock alone, so
nothing of it is saved or sent. A whole steam makes up `SHROOMS` 0.6 of the growth of the plants with `after_rain` (`Clock.shrooms`), so
puffballs come up in about half the time, and an animal that fears people notices one from down to `HIDES` 0.75 of its usual distance
(`Wildlife.notice`; one already fleeing as ever). Drawing: `steam.gd` ([camera-effects.md](rendering/camera-effects.md)).

**Data.** Weather and the calendar are constants of `clock.gd` (not yet moved into the mods' data, it is in the
MVP plans); sand storms — the biome's flag `sandstorms`; whirls — the biome's `whirl`: `dust`, `leaves` or none.

**Limits.** The length of the day by season: sunrise and sunset 4–20 in summer, 8:30–15:30 in winter, 6–18 in the
middle of spring and autumn (`Clock.DAY_SHARE`). From the autumn's equinox to the spring's the sun also goes lower (`Clock.low_sun`,
`Sky.SUN_LOW`): shadows at noon 2.7 times as long at midwinter, blue on the snow under a clear sky (`LOW_SUN_AMBIENT`), the sun
warmer and stronger (`LOW_SUN_GAIN`), as flat ground catches less of a slanting light. The morning fog and the swamps' mist go by
the sun's time (`sun_time`), not the clock's. The scene's time in screenshots is sunny (`tools/shot.gd`).

**Tests.** `tests/unit/nature/clock_test.gd` (`clock`, `weather`), `whirls_test.gd` (`whirls`), `spray_bow_test.gd` (`spray_bow`),
`rain_front_test.gd` (`rain_front`), `heat_lightning_test.gd` (`heat_lightning`), `summer_steam_test.gd` (`summer_steam`).

**In more detail.** `plan/design/time-seasons.md`.
