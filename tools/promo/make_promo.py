#!/usr/bin/env python3
"""The game's presentation from its own screenshots: the teaser, the screenshots, the key art
and the GitHub page's loops, as tools/promo/promo.json lists them (README.md).

    python3 tools/promo/make_promo.py shoot <frames dir>      render every shot it needs (Godot, xvfb)
    python3 tools/promo/make_promo.py build <frames dir> <out dir>   assemble the videos and pictures

`shoot` runs tools/shot.gd once per orientation and world (GODOT=path, default `godot`), four at a time.
`build` needs Pillow and ffmpeg. The game's name on the titles comes from project.godot
(`application/config/name`), so a renamed game needs only `build` again.
"""

import json
import os
import re
import subprocess
import sys
import tempfile
import wave
from concurrent.futures import ThreadPoolExecutor

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CONFIG = os.path.join(ROOT, "tools", "promo", "promo.json")
FONT = os.path.join(ROOT, "assets", "fonts", "PressStart2P.ttf")
# The sizes rendered: the teaser and the stills in both, the loops small for the page.
SIZES = {"16x9": (1920, 1080), "9x16": (1080, 1920)}
LOOP_SIZE = (960, 540)
# Colours of the titles: light text in a dark ring, the logo warm from top to bottom.
TEXT = (248, 244, 232)
RING = (24, 20, 28)
LOGO_TOP = (255, 236, 170)
LOGO_BOTTOM = (232, 128, 64)


def load_config() -> dict:
    with open(CONFIG, encoding="utf-8") as f:
        return json.load(f)


def game_name() -> str:
    with open(os.path.join(ROOT, "project.godot"), encoding="utf-8") as f:
        m = re.search(r'^config/name="(.*)"', f.read(), re.M)
    return m.group(1) if m else "Cloeverden"


# --- Rendering the shots ------------------------------------------------------------------

def _run_godot(out: str, size: tuple, fps: int, names: list, tag: str) -> None:
    godot = os.environ.get("GODOT", "godot")
    os.makedirs(out, exist_ok=True)
    env = dict(os.environ, XDG_DATA_HOME=os.path.join(tempfile.gettempdir(), "promo-xdg-" + tag))
    w, h = size
    cmd = ["timeout", "5400", "xvfb-run", "-a", "-s", f"-screen 0 {w}x{h}x24", godot, "--path", ROOT,
           "--rendering-driver", "opengl3", "--resolution", f"{w}x{h}", "--fixed-fps", str(fps),
           "--script", "res://tools/shot.gd", "--", out, *names, "--lang", "en"]
    with open(os.path.join(out, f"godot-{tag}.log"), "w") as log:
        subprocess.run(cmd, stdout=log, stderr=subprocess.STDOUT, env=env, check=False)


def key_art_size(cfg: dict, kind: str) -> tuple:
    """The key art's shot is rendered taller than the picture and its top cut out, so the
    player (in the middle of the render) stands low in it, at `key_art_player` of its height
    from the top: what stands north of them (a house, trees) shows under the title."""
    w, h = SIZES[kind]
    return w, max(h, round(2 * h * cfg.get("key_art_player", {}).get(kind, 0.5)))


def shoot(frames: str) -> None:
    cfg = load_config()
    stills = cfg["screenshots"]
    clips = [s["shot"] for s in cfg["teaser"]]
    jobs = []
    for kind in SIZES:
        jobs.append((os.path.join(frames, kind), key_art_size(cfg, kind), cfg["fps"], [cfg["key_art"]], f"{kind}-art"))
    for kind, size in SIZES.items():
        for group in (stills, clips):
            fps = cfg["fps"]
            # A shot of the test world (ground-*) takes its whole run there: those go apart.
            for test_world in (False, True):
                names = sorted({n for n in group if n.startswith("ground-") == test_world})
                if names:
                    tag = f"{kind}-{'c' if group is clips else 's'}-{'g' if test_world else 'w'}"
                    jobs.append((os.path.join(frames, kind), size, fps, names, tag))
    jobs.append((os.path.join(frames, "loops"), LOOP_SIZE, cfg["loop_fps"], cfg["loops"], "loops"))
    with ThreadPoolExecutor(max_workers=4) as pool:
        for job in jobs:
            pool.submit(_run_godot, *job)


