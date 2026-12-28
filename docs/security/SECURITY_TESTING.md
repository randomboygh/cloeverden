# Security tests

Status: ACTIVE (stage 7, 2026-11-06). All the checks are local only: the server is brought up in the test's
process on its own port (`server_test` — 7791, 7792), the bots connect to `127.0.0.1`. Real servers and
players' saves are not touched. A Russian copy: [SECURITY_TESTING_RU.md](SECURITY_TESTING_RU.md).

## Where

| Test | How to run | What it checks |
|---|---|---|
| `tests/unit/net/security_test.gd` | `godot --headless --path . --script res://tests/run_tests.gd -- security` | the rules without a socket: the hands only from the bag, the feet and gaze from the body, frequent «jumps» of the place do not carry the body away, a place inside the ground is not taken, the pace of work, a huge and far blueprint, sorting and «all into the chest» from a cell «from the end», cells outside the bag, a craft's cancel returns the worn and is stored in the save, `clean_text`, the server's names, phrase keys and taken ones, the whitelist by key, password guessing, the commands' roles; over a socket (`_test_identity`): one who stands between a game and a server, one who says another's public key or an old hello, characters of before protocol 16 going over |
| `tests/unit/net/seal_test.gd` | `run_tests -- seal` | the seal's tags, the password's proof, the old keys hidden, the device's key file |
| `tests/unit/player/character_code_test.gd` | `run_tests -- character_code` | how a code is read and made a key of, what is shown of it, codes given up, the device's file; that no code is in the journal or the list of servers |
| `tests/unit/net/request_fuzz_test.gd` | `run_tests -- request_fuzz` | the next hole, not a found one: thousands of requests of a hacked client standing by the neighbour's land, sensible ones and nonsense, of every kind the server's code knows; after each one no rule broke off half way, nothing of the neighbour's changed but what is open to all by design (`OPEN`), no thing came of nothing (`MAKES`) or vanished (`SPENDS`), nothing was done that takes a right the player has not (`FORBIDDEN`), a stranger far off is told of no place there (`away`), and one near by on a night with no moon is told the number of nobody they do not know by name (`dark`) |
| `tests/server_test.gd` `_security` | `timeout 900 godot --headless --path . --script res://tests/server_test.gd` | by the socket: a taken name and the name «server», a flood of messages — disconnection 4003 and an entry in the log, a host by `op` cannot `stop`, a chat line without a line break and hidden characters; `_overload`: one bot's heavy requests wait for their turn while another is answered |
| `tests/server_test.gd` (older) | the same | refusals of the greeting (version, password, a full server, a word before `hello`), a repeat of a request's number, two players take one stack, a cut link in the middle of a transfer, a chest out of reach, a body's jump far away is returned, a body's move at pace is taken, a ban by key and name, the whitelist, commands only for the host |
| `tests/unit/net/net_requests_test.gd` | `run_tests -- net_requests` | an unsuitable request and `input`, a repeated and an outdated number |
| `tests/unit/net/far_world_test.gd` | `run_tests -- far_world` | everything the server tells a player far from a base holds none of the base's secrets (what is in the chests, notes, books, the cargo, the blueprint, lights, beasts, who owns and made it), on joining and as others change it; near it all is told |
| `tests/unit/people/sight_test.gd` | `run_tests -- sight` | who is seen in the dark: by the moon, the clouds, snow, fires, lamps, torches, walls between; the shape's empty name and made-up number, what comes back when it is asked for something, music, group work, boats, the roster; one who struck or shot |

Before a repeated local run of `server_test` delete `user://test_saves/server`, `user://server.cfg` and
`user://test_server.cfg` (the folder `~/.local/share/godot/app_userdata/Cloeverden/`): otherwise the test's
server reads the port and the world of the last run and the greeting is not answered.

## The spec's scenarios and where they are

