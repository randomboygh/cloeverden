"""The birds of a wedge: their bodies in the numbers of flight.py (a unit is a pixel of the game)."""
from math import sin, cos, pi, radians
import numpy as np
from flight import Scene
UP = np.array([0, 1.0, 0])
def codes(shape, c): return np.full(shape, ord(c), np.uint8)
DARKER = {"l": "m", "m": "d", "d": "D", "w": "l", "W": "w"}
def shade(out, light, low=0.5):
    """A wing turned from the light is a tone darker."""
    if light >= low: return out
    res = out.copy()
    for a, b in DARKER.items(): res[out == ord(a)] = ord(b)
    return res

class Bird:
    """What a kind is made of; `paint_*` give the letters."""
    size = 1.0
    flap = 38; bend = 26; rest = 6; fold = 0.75; bob = 0.8
    root = (1.5, 1.2); arm = 7.4; hand = 10.0; sweep = 3.5
    chord = [(3.3, -3.6), (4.6, -3.0), (3.0, -2.6), (-0.6, -2.6)]    # the front and back edge at the root, the wrist, the middle of the hand, the tip
    glide = (6, -5)
    def __init__(s, yaw, phase=0.0, glide=False, land=0.0, legs=0.0, plan=False):
        if glide: s.a, s.b, s.fo = radians(s.glide[0]), radians(s.glide[1]), 0.0
        else:
            s.a = radians(s.rest) + radians(s.flap) * cos(phase); s.b = s.a + radians(s.bend) * sin(phase)
            s.fo = max(0.0, -sin(phase)) * s.fold
        s.bo = 0.0; s.lift = 0 if glide or plan else round(-s.bob * cos(phase))      # wings up: the body is low, wings down: high
        s.land, s.legs = land, legs
        # seen from the front and the back it stands on a whole column, so that both sides are alike
        off = (0.5, 0.0) if abs(cos(yaw)) < 0.1 else (0.0, 0.5 if abs(sin(yaw)) < 0.1 else 0.0)
        s.sc = Scene(yaw, pitch=radians(24) * land, size=s.size, off=off, plan=plan)
        for side in (1, -1): s.wing(side)
        s.body()
    def p(s, f, r, u): return (f, r, u + s.bo)
    def wing(s, side):
        a, b = s.a, s.b; r0, u0 = s.root[0], s.root[1] + s.bo; La, Lh = s.arm, s.hand * (1 - 0.32 * s.fo)
        rw, uw = r0 + La * cos(a), u0 + La * sin(a); c = s.chord
        A = lambda f, k: (f, side * (r0 + k * La * cos(a)), u0 + k * La * sin(a))
        Hn = lambda f, k: (f - s.fo * s.sweep * k, side * (rw + k * Lh * cos(b)), uw + k * Lh * sin(b))
        span = lambda own: np.clip(np.hypot(np.abs(own[..., 1]) - rw, own[..., 2] - uw) / max(Lh, 0.1), 0, 1)
        fwd = lambda own, k: own[..., 0] + s.fo * s.sweep * k
        def hand(own, top, light):
            k = span(own); return shade(s.paint_hand(fwd(own, k), k, top), light)
        s.sc.sheet([Hn(c[1][0], 0), Hn(c[2][0], 0.55), Hn(c[3][0], 1.0), Hn(c[3][1], 0.97), Hn(c[2][1], 0.55), Hn(c[1][1], 0)], hand, 3 if side > 0 else 4)
        k_arm = lambda own: np.clip((np.abs(own[..., 1]) - r0) / max(La * cos(a), 0.1), 0, 1)
        s.sc.sheet([A(c[0][0], 0), A(c[1][0], 1), A(c[1][1], 1), A(c[0][1], 0)], lambda own, top, light: shade(s.paint_arm(own[..., 0], k_arm(own), top), light), 1 if side > 0 else 2, 0.01)

