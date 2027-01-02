# The UI kit

Part of [Interface and settings](../ui.md). The parts windows are assembled from.

**The UI kit** (`src/client/ui/kit/`, decision 2026-11-11, option Б). Windows are assembled from ready parts,
not drawn anew. A window's frame, place and size are `KitWindow`'s (`window.gd`), without exceptions (UI-12). A new
window is made from the kit too, and a new shared part is added to the kit and to the «Interface gallery».

**Rows of buttons** (the owner's rule, 2026-12-20). In a window's row of buttons the main action — the amber
`accent_button` («Save», «Play», «Agree», «Accept», «Update») or, where none is amber, the one the window is opened
for — always stands on the right, the last in the row; the helpers («Cancel», «Decline», «Undo»,
copy, paste, share) stand left of it. A column of buttons (the host and join screens, the sign) keeps the main one
on top. The panels' lines too: the bag's wide action button and the craft tab's «make» (and the dye vat's
«dye anew») stand on the right, what belongs to the main one joined to its left (the bag's «repair» or «sharpen», a
light's «place»), the helpers and the stations left of them. Buttons that say how the others work are switches
(`StateButton`) and stand apart from those that do something, on top (the owner's layout of the bag, 2026-12-22). Under a
list of things to pick from («World», «Character») it all is one line (the owner's pick, 2027-01-02, `Kit.acts_row`): what is
done with the one picked as joined squares with icons, without words, and the main button in the rest of the line, its words in
two lines where they are long. A hint of such a square begins with the act's name (`Kit.named`), as a held finger shows it; one
that only some of the things have (the copies of a world) is hidden for the others and stands last, so the rest keep their places. Shown
in the gallery's «Buttons».

**Back and close** (the owner's rule, 2026-12-26). They stand in the window's head, never in a row at the bottom. The
cross in the right corner closes the window from wherever it is. The arrow «Back» in the left corner goes to the screen
before inside the same window (a page of the settings under its own, a record of the content editor, a mod of «New
game», the knowledge book's history) and shows only while there is one; Escape does the same, and closes the window from
its first screen. The main menu's pages have the arrow alone. `KitWindow.build(title)` makes the head; a window that
builds it itself calls `make_head(text, on_close, parts)` (`parts`: more buttons left of the cross); `show_arrow(on)`
shows the arrow, `back()` is what it does, `close()` what the cross does (`back()` unless the window says otherwise). A
title too long for its room is written in the usual letters. A window that asks a question keeps «Cancel» beside its
answer and has no cross (`closes = false`: a consent, a trade, the mirror, leaving a server), nor has the pause, whose
way out is «Continue».

**The arrow of a way on** (the owner's pick, 2026-12-22). A button of a menu that leads to another page in the same panel or window
has an arrow «>» at its right end: `Kit.leads(button)`. In the main menu they are «Multiplayer» and «Editors»; in
the settings the wide buttons that open one of the window's own pages (`SUB_PAGES`: «Keys», «Privacy policy»,
«Analytics», a row with `"leads": true`) and «What's new» of «Testing». A button that opens a window has none («Settings»,
«What's new», «Single player» of the main menu, every button of the pause, «UI gallery»), nor has one that acts at once
(«Continue», «Exit») or goes back. The arrow is drawn over the button's face in the colour of its words, paler
(`LEAD_ALPHA`): the words, centred ones too, keep their place, and a dot keeps its corner. A square button of a row that
opens a page (`choice_rows.gd`, `open`: the mods of «New world») has the same picture. Mark every new one. Shown in the
gallery's «Buttons». One thing that opens a window has an arrow too, amber and right after its words: the name of the chosen thing
in the bag and the craft tab (`ThingLink`, [hud.md](hud.md) «The name that opens the card»), as with no frame nothing else
tells that it is a button (the user's pick, 2026-12-25).

**One streak to a line** (the owner's rule, 2026-12-22). Every edge of a frame that faces the sun or the moon is lit
([maps-settings-debug.md](maps-settings-debug.md) «The sun's glint») and has a streak of light: the upper one, and the side
towards the light while it is well to one side. Edges that stand on one line, across or upright, share one streak, and as
the light goes over the sky it runs through every one of them:
- Upper edges on one level, those of tabs, buttons, panels and octagons alike, have one: at the line's right end at sunrise,
  in the middle at noon, at the left end at sunset, passing from frame to frame over the gaps.
- Sides on one upright (a list's rows, buttons one under another) have one in the same way: low at sunrise and sunset, up
  as the light climbs, none while the light is overhead.
- An edge alone on its line has a streak of its own, a window's frame too. So each row of a list has one on its upper edge.
- The windows, the game's screen behind them and the messages over it are apart, and so is a window that lies over another.
- The state's panel is lit by itself too, though it stands level with the top buttons: the bag brings it up, and the
  buttons' streak must not jump as it comes and goes (the owner, 2026-12-31; `GlintLines.set_screen`, `alone`).
- The streak is a quarter of its line, 60 px at most (43 px upright): in a row of buttons it lies on two or three at once
  (the owner's pick of three lengths).

`GlintLines` (`src/client/common/glint_lines.gd`) finds the lines by where the frames stand: a new window, list or row needs
no mark. The test window of the rule is in the gallery's «Windows» (`LightWindow`, shot `ui-gallery-light`).

**Titles** (the owner's rule, 2026-11-02; written here by audit 2026-12-03 UI-109). A tab carries no big title: the
tab's name names its page, so a page under a tab row starts with its rows (or a section strip, an icon and a title),
never with `Kit.title`. The big amber `Kit.title` is a window's own heading only, one per window above everything
in it: the settings, the host screen, the map, the content editor and `KitWindow`'s `heading`.
- `kit.gd` — static parts: a window title, a caption, an explanation; a window button (plain, amber
  `accent_button`, darker pressed, faded when disabled, not lit under the cursor: a tap leaves it there; one of two lines, a
  world or a server, has 4 px between them from the theme, as a label: the pixel font has none of its own), a square one with an icon `icon_button`, one in the panel frame for the game screen
  `framed_button` (the HUD buttons, the strip's arrows), the switch `check` (`switch.gd`: in pixels: a pill track in a dark edge and a round knob in a thick one, off — dark track and pale knob on the left, on — dim amber track and amber knob on the right; the round ends are pixel circles drawn by pixel art's rules — even steps that never grow towards the diagonal, the same on every side (`_round`); inside its edge the track's ends follow the knob's steps (`_round_around`), so the room between them is one pixel all round — the text to its left); the input field `field` (the caret
  and tab switching in the browser — `TextField.fit`) and one of several lines `text_box` (`TextField.fit_box`: it stands
  in a list, so a finger dragged over it scrolls the list, or its own lines while it has the keys and more of them than
  show; the hint is in words, not a key); both take only so many letters, since a page pasted by mistake stopped the game:
  a field the bound given or `FIELD_MOST` 512, a box twice what is kept of it (`text_box.gd`, `TextBox`; in the browser the
  page cuts what the phone's keyboard writes, `TextField.cut_at`), so no window makes a bare `LineEdit` or `TextEdit`
  (`text_fields_test`); column, row, inset; `clear`, which empties a container for it to be filled anew; a scrolled list `scroll` (also by
  finger, `DragScroll`, with insets as in the settings: on the right as on the left, more only for a shown bar); the look of the screen's big buttons `octagon_look`,
  semi-transparent ones `see_through` (icon edged dark by `UiStyle.outlined`, like the letters), light white see-through ones over the world `glass_button` (`UiStyle.glass_button`: frame 45 %, fill 30 %, white letters edged dark; the chat's quick phrases), a colour sample `swatch`; the section strip `section` (a pale line with an icon and a name between groups: the chests in the inventory, the sections of the settings and of the server window). Sizes: `BUTTON_H` 30, `FIELD_H` 26, `SQUARE`
  32.
- `window.gd` — a window over the screen's shadow (`backdrop`, set before `build`; none for one over a shaded screen
  of its own, the content editor, and for a system window whose blur darkens the world behind, the knowledge book): `build(title)` gives the panel and the column `box`,
  `show_fitted()` lays out at every change of the screen; the panel is centred, and taller than the screen — at the top. Every window is laid out for a screen no taller than the windows' common height (`Kit.window_tall`: two
  thirds of a portrait screen, the whole height of a landscape one), so long windows all stand as tall and scroll
  inside it; the settings and the inventory take the same limit, and the settings' pages cut by it measure their panel, so «Settings», «What's new», «Analytics» and «Detailed data» stand exactly as tall. A window with tabs stands as tall as its longest tab on each («Create a server»). Upright «World» alone may stand taller (the approved picture of decision 454: what the character has in the world picked is over the list). A window sets `layout(screen)` (the heights of lists) and `back()` (what Escape
  does too). «World», «Character», «Join», «Create a server», the sign and the gallery are made so.
  **Two widths** (user 2026-12-15): every window's column is `Kit.WIDTH` (347: one settings row `Kit.ROW` 332
  and a list's room `Kit.BAR_ROOM`), in portrait and landscape; a window of two parts (settings in two columns,
  the knowledge book's list and card, the bag's page and its side panel, the content and voxel editors, the music
  window) takes `Kit.WIDTH_DOUBLE` (695: two rows, `Kit.COLUMN_GAP` and a list's room) on a landscape screen with
  room for it (`Kit.double_fits`, `Kit.window_width`). Rows of a window are `Kit.ROW` wide (less a list's
  insets where it adds more). The main menu stays a narrow column of buttons; the HUD's panels
  (chat, perf) are not windows.
  **A screen with less room than a window takes** (2026-12-22): at 1200 px a phone's short side is 400 UI
  pixels at the usual size of the interface, 300 and 240 at the two larger ones, and a window with its margins
  takes 383. Nothing is cut or drawn past the edges: the window is laid out for a screen as much larger and
  drawn as much smaller (`KitWindow.drawn`, `Kit.window_shrink`), so its rows keep the kit's widths and its lists
  the height of every window. `Kit.shrink(wide, room, up)` gives the scale: 1 where it fits; where a whole number
  of screen pixels per pixel (`Kit.up_of`) costs no more than `Kit.WHOLE_COST` of the size, it is taken, so the
  font's lines stay even (3 on that phone, as at the usual size). The bag (`InventoryWindow.fit_scale`), the
  asks, the messages, the clock, a mode's bar and the main
  menu's name and column use the same function. A container puts its children's `scale` back to 1: only a control
  that stands in no container can be drawn so: `Kit.fit_panel(panel, room)` does it for a panel of its own (the windows
  opened on the map). The phone's keyboard makes no window smaller.
  **The phone's keyboard** (user 2026-12-28) changes neither the size nor the layout of a window: while a field in a
  window has the keys, `KeysFit.safe_rect` leaves the keyboard out, and `keys_lift.gd` (`KeysLift`, every window has one, `lift`)
  moves the window up whole by what `UiFit.seen_rect` leaves: wholly in sight where it fits, else its top, or as much
  higher as the field needs; a box taller than that room, the line written. Only the chat's field, which stands on the
  game's screen, still makes the HUD lower. `UiFit.made_keys` makes up a keyboard for tests and pictures.
  **One scroll in a window** (user 2026-12-28): a list that scrolls never stands in another that does. Either the page
  stands still and its list scrolls («Character»: `LooksBoard.see_rows`), or, where the page is too tall, it scrolls and
  its lists stand in it whole (`LooksBoard.see_all`, the server's log; save_test `_one_scroll`).
  A `full` window (set before `show_fitted`) stands at one size whatever it shows: `Kit.window_tall` high and
  `Kit.window_width(screen, true)` wide, or the screen less the margins (`full_size`, `full_width`); its parts share
  that room. The content editor and its voxel editor are so (user 2026-12-05), and the knowledge book (user
  2026-12-22: no tab or card of it stands larger than another). The gallery is `full` in height
  only: it stands as wide as the settings' one column of rows (user 2026-12-15). A part that asks for more than its
  column still widens a `full` window: a text's least width is counted from the column less the room of a list's
  bar (`KnowledgeBook._card_room`), a name that a language may make long is cut (`text_overrun_behavior`), and a column of
  kinds keeps its arrows within its height (`IconTabs.fit_height`, `within`).
  The window never changes its width while open: `build(title, gap, width)` fixes its column (the parts fill
  it, no part sized to the window's full width), and a list of `Kit.scroll` counts its bar's room in its width
  whether the bar shows or not (with no bar the rows fill that room). Its words keep the kit's
  one edge by themselves (below). When a part asks for other room after the window is
  laid out (a wrapped text measured anew at its width, a note shown), the window fits itself again, and, standing in the
  middle of the screen, goes from under the finger with its buttons. So a text that changes while the player taps keeps
  the room of the longest it may say (`UiStyle.text_tall`, its `custom_minimum_size.y`), and a row of use only at times
  stays in its place, dim (the window of a trade, 2026-12-25; save_test `_trade_stands_still`). A wrapped text
  no container has laid out yet asks for a letter a line, so before a window is drawn smaller for want of room its
  containers are laid out at once and it is measured again (`_sort_now`), its `layout` too: a list given what the screen
  leaves under such a text got nothing (the report's window, 2026-12-22). The same is done for each layout but the first
  of a fit: halves that go side by side have their texts measured at the width they had one over the other. A window
  that went on fitting itself so within one frame filled the engine's queue of calls and took the game down (the code's
  window on a PC, 2026-12-23): past `REFITS` in a frame it is left as it stands, with a line in the journal.
  A window that `fills` (set before `build`) is as large as the screen but the margins, upright too: the whole map, whose
  frame is `UiStyle.solid_panel`, as the whole interface is under it.
  A window stands in the middle of the screen, or at its top where it is taller (`place(screen, s)`); the death screen
  overrides `place`: its panels keep off the middle, where the place of death shows. A window with a second panel beside
  its own or over it says in `layout` how much room that one takes (`beside`): both are drawn smaller where the screen has
  no room for the two, and never lie on each other.
  `fit` covers the screen, sizes the panel (`shape`: `layout`, and how large it is drawn, `drawn`), puts it in its place
  (`stand`) and brings the window over the others; a part that asks for other room fits it where it is, under a window
  opened over it. The bag (`InventoryWindow`) is a window too, one the game goes on round: no shade, the mouse ignored
  outside its panel, a `shape` and a `place` of its own (its cells and rows, the room over the hotbar,
  [hud.md](hud.md)), and it stays where it is among the windows, as the HUD lays it out hidden too. What a window takes on
  the screen is its `panel`'s rect, never the window's own: that one is the whole screen.
- `shade.gd` — the shade behind a window, the pause menu and the sleep screen: as large as its parent but drawn
  over the whole window (`window_rect`), so a phone's camera cutout and a browser's toolbars, outside the safe
  rect the HUD is laid out in, are darkened too. `light(at, r)` leaves an octagon of light in it (`Callouts`).
- `screen.gd` — `KitScreen`, the interface's screen on a layer beside the HUD, for what shows while the HUD is hidden (the
  main menu, the death screen, the photo mode's buttons): it stands at the HUD's place and scale, with its theme and sharp
  pixels, and a `KitWindow` in it is laid out anew as they change. A layer without it shows the engine's own font, smeared.
  The main menu is such a screen itself: its column of buttons and its loading card are no windows but share the screen with
  the game's name over the painted land (`menu_pages.gd`, `_fit`).
- `two_tap.gd` — two-touch buttons: the first paints red, the second does; with `wait` the redness fades by
  itself; `paint` — its own look of waiting (the build and farm palettes light like tabs, «Stop the server»
  changes its label).
- `scroll_keep.gd` — `ScrollKeep`, where a window's lists were scrolled while another page or window stands in
  their place (user 2026-12-15: every window, as the knowledge book did). `keep(key, lists)` when leaving a page,
  `restore(key, lists)` on return (once; nothing kept, nothing moves), `forget()` when the window closes; the static
  `put(list, y)` scrolls a list to `y` now and over the next frames, while its rows made anew are laid out (a
  shorter list for a frame would pull it up); `see(list, row)` scrolls it so that a row is in sight, the same way.
  The settings' pages under their own (`SUB_PAGES`, «Назад»), the
  editor's list of records under a record, the book's screens before «Назад», «New world»'s mods page made anew.
  A window that only hides while another stands over it (the settings under «Витрина интерфейса», the editor under
  the voxel editor) keeps its scroll by itself; a window opened anew starts from its top.
- `choice_rows.gd` — rows «name ‹ value ›»: values, reading and writing, in a circle or to the edges (`stop`),
  straight to the edges (`direct`), skipping a value, «none» (`other`), inactive (`works`), an «open» button
  (the picture «>» unless given);
  focus by keys: up and down pick a row, left and right turn the values (`way(event)` — which way a key points,
  for a page of its own, `StartPage`). A row whose values are only «off | on»
  (or «hidden | shown», `SWITCHES`) is a switch in place of the arrows and the value (a tap on it or on its name turns it, left turns it off, right
  on; `"switch": false` keeps the arrows): every on/off setting is a switch. What an option does is said under its name,
  muted (`about`, the owner's ask of 2026-12-24): beside the switch, where it is a part of its button, or under the whole
  of a row with arrows. Only where the name does not say it, and shortly: a line, two at most; a text for each value
  (what a death takes) is said as the value is, in the room of the longest. `tall(values, about)` tells the height of
  such a row before it is built; `told(button, about, wide)` puts such a line under a button or a field. The value between the arrows stands on a light shade (`VALUE_SHADE`, user 2026-12-15); one too long for its
  room takes two lines, no taller than the arrows (never more, `_settings_about` in `save_test`). A
  row that stops at its ends
  (`stop`, `direct`) has the arrow towards the end it is at disabled; the settings' scales (volume, sizes, speeds, quality, the caves' layers, `SettingsMenu.SCALES`) and the land's amounts in «New world» stop so, the rows of kinds (language, weather, the hour) go round. Settings, «Testing», «New world» and
  its mods, «Create a server».
- `pull_search.gd` — `PullSearch`, the search field of a list (the user's plan, 2026-12-05). `mount()` wraps the list
  in a box that also holds the field over the list's top, in its frame, so the window never changes height; the
  list's content is wrapped in a margin that makes the field's room while it is out. A pull down past the top
  (`DragScroll.pulled`; it gives the list `short_pull`, so a list whose rows fit stretches down too; on a PC the
  wheel turned up at the top) brings it out from behind the top edge; `DragScroll.make_room` keeps the rows where
  they are on the screen as the room comes and goes. Empty, it scrolls away with the rows and is put away once past
  the top (a list too short to scroll: on a drag up, `DragScroll.went_down`); with words (or while typed in) it is
  pinned at the top and the rows scroll under it. A cross at its end (LineEdit's clear button) empties it. The list
  asks `matches(title)`, which looks in the name in the game's language, in English and in its key (`haystack`), and
  is shown anew on `changed`; `put_away` (the window closed) empties it. The bag, the craft tab, the knowledge book.
- `pick_list.gd`, `pick_row.gd` — `PickList` of `PickRow`s, a list one of whose rows is picked (the owner's pick of
  2027-01-02 out of four looks): one sunken frame round all the rows, thin lines between them, no frame of a row's own.
  The row picked (`light`) has the plain button's brown under it, an amber stripe at its left and its name amber; the
  amber fill stays for the window's main button alone. **The trash is seen only at the row picked** (`add_bin`, asked
  twice by a `TwoTap` whose `paint` is `PickRow.arm`; whoever picks another row calls `disarm`), a star stands before
  every row (`add_star`, pale where it is neither lit nor picked). `write(name, end, under)` puts two lines, a row that holds more
  fills `box` (a character's figure, a server's fights). Rows with one thing to do and nothing to pick (the copies of a
  world) have a framed button at the end, `add_act`. `PickList.new(true)` scrolls, `see(n, height)` shows `n` rows. The worlds, the characters, the servers and the
  copies are such lists, and every new one is. Shown in the gallery's «Lists».
- `fading_list.gd` — `FadingList`, a list of lines that come and go as notifications do: `add(line, before)`
  brings a line in its holder out of transparency, rising, while the list opens room for it; `drop(holder)`
  fades it up and the list closes up after it (`TIME` 0.35 s, `RISE` 8 px; the gap between lines is inside the
  holders); `shown()` — the holders not going. Out of the tree nothing moves (the tests). The toasts, the chat's
  lines and the server's notices to its host are such lists.
- `slot_strip.gd` — a strip of big cells between arrows: the hotbar (hands on the left, outside the strip; on a
  touch screen held upright only the left hand, and one more cell, unless «Controls» → «Second hand in portrait»
  shows it or arrows lie in it by the bow: `Hud.one_hand`), the
  build and farm palettes; the owner puts cells in `cells` and says how many things and cells there are
  (`set_counts`), the strip holds the first shown (`first`), arrows and a finger drag over a cell, and sends
  `scrolled`. `fitting` — how many cells fit.
- `hold_list.gd` — `HoldList`, the list a held button opens (the owner's ask 2026-12-21: one look for all of them):
  the hands' tools and weapons (`hand_tools.gd`), what a slot of the character may wear (`wear_list.gd`) and the food
  and drinks of the state's tiles (`quick_needs.gd`).
  A panel's frame round rows `ROW_HEIGHT` 24 tall, each a picture in a square of its own (`ICON` 18, a 12-pixel icon about one and a
  half times as large in whole pixels of the screen, `_size_icons`, so every name starts at one line) and a name; what is chosen now (`current`) has its name amber, what is of no
  use now (`off`: a bow without arrows) is faint. At the row's right end stand its `facts`, small pictures with a number
  each (the warmth of clothes, a bow's arrows, red when there are none), the last ones one under another. Things of
  several kinds stand in sections, each under a strip with its picture and name (`add_section`; the owner's pick
  2026-12-25): side by side in frames of their own, or one over the other in one frame where they do not fit across.
  `stand(button, room, sides)` puts the list at the first of the `sides` of its button (`OVER`, `UNDER`, `RIGHT`,
  `LEFT`) where it fits whole; where it fits at none, it takes long names in two lines, then the sections one over the
  other, then a smaller scale. Beside its button, or `solid` (over a window), nothing shows through it. **The row
  under the finger is lit** by a slot's amber frame: while the finger that opened the list, still down, slides over
  it, under the mouse, and while a tap presses it. The list follows that finger itself (`follow`, in `_input`, before
  the GUI: on the APK the rows were never lit while the slide went through the opening button's `gui_input`): let go
  on a row, `picked` with its value; off the rows and off the opening button, `left` (the owner closes it); on that
  button, it stays for a tap. The owner only places it (over the hotbar, under the need's tile). Every new list
  opened by a hold is a `HoldList`. Shown in the gallery's «Lists».
- `hold_menu.gd` — `HoldMenu`, the one menu a hold opens on anything (decision 415, the user's pick of 2026-12-29 in place of the cards):
  a `HoldList` by the finger with a head (`add_head`: the picture, the name, a line of facts) and everything that can be done.
  The amber row is what a tap does at once, so nothing needs the menu that is done often; what cannot be done now is pale
  (`bar_row`). It is written anew twice a second, closes after 10 s, by a press elsewhere or when the thing is gone. One that
  extends it says `head`, `rows`, `act` and `stands`: `ThingMenu` (a thing, a boat), `AnimalMenu`, `PersonMenu`, `BuildMenu` (the
  build mode), `CellMenu` (a cell of the bag, a chest, the hotbar, a recipe; its rows are `stack_rows.gd`'s and the window's).
  Their icons are the cream ones `m_*` of `ui_icons_later.gd`. **Presses are alike everywhere** (`src/client/common/press.gd`, `Press`):
  a tap does the main thing at once, a hold of `HOLD_MS` 350 opens the menu, held and led away it carries; the ring of pixels that fills
  round the finger from `RING_MS` (`hold_ring.gd`, over the HUD) and the buzz at its end are the one sign of a hold. There is no
  double tap. The ground, trees, ore and wild beasts have no menu: a hold goes on working. A new hold takes its time and ring from `Press`.
- `hold_button.gd` — `HoldButton`, a button that does its one thing by a tap and lists its other ways by a hold (the
  owner's ask 2026-12-22): the finger or the mouse still on it for `HOLD_MS` opens a `HoldList` over it and hands it that
  finger, so it slides to a row and lets go there, or lets go on the button and taps a row; a press anywhere else shuts
  it. The owner gives `rows` (a Callable asked each time the list opens: `[picture, name, is it on]`) and `layer`, the
  control over the window the list lies in (the HUD), and hears `tapped` (not `pressed`, which a hold ends with too) and
  `chosen(i)`. The bag's «Бросить»: all by a tap; one, half or all by a hold.
- `state_button.gd` — `StateButton`, a `HoldButton` of several states: a tap turns it to the next one round, a hold lists
  them by name. Its picture is the state's, and the dots at its foot tell how many there are and which it is in, so it is
  not taken for a button that does something. In a state other than `off` it is lit amber; without an `off` (a choice of
  alike ones) it never is. `turned(k)` asks for a state, the owner shows it by `show_state`; `set_off` while there is
  nothing to turn; `back` is the state a tap in the last one turns to, the first unless the owner says another (the bag's
  sorting, turned off, comes back in the order it had). The bag's switches (`BagSwitches`).
- `tap_well.gd` — `TapWell`, a part of a page that answers a tap though it is no button by its look (the owner's pick
  2026-12-25): the chips of the character's state, the skills' bars, the wells of a thing's numbers. `tapped` comes as the
  finger or the mouse lifts over it, so its owner first asks the list whether that touch scrolled (`DragScroll.take_tap`);
  a finger held on it shows its hint (`ButtonTips`, `cancel_tap`), and that lift does nothing. It answers `REACH` past its
  edges, so that a finger between two of them hits one. The wheel goes on to the list. Shown in the gallery's «Slots» (a tap lights a chip).
- A list inside a list (the pictures of `LooksBoard` in the page of the character): a touch on the inner one is the inner one's
  while it has more than it shows, else the outer one's (`DragScroll._held_by_control`).
- `fold_strip.gd` — `FoldStrip`, the strip over a part of a list that folds it (the owner's ask 2026-12-22): an arrow, a
  picture, a name (cut where the rest leaves no room), words of how much is there (`tell`), a tag (`add_tag`), a pale
  line and buttons at its end (`add_button`), a finger tall. `turned(on)` asks to fold or open, the owner turns the
  `FoldPart` under it, which has the strip show how it stands; `light` marks one of several amber; `show_button` hides one
  of its buttons and shows it again. Whatever folds under a strip does it by a `FoldPart`, with its movement, never by
  hiding rows at once (the owner's ask 2026-12-26). The bag and the storages near. A strip nothing folds under is
  `Kit.section`.
- `fold_part.gd` — `FoldPart`, what a strip folds, opening and folding under it with a movement (the owner's ask
  2026-12-26): room opens under the strip, its arrow turning (`FoldStrip.lean`), and the rows come into it one after
  another from the top, 0.3 to 0.5 s in all; folding, they go from the last. The window grows along as far as it may and
  its list scrolls for as much of the part to be in sight as there is room for, the strip still there. A tap meanwhile
  turns it round, a finger on the list takes the scroll. The list may as well fill its window (`KitWindow.full`): then it
  only scrolls. `FoldPart.new(strip, gap, under)` goes into the list after its strip, or in one box with it where many
  stand in a list (`boxed()`: folded, the box is as tall as the strip), the rows into `column`, `under` pixels below the
  strip; `turn(on, window, list)` moves it, `put(on)` does it at once, `finish()` ends the movement before something else
  shows in its place (another tab, the window closed). One part of a list moves at a time (`FoldPart.moves(list)`): another
  tapped meanwhile ends the first one's way. Meanwhile `KitWindow.rides`: the window only follows its parts' size. With no
  window given (null) the list keeps its height whatever is folded in it, its owner counting in what each part lacks
  (`folded_away()`); `to_top` leads the strip to the list's top as the part opens (the ways to the types of storages).
  A part's rows may be cells, which come and go one by one, their words too (`HotbarSlot.show_by`), or strips with parts
  of their own. A folded part stays laid out, at no height, so rows made ahead cost nothing as it opens; those made right
  before that are laid out as it does, and so are those nobody keeps up to date while it is folded (the slots of a
  storage), which `sleep`, hidden till then. What a row's owner makes of it meanwhile (a choice turned off) holds. Rows of
  choices leave the focus and are not refreshed while folded (`ChoiceRows.fold`, `unfold`). The settings' and the server
  window's «More settings» ([maps-settings-debug.md](maps-settings-debug.md)), the bag's own slots, the storages near and
  their types ([hud.md](hud.md)).
- `head_strip.gd` — `HeadStrip`, a `FoldStrip` that heads several others (the owner's ask 2026-12-23): on a band of the
  frames' lighter colour, its name bright, so that those under it read as its parts: the rows of its `FoldPart` are the
  boxes of their strips and parts. `show_folded(icons)` tells the small pale pictures of what lies under it, which stand
  after its words while it is folded and fade as it opens (those there is no room for are left out, never the name),
  `show_done(n)` a green tick and how much there is ready to take, by the button that takes it. The types of storages in
  the bag (`StoreHeads`, [hud.md](hud.md)).
- `notch_panel.gd` — `NotchPanel`, a sunken panel with its top right corner cut out for controls that belong to the
  window round it, not to what it shows (the owner's ask 2026-12-22): they stand on the window's ground and the panel's
  frame goes round them (`PatchBox.notch`, `UiStyle.notched_well`). The first line goes into `head`, which ends where
  the cut begins, the rest into `rows`; with the controls hidden the panel is whole. The bag's panel under its switches.
  Shown in the gallery's «Look», the four before it in «Lists».
- `ask_card.gd` — `AskCard`, a card over the game that asks the player something or offers what to do (the owner's
  ask 2026-12-22: one look for every such card): the panel's frame with a window's pads and gaps (`UiStyle.PAD`, 6
  between parts and buttons, its texts `BAR_GAP` further in, one `Kit.ROW` wide inside), a head of a picture (an icon, or a player's own
  figure cut 1 to 1 from their sheet) and a wrapped line, a paler line under it (a player's stats), then `answers`
  (the helper left, the main one right: amber, or in the colour of the ask's kind: the team's green,
  `Kit.team_button`, when the answer changes the team, a duel's burgundy with gold letters, `Kit.duel_button`, when
  it begins one) or a column of `action` buttons, all `Kit.BUTTON_H` tall; `timed(seconds, share)` draws a line of time left
  along its bottom that wanes and turns red over its last 40 % (`bar_color`), then sends `ran_out`; it runs while the
  game is paused. The asks of other players (`AskList`: an invitation, an asking to trade, a challenge to a duel) and the
  game's own offers among them (`AskList.offer`: the report of a long freeze, the character's code), the card
  of a tame animal's details (`AnimalCard`), of a spot marked on the screen (`WayCard`, which writes its paler line
  anew, `sub()`) and the tab «Команда»'s «Запросы». Shown in the gallery's «Windows».
- `Kit.paper(parts, lines)` — a paper tag that says what a part of the screen does: a cream scrap in a dark edge (the
  speech balloon's frame), its parts side by side: texts, broken into lines as even as their words allow
  (`UiStyle.text_balanced`), and what stands among them: a key's cap `Kit.key_cap(name)` (cream in both styles of the
  interface; a row of equal ones by `side`; `flat`, as tall as the letters, for a thin line: `ActionTip`) or a picture
  `Kit.picture(icon)` (the icons `finger`, `mouse_big_left`, `mouse_big_right` are drawn for the paper, in a dark edge
  of their own; another icon gets such an edge by `UiStyle.outlined`). `Kit.balloon(parts, lines)` is a paper with a
  tail; a balloon moved aside keeps pointing at the same (`Kit.point_tail`). `Kit.sheet(content)` is a sheet of the same
  paper for a page of words (a server's card); on paper the letters are `UiStyle.DARK_INK`, the faded ones
  `PAPER_FADED`, a part set off stands on a band of `PAPER_BAND`. Shown in the gallery's «Look».
- `callouts.gd` — `Callouts`, words at the controls themselves (the owner's pick 2026-12-22): a shade over the screen,
  the controls explained bright above it (`light`), each with a paper tag beside it and a line from the tag to it, a
  light left in the shade (`Shade.light`, an octagon with two paler steps) for something of the world, with a balloon
  over it. A card extends it and says in `explain` what it holds: `say(id, make, near, sides, how)`, `near` a control, a
  rect or something said before; the card finds the room itself (`spot`: on the first side with any, by the middle or
  as little off it as need be, over nothing bright or said before, in one line of words, two or three), draws all smaller
  where not all fits (`attempts`; `scales` gives the sizes: whole screen pixels to a pixel, not much under the usual
  size on this screen) and lays itself out anew when what it stands by moves (a phone turned, another size of the
  interface). A card of one block of words lays itself out by its own `lay_out` (`ServerCard`). A tap anywhere closes it
  on its lift, but not in its first 0.6 s (a finger may still be going through a menu), by the clock: the engine tells a
  frame of seconds as 0.13 s; a press on a bright control closes it and is that control's own; `key_does` says what a
  key does. `closed` tells it was read, `put_away` takes it off unread. In use: the controls card and a server's
  ([hud.md](hud.md)). Shown in the gallery's «Windows».
- The gesture wheel is a round menu of its own kind, its buttons stay its own.

## The words' edge

One rule for every panel (user 2026-12-29: the texts' insets went astray from line to line in a marker's window):

- **In a raised panel** (a window, a card, a window opened on the map: `UiStyle.panel`) whatever has a frame of its own (a
  button, a field, a well, a slot) reaches the panel's pad, and bare words that begin a line (a text, a switch's caption, a
  picture before words) stand `UiStyle.BAR_GAP` (6) further in, all on one line down the panel, where a field's
  letters begin too. Words that end a line keep as much on the right.
- **Top and bottom alike** (user 2026-12-29, «И снизу тоже»): a panel that begins or ends with bare words keeps
  `BAR_GAP` over the first line and under the last; one that ends with a button has the button on the pad. A picture on
  top may reach the pad (the figure of an ask, `AskCard`).
- **A list that ends a panel** (user 2026-12-31) has that room inside it, under its own last words, so they keep it with the
  list scrolled to its end. The last line is found anew whenever something on the way to it is laid out: a row of buttons
  filled after it was added is a row of buttons, an empty one is no line. Where a column's gap is over 6 (8 in a few
  windows) the room under the words is that gap. A window as tall as its tallest page adds `PageEnd.lacks(page)`
  (`page_end.gd`) for a page not shown yet.
- **In a sunken well** (`UiStyle.well`) words and buttons stand on its one edge, `WELL_PAD` from the frame.
- The HUD's thin lines (pads under `UiStyle.TIGHT`) and sheets of paper (`Kit.sheet`) hold words alone, on one edge.

Nobody sets it by hand: `WordsEdge.keep` (`words_edge.gd`) holds a column to it, whatever is added to it later, through its
rows, columns and halves side by side. `KitWindow` does it for its `box`; the column of a panel made by hand is
`Kit.words_edge(Kit.column())`; it follows what is shown and hidden. Two cases are left to the caller: a line begun by a bare picture goes into
`UiStyle.inset` whole, and a text alone in a list that is not inset (`Kit.scroll(…, false)`) gets `Kit.text_room`. A
list that is inset has the room already. `tests/text_edges.gd` looks at every panel `save_test` opens, at every size it
opens it in, and names the words off the edge and the panels with more or less room at the bottom than this.

## Cells

What stands in a cell (a button with a picture, a caption) keeps inside it: a picture is drawn to the room the cell has, never by
a scale of its own that a larger one would outgrow. Pictures shown to be compared (the blank canvases of `works_window.gd`)
take one scale, the one the largest fits by. The cells of a grid fill its rows: their number comes from the width, the rest is
shared between them. `tests/cell_fit.gd` looks at every button `save_test` shows.

## Colours to pick

A row of colours (a thing's dye in the craft tab, a marker's colour on the map, one's land's) is a row of buttons each filled whole with its
colour, the one picked ticked: `ColorPick.paint`, `color_pick.gd` (user 2026-12-29: alike everywhere). No square in a brown button, no
amber frame for the picked one.

## The icons' look

Every icon of the interface (`ui_icons.gd`, `ui_icons_later.gd`; the states' and facts' small pictures `STATES` of
`tools/art/icons/icon_art.gd`, `assets/ui/`) is drawn in one look and size (user 2026-12-27):

- 12 by 12 (`UiStyle.ICON_SIDE`), as the things' pictures, shown as drawn and not cut. Smaller ones are only arrows, «?» and the
  minus, which stand in a line or a low button; larger ones are what is drawn for paper or over the world (`finger`,
  `mouse_big_*`, `work_lock*`). `ui_test` holds the list (`ICONS_APART`).
- The gestures' (`g_…`, the wheel and over a head) are 16 by 16 with a dark edge of their own, as they stand over the world: the
  game's own figure makes the gesture (brown hair, cream face and round hands, never an arm, an amber shirt), what moves is an
  amber arrow or dash (user 2027-01-02). A button that needs one takes a 12 by 12 picture (`whistle`).
- Cream (`w`) with an amber part (`a`); blue, green, red, brown and steel only where the colour says something (water, a
  plant, a refusal, earth, a tool's head).
- The light falls from the upper left: the right and the lower edges take the shade of their colour (`m`, `o`, `c`, `q`,
  `h`, `s`, `d`), one pixel wide. An arrow or a cross is shaded only below, so both its halves are the same.
- An icon that stands on a lit button is darkened whole there (`TabRow.dark_icon`): what must be seen in it is a hole
  (`.`), not a darker line.
- One act has one icon wherever it is offered, and different acts have different ones: what the bag's main button does is in
  `USES` of `inventory_details.gd` (`ui_test` `_test_use_icons`); a drink is told from food by `Items.is_drink`. In the craft
  tab what is laid into a station has the bag's «lay» (`to_chest`), what is made by hand the hammer.

## Dots and novelty marks

**One rule for every dot** (the owner's picks, 2026-12-22). A dot says: behind this closed door — a button, a tab, a
kind, a row, a cell — there is something you have not seen yet. Shown alive in the gallery's «Dots».

1. **Every reason has its dot, the dots lie in one stack.** A control shows all there is behind it, one dot of each
   colour, laid one on another, the more important above: the red one on top, then the kinds of novelties in the order
   of `Dot.KINDS`. Each next one looks out from under it 4 pixels further to the left, along the control's edge, clear
   of its name and picture (closer where the control is too narrow). Nothing hides anything; the light of a part itself
   new (a frame, not a dot) stays beside its dots.
2. **A colour has one meaning.** Red (that of the berries in the bag): something of the game is not seen — an entry of
   the knowledge book, a recipe, an ask missed, a newer build. The others: a novelty of the interface, in the colour of
   its kind, that of «What's new»'s icons and of the light at the end of the way: new green, improved blue, changed
   lilac, fixed grey, optimized yellow.
3. **One look, one place.** A round thing in the style of the items' pictures, 8 pixels across: lit from the upper left
   with a few pixels of shine, in shade at the lower right, in an outline of the darkest tone of its own colour (five
   tones a colour, `Dot.TONES`; the pixels, `Dot.BEAD`). The top one lies in the very top right corner of the control, 2
   pixels off its edges, so it ends above the letters of a name. It does not blink, holds no number, takes no room and
   moves nothing as it comes and goes.
4. **It leads to the place, on every door of the way:** the button, the tab, the kind, the row or cell; in a column of
   kinds that scrolls, the arrow towards the one out of sight. No filter of a column is left out: «All» has a dot too
   while another kind is open (in the craft tab it alone leads to a recipe of no kind, `Crafting.puts`), and so have
   the shelves of the cards' album. An open door has none (the tab or the kind shown, the button whose window is on the
   screen): what is new stands inside with dots of its own. A dot that leads to nothing is a bug.
5. **It goes out once the thing was seen,** not once it was opened: a row or a cell that stood in its list's view is
   seen, and its dot goes out as the list is left (another tab, kind or words, the window closed), never under the
   player's eyes; one whose card was opened is seen at once. What was not scrolled to keeps its dot, and the way to it
   keeps its own.
6. **The game's screen stays quiet.** Its buttons light a dot only for what is rare: an ask missed, a new article of the
   knowledge book, a novelty of the interface. New things and recipes, which come all the time, light theirs inside the
   windows.
7. **Nothing is new to begin with:** a fresh install, a new world and a character of an old save start without a dot.
8. **One setting for all,** «Interface» → «What's new marks» (`news_marks`): «all» (default), «unread» (the red dots
   alone), «off» (no dot at all).
9. **Not known yet, a throbber** (the user's ask, 2026-12-23). While what is behind the door is still being asked for or
   loaded (the newer build, `Updates.busy`), a ring turns in the red dot's place, over the novelties' dots: the same
   bead hollowed out, a light running round it, in the cream of the texts, a colour no dot has. The answer puts the red
   dot there, or nothing. The same ring stands by itself before the words that say what is awaited («Checking for
   updates…» under the title of «What's new»), whatever the setting.

How it is made; nothing else draws a dot:

- `dot.gd` — `Dot`, the one mark of a control: its child «Dot», made with its first reason, which draws the stack and
  the light. `Kit.dot(c, on)` (`Dot.mark`) puts the red one, `NewsMarks.paint(c, path, "dot")` (`Dot.lead`) those of the
  novelties, `NewsMarks.paint(c, id)` the light (`Dot.light`) with the dots of what is behind it; `Dot.gather(c, parts)`
  gives a way the dots of all its parts (`ScrollColumn`'s arrows). `Dot.opened(button, on)` says whether the button's
  window is on the screen (`TabRow.light` says it of a tab); `Dot.show_all` is the setting (`Settings.use_marks`, called
  by the main menu's own scene too); `Dot.shown(c)` tells the tests the stack from the top down, `Dot.lit_in(c)` the
  light.
- `throbber.gd` — `Throbber`, the ring of rule 9: its 16 steps in one strip of the small pictures' page, a turn in
  0.96 s by the clock, so all of them turn in step; hidden, it does nothing. `Kit.busy(c, on)` (`Dot.busy`) puts it on
  a control, `Kit.throbber()` gives one for a line of text, no taller than it.
- `list_sight.gd` — `ListSight.new(list)`, what the player saw of a scrolled list: `watch(parts)` is given the marked rows or
  cells by key, a look every 0.2 s notes those whose middle stands in the list's view (what flies past in a fling does
  not), `take()` gives them back as the list is left, `take(among)` those of a part that folds. A list whose rows can be new has one, and the window marks what
  it took as seen (`KnowledgeBook._saw_rows`, `CraftPanel._saw_cells`, `NewsMarks.saw`).
- What was seen is kept on the device: `BookMarks` (the knowledge book and the craft tab, a section per world and
  character), `NewsMarks` (the interface), `Updates.seen` (the newest build whose changes were looked at); the asks
  only while they wait (`AskList.saw`). `Caches.forget_marks` reads them anew with every scene.

**The novelty marks** (the owner's picks, 2026-12-21).

- `src/client/ui/kit/news_marks.gd` — `NewsMarks`: a part of the interface new, improved, changed, fixed or made faster
  lately is lit in its kind's colour (the colours of «What's new»'s icons; "changed" lilac): a button, a tab or a cell
  gets a frame inside its own (`paint(c, id)` / `watch(b, id)`, seen when pressed), a row of a list a shade and a line
  along its bottom reaching a little past its ends (`paint(row, id, "fill")`, drawn by the row's box behind its
  parts). The way to a hidden one (the menu button, the pause's «Settings», the bag's button and the knowledge book's,
  the tab) carries a dot in the same colour, one for each kind behind it (`paint(c, path, "dot")`, `under(path)`).
- `NewsMarks.MARKS` is the one table, `id: [kind, date]`: **a PR that adds or changes a part of the interface adds its
  line** (the date the PR is made, UTC). An id is a path: `settings/<tab>/<row's key>` for a settings row
  (`settings_menu.gd` gives each row its id and lights the tab shown, `_paint_news`), `changes/<tab>` for a tab of
  «What's new», `team/<what>` for a part of the tab «Team» of the bag (`TeamPage`; its way, the bag's button and the
  tab, shows on a server alone), `home/<what>` for its tab «Chores at home», `land/<what>` for a part of its tab «Land» (`LandPage`; the way shows on one's own land
  alone), `host/settings/<row's key>` for a row of the server's window (`HostScreen._paint_news`; the row has it
  as the meta `news_id`, each picked one from `_pick`, each switch from `_check`), `host/server/<row's key>` for a row of
  its tab «Server», there only before the server runs, `running/<tab>` for what that window has only while the server
  runs, `new/<row>` for a row of «New world» (`NewWorld`; its way is «Single player» of the main menu, `MenuPages._paint_news`, and
  the tab «New» of «World»), `person/<what>` for a row of another player's menu (`PersonMenu`),
  `hud/<what>` for a button of the game's screen (`HudMenus.paint_news`), `craft/<what>` for a part of the craft tab
  (`CraftPanel`), `bag/<what>` for a switch of the bag's panel (`BagSwitches`; its way is the bag's button and the tab
  «Bag»), `figure/<what>` for what the bag's tab «Character» can do (`PersonPanel`: the lists of its slots, the hints of the
  skills and the states; its way is the bag's button and that tab, and all of it is seen as the tab is left), `book/<tab>` for a tab of the knowledge book and `book/<tab>/<what>` for a part of its list
  (`KnowledgeBook._paint_news`). A way to several parts names their paths with `|` between (the menu button:
  `settings`, and `host/settings` and `running` while a server made here runs). A part met only at
  times (a row of another player's menu, a furnace's «×N» in the craft tab, the skill a closed recipe there waits
  for, the bag's button that mends while a whetstone does it, `mend/whetstone`, the chosen thing's name, `named/book`, the strips over the storages near and over the bag's own slots
  by them, `stores/types`, `stores/fold`) is lit where it stands and has no dots
  on the way, which would lead to nothing; one that shows only in a world
  (the settings' «Controls card») has the third word `WORLD`, and no dot leads to it from the main menu; one of a
  computer alone has `PC`, and no dot leads to it on a phone or in a browser. A mark shows
  while it is not seen, at most `AGE_DAYS` (14) after its date, and only to a device that ran a build from before it
  (`Updates.before`; a fresh install starts with nothing marked).
  A page lights its rows and buttons with `paint_page(parts, page, sight)` and calls `saw(sight)` as it is left; a mark
  there whose part this device does not show is seen at once. Those of a folded part (`FoldPart`) are given apart
  (`folded`): they wait, their dots on the strip (`lead(strip, ids)`), and are seen as the part folds again
  (`saw(sight, ids)`) or the page is left. Kept in `user://news.cfg`.
- `save_test` (`_dots_lead`) walks the dots to their places and checks that every mark of the settings names a row or a
  button on its tab. Shots: `ui-gallery-dots`, `ui-news-pause`, `ui-news-interface`, `ui-news-kinds` (shot keys `news_all`,
  `news_table`).
