# Data, pitfalls, tests

Part of [Interface and settings](../ui.md). Texts, the pitfalls of the keyboard and the browser, the tests.

**Data.** The interface's texts are keys `[…]` in the UI code, translated by `lang/<code>.yaml`
([lang.md](../lang.md)); item pictures are with their bundles; the loading tips — the `tips` of
the `guide` records, `content/core/data/guide.yaml` (`MenuLoading.tips`; [hud.md](hud.md), «Knowledge book»); the sky's colours by the clock — `MainMenu.SKIES`.

**Pitfalls**
- After getting new assets (fonts, textures) run `--import` again, otherwise the HUD scripts fall with null
  errors that look like code bugs.
- The hotbar and the bag window listen to `Character.state_changed` (and chests to their own `changed`) and
  refresh at the end of the frame once, however many server events come (`Hud._counts_later`,
  `InventoryWindow._refresh_later`); a direct call of `refresh()` / `refresh_counts()` refreshes at once. The
  crafting tab piles up changes the same way (`CraftPanel.refresh`).
- Many cells at once (240 recipes with «Бесплатные предметы», a 336-slot playtest bag) never cost a whole
  refresh a frame: the crafting tab makes the missing cells `GROW_MS` a frame in `CraftPanel._grow` (it used to
  refresh the whole tab each frame for 2 new cells, 20–30 ms a frame on a phone for seconds), and the bag reads its
  things' pictures while shut (`InventoryWindow.warm_icons`, called by the HUD each frame), not in the tap that
  opens it.
- The strips of the storages near (`InventoryWindow.chest_grids`) are made only under the bag's own tab (`_strips_due`):
  each is 1–2 ms of a PC, and walking up to a campfire with the crafting tab open made them, unseen, in the very frame that
  tab is made anew.
- A wrapping label of the crafting tab gets its panel's width in `CraftPanel.fit_width` before it is shown: with none it
  is measured a word a line, and `InventoryWindow._place` shortens the list of recipes to one row for it.
- A JS snippet run from GDScript must be strict and must not touch `arguments` in a wrapper with named
  parameters: that makes an object per call (`gl_watch.gd`).
- `HotbarSlot.modulate` does not reach the slot's words (they are on its parent's canvas, `_ink`): fade a slot by
  `fade`, all of it by `show_by`. A `PatchBox` keeps its fields `@export`, or `duplicate()` (a box padded anew) loses its picture.
- A picture drawn apart (a `SubViewport` shown by a `TextureRect`, not by its container) is drawn in the very frame that first
  shows it, or it shows what the memory held: on a phone's Vulkan rubbish for a frame, here and in the browser nothing. Left in
  its default mode it is drawn only when the frame before has shown it, and a new `size` is a new picture. So its owner sets
  `render_target_update_mode` along with `visible` (`CardMaking.Layer.show_it`) and asks for `UPDATE_ONCE` where it sets a size
  (`CardSheet.lay`). To see such a frame here, on lavapipe: at `RenderingServer.frame_pre_draw` clear every new picture to
  magenta (`draw_list_begin` on its `texture_get_rd_texture`) and look for magenta on the screen.
- What is placed by hand beside a label or a container is placed by what that asks for, not by its `size` and `position`:
  a label not drawn since the language changed keeps the room of its old words, `reset_size()` too (the map's title lay
  over the place; `UiStyle.text_width`), and a container lays its children out only at the end of the frame (the clock
  under the build bar; `get_combined_minimum_size`).
- A touch in the browser arrives also as mouse motion (see [interaction.md](../interaction.md)).
- While shaders warm up, the HUD is hidden by the loading screen; the interface elements for the warm-up are
  on the world's canvas.
- While a world is not chosen, `Main.world` is empty and `_process` only watches the screen's safe area: the
  interface modules must not wait for a world on the menu.
