#!/usr/bin/env python3
"""The weekly video of what is new in the game: 9:16 (1080x1920), some 30-45 s, a scene a novelty
with its caption, the game's own music and the logo at the end (README.md, "The weekly video").
What goes in is tools/promo/weekly/<date>.json; its shots are in tools/promo/weekly/<date>.gd.

    python3 tools/promo/make_weekly.py news <from> <to>                 the week's «What's new» lines (gh api)
    python3 tools/promo/make_weekly.py shoot <date> <frames dir> [shot ...]   render the scenes (Godot, xvfb)
    python3 tools/promo/make_weekly.py board <date> <frames dir> <out.png>    the storyboard: frames of each scene
    python3 tools/promo/make_weekly.py build <date> <frames dir> <out.mp4>    the video
    python3 tools/promo/make_weekly.py music <date> <video.mp4> <out.mp4>     the week's music laid anew over a built
                                                                              video (its picture kept as it is)

`shoot` runs tools/shot.gd once a shot, two at a time (`GODOT=path`, default `godot`) at a fixed 30 frames a second
of game time. `build` needs Pillow and ffmpeg; the music is rendered by tools/music_preview.gd.
"""

import glob
import json
import os
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_promo as promo  # noqa: E402

WEEKLY = os.path.join(promo.ROOT, "tools", "promo", "weekly")
W, H = promo.SIZES["9x16"]
# The badge over a caption, by the kind of the change (the PR's «What's new [kind]»).
KINDS = {"new": ("NEW", (120, 220, 120)), "improved": ("IMPROVED", (120, 190, 255)),
         "fixed": ("FIXED", (255, 200, 90)), "optimized": ("FASTER", (230, 150, 255))}
# Where the captions stand: high on the screen, as the apps that show such videos cover the bottom.
CAPTION_Y = 0.2


def load(date: str) -> dict:
    with open(os.path.join(WEEKLY, date + ".json"), encoding="utf-8") as f:
        cfg = json.load(f)
    cfg.setdefault("fps", 30)
    cfg.setdefault("fade", 0.5)
    m = cfg.setdefault("music", {})
    # A tune of its own every week: two pieces (each some 25-35 s) seeded by the date unless the file names them.
    seed = int("".join(c for c in date if c.isdigit())[:8]) % 100000
    m.setdefault("seeds", [seed, seed + 1])
    m.setdefault("theme", "day")
    # A score written for the video starts on its first frame; a theme's piece after its quiet start.
    for k, v in (("join", 3.0), ("from", 0.0 if m.get("score") else 0.5), ("fade_in", 0.05 if m.get("score") else 0.3), ("fade_out", 2.5)):
        m.setdefault(k, v)
    return cfg


# --- The week's news --------------------------------------------------------------------------

def news(start: str, end: str) -> None:
    """Every «What's new» line of the PRs merged from `start` to `end` (YYYY-MM-DD), newest first."""
    q = f"repo:randomboygh/cloeverden is:pr is:merged merged:{start}..{end}"
    for page in range(1, 4):
        out = subprocess.run(["gh", "api", "-X", "GET", "search/issues", "-f", f"q={q}", "-f", "per_page=100",
                              "-f", f"page={page}"], capture_output=True, text=True, check=True).stdout
        items = json.loads(out)["items"]
        for it in items:
            lines = [ln.strip() for ln in (it.get("body") or "").splitlines() if ln.startswith("What's new [")]
            if lines:
                print(f"#{it['number']} {it['title']}")
                for ln in lines:
                    print("   " + ln)
        if len(items) < 100:
            break


# --- Rendering ----------------------------------------------------------------------------------

def clip_clock(cfg: dict, frames: str, tag: str) -> list:
    """What to run the game with so that its clock goes at the clip's pace (clip_clock.c, built into `frames`);
    nothing without a C compiler: what asks the machine's clock is then too quick in the clip."""
    lib = os.path.abspath(os.path.join(frames, "clip_clock.so"))
    if not os.path.exists(lib):
        try:
            subprocess.run(["gcc", "-O2", "-shared", "-fPIC", "-o", lib,
                            os.path.join(promo.ROOT, "tools/promo/clip_clock.c"), "-ldl"], check=True)
        except (OSError, subprocess.CalledProcessError) as e:
            print("no clock of the clip:", e)
            return []
    return ["env", "LD_PRELOAD=" + lib, "CLIP_CLOCK=" + os.path.abspath(os.path.join(frames, f"clock-{tag}")),
            f"CLIP_FPS={cfg['fps']}"]