# --- Text ---------------------------------------------------------------------------------

def _text_mask(text: str) -> Image.Image:
    """The text in the pixel font at its own size (8 px a letter), 1 bit, with a pixel round it."""
    font = ImageFont.truetype(FONT, 8)
    box = font.getbbox(text)
    img = Image.new("L", (box[2] + 4, 12), 0)
    ImageDraw.Draw(img).text((2, 2), text, font=font, fill=255)
    return img.point(lambda v: 255 if v > 127 else 0)


def text_layer(text: str, scale: int, top=TEXT, bottom=None) -> Image.Image:
    """The text at `scale` screen pixels a font pixel: filled (a gradient from `top` to `bottom`),
    ringed dark one font pixel round, with a shadow a font pixel down and right."""
    mask = _text_mask(text)
    ring = mask.filter(ImageFilter.MaxFilter(3))
    w, h = mask.size
    out = Image.new("RGBA", (w + 1, h + 1), (0, 0, 0, 0))
    shadow = Image.new("RGBA", (w, h), RING + (110,))
    out.paste(shadow, (1, 1), ring)
    out.paste(Image.new("RGBA", (w, h), RING + (255,)), (0, 0), ring)
    fill = Image.new("RGBA", (w, h))
    bottom = bottom or top
    rows = [y for y in range(h) if any(mask.getpixel((x, y)) for x in range(w))]
    y0, y1 = (rows[0], rows[-1]) if rows else (0, h - 1)
    for y in range(h):
        t = 0.0 if y1 == y0 else min(1.0, max(0.0, (y - y0) / (y1 - y0)))
        c = tuple(round(a + (b - a) * t) for a, b in zip(top, bottom))
        ImageDraw.Draw(fill).line([(0, y), (w, y)], fill=c + (255,))
    out.paste(fill, (0, 0), mask)
    return out.resize((out.width * scale, out.height * scale), Image.NEAREST)