- What watches every touch in `_input` and knows its own by the place alone (the lists scrolled by finger:
  `DragScroll`, `ScrollRow`, `ScrollColumn`, `SlotStrip`; the bag's stacks carried by hand, `SlotDrag`) asks
  `src/client/common/covered.gd` (`Covered.at`) at the press whether something drawn over it takes the touch, as
  Godot's GUI would (a later visible control with a mouse filter, a canvas layer above): without it the bag
  scrolled under the settings and the pause's shade (user 2026-12-21; save_test `_bag_under_windows`). A new
  handler of that kind asks it too.
- An input field on a phone in the browser opens the keyboard only with `html/experimental_virtual_keyboard=true`
  in `export_presets.cfg` (a hidden `<input>` over the canvas).
- Every input field of the interface (the sign, chat, joining a server, the server and its commands, the
  world's seed) passes through `src/client/ui/kit/text_field.gd` (`TextField.fit`): a field not being edited takes
  the keys as the finger (or the mouse button) lifts over it, as every button acts: a cover with nothing drawn
  takes the press, so a drag begun on it scrolls its list (`DragScroll` lets the cover go) and a lift off it
  takes nothing; a lift on the clear cross empties the field (user 2026-12-15). A drag begun on the field being
  edited, in a list scrolled by finger, scrolls the list too: the field keeps the keys, its caret and its selection
  (`_on_field_input` takes the moves before the field does; no text drag-and-drop); a list that gets shorter under the
  field being edited (the phone's keyboard coming up) scrolls to it, and to the line being written in a box taller
  than the list (`_list_resized`, `_show_field`); on focus the caret stands after
  the text and nothing is selected; the caret is drawn while the field is edited (`caret_force_displayed`: in
  the browser the page's focus is on the keyboard's hidden field, and without the window's focus `LineEdit`
  hides the caret); in the browser, when the tab is hidden or shown again, the field releases the keys and the
  keyboard closes, so that the next touch opens it anew (on Android after a tab switch letters did not reach
  the field); in the APK the game put away and back does the same. In a phone's browser the engine sets the field's
  text whole as the keyboard writes and sends no `text_changed`; the field tells it itself, 4 times a second and as it
  lets the keys go (`_tell_typed`, 2026-12-22: until then a list's search, a name and a seed typed there went unheard).
  The keyboard's height counts in the safe
  rect only while a field has the keys (`CameraRig._typing`): the engine hears it only as it slides, and one hidden
  while the game was away kept its height; the safe rect is also followed while the pause stops `Main`'s frame
  (`HudMenus._process`), else a window over the pause did not shrink for the keyboard (2026-12-15). While the keyboard is up (the visible area is lower than the tallest at this width,
  `window.cloeverden_tabs.up`), a touch does not give the canvas the page's focus (`tools/web_patch.py`): the
  keyboard does not close under a finger on a button or another field, does not blink on a touch of the field
  being written in, and the window does not shift under a finger. A touch begun beside the field being
  written in (on a button — after its action, on the world, on an empty place of the window) releases the field
  when the finger is lifted, and the keyboard closes; one begun on the field never releases it, wherever the
  finger ends up, when the keyboard has shifted the window. The chat opens with the field in editing, and the
  keyboard rises at once. When the phone itself has put the keyboard away, a touch gives the canvas the focus,
  as in the engine: a focus left at the hidden field did not open the keyboard on the next touch (2026-11-10).
  The keyboard's fields are marked `autocomplete="off"` so that the browser does not offer passwords on them,
  and the text is 16 px so that the iPhone does not zoom the page. The iPhone, and since 2026-12-04 the MIUI
  Browser (Chromium 135) too, opens the keyboard only for a field that got focus in the touch handler itself,
  while the engine gives focus a frame later: on every phone a finger lifted from a field that asked for the
  keyboard gives the hidden field focus once more (`TOUCH_END`; only the lift of a touch in which the
  engine asked, `cloeverden_vk_asked` at or after `cloeverden_touch_at`, not within 1.5 s, which missed a long press and a slow runner's every tap: at every lift it took 30-130 ms of each touch in MIUI Browser), and the engine's second ask for the keyboard
  (as the field hears the finger lift) leaves a focused, shown hidden field as it is instead of blurring and
  focusing it again outside the handler (`VK_SHOW`, `tools/web_patch.py`). When the phone puts the keyboard
  away (`up` turns false) the field is let go (`TextField`), so a tap on the same field asks for the keyboard
  on the press and the lifting finger opens it. The smoke test `upright` checks the focus inside the touch.
  Back from the background (another app, a tab switch) the MIUI Browser gives the page no window focus
  (`document.hasFocus()` false) until a touch whose default is let happen, and until then no input opens the
  keyboard (`keyboard.html` log, 2026-12-05): the first touch then is not prevented (`AWAY`), the browser's
  mouse events made from it stop at the window before the engine (`SWALLOW`, 800 ms) and its click focuses the
  keyboard's input again; `upright` checks it with `hasFocus` stubbed. The chat button on the iPhone opens the field with no
  keyboard: it is opened by a touch of the field.
  The Enter of a phone's keyboard («→», «Done») was not heard by the engine: it listens to keys only on the
  canvas, and the keyboard's single-line field does not change on Enter. `tools/web_patch.py` (`VK_ENTER`)
  passes this field's Enter to the canvas as a press and an immediate release (and a `beforeinput` with a line
  break — from keyboards with no key code), so the chat is sent and the login field goes to the next
  (2026-11-11). A new input field goes through `TextField.fit` too.
- A press that gives an input field the keys is the field's, never the world's (`Controls._gui_took_keys`,
  2026-12-05). In the browser the field asks for the keyboard as it takes the focus inside the press; the
  keyboard's hidden input takes the page's focus from the canvas, the engine hears the window lose its focus
  and drops the press it was handing the field (`Viewport._drop_mouse_focus`), and the press came out
  unhandled: a tap on the craft window's search dug the ground under the window. `Controls` notes the
  viewport's `gui_focus_changed` between its `input` and `unhandled_input` and gives such a press to nothing
  (`save_test` `_press_on_field`). Nor did the field hear that press: a tap on the cross of a field not
  being written in only opened the keyboard. So the canvas losing the page's focus to the keyboard's own
  input is not told to the engine (`tools/web_patch.py` `CANVAS_BLUR`): the field hears its first tap (the
  cross clears it, the caret goes where it was tapped), and `Controls` stays for a press dropped otherwise.
- Copying in the browser (`src/client/common/clipboard.gd`, every «Copy» button): the engine's
  `clipboard_set` (`navigator.clipboard.writeText` a frame after the tap) mostly failed in the MIUI Browser
  (2026-12-04). The page copies at once through a hidden text area and `execCommand("copy")`, else
  `writeText`, else at the next finger lifted / click / key inside that event's own handler; the button then
  says [copy_tap_again] and turns to [copied] when the text got there. A text area is not focused while the
  keyboard's hidden field has the focus (it would close the keyboard).
- The buttons of windows with input fields (the sign, chat, «Join», «Start the server», «Create a world») act
  on release, like all buttons: the keyboard under a finger does not close, and the button does not run away.
- Under the sign's window the world is not touched: a touch does not go to the world (`Hud.covers`), a drag
  ends, an action button held when the window opened does nothing (`controls.gd`).
- The canvas in the browser is fixed (`#canvas{position:fixed}` in `head_include`), and after the visible area
  changes (`visualViewport` resize: the keyboard, the browser's bars) the page sends `resize` after 0.1 and
  0.7 s and, if there is no keyboard, scrolls to the top: otherwise after the keyboard the game stayed shifted
  under the browser's bars. The key log (a test setting) shows the sizes too: `in` the window, `sy` the scroll,
  `vv` the visible area and its top, `cv` the canvas; `page` — the window in focus (`F`), the user's touch now
  (`A`) and was (`a`).
- **The device's screen stays on while the game's page is looked at** (the user, 2026-12-22: left alone for a minute,
  the phone locked), in the menus and the pause too, as in the app and on a PC. There the engine does it
  (`display/window/energy_saving/keep_screen_on`, on by default), in a browser its `screen_set_keep_on` is empty in
  Godot 4.5.1, so the page asks (`AWAKE` of `tools/web_patch.py`, in the page's head, from its loading on): the Screen
  Wake Lock, let go of by the browser with a hidden page and asked for again as the page is shown (an iPhone gives it
  only to a touch: while there is none, touches and keys ask too, every 5 s at most). With no such lock (a page not over
  https, an old browser) or none given, a silent film of one still picture plays behind the game, undrawn and as large
  as the page: a browser keeps the screen on for a film in sight, and Chromium leaves small silent ones out. What does
  it now is told by `window.cloeverden_awake` and in «Analytics» → «System» (`RunReport.screen_kept`): `lock`, `film`
  with why there is no lock, `nothing`. The smoke test plays the desktop with the lock (let go of and taken again with
  the tab) and the phone with the film. To see what the browser asks of the system, play it headed (headless asks
  nothing) beside a stand-in for the D-Bus service `org.freedesktop.ScreenSaver`, which hears its `Inhibit`.
- `assets/web/keyboard.html` is laid out beside the game (`/keyboard.html`): a page without the game opens the
  phone's keyboard in different ways (as the engine does: focus of the hidden field a frame later, the canvas
  takes focus on a touch; right in the touch handler; a frame later without the canvas's focus) and by the
  height of the visible area writes whether the keyboard rose; since 2026-12-05 also the game's way since
  v0.5.1137 (refocus as the finger lifts), `navigator.virtualKeyboard.show()`, and a visible 1×1 px input, and
  «Скопировать лог» copies every touch, focus change and resize with the user activation for a report. It is
  used to check what the phone's browser lets through before and after leaving it.
- A control removed while a finger is still on it (a button that rebuilds its page at a tap: the menu, a list)
  stays the engine's control of that touch (`Viewport` `gui.touch_focus`, Godot 4.5.1): the emulated click comes
  before the touch, so the touch's release and drags then ask the removed control `can_process()` and the log gets
  `Condition "!is_inside_tree()" is true … can_process` at each such tap. `touch_guard.gd` (from `Main._input`,
  before the GUI) keeps those events from the GUI (v0.5.1005's log).
- While a window's `visibility_changed` is told, `is_visible_in_tree()` of what stands in it still answers as before:
  what covers the screen then is asked of the window itself (`HudLayout._cover`: `w.is_visible_in_tree() and
  w.panel.visible`), never of its panel (the notices stayed aside after the bag was shut).
- The system's file dialog goes through `system_file_dialog.gd`, never `DisplayServer.file_dialog_show` with a
  lambda: Android's display server keeps the last callback till it is freed after the scripts, and a lambda there
  crashed the game on quitting (`pthread_mutex_lock` under `GodotLib_step`, v0.5.1005).

**Tests.** `tests/unit/ui/ui_test.gd` builds the kit, the gallery and the touch guard headless; `tests/browser_smoke.mjs` opens the build in Chrome as a PC,
as a phone (DPR 3, touches) and as a phone held upright by the link `?server=` («Character» is on
screen, the name typed, then «Join», a login to a nonexistent server returns the screen with the reason) and fails on SCRIPT
ERROR, SHADER ERROR, Parse Error and the errors `Invalid call/access/get/set`; the screenshots of
`tools/shot.gd` (`--phone` — the phone's layout).

**More.** `plan/design/ui.md` (mock-ups and decisions on the interface), screenshots `cloeverden-builds/ui/`.
