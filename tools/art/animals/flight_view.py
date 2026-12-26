"""Birds in the air as the game's view sees them (flight_birds.py: their bodies): ellipsoids and flat wings turned to a side
and laid on the picture the way the game lays its world (what is a pixel higher is drawn a pixel up the screen), then taken
down to letters: a pixel is the letter most of its rays hit, a lone one takes its neighbours', the dark outline goes round.
"""
from math import cos, pi, sin

import numpy as np
from PIL import Image

from flock_kit import tone

# The rays a pixel, each way, and the canvas a bird is worked out on.
RAYS = 5
SIZE = 64
LIGHT = np.array([-0.35, 0.8, 0.49])
LIGHT = LIGHT / np.linalg.norm(LIGHT)
EMPTY = ord(".")
# A small thing's letter weighs more, or it would be lost among its neighbours'.
WEIGHT = {"e": 2.0, "o": 1.5, "W": 1.1, "O": 1.6}


class Scene:
    """What a bird is built of, in its own axes (forward, right, up); `yaw` 0 flies to the right of the screen, a quarter
    down it. `plan`: seen from right above, for its shadow."""

    def __init__(self, yaw, pitch=0.0, size=1.0, off=(0.0, 0.0), plan=False):
        self.size, self.off, self.plan = size, off, plan
        self.stamps = []
        self.f = np.array([cos(yaw), 0, sin(yaw)])
        self.r = np.array([-sin(yaw), 0, cos(yaw)])
        self.u = np.array([0, 1.0, 0])
        if pitch:
            f, u = self.f, self.u
            self.f = f * cos(pitch) + u * sin(pitch)
            self.u = u * cos(pitch) - f * sin(pitch)
        self.n = SIZE * RAYS
        grid = (np.arange(self.n) + 0.5) / RAYS - SIZE / 2
        self.gx, self.gy = grid - off[0], grid - off[1]
        self.depth = np.full((self.n, self.n), -1e9)
        self.letter = np.zeros((self.n, self.n), dtype=np.uint8)
        # A ray: the points (x, t, y + t); t grows towards the eye.
        self.d = np.array([0, 1.0, 0.0]) if plan else np.array([0, 1.0, 1.0])

    def world(self, p):
        return (self.f * p[0] + self.r * p[1] + self.u * p[2]) * self.size

    def at(self, p):
        """Where the bird's own point falls on the picture, and how near the eye it is."""
        q = self.world(p)
        y = q[2] - (0 if self.plan else q[1])
        return q[0] + self.off[0] + SIZE / 2, y + self.off[1] + SIZE / 2, q[1]

    def stamp(self, p, letter):
        """A pixel put on where the point is seen: an eye."""
        self.stamps.append((p, letter))

    def _box(self, points, more):
        x = [p[0] + self.off[0] for p in points]
        y = [p[2] - (0 if self.plan else p[1]) + self.off[1] for p in points]

        def ray(v):
            return int(np.clip((v + SIZE / 2) * RAYS, 0, self.n))
        return ray(min(x) - more), ray(max(x) + more) + 1, ray(min(y) - more), ray(max(y) + more) + 1

    def _rays(self, b):
        x, y = np.meshgrid(self.gx[b[0]:b[1]], self.gy[b[2]:b[3]])
        return np.stack([x, np.zeros_like(x), y], -1)

    def _put(self, b, hit, t, letters):
        depth = self.depth[b[2]:b[3], b[0]:b[1]]
        near = hit & (t > depth)
        depth[near] = t[near]
        self.letter[b[2]:b[3], b[0]:b[1]][near] = ord(letters) if isinstance(letters, str) else letters[near]

    def ball(self, centre, half, paint):
        """An ellipsoid with half axes along (forward, right, up); `paint`: a letter, or one that gives them by the bird's own
        points and the way the surface looks there."""
        half = [v * self.size for v in half]
        c = self.world(centre)
        b = self._box([c], max(half) * 1.5)
        if b[1] - b[0] < 2 or b[3] - b[2] < 2:
            return
        start = self._rays(b)
        m = np.stack([self.f / half[0], self.r / half[1], self.u / half[2]])
        o, d = (start - c) @ m.T, m @ self.d
        aa, bb, cc = d @ d, o @ d, (o * o).sum(-1) - 1
        root = bb * bb - aa * cc
        hit = root > 0
        t = np.where(hit, (-bb + np.sqrt(np.maximum(root, 0))) / aa, 0)
        if not callable(paint):
            self._put(b, hit, t, paint)
            return
        normal = (o + t[..., None] * d) @ m
        normal /= np.maximum(np.linalg.norm(normal, axis=-1, keepdims=True), 1e-9)
        self._put(b, hit, t, paint(self._own(start + t[..., None] * self.d), normal))

    def rod(self, a, b, thick, thin, paint, n=14):
        """A neck, a beak, a leg: balls along a line."""
        a, b = np.array(a, float), np.array(b, float)
        for i in range(n):
            k = i / (n - 1)
            self.ball(a + (b - a) * k, [thick + (thin - thick) * k] * 3, paint)

    def sheet(self, points, paint, lift=0.0):
        """A flat piece: a fan of triangles over the bird's own points; paint(own point, seen from above, its light)."""
        ps = [self.world(p) for p in points]
        b = self._box(ps, 0.5)
        if b[1] - b[0] < 2 or b[3] - b[2] < 2:
            return
        o = self._rays(b)
        for p0, p1, p2 in zip([ps[0]] * len(ps), ps[1:], ps[2:]):
            normal = np.cross(p1 - p0, p2 - p0)
            den, length = normal @ self.d, np.linalg.norm(normal)
            if length < 1e-6 or abs(den) < 1e-6:
                continue
            t = ((p0 - o) @ normal) / den
            q = o + t[..., None] * self.d
            hit = np.ones(t.shape, bool)
            for a, c in ((p0, p1), (p1, p2), (p2, p0)):
                hit &= (np.cross(c - a, q - a) @ normal) >= 0
            if hit.any():
                light = float(normal / length * (1 if den > 0 else -1) @ LIGHT)
                self._put(b, hit, t + lift, paint(self._own(q), bool(den * (normal @ self.u) > 0), light) if callable(paint) else paint)

    def _own(self, q):
        return np.stack([q @ self.f, q @ self.r, q @ self.u], -1) / self.size


