# Tests, tools, CI, versions

Status: ACTIVE. The commands of checks before every push — in `CLAUDE.md`. How to check by levels and what to
run for which system — [../testing/TESTING_GUIDE.md](../testing/TESTING_GUIDE.md); coverage and flaky checks —
[../testing/TEST_COVERAGE.md](../testing/TEST_COVERAGE.md); the CI jobs —
[../testing/CI_PIPELINE.md](../testing/CI_PIPELINE.md). A Russian copy: [testing_RU.md](testing_RU.md).

## What is where

| Area | Page | What it holds |
|---|---|---|
| Which check to run, how to read it, how to add a test | [TESTING_GUIDE.md](../testing/TESTING_GUIDE.md) | levels, a table by system, the test files (`tests/`) and their limits, pitfalls of tests, `tools/` |
| What is covered, what only by hand, flaky checks | [TEST_COVERAGE.md](../testing/TEST_COVERAGE.md) | layers, systems and goals, the flaky table |
| The pipeline, releases, security of CI | [CI_PIPELINE.md](../testing/CI_PIPELINE.md) | jobs, `main` and PR runs, the version `<stage>.<PR>` and the «What's new» lines |

## In short

- Before every push: the five fast commands of `CLAUDE.md`; then only what the change reaches (the table in the guide).
- Tests live in `tests/` (`run_tests.gd` + `unit/<topic>_test.gd`, the scene tests `save_test`, `progress_test`,
  `frame_test`, `server_test`, `browser_smoke.mjs`); `tests/run_all.sh` runs them side by side. `hands_test`, hands at
  random on the game's screen, only every night.
- Tools (lint, validate, reports, screenshots, generators of art) are in `tools/`; the list is in the guide.
- CI is `.github/workflows/build.yml`; every green merge into `main` makes the release `v<stage>.<PR>`. Once a night
  `nightly.yml` plays main's web build for half an hour, for what grows with the time played, and lets hands at random
  loose on its newest commit, for a script's error no test has thought of.
- Every PR has the lines `Что нового [вид]: …` and `What's new [kind]: …`.

**In more detail.** `plan/architecture/testing-tools.md` (the idea; the section «What there is now» — the current).
