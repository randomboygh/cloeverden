#!/usr/bin/env python3
"""The server under many players for half an hour (the job `server` of .github/workflows/nightly.yml, every night on
main's newest commit): a server as a host starts it, saving its world, and beside it the light players of
tools/server_bots.gd, 4, then 8, then 16, each living by laps in land of its own. Every TELL seconds it asks the server's
command `load` how it keeps up (src/server/server_load.gd) and the system what memory it holds; at the end it says how each
number of players was borne and what grew with the time played, and is red (exit code 1) when either is over its limit.

- How it keeps up: a tick's work step by step, the ticks a second, the long ticks (over 50 ms) and the players' pings, by
  the number of players. The making of the world is told apart: it has a share of each tick of its own (Runner.near_us) and
  fills it while there is land to make, so it would hide the rest.
- What grows: the laps are all the same (a game day each), so what the server holds and does in one it should hold and do
  in the next. The middle one of the later laps against the middle one of the earlier, as growth an hour; the first lap is
  left out, the land and the caches fill meanwhile. Of 8 players, not of 16: those outrun the making of the world, and the
  land held, and the memory with it, went on growing towards what it should be for half an hour (2026-12-26).

    python3 tools/long_server.py <godot> [laps of 8 players, 5] [folder for the rows and the logs]

LAP=<seconds> makes the laps shorter, for a try; PORT=<number> is for a second run beside another. Writes the summary to $GITHUB_STEP_SUMMARY when set, and to stdout.
docs/testing/CI_PIPELINE.md, «The nightly run», tells more.
"""
import json
import os
import re
import statistics
import subprocess
import sys
import tempfile
import threading
import time

PORT = int(os.environ.get("PORT", "7809"))
SEED = 20261018
# A lap, seconds: a day of the game, so its end finds the same hour. Two minutes of it are walked (WALK of server_bots.gd).
LAP = float(os.environ.get("LAP", "360"))
STAGES = [4, 8, 16]
# The number of players whose laps are many, for what grows; the others live one each.
GROWN = 8
TELL = 10.0
# A tick this long, ms, is told of with what the server's thread did in it.
TOLD_MS = 150
# The longest waits, seconds: for the server to listen, for the players to come in at a stage, for the goodbyes.
START_MOST = 120
COME_MOST = 180
END_MOST = 60
STEPS = ["clock", "players", "things", "wildlife", "storms", "fires", "requests", "sending", "saving"]

# The limits are twice what the first two runs on GitHub's machines showed, or more (docs/testing/CI_PIPELINE.md): the
# machines differ by nearly twice themselves.
# The long ticks with 16: a full server, its tick 27 ms on the mean, showed 4 and 39 a minute in two runs of the same code.
# What a number of players may cost: [title, value of the stage, red when worse, by players]. "ticks" is red below its limit.
LIMITS = [
    ("a tick's work but the world's making, ms", lambda s: s["work"], {4: 5.0, 8: 8.0, 16: 25.0}),
    ("ticks a second", lambda s: s["ticks"], {4: 50.0, 8: 45.0, 16: 20.0}),
    ("the ping, the middle one, ms", lambda s: s["ping"], {4: 60.0, 8: 80.0, 16: 150.0}),
    ("long ticks a minute", lambda s: s["slow"], {4: 8.0, 8: 12.0, 16: 60.0}),
]
AT_LEAST = "ticks a second"
# What may grow in an hour: [title, value of a lap, red from].
GROWTH = [
    ("memory, MB", lambda s: s["memory"], 50.0),
    ("a tick's work but the world's making, ms", lambda s: s["work"], 3.0),
    ("sent, KB/s", lambda s: s["sent"], 60.0),
    ("chunks held", lambda s: s["chunks"], 1000.0),
    ("animals", lambda s: s["animals"], 400.0),
    ("things set down but the beasts' homes", lambda s: s["things"] - s["homes"], 100.0),
    # Each family of beasts lays a home in the land the players walk (WildlifeHomes), fewer every lap: 123 and 128 an hour
    # in the first two nights with them (2026-12-29, 12-30).
    ("homes of beasts", lambda s: s["homes"], 250.0),
]


