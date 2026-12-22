#!/usr/bin/env python3
"""Sets a pull request's cost to the start, the chunks and the frame against main's (the CI job `perf`, the user's
picks 2026-12-17): tools/perf_probe.gd run by turns in the PR's tree and in main's, on the same machine (GitHub's
runners come in two speeds, so numbers kept from another run would not compare), each number the least of the
runs (a stall of the machine only ever adds). A number more than WARN slower than main's is a warning in the run's
summary; more than FAIL slower (and by more than FLOOR_MS; a 95th percentile only warns) fails the job: the feature's thread finds out why before
the merge (CLAUDE.md «Performance of a feature»).

    python3 tools/perf_compare.py <godot> <pr tree> <main tree> [runs]

The same for the web builds as a weak phone plays them (the CI job `phone`, the user's picks 2026-12-22): how big the
files are that it downloads, and tools/perf_browser.mjs starts both and walks in both, side by side, once: a run takes
minutes. No build of main's: the PR's numbers are told alone.

    python3 tools/perf_compare.py --browser <pr web build> <main web build>

Writes the table to $GITHUB_STEP_SUMMARY when set, and to stdout.
"""
import glob
import gzip
import os
import struct
import subprocess
import sys

WARN = 0.10
FAIL = 0.25
# Differences under this many ms are noise whatever their share (a frame of 1.5 ms moving 0.4 ms).
FLOOR_MS = {"default": 1.0, "scripts": 600.0, "start": 400.0, "content": 50.0, "frame": 0.25, "walk": 1.0}
TIMEOUT = 1200
# The browser's numbers that may fail the job, each with the share over main's that fails it and the difference that is
# noise whatever its share; the rest (the scripts' share of the start, the counts of draw calls and vertices) only warn.
# The build and its start are held tighter than a frame (the user's pick 2026-12-22): in two months the pack had grown
# sixteenfold and the start 3.6 times without a word from the checks.
START_FAIL = 0.20
BROWSER_LIMITS = {
    "pack, MB": (START_FAIL, 0.5), "pack gzipped, MB": (START_FAIL, 0.5), "engine gzipped, MB": (START_FAIL, 0.5),
    "to the menu, s": (START_FAIL, 2.0), "to the world in all, s": (START_FAIL, 5.0),
    "programs of the warm-up": (START_FAIL, 10.0), "warm-up in WebGL, s": (START_FAIL, 2.0),
    "standing, ms a frame": (FAIL, 4.0), "walking, ms a frame": (FAIL, 4.0), "script errors": (FAIL, 0.5)}
# Told and never judged: quicker frames walk farther (the player steps 0.05 s a frame at most).
BROWSER_TOLD = ["walking, units"]
BROWSER_TIMEOUT = 1500


def numbers(text):
    """The lines `PERF <name> <number>` of a probe's output."""
    got = {}
    for line in text.splitlines():
        parts = line.split(" ")
        if len(parts) >= 3 and parts[0] == "PERF":
            try:
                got[" ".join(parts[1:-1])] = float(parts[-1])
            except ValueError:
                pass
    return got


def probe(godot, tree, data):
    env = dict(os.environ, XDG_DATA_HOME=data)
    out = subprocess.run([godot, "--headless", "--path", tree, "--script", "res://tools/perf_probe.gd"],
                         capture_output=True, text=True, timeout=TIMEOUT, env=env)
    got = numbers(out.stdout)
    if not got:
        tail = "\n".join((out.stdout + out.stderr).splitlines()[-30:])
        print(f"perf_probe in {tree} gave no numbers (exit {out.returncode}):\n{tail}", file=sys.stderr)
    return got


def play(builds):
    """The numbers of each web build in `builds`, all played at once."""
    script = os.path.join(os.path.dirname(os.path.abspath(__file__)), "perf_browser.mjs")
    runs = [subprocess.Popen(["node", script, b], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) for b in builds]
    got = []
    for build, run in zip(builds, runs):
        try:
            text, _ = run.communicate(timeout=BROWSER_TIMEOUT)
        except subprocess.TimeoutExpired:
            run.kill()
            text, _ = run.communicate()
        print(f"=== {build} (exit {run.returncode})\n{text}")
        got.append(numbers(text))
    return got


def sizes(build):
    """What a web build makes the phone download, MB: the pack (the game, new with every version) as it is, which the
    game keeps in memory, and gzipped, and the engine (the same till Godot is upgraded) gzipped."""
    def total(names, size):
        return sum(size(open(at, "rb").read()) for name in names for at in glob.glob(os.path.join(build, name))) / 1e6

    def gzipped(data):
        return len(gzip.compress(data, 6))
    return {"pack, MB": total(["*.pck"], len), "pack gzipped, MB": total(["*.pck"], gzipped),
            "engine gzipped, MB": total(["*.wasm", "*.js"], gzipped)}


def packed(build):
    """The bytes of the pack's files by kind: `src/*.gdc`, `.godot/*.ctex` (an imported picture), a file at its top by
    its name. Empty for a pack of another make than Godot 4.5's."""
    out = {}
    for at in glob.glob(os.path.join(build, "*.pck")):
        with open(at, "rb") as f:
            if struct.unpack("<4sI", f.read(8)) != (b"GDPC", 3):
                return {}
            f.seek(32)
            f.seek(*struct.unpack("<Q", f.read(8)))
            for _ in range(*struct.unpack("<I", f.read(4))):
                name = f.read(*struct.unpack("<I", f.read(4))).rstrip(b"\0").decode().removeprefix("res://")
                _, size, _, _ = struct.unpack("<QQ16sI", f.read(36))
                if "/" in name:
                    name = f"{name.split('/')[0]}/*{os.path.splitext(name)[1]}"
                out[name] = out.get(name, 0) + size
    return out


