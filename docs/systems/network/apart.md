# A server apart from the game, and who holds a world

Part of [Protocol and server](../network.md). Status: ACTIVE (decision 245, queue 2ю item 5). No Russian copy yet
(the weekly thread makes it).

**What the player sees.** On a computer the window «Create a server» has the switch «Apart from the game»: the server is
then a process of its own without a window, and the game may be closed while friends play on. The next game finds it: the
menu says so, its window opens from there as that of a server made in the game does, and «Continue» goes into the world
through it. A world somebody plays on this computer is not opened a second time, deleted or replaced.

**How.** Only one process writes a world. Whoever plays it holds it: a mark in the world's folder names a door of that
process, a port of this machine alone, and whoever wants the world asks there first. The game talks to its server apart
through the same door, so there is no second channel and nothing new in the protocol.

A phone and a browser have none of it (`OS.has_feature("pc")`): their games do not see each other's files, and the system
closes a process without a window. There `ApartServer.one` and `WorldHold.door` are null, and the mark is only a mark.

## Who holds a world

| Part | What |
|---|---|
| `src/shared/world/run_mark.gd` | the mark `running.json` in the world's folder: `started`, `build`, `pid`, and of a door `who`, `port`, `word`; for this account alone (mode 0600). It goes when the run ends as it should; one that is left means a crash, which a server says in its log |
| `src/shared/world/door.gd` | the door: a `TCPServer` on `127.0.0.1` at a port the system picks. A guest says the word (32 letters from `Crypto`) first and is put out when it is another; then dictionaries go both ways, `var_to_bytes` without objects, at most 1 MB an ask and 4 MB an answer; 8 guests at once, 5 s to say the word |
| `src/shared/world/knock.gd` | asks at the door a mark names: `poll` every frame, or `wait` while all else stands |
| `src/shared/world/world_hold.gd` | the mark and the door together, a node under the tree's root: made as the world is opened, freed (`release`) once the last of it is written |

What a knock finds:

| The mark and the door | The world is |
|---|---|
| no mark, or one that names no door (a phone's, one of a game of before this) | free |
| nobody listens there, the line is closed, or the answer makes no sense (a crash; the port may be another program's by now) | free |
| the door answers | taken, by whom the answer says: `server`, `hosted` (made in the game), `game` |
| let in and no answer for 3 s, the mark younger than a minute | taken: busy, a server making its world. A server writes its mark again every 20 s for this |
| the same, the mark older | free |

Who asks:

- a server before it reads its world (`ServerMain._hold_world`). Taken: the note says so (below) and it ends with code 2,
  after which the start scripts do not start it again;
- single player before the world is laid out (`Main._take_world`). It holds the world from its start on, not in the menu,
  so a server can be made of the world chosen there. The scene reads the files before that: when they are newer by then
  (`SaveGame.take`), somebody played the world meanwhile, and the scene starts again to read it anew;
- whatever deletes or replaces a world's folder: the list of worlds, «New world», the import of saves, a world taken from a
  file, the test world made anew; and what makes a file of one to give away ([../saving.md](../saving.md))
  (`SaveGame.taken`, `WorldHold.taken`).

A door of the same process is known by its word without a line to it (`Door.here`), so the game does not wait for itself.

## The server apart

`LocalHost.launch(values, own_keys)` writes the settings into the server's file (`user://server.cfg`) and starts the
game's own executable: `--headless --log-file user://logs/server.log -- --server --no-console`. No setting is on the
command line, where every program of the machine could read the password. On Linux it goes through
`/bin/sh -c 'exec "$0" "$@" </dev/null >/dev/null 2>&1'`: a write into the game's output would end the server once
whoever read that is gone (a launcher, a pipe). `exec` keeps the number of the process, which the program `setsid` would
lose; the engine itself gives a process it starts a session of its own, so a closed terminal does not end it. Here it
listens ~4 s after the start and takes 350 MB of memory and 1 % of a core with nobody in.

`src/shared/world/server_note.gd` is the note `user://server_run.json` beside the settings file: which world the server
plays, or why it did not start. A server started by the release's scripts leaves it as well, so the game finds that one
too. One started with a settings file outside the game's folder leaves none and is found at the door of its world.
A note whose server is no more (killed, crashed) the game takes away. Asked for a server again while one is on its way
(the window left and opened anew), the game waits for that one (`starting`): a second process would find the world taken,
and its note would take the place of the first one's.

`src/client/net/apart_server.gd` is that server as the game sees it, one a run of the game (`ApartServer.one`, under the
tree's root, over the scenes; the menu's own scene has it too):

- it looks for the note every 2 s and knocks at the world it names; `up()` once the server told how it stands (`told`);
- it asks every 2 s in short (the name, the players, how long it runs, whether the world waits), every 0.5 s all of it
  while its window is open (`watched`), and all of it while the game is on it (`joined`), as the settings and the chat
  tell of it;
- it has the fields `HostScreen` reads of a server made in the game (`config`, `server`, `session`, `tunnel`,
  `log_lines`, `store`), so there is one window for both. `ServerLink.made_here()` is whichever of the two runs, `mine()`
  the one the game is on as its host; `hosted` is only the one in the game.

`src/server/host_door.gd` answers on the server's side:

| Ask | What it does |
|---|---|
| `look` (`all`, `stamp`) | how the server stands, with `all` its load too (`ServerLoad.told`); the journal of the fights only when its stamp is another |
| `run` (`line`) | a command of the host's, as in the terminal, written into the log with its answer |
| `set` (`values`) | other settings while it runs (`ServerMain.apply_settings`) |
| `keys` (`keys`) | by which keys the player of this computer goes: whose the world's own character is (below); they go into `owner` of the settings |
| `host` (`id`) | who of the players is the host: the server's owner, unless that role was handed over (`Server.make_host`, the command `owner`) |
| `own` (`parts`) | the hands and the bars of the host's own character, which the game alone knows ([identity.md](identity.md)) |

Whoever has the word is the host: it stands in a file only this account of the computer can read, as the saves do. The
door cannot be reached from the network, and nothing it does can be asked for through the game's protocol.

**The world's own character.** `owner` in the settings file holds the whole of `ServerLink.own_keys()`: the server settles
whose the world is before it starts (`OwnPlayer.settle`), with no game to ask. The keys can change while it runs («Character
code»: a new code, or the one of a character from another device), so the game tells them again before every hello and
waits for the answer (`ApartServer.knows`). The world's own character then goes to the player as it would in single
player (`Server.owned_by`): when it was theirs by the keys of before (`owner`), or nobody's yet (a world played alone by
one who had no key, opened by the start scripts). It stays where it is when it is of another player (a folder copied
here, its server started from a terminal), when somebody plays it at that moment, and when the player has a character of
their own in this world: they go on as that one. By any of these keys they come in past the server's lists (`own.keys`,
`Server._refusal`): those may have come with a world given to them.