class Goose(Bird):
    size = 0.94
    PAL = {"k": "#1b1719", "D": "#453c38", "d": "#685c53", "m": "#8f8275", "l": "#b8ab9a", "w": "#ddd3c1", "W": "#f7f2e6",
           "o": "#ec8d3a", "O": "#c2672c", "e": "#0f0c0e", "h": "#a9977f", "H": "#857463"}
    def paint_arm(s, f, k, top):
        out = codes(f.shape, 'D')
        if top: out[f > -1.4] = ord('m'); out[f > 1.7 + 0.4 * k] = ord('l')
        else: out[f > 0.8] = ord('d')
        return out
    def paint_hand(s, f, k, top):
        out = codes(f.shape, 'D')
        if top: out[(f > 0.2 - 2.0 * k) & (k < 0.5)] = ord('m'); out[(f > 2.3 - 2.4 * k) & (k < 0.72)] = ord('l')
        else: out[(f > 1.4 - 2 * k) & (k < 0.6)] = ord('d')
        return out
    def body(s):
        sc, p = s.sc, s.p
        def body(own, n):
            u = n @ UP; out = codes(u.shape, 'm'); out[u > 0.62] = ord('d'); out[u < 0.2] = ord('l'); out[u < -0.45] = ord('w'); return out
        sc.ball(p(0.4, 0, 0), (7.0, 3.3, 3.0), body, 5)
        def rump(own, n):
            f = own[..., 0]; out = codes(f.shape, 'W'); return out
        sc.ball(p(-5.6, 0, 0.0), (3.2, 2.3, 1.9), rump, 5)
        # the tail: dark with a white rim
        sc.sheet([p(-6.6, 1.5, 0.9), p(-6.6, -1.5, 0.9), p(-10.6, -2.7, 0.7), p(-11.2, 0, 0.7), p(-10.6, 2.7, 0.7)],
                 lambda own, top, light: np.where((own[..., 0] < -9.7) | (own[..., 0] > -7.4), ord('W'), ord('D')).astype(np.uint8), 6, 0.3)
        def neck(own, n):
            u = n @ UP; out = codes(u.shape, 'h'); out[u > 0.62] = ord('H'); return out
        up = s.land * 0.5
        sc.rod(p(5.2, 0, 0.5), p(11.6 - 1.5 * up, 0, 1.4 + 2 * up), 2.2, 1.3, neck, 7)
        hx, hu = 13.0 - 1.5 * up, 1.9 + 2 * up
        sc.ball(p(hx, 0, hu), (2.6, 2.35, 2.0), neck, 8)
        sc.rod(p(hx + 2.2, 0, hu - 0.3), p(hx + 4.7, 0, hu - 0.9), 1.25, 0.6, 'o', 10, 8)
        for side in (1, -1): sc.stamp(p(hx + 0.8, side * 1.45, hu + 0.5), 'e')
        if s.legs:
            for side in (1, -1):
                sc.rod(p(-1.0, side * 1.3, -2.0), p(2.6, side * 1.5, -2.0 - 4.5 * s.legs), 0.6, 0.55, 'O', 11, 9)
                sc.sheet([p(2.0, side * 0.6, -6.3), p(5.0, side * 0.1, -5.2), p(5.0, side * 2.9, -5.2), p(2.0, side * 2.4, -6.3)], 'o', 11)

class Crane(Bird):
    PAL = {"k": "#17171c", "D": "#2c2f38", "d": "#5d646e", "m": "#8b939c", "l": "#adb5bc", "w": "#ced5d9", "W": "#eef1f1",
           "o": "#b9a98a", "O": "#3f3a3a", "e": "#c8402f", "h": "#eef1f1", "H": "#2c2f38"}
    size = 0.97
    flap = 34; bend = 24; rest = 7; fold = 0.7; bob = 0.9
    root = (1.4, 1.2); arm = 9.6; hand = 11.0; sweep = 2.4; glide = (7, 3)
    chord = [(3.0, -4.6), (4.2, -4.2), (3.2, -3.4), (1.6, -2.6)]
    def paint_arm(s, f, k, top):
        out = codes(f.shape, 'D')
        if top: out[f > -2.0] = ord('m'); out[f > 1.2] = ord('l')
        else: out[f > -0.6] = ord('d')
        return out
    def paint_hand(s, f, k, top):
        out = codes(f.shape, 'D')
        if top: out[(f > -0.4 + 2.6 * k)] = ord('m'); out[(f > 1.4 + 1.4 * k) & (k < 0.8)] = ord('l')
        else: out[f > 0.6 + 2.4 * k] = ord('d')
        return out
    def body(s):
        sc, p = s.sc, s.p
        def body(own, n):
            u = n @ UP; out = codes(u.shape, 'm'); out[u > 0.75] = ord('l'); out[u < 0.1] = ord('d'); return out
        sc.ball(p(0.0, 0, 0), (6.8, 2.9, 2.6), body, 5)
        sc.sheet([p(-4.0, 1.7, 1.2), p(-4.0, -1.7, 1.2), p(-8.6, -2.3, 0.8), p(-9.4, 0, 0.8), p(-8.6, 2.3, 0.8)],
                 lambda own, top, light: np.where(own[..., 0] < -7.2, ord('D'), ord('d')).astype(np.uint8), 6)
        for side in (1, -1):       # the legs trail far behind the tail
            sc.rod(p(-6.0, side * 0.35, -0.4), p(-15.5, side * 0.3, -0.2), 0.6, 0.55, 'O', 11, 12)
        def neck(own, n):
            u = n @ UP; f = own[..., 0]; r = np.abs(own[..., 1]); out = codes(u.shape, 'H')
            out[(u > 0.1) & (f > 7.6) & (f < 12.6)] = ord('W'); out[f < 7.6] = ord('d'); out[f < 5.2] = ord('m'); return out
        up = s.land * 0.6
        sc.rod(p(4.6, 0, 0.4), p(13.6 - 2 * up, 0, 1.0 + 3 * up), 1.9, 1.15, neck, 7, 18)
        hx, hu = 14.6 - 2 * up, 1.3 + 3 * up
        def head(own, n):
            u = n @ UP; f = own[..., 0]; out = codes(u.shape, 'H'); out[(u > 0.6) & (f > hx - 1.0) & (f < hx + 0.75)] = ord('e'); return out
        sc.ball(p(hx, 0, hu), (2.3, 1.9, 1.7), head, 8)
        sc.rod(p(hx + 1.9, 0, hu - 0.2), p(hx + 6.2, 0, hu - 0.8), 0.85, 0.45, 'o', 10, 9)