def _run(cfg: dict, frames: str, names: list, tag: str) -> None:
    godot = os.environ.get("GODOT", "godot")
    os.makedirs(frames, exist_ok=True)
    env = dict(os.environ, XDG_DATA_HOME=os.path.join(frames, ".xdg-" + tag))
    cmd = ["timeout", "5400", "xvfb-run", "-a", "-s", f"-screen 0 {W}x{H}x24", *clip_clock(cfg, frames, tag),
           godot, "--path", promo.ROOT, "--rendering-driver", "opengl3", "--resolution", f"{W}x{H}", "--fixed-fps", str(cfg["fps"]),
           "--script", "res://tools/shot.gd", "--", frames, *names, "--lang", "en",
           "--shots", f"res://tools/promo/weekly/{cfg['date']}.gd", "--no-warm"]
    with open(os.path.join(frames, f"godot-{tag}.log"), "w") as log:
        subprocess.run(cmd, stdout=log, stderr=subprocess.STDOUT, env=env, check=False)


def shoot(date: str, frames: str, *only: str) -> None:
    cfg = load(date)
    cfg["date"] = date
    names = list(only) or [s["shot"] for s in cfg["scenes"]]
    os.makedirs(frames, exist_ok=True)
    clip_clock(cfg, frames, "")
    # A Godot run a shot (what one sets, a band of players or thick lilies, stays for the next), two side by side.
    with ThreadPoolExecutor(max_workers=2) as pool:
        for n in names:
            pool.submit(_run, cfg, frames, [n], n)


# --- The pieces of a frame --------------------------------------------------------------------

def timeline(cfg: dict, frames: str) -> list:
    """The scenes on the video's clock: (start, seconds, frame paths, scene)."""
    out, start = [], 0.0
    for s in cfg["scenes"]:
        out.append((start, s["seconds"], promo.clip_frames(frames, s["shot"]), s))
        start += s["seconds"] - cfg["fade"]
    return out


