#!/usr/bin/env python3
"""Puts a finished video into docs/media/weeks/ for the README: its poster and a copy light enough for the repository.

    python3 tools/promo/week_media.py <video.mp4> <name> "<title>" <second> [<second> ...]

Writes <name>.jpg and <name>.mp4 there and prints the line that shows them, for the week they belong to in
docs/WEEKLY_NEWS.md (tools/readme_news.py reads it). The poster is the video's frame at that second, or several
frames side by side (four for a video of the whole week), over a band with a play mark and the title: at most
SHORT letters over one frame. The copy keeps the video's size and drops only what the eye does not see: some
4-5 MB for half a minute. Needs Pillow and ffmpeg.
"""

import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import readme_news as readme  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FONT = os.path.join(ROOT, "assets", "fonts", "PressStart2P.ttf")
# A frame on the poster: three times what it takes on the page (readme_news.SCENE), a phone's own pixels.
PIXEL = 3
SIZE = (readme.SCENE * PIXEL, readme.SCENE * PIXEL * 16 // 9)
GAP = 4
SHORT = 11
QUALITY = 82  # the poster's JPEG
CRF = 32  # the copy's x264: even squares of the game's pixels stay clean at it
# The interface's colours (src/client/common/ui_style.gd): INK, ACCENT, PANEL, EDGE.
INK, ACCENT, PANEL, EDGE = (243, 231, 204), (233, 180, 76), (42, 32, 25, 235), (15, 10, 6)


def frame(video: str, second: float) -> Image.Image:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", str(second), "-i", video, "-frames:v", "1", "-vf",
                          "scale=%d:%d:flags=lanczos" % SIZE, "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
                         capture_output=True, check=True).stdout
    return Image.frombytes("RGB", SIZE, raw)


def poster(video: str, title: str, seconds: list) -> Image.Image:
    with ThreadPoolExecutor() as pool:
        frames = list(pool.map(lambda s: frame(video, s), seconds))
    w, h = SIZE
    img = Image.new("RGB", (len(frames) * (w + GAP) - GAP, h), EDGE)
    for i, f in enumerate(frames):
        img.paste(f, (i * (w + GAP), 0))
    size = 8 * PIXEL
    band = Image.new("RGBA", (img.width, 2 * size), PANEL)
    img.paste(band, (0, h - band.height), band)
    draw = ImageDraw.Draw(img)
    draw.fontmode = "1"
    draw.rectangle([0, h - band.height, img.width, h - band.height + PIXEL - 1], fill=EDGE)
    font = ImageFont.truetype(FONT, size)
    mark = [2, 4, 6, 7, 6, 4, 2]  # the play mark's rows, in the font's pixels
    x = (img.width - (max(mark) + 4) * PIXEL - round(font.getlength(title)) + PIXEL) // 2
    y = h - band.height + (band.height - size) // 2 + PIXEL // 2
    for i, n in enumerate(mark):
        draw.rectangle([x, y + i * PIXEL, x + n * PIXEL - 1, y + (i + 1) * PIXEL - 1], fill=ACCENT)
    draw.text((x + (max(mark) + 4) * PIXEL, y), title, font=font, fill=INK)
    return img


def main(args: list) -> None:
    if len(args) < 4:
        sys.exit(__doc__)
    video, name, title, seconds = args[0], args[1], args[2], [float(s) for s in args[3:]]
    if len(title) > SHORT * len(seconds):
        sys.exit("«%s» does not fit under the picture: %d letters at most" % (title, SHORT * len(seconds)))
    out = os.path.join(ROOT, readme.WEEK_DIR, name)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    poster(video, title, seconds).save(out + ".jpg", quality=QUALITY, progressive=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", video, "-c:v", "libx264", "-preset", "slow", "-crf", str(CRF),
                    "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "96k", "-movflags", "+faststart", out + ".mp4"], check=True)
    print("%s.jpg %d KB, .mp4 %.1f MB; the line for docs/WEEKLY_NEWS.md:" % (
        name, os.path.getsize(out + ".jpg") // 1024, os.path.getsize(out + ".mp4") / 1048576))
    print(readme.video_line(title, name))


if __name__ == "__main__":
    main(sys.argv[1:])
