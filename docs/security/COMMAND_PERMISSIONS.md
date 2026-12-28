# Commands and rights

Status: ACTIVE (stage 7, 2026-11-06). One table of rights — `Server.COMMANDS` in `src/server/server.gd`; the
server determines the role by the connection's key (`Server.role_of`), every time anew. A Russian copy:
[COMMAND_PERMISSIONS_RU.md](COMMAND_PERMISSIONS_RU.md).

## Roles

| Role | Who | How it is got |
|---|---|---|
| player (`ROLE_PLAYER`) | everyone | by default; gives no commands |
| host (`ROLE_HOST`) | a trusted player | `op <who>` of the owner or the terminal; `access.hosts` |
| owner (`ROLE_OWNER`) | one player: who created the server in the game, or whom the role was handed to | `ServerLink._on_welcome` → `make_host`; `owner <who>` of the owner or the terminal → `give_server`; `access.owners` |
| author (not a role: a right) | a player who may put their own mods on the server from the editor, and nothing more | `author <who>` of the owner or the terminal; `access.authors` |
| one who may cheat (not a role: a right) | a player whose switches of «Testing» the server takes | the setting `cheats` (`Config.cheats`): nobody (as a server comes), the hosts, the hosts and those named by `cheats add` (`access.cheaters`), everyone; `Server.may_cheat` |
| terminal (`ROLE_CONSOLE`) | the server's console and the command field of the «Create a server» window | the server process, not the network |

The lists are stored in `access.json` of the world's folder. A taken-away role (`deop`) works from the next
command, with no restart. The client does not send a role: there is no role field in the protocol.

There is one owner. Whoever makes the server in the game takes the place of those the folder named before (it may have come
from another computer), unless the role was handed over by `owner` (`access.owner_named`): then it stays with whom it was
given to, however often the server is made again, and the server's own window and the terminal can give it back. A world's
file ([../systems/saving.md](../systems/saving.md) «A world given to another player») has no roles in it, nor are any read
from one. The player whose computer the server runs on (`store.own.keys`) comes in whatever the lists of a world given to
them say: they may have been blocked there by its former owner (`_refusal`).

## Commands

| Command | Arguments | The role needed | What it does |
|---|---|---|---|
| `who` | — | host | who is in the world, where |
| `say` | words | host | a line in the chat to all from «Server» |
| `motd` | —, words (`\n` a new line) or `-` | host | the server's message of the day: read, written, taken away; made safe by `Motd.clean`, kept in the settings file |
| `kick` | a name or number | host | disconnect, the character leaves |
| `give` | who, an item (id, the end of an id, a title), how many 1–999 | host | into the bag; an entry in the security log |
| `tp` | who, `x y z` (whole cells) or to whom | host | move |
| `ban`, `unban`, `bans` | a name or number | host | a block by key and name |
| `whitelist` | `on`, `off`, `add <name>`, `remove <name>` | host | let in only one's own; a name is bound to a key |
| `hosts` | — | host | who the hosts and owners are |
| `security` | a kind or a name | host | the latest entries of the security log |
| `kills` | —, a name or number | host | the last 20 deaths of players by players: when, who, whom, with what, where, on whose land, how many in a row |
| `stats` | —, a name or number | host | a line for each player: killed, died, blows that met and missed, steps and requests refused, the share of the server's time |
| `load` | — | host | how the server keeps up: the share of its time it works and at what, its longest tick, pings, traffic, memory ([../systems/network/server.md](../systems/network/server.md)) |
| `reload` | — | host | reread the mods' data from disk (hot reload) |
| `help`, `?` | — | host | the list |
| `op`, `deop` | who / a name | owner | give or take away the host's role |
| `owner` | who; none — who has it | owner | hand the owner's role over to a player who is here (`give_server`; «Access» → «Owner» of the running server's window). The former owner is a player like any other from then on, no host either; the hosts named before stay |
| `author`, `unauthor` | who / a name | owner | let a player put their own mods on the server from the content editor (`access.authors`, `Server.may_author`; a host by `op` alone may not), or take it back |
| `authors` | — | host | who may put mods: the owners and the authors |
| `backup`, `backups` | — | owner | copy the world now; the copies there are ([../systems/network/server.md](../systems/network/server.md)) |
| `restore` | `<number>` or `<name>` of a copy | owner | put the world back to it: everyone is put out and comes in again, the world as it was is copied first; the bans stay |
| `cheats` | `off`, `host`, `listed`, `all`, `add <who>`, `remove <name>`; none — how it stands | owner | who may use the switches of «Testing» here ([../systems/network/testing.md](../systems/network/testing.md)); kept in `server.cfg`, those named — in `access.cheaters`; a host by `op` alone may not change it, or a trusted player would give the world's rules to anyone |
| `stop` | — | owner | save and stop the server |
| `test` | `bot+`, `bot-`, `worlds`, `world <folder>`, `new [seed]`, `new test`, `new demo`, `mod on\|off\|next`, `stop`, `hour` | on a server with `--playtest` — any player; on another — the host (`stop`, `world`, `new`, `mod` — the owner: they change the server under everyone) | bots, another world of the server (the name of a folder under the saves, not a path), stopping, the term of a test server (`TestCommands`, `PlaytestHost`) |

A command in the chat begins with «/»; from a player without a role — a refusal and an entry `command` in the
log; an unknown one — «unknown command»; without the needed role — «only for the server's owner». Every
command from the chat is written to the server's log with the name and number. The server has no hidden
commands. On a test server (`--playtest`, set only on the command line, `.github/workflows/playtest.yml`)
«/test» is available to any player; on any other — only to the host, a player without a role gets a refusal.
The request `cheats` (the settings of the «Testing» page, `src/server/cheats.gd`: each value is checked by type
and clamped to bounds), `kit`, `clear_land` and `ai_debug` are done only for one the setting `cheats` lets
(`Requests.may_cheat`, set from `Server.may_cheat` with each message, so a right taken away stops at once), else the
answer is false. Off a test server all but `ai_debug`, which changes nothing, are written to the security log as
`cheats` with the switches named (`Requests.log_cheats`); so is each change of the setting and of the players named
(`role`).

## How to add a command

1. A branch in the `match` of the function `Server.command` (the arguments are strings: check the number and
   the bounds).
2. A row in `COMMANDS` with a role; without it the command is considered unknown.
3. A row in `help` and in the table above; a check in `tests/unit/net/security_test.gd` `_test_commands`.
