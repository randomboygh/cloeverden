# What a server tells of itself, and its message of the day

Status: ACTIVE (queue 2щ item 4, decision 243). No Russian copy yet (the weekly thread makes it).

**Why.** Where players may fight players and how long a newcomer is safe used to be seen only from the inside,
in the tab «Команда». A player learns it before joining, and the host has words of their own for everyone who comes.

## The facts (`src/shared/net/server_facts.gd`)

One dictionary goes two ways: in the server's card of the home network ([lan.md](lan.md), JSON over UDP) and as the
answer to `Protocol.ABOUT` over the WebSocket. `Server.facts()` makes it from what runs now (the rules changed in the
host's window too).

| Key | What |
|---|---|
| `g` | "cloeverden": another program's answer is not a server |
| `b`, `c`, `p` | the build, the shared code's version, the protocol (`same`: whether this game can join) |
| `name`, `n`, `max`, `pw` | the name, the players in it, the most it takes, whether it asks a password |
| `pvp`, `nm` | where players may fight (`Rules.pvp`: off, land, all) and the minutes of a newcomer's protection |

`ServerFacts.read` takes the fields it knows and skips the others, so a later version may add one; a server of before
the last two gives `pvp` "". Nothing of the world, of who plays or of the message of the day is in it.

## Asked before the hello

`[Protocol.ABOUT, seq, []]` as the first message instead of `hello` → `[seq, facts]` (`_tell_about` in
`server_handshake.gd`). The one who asked closes: with a server closing behind its answer, a slow frame meets both at
once, and Godot's socket drops the packets it has not given yet when it closes. One that does not close is put out as
any that says no hello (`HELLO_WAIT`). The versions are not compared, so the shape of the question and of the answer
stays the same from version to version. A server of before the question closes with 4000 «hello first».

The game asks from «Присоединиться» through `src/client/net/server_asker.gd`: a connection of its own to each address,
`WAIT` 8 s to answer, not asked again for `AGAIN` 15 s, `AT_ONCE` 4 at a time. `state(url)`: `ASKING`, `TOLD` (then
`facts(url)`), `OLD` (a server of before), `SILENT`. Only what the player typed, picked or joined before is asked;
`may_ask` leaves out an address half typed (`192.168.1`), `typed` waits till one stands still for `STILL` 0.7 s. A page
over https asks only `wss://`.

`ServerList` (`user://servers.cfg`) keeps what a recent server last told of its fights (`facts`, shown till it answers
anew) and what the cards of the last `SEEN` (32) servers showed the player (`seen`).

## The message of the day (`src/shared/net/motd.gd`)

`Config.motd`: written in the host's window, in `server.cfg` `[server] motd="…"`, by `--motd <text>` or by the command
`motd` (a host's; `motd <text>` writes it, `\n` in it is a new line, `motd -` takes it away). The command writes that
one key into the settings file, as `cheats` does (`Server.keep_setting`, `Config.keep`): what the command line said over
the file, the password too, is not kept there.

`Motd.clean` makes it safe, on the server when it is set and in the game again when it comes (the server is someone
else's): each line like a line of chat (`Protocol.clean_text`), at most `MOST` 300 letters in `LINES` 8 lines, a link
cut to «…», a line that is a key of the game's texts (`[bag_is_full]`) without its brackets.

The event `Protocol.MOTD` [text] comes after the welcome and whenever the message changes (`Server.flush`, as the
rules do); `ServerLink.take_motd` keeps it (`game.link.motd`) and says a changed one in the chat.

The host writes it in `MotdField` (`src/client/ui/server/motd_field.gd`) on «Сервер» before the server starts and in
«Настройки» while it runs. It is told when the box lets the keys go, not at every letter: everyone who plays hears each
change. It alone is sent (`apply_host_settings({"motd": …})`), so what the command `motd` wrote since is not put back.

## What the player sees

The words for all of it are in one place, `src/client/ui/server/server_words.gd` (`ServerWords`): how players fight there (its
line, its colour), the minutes of protection, what a death takes, the rules spelled out. The host's own words (the name,
the message) are shown by `own_word`, never read as a key.

- **Before joining**, «Присоединиться» (`join_screen.gd`): a row for each server, of the home network and joined lately
  (`ServerRow`): the name and the players, the address, under them the fights and the protection. While a server has not
  answered, its row shows what it told last; one that does not answer says so. Under the address field `ServerAbout`
  tells the same of the server in it, with what the mode means, always as tall, so the fields under it stay where they are.
  Its row stands on the tab «Персонаж» too (`_tell_going`): the window opens there for one who has no name yet, often come
  by a friend's link, and they may join without ever seeing «Сервер».
- **At the first entry** its card (`server_card.gd`, `ServerCard`), as play begins (`MainMenu.closed` →
  `Hud.entered_world` → `greet`): a sheet of paper over the darkened world, in the look of the controls card and after it
  (`EntryCards`, [hud.md](../ui/hud.md)), with the name, the message, a heading and a line for each rule: the fights,
  the protection (this player's own: over once they struck), the peaceful circle round the start
  ([respawn-pvp.md](../territory/respawn-pvp.md); with PvP off only that nobody claims land there), the boundary post, the
  sack left by a death, by what a death takes there (`Rules.death_loss`; [rules.md](../character/rules.md)). A window that
  opens over it puts it away and it comes back after. `ServerCard.stamp` of what it showed is kept for the server once the
  player closed it (`ServerList.set_seen`), the first time with a toast that says where it is; the very same words of a
  server of the same name at another address count as seen too, since a quick tunnel has a new address at each start
  (`ServerList.seen`).
- **At later entries** the card comes only with what changed since (`ServerCard.news`): other fights, minutes, circle or
  loss at a death with all the rules, another message without them. A stamp of before the circle counts as one with no
  circle; a death that takes the bag, as everywhere before there was the choice, is not in the stamp. With nothing new the
  message is a line of the chat; after a connection lost for a while not even that.
- **While playing**: another message, other fights (`Team.fights_changed`) or another loss at a death
  (`ServerLink.loss_changed`) are a line of the chat at once; «Правила и сообщение сервера» in the tab «Команда» opens the
  whole card.

The host, single player and bots are not greeted.

## Tests

`net_test` `_test_asker` (a server asked, one of before, nobody there, half-typed addresses), `_test_motd_told`,
`_test_server_list`; `server_rules_test` (the words, a row, the block under the address, the card and its news, the
host's field, a command's length in the chat, where a card was seen); `security_test` `_test_about` (how often, what is not told, junk),
`_test_motd` (cleaning, who may write it, what the settings file keeps); `server_test` `_about` (both over the socket
on a running server, a flood) and `_greeted` (a whole game greeted: the first entry, the next ones, changes while
playing); `save_test` sweeps the join window and the card at every size of the screen and of the interface: the longest
message and every rule stand whole on the screen (`_server_card`). Shots
`ui-main-menu-join*`, `server-card*`.
