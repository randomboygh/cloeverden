"""mix.py <out.mp4> <scene>...: the frames of the scenes one after another with the taps as rings and the logged sounds at their
frames, by their loudness, distance and side, as the game plays them (sound_base.gd); under them the loops of the scene."""
import glob, os, re, subprocess, sys, wave
import numpy as np
from PIL import Image, ImageDraw

ROOT = "/home/user/cloeverden"
RATE = 44100
FPS = 30
LOOPS = {"f-geese": [("wind", 0.05), ("water", 0.05)], "f-rise": [("wind", 0.05), ("water", 0.05)], "f-cranes": [("wind", 0.07)], "f-swans": [("wind", 0.05), ("water", 0.05)], "f-night": [("wind", 0.05), ("fire", 0.10)]}
FULL = 3.0


def load(path):
    w = wave.open(path)
    n, ch, width, rate = w.getnframes(), w.getnchannels(), w.getsampwidth(), w.getframerate()
    a = np.frombuffer(w.readframes(n), dtype=np.int16 if width == 2 else np.uint8).astype(np.float32)
    a = a / 32768.0 if width == 2 else (a - 128.0) / 128.0
    return a.reshape(-1, ch).mean(axis=1), rate


def files(sound):
    name = sound.split(":")[-1]
    found = sorted(glob.glob(f"{ROOT}/content/**/sounds/{name}_[0-9]*.wav", recursive=True))
    return found or glob.glob(f"{ROOT}/content/**/sounds/{name}.wav", recursive=True)


def scene(name, extra):
    log = open(f"/tmp/w/film_out/{name}.log", encoding="utf-8").read().splitlines()
    began = next(int(l.split()[1]) for l in log if l.startswith("BEGAN"))
    n = len(glob.glob(f"/tmp/w/film_out/{name}/*.jpg"))
    mix = np.zeros((int((n / FPS + 2.0) * RATE), 2), np.float32)
    for l in log:
        if not l.startswith("SOUND"):
            continue
        _, frame, sound, variant, db, pitch, dist, dx, bus = l.split()
        if sound == "sounds:discovery":     # the book's chime at a beast first seen: a new character in each scene
            continue
        at = (int(frame) - began) / FPS
        if at < 0 or at > n / FPS:
            continue
        list_ = files(sound)
        if not list_:
            print("no file for", sound)
            continue
        a, rate = load(list_[int(variant) % len(list_)])
        step = float(pitch) * rate / RATE
        a = np.interp(np.arange(0, len(a) - 1, step), np.arange(len(a)), a)
        d = max(float(dist), 0.01)
        gain = 10 ** (float(db) / 20) * min(1.41, FULL / d if d > 0.02 else 1.0)
        side = float(np.clip(float(dx) / max(d, 2.0), -1, 1)) * 0.6
        i = int(at * RATE)
        a = a[: len(mix) - i]
        mix[i:i + len(a), 0] += a * gain * min(1.0, 1.0 - side)
        mix[i:i + len(a), 1] += a * gain * min(1.0, 1.0 + side)
        print(f"{name} {at:5.2f}s {sound} {gain:.2f}")
    for sound, level in LOOPS[name]:
        a, rate = load(files("sounds:" + sound)[0])
        a = np.interp(np.arange(0, len(a) - 1, rate / RATE), np.arange(len(a)), a)
        a = np.tile(a, int(np.ceil(len(mix) / len(a))))[: len(mix)] * level
        mix += a[:, None]
    taps = [tuple(int(v) for v in l.split()[1:4]) for l in log if l.startswith("TAP")]
    return n, mix, taps


def ring(path, taps, frame, out):
    img = Image.open(path)
    near = [(x, y, frame - f) for f, x, y in taps if 0 <= frame - f < 14]
    if near:
        img = img.convert("RGB")
        over = Image.new("RGBA", img.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(over)
        for x, y, age in near:
            r = 34 + age * 4
            alpha = int(230 * (1 - age / 14))
            d.ellipse([x - r, y - r, x + r, y + r], outline=(255, 255, 255, alpha), width=9)
            if age < 7:
                d.ellipse([x - 22, y - 22, x + 22, y + 22], fill=(255, 255, 255, int(150 * (1 - age / 7))))
        img = Image.alpha_composite(img.convert("RGBA"), over).convert("RGB")
        img.save(out, quality=94)
    else:
        if os.path.lexists(out):
            os.remove(out)
        os.symlink(path, out)


out = sys.argv[1]
names = sys.argv[2:]
os.makedirs("/tmp/w/film_out/all", exist_ok=True)
for f in glob.glob("/tmp/w/film_out/all/*.jpg"):
    os.remove(f)
total = 0
tracks = []
cuts = []
for name in names:
    n, mix, taps = scene(name, None)
    for i in range(n):
        ring(f"/tmp/w/film_out/{name}/{i:04d}.jpg", taps, i, f"/tmp/w/film_out/all/{total + i:05d}.jpg")
    tracks.append((total, mix))
    total += n
    cuts.append(total)
track = np.zeros((int((total / FPS) * RATE) + 3 * RATE, 2), np.float32)
for start, mix in tracks:
    i = int(start / FPS * RATE)
    fade = int(0.25 * RATE)
    m = mix.copy()
    m[:fade] *= np.linspace(0, 1, fade)[:, None]
    j = min(len(track) - i, len(m))
    track[i:i + j] += m[:j]
track = track[: int(total / FPS * RATE)]
peak = float(np.abs(track).max())
track *= 0.7 / peak
end = int(0.5 * RATE)
track[-end:] *= np.linspace(1, 0, end)[:, None]
w = wave.open("/tmp/w/film_out/all.wav", "wb")
w.setnchannels(2); w.setsampwidth(2); w.setframerate(RATE)
w.writeframes((np.clip(track, -1, 1) * 32767).astype(np.int16).tobytes())
w.close()
print("frames", total, "peak before", peak)
fades = "".join(f",fade=t=out:st={c / FPS - 0.3:.3f}:d=0.3:enable='between(t,{c / FPS - 0.3:.3f},{c / FPS:.3f})',fade=t=in:st={c / FPS:.3f}:d=0.3:enable='between(t,{c / FPS:.3f},{c / FPS + 0.3:.3f})'" for c in cuts[:-1])
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", str(FPS), "-i", "/tmp/w/film_out/all/%05d.jpg", "-i", "/tmp/w/film_out/all.wav",
    "-vf", "format=yuv420p" + fades, "-c:v", "libx264", "-preset", "medium", "-crf", "23", "-c:a", "aac", "-b:a", "160k", "-movflags", "+faststart", "-shortest", out], check=True)
print(out, os.path.getsize(out) / 1e6, "MB")