| Scenario | The check |
|---|---|
| a nonexistent item | `craft` with an unknown recipe → `null` (`net_requests_test`), a tool not from the bag → the hands (`security_test`) |
| change the quantity | cells «from the end» and outside the bag (`_test_bags`) |
| crafting without materials | `Crafting.take` — the materials are checked (`actions_placed_test`, `net_requests_test`) |
| gathering without a tool | `_test_body`: a tool in the «hand» without the bag — the hands |
| a station without access | `Workshop.why_not` — the station is near (`actions_placed_test`) |
| a repeat of an operation | a repeat of the number (`net_requests_test`, `server_test` `_trades`) |
| parallel operations | two players one stack (`_trades`) |
| a forged chat sender | the name is taken / the server's name (`_test_door`, `_security`) |
| a command by an ordinary player | `_chat`, `_test_commands` |
| incorrect arguments of commands | `give` without an item, `tp` with non-numbers (`_commands`) |
| exceeding the frequency | `_security` (a flood), `_test_requests` (pace) |
| heavy requests one after another | `_overload`, `_test_share_of_time`: they wait for their turn |
| another's things by a border | `_test_land_where_things_stand`, `_test_land_of_new_things`, `request_fuzz_test` |
| the start of a server's world and its camp | `peace_test` (`_test_kept_land`, `_test_kept_figure`, `_test_camp`), `request_fuzz_test` (the yards with the start) |
| hitting where nobody may be hit | `peace_test` (`_test_fights`, `_test_shield`), `territory_test` `_test_pvp` |
| big messages | `INBOUND`; a long line (`_test_text`) |
| incorrect data | a word before `hello`, an `input` of another form (`server_test`, `net_requests_test`); a `hello` and an `enter` of another form (`_test_hello_shapes`) |
| a message changed, added, held back or repeated on the way | `_test_between`, `seal_test` |
| a server that calls itself another's world | it gets the public halves and proofs only (`_test_between`, `_test_claimed`) |
| coming in as another without their code | their public half, what their game showed another server, a word that one's own code follows theirs, a code they gave up (`_test_code`) |
| a flood of questions what the server is, junk for an answer | `_test_about`, `server_test` `_about` |
| the host's message with links, keys, control characters | `_test_motd` |
| a disconnection during an operation | `_trades`: a cut in the middle of a transfer |
| reconnection | a return by the device's key with the same bag (`server_test`) |
| reading what the screen does not show | the words of a far base in the bytes sent (`far_world_test`), a place in any event told far off (`request_fuzz_test`) |
| finding players in the dark | `sight_test`, the number of one not known by name in any event told near by (`request_fuzz_test`), the same over a socket (`server_test` `_run_dark`) |

## The hacked client (`request_fuzz_test.gd`)

A run in CI is the same each time (fixed seeds). After a change of the requests or of the rules behind them run it by
hand longer and with other seeds, side by side:

```
FUZZ=20000 FUZZ_SEED=7 godot --headless --path . --script res://tests/run_tests.gd -- request_fuzz
FUZZ=5000 FUZZ_ONLY=prop_put,prop_move godot --headless --path . --script res://tests/run_tests.gd -- request_fuzz
FUZZ=5000 FUZZ_START=1 godot --headless --path . --script res://tests/run_tests.gd -- request_fuzz
```

With `FUZZ_START=1` the yards have the start of a server's world on nobody's land: its camp and the land kept round it
must stay as they were.

By hand it also prints how often each kind did something. The kinds and the types of their arguments are read from
`src/server/requests_*.gd`, so a new request is tried without a line here; for arguments that mean something give it
a line in `MEANT` (and in `WHERE`, when it is asked at a station, by water or by a friend). What fails:

- «… changes the neighbour's …»: a right is not asked, or not at each cell. When it is meant to be open to
  everyone, a line in `OPEN` says so and why;
- «… makes …»: things out of nothing, or one thing made of another (a line in `MAKES`);
- «… loses …»: a thing gone on the way, as a cloak put on was till 2026-12-24, or one spent (a line in `SPENDS` with the
  fields such a thing has; a request that only moves things has none);
- «a rule breaks off»: a script error, so what the rule had done by then stays done;
- «done without the right»: a request of the playtest switches or of the server's owner was carried out;
- «… tells a stranger far off of a place here»: an event named a cell, a column or a point here to a client that holds
  none of these chunks (`PlayerLink._sent`; [NETWORK_SECURITY.md](NETWORK_SECURITY.md) «What the client sees»);
- «… says who is in the dark»: an event told to the listener near by on a night with no moon held the number of a player
  they do not know by name: the event names `p.id` where it should name `PlayerLink._number(p)`. What is said aloud to all
  is in `NAMING`.

`FUZZ_OPEN=1` opens the neighbour's land to all: then the failures are the list of what the test would catch if a right
were not asked (45 kinds on 2026-12-22). A short run like that is part of the test (`CONTROLS`): a kind that changed
nothing there is tried again in other yards (`CONTROL_TURNS`), as only one request in thirty of some kinds does something.

## How to add a check

A rule without the network is a function in `security_test.gd` (a player «by socket» — `_socket_player`). A
scenario through a socket goes in `_security` of `server_test.gd`, the bots `_bot(name, device, password,
port)` (`device` the key pair of a player met before: they are its first character, `CharacterCode.of_device`), or, without a world, in `_test_identity` (`Between` changes what passes). Every found vulnerability gets its own regression check.
