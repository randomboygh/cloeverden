# The game screen: HUD, windows

Part of [Interface and settings](../ui.md). The HUD and the windows opened in the game.

The pause is the main menu ([screens.md](screens.md); the user's ask 2026-12-23, before that a menu of its own):
`Hud.toggle_menu` (the menu button, Escape, `Away`) stops the game, saves it and opens `MainMenu` over the blurred world,
the interface hidden; «Continue» or Escape closes it and the game goes on (`Hud.menu_closed`). Its first page has then what
the pause alone had: «Send a report» after a long freeze (`Hud.froze`, with «Help improve the game» on), «Server» (the window of the server made here) and
«Testing» where it is allowed. «Settings» and «Testing» open the HUD's own settings window: the menu steps aside
(`MainMenu.step_aside`) and the interface shows under it, so a change is seen at once; closed, the menu is back. The
statistics' panel stands in the menu meanwhile (`Hud._stats_on_menu`) and goes on, and their key works.

The pause stands over every window of the game: while it is open, its shade (taking every tap outside the window)
and the shown system windows (`Hud.SYSTEM_MENU`: settings, «Testing», the gallery — and the knowledge book) are the HUD's last children, put back on top whenever another window lifts itself
(`move_to_front` on opening or a refit: the bag, the music window, the map; `Hud.keep_system_on_top`, on the HUD's
`child_order_changed`); among the system windows the one opened last stands on top (`raise_system`: the pause, the
settings; one only shown again, like the settings after the gallery, keeps its place), so a window opened before the
pause and refitting after it (back from the background) stays under it. A system window shown again in place (the pause back from
«Settings») is lifted too (`visibility_changed`): it stood under the shade and took no tap
(save_test `_walk_windows` taps every window the pause opens, down to the gallery's samples, and back). Under it the keys of the gestures and the chat open nothing (the statistics' F3 still works), and Esc closes the pause first, not the bag under it.

The camera cross (queue 2м item 2, user 2026-12-19) stands under the minimap, its right edge on the map's (`Hud._place_top`):
tilt above and below, turn at the sides (held, a smooth turn), the view in the middle (a tap puts the turn, tilt and
zoom back), the photo mode over the right turn. By default it is folded into one button showing the turn
(`camera_fold`); a tap opens the cross for `CROSS_OPEN` 4 s, each press inside or a held turn keeps it open
(`open_cross`, `_fold_cross`). «Controls → Camera buttons»: off, folded, open (`camera_buttons`, `camera_cross`,
`Hud.set_cross`, `Settings.set_camera_cross`). Folded, the photo mode's button (`photo_side`) stands right of the folded
button, its right edge on the map's (left to right: camera, photo; user 2026-12-21), and alone there with the camera
buttons off; open, it is in the cross's corner (`photo_cross`, hidden it turns see-through and takes no tap, so the corner keeps its room).
«Interface → Photo mode button»: hidden, shown (`photo_button`, `Hud.show_photo_button`). The level column beside the
minimap folds the same way (user 2026-12-21): «Controls → Level and cut»: off, folded, open (`level_buttons`,
`level_folded`, `Settings.set_level_column`, `Hud.set_level_fold`); folded, one button showing the level (`level_fold`)
opens the column for `CROSS_OPEN`, each press inside keeps it open (`open_level`); folded by default (user 2026-12-21).

The touch buttons stand in one block as tall as the stick (the user's grid, 2026-12-29; `HudLayout._place_buttons`): a cell
is a third of the stick's height less the gaps (`BUTTON_GAP`, `_button_size`); the action button 3 by 2 in the corner, always with
its word (a drop for its picture where it drinks the water ahead, `_picture_action`); beside it the jump (2 by 1) and over that the dash (2 by 1, only while `Dash.offered`, in a duel always), in the water
the dive in its place (`Hud._show_dive`, nobody dashes there); over the
action button at the screen's edge the shield (2 by 1, while `Shield.offered`). The three small ones show their pictures alone, and
each keeps its place while another is hidden. The block grows with «Controls size» as the stick does, less where it would
reach the stick. On a screen held upright the hotbar always stands over the stick and the buttons.

The touch controls for the left hand (queue 2м item 3): «Controls → Controls for» left hand puts the stick in
the bottom right corner and the action button in the bottom left with the jump beside it, the right-handed layout
mirrored (`left_handed`, `Hud.set_left_handed`, `Hud._place`); the hotbar, the mode bars and the music keys take
the room between them (`Hud._controls_gap`, `bottom_bar_rect`), the chat stands over the buttons then.

The floating stick (queue 2м item 4): «Controls → Stick» floating makes a finger pressed anywhere in the strip under
the hotbar on the stick's side (up to the middle of the free span before the buttons) bring the stick under itself,
whole on the screen; let go, it goes back to its place (`floating_stick`, `Hud.set_floating_stick`,
`Hud._place_stick_zone`, `stick_home`). The strip is a `StickZone` (`src/client/input/touch/stick_zone.gd`) under every
other control, so the hotbar, the chat and the buttons over it keep their touches; it hands its finger's events to
the stick (`TouchStick.take`), which takes none of its own while floating.

The controls card (queue 2ш item 5, the owner's picks 2026-12-22): the words at the buttons themselves (`ControlsCard`,
`src/client/ui/hud/controls_card.gd`, a card of the kit's `Callouts`, [kit.md](kit.md)). On a touch screen: the stick, the
action, the jump, the knowledge book and the bag (one tag for the two while they stand side by side), the level, the camera, a
balloon over the character in a light («Tap a tree, a bush, the ground…»), a finger held on a button, «Got it». With a keyboard: the walking keys round the character, a hand on each
button of the mouse, the jump and the action before the character, the parts of the screen with their keys, all as bound
now (`Keys`). It teaches only what the player has: a hidden button gets no words, two fingers are told of where they turn
the camera, the balloon says «close by» where a tap does not walk (`tap_walk`). It opens by itself once, as a player who
never ran the game enters their first world (`controls_due`: on from a start that finds no settings,
`SettingsStore.load`; who played before is not shown it), and again from «Controls → Controls card» or by the key H
(`Hud.open_controls`). The key first puts away the list of keys in the corner while that shows (`Hud.toggle_help`): a
newcomer has the list off (`show_help`), who played before the card came keeps it as it was. The game goes on under
the card; any key of the game closes it and does its work.

The cards over the game wait for their moment in a line, one at a time (`EntryCards`, `src/client/ui/hud/entry_cards.gd`,
`Hud.cards`): `ask(id, order, make, read)`, the lower order first (`CONTROLS` 0, `SERVER` 10, `THANKS` 20). One opens once the player is
in the world, the main menu's picture gone, with no window, pause, sleep, death, duel, photo mode or benchmark over the
game for 0.4 s; what comes over the one shown puts it away and it opens again later; closed by the player, `read` is
called and the next one comes. A server's card (`ServerCard`, `Hud.greet`; what it says and when:
[server-facts.md](../network/server-facts.md)) comes there after the controls. A new card of the entry goes there too.

The windows at the bottom (queue 2м item 5): «Interface → Windows» puts the bag's window (the bag, the craft, a chest
and its other tabs) of a phone held upright in the middle (as before, the default), at the bottom `LOW_GAP` over the
hotbar and its tab of the load (`bar_top`), or at the bottom over the hotbar too (`low_windows`,
`InventoryWindow.low` `MIDDLE`/`OVER_BAR`/`TO_BOTTOM`, `Hud.set_low_windows`); at the bottom it is no taller than
`LOW_SHARE` half the screen (the craft's kinds column shrinks with its cells, `CraftPanel.shrink_list`). When its top
comes within `FIGURE_ROOM` of the middle, where the character stands, the view glides them up to `LIFT_AT` of the way
down to the window (`Hud.lift_view`, `CameraRig.lift`); a landscape screen keeps the middle.

The bag's window and the state (2026-12-29, the user's pick): on a wide screen where the window would cover the state in
the top left corner (a phone on its side, a computer with a large interface) it stands `STATE_GAP` under the state on
every tab and its lists are that much shorter; a window in one part (a phone of 16:9) goes to the right of the state
instead, as tall as before (`InventoryWindow._clear_state`, `Hud._fit_state` tells it the state's foot through
`keep_state`). The state's room across is a constant (`STATE_END`), so effects that come and go do not move the window.

A large interface on a phone (2026-12-22): the two larger sizes leave 300 and 240 UI pixels on the short side. What
is wider than that is drawn smaller (`Kit.shrink`, [kit.md](kit.md) «A screen with less room»), the rest gives way:
- the bag's window is drawn as large as at the usual size: upright by its width, on its side by the height it takes
  there in one part or in two (`InventoryWindow.fit_scale`, `ONE_TALL`, `TWO_TALL`; a computer's low window too);
  `shape`, `layout` and `place` count in its own pixels;
- the buttons at the top (`button_lines.gd`) stand in two lines where they leave the state less than `STATE_ROOM`,
  the bag and the menu in the first, the book, a server's chat and gestures under them;
- the state's tiles and cells get narrower, and what acts on the body goes in a row under them when even so they do not
  fit (`VitalsPanel.fit`, `Hud._fit_state`);
- the messages are never wrapped to less than `TOAST_LEAST`: narrower, their words broke in the middle; the newcomer's
  line over them no less than `NextStep.LEAST_WIDTH`, its step's number left out first;
- the open chat stays under the state: its phrases take more columns, fewer recent lines show (`ChatBox.place`).

- The game: `hud.gd` (the main screen; parts by topic, decision 168: `hud_parts.gd` — nodes and state, small
  details ← `hud_messages.gd` — the loading line, messages, the hint ← `hud_layout.gd` — the layout over the
  screen, the item panel, hands ← `hud_menus.gd` — the bag, statistics, the pause (the main menu over the stopped game), land and team,
  settings ← `hud.gd` — assembly, frame, input; the interface's scale, `Hud.fit`: on a phone or a tablet a fraction of the screen's shorter side / 400 times «Interface size», on a computer a whole step of `UiFit.PC_SCALES` (×1, ×2, ×3, ×4…) nearest to the shorter side / 1080, moved by the size and never under ×1: a 1080 px screen gets ×1 at «Normal», ×2 and ×3 above it, the two smaller sizes are ×1 there too and get smaller only on larger screens; the world's «Scale» in «Graphics» moves its whole scale by whole steps too, `PixelView.pc_step`, ×1 to ×5 on 1080 px), `button_tips.gd` (hints of buttons with a mouse: the
  `tooltip_text` of the control under the cursor after 0.45 s beside the cursor, in the same panel and scale as
  the hint over the ground, above all windows and the main menu; a click, or the key the hint names, hides it till the
  cursor goes to another control, `_its_key`: what the key opened may stand over the button; Godot's own hints are switched off by
  `gui/timers/tooltip_delay_sec` in `project.godot`; for a button whose label says the same, nothing; on a touch
  screen (queue 2м item 6) a finger held still 0.35 s (`Press.HOLD_MS`) on a control with a hint shows it centred over the control
  (below it at the top edge, wrapped by words when wider than the screen, a key's name dropped) while the finger
  stays and for 0.75 s and 0.025 s a letter after it lifts, 3 s at most (`_stay_ms`), till the next touch or till the
  control goes or moves away, and the control forgets that press, so the lift presses nothing (a BaseButton by `disabled` on and off,
  a HotbarSlot or a `TapWell` by `cancel_tap`); a control that does something of its own on a hold (`holds`, a `held` signal,
  a press-mode button or one with `button_down` connected, meta `ButtonTips.OWN_HOLD`) or whose press can't be
  taken back shows none (test save_test `_tip_by_hold`, shots `hold-tip-*`, shot key `hold_tip`); the hint over the ground on PC — only with «Debug hints»; the mouse wheel over a window or
  button does not scroll the item panel, `Hud.wheel_taken`), `chat_box.gd` (chat on a server, С6: the last
  lines in the bottom left corner above the joystick or the panel, in a `FadingList` growing up from its
  bottom: a new line comes up from transparency, and after 12 s (or pushed out by newer ones: 5 shown, 10 while
  the field is open) a line goes up into transparency like a notification; after one's own line is sent the
  last ones come back for 12 s; in single player one's own line goes into the chat at once,
  with no server; the field is opened by Enter or the chat button at the top — seen only on a server; while the
  field has the cursor, keys do not move the character, `Controls._typing`; a line said nearby (another's or one's own) is seen over
  the speaker's head too for 6 s in a pixel balloon, `UiStyle.balloon` with a stepped tail, `src/client/view/figures/others.gd`; quick phrases, backlog 2ж item 2: the bubble button left of the field opens a column of 12 phrases (`ChatBox.PHRASES`, `Kit.glass_button`) at the left edge over it, a tap says one at once to whom the «Рядом»/«Команде» button chooses; a phrase goes as its key in an ordinary chat line, and every client reads it in its own language (`Lang.written`); on a touch screen the chat button opens the field without the keyboard, a tap in the field brings it), `gesture_wheel.gd` (the gesture circle, decision 183: a
  button with a palm in the top row next to the chat, the key C; in single player chat and gestures are hidden
  until the setting «Game» → «Chat and gestures» is «always», `Hud.show_social`, the gestures also once the player has an animal of their own to whistle to, `Hud.watch`; ten round buttons with
  an icon and a word, the last opening a smaller wheel of the dances, the digits 1–8, 9, 0 and J for the whistle, a touch outside or Escape closes; only the circle under the icons is
  darkened (the edge dissolves by dithering over 4 pixels of the world, as large as the game draws them and on its grid), the world around is seen as it is; the icons have
  no buttons under them, the word under an icon lights under the cursor; the icons on the circle's buttons are
  at a whole number of screen pixels per icon pixel at any (even fractional) interface scale; the gesture
  icons are a fill with a dark one-pixel outline on all sides; [character.md](../character.md)), `sign_window.gd`
  (the sign's window on a touch, decision 183: line fields, «Save», «Turn», the cross; while a field has the
  cursor, keys do not move the character; in detail — [crafting.md](../crafting.md)), `music_window.gd` (the window «Играть» of an instrument in the hand, decision 210, opened by `Hud.open_music`: opens folded into a strip of keys two hotbars high over the hotbar, the world seen and played round it (▲ opens it whole, ✕ closes it); whole, its head holds its title (the instrument), ▼ (fold into the strip), ✕ and the tabs, it stands one size on every tab (`KitWindow.full`, user 2026-12-15), and the line of what plays stands under it in a frame of its own, as if another window (the window's own frame taken off, `_split`); tabs «Вживую» (`piano_keys.gd`: two rows of piano keys, the upper on top, the black ones playing sharps, a C with its octave; each row scrolls a white key at a time over the instrument's keys (`instrument.lowest`..`instrument.highest`) by its arrows (the hotbar's) or by a finger slid onto its edge key or past it and kept there (as a window's scroll goes on with the finger outside), which plays a scale; a key sounds while held, up to 10 fingers, a finger slid along strikes each; dim and silent while the player plays along with another's melody; keys 1–8 the lower row's and with Shift the upper's on a PC, taken in `_input` before the hotbar's), «Мелодии» (the player's melodies, up to `Melody.MOST_MELODIES`: a ▶ two buttons wide before the name, turned into a joined ⏸ | ■ while the melody plays and ▶ | ■ while it is paused (■ stops it back to the start), ✎ change, 🗑 delete on a second tap; «+ Новая мелодия» and «Вставить» under them), «Редактор» (the same ▶ before the name, heard from the page shown, the grid back on the first page once it has played to its end; after the name a new melody, ↶ | ↷ and clear (every note); the tune's and each instrument's track, then a square button of the sign the notes written get (♮, ♯, ♭ in turn, lit while ♯ or ♭; user 2026-12-15); `note_grid.gd`: the grid fills its room, square cells 10–24 px, as many rows of white keys out of C3–C7 as fit (at least 8), a press anywhere beside the table (the notes' names, the margins) or the wheel scrolls the rows, a mark at the names' top or bottom for notes beyond; a finger led along a row draws one long note, up or down a column a note of each row, from a note it erases the same way (a tap on a note of another sign gives it the button's sign instead); a sharp or a flat drawn on the note's head; the note under the finger heard while held; pages of 16 steps; undo and redo (Ctrl+Z, Ctrl+Y; up to 100 changes of the notes, the pace and the length, forgotten when another melody opens); the pages, the length and the pace as steppers on one line, each value over a shade (one under another across the narrow side by the grid when wide); then copy | paste joined and share (`share.gd`) of the melody as ABC notation (`melody_abc.gd`; a pasted tune opens as a new melody, the clipboard read by `clipboard.gd`'s `ask_paste`, else a field the text is pasted into; what did not fit told on the line of what plays) before «Сохранить», which turns green once the server's melodies (Protocol.MELODIES, `Instruments.mine_changed`) hold the one saved and amber again at the next change; clear, and a new or pasted melody over unsaved changes, ask a second tap); the line of what plays with the same play box before the name: the melody played or paused here last, one heard but begun elsewhere (played along with) only stopped, else «Ничего не играет» with its ▶ off; it also tells what the copying or pasting did; while the player's own melody plays the action button reads «Закончить» (`Instruments.mine_playing`); [audio.md](../audio.md)), `inventory_window.gd` and
  `craft_panel.gd` (the inventory window: character, bag, chest, station, crafting), `station_work.gd` (what lies in the
  furnaces and racks near, under the recipe), `pinned_recipe.gd` (the recipe
  pinned in the craft tab, in the top left corner under the state), `pinned_errands.gd` (the needs of the team pinned, under it,
  [../territory/errands.md](../territory/errands.md)), `next_step.gd` (a newcomer's next step in the first
  game day, in its place; see «The first day» below), `book_hint.gd` (the quiet line on the hotbar's edge that leads to the
  book's article needed now; see «The article needed now» below), `person_panel.gd` (the
  tab «Character» of the window: the figure drawn big in the middle, `figure_stage.gd` (`FigureStage`, the same frame,
  size and arrows as on the «Character» tab of a new game), `FigurePreview` on its stand in what it
  wears and its looks, `Figure.dressed`, with what its hands hold as in the world (`FigurePreview.hold`, the
  whole frame's width shown so a scythe fits) and a short shadow to the north-west on the stand; turned through
  eight directions by a drag across it, a tap on a half or the arrows in the stage's bottom corners (no thing
  held reaches there); the slots of what is worn down the left — head, body, legs, feet, as high as on
  the figure — and the bag on the back and the two hands down the right, the quiver in the upper corner of the figure's stage (its number: the arrows in it) and in the other corner the hanger of the outfits (below), lit while one is on; at the bottom of the bag's slot a
  loading bar by weight in a bag's colours (`HotbarSlot.STRIP_BAG`; `fill_color` red when
  overloaded); under the figure (beside it in landscape, `PersonPanel.set_wide`) the skills in a
  separate subpanel, three columns (two beside): the name inside a scale of divisions by level (the skill
  only: a tool's strength is in the item's chips, `FactChips.power_hint` explains it by an example), with no
  heading; a thin line is the way to the next level; the hint — what the level gives and which tool in the
  hand the skill leads (`Tools.ROLE_OF`; in detail — [character.md](../character.md), «Skills», the model —
  `docs/balance/GAME_BALANCE_DESIGN.md`); a tap on a skill or a state tells of it in the panel at the bottom
  («A skill and a state in the panel» below); a touch of a hand is like a touch of a hand on the panel
  (`Hud.tap_hand`: the active hand, then the next tool), a touch of a clothes or bag slot takes off what is
  worn or puts on a fitting one from the bag (the one chosen on «Bag» first), `InventoryWindow._tap_person`; any slot
  held is chosen and opens its list (`slot_list.gd` below);
  the figure is shown anew only on its tab (`refresh`: under «Bag» a change cost ~3 ms on a PC); a bag cell that shows
  the same stack, choice, dimming and pictures as last time (`HotbarSlot.seen`) is left as it is, and a cell's setters
  draw only what changed (optimization row 18: ~350 cells took ~6 ms a change);
  the panel at the bottom with the chosen slot or stack is shared by «Character» and «Bag»; the figure and its
  slots stand still, only the state and the skills scroll, beside the figure or under it (user 2026-12-27); a window too
  short for `PersonPanel.SIDE_LEAST` of them draws the figure smaller, `PersonPanel.shrink`, and past that the whole tab
  scrolls). The window's tabs —
  «Character», «Bag», «Craft» and «Chores» (`home_page.gd`, [../territory/home-chores.md](../territory/home-chores.md)), «Land» (only on marked land, `land_page.gd`) and «Team» (only on a server,
  `team_page.gd`), see `docs/systems/territory.md`. More than three tabs shown are pictures (`InventoryWindow.TAB_NAMES`,
  `_label_tabs`: the chosen one picture and name, the others pictures alone, as «Analytics»); the window stands as tall
  on every tab as «Character» whole (`whole_tall`; `PersonPanel.full_height` counts a usual number of states, so those that
  come and go move nothing), no taller than the screen lets it, the lists taking what is left (`layout`, `CraftPanel.fill`), and as wide
  on every tab (its column held at the craft tab's width, `fit`; on a wide screen the bag's and the character's
  panel of the chosen thing stands right of the page, as the craft tab's recipe, the two as wide as a window of two
  parts (`Kit.WIDTH_DOUBLE`, `_side_width`, `CRAFT_SIDE` at least), `_body`, and
  «Chores at home», «Land» and «Team» fill the width), a head still too wide brings the tabs' text closer
  to their frames (`_fit_head`, `TabRow.set_pad`); at a campfire's recipes «put out / light» and «add fuel» are one joined
  double button (`CraftPanel._fire_pair`; over its slots they stand on the strip, `StationSlots.fit_strip`). All rows of tabs (window, settings, «Testing») are one
  joined group one window button tall (`TabRow.tabs`, the chosen one amber, `light`); new tabs are made the
  same way. The scrolled rows of a window keep off the edges and the bar by `UiStyle.BAR_GAP` (`UiStyle.inset`:
  settings, «Testing», «Land», «Team»). The kit's rule: with no scroll the room on the right is the same as
  on the left and the rows reach it (everything in a list fills its width: `ChoiceRows` rows, the settings' grid, its action buttons, places and notes; no fixed-width piece left short of the right side);
  only a shown bar adds its own room (shown in the gallery's «Lists»); new pages are made the same way, tabs have no headings. The bag's cells
  show 4 whole rows (`InventoryWindow.ROWS`), fewer if the window does not fit, the rest scrolls; like the crafting cells the list fills its row down to the panel's foot (the kinds column beside, with its arrows, stands a little taller), so no empty strip lies under the cells — by a thin
  bar (`UiStyle.SCROLL_BAR`) and by a drag of a finger or mouse over the cells themselves (`drag_scroll.gd`;
  the cells are then chosen on release, `HotbarSlot.on_release`, and the drag chooses nothing; a touch that stops a flying or springing list, or goes sideways past the dead zone, presses no button either: `DragScroll._let_go` runs at once, since a touch's emulated mouse press and release reach the buttons before the touch itself); the crafting
  recipes scroll the same way. A list pulled down past its top and let go (a short one too: `DragScroll.short_pull`;
  on a PC the wheel turned up at the top) brings «Search» out from behind its top edge, inside the list's frame (`kit/pull_search.gd`, `DragScroll.pulled`): on «Bag» the stacks of other names are dimmed as those of
  other kinds (nothing moves, so dragging and sorting work as before), on «Craft» only the recipes found stay, looked
  for through every kind (the user's pick, 2026-12-03): by the recipe's name, the thing it makes or what that thing turns into by a way of its own
  (`ContentWays.from_item`: cider finds the apple juice fermented in the barrel), else by a thing it takes (a berry, an ore); a word starting so
  wins over the words inside a word (`CraftPanel.search_hits`); «Nothing found» in the cells' room (or that «Knowledge
  book» tells where a thing of that name comes from, when it lists one: `StoreSeek.in_book`)
  otherwise. On «Bag» words that neither the bag nor a storage near has let go of what is chosen, and the panel at the
  bottom says «Nothing found» and, by the same rule, that the book tells of it: those words open the book's «Things» with
  the same search (`InventoryWindow._nowhere`, `_in_book`; `Hud.look_in_book`); the words are matched in the game's language, in English and in the name's key. Left empty, the field
  scrolls away with the rows; with words it stays pinned at the list's top, a cross at its end empties it (the user
  2026-12-05); the window closed, it is emptied. Chests in reach, and after them bags and chests lying in the bag (`_packed`,
  open ones `Inventory.open`, the icon — a sack or a chest) — in the same list under the bag, each with its own
  grid under a strip (`FoldStrip`, [kit.md](kit.md); `_chest_line`, insets `CHEST_GAP`) with a schematic picture of
  the storage: the interface's icon (`UiStyle.has_icon`) named by its `prop` (a cupboard, a hive,
  a trap, the travellers' box), for a bag in the bag by its `icon` (a basket, a backpack), else a chest's (a sack's for a bag);
  a new storage prop draws its silhouette there. A tap on the strip folds that part or opens it with the kit's movement
  (`FoldPart`, [kit.md](kit.md); `_moved` is the one tapped, any other change of what is folded shows at once), the window as
  tall as it was (`_folded`, while the
  game runs; the bag's own slots have such a strip too once a storage is under them; a search opens the folded
  parts and shows only the storages that hold what it looks for, which glow in the world meanwhile, see «What is searched
  for in the bag, in the world» below; the storage tapped in the world opens its own). At its end stand that storage's own buttons (the owner's
  ask, 2026-12-22): its recipes (a station that works by itself), put into it what the switch «into storage»
  below says, take everything out of it, take it into the bag. «Put» is pale while the storage has no free slot and what
  it would put there finds no room (`_no_room`): of everything, not all of it goes onto the stacks there; of the chosen
  stack or of things put to their like, none. The panel's own button counts the ordinary chests near together.
  **The types of storages** (the owner's ask, 2026-12-23): where storages of two types or more are near, they stand type
  by type, in each the nearest first, under a heading each (`StoreHeads`, `store_heads.gd`; the kit's `HeadStrip`):
  storage, crafting, traps, the yard and what lies in the bag. The type goes by the field that makes a thing more than a chest
  (`StoreTypes.BY_FIELD`, `store_types.gd`; `Items.MORE_THAN_CHEST`), so a mod's station or trap finds its place by
  itself. A tap on a heading folds its storages the same way (small pictures of them stay on it) and the device keeps it so
  (`bag_types_folded`, `Settings.folds`); one of them opened in the world shows till the window shuts. A heading tells
  how many stacks are ready under it, and its button takes them all, a stack at a time (`take_ready`): what was made,
  caught or laid (`StoreTypes.ready`), never the bait, the bees, what is still worked on or what the land keeps from the
  player, and no honey while the bees would sting for it (`StoreHeads.ready_in`). The ways at the end of the bag's strip,
  a button a type, glide the list to its heading, which opens on the way if it was folded, with a green tick while something waits there. The station opened
  stands over the bag, apart from the types.
  The quiver worn (`on_back`) has its strip right under the bag's own slots, before the headings: it counts arrows (60/90), and the
  buttons «into storage» never work with it.
  A bag or chest in a cell has a strip of
  how full it is (`Inventory.fullness`); what is worn has left the bag for the «Персонаж» tab's slots (its quality grade shown there); the chest's buttons (take, move) work with
  the one where a thing is chosen, otherwise with the nearest. A station that works by itself opens so too, but its strip and slots stand over the bag's, with the hours its fire burns on and the pictures of what becomes of what lies in it (`StationSlots`, [crafting/station-loads.md](../crafting/station-loads.md)). A tap on a storage in the world (`HudMenus.open_prop` → `show_chest`, as the finger lifts: `ThingPress`) opens the bag as before and glides the list down until that storage's strip is at the top, as far as the list scrolls (`_glide`, `DragScroll.glide_to`: it waits till the strip is laid out under the bag's slots, not at the top where a strip just made sits, and the bar's range has caught up, then keeps the list there for `GLIDE_WAIT` ms, gliding again whenever it is not; a finger or the wheel on the list stops it, `DragScroll.touched`). Under them the panel of the chosen thing, of one
  height with a thing chosen and without (room for two lines of facts, three beside the page on a wide screen,
  `_keep_lines`; one on the «Персонаж» tab and where the window would lose rows of slots by it): a picture and the name
  (the amount only if more than one), which open its card in «Knowledge book» («The name that opens the card» below), groups with captions in a row (`FactChips.item_groups`: weight, food, bag, tool,
  weapon charges, light, a hearth's burning time, how a bed and a seat rest one, a boat's pace and cargo, resource) or, with nothing chosen, what the switches are at in words, then one line of buttons.
  **The owner's layout (2026-12-22): on top the switches, which say how the bag works, under them buttons that do one
  thing each.**
  - The switches (`BagSwitches`, `bag_switches.gd`: joined `StateButton`s, a tap turns one on, a hold lists its states
    by name) stand in a cut of the panel's top right corner, on the window itself, as they are the bag's and not the
    chosen thing's (`NotchPanel`): **the lock**, what putting everything away leaves in the bag, and sorting in its
    place: nothing, the first row, the favourites, both (as the game comes); **by hand**: a tap on a stack and one on a
    slot move it (`tap_slot`), and the bag is never sorted by itself; **the order** it keeps itself in (`Inventory.SORTS`:
    by kind, weight, quality, how many, how little is left of what spoils or wears) or none (a red cross: a tap brings
    back the order it had, `StateButton.back`; pale while by hand); **into
    storage**: the chosen stack, everything (what finds no room goes on into the chests near), or each thing to its like
    (decision 236, `spread_out`, `Protocol.BAG_SPREAD`: into the nearest ordinary chest that holds the same, what has no
    like near to things of its kind, else into the nearest with room; but the tools unless the lock is off; messages name
    what went and what found no room; the button of a storage's own strip puts there only what lies in it already);
    **the mark** of the chosen thing: none, a favourite, not picked up. The first four are the device's settings
    (`bag_lock`, `bag_manual`, `bag_sort` and `bag_auto`, `bag_put`; `Settings.bag_switch`), the mark is in the lists of
    the favourites and of what is not picked up.
  - The bag **keeps itself in order** while its tab is on the screen (the owner's ask, 2026-12-25), whatever changed it: a
    thing made, picked up or taken out of a chest, the order or a mark turned; what came under another tab or with the
    window shut goes to its place as the tab shows (`_keep_order`, looked at by each `refresh_state`). The favourites go
    first, the locked first row is left alone; a turn of the lock alone sorts nothing. It waits while something names
    slots by where they are (`_held`): a finger on a cell, the list of what to eat or drink, a
    trade's offers. The chosen stack stays chosen, and a bag lying in the bag keeps its strip, folded or not.
  - The window sorts its own copy at once by the server's rule (`_tidy`, `Inventory.sort`) and asks the server for the same
    only when that moved something (`_ask_order`, `Protocol.SORT`): what is asked of a slot next names it as the server has
    it by then. A bag told while a sort is on its way (`_sorts`) is sorted here as it comes, and asked for once more if it
    was out of order.
  - **The storages near and the bags in the bag keep the same order** (`StoreOrder`, `store_order.gd`; the owner's ask,
    2026-12-27; there is no button for it): each is sorted as it comes near or the tab opens, as the order is turned and
    whenever what it holds changes, in the window's copy at once and on the server by `SORT`. The same things only laid
    out anew are left, or two players with different orders at one chest would sort it by turns for ever. What works by
    itself, catches or is of the yard is not sorted (`StoreTypes.GIVING`), nor what the land keeps from the player.
  - **Laid out by hand, it stops sorting itself** (`stop_sorting`, the owner's ask, 2026-12-25): a stack moved to another of
    the slots the sorting takes, carried by a finger or by two taps, turns the order off. The switch's picture and the
    panel's words tell it, no message (the owner's pick). So does a stack moved inside a storage.
    One moved to or from the locked first row, into a chest or out of it, or onto a hand turns nothing off.
  - The buttons (`_build_actions`; each stands where it stood whatever is chosen, pale while there is nothing for it):
    on the left destroy (asks for a second tap, `TwoTap`), throw away (all of the stack; held, a list: one, half, all,
    `HoldButton`), into storage as the switch says (pale while there is nothing to put or nowhere, `_show_put`),
    everything out of the storages near (asks first when several hold something); on the right (the kit's rule) a wide
    yellow button with an action icon (`InventoryWindow.USES`: take, eat, place, plant, put on, bandage, take off; «open»
    for a message bottle, `Protocol.OPEN`, «read» for a traveller's note or a piece of a map, which opens `NoteWindow`,
    `src/client/ui/things/note_window.gd`, in the sign window's place: the note's words, or how far and which way the map's cross
    lies, `Treasure`; a sheet of notes opens `TuneWindow` instead, [audio.md](../audio.md); a whetstone sharpens the most
    worn tool of the bag), joined to it one button that mends a worn tool (`_show_mend`) and for a light «place» (1/3
    plain and 2/3 yellow). The mending one is a knife on a whetstone, «Sharpen with a whetstone» (`Protocol.SHARPEN`), while the bag
    holds a stone that takes the tool and no station near can repair it now, else the wrench «Repair» (at a repair
    station, for materials; a tool ground down by the stone and not worn too); it is looked at anew as the player walks
    up to a workbench with the window open (`_mend_look`). A
    thing in a chest is taken into the bag by it (`_takes_out`), but one with a use where it lies (a note to read) by the
    button «into storage», whose picture turns round. On the character's tab only destroy and throw away stand by the
    yellow button, and the panel is whole.

  Of several storages shown the strip of the one «into storage» works with is amber, and so is the pin over it in the
  world (see «What a chest holds» below). A
  stack is carried by a finger or the mouse (user 2026-12-21): a press held still for `SlotDrag.LIFT_MS` on a full cell
  lifts it (a short buzz; the list's `DragScroll.drop_finger`), a copy rides a little above a finger with the cell under
  it framed, the lift drops it there, and held at the list's top or foot the list glides that way, faster the deeper,
  `slot_drag.gd`; a finger that moves at once scrolls the list as before; let go on the HUD's hotbar under the window,
  `SlotDrag.far` = `InventoryWindow._bar_cells` from `Hud.drop_cells`, cells under the window left out, a slot of it gets
  the stack in that slot of the bag's first row, a hand takes it, `Controls.put_in_hand`, from a chest moved into the bag
  first. A
  weapon with nothing to shoot (`ammo` not in the bag, `FactChips.unarmed`) is pale in the cells of the bag,
  hotbar and hands (`HotbarSlot.inactive`), in the panel — in the group «Charges» a red «none». A cell of the bag,
  a chest or the hotbar has a thin strip at its foot (`HotbarSlot.strip_of`): the water in a vessel
  (`water_share`), what is left of a worn tool (`Inventory.durability_left`: only once it has been used; in a hand
  the one that wears next, `durability_left_of`; what a whetstone has ground off it for good is the strip's right end, grey:
  `HotbarSlot.ground`, `Inventory.ground_share`, with the chip «−N» beside «Durability» in the panel), how full a bag or chest is (`fullness`), how fresh food is
  (`freshness`); a hand's light, how long it burns yet (`burn_left`). Its colour runs with the share by the kind's
  three colours, full, half and empty (`HotbarSlot.STRIPS`, `strip_color`; user's pick 2026-12-15): a tool green →
  amber → red, food golden → ochre → brown, a bag (by how full) teal → violet → lilac, water pale blue → blue →
  deep blue, a light pale yellow → orange → red. The strip of a tool with a tenth of it left or less (`HotbarSlot.LOW`)
  blinks once at each stroke with the tool, in the hand and in its cell of the hotbar (`Hud._blink_worn` sees a stroke
  by what is left of the tool in the hand; decision 235, the user's picks 2026-12-22: the strip alone, no word, no
  sound, and nothing blinks that only lies in the bag): red along its whole length for a moment as the blow lands, with
  what is left pale on it (`HotbarSlot.blink`, `BLINK`; the cell's `_process` runs only then), at most three times a
  second, however fast the strokes come (`BLINK_NEXT`). A watering can does not blink: its `durability` is the water in
  it (`empties_to`).
  A recipe in
  crafting is the same: the groups «Materials», «Not consumed», «At», «With» (tools), «Time», «Product»,
  «Byproduct» in a row; the recipe's name takes a line with no picture of its own and no «get» gift (the test's
  free things), otherwise the crafting window is wider than the bag; then one line: on the right a yellow «make»
  as wide as the bag's action button (`TabRow.WIDE`); if more than one can be made — «MAX» before it, from five
  — and «×5» (then «make» is 2/3 of the width, they 1/3 each; for what a kiln, a forge or a bloomery makes «×N»
  stands in the place of «×5», N a full stack, and under the panel a line for each such station near with its slots,
  `StationWork`, [workshop.md](../crafting/workshop.md), user 2026-12-22), on the left the stations in a row (hands, near
  ones, then far ones pale — as many as fit); at a dye vat «wash out | dye anew» (amber) in its place. In the recipe's head, at its end, a pin pins the recipe (lit while
  pinned) and, once something was asked for, «Repeat the last» (an arrow and the last thing's picture) chooses that
  recipe and queues one more, letting a paused queue go (backlog 2е items 5–7, user's picks 2026-12-19). The queue's
  row (`CraftPanel._show_queue`) has a cell for each job while they all fit, else one for each run of a recipe, «×N»
  what it makes, and «+N» for the cells left out. The most it takes, «×200», is wider than such a cell (24 px) in the
  font's digits, so its counts are in digits half as wide (`HotbarSlot.narrow`, `src/client/common/narrow_digits.gd`,
  user's pick 2026-12-22); one too wide even so goes without its «×» («1600» sling stones). The recipe
  pinned stands in the left column under the state (`PinnedRecipe`, the toasts under it): its name with a cross, a
  line per material (have/need of the bag and the chests near), its station and tools, each turning green with a
  tick once there (the name too when all are); a tap opens the craft tab on it (`Hud.open_craft_at`); it is kept per
  world and character in `user://pinned.cfg` (`BookMarks.section_of`). Opened at a station (a tap on it,
  `InventoryWindow.show_station`), the kinds column gets that station's tab first (`@<item>`, its picture), chosen,
  with only its recipes and those of the stations it `serves` for (`CraftPanel.station_tab`; a fireplace, a
  campfire's). While not one of them is known, it shows those that only a skill's level keeps closed
  (`Knowledge.locked`, decision 247; beside open ones they are not shown, the user's pick 2026-12-22), the lowest level
  first: a pale picture, a star with the level in the corner (`HotbarSlot.closed`), «Needs skill: …» where «make» is and
  no pin; no other tab and no search shows them. With none of those either the tab says that the station's recipes open
  once their materials have been in the bag, over the line of what others left in a kiln, a forge or a bloomery (shots
  `craft-closed`, `craft-closed-none`). The sorting by kind and the tabs go in the order of
  `Items.CATEGORIES`, by how much they matter to play: tools, stations, materials, food, healing, light, gear,
  planting, then what a home is made of together (blocks, building, furniture, decor), music (the things set down are split into stations, furniture, decor and
  building by `Items.prop_category`; a thing set on a table or hung on a door (`on_table`, `wreath`) is decor too; an item's `category` field overrides, `tab_icon` picks the tab's picture: what says the kind at a glance, unlike its neighbours; without it the kind's first item stands there); the crafting
  recipes are sorted the same way. The action button on the game screen names what it will do now
  (`Controls.action_name`, once per `LABEL_TIME` by `WorldActions.front_kind`, and when the hand's thing or the mode changes; a change of the bag alone leaves it for `Hud.ACTION_NAME_MS`, since a look ahead costs ~0.5 ms on a PC; `front_kind` takes the kind by `_choice_kind`, which stops at the first grass worth more than the best tree or bush where `front_choice` ranks every cell ahead — the same choice that
  `act_in_front` makes, with no change of the world): «Drink» at water with an empty hand or any tool, «Fill with water»
  with an empty vessel, «Gather» at berries with a torch in the hand, «Dig» when everything around is
  gathered, «Chop», «Mow» (grass with hands — «Gather»), «Hit», «Pick up» (a beast's body before the feet); for a building item, food and healing — «Place»,
  «Plant», «Put», «Eat», «Bandage»; if there is nothing in front — by the tool in the hand («Fish», «Throw»,
  «Shoot»…), otherwise «Gather», and shows its picture (a hand with no item); the label over the hotbar is in
  the same frame as the clock and of the same height: the bag's gauge, a division per cell,
  all divisions of one width with any bag (`Hud.BAG_DIVISION` 6 px, free ones slightly lighter than the pit:
  with a backpack there are more and the label is longer, `_fit_bag_meter`), the occupied ones filled with a
  light shift to warm towards the end (`Hud.bar_shade`), on top — only the weight «35 / 40 kg»
  (`UiStyle.draw_weight`, red when overloaded). The clothes and bag slots on the character are chosen by the
  first tap (the panel says what is there), the next changes what is worn for the next thing for that place
  from the bag, after the last takes it off (`_next_wear`). The clock: the season, the air temperature
  (`Hud.air`, `Warmth.air` without fires and clothes; the line is updated 4 times a second, `CLOCK_EVERY`), the
  day and the time, its right edge on the hotbar's (`_align_clock`). On a server of another's its last part is the mark of
  the connection (`link_mark.gd`, `LinkMark`; backlog 2п item 6, the user's pick 2026-12-27: by the clock, always shown there): three
  bars green under 100 ms, two amber, one red from 250 ms (`LoadRow.SLOW_PING`, `BAD_PING`, as the host sees them) or with the
  server silent for `QUIET` 2 s; none in single player and on the server made here. A tap on the clock then opens its
  numbers in words (`link_card.gd`, `LinkCard`, a kit's `TapCard`), one more puts them away.
  Build mode (`build_bar.gd`, [interaction.md](../interaction.md)): the hotbar is replaced by a palette of all
  the bag's blocks and things in one row, made as a hotbar without hands (the same cells, arrows, finger
  scrolling and width: up to 10 cells, in portrait up to 6; no filters yet; the same for farm mode), above it a
  panel in one row, buttons the size of ordinary ones: the figure in a circle (line → plane → square → cube) |
  «level the ground»; the kind of block in a circle (block → slope from below → slope from above → steps; no
  «turn» button since 2026-11-26: a tap turns a lone slope's ghost, Y on PC); the figure's height (1–6, its own for each: floor 1, walls 3, cube 5) | the walls' thickness (1–4,
  a floor has none); undo ↶ | redo ↷ of the blueprint (Ctrl+Z, Ctrl+Y or Ctrl+Shift+Z on PC; dimmed when
  there is nothing to undo or redo, 2026-11-26); draw/erase (erasing is red) | «clear blueprints» (a second touch within 3 s: the button
  turns red, a notification); exit (B) separately. On a narrow screen the kind of block goes in a separate row
  above the panel (measured as under «Blocks», `BuildBar._row_width`), on a low one all stay in the one row, the bar drawn
  smaller. The bar is placed anew when other buttons ask other room (the copy tool's, a ready blueprint's own:
  `Hud._on_mode_bar_resized`), so it stays in the middle and on the clock. Hands are not shown, the chosen cell is the hand at work; the bag's label is hidden (the
  palette counts blocks); the action button «Build» («Level» when levelling; always of one size, words wrap inside)
  is pressed once and held pressed («Stop») while it builds (released in the same frame building stops:
  `Hud.update_state`: the action button and the sleep screen every frame, the rest of the state every
  `STATE_EVERY` 0.1 s). In the bag, blocks (a hammer) and everything that is set down
  (`act_place`, an arrow) have a wide button that enters the mode. Notifications (`Hud.toast`) — a list of three under the state (the toasts said in a frame are shown at its end, only the last three of them; what is told while the loading screen still covers the
  game, a skill's new level and a card's part too, waits for it to fade and for the card of the entry to be read, then comes
  three at a time, the lines first: `late_notices.gd`, `Hud.when_seen`): a new one floats to the
  end from transparency, rising, and the oldest (by time or when the list overflows) goes up into
  transparency, and the list closes up after it (`FadingList`). Under them, a list of its own for the server's
  notices to its host (`Hud.server_note`, the event `noted`: who joined for the first time or came back, lost
  the connection, left, was disconnected or banned by a host, was not let in and why): cool-tinted panels with
  the server's mark, three at most, 6 s each. Both lists are drawn over the windows and their shade (`TOASTS_Z`), taps go through them.
  What both told is read again in the knowledge book («What was told on the screen» below).
  Beside a window they wrap short of it; where it leaves them less than `TOAST_LEAST` under the state (the bag of a phone on
  its side, its tabs lay under them), they stand in the corner of the stick, short of the hotbar (`Hud._place_toasts`,
  `toasts_low`), on a computer over the chat's lines there.
  The column in the top left corner (`Hud._left`: the state, the walk, a recipe pinned, the
  newcomer's step, the notifications) begins as far from the screen's edges as the buttons in the right one (the owner's
  ask, 2026-12-22): what does not show there leaves no gap over the rest. So the box of the state is hidden while
  it does not show (`Hud._fit_state`), and the two lists stand in one room, the server's under the
  toasts only while there are any (`Hud._fit_lists`).
  The asks of other players (`src/client/ui/people/ask_list.gd`, `Hud.asks`; the owner's picks 2026-12-22): an invitation
  into a team, an asking to trade, to be carried and a challenge to a duel (`AskList.KINDS`), each a kit card (`AskCard`) with the
  player's figure 1 to 1 in its head when they stand near (a piece of the sheet their figure already has,
  `AskList.face_of`; else the kind's icon), «Отказаться | Принять» (green for the team, a duel's burgundy with gold
  letters for a challenge) and a line of time left that turns red at its end; the newest on top,
  three at most, «ещё N» for the rest; a quiet `ask` sound and the `call` buzz as one comes. Where they stand is the
  setting «Запросы» (`asks_place`: at the top in the middle, by default: under the minimap's column on an
  upright screen, beside it on a wide one, the toasts wrapped short of them; at the top of the toasts'
  column, the toasts moved down under them; over the hotbar; `Hud.place_asks`). One
  run out of time while the server holds it waits in the tab «Команда» («Запросы») and puts a dot on the bag's
  button and that tab till that tab is opened (`AskList.saw`); in a duel every ask waits so, no card over the fight. The
  game's own offers stand among them (`AskList.offer`: the report of the first long freeze, 20 s, [../logs.md](../logs.md);
  «Save your character's code», once, after an hour in the worlds of others, a minute, `code_reminder.gd`): no sound, gone for
  good when run out or in a duel. The asks of a player hidden (`Hidden`,
  [teams-land.md](../territory/teams-land.md)) have no card, no sound and no dot. The menu of another player (`person_menu.gd`,
  by a tap or a hold), of a tame animal (`animal_menu.gd`, [the yard](../wildlife/yard.md)), of a thing (`thing_menu.gd`), of what
  the build mode holds (`build_menu.gd`) and of a cell (`cell_menu.gd`) is the kit's `HoldMenu` ([kit.md](kit.md)), over the finger and
  kept off the controls at the bottom (`Hud.asks_bottom`), under the finger where it would cover those at the top
  (`Hud.cards_top`: the minimap, the buttons), closed as the bag, the book or the pause opens over it (`Hud.close_cards`). The
  card of an animal's details (`animal_card.gd`), of one's own sack and of the connection are kit cards, their base `tap_card.gd`, `TapCard`.
  The menu of a thing (`ThingMenu`, `Hud.show_thing`; decision 293, a card till 2026-12-29): a finger held for `Press.HOLD_MS` on a
  thing set down, a boat or what lies on the ground, out of the modes, opens it (`thing_press.gd`, [../interaction/build-mode.md](../interaction/build-mode.md)).
  In its head the thing's picture and name, under it how full it is, how long a
  fire burns on or whose a post is (`facts`), then a row for each thing that can be done with it (`offers`): first what a tap
  does (`Gathering.act_of`); a thanks to another player who set it down ([../territory/thanks.md](../territory/thanks.md)); of a chest «Разложить» the bag, of a fire its fuel and putting it out, of a boat its cargo
  (of the one sat in getting out too, `Controls.own_vessel_at`), of
  one's own post «Права и цвет земли» (the tab «Land», `open_land`); then «Переставить» (the build mode with the thing's own
  tab open, `BuildPalette.arrange`); last «Забрать в сумку», of all that goes there (`Placed.goes_into_bag`: not a campfire nor
  a cross; the owner's ask of 2026-12-25), a chest with what lies in it; it is off while a fireplace burns or a thing of snow
  melts. A note on the ground, which a tap reads, has it too; a rope and a ball go there by their first row. One's own post
  taken frees its land, so its row says that and asks for a second press (`unclaim`); a teammate's is not offered.
  What the land keeps from the player is not there. A far thing is walked up to first (`Controls.do_at`). It is looked at anew
  twice a second (`Gathering.still`) and closes when the thing is gone, by its rows (but for a fire's fuel), the next tap
  on the world, a mode or a window. The tip `[core.tips.hold_thing]` tells of it; shots `hold-thing-chest`,
  `hold-thing-boat`, `hold-thing-fire`; test `save_test.gd` `_thing_cards`. A held cell of the bag or a chest let go where it was
  (`InventoryWindow._open_menu`), of the hotbar (`Hud._hold_slot`) and a recipe (`CraftPanel._hold_recipe`) open theirs. Shots `asks-top`, `asks-left`, `asks-bottom`,
  `duel-ask`, `team-person`. The way back to one's own sack after a death (backlog 2р item 5) is the client's alone:
  `sack_way.gd` (`SackWay`) knows each sack lying (`Character.sacks`, `sack_ends`) in words («103 м · 20 м ниже ·
  пролежит ещё 4 дн 20 ч»). `way_marks.gd` (`WayMarks`, under the rest of the HUD) draws the marks of the newest
  `MOST` (3): an amber plate with the sack (`assets/ui/sack_mark.png`, 64 turns of its tip, drawn by
  `tools/art/things/sack_mark.py`) with the metres under it. Off the screen it stands where the way to the sack leaves the
  screen's free part, off its edge and off every part of the HUD that stands there (`free_way`, `Hud.standing_parts`: a
  new part of the HUD goes into that list); on the screen it hangs over the sack; within `SackWay.FOUND` it is gone, the
  sack's own words stand there (`SignLabels.near_sack`). For 10 s after a death it says «Ваш мешок». A tap on it opens
  `way_card.gd` (`WayCard`): «Идти к мешку» (`MarkerWalk`) or «Скрыть метку» (`Markers.put_sack_off`, saved with the
  markers), brought back in the sack's window on the map. The same marks lead to the points of the map the player keeps on the
  screen (user 2026-12-29): `point_way.gd` (`PointWay`; both extend `way_to.gd`, what `WayMarks` and `WayCard` ask of a kind
  of spots) has the player's markers and the discovered places with the pin of their window lit (`Markers.pin`, `pin_place`,
  `pinned`), `Markers.PINNED_MOST` (5) at the most, saved with the markers. Their plate is smaller and in the point's colour
  with its picture (`assets/ui/point_mark.png`, greys tinted, the same generator); each says its name for 10 s as it
  appears, on its ground where that is built, and is gone within `PointWay.FOUND`. A line of the tab «Chores at home» leads by such a mark too, one at a time and not saved
  (`chore_way.gd`, `ChoreWay`). Marks one way stand one before another
  (`_boxes`), but not up to the player (`CROWDED`). `vitals_panel.gd` (the state in the
  top left corner, exactly a button tall and joined to its frame; the user's pick of 2026-12-27): health as a row of
  raised cells, `Vitals.CELL` = 10 health each, as many as `Vitals.most` holds (more with Hardiness), then golden ones
  for `Vitals.extra`, health just lost pale for a moment, and stamina as a row under it, both with a picture and a
  number. Then standing tiles filled from the foot, a picture over a number (`COLUMNS`): a diver's breath
  (`VitalsPanel.under`, red and blinking under `LITTLE_AIR`), the seconds left of the protection after a death
  (`shield`, [respawn-pvp.md](../territory/respawn-pvp.md)), satiety, water and sleep under `SHOW_FROM` (40,
  `VitalsPanel.bar_shown`; red under 10, `urgent`), warmth while too cold or hot, all four while the bag is open. Last what acts
  on the body, two in a column, green under what helps and red under what hinders: sitting by a fire, a rested morning
  and a hearty table, then ill, wet, out of breath, overloaded (`VitalsPanel.debuffs_of`). The panel is as wide as what
  it shows; in a short room (`fit`, called by `HudLayout._fit_state`) all the tiles narrow alike (`TILE` to `TILE_SHORT`), then the cells, then the tiles again, and on a large
  interface what acts on the body goes in a row under the rest. Its pictures and digits are one sheet,
  `assets/ui/state_panel.png`, drawn by `tools/art/vitals/`), `slot_list.gd` (`SlotList`, the list any slot of the character opens when
  held 0.35 s (`HotbarSlot.holds`, `hold_ms`), the kit's `HoldList` by the slot: the finger slides to a row, lit by a
  frame, and lets go to take it; let go on the slot, it stays for a tap; a press elsewhere, a tap on the slot, the slot
  out of sight and the screen turned close it; the tab the slot stands in does not scroll with that finger; `attach` a
  slot, give the rows in `fill`, do what was picked in `take`), `hand_tools.gd` (the hands' list, on the hotbar and on the tab
  «Character»; backlog 2м item 9, user's picks 2026-12-20, 2026-12-25): on the hotbar from its left edge over it, the
  first choice nearest the finger; two sections side by side: the tools (`tools`: the best one for what the body faces
  (a tree an axe, a cell by what digs it), bare hands, the best tool of each other class, lights, instruments, kites,
  a bird call, at most 8) and the weapons (`weapons`: the best of each class of `Tools.WEAPON_KINDS`, how much of what a bow or a
  sling shoots is in the bag at the row's end, faint without it); a bag without weapons has the tools alone, with no
  strip; the hand's own thing in gold even when not the best; picked, it goes into that hand (`Controls.put_in_hand`);
  the action button is not touched), `wear_list.gd` (what a slot of the body on the tab «Character» may wear, the
  owner's ask 2026-12-24: the things of the bag for it and the one worn, in gold, the warmest first (for the back the
  bag with the most slots), alike ones once, with what each gives at the row's end (`FactChips.worn_wells`: warmth,
  rain, wading, sun, a bag's slots), «Take off» last; it stands beside the slot, over the figure; with nothing worn and nothing
  to wear it says so and does not open), `outfit_list.gd` (`OutfitList`, the outfits, decision 439, the user's picks 2026-12-30: each with
  its picture, name and warmth, the one worn in gold, how many of its things are at hand where some lack; a tap puts it on, a message
  names what is nowhere. Opened by a tap on the hanger in the corner of the figure on the tab «Character», with «Remember what is
  worn» last, and by the HUD's button of the bag held, `hold_by`, with the bag shut and without that row), `outfit_panel.gd` (the panel at the window's foot of the
  outfit put on last: its things, faint those nowhere, forget by two taps, name and picture in `things/outfit_window.gd`, remember
  what is worn in its place), `quick_needs.gd` («поесть», «попить», «поспать» by a tap
  on the need's tile of the state panel, the user's pick 2026-12-27; till then buttons beside it: clear parts over the
  tiles shown, `VitalsPanel.over_tiles`, `tile_rect`, the one pressed lit; a tap eats the food that spoils
  soonest (`best_food`), drinks from a vessel of water or a plain drink (`best_drink`), lies down to sleep
  (`Protocol.SLEEP`: the server takes the body to the nearest own bed); a hold of «поесть»/«попить» opens a
  list of the bag's food or drinks under the tile (`choices`, the stalest first; the kit's `HoldList`, as the hand's tools): slide and let go on one,
  or let go on the tile and tap; the setting `auto_eat` («Игра → Автоматические действия», off) eats and drinks by itself
  under `Vitals.HUNGRY`/`THIRSTY`, a bite in `AUTO_PAUSE`), `sleep_screen.gd`
  (clear, over the whole screen in sleep but under the HUD's buttons and windows: a tap on the world, a step, the jump or the action wakes, `Protocol.SLEEP`; the bag, the map, the menu and the other buttons do not, and the action that woke does nothing until let go, `Controls.hold_off_action`; the picture
  dreams meanwhile, `CameraRig.dream`: grade.gdshader `dream` makes bright things glow, sinks the colours
  halfway into a pale blue, darkens it only a little towards a deep blue, blurs the edges strongly (a wide blur from near the middle out) and darkens them a little, the middle sharp; it eases in over `DREAM_IN` seconds
  and out over `DREAM_OUT`; «Go to sleep» is the tile of the energy, `quick_needs.gd`), `body_feedback.gd`, `hotbar_snow.gd` (snow settling on the top edge of the hotbar and of the weight panel, `AirEffects.hotbar_snow`), `common/sound_marks.gd` (marks of sounds' directions), `common/vibration.gd`, `haptics.gd` (what the phone buzzes for: `docs/systems/character.md`).

**Photo mode** (backlog 2г item 28, the user's picks 2026-12-17): `photo_mode.gd` (`PhotoMode`, made at its first
use by `Hud.open_photo` in the HUD's layer beside it), opened by the camera button in the camera cross's corner over the right turn
or right of the folded cross (`hud.gd` `_build_camera`; no longer in the pause menu, user 2026-12-21) or the key `photo`
(P, `keys.gd`); not over the death screen, asleep or behind the main menu. The HUD hides (`hud.visible`), the cursor
frame too; the player stands still (`Main`: `playing` is false while `Hud.photo_on`). The world goes on; alone in one's
own world (`alone`, as `DeathFx`) «Freeze» stops it (`Engine.time_scale` 0; the camera glides by the real time between
frames, `CameraRig.real_time`; leaving lets it go). The camera is let go of the player: `CameraRig.free_at`, the point
the view follows (and turns round, `_eye`) instead of the player, moved by a finger or the mouse dragged over the world
and by the walk keys, at most `REACH` (12 units) from the player, the screen kept within the chunks a phone builds round
the player. It turns and tilts as the usual view and zooms through `ZOOMS` (pixel sizes, `CameraRig.target_height`; two
fingers pinched, the wheel, ±); leaving puts back the turn, tilt and pixel size of before. Lists of choices open over
the buttons (`_toggle_list`): proportions (`ASPECTS`: the screen, 1:1, 4:3, 3:4, 3:2, 16:9, 9:16 — a crop, the screen
shaded round it with a light line, `crop_of`) and frames (`photo_frame.gdshader`, drawn round the crop in the world's big
pixels: polaroid with the season and day in its wide strip, film along the long sides, old photo, vignette) as rows of
joined tabs (`TabRow`, a button tall, the choices shared evenly between the fewest rows, the chosen lit); the rest as
strips of small pictures as big as the buttons (`photo_strip.gd`, `PhotoStrip`: dragged, flicked, wheeled, a tap picks),
each under a section strip (`Kit.section`: icon and «title: the chosen one», `[photo_pick]`; the pictures carry no names,
as icon tabs). The button of the open list is lit amber. The buttons stand in a `KitScreen` beside the hidden HUD (its place,
scale and theme), whole on every screen: on a phone's side the open list has smaller pictures (`LOW_SIDE`), and where a large
interface leaves less room than the buttons take, all of them are drawn smaller (`Kit.fit_panel`). Filters (`FILTERS`: 22
looks of the phones' photo apps — Instagram's set as CSSgram writes it,
Telegram's, HyperOS gallery's — made of `photo_look.gdshaderinc`'s `photo_*`: a colour matrix (sepia, hue), saturation,
contrast, gamma, shadow and light tints, gain, matte, vignette; no LUT texture, the web's texture limit): each picture is
the middle of the live world image through `photo_thumb.gdshader` (one tiny draw each). The sky (`_fill_sky`, five
strips): the hour (`SUNS`, by sun time), the season, the weather (`WEATHER_IDS`), the moon's phase (`MOONS`,
`Clock.moon_pin`), each with «As is» first, and the screen's glass (`GLASSES`: clear, drops, frost;
`Effects.clear_screen` holds `AirEffects` to it whatever the weather, clear by default); pictures drawn in
`photo_sky_tiles.gd`, as a real picture of each would need the world drawn once for each (the user's pick). The sky is this
screen's only: `RemoteClock.set_look` lays its fields over every snapshot and frame (the server's clock untouched, also in
multiplayer; `world_value` reads under it), `Sky.settle` takes it at once (season colours, leaves, snow, wet ground) and
`Effects.fill_next` fills the air with the falling weather; another season keeps the sun where it stood. Leaving lifts it
at once. The screen's effects (`_fill_screen`: `Crt`'s looks, palettes and pixel sizes, the settings' at first, put back
on leaving; `CameraRig.crt_held` lays the tube's frame meanwhile): pictures made on the CPU from the world image when the
strips open (`photo_screen_tiles.gd`). The shutter (Space, Enter) hides the buttons and the shade for a frame and reads the crop, frame and all,
into a PNG (`photo_file.gd`: the browser downloads it, Android puts it into Pictures/<the game> through MediaStore,
`AndroidFiles.to_pictures`, a computer into the system's Pictures/<the game>, else `user://photos`). «Share» (after a
picture, where `Share.images_available`) hands it to the phone's own sharing: `navigator.share` with the file in a browser,
`Intent.ACTION_SEND` with the MediaStore address on Android (`Share.image`). «Picture for a wall» (`open_print`) reads the screen
as the shutter does but without the frame and opens `photo_window.gd` (`PhotoWindow`, a kit window in the mode's screen): the photo
brought back to the world's pixels (`photo_points.gd`, `PhotoPoints.native`), a part of it shrunk to the chosen canvas's points
(`cut`: a pixel a point, 1:2 … the whole photo; `photo_preview.gd` is dragged, pinched, wheeled), the canvases by size (dim: none clean in
the bag), the frame's colours and what it takes; «Make the picture» writes it in its 48 likest colours (`text_of`) and asks the server
(`photo_print`, [../crafting/placed.md](../crafting/placed.md) «Photos on canvases»). A tap on the world closes an open list, else
hides and shows the buttons (H). Escape, the phone's back, P or the cross leave. Its keys reach nothing else. Review shots
`photo-ui`, `photo-frames`, `photo-filters`, `photo-filters-all`, `photo-aspects`, `photo-sky`, `photo-sky-all`, `photo-glass`,
`photo-screen`, `photo-screen-tape`, `photo-print`, `photo-print-near`, `photo-print-none`, `photo-print-bar`, `photo-shoot` (shot key `photo`).

**«Knowledge book»** (decision 200, `plan/design/ui.md` «Книга знаний»): `knowledge_book.gd`, a kit window
opened by its button at the top of the screen and the key K (`Hud.open_book`, «The book's button» below), by the name of what is
chosen on the crafting tab, in the bag, a chest or on the figure (below), and by the row «Page in the book» of the menu of a held cell of the
bag, a chest, the hotbar or of a recipe (all through `Hud.open_book_at`, over the bag). Closed, it is kept hidden
(`Hud.book_window`, `kept`) and shown again by `KnowledgeBook.reopen` (its first tab, no search, nothing to go back to)
while what it was built of holds (`_built_of`: every mark's key, the recipes closed, the skills' levels, the language,
`ItemIcons.made`, the world); else a new one is made (optimization row 18: ~75 ms on a PC made anew). A tab's list makes its rows only as they come within a screen of the view and hides the rest (`_show_rows`; the search lays out the rows it leaves, `_filter`): «Things» of ~600 rows took ~0.8 s on a PC to open and ~0.4 s to show again when every row was built and laid out. A kit window hears no keys while hidden. It puts no shade
of its own (`backdrop` none): a system window with a head (the title «Knowledge book» in the middle, a cross in the right corner that closes the book from any screen; the arrow «Back» in the left one, there while there is a screen to go back to, goes one back), the world behind blurs and darkens as behind the pause. It is a `full` window of the kit ([kit.md](kit.md)): one size on every tab
and card, that of the settings, its lists taking the room its head and tabs leave (the user, 2026-12-22;
`save_test.gd` `_book_one_size`). Eight joined tabs,
pictures all but the one shown, which has its name too (`_light_tabs`)
(no tab of recipes apart: a thing's card holds its recipes whole, the user's pick 2026-12-03):
«Things» (what has been in the bag, what a known recipe makes, and what a recipe nearly known makes,
`Knowledge.almost`: a dark silhouette, a missing thing a red «?» in its recipe and under it how to come by it, see «Where a missing
thing comes from»; over them the nearest steps, both below), «Stations» (had, or named by a recipe shown),
«Animals» (beasts, birds and insects, fish met: `Knowledge.creatures`, `creature_facts`) «Plants» (trees,
bushes, herbs seen or gathered: `Knowledge.plants`) and «World» (short articles on how the world works: the
`guide` records of the mods' data, `content/core/data/guide.yaml`, each open once the character lived through its
event, `Knowledge.events`/`opens`; `Notice._events` notes them once a second (the things had are looked at only as they come into
`Knowledge.seen`, `_looked`, audit GAME-110): night, hunger, thirst, cold, wet
clothes, rain, snow, a wound, tiredness, a death, a campfire or a station had, autumn, winter, a fossil had, a skill's first level, the morning after the first night; "start" open at once; under strips by the record's `section`: «Where to start», a newcomer's first day (below), «Body», the bars by the heart, open at once,
with the numbers of `vitals.gd`, «Skills», its articles and then a row for each skill (`@<skill id>`) whose card is built from
the skill's record: its `grows` text, the character's level and what it does now
(`skill_effects.gd`, shared with the character window's tooltips), how it fades, and what each level opens
(`KnowledgeBook.skill_opens`: by name the recipes of the things seen, a count of the rest); «World», the rest) and
«Tips» (the loading screen's tips by topics, open from the start: a topic is a `guide` record of the section `tips`, its card a
row for each of its `tips`, a picture and a sentence or two; the search looks through their words. A new tip is a line in
`guide.yaml` and a key `core.tips.<name>`: it is then on the loading screen and in the book), «Cards», the album of
collectible cards ([cards.md](../cards.md)), not a list but pages of pictures (`AlbumGrid`, `AlbumCard`), with no search, and
«Notices», what was told on the screen (below); the server notes what is met (`src/shared/game/player/notice.gd`: once a
second the animals within `Notice.SEE` of a player are seen, those fleeing from a person fled, the trees and
bushes within `TREES_NEAR` cells and the herbs within `HERBS_NEAR` seen; `WorldActions.met` for killed, tamed and
gathered, `Wildlife.bit` for bit; «caught» comes from the bag: the animal's `catch` or `trapped` thing had).
An animal's card tells more for each way it was met: where it lives and when it is about (seen), that it bites
(bit), that it is shy (fled), its carcass (killed), what catches it (caught), its food from a hand and wool
(tamed); a plant's card its kind, and once gathered what it gives. Old characters start with none (decision 200). Each tab is
a list by kind (`Items.CATEGORIES`, section strips) with a search field shown by a pull (`PullSearch`; each tab's list is built once while the book
is open, the search only hides rows, `_build_list`/`_filter`; the recipes of each thing gathered once, `_by_thing`;
the pictures in `UiAtlas`; UI-101); the «Things» list has a column of kinds at its left (`IconTabs`, as the bag's and
the crafting tab's: «All», then the kinds it holds; a kind leaves only its strip and rows, `shown_kind`, kept by «Back»;
words searched for look through every kind and light «All»), a tap opens the card (a thing with
`FactChips.item_groups`, what its tool does, «Where to get it»: every way to it but its recipes from the shared list of
ways (`ContentWays.to_item`, `_ways_rows`; a thing of the bag it comes from is a row of its own, «Ferments in a barrel from:
juice», up to `WAY_ROWS`; the world's records one line, «Dug from: peat, sand», up to `WAY_NAMES` names), «How it is made»: each recipe as the crafting tab tells it, then the things they take, never
the thing itself; a recipe with a skill `level` shows a chip «Skill ★N», red with the line «Needs skill: …» while
the level is short (`Knowledge.locked`, such recipes listed dark like those nearly known); a tool's card says
which skill it trains; «What it turns into» (`ContentWays.item_leads`, `_lead_rows`: juice ferments into cider, a bottle filled; rotting
left out); then the things made at it and of it, each a row to its own card; a recipe asked for
opens its product's card; its head's picture stands in a slot's frame of 2×2 bag slots, `HEAD`,
scaled by whole steps; a tree's and a bush's card shows the plant itself, `book.png` of its bundle named by the
record's `book` (shot in the game at its own camera by `tools/art/trees/book_pictures.py`), a herb's the frame the
game draws it with, cut from the plants' texture, `plant_drawn`). Upright the card takes the list's place; wide (two columns fit) it stands beside the list.
«Back» and Escape return to the screen before — the tab and card shown and their scrolls (`_history`, kept by
`go_tab`/`go_card`, the user 2026-12-05) — and close the book from the first one. Nothing the character has not met is shown. A quiet red dot
(the kit's rule, [kit.md](kit.md) «Dots») on a tab, a kind and a row marks what was not seen (an animal or a
plant: each fact known of it), an article's on the book's button too (below); a card opened reads it, a row that was on the screen is read as the list is left
(`_saw_rows`): `book_marks.gd`, kept on the device in `user://book.cfg`, a section per world and character, one copy for all
its windows; a world the book was never opened in starts with nothing new. The craft tab shares the marks (decision 202): a
new recipe's cell, its kind and the tab «Craft» carry a dot until it is chosen or its cell was on the screen and the kind or
the tab is left (`CraftPanel._saw_cells`, `any_new`; `BookMarks.start` makes everything known at the first look old, only once the
world's knowledge has come, `RemoteWorkshop.knowledge_in`: the craft tab is built with the HUD, before it). `KnowledgeBook.all_keys`
holds every key a row gives (`keys_of`), the recipes a skill's level short too, or a row would be new from the start. A section kept by an older version of the marks (`BookMarks.VERSION`) is started anew. Tested in `save_test.gd`
(`_every_window`, `_book_by_menu`, `_book_by_name`, `_search_in_book`, `_craft_names_book`, `_thing_links`, `_book_marks`, `_dots_lead`) and
`content_test.gd` (`almost`); review shots `ui-book`, `ui-book-almost`, `ui-book-axe`, `ui-book-pc`, `ui-book-animals`, `ui-book-boar`,
`ui-book-plants`, `ui-book-oak`, `ui-book-animals-pc`, `ui-book-world`, `ui-book-night`, `ui-book-locked`, `ui-book-skills`,
`ui-book-axe-skill`, `ui-book-skill`, `ui-book-smithing`, `craft-new`.

**The name that opens the card** (decision 302, the look the user's pick of 2026-12-25): the picture and name of what is
chosen in the bag, a storage or on the figure, and of what the recipe chosen on the craft tab makes (at a dye vat, of the
thing to dye), are one button to its card: `ThingLink`, `thing_link.gd`. It has no frame: an amber arrow after the name says
that it leads on, and «?» stands on the picture's corner till the player opened that card once, from there or in the book
itself (`BookMarks.visited`, kept with the book's other marks; the first row's card, which a wide book shows by itself, is not
one opened: `KnowledgeBook.open_card`, `picked`; the owners ask anew as the book closes, `InventoryWindow.book_closed`). A
collectible card opens itself and has no «?». With nothing chosen, or an empty slot of the figure, the words are a plain
line. `ThingLink.fit` breaks the name into as few lines as its room holds, all of about one length, so that the arrow stands
right after it: three lines are as tall as the panel's first line, which the switches' cut sets.

**A skill and a state in the panel** (decision 311, the user's pick of 2026-12-25). On the tab «Character» a tap on a
skill's bar, on a mastery's cell or on a state's chip (each a `TapWell`, lit amber while told of: `PersonPanel.asked`,
`told`) makes the panel at the bottom tell of it in place of a thing, in the same room: the window and the panel keep their
size whatever is told (`InventoryWindow._show_told`, `_told_tall`; the words take the room of the buttons, of which there is
none to press), a phone turned meanwhile too (`layout` fits the words anew, `_fit_told`). The next tap lets it go, as with a
stack, and two in a row open its page in the book; so does a tap on its name, a `ThingLink` with «?» till that page was opened
once (`BookMarks.page`). A slot of the figure chosen, another tab and a state that is over end it.
- What it tells is a hint of `PersonHints` (`person_hints.gd`): the picture and the name; in the corner at its right the
  skill's level and the way to the next («faded, was 5» for one that faded), or the time a state has left, which runs on;
  for a skill what its level gives as the wells of numbers a thing has (`SkillEffects.groups`, `FactChips.show_groups`);
  under them words. Of the words what matters most is told first and the rest as the room goes (`PersonHints.words`): the
  hallmark a mastery puts, that a skill is fading, what the next level opens (by name what the things seen would open and the
  ready blueprints, fewer names with less room, the rest by number), and the description, whole or its first sentence.
- `SkillEffects.facts` is the one place that says what a skill gives at a level: the same facts are the lines of the bar's
  hint and of the skill's card in the book, and the wells here, so the numbers can't differ.
- A state is a dictionary of `BodyState.state`: its `key`, the letters of its chip, its name, what it does by lines and the time
  left; the chip's hint is all of that. A state new to the game gets a key in `BodyState.KEYS`, the texts `[fx_<key>]` and
  `[fx_<key>_does]`, and an article that names it. A name that is its chip's letters too stays short, some eleven letters: a
  longer one widens the window on a phone's side as the state comes.
- Its page is the card of the thing that gave it, once that was had, else the last article open that names the state in its
  `states` (a `guide` record's field, the same keys). The articles stand from the broad to the narrow: once the player made a
  fire, its warmth leads to the article on the campfire and no longer to the one on the cold. With neither the name is a
  plain line.
- The strips over the states and the skills are lit while all this is new (`figure/hints`), and seen as the tab is left.

Tested in `person_hints_test.gd` (every skill at every level, every state in English and Russian, whether the words fit) and
`save_test.gd` (`_person_told`, by a finger); review shots `bag-person-skill`, `bag-person-told` (the key `told`).

**The book's nearest steps** (decision 237, backlog 2ф item 2; the look and what counts as a step are the user's picks of
2026-12-22): over the list of «Things» up to three things never had that are one link short, those that open the most
first (`NearestSteps.of`, the rule in [crafting/workshop.md](../crafting/workshop.md)). A block of their own at the top of
the list, which scrolls with it (`_build_steps`: the strip «Nearest steps» and a row of the list each, `_step_row`): the
thing (a dark picture while no recipe known makes it) and under its name what is left (`_step_left`): «All that's left is
to make it» green, «First: Cord» when a recipe known makes the one thing missing, else a red «?» and how it is come by
(below), «Smithing: level 1 of 3» amber. A tap opens the thing's card; wide, the first step's card stands
beside the list as the book opens (`_show_first`). Only with every kind shown and no search (`_steps_shown`); with no step
to tell the block is not there. Nothing is marked, counted or given for a step, and nothing of them shows outside the book
(decision 92: the game sets no goals). Tested in `steps_test.gd` and `save_test.gd` (`_book_steps`); review shots
`ui-book-steps`, `ui-book-steps-first`, `ui-book-steps-pc`.

**Where a missing thing comes from** (decisions 242, 274, backlog 2ш item 3; the look is the user's pick of 2026-12-23): what a
recipe nearly known lacks (up to half of its things, `Knowledge.almost`, [crafting/workshop.md](../crafting/workshop.md)) is told
under the recipe, a line for each, beside the mark it has among the materials (`_missing_line`). One that a recipe known makes
is named: its picture, «First: Planks», a row to its card (`_named`). Any other stays a red «?», its name not told, and the line
says how to come by it: «Pull up grass», «Dug from: Stone (Plateau, Rocks, Shore)». The words are `WayWords.hint`
(`src/client/ui/book/way_words.gd`):
- the guide's own for the things of the first day (`FirstDay.where`), else one way of `ContentWays`, told with the same texts as
  «Where to get it» (`WayWords.TEXTS`);
- of the ways, what the world gives of itself, never a block set down by a player or a melt; first what this character can do now,
  then what waits for a tool or a thing never had; a sure way before a chance find (`_rank`);
- a crop is told by its seeds, a by-product by the hunt of the beast it comes off or by the thing it comes out of (`_ways_to`);
- up to `NAMES` places, those met first, then the commonest (a beast by its `count` in each of its lands: the deer of five before
  the sheep of three); the lands beside them when they are no more than `LANDS`, or those of a find that comes in some alone
  (the item's `found.lands`).

The row of a nearest step tells the same after its «?», as fully as it has room for (`_fit_way`: the lands go first, then the
names past the first). A new way of the world needs its text in `WayWords.TEXTS` to be told here and on the cards. Tested in
`book_missing_test.gd` (no thing a recipe may lack is left without words) and `save_test.gd` (`_book_missing`); review shots
`ui-book-missing`, `ui-book-missing-two`.

**What was told on the screen** (the user, 2026-12-25): a message is gone from the screen in seconds; the book's last tab,
«Notices», keeps the last `MOST` (200) of each world.
- `MessageLog` (`src/client/game/message_log.gd`, `Hud.messages`) hears each as it is shown: the toasts (`Hud.toast`), a
  skill's level (`notice`), a part of a card (`card_note`), a fine find (`find_note`), the server's word to its host
  (`server_note`), the article needed now (`BookHint.told`). It keeps keys and lines, not words, so the list speaks the
  language of now. **Give a toast a key or a `Lang.line`:** words made by `Lang.f` (what a weather vane, a sundial and a clock
  read) stay in the language they were told in and name no page.
- What is told again within an hour of the world counts on in the entry that is there and brings it to the top: the pickups
  of a job are one line («+12 Log, +4 Branch»), a refusal is «The bag is full · ×4».
- It is kept on the device with the player's map of the world, `map/notices.bin` (`MapKeeper`,
  [saving.md](../saving.md)), never on a server.
- The tab is `MessageList` (`message_list.gd`): the last on top, under a strip for each day; a row is a picture, the words
  whole, when it was told and how many times. At its left a column of kinds («All», «New», «Gathered», «Server», «The
  rest»: those there are, none for a single one), over it the search of every list of the book. Rows are measured
  (`_lay_on`) and made only as the view comes near them, the rest taken to stand as high (a full log measured whole took
  ~0.1 s on a PC at the tab's first showing, 2026-12-25); what is told while the list is open comes in on top, and the rows
  in the view stay where they are.
- A message that names a page the book holds has its picture and leads there: who tells it says the page, or its title is
  among the line's values (`KnowledgeBook.pages`). One that names several, a pickup or recipes, leads to a page of its own
  with a row for each (`_message_card`). A line of recipes names two at most; the rest are those the last knowledge brought
  just before it (`RemoteWorkshop.learned`). One that names none has the icon of its key (`MessageList.PICTURES`: a new
  message may get one there), else its kind's, else a faded balloon.
- Nothing in it is new: no red dots. Tested in `message_log_test.gd` and `save_test.gd` (`_told_in_book`: from a pickup and a
  find to the list, its pages, the save); review shots `ui-book-notices`, `ui-book-notice-things`, `ui-book-notices-pc`
  (key `told`).

**The first day** (decision 242, backlog 2ш item 1; the user's picks of 2026-12-22): the milestones of a newcomer's first day,
told in two places. They are data, the `steps` of the `guide` record `core:first_day` (branches, a campfire, a workbench, a
stone axe, on a server a boundary post, a bed, the night by the fire): each a title, the words where to get what it takes,
its thing (`item`), what tells it is done (`done`: the thing was in the bag, `had`; the character's own bed, a mat is
enough; land of one's own or the team's; the morning after the first night, the event `dawn`) and when it is told (`when`:
always, only on a server, from the dusk on before the others); `finds` says in a few words where each raw thing comes from.
The rules are `src/client/game/first_day.gd` (`FirstDay`): `next`, the first milestone not done (one that has a better
tool of the same class has the axe too), and `left`, what is left of it: the recipe taken apart into what the world gives
(`FIND`), a part to make (`PART`), the station to stand by or set down, the thing itself to make or set down, else the
milestone's own words. Nothing is given for a milestone and none has to be done (decision 92); a test holds that the
article says where each raw thing comes from and that the words go in the line.
- The article, the first of «World» (the strip «Where to start»): `first_day_rows.gd` (`FirstDayRows`): a strip with how
  many are done, a row a milestone with its tick; under one not done its things (have/need) and where to get them, the next
  one amber, in sight as the card opens (`_to_next_step`). It stays in the book after the first day too.
- The line on the game's screen, with the article needed now the one hint of what to do outside the book: `next_step.gd` (`NextStep`), in the left column
  under the state: «Step 2. A campfire» and under it «Fiber 2/5: pull up grass» or «All there: make it in the bag»; a
  milestone done shows its tick for 2.5 s, after the last «The first day is done» for 8 s. A tap opens the article, with
  everything there the craft tab on the recipe. It lasts one game day played from the first look at a character just made
  (`Character.born`, set as they get the bag of the start, `start_bag`, so the client's first look finds it),
  counted by the game's clock and kept on the device in `user://first_day.cfg` (a section per world and character), so a death
  does not end it and the time away from a server does not count; a character older than that never sees it.
- It gives way (`Hud._hints_wait`) to a recipe or needs pinned, a duel, a card of the entry and the controls still to be told; the
  test, demo and benchmark worlds have no hints at all (`Hud._hints_on`). Its cross puts the newcomer's hints off on this
  device for good (the setting «Interface» → «Newcomer's hints», `first_steps`, which brings them back).
- Its words wrap to the messages' room (`HudLayout._set_toast_room`, `NextStep.fit`): where the number and the name do not
  go in one line the number is left out, and with less than `LEAST_WIDTH` (a large interface on a phone held upright) it is
  drawn smaller. A new milestone: a step in `guide.yaml`, its keys, its raw things in `finds`.

Tested in `first_day_test.gd` and `save_test.gd` (`_first_day`, `_large_interface`); review shots `first-day`,
`first-day-ready`, `first-day-done`, `first-day-night`, `first-day-over`, `ui-book-first-day` (any other shot has the hints off).

**The article needed now** (decision 242, backlog 2ш item 4; the look and the list are the user's picks of 2026-12-23): the
first time in a character's life that a trouble comes over them, a quiet line on the hotbar's top edge, from its left end,
says in two rows what it is and what to do about it at once, with the picture of the book: «Hunger», «Find mushrooms or
berries». A tap opens the article about it in the book (`book_hint.gd`, `BookHint`). Eleven of them: the night, hunger,
thirst, cold, an illness, wet clothes, rain, a wound, sleepiness, thin ice, a forest fire.
- They are data: a `guide` record that has `hint_at` is needed at that event of a life (`Knowledge.EVENTS`; `opens`, when it
  can be read, is another matter: the articles on the body are open from the first day), `hint` is the word for it and
  `advice` what to do, its `icon` the picture. The advice is one the article gives too; a test holds that each goes beside the
  weight's tab on a phone held upright (26 letters or so).
- The server notes the events (`Notice`) and sends the knowledge whole; `Hud._on_lived` hands them on (`BookHint.lived`).
  What a character had lived through when they came into the world is old and says nothing, so an old character is not met by
  a dozen lines after an update; to one just made (`NEWBORN`: who has hardly walked in their life) everything is news; to
  one from before the events were kept, who comes with none, those of the first look round are old too (`OLD_MS`).
- One at a time, the latest trouble first, `REST_MS` between two. A line comes without a sound, stays `STAY_MS` and goes. It
  waits (`Hud._hint_waits`) while anything is over the game (`EntryCards.free_now`), for the cards of the entry and another
  player's ask; hidden before half its time was over it comes again. One that waited is told only while its trouble is on
  (`Notice.states`, asked of the client's own copies): the rain that stopped behind an open window waits for the next rain.
  What is no state (the ice cracked underfoot, a fire near) is told at the first moment free.
- Its article is new in the book from the event on, read before or not (`BookMarks.renew`), so the red dot on the book's
  button stays after the line is gone and the button opens that article first.
- It takes a tap only once it is wholly in: a finger on its way to the world does not open the book. The chat stands over it
  (`HudLayout._place_chat`), so does the hint of what the mouse buttons do; where it does not go beside the weight's tab it
  stands over it, and with less room than its words take (a large interface) the advice goes into two lines
  (`HudLayout._place_book_hint`, `BookHint.fit`).
- The setting «Newcomer's hints» puts it off with the first day's line: nothing is told and no article made new. A new one:
  `hint_at`, `hint` and `advice` of an article in `guide.yaml`, its two keys; an event it waits for as a state goes into
  `Notice.states`.

Tested in `book_hint_test.gd` and `save_test.gd` (`_book_hint`: from the server's hunger to the article; `_book_hint_room`:
every size of the interface, upright, on its side and on a computer); review shots `book-hint`, `book-hint-thirst`,
`book-hint-night`, `book-hint-wet` (any other shot has the hints off).

**What a chest holds** (decision 236, backlog 2у item 5; the look and when it shows are the user's picks of 2026-12-23):
over an ordinary chest (`Items.is_chest`) a pin as those of the map, a round plate with the picture of what takes most of
its slots (`most_in`: in as many slots, what there are more of) and a tip on the middle of its lid (`chest_marks.gd`,
`ChestMarks`, the HUD's `chest_marks`: over the world, under the rest of the interface).
- With the bag open every such chest on the screen has one, at once; that of the storage lit in the window
  (`InventoryWindow.lit_chest`) is ringed amber. With it shut the chests near
  (`ChestMarks.SHOWN` = `Stock.REACH`, 10 cells, as far as the bag shows them and a tap opens them) have theirs once the player has stood `STAND_MSEC` (2 s) within `NEAR` (5 cells) of
  one of them, and `STAY_MSEC` (4 s) longer as they walk on: time to go to the one found.
- They wait (`Hud._pins_wait`) under any window but the bag's; with the bag shut also while anything else is over the game,
  in the build and the farming mode and while the interface, left alone, has faded.
- None over an empty chest, one the land keeps from the player (`Land.may_open`), one out of sight
  (`ChunkStreamer.covered`: under a roof, behind a hill; above the level cut), nor in the first-person view.
- Drawn on the screen, so it stands upright at any turn of the camera, in whole screen pixels, as wide as a chest. A plate
  that would cover another stands higher or aside on a longer stem (`_spread`, `PLACES`).
- It asks nothing of the server: what the storages near hold is told already (the event `chest`), and the pin changes with
  it. To spare a phone's frame the chests are looked for every `LOOK_MSEC`, `LOOKS` of those found are looked into a frame,
  whether one is in sight (the dear part) is asked as the view turns or after `SIGHT_MSEC`, and nothing is drawn anew while
  nothing moved.

Tested in `chest_marks_test.gd` and `save_test.gd` (`_pin_over_chest`); review shots `chest-pins`, `chest-pins-bag`.

**What is searched for in the bag, in the world** (decision 236, backlog 2у item 6; the user's picks of 2026-12-25): while
something is typed into the bag's «Search», every storage on the screen that holds it glows and has a pin of its own, the
other pins gone (`StoreSeek`, `store_seek.gd`: what is looked for and for how long; `ChestMarks` finds and tells).
- Any storage the player may open counts, not only the ordinary chests: a kiln, a barrel, a campfire, a boat's cargo, also
  farther than the bag's 12 cells. The kind of things chosen over the bag narrows it. The pin is amber, with the thing found
  that takes most slots there and how many of it there are.
- The glow (`FoundGlow`, [shadows-shaders.md](../rendering/shadows-shaders.md)) is a soft light on the picture that begins
  outside the thing's dark contour and breathes slowly.
- A storage of the player's own or their team's (`Land.mine`) is told of through walls and floors too: a paler glow and
  pin, with an arrow up or down for one `FLOOR` cells or more over or under the player's feet. Another's, or nobody's, only
  in sight.
- With the bag shut it goes on for `LASTS` (10 s; not under another window, as the pins), and as long as the player walks by
  themselves to one of the storages found (`TapWalk`). One of them tapped meanwhile opens with the same search
  (`HudMenus.open_prop`, `open_store`, `ChestMarks.sought_in`, `InventoryWindow.look_for`); any other opens with none.
- In the bag's list only the storages that hold it show, and of the headings only those over them, with their count and
  their button; the bag's own slots are folded while none of it is there (`InventoryWindow._follow_search`). The buttons
  put things into the nearest of those shown. What was found stays till the words change, so nothing goes from under the
  finger as things are taken out.

Tested in `chest_marks_test.gd`, `store_types_test.gd` and `save_test.gd` (`_search_lights`); review shots `chest-search`,
`chest-search-list`, `chest-search-walls`; the benchmark's novelty «storages found glow» (`Hud.hold_pins` with
`glow`: round every thing of the place).

**The book's button** (decision 242, backlog 2ш item 2; user 2026-12-22): an open book in the top row, left of the bag's
button (`Hud.book_button`), lit while the book is open, and the key K, which opens and closes the book (`Hud.toggle_book`:
nothing over another window, the map, a sign's, a trade's or a system one, on the pause menu, in the photo mode, on the
death screen). The pause menu has no such button. A world of this device alone (`ServerLink.alone`) stands still while the
book is open, as under the pause menu (`_show_book`, `_book_holds`), and is not drawn once the blur is whole
(`Main._still_behind_menu`); on a server the game goes on. A bag open under it stays open but is not drawn (`_show_book` turns its
`modulate.a` to 0: the book's panels are see-through), and is there again once the book closes (`_book_closed`); the bag's
key over the book puts the bag in its place (`Hud._bag_for_book`: the HUD hears it, `Controls` gets no keys while the game
stands), the map's, the gestures' and the chat's do nothing.
The button's red dot (`Hud.mark_book`) tells of an article of «World» open and not read yet, or needed now
(`BookMarks.new_articles`; two dozen events in a character's life open one), and of nothing else: a thing, a recipe or an animal new in the book comes at
nearly every step and has its dots in the book itself. It is counted as the knowledge comes, when one more event was lived
through (`_on_lived`), and as the book closes, never each frame. While it is lit, the button and the key open that
article (of the event lived through last, then in the book's order), else the first tab. Tested in
`save_test.gd` (`_book_beside_bag`).

What the nearest steps are counted over (`NearestSteps.prepare_part`: the ways of `ContentWays`, then their tables; ~100 ms on
a PC, a second or two in a phone's browser) is made ahead a part a frame once the game begins (`HudMenus._process`,
`_book_waits`), so the book's first opening costs what every later one that builds it does.

- The touch action button's colour follows the mode (`hud_layout.gd` `_tint_action`, `UiStyle.ACTION_LOOKS`): gold as usual, blue in the build mode, rust in the farming mode (green melted into the grass, the user's pick of 2026-12-10), burgundy with gold letters in a duel (`UiStyle.DUEL_LOOK`; then the hotbar's own bottom edge is burgundy too, `_draw_bar_edge`, and the hotbar shows both hands and the bag's weapons and medicine: `set_dueling`, [territory/respawn-pvp.md](../territory/respawn-pvp.md)). The build and farming modes' palette (`build_bar.gd` `_draw_frame`) has its bottom edge only in the same colour, solid, with no frame round it (the user's pick of 2026-12-21; edged all round until then, dotted with a thing chosen and the other kind's cells faded until the palette's tabs took the setting «Blocks and things apart» over, 2026-12-20).

**The lock on the action button** (`WorkLock`, [work-lock.md](../interaction/work-lock.md); the look is the user's pick
of 2026-12-25): `src/client/ui/hud/lock_mark.gd` (`LockMark`, a child of the button, drawn past its edges). While the button is
held and there is work to go on with, a narrow slot stands at its upper corner (the one away from the thumb), an open lock
in it and arrows running down; the finger pulling down (`TouchButton.pull`, `PULL` 30 pixels of the button) brings the
lock down onto the corner, where it snaps shut and stays as a badge, and lights run round the button's edge till it is
opened (they stand still while the body rests). The button stays pressed and says «Стоп» meanwhile. A tap shows nothing of
it. A computer has no such button: `src/client/ui/hud/work_panel.gd` (`WorkPanel`, under the state) says what is done and how
much of it is, with a cross. The benchmark times the lock drawn shut (`Hud.hold_lock`). Of a quarry the edge shows on the
ground too, a dashed line of the cursor's (`Cursor.show_site`), while the finger pulls the lock down and as long as it is dug.

**Left alone: the fading HUD and the always-on screen** (backlog 2м item 8, the setting «Interface → Left alone»
`fade_hud`: off by default, «Fade», «Fade, then clock»). `src/client/ui/hud/hud_fade.gd` (`HudFade`, the HUD's `fader`)
counts the time with no key, tap or stick (`CameraRig.idle`; 0 while the bag, the pause or a system window is open).
After `FADE_AFTER` (30 s) the buttons, the hotbar, the minimap, the stick and the clock fade to `FADED` (30 %); the
state's rows stay bright, its frame and background fade with the buttons (`VitalsPanel.set_frame`); a faded button
takes a tap as it is. After `AOD_AFTER` (60 s), with «Fade, then clock», the always-on screen comes over `AOD_IN`: the
grade's `aod` first turns the picture black, then from half way (`AOD_FLAT`) the global `aod_flat` has the 3D shaders
draw every thing in one flat colour (`aod_flat_look` in `common.gdshaderinc`: a built block by its material, a thing of
voxels by its voxel's lightness, a tree's wood and leaves by its foot, a picture by its place, water whole; natural
ground all one, so its levels and soil patches draw nothing; the crowns' see-through window is off), and `aod_line`
in `grade.gdshader` draws a grey line a world pixel wide where two flat colours meet (dimmer where only the face's
way differs). Grass is hidden meanwhile (`RenderToggles`); it, the player's figure and the minimap go only at that half
way, the picture black by then, so nothing vanishes from a picture still seen. Over it `src/client/ui/hud/idle_screen.gd` (`IdleScreen`)
draws the player as a white outline two pixels wide (the frame's pixels near its edge; the figure itself is hidden),
the HUD's parts as bare outlines of their own frames (`UiStyle.rim_of`), the health as white rims with empty middles,
no minimap, and the device's time large at the top with «Cloeverden» over it and the season, air, day and game time
under it, paler. The device keeps its own screen on meanwhile, in a browser too ([pitfalls.md](pitfalls.md)). The first
tap or key on the standing screen is taken and only wakes the game (all of it comes back
over `AOD_OUT`); the next one acts. Both can be held on to be looked at from «Testing → Debug → Effects and phenomena» («Interface faded», «Clock screen»: `HudFade.held`), whatever the setting. Shots: `hud-shown`, `hud-faded`, `hud-aod`, `hud-aod-forest`, `hud-aod-home`, `screen-fx-idle`.