def fit_scale(text: str, width: int, share: float, most: int) -> int:
    return max(1, min(most, int(width * share) // ((len(text) * 8) + 5)))


def text_block(text: str, width: int, share: float, most: int, top=TEXT) -> Image.Image:
    """The text as one line, or broken in two when one line would be under `most` pixels a
    font pixel (a portrait screen): after a colon, else after the comma or full stop nearest
    its middle."""
    scale = fit_scale(text, width, share, most)
    commas = [i for i, c in enumerate(text[:-1]) if c == ":" and text[i + 1] == " "] \
        or [i for i, c in enumerate(text[:-1]) if c in ",." and text[i + 1] == " "]
    if scale >= most or not commas:
        return text_layer(text, scale, top)
    cut = min(commas, key=lambda i: abs(i - len(text) / 2))
    parts = [text[:cut + 1].strip(), text[cut + 1:].strip()]
    scale = min(fit_scale(p, width, share, most) for p in parts)
    layers = [text_layer(p, scale, top) for p in parts]
    out = Image.new("RGBA", (max(x.width for x in layers), sum(x.height for x in layers)), (0, 0, 0, 0))
    y = 0
    for x in layers:
        out.alpha_composite(x, ((out.width - x.width) // 2, y))
        y += x.height
    return out


def put(frame: Image.Image, layer: Image.Image, cx: float, cy: float, alpha: float) -> None:
    if alpha <= 0.0:
        return
    if alpha < 1.0:
        layer = layer.copy()
        layer.putalpha(layer.getchannel("A").point(lambda v: int(v * alpha)))
    frame.alpha_composite(layer, (int(cx - layer.width / 2), int(cy - layer.height / 2)))


def ease(t: float, a: float, b: float, fade: float = 0.4) -> float:
    """1 between `a` and `b`, fading in and out over `fade` seconds."""
    if t < a or t > b:
        return 0.0
    return min(1.0, (t - a) / fade, (b - t) / fade)


# --- The teaser -----------------------------------------------------------------------------

def clip_frames(folder: str, shot: str) -> list:
    pat = re.compile(re.escape(shot) + r"-b(\d+)\.png$")
    found = sorted((int(m.group(1)), f) for f in os.listdir(folder) if (m := pat.match(f)))
    if not found:
        raise SystemExit(f"no frames of {shot} in {folder}")
    return [os.path.join(folder, f) for _, f in found]


def _trim_quiet(piece, rate: int, ch: int):
    """A piece without the quiet at its two ends (its last notes dying away, a breath before the first): the music
    goes on without a gap where one piece gives way to the next. Quiet is a tenth of a second under 8% of the
    piece's loudest; a quarter of a second of it is kept at each end for the crossfade."""
    step = max(1, rate // 10) * ch
    loud = max((abs(x) for x in piece), default=0)
    if loud == 0:
        return piece
    level = [max(abs(x) for x in piece[i:i + step]) for i in range(0, len(piece), step)]
    heard = [i for i, v in enumerate(level) if v > 0.08 * loud]
    if not heard:
        return piece
    keep = int(0.25 * rate) * ch
    a = max(0, heard[0] * step - keep)
    b = min(len(piece), (heard[-1] + 1) * step + keep)
    return piece[a:b]


def music_wav(cfg: dict, seconds: float, out: str, frames: str) -> str:
    """The theme from tools/music_preview.gd, cut to the teaser and faded: a `score` written for the video
    (a res path, played whole), or the theme's pieces of `seeds` one after another (each piece is some 25-35 s, its quiet ends cut off), each next one coming in over the
    last `join` seconds of the one before, so the music never stops between them."""
    import array
    m = cfg["music"]
    rate = width = ch = 0
    data = array.array("h")
    if m.get("score"):
        # A piece written out for this video (music_preview.gd --score): played whole, from its start.
        src = os.path.join(frames, "music", os.path.basename(m["score"]).replace(".yaml", ".wav"))
        os.makedirs(os.path.dirname(src), exist_ok=True)
        godot = os.environ.get("GODOT", "godot")
        subprocess.run(["timeout", "600", godot, "--headless", "--path", ROOT, "--script", "res://tools/music_preview.gd",
                        "--", "--score", "res://" + m["score"], src],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
        with wave.open(src) as w:
            rate, width, ch = w.getframerate(), w.getsampwidth(), w.getnchannels()
            data = array.array("h", w.readframes(w.getnframes()))
    for seed in ([] if m.get("score") else m.get("seeds", [1])):
        src = os.path.join(frames, "music", f"s{seed}", m["theme"] + ".wav")
        if not os.path.exists(src):
            godot = os.environ.get("GODOT", "godot")
            subprocess.run(["timeout", "600", godot, "--headless", "--path", ROOT, "--script",
                            "res://tools/music_preview.gd", "--", os.path.dirname(src), str(seed), m["theme"]],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
        with wave.open(src) as w:
            rate, width, ch = w.getframerate(), w.getsampwidth(), w.getnchannels()
            piece = array.array("h", w.readframes(w.getnframes()))
        piece = _trim_quiet(piece, rate, ch)
        k = min(len(data), len(piece), int(m.get("join", 3.0) * rate) * ch)
        for i in range(k):
            # The piece before fades out as this one comes in.
            j = len(data) - k + i
            data[j] = max(-32768, min(32767, int(data[j] * (1.0 - i / k) + piece[i] * (i / k))))
        data.extend(piece[k:])
    start = int(m["from"] * rate) * ch
    data = data[start:start + int(seconds * rate) * ch]
    a = data
    total = len(a) // ch
    for i in range(total):
        t = i / rate
        g = min(1.0, t / m["fade_in"], (seconds - t) / m["fade_out"]) if t < seconds else 0.0
        for c in range(ch):
            a[i * ch + c] = int(a[i * ch + c] * max(0.0, g))
    with wave.open(out, "wb") as w:
        w.setnchannels(ch)
        w.setsampwidth(width)
        w.setframerate(rate)
        w.writeframes(a.tobytes())
    return out


def teaser(frames: str, kind: str, out: str) -> None:
    """The teaser of promo.json's `teaser`, `titles` and `end`."""
    cfg = load_config()
    fps, fade = cfg["fps"], cfg["fade"]
    w, h = SIZES[kind]
    folder = os.path.join(frames, kind)
    scenes = []
    start = 0.0
    for s in cfg["teaser"]:
        scenes.append((start, s["seconds"], clip_frames(folder, s["shot"])))
        start += s["seconds"] - fade
    total = start + fade
    name = game_name()
    titles = [(t, text_layer(t["text"], fit_scale(t["text"], w, 0.9, 4))) for t in cfg["titles"]]
    end = cfg["end"]
    logo = text_layer(name.upper(), fit_scale(name, w, 0.72, 12), LOGO_TOP, LOGO_BOTTOM)
    sub = text_block(end["subtitle"], w, 0.9, 3 if kind == "16x9" else 4)
    platforms = text_block(end["platforms"], w, 0.9, 3) if end.get("platforms") else None
    link = text_layer(end["link"], fit_scale(end["link"], w, 0.9, 3), (255, 226, 160)) if end.get("link") else None
    wav = music_wav(cfg, total, out + ".wav", frames)
    enc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24",
                            "-s", f"{w}x{h}", "-r", str(fps), "-i", "-", "-i", wav, "-c:v", "libx264",
                            "-preset", "slow", "-crf", str(cfg.get("crf", 19)), "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "160k",
                            "-shortest", "-movflags", "+faststart", out], stdin=subprocess.PIPE)
    cache = {}

    def frame_of(paths: list, i: int) -> Image.Image:
        p = paths[min(i, len(paths) - 1)]
        if p not in cache:
            if len(cache) > 8:
                cache.clear()
            cache[p] = Image.open(p).convert("RGB").resize((w, h), Image.NEAREST)
        return cache[p]

    for f in range(int(round(total * fps))):
        t = f / fps
        img = None
        for s0, dur, paths in scenes:
            # In whole frames: (t - s0) * fps came out a hair under a whole number in some scenes, so
            # every other frame of their clips showed twice (a stutter).
            f0 = int(round(s0 * fps))
            if f0 <= f < f0 + int(round(dur * fps)):
                cur = frame_of(paths, f - f0)
                if img is None:
                    img = cur
                else:
                    img = Image.blend(img, cur, min(1.0, (t - s0) / fade))
        img = img.convert("RGBA")
        y_title = h * (0.82 if kind == "16x9" else 0.78)
        for t_cfg, layer in titles:
            put(img, layer, w / 2, y_title, ease(t, t_cfg["from"], t_cfg["to"]))
        if t >= end["from"]:
            k = min(1.0, (t - end["from"]) / 0.8)
            img = Image.blend(img, Image.new("RGBA", (w, h), (12, 10, 18, 255)), 0.45 * k)
            # Over the top of the picture: the player stays in its middle, below.
            logo_y = h * (0.15 if kind == "16x9" else 0.28)
            put(img, logo, w / 2, logo_y, k)
            sub_y = logo_y + logo.height * 0.6 + sub.height / 2 + 12
            put(img, sub, w / 2, sub_y, min(1.0, max(0.0, (t - end["from"] - 0.5) / 0.6)))
            below = sub_y + sub.height / 2
            if platforms is not None:
                plat_y = below + platforms.height / 2 + 18
                put(img, platforms, w / 2, plat_y, min(1.0, max(0.0, (t - end["from"] - 0.9) / 0.6)))
                below = plat_y + platforms.height / 2
            if link is not None:
                put(img, link, w / 2, below + link.height, min(1.0, max(0.0, (t - end["from"] - 1.2) / 0.6)))
        enc.stdin.write(img.convert("RGB").tobytes())
    enc.stdin.close()
    enc.wait()
    os.remove(wav)


# --- Stills, key art, loops ---------------------------------------------------------------

def stills(frames: str, out: str) -> None:
    cfg = load_config()
    for kind in SIZES:
        for i, shot in enumerate(cfg["screenshots"]):
            src = os.path.join(frames, kind, shot + ".png")
            dst = os.path.join(out, "screenshots", f"{i + 1:02d}-{shot.replace('ground-', '').replace('promo-', '')}-{kind}.png")
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            Image.open(src).convert("RGB").save(dst)


def key_art(frames: str, out: str, shot: str = "") -> None:
    """The key art: the game's name and its slogan over the still `shot` (promo.json `key_art`
    by default); another shot's art is named after it, to set several side by side."""
    cfg = load_config()
    name = game_name()
    suffix = "-" + shot if shot else ""
    shot = shot or cfg["key_art"]
    for kind, (w, h) in SIZES.items():
        # The top of a taller render (key_art_size).
        img = Image.open(os.path.join(frames, kind, shot + ".png")).convert("RGBA").crop((0, 0, w, h))
        # A soft dark band behind the name, so it reads on any picture.
        band = Image.new("L", (w, h), 0)
        cy = h * (0.2 if kind == "16x9" else 0.26)
        for y in range(h):
            d = abs(y - cy) / (h * 0.22)
            band.paste(int(max(0.0, 1.0 - d * d) * 120), (0, y, w, y + 1))
        img = Image.composite(Image.new("RGBA", (w, h), (12, 10, 18, 255)), img, band)
        logo = text_layer(name.upper(), fit_scale(name, w, 0.72, 12), LOGO_TOP, LOGO_BOTTOM)
        put(img, logo, w / 2, cy, 1.0)
        sub = cfg["end"]["subtitle"]
        sub = text_block(sub, w, 0.9, 4)
        put(img, sub, w / 2, cy + logo.height * 0.6 + sub.height / 2 + 12, 1.0)
        os.makedirs(os.path.join(out, "key-art"), exist_ok=True)
        img.convert("RGB").save(os.path.join(out, "key-art", f"key-art{suffix}-{kind}.png"))
        if kind == "16x9" and not suffix:
            # The link preview of a shared page (1200×630).
            crop_h = int(w * 630 / 1200)
            top = max(0, int(cy - crop_h * 0.45))
            img.crop((0, top, w, top + crop_h)).resize((1200, 630), Image.LANCZOS).convert("RGB").save(
                os.path.join(out, "key-art", "link-preview-1200x630.png"))


def loops(frames: str, out: str) -> None:
    """Each loop's frames into a GIF that closes on itself: its last `k` frames fade into its first."""
    cfg = load_config()
    folder = os.path.join(frames, "loops")
    os.makedirs(os.path.join(out, "loops"), exist_ok=True)
    for shot in cfg["loops"]:
        f = [Image.open(p).convert("RGB") for p in clip_frames(folder, shot)]
        k = max(1, len(f) // 6)
        seq = f[k:len(f) - k] + [Image.blend(f[len(f) - k + j], f[j], (j + 1) / k) for j in range(k)]
        with tempfile.TemporaryDirectory() as tmp:
            for i, im in enumerate(seq):
                im.save(os.path.join(tmp, f"{i:03d}.png"))
            gif = os.path.join(out, "loops", shot.replace("promo-gif-", "") + ".gif")
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", str(cfg["loop_fps"]), "-i",
                            os.path.join(tmp, "%03d.png"), "-vf",
                            "split[a][b];[a]palettegen=stats_mode=full[p];[b][p]paletteuse=dither=none",
                            "-loop", "0", gif], check=True)


def build(frames: str, out: str) -> None:
    os.makedirs(out, exist_ok=True)
    for kind in SIZES:
        teaser(frames, kind, os.path.join(out, f"teaser-{kind}.mp4"))
    stills(frames, out)
    key_art(frames, out)
    loops(frames, out)


if __name__ == "__main__":
    if len(sys.argv) >= 3 and sys.argv[1] == "shoot":
        shoot(sys.argv[2])
    elif len(sys.argv) >= 4 and sys.argv[1] == "build":
        build(sys.argv[2], sys.argv[3])
    elif len(sys.argv) >= 4 and sys.argv[1] in ("teaser", "stills", "key_art", "loops"):
        # One part: teaser <frames> <16x9|9x16> <out.mp4>; the others <frames> <out dir>.
        globals()[sys.argv[1]](*sys.argv[2:])
    else:
        print(__doc__)
        sys.exit(1)
