#!/usr/bin/env python3
"""Sets a pull request's cost to the start, the chunks and the frame against main's (the CI job `perf`, the user's
picks 2026-12-17): tools/perf_probe.gd run by turns in the PR's tree and in main's, on the same machine (GitHub's
runners come in two speeds, so numbers kept from another run would not compare), each number the least of the
runs (a stall of the machine only ever adds). A number more than WARN slower than main's is a warning in the run's
summary; more than FAIL slower (and by more than FLOOR_MS; a 95th percentile only warns) fails the job: the feature's thread finds out why before
the merge (CLAUDE.md «Performance of a feature»).

    python3 tools/perf_compare.py <godot> <pr tree> <main tree> [runs]

Writes the table to $GITHUB_STEP_SUMMARY when set, and to stdout.
"""
import os
import subprocess
import sys

WARN = 0.10
FAIL = 0.25
# Differences under this many ms are noise whatever their share (a frame of 1.5 ms moving 0.4 ms).
FLOOR_MS = {"default": 1.0, "start": 400.0, "content": 50.0, "frame": 0.25}
TIMEOUT = 1200


def probe(godot, tree, data):
    env = dict(os.environ, XDG_DATA_HOME=data)
    out = subprocess.run([godot, "--headless", "--path", tree, "--script", "res://tools/perf_probe.gd"],
                         capture_output=True, text=True, timeout=TIMEOUT, env=env)
    got = {}
    for line in out.stdout.splitlines():
        parts = line.split(" ")
        if len(parts) >= 3 and parts[0] == "PERF":
            try:
                got[" ".join(parts[1:-1])] = float(parts[-1])
            except ValueError:
                pass
    if not got:
        tail = "\n".join((out.stdout + out.stderr).splitlines()[-30:])
        print(f"perf_probe in {tree} gave no numbers (exit {out.returncode}):\n{tail}", file=sys.stderr)
    return got


def least(runs):
    out = {}
    for r in runs:
        for k, v in r.items():
            out[k] = min(v, out.get(k, v))
    return out


def main():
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
    rows = ["| What | main, ms | PR, ms | Change | |", "|---|---:|---:|---:|---|"]
    failed, warned = [], []
    for k in base:
        if k not in pr:
            rows.append(f"| {k} | {base[k]:.2f} | missing | | ❌ |")
            failed.append(k)
            continue
        a, b = base[k], pr[k]
        share = (b - a) / a if a > 0 else 0.0
        kind = "frame" if (" day" in k or " night" in k) else k.split(" ")[0]
        floor = FLOOR_MS.get(kind, FLOOR_MS["default"])
        mark = ""
        # A 95th percentile only warns: a few frames of the machine's own move it.
        if share > FAIL and b - a > floor and not k.endswith(" p95"):
            mark = "❌"
            failed.append(k)
        elif share > WARN and b - a > floor / 2:
            mark = "⚠️"
            warned.append(k)
        rows.append(f"| {k} | {a:.2f} | {b:.2f} | {share * 100:+.0f} % | {mark} |")
    for k in pr:
        if k not in base:
            rows.append(f"| {k} | new | {pr[k]:.2f} | | |")
    text = ["## Performance against main",
            f"Without a screen, in the benchmark's world, the least of {n} runs each by turns on this runner. "
            f"⚠️ over {WARN * 100:.0f} % slower, ❌ over {FAIL * 100:.0f} % (the job fails: find out why before "
            "merging; the phone's own numbers come from the benchmark's run «Новинки»)."] + [""] + rows
    if failed:
        text += ["", "Slower than allowed: " + ", ".join(failed)]
    elif warned:
        text += ["", "Slower, within the allowance: " + ", ".join(warned)]
    report = "\n".join(text)
    print(report)
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as f:
            f.write(report + "\n")
    for k in warned:
        print(f"::warning::{k}: slower than main")
    for k in failed:
        print(f"::error::{k}: more than {FAIL * 100:.0f} % slower than main")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
