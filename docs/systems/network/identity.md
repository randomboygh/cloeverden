# Who a player is to a server

Part of [Protocol and server](../network.md). Status: ACTIVE (decision 245, queue 2ю items 1, 2 and 4). No Russian copy
yet (the weekly thread makes it).

**What the player sees.** They come in to their own character on a server whatever its address is (a tunnel's is a new
one at every start) and in a copy of the world a friend opened on another computer. With the code of the character
(«Multiplayer → Character code», sixteen symbols, hidden until shown) they go on as it on another device, and get it back
when a phone is lost. A server that only calls itself their friend's world gets nothing it could play for them with. To a
server of their own world they come as the character they play it with alone, and go home with all that it earned there.

**How.** A character is a code, and a code is a key pair (on the curve P-256), worked out the same on every device. The
public half is said to every server and names the character there; the private half and the code never leave the player's
devices. The device has a key pair of its own too (RSA, 2048 bits), made once before the first server is joined, whoever
plays on it: it seals the connections and names the maps kept there. So nothing is kept by address, no world has to prove
which one it is, and no server keeps anything a code could be made of.

| What | Where | Secret |
|---|---|---|
| The code | the device: `user://player.code` (`PlayerCode`) | yes: whoever knows it is the character everywhere |
| The device's key pair | the device: `user://player.key` (`PlayerKey`) | yes: the device's first code is worked out of it |
| Who the player is, `Account.key` | the server: `h:` + SHA-256 of the code's public half (`CharacterCode.name_of`), in `access.json`; its first 32 digits name the record `players/<…>.json`; the one whose world it is has `players/local.json`, which says the hash (`key`) | no |
| The codes given up for others | the server: `retired` in `access.json`, 32 digits of the hash each, the last 1000 | no |
| What the player's map of a server's world is kept under, on their device | told by the server at each join: a hash of the world's number and of the device's public half (`WorldStore.map_name`, [../saving.md](../saving.md)) | no; it opens nothing, and says nothing of the number |
| The keys servers gave before protocol 16 | the device: `user://servers.cfg`, section `keys`, by address; the server keeps their hashes in the same places | yes, until the character has gone over |

## The code of a character

`src/shared/net/character_code.gd` (`CharacterCode`) is what a code is, `src/client/net/player_code.gd` (`PlayerCode`)
the one of this device, `src/client/ui/character/save_character.gd`, `load_character.gd` and, till «Multiplayer» has its new windows, `code_window.gd` the
windows ([../ui/screens.md](../ui/screens.md)).

- **How it is written.** Fifteen random symbols and their check, shown in fours: `C70H-9F4K-XWR2-M5T5`. The symbols are
  digits and capitals that are not mistaken for one another; letters that look like one of them, Russian ones too, are read
  as it, spaces, dashes and the case do not matter (`read`). The check tells any one symbol wrong and any two swapped.
- **What it is worth.** Fifteen symbols are 68 bits. Whoever knows a public half (every server the player was on) can try
  codes against it, so a code becomes a key only through 1 MiB of hashing (`STRETCH`): about 80 bits of work, for one
  character.
- **The device's first code** is worked out of its key pair (`of_device`: the signature of a fixed text), so the servers
  that knew the player by the device alone, before protocol 32, meet the same player, and a file of saves of those days
  brings the same code wherever it is taken in.
- **None of this may ever change**: players hold codes on paper. `character_code_test` keeps a code and a key pair with
  what each must give.
- **«Change the code»** (`PlayerCode.change`): a new random one. The old code signs that the new one follows it (`moves`,
  the last 16), which is all a server needs to let the character go on by the new one; from then on the old one is refused
  there. A server where the player has not been since still takes the old one: the window names such servers
  (`PlayerCode.not_met`, `ServerList.set_met`).
- **A code of another device** (`PlayerCode.take`): the player is that character from the next join on; the one of this
  device is set aside in the same file with the device's key pair of that day (`aside`, the last 16) and can be brought
  back (`go_back`). Single player's worlds stay as they are: a code carries no world.
- **Several characters on a device** (decision 454). One plays, up to 16 wait in `aside` with the name, the looks and the key pair they
  had; each has a life of its own in every world and on every server. `PlayerCode.add` makes a new one with a random code (`made`: the
  code is known nowhere else, so it is never dropped for want of room, and a server is not asked whether it knows it), `go_back` returns
  to one with its name and looks, `remove` forgets one. `others` names the keys of all but the one who plays, those removed too (`gone`):
  by them a world tells whose its own character is (below). One who has a name but no code yet (single player in a browser, which makes
  no key pair till a server is joined) is a character all the same (`somebody`) and gets a code as it is set aside. `given` and
  `take_given` take one to another device in a file (`CharacterFile`). The keys of a file of saves are never believed, they are worked out anew.
  Which server has met which of them is in `servers.cfg` (`met`, `ServerList.met_by`).