def lines(text: str, most: int) -> Image.Image:
    """The text at `most` screen pixels a font pixel, its words wrapped into as many lines as that takes."""
    room = int(W * 0.9) // most // 8 - 1
    rows, row = [], ""
    for word in text.split():
        if row and len(row) + 1 + len(word) > room:
            rows.append(row)
            row = word
        else:
            row = (row + " " + word).strip()
    rows.append(row)
    scale = min(promo.fit_scale(r, W, 0.9, most) for r in rows)
    layers = [promo.text_layer(r, scale) for r in rows]
    out = Image.new("RGBA", (max(x.width for x in layers), sum(x.height for x in layers)), (0, 0, 0, 0))
    y = 0
    for x in layers:
        out.alpha_composite(x, ((out.width - x.width) // 2, y))
        y += x.height
    return out


def item_icon(item: str, scale: int) -> Image.Image:
    """The bag's icon of `item` (mod:name) at `scale` screen pixels a pixel, ringed dark as the texts are."""
    mod, name = item.split(":")
    found = glob.glob(os.path.join(promo.ROOT, "content", mod, "*", "icons", name + ".png")) \
        + glob.glob(os.path.join(promo.ROOT, "content", mod, "icons", name + ".png"))
    if not found:
        raise SystemExit(f"no icon of {item}")
    icon = Image.open(found[0]).convert("RGBA")
    out = Image.new("RGBA", (icon.width + 2, icon.height + 2), (0, 0, 0, 0))
    out.paste(icon, (1, 1))
    ring = out.getchannel("A").point(lambda a: 255 if a > 0 else 0).filter(ImageFilter.MaxFilter(3))
    under = Image.new("RGBA", out.size, (0, 0, 0, 0))
    under.paste(Image.new("RGBA", out.size, promo.RING + (255,)), (0, 0), ring)
    under.alpha_composite(out)
    return under.resize((under.width * scale, under.height * scale), Image.NEAREST)


def stacked(parts: list, gap: int) -> Image.Image:
    """The pictures `parts` one under another, `gap` pixels apart, each in the middle."""
    out = Image.new("RGBA", (max(p.width for p in parts), sum(p.height for p in parts) + gap * (len(parts) - 1)), (0, 0, 0, 0))
    y = 0
    for p in parts:
        out.alpha_composite(p, ((out.width - p.width) // 2, y))
        y += p.height + gap
    return out


def caption(scene: dict) -> Image.Image:
    """The scene's caption: its kind's badge over the text (none for an empty title: a scene that writes its own), or
    the icon of an item (`icon`) in a video that tells of no news."""
    if scene["title"] == "":
        return Image.new("RGBA", (1, 1), (0, 0, 0, 0))
    text = lines(scene["title"], 5)
    if "icon" in scene:
        return stacked([item_icon(scene["icon"], 7), text], 10)
    label, colour = KINDS[scene.get("kind", "new")]
    if "badge" in scene:
        # A badge of the scene's own (the distance walked in the world video) over the kind's.
        label, colour = scene["badge"], (255, 226, 160)
    return stacked([promo.text_layer(label, 4, colour), text], 8)


def end_card(cfg: dict) -> list:
    end = cfg.get("end", {})
    name = promo.game_name()
    logo = promo.text_layer(name.upper(), promo.fit_scale(name, W, 0.72, 12), promo.LOGO_TOP, promo.LOGO_BOTTOM)
    if end.get("greeting"):
        # A holiday's wish in lines of its own, larger than a subtitle.
        most = min(promo.fit_scale(r, W, 0.9, 7) for r in end["greeting"])
        sub = stacked([promo.text_layer(r, most, (255, 250, 235), (255, 214, 120)) for r in end["greeting"]], 0)
    else:
        sub = promo.text_block(end.get("subtitle", "A survival sandbox"), W, 0.9, 4)
    line = promo.text_layer(end["line"], promo.fit_scale(end["line"], W, 0.8, 3), (255, 226, 160)) if end.get("line") else None
    return [logo, sub, line]


def frame_at(cfg: dict, scenes: list, layers: dict, f: int, cache: dict) -> Image.Image:
    fps, fade = cfg["fps"], cfg["fade"]
    t = f / fps
    img = None
    for s0, dur, paths, _ in scenes:
        f0 = int(round(s0 * fps))
        if f0 <= f < f0 + int(round(dur * fps)):
            p = paths[min(f - f0, len(paths) - 1)]
            if p not in cache:
                if len(cache) > 8:
                    cache.clear()
                cache[p] = Image.open(p).convert("RGB").resize((W, H), Image.NEAREST)
            cur = cache[p]
            img = cur if img is None else Image.blend(img, cur, min(1.0, (t - s0) / fade))
    if img is None:
        # After the last scene's frames: its last frame stays under the end card.
        img = cache.get(scenes[-1][2][-1]) or Image.open(scenes[-1][2][-1]).convert("RGB").resize((W, H), Image.NEAREST)
    img = img.convert("RGBA")
    last = scenes[-1]
    for s0, dur, _, scene in scenes:
        # A caption may go sooner (`caption_to`): what comes into its place then is not covered.
        dur = min(dur, scene.get("caption_to", dur) + fade)
        # The last scene's caption gives way to the end card.
        b = s0 + dur - fade if scene is not last[3] else min(s0 + dur, end_from(cfg, scenes)) - 0.2
        y = scene.get("caption_y", cfg.get("caption_y", CAPTION_Y))
        promo.put(img, layers[id(scene)], W / 2, H * y, promo.ease(t, s0 + 0.25, b))
    t_end = end_from(cfg, scenes)
    if t >= t_end:
        logo, sub, line = layers["end"]
        k = min(1.0, (t - t_end) / 0.8)
        img = Image.blend(img, Image.new("RGBA", (W, H), (12, 10, 18, 255)), cfg.get("end", {}).get("dim", 0.5) * k)
        logo_y = H * cfg.get("end", {}).get("y", 0.3)
        promo.put(img, logo, W / 2, logo_y, k)
        sub_y = logo_y + logo.height * 0.6 + sub.height / 2 + 12
        promo.put(img, sub, W / 2, sub_y, min(1.0, max(0.0, (t - t_end - 0.5) / 0.6)))
        if line is not None:
            promo.put(img, line, W / 2, sub_y + sub.height / 2 + line.height + 24,
                      min(1.0, max(0.0, (t - t_end - 0.9) / 0.6)))
    return img


def end_from(cfg: dict, scenes: list) -> float:
    """The end card comes over the last scene, `end.seconds` before the video's end."""
    s0, dur, _, _ = scenes[-1]
    return s0 + dur - cfg.get("end", {}).get("seconds", 4.0)


def _layers(cfg: dict) -> dict:
    layers = {id(s): caption(s) for s in cfg["scenes"]}
    layers["end"] = end_card(cfg)
    return layers


# --- The storyboard and the video ---------------------------------------------------------------

def board(date: str, frames: str, out: str) -> None:
    """Each scene's first, middle and last frame in a row with its caption and seconds, the end card last."""
    cfg = load(date)
    scenes = timeline(cfg, frames)
    layers = _layers(cfg)
    cell = (W // 4, H // 4)
    rows = []
    cache = {}
    for s0, dur, paths, scene in scenes:
        f0 = int(round(s0 * cfg["fps"]))
        n = int(round(dur * cfg["fps"]))
        picks = [f0 + int(n * 0.12), f0 + n // 2, f0 + n - int(cfg["fade"] * cfg["fps"]) - 1]
        rows.append([frame_at(cfg, scenes, layers, f, cache).convert("RGB").resize(cell, Image.LANCZOS) for f in picks])
    total = int(round((scenes[-1][0] + scenes[-1][1]) * cfg["fps"]))
    rows[-1].append(frame_at(cfg, scenes, layers, total - 1, cache).convert("RGB").resize(cell, Image.LANCZOS))
    gap = 12
    cols = max(len(r) for r in rows)
    sheet = Image.new("RGB", (cols * (cell[0] + gap) + gap, len(rows) * (cell[1] + gap) + gap), (30, 28, 34))
    d = ImageDraw.Draw(sheet)
    for y, r in enumerate(rows):
        for x, im in enumerate(r):
            px, py = gap + x * (cell[0] + gap), gap + y * (cell[1] + gap)
            sheet.paste(im, (px, py))
            d.text((px + 6, py + 6), f"{y + 1}", fill=(255, 255, 255))
    sheet.save(out)


def build(date: str, frames: str, out: str) -> None:
    cfg = load(date)
    scenes = timeline(cfg, frames)
    layers = _layers(cfg)
    total = scenes[-1][0] + scenes[-1][1]
    wav = promo.music_wav(cfg, total, out + ".wav", frames)
    enc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24",
                            "-s", f"{W}x{H}", "-r", str(cfg["fps"]), "-i", "-", "-i", wav, "-c:v", "libx264",
                            "-preset", "slow", "-crf", str(cfg.get("crf", 20)), "-pix_fmt", "yuv420p", "-c:a", "aac",
                            "-b:a", "160k", "-shortest", "-movflags", "+faststart", out], stdin=subprocess.PIPE)
    cache = {}
    for f in range(int(round(total * cfg["fps"]))):
        enc.stdin.write(frame_at(cfg, scenes, layers, f, cache).convert("RGB").tobytes())
    enc.stdin.close()
    enc.wait()
    os.remove(wav)


def music(date: str, video: str, out: str) -> None:
    """Lays the week's `music` (as `build` makes it) over a video already built, keeping its picture bit for bit:
    for a new score after the frames are gone."""
    cfg = load(date)
    seconds = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0",
                                    video], capture_output=True, text=True, check=True).stdout)
    work = out + ".music"
    os.makedirs(work, exist_ok=True)
    wav = promo.music_wav(cfg, seconds, out + ".wav", work)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", video, "-i", wav, "-map", "0:v", "-map", "1:a",
                    "-c:v", "copy", "-c:a", "aac", "-b:a", "160k", "-shortest", "-movflags", "+faststart", out],
                   check=True)
    os.remove(wav)
    subprocess.run(["rm", "-rf", work], check=False)


if __name__ == "__main__":
    cmds = {"news": (news, 2), "shoot": (shoot, 2), "board": (board, 3), "build": (build, 3), "music": (music, 3)}
    if len(sys.argv) < 2 or sys.argv[1] not in cmds or len(sys.argv) - 2 < cmds[sys.argv[1]][1]:
        print(__doc__)
        sys.exit(1)
    cmds[sys.argv[1]][0](*sys.argv[2:])
