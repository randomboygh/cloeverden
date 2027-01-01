#!/usr/bin/env python3
"""Writes tests/unit/content/bundle_dates.yaml: the day each bundle under content/ came into the game, out of git's history.

content_test.gd makes the worlds of every one of those days out of it and checks that the game of now still loads all the
bundles they have. A bundle not in the file counts as newer than all in it, so a new one need not be written down at once:
run this now and then (it needs the whole history: `git fetch --unshallow`).

python3 tools/bundle_dates.py
"""
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "tests/unit/content/bundle_dates.yaml"
HEADER = """# The day each bundle came into the game, written by tools/bundle_dates.py out of git's history: the worlds of players
# made on each of these days know the bundles up to it (content_test.gd, _test_past_worlds). Not by hand.
"""


def git(*args: str) -> str:
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True, check=True).stdout


def bundle_of(path: str) -> str:
    """The id of the bundle whose manifest `path` is, "" for any other file."""
    parts = path.split("/")
    if parts[-1] == "bundle.yaml" and len(parts) == 4:
        return "/".join(parts[1:3])
    # A mod with no bundles in it is a bundle itself.
    if parts[-1] == "mod.yaml" and len(parts) == 3 and not list((ROOT / "content" / parts[1]).glob("*/bundle.yaml")):
        return parts[1]
    return ""


def main() -> int:
    if git("rev-parse", "--is-shallow-repository").strip() == "true":
        print("the history here is cut short: git fetch --unshallow first", file=sys.stderr)
        return 1
    days: dict[str, list[str]] = {}
    seen: set[str] = set()
    day = ""
    log = git("log", "--reverse", "--format=@%cd", "--date=short", "--diff-filter=AR", "--name-status", "--", "content")
    for line in log.splitlines():
        if line.startswith("@"):
            day = line[1:]
            continue
        path = line.split("\t")[-1]
        bundle = bundle_of(path)
        if bundle and bundle not in seen and (ROOT / path).exists():
            seen.add(bundle)
            days.setdefault(day, []).append(bundle)
    lines = [f'"{d}": [{", ".join(sorted(days[d]))}]\n' for d in sorted(days)]
    OUT.write_text(HEADER + "".join(lines), encoding="utf-8")
    print(f"{OUT.relative_to(ROOT)}: {len(seen)} bundles in {len(days)} days")
    return 0


if __name__ == "__main__":
    sys.exit(main())