- **The file of saves** (`SavesFile`, [../saving.md](../saving.md)) carries the code with the pair. What its character is to
  the device (`PlayerCode.meets`): the first one there, then it goes on; the same one, or one whose code was changed here since:
  nothing changes; the same one by a newer code, which counts only when the code of here signed it: the code comes; another
  one: the player is asked who goes on (`FileCharacter`), the other one is set aside with its pair (`bring`).
- **Who is told of it.** A player who has been an hour in the worlds of others and has not opened the window is reminded once
  (`CodeReminder`; the hour and that they know are kept in `servers.cfg`).
- **The code is said nowhere**: not in the journal, not in a report, not to a server, not in the list of servers;
  `character_code_test` and `security_test` look for it there. The window hides it each time it opens and when the game is
  left for another app.

## Coming in

```
game                                                       server
HELLO [version, code, name, public half, 16 random bytes] ──▶  shape and versions (`_speaks`), else the refusal `version`
      ◀── {"ok": true, "secret": 32 bytes made for this connection, encrypted to the public half}
the private half reads the secret; from here on every message, both ways, ends with a tag (Seal)
ENTER [the password's proof, the mods' files, the looks, the old keys hidden, the character] ──▶  the tag right? the character theirs? let in or refused (`_enter`)
      ◀── the welcome, or a refusal
```

- **HELLO** is the device's: its public half is the RSA one. **The character** comes with ENTER (`CharacterCode.show`):
  `[the code's public half, its signature, moves, entered, asks]`. The signature is of a mark only the two ends of this
  connection can make (`Seal.mark`), so what the game shows one server is worth nothing at another, and one who sends
  another's public half without its code is closed with `CLOSE_SEAL` and an entry `code` in the security log. `entered`: the
  code was typed in on this device; `asks`: in the last 30 days.

- **The seal** (`src/shared/net/seal.gd`): the tag is the first 16 bytes of an HMAC-SHA-256 over the message's number in
  turn and the message, with a key for each way made of the secret and the HELLO as it was sent. One who said another's
  public half cannot read the secret, so their first message has a wrong tag. One who stands between can pass the
  messages on, as a tunnel does, and nothing more: a message changed, added, held back, repeated or sent back ends the
  connection (`CLOSE_SEAL` 4006 and an entry `seal` in the security log; the game takes the link for lost and joins
  again). The name is safe in the plain HELLO: another name there gives other tags. Each tag is looked at as its
  message comes (`Server._opened`), also when the message then waits for its turn (`WORK_SHARE`), and that work is
  counted to the connection; a message let go for its pace moves the count on (`Seal.skip`).
- The tags do not hide the messages: over `ws://` whoever is on the way reads them, `wss://` (a tunnel) encrypts them.
  The password, the old keys and the private half are never among them.
- **The password** goes as its proof (`Seal.proof`), an HMAC of it made for this connection alone. A server that was
  given the proof can still try weak passwords against it: another reason for a password of one's own per server.
- An answer the device cannot read gives it a random secret, not an error: a hostile server is not told whether its
  bytes decrypted.
- In a browser the page makes the pair in the background (WebCrypto, 0.3 s; the engine would freeze a phone's page for
  seconds): `PlayerKey.mine` gives null meanwhile and `ServerLink.wait_welcome` asks again each frame.
- A file that cannot be read is set aside as `player.key.bad` (`player.code.bad`), never written over.
- A bot of the game (`--bot`) makes a pair for each run; the server's own bots are `bot:<number>`, which no player can be.

## What a server knew the player by before

With the right password, once a connection, the server looks for the player among its records and its lists (`BY_KEY`) by
what they were known by until now, and all of it goes over to the code shown (`Server._come_over`): the character, the bans,
the roles, the rights, the place on the whitelist.

| Known by | How the server is sure | Then |
|---|---|---|
| a code given up | the chain of `moves`: each code signed that the next one follows it | whoever is in by the old one is put out (`[code_was_changed]`), and it is remembered (`retired`): refused with `WHY_CHANGED` |
| the device's key pair (games before protocol 32) | the seal: only that device reads the secret | nobody comes in by it any more. Not looked for when the code was `entered` on this device: the device was another character's |
| a key servers gave before protocol 16 | the key itself, below | it is nobody's |