def letters(scene, outlined=True):
    """The scene in letters."""
    n = SIZE
    rays = scene.letter.reshape(n, RAYS, n, RAYS).transpose(0, 2, 1, 3).reshape(n, n, RAYS * RAYS)
    out = np.full((n, n), EMPTY, np.uint8)
    best = np.zeros((n, n))
    kept = (rays > 0).mean(-1) >= 0.5
    for c in np.unique(rays):
        if c == 0:
            continue
        weight = WEIGHT.get(chr(c), 1.0)
        share = (rays == c).mean(-1) * weight
        up = share > best
        best[up] = share[up]
        out[up] = c
        if weight > 1.4:
            kept |= share >= 0.62
    out[~kept] = EMPTY
    out = _clean(out)
    if outlined:
        _stamp(out, scene)
        out = _outline(out)
    return out


def _stamp(a, scene):
    """The pixels put on (eyes) that are in sight."""
    for p, letter in scene.stamps:
        x, y, t = scene.at(p)
        i, j = int(np.floor(x)), int(np.floor(y))
        if 0 <= i < SIZE and 0 <= j < SIZE and a[j, i] != EMPTY \
                and scene.depth[int(y * RAYS), int(x * RAYS)] <= t + 1.3 * scene.size:
            a[j, i] = ord(letter)


def _beside(a):
    p = np.pad(a, 1, constant_values=EMPTY)
    return np.stack([p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]])


def _clean(a, keep=b"eo"):
    """A lone pixel of a letter among others takes its neighbours'; one that sticks out as a hair goes."""
    for _ in range(2):
        beside = _beside(a)
        out = a.copy()
        for y, x in np.argwhere((a != EMPTY) & ((beside == a).sum(0) == 0)):
            if a[y, x] in keep:
                continue
            near = [c for c in beside[:, y, x] if c != EMPTY and c not in keep]
            if not near:
                out[y, x] = EMPTY
                continue
            c = max(set(near), key=near.count)
            if near.count(c) >= 2:
                out[y, x] = c
        joined = (_beside(out) != EMPTY).sum(0)
        for y, x in np.argwhere((out != EMPTY) & (joined <= 1)):
            if out[y, x] not in keep:
                out[y, x] = EMPTY
        a = out
    return a


def _outline(a):
    out = a.copy()
    out[(a == EMPTY) & (_beside(a) != EMPTY).any(0)] = ord("k")
    return out


def picture(a, palette):
    im = np.zeros(a.shape + (4,), np.uint8)
    for c in np.unique(a):
        if c != EMPTY:
            im[a == c] = tone(palette[chr(c)], chr(c))
    return Image.fromarray(im, "RGBA")


# The ways a bird goes on the screen, a row each: right, down right, down, up right, up (the others are these mirrored).
WAYS = [0, pi / 4, pi / 2, -pi / 4, -pi / 2]
