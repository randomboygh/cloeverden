"""Birds in flight, as the game's view sees them: a small body of ellipsoids and flat wings, turned to one of eight sides
and laid on the picture the way the game lays the world (a thing a pixel higher is drawn a pixel up the screen), then taken
down to letters."""
import numpy as np
from math import sin, cos, pi, radians
S = 5            # rays a pixel, each way
W = H = 64       # the canvas a bird is worked out on
LIGHT = np.array([-0.35, 0.8, 0.49]); LIGHT = LIGHT / np.linalg.norm(LIGHT)

def axes(yaw):
    """The bird's own axes (forward, right, up) in the world (x east, y up, z south); yaw 0 flies east, a quarter south."""
    return np.array([cos(yaw), 0, sin(yaw)]), np.array([-sin(yaw), 0, cos(yaw)]), np.array([0, 1.0, 0])

class Scene:
    def __init__(s, yaw, pitch=0.0, roll=0.0, size=1.0, off=(0.0, 0.0), plan=False):
        s.size = size; s.stamps = []
        s.f, s.r, s.u = axes(yaw)
        if pitch:
            f, u = s.f, s.u
            s.f = f * cos(pitch) + u * sin(pitch); s.u = u * cos(pitch) - f * sin(pitch)
        if roll:
            r, u = s.r, s.u
            s.r = r * cos(roll) + u * sin(roll); s.u = u * cos(roll) - r * sin(roll)
        s.n = W * S
        s.g = (np.arange(s.n) + 0.5) / S - W / 2
        s.depth = np.full((s.n, s.n), -1e9); s.letter = np.zeros((s.n, s.n), dtype=np.uint8); s.part = np.zeros((s.n, s.n), dtype=np.uint8)
        s.gx, s.gy = s.g - off[0], s.g - off[1]; s.off = off; s.plan = plan
        # a ray: the points (X, t, Y + t); t grows towards the eye (straight down for the shadow's `plan`)
        s.d = np.array([0, 1.0, 0.0]) if plan else np.array([0, 1.0, 1.0])

    def w(s, p):
        return (s.f * p[0] + s.r * p[1] + s.u * p[2]) * s.size

    def at(s, p):
        """Where the bird's own point falls on the picture, and how near the eye it is."""
        q = s.w(p); y = q[2] - (0 if s.plan else q[1])
        return q[0] + s.off[0] + W / 2, y + s.off[1] + H / 2, q[1]

    def stamp(s, p, c):
        """A pixel put on by hand where the point is seen: an eye."""
        s.stamps.append((p, c))

    def box(s, pts, m):
        X = [p[0] + s.off[0] for p in pts]; Y = [p[2] - (0 if s.plan else p[1]) + s.off[1] for p in pts]
        a = lambda v: int(np.clip((v + W / 2) * S, 0, s.n))
        return a(min(X) - m), a(max(X) + m) + 1, a(min(Y) - m), a(max(Y) + m) + 1

    def rays(s, b):
        X, Y = np.meshgrid(s.gx[b[0]:b[1]], s.gy[b[2]:b[3]])
        return np.stack([X, np.zeros_like(X), Y], -1)

    def put(s, b, hit, t, letters, part):
        D = s.depth[b[2]:b[3], b[0]:b[1]]; L = s.letter[b[2]:b[3], b[0]:b[1]]; P = s.part[b[2]:b[3], b[0]:b[1]]
        near = hit & (t > D)
        D[near] = t[near]; P[near] = part
        L[near] = ord(letters) if isinstance(letters, str) else letters[near]

    def ball(s, c, rad, paint, part, axis=None):
        """An ellipsoid at c with half axes along (forward, right, up), the first along `axis` where one is given."""
        F, R, U = s.f, s.r, s.u; rad = [v * s.size for v in rad]
        if axis is not None:
            a = s.w(axis); F = a / np.linalg.norm(a); R = np.cross(F, s.u)
            R = s.r if np.linalg.norm(R) < 1e-3 else R / np.linalg.norm(R)
            U = np.cross(R, F); U = -U if U @ s.u < 0 else U
        C = s.w(c); b = s.box([C], max(rad) * 1.5)
        if b[1] - b[0] < 2 or b[3] - b[2] < 2: return
        o3 = s.rays(b); q = o3 - C
        M = np.stack([F / rad[0], R / rad[1], U / rad[2]])
        o = q @ M.T; d = M @ s.d
        a = d @ d; bb = o @ d; e = (o * o).sum(-1) - 1
        D = bb * bb - a * e; hit = D > 0
        t = np.where(hit, (-bb + np.sqrt(np.maximum(D, 0))) / a, 0)
        loc = o + t[..., None] * d
        nrm = loc @ M; nrm /= np.maximum(np.linalg.norm(nrm, axis=-1, keepdims=True), 1e-9)
        own = o3 + t[..., None] * s.d
        own = np.stack([own @ s.f, own @ s.r, own @ s.u], -1) / s.size
        s.put(b, hit, t, paint(own, nrm) if callable(paint) else paint, part)

    def rod(s, a, b, r0, r1, paint, part, n=14):
        """A neck, a beak, a leg: balls along a line."""
        a, b = np.array(a, float), np.array(b, float)
        for i in range(n):
            k = i / (n - 1); r = r0 + (r1 - r0) * k
            s.ball(a + (b - a) * k, (r, r, r), paint, part)

    def sheet(s, pts, paint, part, lift=0.0):
        """A flat piece: a fan of triangles over the bird's own points; paint(own point, seen from above, light)."""
        P = [s.w(p) for p in pts]; bx = s.box(P, 0.5)
        if bx[1] - bx[0] < 2 or bx[3] - bx[2] < 2: return
        o = s.rays(bx)
        for i in range(1, len(P) - 1):
            a, b, c = P[0], P[i], P[i + 1]
            n = np.cross(b - a, c - a); den = n @ s.d; L = np.linalg.norm(n)
            if L < 1e-6 or abs(den) < 1e-6: continue
            t = ((a - o) @ n) / den
            q = o + t[..., None] * s.d
            side = lambda p0, p1: (np.cross(p1 - p0, q - p0) @ n)
            hit = (side(a, b) >= 0) & (side(b, c) >= 0) & (side(c, a) >= 0)
            if not hit.any(): continue
            own = np.stack([q @ s.f, q @ s.r, q @ s.u], -1) / s.size
            up = n @ s.u; top = bool(den * up > 0)
            seen = n / L * (1 if den > 0 else -1)
            s.put(bx, hit, t + lift, paint(own, top, float(seen @ LIGHT)) if callable(paint) else paint, part)
