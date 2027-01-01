# Teams and territory

Status: ACTIVE (steps Т1 — teams, Т2 — the boundary post and plots, Т3 — rights and protection, Т4 —
respawn at the team's campfires and leaving the game, Т5 — PvP, Т6 — the decay of abandoned land; buildings outside the land decay (started); the idea
`plan/design/territory-pvp.md`, decisions 15, 39, 48, 50, 71, 101, 102, 243, 245; the user's choice of 2026-11-02:
1А 2А 3А 4А 5А). A Russian copy: [territory_RU.md](territory_RU.md).

**Purpose.** Players' teams on a server: who is with whom, how they are called and leave; the land that a
player or a team has taken. The rule is decided by the server, the client only asks and shows. In single
player a team is not needed, but the code is the same (the session always holds `teams` and `territory`, those a server
made in this world too: alone in it the player goes by the same number, so their team's land lets them do what it does on
the server, `Land.allowed`; the tab «Team» is for a server). 0 is nobody's number ([network/identity.md](network/identity.md)
«The world's own character»).

**Where to look.** This page is the overview; the files and the detail are split by topic into `territory/`: read
only the page the change reaches.

| Topic | Page |
|---|---|
| Teams, hiding a player, carrying one on the back, the boundary post and plots. | [territory/teams-land.md](territory/teams-land.md) |
| Rights, protection, the post, colour, the tab, the map. | [territory/rights.md](territory/rights.md) |
| Thanks to another player for what they built. | [territory/thanks.md](territory/thanks.md) |
| What waits for the player at home: the tab «Chores». | [territory/home-chores.md](territory/home-chores.md) |
| What the team needs gathered and done, on top of that tab. | [territory/errands.md](territory/errands.md) |
| Names players give to mountains, lakes and islands. | [territory/place-names.md](territory/place-names.md) |
| Respawn at the team's campfires, PvP, the peaceful circle round the start, duels, the host's journal of who killed whom, the decay of abandoned land, the home guarded longer. | [territory/respawn-pvp.md](territory/respawn-pvp.md) |

**Tests**: `tests/unit/hands/decay_test.gd` (the paces of the materials, the ground and the generator's cells
untouched, a player near and a claim tend, cracks stay when one comes back and go when the cell changes,
saving through JSON, both switches, the session's step, `CRACKS` over a socket and the loop, the faster swing,
the mesher's mark; `_test_steps`: a crack's three steps before the fall, kept by the save and a client; `_test_wear`: build days kept, worn in 60 days, saved, sent, the mesher's alpha; `_test_ruins`: a wall row by row to its cracked lowest row, a roof, a long neglect at once, a
fence falls apart and a chest stays, what fell is told, rubble gives about half); `tests/unit/net/security_test.gd` `_test_mend` (the mend's checks and pace); `tests/unit/people/territory_test.gd` (`_test_decay` — decay by steps, the client's copy, saving, the
team's return, the modes `rights` and `radius`; `_test_home`, `_test_home_moved` — the home by the last bed, how long
it is guarded, carried elsewhere, the team's, read from a save; `_test_claim_limit`, `_test_claim_requests` — how many
claims a player may hold, an old world's extra ones, a post by each of the requests; the teams' rules, saving through JSON, the requests of two
players on one server; plots, the budget, connectivity, the post through `put_from_bag` and `land_paint`; the
default and given rights, saving, the land's colour and the request `land_color`, digging, a chest, taking a
thing and walking on another's land; a campfire remembers who placed it, which respawn points whom, `revive`
only to them, `at_home`; `_test_pvp`: a blow, damage, one's own, a newcomer (with a boundary post too), modes,
the right on land, the tag, saving), `tests/unit/people/peace_test.gd` (the circle round the start and its kept land, the
camp everyone uses, the fights and claims it stops, the protection after a death and what ends it, where one comes back
once the start's fire is gone, what the client is told), `tests/unit/people/fight_log_test.gd` (the host's journal: who is credited with a
death, the row, misses, no duel, the save, the page), `tests/unit/people/hidden_test.gd` (a hidden player's chat, gestures and asks, what is
kept), `tests/unit/player/carries_test.gd` (one player on another's back: the asking, the pace, what ends it, what is told, the bob of the steps),
`tests/server_test.gd` `_chat` (an invitation, consent and a team line through a socket), `_run_hidden`, `_run_fights_tab`,
`tests/save_test.gd` `_home_land` (the tab «Land» on a PC, a phone upright and on its side, at two sizes of the interface; a bed makes
the land a home).
Shots: `tools/shot.gd` `team-person`, `team-person-hidden`, `host-fights`, `team-invite`, `team-panel`, `land`, `land-paint`, `land-rights`, `land-home`,
`land-colors`, `land-decay`, `ui-test-player-end`, `death-fires`.
