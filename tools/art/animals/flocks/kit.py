"""The kit the birds of the flocks are put together with on the ground: parts of letters laid on a canvas, a dark pixel round
the whole bird but for its legs."""
from PIL import Image
SHADE = 0.8
LEGS = set("rR")
def tone(v, c):
    k = 1.0 if c in "ke" else 0.9 if c in "oOrR" else SHADE
    return tuple(round(int(v[i:i + 2], 16) * k) for i in (1, 3, 5)) + (255,)
def rows(t):
    r = t.strip("\n").split("\n"); w = max(map(len, r)); return [x.ljust(w, ".") for x in r]
def mir(half): return [r + r[-2::-1] for r in half]
class Page:
    """A frame `w` by `h`; the feet stand on row `ground`."""
    def __init__(s, w, h): s.w, s.h = w, h; s.c = [["."] * w for _ in range(h)]
    def lay(s, x, y, part, over=None):
        for j, r in enumerate(part):
            for i, ch in enumerate(r):
                if ch != "." and 0 <= y + j < s.h and 0 <= x + i < s.w: s.c[y + j][x + i] = ch
        return s
    def edge(s):
        out = [r[:] for r in s.c]
        for y in range(s.h):
            for x in range(s.w):
                if s.c[y][x] == "." and any(0 <= a < s.w and 0 <= b < s.h and s.c[b][a] != "." and s.c[b][a] not in LEGS
                                            for a, b in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))): out[y][x] = "k"
        s.c = out; return s
def picture(c, pal):
    im = Image.new("RGBA", (len(c[0]), len(c)))
    im.putdata([(0, 0, 0, 0) if ch == "." else tone(pal[ch], ch) for r in c for ch in r]); return im
def sheet(table, pal):
    w, h = table[0][0].w, table[0][0].h
    im = Image.new("RGBA", (w * len(table[0]), h * len(table)))
    for j, row in enumerate(table):
        for i, f in enumerate(row): im.paste(picture(f.c, pal), (i * w, j * h))
    return im
def show(im, path, k=6, bg=(108, 142, 72, 255), sun=1.37):
    b = Image.new("RGBA", im.size, bg); lit = im.copy(); lit.putdata([(min(255, int(r * sun)), min(255, int(g * sun)), min(255, int(bl * sun)), a) if max(r, g, bl) > 45 else (r, g, bl, a) for r, g, bl, a in im.getdata()])
    b.alpha_composite(lit); b.resize((b.width * k, b.height * k), Image.NEAREST).save(path)
