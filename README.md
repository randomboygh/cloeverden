# Cloeverden

![A log cabin at the edge of an autumn forest, a campfire before it](docs/media/key-art.png)

<p align="center">
  <b>A meditative survival sandbox in a world without an edge.</b><br>
  Live off the land, build a home and follow the seasons, alone or with friends.
</p>

<p align="center">
  <a href="https://randomboygh.github.io/cloeverden/"><img src="https://img.shields.io/badge/▶_Play_in_the_browser-2ea44f?style=for-the-badge" alt="Play in the browser"></a>
  <a href="https://github.com/randomboygh/cloeverden/releases/latest/download/cloeverden-android.apk"><img src="https://img.shields.io/badge/Android-APK-3ddc84?style=for-the-badge&logo=android&logoColor=white" alt="Android APK"></a>
  <a href="https://github.com/randomboygh/cloeverden/releases/latest"><img src="https://img.shields.io/badge/Windows_·_Linux-download-0078d4?style=for-the-badge" alt="Windows and Linux"></a>
</p>

<p align="center">
  <img src="docs/media/surf.gif" width="49%" alt="The surf on a sandy beach">
  <img src="docs/media/blossom.gif" width="49%" alt="A spring meadow under blossoming cherries">
  <img src="docs/media/snow.gif" width="49%" alt="Snow falling in a winter forest">
  <img src="docs/media/camp.gif" width="49%" alt="A campfire at night">
</p>

A Russian copy of this file: [README_RU.md](README_RU.md).

## Features

- 🌍 **A world without an edge.** Continents, mountains, caves, rivers, swamps, deserts, far islands and
  almost forty biomes in all; every new world is different.
- 🍂 **Living nature.** About 60 kinds of trees and plants that bloom, turn and shed with the seasons; day
  and night, fog, rain and snow, dry summer storms whose lightning sets the forest alight (the burnt land
  slowly grows back), and nights that are truly dark beyond your fire.
- 🦌 **Wildlife.** About 35 kinds of beasts, birds and fish, each with its own habits; hunt, set traps, fish
  by the hour and the season, catch butterflies with a net.
- 🌱 **A garden of your own.** Beds, seeds of every plant, weeds and a scarecrow, a greenhouse for the winter,
  flowers to cross for new colours, a beehive and a cellar for the harvest.
- 🔥 **Gentle survival.** Hunger, thirst, sleep, warmth and health, without a rush; clothes keep you warm,
  bags carry your things, and a herbal tea helps when you fall ill.
- 🪓 **Crafting and skills.** Chop, dig, gather and make things at workstations; thirteen skills grow as you use them.
- 🏡 **Building.** Walls, floors and whole rooms, doors, windows, stairs, furniture and a fireplace; a tent
  on the road, paved paths, paintings, rugs of your own pattern.
- 🎵 **Quiet pleasures.** Play the pipe, the gusli and the drum, fly a kite, skate on the ice, carve
  figurines, write a book, take pictures in the photo mode.
- 🤝 **Play together.** Host a server in one click and invite friends over the internet; teams, land of
  your own, and PvP if you want it.
- 🧩 **Make it yours.** Mods and an in-game content editor: change the game's things and share your own.

<p align="center">
  <img src="docs/media/fog-forest.png" width="32%" alt="An autumn forest in fog">
  <img src="docs/media/deer.png" width="32%" alt="Deer on a summer meadow">
  <img src="docs/media/manor-inside.png" width="32%" alt="Inside a furnished house at night">
</p>

## Play