- **Several characters of one player** (`_one_of`). A code entered on a new device before the server has met it by the old
  one is nobody there; the game asks for that to be said (`asks`), the server answers `WHY_NEW`, and the player is told to
  come in from the old device first or, asking again, to begin anew. If they began anew, the next visit from the old device
  finds two: the world's own goes on if it is one of them, else the one who has been in the world longest
  (`Territory.played`). The other stays in the folder as `players/aside_<n>.json`.
- Codes change on a server no more often than new players come from one address (`NEW_PLAYERS`).

**The keys of before protocol 16.** A server gave each player a key of 32 hex digits, the game kept it by the server's
address, and the player's record is named after its hash. The device's own character shows a server all such keys the
device has (`ServerList.old_keys`, `OldKeys.MOST` 64), wherever it came to: for each a mark of the key's hash and the key
under a mask, both made of the seal's secret and of that hash (`src/shared/net/old_keys.gd`). Only one who has the hash can
find and read a key, so a stranger's server learns nothing but how many there are. They are looked up only when the player
has no character here by anything newer, or the world is theirs; of several records the one saved last goes on.

## The world's own character

A world has one character of the player whose world it is, alone and on a server alike: `players/local.json` is their
record in both (`src/shared/game/player/own_player.gd`, `OwnPlayer`). It is not copied anywhere, so what they earn on the server
is theirs alone too, and no other server gets it. Besides the parts of a player the record says whose it is:

| Field | What |
|---|---|
| `id` | the number the world knows them by (the land, the things, the teams): 1 in a new world. `world.json` says it too, `own`. 0 is nobody's number |
| `key` | who they are to a server, `Account.key`; missing until the device has a key pair to work a code out of (`PlayerKey.prepare` has one made in the background of a game alone) |
| `was` | the numbers of the character not chosen (below): what goes by them is theirs too |

- **Single player** reads it after the content is laid out (`SaveGame.read_player`), joins its own server by that number
  (`LocalHost.join`) and writes it whole: what only a server keeps of a player stays as it was read (`player_parts`).
- **A server** puts whoever comes in by `key` into it (`ServerStore.own`, `is_own`, `file_of`). One made in the game is told
  who its player is (`ServerLink.own_keys` → `ServerMain.own_keys`): by their code, by those given up for it and, for the
  device's own character, by the device's key and the older ones; one of a process of its own reads the same in its
  settings file (`owner`, written by the game that made a server here last), else it knows it from the record alone. What
  the game alone keeps of its player (the hands, the bars: `SaveGame.track`) the server made there asks for with every save
  (`ServerStore.own_parts`), and one apart from the game is told of it as it changes ([apart.md](apart.md)), so the
  character comes home with the same hands.
- **A folder copied to another device** goes on as before: who plays it there takes the world's own character over. On a
  server started from a terminal the character is its owner's, whoever runs the server. The same goes for one who enters
  another character's code on the device: in its worlds they go on as the world's own, but are asked where that other
  character has been too (below).
- **A world given away as a file** ([../saving.md](../saving.md) «A world given to another player») takes nobody's character
  over: the world's own becomes the record of its owner by their key (`handed`), `own` is 0, and whoever opens it goes on as the
  one they were there. The owner's role goes with the server that is made of it, or by the command `owner` on a running one
  ([../../security/COMMAND_PERMISSIONS.md](../../security/COMMAND_PERMISSIONS.md)).

**Several characters of one device in one world** (decision 454). `local.json` is of the one who plays. Opened by another of them
(`look` finds the key in it among `others`, those of `ServerLink.other_keys`), the world has the two change places
(`_change_places`): the record there goes to `players/<its key>.json`, as a server keeps its players, and the one who comes goes on with the record
that waits by their key, or as a new one with the next free number. Nothing is renumbered: the land, the things and the animals stay
with who had them, as a neighbour's. A record with no key is of the device's own character. Each file is whole before the next one counts on it. On a
running server the one who comes in is a player like any (`Server.owned_by` with `others`), its host all the same. The map is each
one's own: theirs who plays in `map`, the others' in `maps/<key>` (`MapKeeper.take_turn`), on a server too. What each has in
a world is told before it is entered (`OwnCharacters`, the window «World»).

