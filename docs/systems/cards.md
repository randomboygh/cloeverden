# Collectible cards

Status: ACTIVE (decision 253, 2026-12-22).

**Purpose.** An album of cards, each a picture of something the game has: a land, a weather, a beast, a trade, a fight,
a road, a building, a dish, a find, company. Its parts are got for meeting or doing the thing itself, four parts make the
card's sketch, three equal cards of a grade make one of the next, up to the fifth: sketch, copper, silver, gold, gem
(4, 12, 36, 108, 324 parts). The cards give nothing but their looks: no number of the game depends on them. The things one
collects, the trophy fish and those of the beasts, the insects, the curios and gems, are cards themselves («Collections»).

**Files**
- `content/*/data/cards.yaml` (the game's 184 in `content/core/data/`) — the records, kind `cards`, additive; the fields
  are told in `src/shared/content/schema/cards_schema.gd`. `content/core/cards/<id>.png` — their pictures.
- `src/shared/content/cards.gd` — the registry: `ALL`, `BY_ID`, `SHELVES`, `WAYS` (deed → what with → cards), the ten shelves
  `CATEGORIES`, the five `GRADES`, `PARTS` 4 and `SAME` 3. A card none of whose ways is left (its beast's bundle is off) is
  not in the album.
- `src/shared/game/player/album.gd` — a character's album (`who.album`): of each card the parts, how many of each grade, the best
  grade ever, the day; the parts that fit any card (`wild`); the ready blueprints being built (`works`).
- `src/shared/game/player/card_deeds.gd` — `session.deeds`, the server's ear for what is worth parts.
- `src/shared/game/player/card_things.gd` — a card as a thing (the item with `card: true`, `core:card`): its slot's text is
  `<card id>|<grade 0..4>`; `take_out`, `put_in`, `read` (nothing for a text that is no card). In a cell of the bag, the
  hotbar, a chest or a trade it has the inner glow of its grade, as other things have that of their quality
  (`ItemIcons.glow_of`, `HotbarSlot.CARD_TINTS`): paper, copper, silver, gold, and a gem card's colours round the cell.
- The client: `src/client/ui/book/album_grid.gd` (the book's tab), `album_card.gd` (a card's page), `card_viewer.gd` (a card on
  the whole screen), `card_making.gd` (how it is put together, shown there first), `card_stage.gd` (the card alive:
  rocking, the finger, the phone's tilt, the flip into another grade, its way out of the light),
  `card_face.gd` + `shaders/card.gdshader` (the drawing), `card_sheet.gd` (small cards drawn once), `card_names.gd` (the names
  on the plates), `card_ways.gd` (what the parts are got for, in words), `src/client/common/card_mini.gd` (a card in a few
  points: wall, bag, message), `src/client/view/models/card_model.gd` (a card on a wall).
- `tools/art/cards/` — the sources of the frames and the pictures ([its README](../../tools/art/cards/README.md)).

**Collections.** 55 things are cards by themselves: 28 trophies (15 fish, 13 of beasts), 10 insects, 17 curios (finds and gems), on the shelves
`Cards.COLLECTIONS` after the album's ten. The record of such a card has `of`, the item it is of, stands in `data/cards.yaml` of that
item's bundle and has no ways: nothing is put together, the thing itself is the card. It is in `Cards.OF` and `Cards.KEPT`, not
in `ALL`, so the album, the card as a thing and `album_kit` know nothing of it.
- **Its grade is its size** (the user's pick, 2026-12-25; `src/shared/game/player/specimens.gd`). As a thing comes out of the world its size is rolled in
  the record's `size` [from, to] of `unit` (a fish has its weight, `catch_weight`), small ones oftener; one in ten passes `LINE` and is a fine one,
  copper, silver, gold or gem by how far past it is (`FROM`; a gem is some one in a hundred). It comes apart from the others with the text
  `<size>|<who found it>`, as a trophy fish does; any other is a sketch and lies in its stack. Measured is what a net catches, what is dug up, lies on
  the shore, is moulted, the pearl of a mussel, the things of a found chest (`come`, `fine_of`, `lay`), of a heap no more than `MEASURED`.
- **The trophies of beasts** (`content/animals/trophies/`, `Specimens.of_beast`; the user's picks 1А, 2А, 3А, 2026-12-28): horns, tusks, a claw, a
  fang, a skull, a lock of a mane, plumes, a slough. A grown wild beast leaves its kind's `trophy` by its body in about one killing of three; some are
  found in peace, cast on its land ([wildlife/data.md](wildlife/data.md) «Trophies»). They stand on the shelf of the trophies after the fish and carry a sign
  of their own, antlers (`sign: hunt`, `Cards.sign_of`). Any of them, an ordinary one too, hangs on a trophy board and in a case for insects.
- **Whose it is.** On the ground, in a found chest, in a mussel a fine one has no name yet (`<size>|`). Whoever has it in the bag first gives it theirs, and the
  book keeps the size if it is the largest of its kind they got (`Workshop._name_finds`, `Knowledge.records`). Given or traded it stays that finder's.
- **Spent** are the ordinary ones first, then the least fine (`Inventory.remove`); a fine gem is not laid as a block, the wall would forget its size.
- **Told** by `Knowledge.find` (the thing, its size, whether its card is new: the first of its kind or a richer grade than any before) and over the
  network by the event `finds` [[item, size, new], …], `FINDS_MOST` kinds at most and never on joining. `src/client/ui/book/find_shows.gd`: a new card comes
  over the whole screen, the thing itself turning in the light first (`CardFace` `whole`: a body with two sides), and flies into its cell of the bag; another
  fine one is a line with its small card (`Hud.find_note`), an ordinary one says nothing. The show waits till nothing lies over the world
  (`EntryCards.free_now`) and `AFTER_BLOW` seconds after a blow, `MOST` of them wait. As it comes by itself, the stick, the buttons and the world's
  fingers are let go of first (`HudMenus._let_go`: a paused tree never hears them lifted), presses do nothing in its first `GUARD` seconds, and where the
  world goes on behind it a blow puts it away. There are none in the game of a test, a tool or a bot (`on`), where nobody would put it away.
- **Seen again** by two taps on its cell of the bag, a tap on what the other gives in a trade, on its place in a case, on a trophy board, on a fossil set
  down (`Hud.show_find`), and in the book: the shelf shows each in the best grade there was, its page (`thing_page.gd`) the size each grade begins at and the
  record. Its cell glows as a card's does. In the bag the name of one chosen leads to that page, as any other thing's
  ([ui/hud.md](ui/hud.md) «The name that opens the card»); its size and who got it stand under the name, as much of that as three lines
  hold (`InventoryWindow.names_of_find`, `ThingLink.fit_first`). On a wall the frame, the cork and the rim are of the grade's metal
  ([crafting/placed.md](crafting/placed.md); the user's pick «А», 2026-12-25).

**What gives parts.** A way of a card names a deed (`event`) and what it is done with. Acts come by the signals the rules
have already (`WorldActions.met` and `did`, `Workshop.made` and `beside`, `Wildlife.bit`, `Trades.swapped`, `Duels`,
`Plans.changed`): `killed`, `tamed`, `bitten`, `gathered`, `fished`, `made`, `station` (made at it), `harvest`, `giant`,
`crossing`, `found`, `caught`, `weapon` (a beast killed with it), `duel`, `training`, `built` (a ready blueprint none of whose
ghosts is left, 0.7 of it standing), `blocks` (50 laid), `crew`, `trade`. What nothing tells of is looked at every
`CardDeeds.LOOK` 2 s round each player in turn: `land`, `weather`, `sky` (aurora, rainbow, fireflies, falling leaves, fog on
the ground, a forest fire), `phenomenon` (one that brings a run of fish is met by seeing one of them near, not by standing in
its woods), `near` (a beast within 10 that does not flee), `road` (so many units on foot, by
night, in snow, in rain, on ice, under the earth, on the heights, swimming, by boat, by raft, up a ladder), `fire` and
`music` (with another). A new deed: its word in the schema, `deed(who, event, what)` where it happens, its line in
`CardWays` (`[card_way_*]`).

**How many.** The first deed of a game day gives a card its way's `parts` (2 unless told), each next one 1, not sooner than
`Album.PAUSE` 0.12 of a day after, at most the card's `most` (5) a day. A way of 4 parts or more is a rare thing: an act
gives them all each time. So a day's play brings a card about five parts and a gem is some 45 hours of play with it. One paid
deed in twelve (`CardDeeds.WILD`) also brings a part that fits any card; a tap on the page adds it.

**Requests** (`src/server/requests_social.gd`; protocol 25): `album_make [id, grade]` puts together every card of that grade
there are parts or equal cards for, `album_wild [id]`, `album_take [id, grade]` a card into the bag, `album_put [slot]` one from
the bag into the album. The event `album` [whole, {id: what is kept}, wild, [[id, parts], …]] tells what changed and what
has just come (the message of a part). In single player the answer comes at once, also while the world stands still.
`album_kit`, the playtest's «Give all cards», with the right to cheat alone: every card in each grade.
A card taken out and put into another's album is a gift; nothing is made of nothing: the album loses what the bag gets.

**The page.** `KnowledgeBook` tab `album`: a column of ten shelves, three cards in a row, each in the best grade it ever had,
its name and how far the next one is. The cards are as wide with the list's bar as without it (`AlbumGrid._lay`): wider ones are taller, and a bar that came and
went by that stopped the game at some heights of the window. A card nothing was got of is dark, with the shelf's sign and a question mark; its page
says how it is earned all the same. The dots follow the book's rule ([ui/kit.md](ui/kit.md) «Dots and novelty marks»): the
marks are `k:<id>` (first got) and `k:<id>:<grade>` (can be put together in it), an arrow in the corner says the same without
a dot. The page of a card and the viewer hold one `CardStage`; everything else is still pictures: `CardSheet` draws two small
cards a frame by the same shader into one texture and draws each again only as it changes; laid anew it is wiped in that
very frame, before the first of them is drawn.

**Putting together.** `AlbumCard.made` (id, grade, how many) opens the viewer with `CardMaking`: the four parts or the three
equal cards fly in one by one, hang there, the cards go round one another ever faster, all of it turns into light and
bursts, and the new card comes out of it turning over (`CardStage.come_out`), 2.7 s for a sketch, 4.6 for a gem. A tap brings it
to the burst, the next one to the card at rest; its name comes only then. `SHOWS` has a row a grade: the richer, the longer
and the more of everything.
- What each step sounds and feels like is asked for there too: `card_lands` for each that comes (louder and stronger), a tick
  `card_turn` as a card goes by before the eye or the new one turns over, `card_made_<1..5>` at the burst, `card_rest`, for gold
  and gem `card_glitter`. A new buzz cuts the one before short, so a tick waits while a longer one goes on (`_feel`).
- The light behind and what flies before the card are drawn in the interface's own pixels: `Layer`, a small picture shown one
  to one, so a ray at any angle has steps, as all of the game's edges have. It is drawn in just the frames it is shown in
  (`show_it`; [ui/pitfalls.md](ui/pitfalls.md) «A picture drawn apart»). The setting «Screen shake» holds here as well.
- A part of a sketch is the sketch's face with one part of it alone (`part_from`), a card turning into light its `lit`.
- «Testing → Debug → Effects and phenomena» plays it for each grade with any card, the album stays as it is.

**Putting away.** A tap beside the card, Esc or «back», and `CardViewer.close` sends it to where it lies: whoever opened the
viewer gives it `home` (`Hud.show_card`, a callable), the rectangle of the canvas it has there now: its place on the page
(`AlbumCard.place_of`), its cell in the bag, a chest or a trade (`Kit.place_of`), the wall it hangs on (`Gathering._hung_at`).
Asked again every frame, so it comes to a place that moves; with none in sight the card goes off into the light.
- It comes a little nearer, turns over as many times as its grade has it (`OVERS`) and flies ever faster, 0.46 s, one just put
  together 0.74 s and shedding what its burst was of (`CardMaking.shed`); there it knocks (`CardStage.knock`), and one just put
  together throws its last sparks and a wave of light (`land`). The dark goes out meanwhile, and the world
  is sharp again as soon as it begins to leave (`leaving`, `Hud.system_menu_open`); one's own world stands still till it lands.
- `closed` tells whoever lent the card that it is back, `landed` whether it flew in; the page's own stage then rocks on from
  where the viewer's is (`AlbumCard.lend`, `take_back`, `CardStage.go_on`), so nothing jumps. What is left of the show takes no
  taps and frees itself.
- A second tap on the way brings it there at once; a show broken off in the middle only fades (`BROKEN`); `close(true)`, by
  which other windows close it, ends all of it in that frame. Sounds `card_off`, `card_lands`; buzzes `card_turn`, `card_lands`.

**The drawing.** `card.gdshader` is a canvas shader that walks a ray of the turned card, cell by cell of its 248×312 canvas,
through the frame's heights (the frame, its bosses, the gem's facets) and past the window into the scene's own relief. The
card is 192×272 in the middle of the canvas, the rest is for what sticks out of its frame, the last 12 at each side for the
tips of the gem's crystals alone (`CardFace.BODY` is the canvas without them). A grade's frame is
`assets/ui/card_frame_*.png` (normal, tone, material, foil, phase, height, kind, glow, packed), the tones of its materials a
shelf's rows of `card_palette.png`. The look at rest is lit from the upper left; the foil's colours go by the turn, so a
still card shows its foil too. Four textures. The preview page with the same shader, one card alive on the whole screen, ran
at 90 fps on the owner's phone (2608×1200); in the game the benchmark's run «Новинки» times it (case «a gem card on the
screen»).
- What it costs goes by the pixels it is drawn at and the steps of a ray, so (2026-12-27, the same picture as before): the
  sparks of gold and gem are worked out once a corner, in `vertex()`, and handed over packed (`sparks`; at every pixel they were
  40 % of a gem card); a ray asks for the edge of what stands out (`stands`, five looks at the picture) only where that could be
  so high; a thing shown alone is drawn only where it is and begins no higher than it is (`CardFace._find_body`, looked for once
  in its picture; uniform `box`), a fifth of the work of the whole canvas. A cover of the whole screen that has gone clear
  (`CardMaking._flash`, the light behind) is hidden: clear, it is still drawn at every pixel.
- In a world of one's own the game is paused under the card and the world is not drawn once it is blurred
  (`Main._still_behind_menu`); on a server it goes on, but its picture stands still under the blur just the same
  (`Hud.card_covers`; on the card's way off it is drawn again), and «Авто» counts none of those frames (`AutoQuality`).
- `CardStage` moves the card: its own rocking by grade, a spring after the finger, the phone's tilt from
  `Input.get_gravity()` in the APK alone (`project.godot` `sensors/enable_gravity.android`), taken from how the phone was held as the
  card was opened, with a slow drift back to the middle.
- A card that moves (`CardFace.moving`) is drawn past its control, as far as it reaches in its turn (`CardFace.reach`): only
  the screen cuts it as it turns, leans or comes near. Nothing it stands in may clip (`clip_contents`).
- The shader lets the rays go that pass the card by and begins the others where they come over it: under its grade's `high`
  (`CardFace.LOOKS`; no point of the frame is higher, `album_test` measures the picture), and at its side when it stands
  nearly edge on. Without that the steps ran out there and the card was gone for a few frames of every flip.
- A flip asked for in the middle of another shows the last one asked for: before the card stands edge on it turns into that
  one at once, later it turns away once more from where it is.
- `LIGHT` is a word of the shader language's own (the lamp is `LAMP`), `fragment()` of a canvas shader may not `return`, and a
  layer beside the HUD sets its theme and NEAREST itself.

**The pictures.** A PNG of 184×220 panels side by side: the scene, what is behind the thing that stands out, heights, the
sketch's lines. They are shot in the game itself with its depth (`tools/art/cards/shot_depth.gd`), so the window goes as deep
as the world does. A mod's card may give a plain picture of 184×220 (one panel): it lies flat behind the frame; a card without a
picture shows a dusk. `mini` is the picture in 12×18 points and 16 colours for what is too small for the shader
(`make_cards.py minis`); a card without one gets it from its picture. The things of the collections are drawn, not filmed: a relief each, before a
filmed scene (`make_cards.py things`); each goes whole into the windows of copper, silver and gold (`fits`), a gem's alone lets it stand before the frame.

**Tests.** `tests/unit/ui/album_test.gd` (the rules, the deeds, the things, the records), `specimens_test.gd` (the collections: sizes, names, spending,
cases, shows), `net_requests_test.gd`, `security_test.gd` and `request_fuzz_test.gd` (the requests), `save_test.gd` (the album by hand, a card put away to
its page, its cell, its wall; a find got, pinned, looked at and taken off),
`server_test.gd` (the album over a restart). Pictures:
`tools/shot.gd` shots `cards-album`, `cards-page`, `cards-unknown`, `cards-viewer`, `cards-making`, `cards-wall`, `cards-bag`, `cards-part`.