- **Browser:** [randomboygh.github.io/cloeverden](https://randomboygh.github.io/cloeverden/), on a computer or a
  phone, nothing to install.
- **Android:** [the latest APK](https://github.com/randomboygh/cloeverden/releases/latest/download/cloeverden-android.apk);
  open it on the phone and allow installing from that source.
- **Windows, Linux:** `cloeverden-windows.zip` or `cloeverden-linux.tar.gz` from the
  [latest release](https://github.com/randomboygh/cloeverden/releases/latest).

The game updates often. What changed is under «What's new» in the main menu and in
[Releases](https://github.com/randomboygh/cloeverden/releases).

<details>
<summary><b>Controls</b></summary>

| Key | Action |
|---|---|
| WASD or arrows | walk |
| Space | jump |
| LMB / RMB | use the left / right hand |
| F | action |
| 1–8, V, C | hotbar slot, next tool, brush |
| I or Tab | bag |
| K | knowledge book |
| Q / E, R | look inside: slice the levels, reset |
| `[` `]`, `-` `=` | turn and tilt the camera |
| Enter, H, F3, Esc | chat on a server, hints, stats, menu |

The map is a tap on the minimap. On a phone: a joystick on the left, action and jump buttons on the right,
and a tap on the world acts with the active hand.

</details>

## Play together

In the game: «Multiplayer» → «Create a server». Friends on the same network join by the address shown in the
server window (`ws://192.168.…:7777`) through «Multiplayer» → «Join». A link with `?server=address` opens
that screen with the address filled in.

<details>
<summary><b>Friends over the internet, password, a server without a screen</b></summary>

- **Over the internet without setting up a router:** put
  [cloudflared](https://github.com/cloudflare/cloudflared/releases) next to the game (rename it to
  `cloudflared.exe` or `cloudflared`), turn on «Access from the internet» and send a friend the link from
  «Copy the link». The address is new at every start; the computer must not sleep.
- **Only people you know:** set a password or turn on `whitelist on`.
- **Cheats:** nobody has them on your server until you allow them in its settings, «Cheats»: to yourself, to the
  players you choose or to everyone. They get the «Testing» window (the flask button): time, weather, free building.
- **Real weather:** «Real weather outside» makes the world's weather the weather right now where the
  server's computer is.
- **From a terminal:** `run-server.bat` on Windows, `./run-server.sh` on Linux (both come with the game):
  the server starts again by itself if it crashes, and its log is kept in `logs/`. Add `--tunnel` for the
  internet, `--real-weather` for the weather. By hand: `Cloeverden.console.exe --headless -- --server`
  (Linux: `./Cloeverden.x86_64 --headless -- --server`).

</details>

## Where the game is going

Cloeverden is in active development, with a new version almost every day. Next in line:

- **A deeper world:** rare places, richer seasons and weather.
- **Further ahead:** companions who live and work beside you.

What has already arrived is in [Releases](https://github.com/randomboygh/cloeverden/releases).

## For developers

Godot 4.5.1 (GL Compatibility), pure GDScript, no plugins. The server is authoritative and is the same
program as the game: single player runs it in the same process.

**Start:** clone the repository, open `project.godot` in Godot 4.5.1 and press F5. A server from a terminal:
`godot --headless --path . -- --server` (`--seed -1` is the test world). All the checks at once:
`tests/run_all.sh` ([testing guide](docs/testing/TESTING_GUIDE.md)).

**Read next:**

- [CLAUDE.md](CLAUDE.md): rules, checks and pitfalls, the short version.
- [docs/INDEX.md](docs/INDEX.md): the way into the documentation of the code; [PROJECT_MAP.md](docs/PROJECT_MAP.md)
  (folders), [SYSTEMS.md](docs/SYSTEMS.md) (each system and its tests), [ARCHITECTURE.md](docs/ARCHITECTURE.md),
  [ROADMAP.md](docs/ROADMAP.md) (where the plans live).
- Mods: the game's content is YAML data in `content/<mod>/`, each mod with its own README;
  [content system](docs/systems/content.md), [translation](docs/TRANSLATION.md).

<details>
<summary><b>How a change gets into the game</b></summary>

- Every change is a PR into `main`; it merges when CI is green. Changes of structure and architecture are
  agreed first.
- Every PR description has at least one line for the player, in Russian, `Что нового [вид]: …`, and the same
  one in English, `What's new [kind]: …`, where the kind is `новое`, `улучшено`, `исправлено`,
  `оптимизировано` or `ядро`. CI shows them in «Testing».
- The version is `<stage>.<PR number>`. CI (`.github/workflows/build.yml`) runs the tests, builds the web, PC
  and Android versions, checks the web build in Chrome and publishes from `main` to GitHub Pages and to a
  release `v<stage>.<PR>` with the changes since the last one (`tools/release_notes.py`).
- **A test server without a computer:** «Actions» → «Playtest server» → «Run workflow» (minutes, world seed,
  bots; by default the test world and 3 bots), or in the game «Testing» → «Start the test server», then
  «Join the test server». In a couple of minutes the link for a phone appears in the step «Link for the
  phone: open this step»; the world is not saved.
- The plan and game design live in the `plan/` folder of the Claude project.

</details>

## Licence

Code under GPL-3.0, pictures, sounds and content data under CC BY-NC-SA 4.0 (the author may sell the game),
the font under OFL. Details, mods and contributions: [LICENSING.md](LICENSING.md); third-party components:
[THIRD_PARTY.md](THIRD_PARTY.md).