A new world may take what the character learned in another one («With skills…», `SkillsFrom`; `OwnPlayer.learned`: the skills, the things and recipes known):
`SaveGame.replace_world` writes them into `local.json` before the world is there, and the one of such a record is new to the world all the same
(`is_new`).

Before that single player went by number 0 and a server took the host for a new player, so an older world may hold two
characters of one player. `OwnPlayer.look` finds them by any of `own_keys`, `settle` opens the world:

| The world's folder has | What happens |
|---|---|
| neither | a new player with the next free number (`free_number`) |
| `local.json` | it goes on, now by this player's code |
| only a server's record of this player | it becomes `local.json` |
| both, and `local.json` is by one of this player's keys | `local.json` goes on: the choice was made |
| both otherwise | it is to be asked once who goes on (`choose`; the window «Who goes on?», [ui/screens.md](../ui/screens.md)). Until then a game alone goes on with `local.json`, a server with the record it kept |

- The one not chosen stays in the folder as `players/aside_<n>.json`; the world's own of another player (a copied folder)
  as `players/<…>.json`, by which they come back to it.
- **One number for all that is theirs.** The land with its rights and days, the things, tame animals, boats, bottles at
  sea, the place in a team, the names they gave to the land, and what they wrote (notes, books, letters, wherever they lie
  in the save, an animal's saddlebags and cart too) go over to `id` as
  the world is opened (`renumber`): from 0, from the numbers in `was` and, of two characters, from the other's. So the land
  and the animals are the player's whoever goes on. Two things keep the 0: what lies on the ground (it is in the chunks,
  which are not read for it: an old sack there is anyone's, an old note's author may no more write in it), and all of a
  world a server from the terminal opens before any game has marked it.
- `world.json` says the number as well for a game of before this: it writes the record without the fields and sets things
  down by 0, and the next opening finds the record unmarked and gives the 0s their number again.

## What it does not guard against

- Whoever has the code, `player.code` or `player.key` (a copy of the device's files, the saves' export) is the character on
  every server. A new code helps where its owner comes with it first; a thief can change it as well.
- A server learns of a new code only from the player: until they have come there with it, the old one opens it.
- Two servers can tell by the public halves that the same character, or the same device, comes to both.
- Losing the device (a phone lost, the browser's data cleared) with no code written down and no file of saves makes a new
  player everywhere.
- A code written down before the server was brought to protocol 32 works there only once the old device has come in to it:
  until then the server knows the device alone.
- Whoever opens a copy of the world's folder in their game takes its own character over, in that copy alone. To give a world
  away there is its file, which does not have it.
- Whoever holds the file of a world holds the records of everyone in it (their things, where they stand, their name), as
  whoever runs the server does.
- One who holds a copy of the world's folder can read the old key of a player who comes to that copy before they have
  come once to the world itself with their device's key. After that the old key opens nothing.

## Cost

Measured here (PC; a phone is 4–5 times slower): the pair 30–130 ms once; the server's answer 0.1 ms, reading it
3 ms (16 ms in a browser); a tag 2 µs for a message of 100 bytes, 0.2 ms for one of 50 KB, about the same in a browser.
A code's key 5 ms (20 ms in a browser), once a run; the device's first code 5 ms (17), once; the signature 0.3 ms (2), and
the server's look at it 0.9 ms, once a join.

## Tests

`tests/unit/net/seal_test.gd` (the seal, the old keys, the device's file), `tests/unit/player/character_code_test.gd` (how a code is
read, its key, what is shown and followed, the device's file, what the game tells a server, the file of saves),
`tests/unit/player/own_player_test.gd`
(every row of the table above, both choices, the numbers in every part of a save, worlds of before, a world given away, two characters
of one device that change places, their maps),
`tests/unit/net/world_file_test.gd` (its file: what is in it, taken, given back, refused; the mods and the map that come),
`tests/unit/net/security_test.gd` `_test_identity` (one who stands between, one who says another's public half or an old HELLO,
characters going over), `_test_code` (a code on two devices, one without the code, a code given up, bans and rights),
`_test_code_early` (a code the server has not met), `_test_own_character` (only the owner's key opens it) and `_test_owner` (the
owner's role handed over; past the lists that came with a world),
`tests/server_test.gd` (the same character after a restart at another port, in a copy of the world's folder, and by an old
key). A test that
sends raw bytes once a game is in sends them sealed, `socket.seal.put(socket.ws, bytes)`: a bare `put_packet` has no tag
and ends the connection.