def grown(pr_build, main_build):
    """What of the pack grew the most over main's, in a line; empty when nothing did."""
    pr, base = packed(pr_build), packed(main_build)
    more = sorted(((size - base.get(k, 0)) / 1e6, k) for k, size in pr.items() if base)[::-1]
    told = [f"`{k}` +{mb:.2f}" for mb, k in more[:5] if mb >= 0.05]
    return "What grew in the pack, MB: " + ", ".join(told) if told else ""


def least(runs):
    out = {}
    for r in runs:
        for k, v in r.items():
            out[k] = min(v, out.get(k, v))
    return out


def floor_of(name):
    """What of `name`'s difference is noise, ms."""
    kind = "frame" if (" day" in name or " night" in name) else name.split(" ")[0]
    return FLOOR_MS.get(kind, FLOOR_MS["default"])


def table(pr, base, floor, most):
    """The rows of the numbers of `pr` against `base`, and the names of those that fail the job and that only warn:
    `floor(name)` is the difference that is noise, `most(name)` the share over main's that fails it, None for a number
    that may not."""
    rows, failed, warned = [], [], []
    for k in base:
        if k not in pr:
            rows.append(f"| {k} | {base[k]:.2f} | missing | | ❌ |")
            failed.append(k)
            continue
        a, b = base[k], pr[k]
        share = (b - a) / a if a > 0 else float(b > 0)
        mark = ""
        if most(k) is not None and share > most(k) and b - a > floor(k):
            mark = "❌"
            failed.append(k)
        elif share > WARN and b - a > floor(k) / 2:
            mark = "⚠️"
            warned.append(k)
        rows.append(f"| {k} | {a:.2f} | {b:.2f} | {share * 100:+.0f} % | {mark} |")
    for k in pr:
        if k not in base:
            rows.append(f"| {k} | new | {pr[k]:.2f} | | |")
    return rows, failed, warned


def tell(title, about, head, rows, failed, warned, more=""):
    """The report to stdout (`more`: a line under its table), the run's summary and its annotations; the exit code."""
    text = [title, about, "", head, "|---|---:|---:|---:|---|"] + rows
    if more:
        text += ["", more]
    if failed:
        text += ["", "More than allowed: " + ", ".join(failed)]
    elif warned:
        text += ["", "More than main's, within the allowance: " + ", ".join(warned)]
    report = "\n".join(text)
    print(report)
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as f:
            f.write(report + "\n")
    for k in warned:
        print(f"::warning::{k}: more than main's")
    for k in failed:
        print(f"::error::{k}: more than allowed over main's")
    return 1 if failed else 0


def browser(pr_build, main_build):
    known = os.path.exists(os.path.join(main_build, "index.html"))
    got = play([pr_build, main_build] if known else [pr_build])
    if not got[0]:
        print("::error::the web build did not come into its world in a slowed-down browser")
        return 1
    about = ("What the phone downloads, then headless Chrome with its processor slowed down fourfold, both builds side by "
             "side on this runner: to the menu, into the world, its shaders, 15 s standing (the middle frame), then two "
             "minutes of walking (the average). A frame is the game's code in it; nothing is drawn. Slower than any real "
             f"phone: only the difference counts. ⚠️ over {WARN * 100:.0f} % more, ❌ over {START_FAIL * 100:.0f} % for "
             f"the build and its start, over {FAIL * 100:.0f} % for a frame (the job fails: find out why before merging).")
    if not known or not got[1]:
        about += (" **Nothing of main's to set the start against** (no build kept, or it did not come into its world): "
                  "only the PR's numbers.")
    pr = sizes(pr_build) | got[0]
    base = sizes(main_build) | got[1] if known else {}

    def floor(name):
        return float("inf") if name in BROWSER_TOLD else BROWSER_LIMITS.get(name, (None, 1.0))[1]
    rows, failed, warned = table(pr, base, floor, lambda k: BROWSER_LIMITS.get(k, (None, 0.0))[0])
    return tell("## The web build on a weak phone, against main", about, "| What | main | PR | Change | |", rows, failed, warned,
                grown(pr_build, main_build))


def main():
    if len(sys.argv) == 4 and sys.argv[1] == "--browser":
        return browser(sys.argv[2], sys.argv[3])
    if len(sys.argv) < 4:
        print(__doc__)
        return 2
    godot, pr_tree, main_tree = sys.argv[1:4]
    n = int(sys.argv[4]) if len(sys.argv) > 4 else 3
    if not os.path.exists(os.path.join(main_tree, "tools", "perf_probe.gd")):
        print("main has no tools/perf_probe.gd yet: nothing to compare with.")
        return 0
    pr_runs, main_runs = [], []
    for i in range(n):
        # By turns, so the machine warming up or slowing down falls on both alike.
        main_runs.append(probe(godot, main_tree, f"/tmp/perf-main-{i}"))
        pr_runs.append(probe(godot, pr_tree, f"/tmp/perf-pr-{i}"))
    pr, base = least(pr_runs), least(main_runs)
    if not pr or not base:
        print("::error::perf_probe gave no numbers")
        return 1
    about = (f"Without a screen, in the benchmark's world, the least of {n} runs each by turns on this runner. "
             f"⚠️ over {WARN * 100:.0f} % slower, ❌ over {FAIL * 100:.0f} % (the job fails: find out why before "
             "merging; the phone's own numbers come from the benchmark's run «Новинки»).")
    # A 95th percentile only warns: a few frames of the machine's own move it.
    rows, failed, warned = table(pr, base, floor_of, lambda k: None if k.endswith(" p95") else FAIL)
    return tell("## Performance against main", about, "| What | main, ms | PR, ms | Change | |", rows, failed, warned)


if __name__ == "__main__":
    sys.exit(main())