def lines_of(process, log, take):
    """Reads the output of `process` in a thread: every line goes into the file `log` with its time, and to `take`."""
    def read():
        with open(log, "w", encoding="utf-8") as out:
            for line in process.stdout:
                out.write(f"{time.monotonic() - BEGAN:.1f} {line}")
                out.flush()
                take(line.rstrip("\n"))
    thread = threading.Thread(target=read, daemon=True)
    thread.start()
    return thread


def number(pattern, text):
    found = re.search(pattern, text)
    return float(found.group(1)) if found else float("nan")


def read_load(told):
    """The three lines of the command `load` as numbers."""
    first, steps, besides = told
    return {
        "load": number(r"load: ([\d.]+)% now", first), "ticks": number(r"(\d+) ticks a second", first),
        "steps": {name: float(share) for name, share in re.findall(r"(\w+) ([\d.]+)%", steps)},
        "sent": number(r"sent ([\d.]+) KB/s", besides), "got": number(r"got ([\d.]+) KB/s", besides),
        "chunks": number(r"chunks (\d+)", besides), "animals": number(r"animals (\d+)", besides),
        "things": number(r"things (\d+)", besides), "homes": number(r"homes of beasts (\d+)", besides), "save": number(r"the last (\d+) ms", besides),
        "held": number(r"held by the game (\d+) MB", besides),
    }


def memory_of(pid):
    """The memory process `pid` holds of its own, MB: not the files it has mapped, which come and go with the system."""
    with open(f"/proc/{pid}/status", encoding="utf-8") as f:
        return number(r"RssAnon:\s+(\d+)", f.read()) / 1024


class Watch:
    """Looks at the server's main thread LOOK seconds apart: how much of the machine's time it got, what it waited for, and how
    late the look itself came. A long tick in which the thread worked all along is the server's; one in which it got nothing,
    the looks late too, is the machine's, which stood still or gave its time to another (GitHub's do now and then)."""
    LOOK = 0.1
    KEEP = 600

    def __init__(self, pid):
        self.pid = pid
        self.looks = []
        self.late = 0.0
        threading.Thread(target=self.run, daemon=True).start()

    def run(self):
        was = time.monotonic()
        while True:
            time.sleep(self.LOOK)
            now = time.monotonic()
            late = max(0.0, now - was - self.LOOK)
            self.late = max(self.late, late)
            was = now
            try:
                with open(f"/proc/{self.pid}/task/{self.pid}/stat", encoding="utf-8") as f:
                    stat = f.read().rsplit(")", 1)[1].split()
                wchan = ""
                if stat[0] != "R":
                    with open(f"/proc/{self.pid}/task/{self.pid}/wchan", encoding="utf-8") as f:
                        wchan = f.read()
            except OSError:
                return
            cpu = (int(stat[11]) + int(stat[12])) / os.sysconf("SC_CLK_TCK")
            self.looks.append((now, cpu, int(stat[12]), stat[0] + ("" if wchan in ("", "0") else ":" + wchan), late))
            del self.looks[:-self.KEEP]

    def tick(self, ms):
        """What the thread did in the tick of `ms` just told of."""
        now = time.monotonic()
        seen = [look for look in self.looks if look[0] > now - ms / 1000.0 - 2 * self.LOOK]
        if len(seen) < 2:
            return "not looked at: the machine stood still"
        states = sorted({look[3] for look in seen})
        return (f"worked {(seen[-1][1] - seen[0][1]) * 1000.0:.0f} ms, {(seen[-1][2] - seen[0][2]) * 10} of them in the kernel; "
                f"the machine {max(look[4] for look in seen) * 1000.0:.0f} ms late; {' '.join(states)}")

    def row(self):
        """The machine since the last row: its time taken by others (all its cores' seconds so far), the longest it was late."""
        late, self.late = self.late, 0.0
        with open("/proc/stat", encoding="utf-8") as f:
            stolen = int(f.readline().split()[8]) / os.sysconf("SC_CLK_TCK")
        with open(f"/proc/{self.pid}/smaps_rollup", encoding="utf-8") as f:
            maps = f.read()
        return {"late": round(late * 1000.0), "stolen": stolen, "huge": number(r"AnonHugePages:\s+(\d+)", maps) / 1024,
                "swapped": number(r"Swap:\s+(\d+)", maps) / 1024, "cpu": self.looks[-1][1] if self.looks else float("nan")}