class Swan(Bird):
    PAL = {"k": "#23232b", "D": "#8590a5", "d": "#a0abbe", "m": "#b9c3d2", "l": "#d2d9e3", "w": "#e8ecf1", "W": "#eef1f5",
           "o": "#f0b52e", "O": "#26242a", "e": "#26242a", "h": "#e8ecf1", "H": "#d2d9e3"}
    size = 0.95
    flap = 36; bend = 26; rest = 8; fold = 0.75; bob = 1.0
    root = (2.0, 1.6); arm = 9.6; hand = 12.6; sweep = 4.0; glide = (8, -2)
    chord = [(3.8, -4.8), (5.4, -4.2), (3.8, -3.4), (-0.2, -2.8)]
    def paint_arm(s, f, k, top):
        out = codes(f.shape, 'd')
        if top: out[f > -2.4] = ord('l'); out[f > 1.8] = ord('w'); out[k < 0.12] = ord('m')
        else: out[...] = ord('D'); out[f > 0.4] = ord('d')
        return out
    def paint_hand(s, f, k, top):
        out = codes(f.shape, 'd')
        if top: out[f > -0.8 - 1.6 * k] = ord('l'); out[(f > 2.4 - 2.6 * k) & (k < 0.8)] = ord('w')
        else: out[...] = ord('D'); out[(f > 1.4 - 2 * k)] = ord('d')
        return out
    def body(s):
        sc, p = s.sc, s.p
        def body(own, n):
            u = n @ UP; out = codes(u.shape, 'w'); out[u < 0.5] = ord('m'); out[u < 0.0] = ord('D'); return out
        sc.ball(p(-0.2, 0, 0), (8.2, 3.9, 3.4), body, 5)
        sc.sheet([p(-6.0, 1.8, 0.9), p(-6.0, -1.8, 0.9), p(-10.6, -2.2, 0.6), p(-11.6, 0, 0.6), p(-10.6, 2.2, 0.6)], 'm', 6)
        def neck(own, n):
            u = n @ UP; out = codes(u.shape, 'w'); out[u < 0.35] = ord('m'); return out
        up = s.land * 0.6
        sc.rod(p(6.4, 0, 0.6), p(17.0 - 2 * up, 0, 1.4 + 3 * up), 2.0, 1.35, neck, 7, 18)
        hx, hu = 18.2 - 2 * up, 1.9 + 3 * up
        sc.ball(p(hx, 0, hu), (2.4, 2.05, 1.8), neck, 8)
        sc.rod(p(hx + 2.0, 0, hu - 0.2), p(hx + 3.0, 0, hu - 0.5), 1.35, 1.05, 'o', 10, 6)
        sc.rod(p(hx + 3.6, 0, hu - 0.6), p(hx + 4.8, 0, hu - 0.9), 1.0, 0.7, 'O', 10, 6)
        for side in (1, -1): sc.rod(p(-7.0, side * 1.1, -1.4), p(-10.2, side * 0.9, -0.6), 0.75, 0.7, 'O', 11, 8)
        for side in (1, -1): sc.stamp(p(hx + 1.0, side * 1.5, hu + 0.5), 'e')
