# Screens: main menu and loading

Part of [Interface and settings](../ui.md). Files of the screens before the game.

**Files** (`src/client/ui/menu/`; the servers' screens in `ui/server/`, the character's in `ui/character/`; except where noted)
- Screens: `main_menu.gd` (parts by topic, decision 168: `menu_backdrop.gd` — the landscape, sky, sparrow and
  the burst of feathers ← `menu_loading.gd` — the loading screen ← `menu_pages.gd` — pages, buttons, screens
  over the menu, layout ← `main_menu.gd` — assembly, frame, keys; at the game's start it is in a scene of its own, while
  the rest of the game loads behind it ([ARCHITECTURE.md](../../ARCHITECTURE.md#the-menus-own-scene)); the first screen over a landscape in the
  colours of the time of day by the device's clock — a sun by day, a moon and stars by night; the world behind
  the menu is not built: `Main.begin_world` starts loading only when the player has chosen a world —
  «Continue» or a world of «World», kept or new; another world — a restart of the scene, which at once
  opens the loading screen. The loading screen in place of the menu: a map around the start with the seed,
  under it a tip (the height by the longest, the text centred; those of the knowledge book, `MenuLoading.tips`, in a
  shuffled order, a new one every 6 s, a long one a little longer), below a bar in two lines — what is being done,
  seconds and percent — and a cross to cancel: `Main.cancel_loading` restarts the scene with no world, the menu
  opens on the page it came from (`MainMenu.back_to`). Only the first cancel counts (`Main.cancelled`) and the
  scene restarts once (`Main.restarting`): taps queued behind a long loading frame come together (save_test `_cancel_twice`). The bar goes evenly: the parts of loading (the steps of
  `start_world`, the near chunks, the shader warm-up, the first frames) take the share they took by time last
  time (`StartTimes.part_shares`, `user://load_parts.cfg`); in the browser the shaders not built yet, by the page before the engine came or
  behind the menu (`WorldAhead`), are built beside the near chunks (`ShaderQueue`), and that part goes by whichever is behind. A loading that builds the shaders anew (the first on the
  device or after the shaders or the driver changed, `StartTimes.shaders_anew`; never in the browser, which keeps
  none built) has shares of its own, and while its shaders warm up a line stands in the tip's place (`_say_anew`): it takes
  longer, the picture may freeze for a second or two, the game has not hung. While shaders warm up, the world is not drawn, and
  the loading screen does not leave until the warm-up ends and the calm first frames pass
  (`MainMenu._settle`: under 50 ms, or even ones where the device is slower, 5 s at most). The logo stands at its own height of the screen (`TITLE_AT`), the menu under it; a page
  that does not fit (landscape, a large interface) stands beside the logo if the width allows, or the logo
  rises to the top and the buttons scroll in the panel (`MenuPages._fit`); a logo or a menu wider than the screen
  (a large interface on a phone held upright) is drawn smaller; a flock of birds flies at one speed
  on any screen (`FLOCK_SPEED`); a glint crosses the logo every 4 s (`menu_glint.gd`: a slanted band, narrow
  beyond the name's edges and 4–5 letters wide over its middle, never over half the name; a soft bloom round the
  lit letters; its own clock, so it never stops when the
  landscape fades). The logo is a picture, `assets/ui/logo.png` with its letters' mask and their light (`logo_letters.png`,
  `logo_glow.png`) and the places of its parts (`logo_places.gd`), all written by `tools/art/logo/make_logo.py`; it is
  drawn a UI pixel a pixel, twice as large where there is room (`MenuPages._fit`); the sparrow walks along its board.
  From 15 December to 15 January the far end of the board wears a New Year hat
  (`assets/ui/santa_hat.png`, drawn by `tools/art/player/santa_hat.py`). «Continue» on the first page, lit, goes
  on where the character who plays was last (`MenuPages._add_go_on`, `ServersFile.last`, written by `ServerList.set_last` as
  one is in a world or on a server): the last world or the last server, which the line under it names with the character, «Mark ·
  seed 20261018 · day 13» or «Mark · server “Dacha” · 3 of 8». The server is asked as the page shows (`last_server.gd`,
  `LastServer`, compiled only for a player who was on one last); while it is silent the button goes on in the last world and a note
  says which server does not answer; with neither a world nor a server there is no such button. A button that changes its place
  by itself takes no press for `STEADY_MS`. An Easter egg: 10 touches in a row on the sparrow on the logo — a burst of feathers, a flash,
  the «Testing» buttons (a flask icon in the game and a line of the menu's first page, there at once, with or without a world behind it: before one
  what is done to a world, `SettingsMenuBase._may_now`, is faded; `Settings.testing_unlocked`, static: it holds on
  a move to another world, to a server and on creating a server; before that they are not there, and it is not
  saved: after the game restarts they are gone again; the switches kept by «Save» of «Testing» are used
  only in this mode: loaded but not applied before it, applied at once when the egg turns it on,
  `Settings.set_testing`; a server that lets the player cheat shows the buttons without it, `Settings.testing_here`), the logo's shudder and a scatter of feathers that then,
  swaying and turning, sink down among the fluff (`MainMenu._explode`); each touch is a light vibration, the
  burst a strong one (by the setting «Vibration»); after 12 s the sparrow flies back. In this developer mode
  the build number is written small under the logo, at the right edge (`MainMenu.version_text`, from
  `build_info.json`; «dev» without it; the shot `ui-main-menu-dev`). The pages in one panel: «Continue» (only
  over a world — as the pause ([hud.md](hud.md)) or from the death screen: closes the menu, lit first), «Single player»
  (the window «World», below), «Multiplayer», «Editors», «What's new» (the list of the build's changes, `MainMenu._open_changes`; a red dot in its corner while a
  newer build is out whose changes were not looked at, `_update_dot`, `Updates.unseen`, shot `ui-main-menu-update`; a
  throbber there while one is still asked for, `Updates.busy`, shot `ui-main-menu-asks`),
  after a crash «Send a report» ([../logs.md](../logs.md)), «Settings», «Exit» → «Multiplayer» (Join,
  Create a server — PC only, on a phone a touch explains, «Character code»; on a server first «Back to the server»,
  «Disconnect»; while the server made in the game runs, «Single player», «Join» and «Disconnect» are closed: other
  bundles would load under the server; one apart from the game closes nothing, is named under «Multiplayer» with its players,
  puts «Join your own server» first there, and «Continue» says «on the server» when the chosen world is on it,
  [../network/apart.md](../network/apart.md)), «Editors» (every editor of the game, below); the buttons that open a page have
  the kit's arrow, `Kit.leads`, and each page has the arrow back in the left corner of its head; the pale word at a button's right end, what it waits for or where it works, goes under the
  name where the two have no room on a line; `main.restart()` reloads the scene; the world of a server one has
  joined loads at once), `join_screen.gd` («Join», two tabs `TabRow.tabs`: «Character» — the row of the server in the address field (a tap
  goes to it), `character_page.gd`, the name, under it «Character code» («Have a character already? Enter the code» on a device that has none), opened first while no name is kept, Enter in the name goes on to «Server»; «Server» — address, under it what that server tells of itself
  (`ServerAbout`), password, the servers of the home network and the recent ones from
  `src/client/net/server_list.gd` with their PvP and a newcomer's protection in each row (`ServerRow`; what is asked and
  when: [server-facts.md](../network/server-facts.md)), each group under a section strip with an icon (`Kit.section`); in
  two halves side by side where the window is double (`Kit.double_fits`: a phone on its side, a PC); made as «Create a server»: the pages
  in one scroll inset as the settings' rows (the bar only when they do not fit), the window as tall as its longest tab (`Kit.window_tall`
  at most), «Connect» flush under the scroll, so a phone on its side keeps it on the screen; with the keyboard up
  the panel goes to the top; the link `?server=` opens it with the address, a failed login — again with the
  reason), `host_screen.gd` («Create a server» on PC, four tabs `TabRow.tabs`: «Character» — the host's `character_page.gd`, in a world played before the
  character the host goes in as («Who goes on?» below); «World» — «New world…» (opens
  `world_setup.gd` over it, the window «New world» of `new_world.gd` alone, its button «Choose this world»; the world set up comes first in
  the list and the server makes it with its mods on start, over a save of its seed only after the setup's
  second tap) and «Load…» (a world another player gave or any other file, `load_file.gd` below) over the saved worlds, a button each
  (the test world always among them, the demo world only in the developer mode); «Settings» —
  everything else the server takes (`Config` and its `rules`): the port, players, how often to save, «Cheats» — whom
  the server lets use «Testing» (nobody, the host, chosen players, everyone; `_build_cheats`, [../network/testing.md](../network/testing.md)), the length
  of a day, «Real weather outside» (`Config.real_weather`), «Animals attack», «Tool wear», «Death» — what is lost: nothing, the bag or
  everything, with a line on what that means (`ServerWords.LOSSES`, `LOSSES_MEAN`; until a server was first set up the host's own
  setting), PvP, damage in
  combat, the newcomer's shield, the peaceful circle, the protection after a death, how long combat lasts, land (lands first, per level, reach, levels, how many posts a newcomer may set and how many skill levels give one
  more), «Abandoned» (when land without its owners weakens, the step and kind of its decay, how long a home stands, the decay of
  buildings), «Defaults» (two touches); what a setting does is said under its name where the name does not say it
  (`HostScreen.ABOUT`); it begins with the main ones, the rest open under the strip «More settings» (`MainOptions`, `_shows`, [maps-settings-debug.md](maps-settings-debug.md)); the values from `user://server.cfg`
  (`LocalHost.server_settings`), a file value not in the list is put into the list; «Server», the last tab — a name, a
  password, the message of the day (`motd_field.gd`, `MotdField`: a `Kit.text_box`, its letters counted, told when the box
  lets the keys go; while the server runs it stands in «Settings», under the name and the password, which change there too: `_build_called`), «Access from the internet» (С7, the cloudflared tunnel; where the program is not here, `tunnel_ask.gd` asks at the start whether to download it), «Apart from the game» (a computer's only) and «Start the server» (on this tab only) →
  `ServerLink.host_server`, or `host_apart`; the window stands as tall as its longest tab on every tab (a tab no longer changes its height); while it runs — the port and players, the home network's addresses, the tabs
  «Server», «Settings», «Access» and «Fights»; «Server»: the line «Load 12% · ping up to 187 ms» (`load_row.gd`, `LoadRow`: a square
  green, amber from a load of 60 % or under 25 ticks a second, red from 90 % or under 15), which opens the page «Server load»
  (`load_page.gd`, `LoadPage`, of the parts of `load_sheet.gd`, as the game's own statistics are) in place of the tabs and of the buttons, the arrow «Back» in the head, the window as large as it was: the last 5 minutes
  second by second with a red dot over a tick longer than 50 ms, what the time goes on, the long ticks with what took them, each
  player's ping, traffic and cost, the traffic, the memory and the world held, the saves ([server.md](../network/server.md), «the
  load»); under it the line «World backups · last yesterday», which opens the page «World backups» the same way (`backups_page.gd`,
  `BackupsPage`): how often they are made, «Make a backup now» and the copies with the day of the world and the size, each
  with «Go back» (two touches; [server.md](../network/server.md), «the copies of the world»); «Copy the address» and, where the device has
  sharing of its own (`Share`: the Android app), «Share the address», «From the internet:» (the tunnel's address, or how
  it stands: downloaded so far, on its way, tried again in so many seconds, «Download cloudflared» where there is none), «Share the link»
  (`share_page.gd`, `SharePage`: an invitation to copy, and to send by that sharing where there is one) and «Copy the link», players with their ping, «Kick» and «Ban» (two touches), the log (12 lines) and the
  command field; «Settings»: the same rows as before it starts, each change made at once and alone (`_live`), the rules as they work now, what «Testing» has switched too (`_take_rules`, `ServerLink.host_rules`)
  (`ServerMain.apply_settings`, the port faded until a restart; «Cheats» by the command `cheats`, with a switch for each player while
  it is «chosen players»), the sections parted by `Kit.section`; «Access»: «Whitelist only», the list with «Remove» and the field «Add», the banned with
  «Unban» and the field «Ban» (the same commands `whitelist`, `ban`, `unban`, `Server.access`), and «Owner»: who it is and
  those here who are not, each with «Make the owner» (two touches, the command `owner`); «Fights» (`fights_page.gd`,
  `FightsPage`; the user's pick 2026-12-23): a table of the players, those in the world first — killed, died, the share of
  blows that met, a sign by the name where some number is out of the ordinary ([ANTI_CHEAT.md](../../security/ANTI_CHEAT.md)) — a
  row tapped opens all their numbers in words and leaves only their deaths under the table; then who killed whom, by days,
  the newest first: the weapon's picture between the two names, the time, which in a row in the accent colour, with what, on
  whose land and where (X, Y); «Show more» adds rows; from the server's journal
  ([respawn-pvp.md](../territory/respawn-pvp.md)), looked at again with the rest of the window; under all
  «Play», «Stop the server» (two touches); the same window is the «Server» item of the menu over the stopped game, and that of a server
  apart from the game, whose first line says so and for how long it runs, and whether the world waits; one of another version of the
  game has «Start it again» for «Play»;
  taller than the screen — it scrolls, the bar does not cover the rows, `UiStyle.bar_room`; the rows inset as the settings', `UiStyle.inset_room`), `death_screen.gd`, and the windows of who plays and where (decision 454):
- «World» (`world_list.gd`, `WorldList`): what «Single player» opens, once the device has a character. Over the tabs a strip says
  who plays, with «Change» (`CharacterRow.strip`; it opens «Character» over the window, `_cover`).
  - «Mine»: the saved worlds, the starred first, then the one saved last first, each in two lines: the seed with when it was saved
    (`Ago`: «40 min ago», «last week»), and what the character who plays is there, its day and skills, or that it has not been
    there. A tap picks a world (lit), «Play», Enter or a second tap on it plays it. Over the list (beside it on a wide screen):
    the figure as it is in that world, a `LandMap` 8 cells a pixel round where it stood, the dot the character (never there:
    round the world's start), the line of the world with its day and the biome its host chose to start in, else the kind of
    world (`start_or_kind`), and what the character has there (`world_life.gd`, `WorldLife`; the user's ask of 2027-01-01: one
    should not enter an old world as another character and think the things lost): days, land, bed, pets, the best skills, the
    bag a cell a thing. In a world it has not been in, that it begins there from nothing, and a card of each character of the
    device that lives there, with «Choose»; «Play» then says «Begin here from scratch», and a second tap on the row does not
    do it. The records are read a world a frame, the whole of the world picked by a worker thread.
  - A star at a row's start puts the world first (`Settings.favorite_worlds`, folders' names) and greys its trash until taken off;
    the square trash button: the first touch paints it red, the second deletes; for the test world and the demo world (the first row
    and the last, `WorldList.test_worlds` and `demo_worlds`, both in the developer mode only, saved or not) it resets. Under the
    list «To a file…», «Backups (3)…» and «Load…», below; a world given away says so in the place of when it was saved. Recent
    servers of «Join» have the same star and trash, `ServerList.forget`.
  - «New» (`new_world.gd`, `NewWorld`; opens first while no world is saved): how the character begins there, «From scratch» or «With
    skills…» of one of their worlds (`skills_from.gd`, `SkillsFrom`: a card a world, what goes along and what stays;
    [../network/identity.md](../network/identity.md)); the seed, the kind of world, the generator settings with a map round the middle of the world (`land_map.gd`, `LandMap`, the same map as on «Mine»; four arrows at the frame's sides move it 2/3 of its size: the part still in sight is shifted, only the new strip is laid out, a few rows a frame, `LandMap.move`; another seed takes it back to the middle, and once the start is found out of sight the map goes to it), the start a dot on it (clamped to the edge when out of sight) (not always round the start: the start moves with the biomes chosen, the land does not; laid out with the biomes of the bundles chosen there: `Biomes.refresh(only)`, the tables swapped in round each frame's rows by `Biomes.tables`/`use`, so the world behind keeps its own), under the map a line of what lies near the start (`start_line.gd`, `StartLine`: pictures and metres on foot to water, clay, woods and food by `StartLook`, then what makes the biome chosen hard: cold, heat, beasts that hunt people; a held finger or the pointer tells each in words; room for two lines always, so the window does not jump), the row «Start» (the biome to start in, the meadow by default) that opens the page «Start» (`start_page.gd`, `StartPage`: the biomes that have `start` and that the player has been in, `KnownBiomes`, the usual start always, their pictures three across under a strip for each kind of start, a paw where beasts hunt people, under them a note of how many of all are explored, or that the maps of earlier worlds are being looked through, `MapBiomes`; where there is more than one, «Random biome» over them, which passes over biomes without a place for a start in this world; a tap picks one, looks for the start and takes the map to it; a red note under the rows says when the biome has no such place and the game would start on a meadow; the choice is the setting `world_start`, dropped while the biome's mod is off or the player has not been there, `KnownBiomes.start`; [world-generation.md](../world-generation.md) «The start of a world»), the rows inset as the settings' (`UiStyle.inset`), the page «Mods» and a page per mod, its first row the mod as a whole switching all its bundles, `_whole_mod_row` (a switch keeps its place in the list: the page is made anew at the same scroll): under a dropped bundle the
  whole chain of the reason, `Mods.why`; when a world of the seed and settings is saved, a red note says
  «Create a world» makes it anew with the mods chosen now on a second tap, `_check_saved`,
  `SaveGame.replace_world` deletes the save).
  - Upright the window may be taller than the common height (`Kit.window_tall`), as the approved picture has it: what the character
    has in the world would leave the list two rows. «New» stands as tall as «Mine» did.
- «Character» (`characters_window.gd`, `CharactersWindow`): who plays. By itself it opens before «World» on a device that has no
  character (`MenuPages._has_character`, `OwnCharacters.any`), then with «New» alone, and goes on to where one was going. «Mine»:
  the character picked drawn big with what is known of it over all the worlds kept here (`own_characters.gd`, `OwnCharacters`, a
  world a frame: how many worlds and servers, time in the game, when last, where its skills are best), «Change…»
  (`edit_character.gd`, `EditCharacter`: a draft of the name and the looks), «Save…», every character of the device in a row
  with its trash (two taps; the one who plays stays), «Load…» and «Choose». «New»: the name, the looks and «Create».
  The one picked or made plays from then on, everywhere ([../network/identity.md](../network/identity.md)).
- «Save the character» (`save_character.gd`, `SaveCharacter`): its code behind dots, hidden again as the game is left for another app, with
  «Show», «Copy» and «Change the code» (two taps, the one who plays alone); or a file with its name, looks and code
  (`character_file.gd`, `CharacterFile`). «Load a character» (`load_character.gd`, `LoadCharacter`): by the code, the line over the field
  telling as it is typed how many symbols are left or that one is wrong, or by a file of any kind. The one who played here till
  then stays among the characters.
- Shots `ui-main-menu-go-on`, `ui-main-menu-worlds`, `ui-main-menu-worlds-first`, `ui-setup`, `ui-characters`; save_test `_newcomer`,
  `_characters_swept`, `own_characters_test.gd`.

`character_page.gd` («Character», stage 3 of plan/mvp.md: a character belongs
  to its world): `figure_stage.gd` (`FigureStage`, the same on the inventory's «Character»: the figure's frame,
  its size, 7 pixels a pixel upright and 5 on a wide screen, `set_wide`, and the arrows that turn it in the
  frame's bottom corners) holding `figure_preview.gd` (the player's sheet, `Figure`, only its standing frames
  (`Figure.only`, `idle`'s columns: a thing put in a hand builds them anew, 2 ms on a PC against 94 for the whole
  sheet), built a part of a row a frame (`build_for`), the last `KEPT` sheets kept by look and what is held and shown
  again at once; each picture shown goes into a texture of its own ring (`RING`, `_show_image`) that the screen has
  not drawn for `IDLE_FRAMES` frames, never into the one shown nor a texture made anew (a PC's GL driver held the
  frame for both: ~40 ms of «engine» a change of the hands, 2026-12-13; ~70 ms of «rest: input» in the tap's own
  handler, waiting for the frames queued that drew it, 2026-12-16), drawn big,
  breathing, in the colours of the looks by `figure_preview.gdshader`, on a round stand that swings round with it
  (a lit mark at its front; one picture, made anew only when a mark moves) with its short shadow to the
  north-west (`FigurePreview._shadow`: the standing
  frame's pixels slanted, in the stand's pixels, only on its top), holding what `hold` gives (the hands of
  `Player.held`; the tab «Character» of the inventory window) in a lighter frame drawn like a window's
  (`UiStyle.stage`: the dark outline, then the lighter band, alike on every side, the figure within it); a drag,
  a tap on a side or an arrow turns it through eight directions, the keys left and right too for a character met again)
  beside or over its rows: the name (`ServerList.player_name`, kept as typed), the button «Random» beside it, then the looks
  (`Looks`; kept on the device, `ServerList.player_looks`) by `LooksBoard` (`looks_board.gd`, the owner's ask of 2026-12-27; a
  mirror's window has it too, with `Looks.MIRROR`): a row of tabs with pictures, one a field, and every option as a picture of the character as picked so far with that option on, close up for the face
  (`SHOWN`), made one a frame (`Figure.standing`); a tap takes it at once. The pictures scroll in a list of their own that takes
  what room the page leaves; the one picked is lit, its name on a strip at its top; the figure
  keeps its size on any screen, and its arrows turn it on and on while held (`FigureStage`); where the whole page has to scroll the pictures stand in it whole (`see_all`). Left and right pick the
  option, up and down the tab (`CharacterPage.key`). A player with no name yet gets one that suits the look (`MadeName`:
  `[names_…]` of the language, chosen by `player.yaml` `names`), another with each look at random; a tap on it empties the field
  for one's own (`TextField.OFFERED`), it comes back when nothing is typed, and a name typed or wiped is left alone. A new character takes them, one met again keeps its own. Shots `ui-setup-character`,
  `ui-setup-looks`, and the looks in the world `people-looks`.
- «Update the world» (`update_world.gd`, `UpdateWorld`; [../saving.md](../saving.md) «An old world updated»): the button stands under the list
  only while the world picked is an old one; the window says what becomes new and what stays, with «Keep the old world in the list».
- «Give the world away» (`hand_world.gd`, `HandWorld`; decision 245, queue 2ю item 6; the file —
  [../saving.md](../saving.md) «A world given to another player»): the world picked in «World», «To a file…» → «For a friend»
  (`world_to_file.gd`, `WorldToFile`; «For yourself» there packs it with one's own character and map, [../saving.md](../saving.md)). Two
  halves, side by side where the window is double (`Kit.double_fits`): who plays there, a card each (`world_people.gd`,
  `WorldPeople`), and what goes into the file and what does not, line by line; «Save the file» packs it a few files a frame, the
  button says how far, then the system's save dialog, the browser's download or the phone's Downloads. After it: where the file
  is and what to do next in three steps, on a phone «Send…» with the system's own sharing (`Share.stored`). A world with two
  characters of the player's asks first which one goes along (`ContinueAs`).
- «World from a file» (`take_world.gd`, `TakeWorld`; opened by `load_file.gd`, `LoadFile`, from «World» and
  «Create a server» → «World»): the world a file holds before anything is written: its seed, kind and day, who plays there with
  the player's own character first, the mods that come with it and those it lacks here; «Take the world». Where the same world or
  another of its seed and settings stands here already the two stand beside each other, day, when saved and how many characters,
  and the button takes two taps; the one that gives its place is copied first (`WorldCopies`).
- «Load…» (`load_file.gd`, `LoadFile`; decision 454): every button that loads a file takes any of the game's, by what the zip
  says it is: one world (the window above), all the saves of a device (`take_saves.gd`, `TakeSaves`, asks first, as the
  settings are replaced too; «Import from a file» of the settings asks by its second tap), or mods. Anything else is said on the
  window that asked, which gives `tell`, `_cover`, `_uncover` and `start_again`.
- «World backups» (`copies_window.gd`, `CopiesWindow`; decision 454) of the world picked in «World»: the copies kept of it,
  a row each with its day, how long ago and why it was made, and «Go back», which takes two taps
  ([../saving.md](../saving.md) «Copies of one's own worlds»).
- «Who goes on?» (`continue_as.gd`, `ContinueAs`; the user's pick 2026-12-22, decision 245): asked once of a world that holds
  two characters of the player's, one played alone and one of its server ([../network/identity.md](../network/identity.md)
  «The world's own character»), before the world is loaded (`MenuPages.play` → `ContinueAs.ask`; `SaveGame.two_characters`
  says when) or its server is made (`HostScreen._start`, over the hidden window). A card for each, side by side: the figure in its
  looks and clothes, turned as everywhere, its button and what tells the two apart: skills, days lived, the bag, when it was
  played (words with no room beside their caption go on under it, `SavedCharacter.rows`). The one played last is lit; a tap
  lights one, a second tap, Enter or «Continue» goes on as it: `OwnPlayer.choose`, then the scene starts again and the world
  opens with its record. The cross changes nothing. Upright a card's figure stands over its words, on a wide screen beside them.
  A world asked for in the menu's own scene asks once the rest of the game is loaded. A folder that came from another device
  may hold somebody else's character: the note says so.
- «Character code» (`code_window.gd`, `CodeWindow`; decision 245, [../network/identity.md](../network/identity.md)): from
  «Multiplayer», from «Character» of «Join» and from the card that reminds of it. Two halves, one over the other upright, side
  by side where the window is double. «Your code»: dots until «Show», hidden again each time the window opens and as the
  game is left for another app; «Copy» without showing it (`Clipboard`: on a phone's browser the next tap copies); «Change
  the code» in two taps, the first tells what comes of it; the servers that have not met the player by it yet
  (`PlayerCode.not_met`). «A code of another device»: the line over the field says how many symbols are left, which one is no
  symbol of a code, that the check is wrong, or that the code is this device's or one given up; «Play this character» goes on
  as it, and the characters set aside stand below with «Bring back». Neither can be done while the player is on a server.
  Save_test `_character_code`, shots of it are in the library only: the tools' settings have no code to show.
- «These worlds are already here» (`file_worlds.gd`, `FileWorlds`): a file of saves has worlds that are on this device too, saved there
  later: each as it is here and in the file, the day and when saved (three at most, then how many more), and «Keep the worlds here» or «Take
  the worlds from the file»; the cross takes nothing ([../saving.md](../saving.md)).
- «Two characters» (`file_character.gd`, `FileCharacter`): a file of saves brought another character than the one who plays
  here on servers ([../saving.md](../saving.md)): asked before the game starts again, with no way round it.
- What a window shows of a character without its world is `saved_character.gd` (`SavedCharacter`: the figure dressed by the
  record, the rows): «Who goes on?», «World» and «Character» of «Create a server», which shows the character the chosen
  world keeps for the host and what it has in place of the looks (`CharacterPage.show_saved`), or that the game will ask. The
  name stays a field: it is how the others see the player. Shots `ui-continue-as`, `ui-main-menu-host-own`,
  `ui-main-menu-host-two`; save_test `_who_goes_on`.
- «Editors» (`MenuPages.EDITORS`, the user's ask 2026-12-22; before that one button «Editor» here and in the pause menu): a
  button for each editor that needs no world, each a full window over the menu (`src/client/ui/editor/`, compiled when first
  opened, a signal `closed`, `MenuPages.open_editor`), the page back when it closes. The menu opens over a running world
  too, so an author's mod still goes to the server from there. At the game's start the page turns in the menu's own scene
  (`ON_ITS_OWN`), and an editor asked for before the rest of the scripts are loaded opens as soon as they are, with no world
  made (`go_over`; save_test `_editors_alone`). A new editor adds its line to the list. What is built or written on the
  spot, blueprints and signs, stays in the world.
  - «Game and mods» — `content_editor.gd` ([../content/loader.md](../content/loader.md)); «Models» — `model_desk.gd`
    (`ModelDesk`): the same with one list, the things that have a model, a tap opens it in the voxel editor.
  - «Music» — `music_desk.gd` (`MusicDesk`): the music window `whole` (no «Play», nothing to fold into) over the melodies of
    the device, heard by voices of its own that come from no place (`Instruments`, `flat`).
  - «Paintings, rugs, banners» and «Books» — `works_window.gd` (`WorksWindow`): the blank canvases and the works made, in
    tiles that fill their rows (`_fit_tiles`; the blank ones at one scale, `save_test` `_works_tiles`); a second tap on one opens it in `paint_desk.gd` (`PaintDesk`, the painter with every dye at hand,
    `PaintWindow.free_dyes`; the line under the palette tells how many dyes the picture takes in a world) or
    `book_desk.gd` (`BookDesk`, the book's window without «Place» and «Date»). The menu has the mods of the world opened
    last: with that of the books off, the list of books is a line that says so.
  - «Character» — `looks_window.gd` (`LooksWindow`): `character_page.gd` on its own.
  - The works lie on the device, apart from every world: `works.gd` (`Works`, `user://works.json`, a list a kind; until one
    of a kind is kept, what the mods come with; at most `MOST`). In a world the painter, a book of one's own and the
    music window have the button «My works on this device»: the same window `taking` over them, only with what fits
    (pictures of as many points), gives a work to the grid, the book or the melodies, or keeps the one open there. The
    server is asked as for one painted by hand: a dye that is not in the bag is told and the canvas stays as it was. Shots `editors*`, `editor-*`, `works-*`
    (shot keys `desk`, `editor`, `works`); tests `editor_test.gd` `_test_works`, `_test_no_books`, save_test `_editors_page`,
    `_works_in_the_world`.