class Run:
    def __init__(self, godot, laps, out):
        self.out = out
        self.laps = {n: laps if n == GROWN else 1 for n in STAGES}
        self.godot = godot
        self.wrong = []
        self.rows = []
        # Told by the threads that read the two processes.
        self.listening = threading.Event()
        self.told = []
        self.slow = 0
        self.longest = []
        # Ticks of TOLD_MS and more, with what the server's thread did in them (Watch).
        self.pauses = []
        self.watch = None
        self.stage = 0
        self.stage_at = 0.0
        self.bots = {}
        self.done = False

    def take_server(self, line):
        if "listening on port" in line:
            self.listening.set()
        # The words of the command, three lines; the same come by themselves every five minutes (ServerLoad.KEPT).
        if line.startswith("load: "):
            self.told = [line]
        elif line.startswith("load ") and self.told:
            self.told.append(line)
        if "slow tick: " in line:
            self.slow += 1
            ms = number(r"slow tick: (\d+) ms", line)
            what = line.split("slow tick: ")[1]
            if ms >= TOLD_MS and self.watch is not None:
                self.pauses.append(f"minute {(time.monotonic() - BEGAN) / 60:.1f}, {what}: {self.watch.tick(ms)}")
            self.longest.append((ms, self.stage, what))
        more = re.search(r"slow ticks: (\d+) more", line)
        if more:
            self.slow += int(more.group(1))
        self.take_error("server", line)

    def take_bots(self, line):
        if line.startswith("BOTS stage "):
            self.stage = int(line.split()[2])
            self.stage_at = time.monotonic()
        elif line.startswith("BOTS failed"):
            self.wrong.append(line[5:])
        elif line == "BOTS done":
            self.done = True
        elif line.startswith("BOTS {"):
            self.bots = json.loads(line[5:])
        self.take_error("players", line)

    def take_error(self, who, line):
        if ("SCRIPT ERROR" in line or "handle_crash" in line) and len(self.wrong) < 10:
            self.wrong.append(f"{who}: {line[:300]}")

    def start(self, name, args, take, **more):
        data = tempfile.mkdtemp(prefix=f"long-{name}-")
        process = subprocess.Popen([self.godot, "--headless", "--path", ".", *args], stdout=subprocess.PIPE,
                                   stderr=subprocess.STDOUT, text=True, errors="replace",
                                   env=dict(os.environ, XDG_DATA_HOME=data), **more)
        return process, lines_of(process, os.path.join(self.out, f"{name}.log"), take)

    def play(self):
        settings = os.path.join(self.out, "server.cfg")
        with open(settings, "w", encoding="utf-8") as f:
            f.write('[server]\ncheats="all"\n')
        server, server_read = self.start("server", [
            "--", "--server", "--port", str(PORT), "--players", str(STAGES[-1]), "--seed", str(SEED), "--no-lan",
            "--config", os.path.abspath(settings), "--day-minutes", str(LAP / 60)], self.take_server, stdin=subprocess.PIPE)
        self.watch = Watch(server.pid)
        bots = None
        try:
            till = time.monotonic() + START_MOST
            while not self.listening.wait(1) and server.poll() is None and time.monotonic() < till:
                pass
            if not self.listening.is_set():
                self.wrong.append("the server did not come to listen: see server.log")
                return
            stages = ",".join(f"{n}:{laps}" for n, laps in self.laps.items())
            bots, bots_read = self.start("bots", [
                "--script", "res://tools/server_bots.gd", "--", "--url", f"ws://127.0.0.1:{PORT}", "--stages", stages,
                "--lap", str(LAP)], self.take_bots, stdin=subprocess.DEVNULL)
            most = time.monotonic() + sum(self.laps.values()) * LAP + COME_MOST * len(STAGES)
            while bots.poll() is None and server.poll() is None and not self.done:
                if time.monotonic() > most:
                    self.wrong.append("the players did not come to the end in time")
                    break
                self.row(server)
            bots_read.join(END_MOST if server.poll() is None else 1)
            if not self.done and not self.wrong:
                self.wrong.append("the players were gone before the end")
        finally:
            if server.poll() is not None:
                self.wrong.append(f"the server ended by itself with the code {server.returncode}")
            else:
                self.say(server, "stop")
                try:
                    if server.wait(END_MOST) != 0:
                        self.wrong.append(f"the server stopped with the code {server.returncode}")
                except subprocess.TimeoutExpired:
                    self.wrong.append(f"the server did not stop in {END_MOST} s")
                    server.kill()
            server_read.join(10)
            if bots is not None and bots.poll() is None:
                bots.kill()

    def say(self, server, line):
        try:
            server.stdin.write(line + "\n")
            server.stdin.flush()
        except OSError:
            pass

    def row(self, server):
        """Waits TELL seconds and writes down how the server stood in them."""
        time.sleep(TELL)
        self.told = []
        self.say(server, "load")
        till = time.monotonic() + TELL
        while len(self.told) < 3 and time.monotonic() < till and server.poll() is None:
            time.sleep(0.05)
        if server.poll() is not None:
            return
        told = self.told
        if len(told) < 3:
            self.wrong.append(f"the server has not answered for {TELL:.0f} s")
            return
        now = time.monotonic()
        row = {"at": round(now - BEGAN, 1), "players": self.stage, "into": round(now - self.stage_at, 1), **read_load(told),
               "memory": memory_of(server.pid), "slow": self.slow, "bots": self.bots, **self.watch.row()}
        self.slow = 0
        row["work"] = sum(row["steps"].get(step, 0.0) for step in STEPS) * 10.0 / max(row["ticks"], 1.0)
        self.rows.append(row)
        with open(os.path.join(self.out, "rows.jsonl"), "a", encoding="utf-8") as f:
            f.write(json.dumps(row) + "\n")

    def of(self, players, lap=None):
        """The rows of a stage, or of one lap of it: what is told of the last seconds must be of it whole."""
        rows = [r for r in self.rows if r["players"] == players and r["into"] > TELL + 2]
        return rows if lap is None else [r for r in rows if lap * LAP < r["into"] - TELL / 2 <= (lap + 1) * LAP]

    def sum_up(self, rows):
        mean = lambda of: statistics.fmean(of(r) for r in rows)
        pings = [ping for r in rows for ping in r["bots"].get("pings", [])]
        return {
            **{key: mean(lambda r, key=key: r[key]) for key in ["load", "ticks", "work", "sent", "got", "memory", "chunks", "animals", "things", "homes"]},
            "steps": {step: mean(lambda r, step=step: r["steps"].get(step, 0.0) * 10.0 / max(r["ticks"], 1.0)) for step in [*STEPS, "world"]},
            "slow": mean(lambda r: r["slow"]) * 60.0 / TELL,
            "ping": statistics.median(pings) if pings else float("nan"), "ping_most": max(pings, default=float("nan")),
        }

    def report(self):
        """The run told in Markdown; what is over its limit goes to what is `wrong`."""
        out = []
        stages = {n: self.sum_up(self.of(n)) for n in STAGES if self.of(n)}
        if stages:
            out += self.table_of(stages)
        laps = [self.sum_up(rows) for lap in range(self.laps[GROWN]) if len(rows := self.of(GROWN, lap)) > 1]
        half = (len(laps) - 1) // 2
        if half > 0:
            out += ["", *self.grown(laps, half)]
        else:
            out += ["", f"Too short to say what grows: that takes three laps of {GROWN} players."]
        longest = sorted(self.longest, reverse=True)[:8]
        out += ["", "The longest ticks: " + ("; ".join(f"{what} with {players} players" for _, players, what in longest) or "none over 50 ms") + "."]
        if self.pauses:
            out += ["", f"What the server's thread did in the ticks over {TOLD_MS} ms:", "", *[f"- {pause}" for pause in self.pauses[:30]]]
        head = ["minute", "players", "load, %", "ticks", "work, ms", "world, ms", "long ticks", "sent, KB/s", "memory, MB", "chunks", "animals", "things", "homes"]
        every = [[f"{r['at'] / 60:.1f}", r["players"], f"{r['load']:.0f}", f"{r['ticks']:.0f}", f"{r['work']:.1f}",
                  f"{r['steps'].get('world', 0.0) * 10.0 / max(r['ticks'], 1.0):.1f}", r["slow"], f"{r['sent']:.0f}", f"{r['memory']:.0f}",
                  f"{r['chunks']:.0f}", f"{r['animals']:.0f}", f"{r['things']:.0f}", f"{r['homes']:.0f}"] for r in self.rows[::3]]
        out += ["", "<details><summary>Every half a minute</summary>", "", row_of(head), row_of(["--:"] * len(head)), *map(row_of, every), "", "</details>", ""]
        head = ["minute", "memory, MB", "held by the game, MB", "in huge pages, MB", "swapped, MB", "the thread worked, s", "stolen from the machine, s", "the machine late, ms"]
        every = [[f"{r['at'] / 60:.1f}", f"{r['memory']:.0f}", f"{r['held']:.0f}", f"{r['huge']:.0f}", f"{r['swapped']:.0f}", f"{r['cpu']:.1f}",
                  f"{r['stolen']:.1f}", r["late"]] for r in self.rows]
        out += ["<details><summary>The machine, every ten seconds</summary>", "", row_of(head), row_of(["--:"] * len(head)), *map(row_of, every), "", "</details>", ""]
        title = "something is wrong" if self.wrong else "it keeps up and nothing grows"
        return "\n".join([f"## The server with {', '.join(map(str, STAGES))} players: {title}", "", *[f"- **{w}**" for w in self.wrong], "", *out, ""])

    def table_of(self, stages):
        table = [row_of(["", *[f"{n} players" for n in stages]]), row_of(["---", *["--:"] * len(stages)])]
        for title, of, limits in LIMITS:
            cells = []
            for n, s in stages.items():
                value = of(s)
                over = not (value >= limits[n] if title == AT_LEAST else value <= limits[n])
                if over:
                    self.wrong.append(f"{title} with {n} players: {value:.1f}, the limit is {limits[n]:.0f}")
                cells.append(f"**{value:.1f}** ({limits[n]:.0f})" if over else f"{value:.1f} ({limits[n]:.0f})")
            table.append(row_of([title + " (the limit)", *cells]))
        for title, of in [("the share of the time it works, %", lambda s: s["load"]), ("the longest ping, ms", lambda s: s["ping_most"]),
                          ("sent to a player, KB/s", None), ("memory, MB", lambda s: s["memory"]), ("chunks held", lambda s: s["chunks"]),
                          ("animals", lambda s: s["animals"])]:
            table.append(row_of([title, *[f"{(of(s) if of else s['sent'] / n):.1f}" for n, s in stages.items()]]))
        for step in ["world", *STEPS]:
            table.append(row_of([f"a tick: {step}, ms", *[f"{s['steps'][step]:.2f}" for s in stages.values()]]))
        return table

    def grown(self, laps, half):
        # The first lap is left out; the middle one of an odd number of the others is in neither half.
        later = laps[len(laps) - half:]
        earlier = laps[1:1 + half]
        hours = (len(laps) - 1 - half) * LAP / 3600
        table = [f"What grows with {GROWN} players, by laps of {LAP / 60:.0f} minutes:", "",
                 row_of(["", "earlier", "later", "grows an hour", "red from", "every lap"]), "|---|--:|--:|--:|--:|---|"]
        for title, of, most in GROWTH:
            before, after = [statistics.median(of(lap) for lap in some) for some in (earlier, later)]
            growth = (after - before) / hours
            told = f"{growth:+.1f}"
            if not growth < most:
                self.wrong.append(f"{title}: {told} an hour, the limit is {most:.0f}")
                told = f"**{told}**"
            table.append(row_of([title, f"{before:.1f}", f"{after:.1f}", told, f"{most:.0f}", " ".join(f"{of(lap):.0f}" for lap in laps)]))
        return table


def row_of(cells):
    return "| " + " | ".join(map(str, cells)) + " |"


BEGAN = time.monotonic()


def main():
    godot = os.path.expanduser(sys.argv[1])
    laps = int(sys.argv[2]) if len(sys.argv) > 2 else 5
    out = sys.argv[3] if len(sys.argv) > 3 else "long-server"
    os.makedirs(out, exist_ok=True)
    open(os.path.join(out, "rows.jsonl"), "w", encoding="utf-8").close()
    run = Run(godot, laps, out)
    run.play()
    told = run.report()
    print(told)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as f:
            f.write(told)
    if os.environ.get("GITHUB_ACTIONS"):
        for what in run.wrong:
            print(f"::error title=The server with many players::{what}")
    sys.exit(1 if run.wrong else 0)


if __name__ == "__main__":
    main()
