# Collectible cards

Status: ACTIVE (decision 253, 2026-12-22).

**Purpose.** An album of cards, each a picture of something the game has: a land, a weather, a beast, a trade, a fight,
a road, a building, a dish, a find, company. Its parts are got for meeting or doing the thing itself, four parts make the
card's sketch, three equal cards of a grade make one of the next, up to the fifth: sketch, copper, silver, gold, gem
(4, 12, 36, 108, 324 parts). The cards give nothing but their looks: no number of the game depends on them.

**Files**
- `content/*/data/cards.yaml` (the game's 134 in `content/core/data/`) — the records, kind `cards`, additive; the fields
  are told in `src/shared/content/content_schema.gd`. `content/core/cards/<id>.png` — their pictures.
- `src/shared/content/cards.gd` — the registry: `ALL`, `BY_ID`, `SHELVES`, `WAYS` (deed → what with → cards), the ten shelves
  `CATEGORIES`, the five `GRADES`, `PARTS` 4 and `SAME` 3. A card none of whose ways is left (its beast's bundle is off) is
  not in the album.
- `src/shared/game/album.gd` — a character's album (`who.album`): of each card the parts, how many of each grade, the best
  grade ever, the day; the parts that fit any card (`wild`); the ready blueprints being built (`works`).
- `src/shared/game/card_deeds.gd` — `session.deeds`, the server's ear for what is worth parts.
- `src/shared/game/card_things.gd` — a card as a thing (the item with `card: true`, `core:card`): its slot's text is
  `<card id>|<grade 0..4>`; `take_out`, `put_in`, `read` (nothing for a text that is no card). In a cell of the bag, the
  hotbar, a chest or a trade it has the inner glow of its grade, as other things have that of their quality
  (`ItemIcons.glow_of`, `HotbarSlot.CARD_TINTS`): paper, copper, silver, gold, and a gem card's colours round the cell.
- The client: `src/client/ui/album_grid.gd` (the book's tab), `album_card.gd` (a card's page), `card_viewer.gd` (a card on
  the whole screen), `card_stage.gd` (the card alive: rocking, the finger, the phone's tilt, the flip into another grade),
  `card_face.gd` + `shaders/card.gdshader` (the drawing), `card_sheet.gd` (small cards drawn once), `card_names.gd` (the names
  on the plates), `card_ways.gd` (what the parts are got for, in words), `src/client/common/card_mini.gd` (a card in a few
  points: wall, bag, message), `src/client/view/card_model.gd` (a card on a wall).
- `tools/art/cards/` — the sources of the frames and the pictures ([its README](../../tools/art/cards/README.md)).

**What gives parts.** A way of a card names a deed (`event`) and what it is done with. Acts come by the signals the rules
have already (`WorldActions.met` and `did`, `Workshop.made` and `beside`, `Wildlife.bit`, `Trades.swapped`, `Duels`,
`Plans.changed`): `killed`, `tamed`, `bitten`, `gathered`, `fished`, `made`, `station` (made at it), `harvest`, `giant`,
`crossing`, `found`, `caught`, `weapon` (a beast killed with it), `duel`, `training`, `built` (a ready blueprint none of whose
ghosts is left, 0.7 of it standing), `blocks` (50 laid), `crew`, `trade`. What nothing tells of is looked at every
`CardDeeds.LOOK` 2 s round each player in turn: `land`, `weather`, `sky` (aurora, rainbow, fireflies, falling leaves, fog on
the ground, a forest fire), `phenomenon`, `near` (a beast within 10 that does not flee), `road` (so many units on foot, by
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
its name and how far the next one is. A card nothing was got of is dark, with the shelf's sign and a question mark; its page
says how it is earned all the same. The dots follow the book's rule ([ui/kit.md](ui/kit.md) «Dots and novelty marks»): the
marks are `k:<id>` (first got) and `k:<id>:<grade>` (can be put together in it), an arrow in the corner says the same without
a dot. The page of a card and the viewer hold one `CardStage`; everything else is still pictures: `CardSheet` draws two small
cards a frame by the same shader into one texture and draws each again only as it changes.

**The drawing.** `card.gdshader` is a canvas shader that walks a ray of the turned card, cell by cell of its 248×312 canvas,
through the frame's heights (the frame, its bosses, the gem's facets) and past the window into the scene's own relief. The
card is 192×272 in the middle of the canvas, the rest is for what sticks out of its frame, the last 12 at each side for the
tips of the gem's crystals alone (`CardFace.BODY` is the canvas without them). A grade's frame is
`assets/ui/card_frame_*.png` (normal, tone, material, foil, phase, height, kind, glow, packed), the tones of its materials a
shelf's rows of `card_palette.png`. The look at rest is lit from the upper left; the foil's colours go by the turn, so a
still card shows its foil too. Four textures. The preview page with the same shader, one card alive on the whole screen, ran
at 90 fps on the owner's phone (2608×1200); in the game the benchmark's run «Новинки» times it (case «a gem card on the
screen»).
- `CardStage` moves the card: its own rocking by grade, a spring after the finger, the phone's tilt from
  `Input.get_gravity()` in the APK alone (`project.godot` `sensors/enable_gravity.android`), taken from how the phone was held as the
  card was opened, with a slow drift back to the middle.
- A card that moves (`CardFace.moving`) is drawn `AROUND` past its control on every side: only the screen cuts it as it turns,
  leans or comes near. The shader lets the rays go that pass the card by. Nothing it stands in may clip (`clip_contents`).
- A flip asked for in the middle of another shows the last one asked for: before the card stands edge on it turns into that
  one at once, later it turns away once more from where it is.
- `LIGHT` is a word of the shader language's own (the lamp is `LAMP`), `fragment()` of a canvas shader may not `return`, and a
  layer beside the HUD sets its theme and NEAREST itself.

**The pictures.** A PNG of 184×220 panels side by side: the scene, what is behind the thing that stands out, heights, the
sketch's lines. They are shot in the game itself with its depth (`tools/art/cards/shot_depth.gd`), so the window goes as deep
as the world does. A mod's card may give a plain picture of 184×220 (one panel): it lies flat behind the frame; a card without a
picture shows a dusk. `mini` is the picture in 12×18 points and 16 colours for what is too small for the shader
(`make_cards.py minis`); a card without one gets it from its picture.

**Tests.** `tests/unit/album_test.gd` (the rules, the deeds, the things, the records), `net_requests_test.gd`, `security_test.gd` and
`request_fuzz_test.gd` (the requests), `save_test.gd`, `server_test.gd` (the album over a restart). Pictures:
`tools/shot.gd` shots `cards-album`, `cards-page`, `cards-unknown`, `cards-viewer`, `cards-wall`, `cards-bag`, `cards-part`.
