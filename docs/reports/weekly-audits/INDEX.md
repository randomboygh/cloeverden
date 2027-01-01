# Weekly audits

A weekly audit checks the whole project by the owner's rules (`plan/weekly_audit.md` in the Claude
project's library): what changed in git, the architecture, the code, the game's systems, the bundles,
the balance, the client and server, security and anti-cheat, performance, tests and CI, dependencies
and the docs. It runs the checks, fixes what is confirmed and safe, plans the rest, and leaves a dated
report here. It runs on Fridays after 18:00 Moscow time. The reports are history: they are not
changed later but for plain slips in form or links. The problems still open are in
[OPEN_ISSUES.md](OPEN_ISSUES.md).

| Date | Report | Critical | High | Medium | Low | Fixed | Open | Critical or High open | Against the previous one |
|---|---|---|---|---|---|---|---|---|---|
| 2026-11-14 | [WEEKLY_AUDIT_2026-11-14.md](WEEKLY_AUDIT_2026-11-14.md) | 0 | 3 | 31 | 33 | 11 | 56 | High: 1 (WA-020) | the first: the baseline, against the stage audits of 2026-10-30…11-07 |
| 2026-11-28 | [WEEKLY_AUDIT_2026-11-28.md](WEEKLY_AUDIT_2026-11-28.md) | 0 | 0 | 1 | 0 | 0 | 10 | none | manual run, diff `4abe839..e78f09f` + re-check; open 11 → 10 (WA-068 new; WA-044, WA-065 closed) |
| 2026-12-04 | [WEEKLY_AUDIT_2026-12-04.md](WEEKLY_AUDIT_2026-12-04.md) | 0 | 0 | 0 | 0 | 0 | 5 | none | manual run, the shallow clone `4db745a..c8933da` + re-check; open 6 → 5 (WA-068 closed; nothing new) |
| 2026-12-11 | [WEEKLY_AUDIT_2026-12-11.md](WEEKLY_AUDIT_2026-12-11.md) | 0 | 0 | 0 | 1 | 1 | 5 | none | manual run, `c8933da..33aa200` (123 commits) + re-check; open 5 → 5 (WA-069 found and fixed) |
| 2026-12-18 | [WEEKLY_AUDIT_2026-12-18.md](WEEKLY_AUDIT_2026-12-18.md) | 0 | 0 | 0 | 3 | 0 | 8 | none | manual run, `33aa200..3cc4fa3` (194 commits) + re-check; open 5 → 8 (WA-070, WA-071, WA-072 new; WA-053 widened) |
| 2026-12-25 | [WEEKLY_AUDIT_2026-12-25.md](WEEKLY_AUDIT_2026-12-25.md) | 0 | 0 | 4 | 10 | 11 | 9 | none | scheduled run, `3cc4fa3..3ed9881` (322 commits) + re-check; open 8 → 9 (WA-073…WA-082 found and fixed; WA-086 found, fixed by #1782; WA-083…WA-085 new; WA-067, WA-072 closed; WA-053 widened) |
| 2027-01-01 | [WEEKLY_AUDIT_2027-01-01.md](WEEKLY_AUDIT_2027-01-01.md) | 0 | 0 | 1 | 5 | 2 | 13 | none | `3ed9881..70ad71da` (311 commits) + re-check; open 9 → 13 (WA-087, WA-088 found and fixed; WA-089…WA-092 new; none closed; WA-053 widened, WA-085 narrowed) |

The counts are of the problems found by that audit (new and carried); «Fixed» are those fixed in it.