**A game left while a server made in it runs** (`leave_server.gd`, from «Quit» or the window's cross;
`SceneTree.auto_accept_quit` is off while it runs): «Leave it and quit» has one apart take the world over at the same port
(`ServerLink.hand_over`). The one in the game saves, lets the world go and closes the connections with
`Protocol.CLOSE_RENEW`, whereupon the friends' games come in again by themselves. The tunnel's link is a new one then.

**A server of another version.** The game was updated while its server ran, and that server lets nobody of the new version
in (`Protocol.code_version`). `ApartServer.same()` is false then: the menu leads to the server's window instead of into
it, and «Start it again» there stops it and starts one of this version with the same settings and world
(`ServerLink.renew_apart`); not when the server is the newer one, whose world an older game may not read.

**Nobody in the world.** The world waits, of every server (the user's pick, 2026-12-25; `Config.wait_empty`, on by default):
from when the last character left it till somebody comes the session stands still (`Runner.waiting`), no time passes, nothing
grows or spoils, no work goes on. With «World waits for players» off the world lives on. The window has the switch on a
computer alone: a phone's server runs in its host's game and is alone only while the host is in the menu.

## What it does not guard against

- One folder on two computers (a network drive, a synced one): a door is seen on its own computer alone.
- The machine switched off, the process killed: what was not saved yet is lost, as with any server (`autosave`, 10 s).
- A program of the same account: it can read the mark, as it can the saves.

## Tests

`tests/unit/hands/door_test.gd`: the word, strangers, a door that is silent, marks of every kind, what the server answers and
what it refuses. `tests/server_test.gd`, with a real process: `_apart` (started, joined, its window, found again, left,
joined through «Continue», by a new code and by another character's, stopped), `_handed_over` (the game closed while its server runs; a server of another version),
`_apart_falls` (the port taken, the process killed; it goes beside other parts, as it mostly waits). `tests/save_test.gd` `_held_world`: a world held is not opened,
deleted or replaced, and is read anew when it was played meanwhile. `tests/unit/net/security_test.gd` `_test_owned_by`: to whom
the world's own character goes. A test points `ServerNote.path` away from the
player's note.
