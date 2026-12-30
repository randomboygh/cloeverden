"""The birds of the flocks in the air: goose, crane, swan, their bodies in the numbers of flight_view.py (a unit is a pixel of
the game), their wings by the phase of a beat. Written by write_small.py.

The letters: k the outline, D, d, m, l the feathers from dark to light, w, W the belly and the rump, o, O the beak and the
legs, e the eye (the crane's red cap), h, H the neck and its shade.
"""

from math import cos, pi, radians, sin

import numpy as np

import flight_view
from flight_view import Scene

UP = np.array([0, 1.0, 0])
# A wing turned from the light by more than this is a tone darker.
LIT = 0.5
DARKER = {"l": "m", "m": "d", "d": "D", "w": "l", "W": "w"}


def filled(shape, letter):
    return np.full(shape, ord(letter), np.uint8)


def banded(value, base, *bands):
    """Letters by `value`: `base`, then each band (more than, letter) over it."""
    out = filled(value.shape, base)
    for least, letter in bands:
        out[value > least] = ord(letter)
    return out


def shaded(letters, light):
    if light >= LIT:
        return letters
    out = letters.copy()
    for a, b in DARKER.items():
        out[letters == ord(a)] = ord(b)
    return out


class Bird:
    """What a kind is made of; `arm_letters`, `hand_letters` paint its wings, `body` builds the rest."""

    size = 1.0
    # The least a neck, a beak or a leg is thick on the picture, in pixels: thinner it would be lost.
    thin = 0.62
    # A beat (degrees): how far the arm swings and from where, how far the hand lags behind it; how much it folds coming up,
    # how many pixels the body bobs.
    flap, rest, bend = 38, 6, 26
    fold, bob = 0.75, 0.8 / 1.5
    # Gliding: the arm and the hand (degrees).
    glide = (6, -5)
    # A wing: where it is joined (aside, up), how long its arm and its hand are, how far the folded hand is swept back.
    root, arm, hand, sweep = (1.5, 1.2), 7.4, 10.0, 3.5
    # Its front and back edge at the root, the wrist, the middle of the hand and the tip.
    chord = [(3.3, -3.6), (4.6, -3.0), (3.0, -2.6), (-0.6, -2.6)]

    def __init__(self, yaw, phase=0.0, glide=False, lands=False, plan=False):
        """`phase` of the beat (radians), or gliding; `lands`: its body raised, its feet out."""
        if glide:
            self.a, self.b, folded = radians(self.glide[0]), radians(self.glide[1]), 0.0
        else:
            self.a = radians(self.rest) + radians(self.flap) * cos(phase)
            self.b = self.a + radians(self.bend) * sin(phase)
            folded = max(0.0, -sin(phase)) * self.fold
        self.folded = folded
        self.lands = lands
        # With its wings up the body is low, with its wings down high.
        self.lift = 0 if glide or plan else round(-self.bob * cos(phase))
        # Seen from the front and the back it stands on a whole column, so that both its sides are alike.
        off = (0.5, 0.0) if abs(cos(yaw)) < 0.1 else (0.0, 0.5 if abs(sin(yaw)) < 0.1 else 0.0)
        self.scene = Scene(yaw, radians(24) if lands else 0.0, self.size, off, plan)
        self.scene.least = self.thin / self.size
        for side in (1, -1):
            self.wing(side)
        self.body()

    def wing(self, side):
        (aside, up), chord = self.root, self.chord
        arm, hand = self.arm, self.hand * (1 - 0.32 * self.folded)
        wrist, wrist_up = aside + arm * cos(self.a), up + arm * sin(self.a)
        back = self.folded * self.sweep

        def on_arm(edge, k):
            return edge, side * (aside + k * arm * cos(self.a)), up + k * arm * sin(self.a)

        def on_hand(edge, k):
            return edge - back * k, side * (wrist + k * hand * cos(self.b)), wrist_up + k * hand * sin(self.b)

        def paint_hand(own, top, light):
            k = np.clip(np.hypot(np.abs(own[..., 1]) - wrist, own[..., 2] - wrist_up) / max(hand, 0.1), 0, 1)
            return shaded(self.hand_letters(own[..., 0] + back * k, k, top), light)

        def paint_arm(own, top, light):
            k = np.clip((np.abs(own[..., 1]) - aside) / max(arm * cos(self.a), 0.1), 0, 1)
            return shaded(self.arm_letters(own[..., 0], k, top), light)

        self.scene.sheet(
            [
                on_hand(chord[1][0], 0),
                on_hand(chord[2][0], 0.55),
                on_hand(chord[3][0], 1.0),
                on_hand(chord[3][1], 0.97),
                on_hand(chord[2][1], 0.55),
                on_hand(chord[1][1], 0),
            ],
            paint_hand,
        )
        self.scene.sheet(
            [on_arm(chord[0][0], 0), on_arm(chord[1][0], 1), on_arm(chord[1][1], 1), on_arm(chord[0][1], 0)], paint_arm, 0.01
        )


class Goose(Bird):
    size = 0.94 / 1.5

    def arm_letters(self, f, k, top):
        return banded(f, "D", (-1.4, "m"), (1.7 + 0.4 * k, "l")) if top else banded(f, "D", (0.8, "d"))

    def hand_letters(self, f, k, top):
        out = filled(f.shape, "D")
        if top:
            out[(f > 0.2 - 2.0 * k) & (k < 0.5)] = ord("m")
            out[(f > 2.3 - 2.4 * k) & (k < 0.72)] = ord("l")
        else:
            out[(f > 1.4 - 2 * k) & (k < 0.6)] = ord("d")
        return out

    def body(self):
        sc = self.scene

        def back(own, normal):
            u = normal @ UP
            out = filled(u.shape, "m")
            for hit, letter in ((u > 0.62, "d"), (u < 0.2, "l"), (u < -0.45, "w")):
                out[hit] = ord(letter)
            return out

        def neck(own, normal):
            return banded(normal @ UP, "h", (0.62, "H"))

        def tail(own, top, light):
            f = own[..., 0]
            return np.where((f < -9.7) | (f > -7.4), ord("W"), ord("D")).astype(np.uint8)

        sc.ball((0.4, 0, 0), (7.0, 3.3, 3.0), back)
        # The white rump and the dark tail with its white rim.
        sc.ball((-5.6, 0, 0.0), (3.2, 2.3, 1.9), "W")
        sc.sheet([(-6.6, 1.5, 0.9), (-6.6, -1.5, 0.9), (-10.6, -2.7, 0.7), (-11.2, 0, 0.7), (-10.6, 2.7, 0.7)], tail, 0.3)
        up = 0.5 if self.lands else 0.0
        sc.rod((5.2, 0, 0.5), (11.6 - 1.5 * up, 0, 1.4 + 2 * up), 2.2, 1.3, neck)
        x, z = 13.0 - 1.5 * up, 1.9 + 2 * up
        sc.ball((x, 0, z), (2.6, 2.35, 2.0), neck)
        sc.rod((x + 2.2, 0, z - 0.3), (x + 4.7, 0, z - 0.9), 1.25, 0.6, "o", 8)
        for side in (1, -1):
            sc.stamp((x + 0.8, side * 1.45, z + 0.5), "e")
        if self.lands:
            for side in (1, -1):
                sc.rod((-1.0, side * 1.3, -2.0), (2.6, side * 1.5, -6.5), 0.6, 0.55, "O", 9)
                sc.sheet(
                    [(2.0, side * 0.6, -6.3), (5.0, side * 0.1, -5.2), (5.0, side * 2.9, -5.2), (2.0, side * 2.4, -6.3)], "o"
                )


class Crane(Bird):
    size = 0.97 / 1.5
    flap, rest, bend = 34, 7, 24
    fold, bob = 0.7, 0.9 / 1.5
    glide = (7, 3)
    root, arm, hand, sweep = (1.4, 1.2), 9.6, 11.0, 2.4
    chord = [(3.0, -4.6), (4.2, -4.2), (3.2, -3.4), (1.6, -2.6)]

    def arm_letters(self, f, k, top):
        return banded(f, "D", (-2.0, "m"), (1.2, "l")) if top else banded(f, "D", (-0.6, "d"))

    def hand_letters(self, f, k, top):
        if not top:
            return banded(f, "D", (0.6 + 2.4 * k, "d"))
        out = banded(f, "D", (-0.4 + 2.6 * k, "m"))
        out[(f > 1.4 + 1.4 * k) & (k < 0.8)] = ord("l")
        return out

    def body(self):
        sc = self.scene

        def back(own, normal):
            u = normal @ UP
            out = banded(u, "m", (0.75, "l"))
            out[u < 0.1] = ord("d")
            return out

        def tail(own, top, light):
            return np.where(own[..., 0] < -7.2, ord("D"), ord("d")).astype(np.uint8)

        def neck(own, normal):
            u, f = normal @ UP, own[..., 0]
            out = filled(u.shape, "H")
            for hit, letter in (((u > 0.1) & (f > 7.6) & (f < 12.6), "W"), (f < 7.6, "d"), (f < 5.2, "m")):
                out[hit] = ord(letter)
            return out

        sc.ball((0.0, 0, 0), (6.8, 2.9, 2.6), back)
        sc.sheet([(-4.0, 1.7, 1.2), (-4.0, -1.7, 1.2), (-8.6, -2.3, 0.8), (-9.4, 0, 0.8), (-8.6, 2.3, 0.8)], tail)
        # Its legs trail far behind the tail.
        for side in (1, -1):
            sc.rod((-6.0, side * 0.35, -0.4), (-15.5, side * 0.3, -0.2), 0.6, 0.55, "O", 12)
        up = 0.6 if self.lands else 0.0
        sc.rod((4.6, 0, 0.4), (13.6 - 2 * up, 0, 1.0 + 3 * up), 1.9, 1.15, neck, 18)
        x, z = 14.6 - 2 * up, 1.3 + 3 * up

        def head(own, normal):
            f = own[..., 0]
            out = filled(f.shape, "H")
            out[(normal @ UP > 0.6) & (f > x - 1.0) & (f < x + 0.75)] = ord("e")
            return out

        sc.ball((x, 0, z), (2.3, 1.9, 1.7), head)
        sc.rod((x + 1.9, 0, z - 0.2), (x + 6.2, 0, z - 0.8), 0.85, 0.45, "o", 9)


class Swan(Bird):
    size = 0.95 / 1.5
    flap, rest, bend = 36, 8, 26
    fold, bob = 0.75, 1.0 / 1.5
    glide = (8, -2)
    root, arm, hand, sweep = (2.0, 1.6), 9.6, 12.6, 4.0
    chord = [(3.8, -4.8), (5.4, -4.2), (3.8, -3.4), (-0.2, -2.8)]

    def arm_letters(self, f, k, top):
        if not top:
            return banded(f, "D", (0.4, "d"))
        out = banded(f, "d", (-2.4, "l"), (1.8, "w"))
        out[k < 0.12] = ord("m")
        return out

    def hand_letters(self, f, k, top):
        if not top:
            return banded(f, "D", (1.4 - 2 * k, "d"))
        out = banded(f, "d", (-0.8 - 1.6 * k, "l"))
        out[(f > 2.4 - 2.6 * k) & (k < 0.8)] = ord("w")
        return out

    def body(self):
        sc = self.scene

        def back(own, normal):
            u = normal @ UP
            out = filled(u.shape, "w")
            out[u < 0.5] = ord("m")
            out[u < 0.0] = ord("D")
            return out

        def neck(own, normal):
            u = normal @ UP
            out = filled(u.shape, "w")
            out[u < 0.35] = ord("m")
            return out

        sc.ball((-0.2, 0, 0), (8.2, 3.9, 3.4), back)
        sc.sheet([(-6.0, 1.8, 0.9), (-6.0, -1.8, 0.9), (-10.6, -2.2, 0.6), (-11.6, 0, 0.6), (-10.6, 2.2, 0.6)], "m")
        up = 0.6 if self.lands else 0.0
        sc.rod((6.4, 0, 0.6), (17.0 - 2 * up, 0, 1.4 + 3 * up), 2.0, 1.35, neck, 18)
        x, z = 18.2 - 2 * up, 1.9 + 3 * up
        sc.ball((x, 0, z), (2.4, 2.05, 1.8), neck)
        # The beak: yellow at the head, black at its tip.
        sc.rod((x + 2.0, 0, z - 0.2), (x + 3.0, 0, z - 0.5), 1.35, 1.05, "o", 6)
        sc.rod((x + 3.6, 0, z - 0.6), (x + 4.8, 0, z - 0.9), 1.0, 0.7, "O", 6)
        for side in (1, -1):
            sc.rod((-7.0, side * 1.1, -1.4), (-10.2, side * 0.9, -0.6), 0.75, 0.7, "O", 8)
            sc.stamp((x + 1.0, side * 1.5, z + 0.5), "e")


class Land(Bird):
    """A bird of the land: a ball for its body and one for its head, a flat tail. `inks`: the back, the belly, the tail, the
    head, its crown, the collar (or none), the eye."""

    thin = 0.6
    flap, rest, bend = 42, 4, 26
    # Half the length and the width of the body; the head (forward, up, how big); the beak (how long, how thick, its letter);
    # the tail (from, to, how wide).
    length, width = 6.0, 3.0
    head, beak, tail = (7.6, 1.6, 2.5), (2.2, 0.9, "n"), (-5.0, -10.0, 2.2)
    inks = "mwDhH.e"
    # A wing: the letter of its hind edge, then the bands towards the front, seen from above and from below.
    edge = "D"
    top_bands, under_bands = ((-1.4, "m"), (1.7, "l")), ((0.8, "d"),)

    def arm_letters(self, f, k, top):
        return banded(f, self.edge, *(self.top_bands if top else self.under_bands))

    def hand_letters(self, f, k, top):
        out = filled(f.shape, self.edge)
        if top:
            out[(f > 0.3 - 2 * k) & (k < 0.55)] = ord(self.top_bands[0][1])
        else:
            out[(f > 1.2 - 2 * k) & (k < 0.6)] = ord(self.under_bands[0][1])
        return out

    def body(self):
        sc = self.scene
        back, belly, tail, head, crown, collar, eye = self.inks
        long, wide = self.length, self.width
        sc.ball((0, 0, 0), (long, wide, wide * 0.9), lambda own, normal: banded(normal @ UP, belly, (0.1, back)))
        start, end, w = self.tail
        ends = [(start, w * 0.6, 0.6), (start, -w * 0.6, 0.6), (end, -w, 0.5), (end - 0.8, 0, 0.5), (end, w, 0.5)]
        sc.sheet(ends, tail, 0.3)
        x, z, r = self.head
        if collar != ".":
            sc.rod((long - 2, 0, 0.4), (x - r * 0.5, 0, z * 0.7), r * 0.95, r * 0.9, collar, 8)
        sc.ball((x, 0, z), (r, r * 0.95, r * 0.9), lambda own, normal: banded(normal @ UP, head, (0.55, crown)))
        out, thick, ink = self.beak
        sc.rod((x + r * 0.8, 0, z - 0.3), (x + r * 0.8 + out, 0, z - 0.6), thick, thick * 0.6, ink, 6)
        for side in (1, -1):
            sc.stamp((x + r * 0.35, side * r * 0.62, z + r * 0.3), eye)


class Duck(Land):
    size = 0.72
    root, arm, hand, sweep = (1.4, 1.0), 6.2, 8.6, 3.0
    chord = [(3.0, -3.0), (3.6, -2.6), (2.4, -2.2), (-0.4, -2.2)]
    length, width = 6.6, 3.1
    head, beak, tail = (8.8, 1.4, 2.7), (3.0, 1.1, "y"), (-5.4, -9.6, 1.8)
    inks = "vwBggce"
    edge = "V"
    top_bands, under_bands = ((-1.6, "v"), (1.5, "V")), ((-3, "w"),)

    def arm_letters(self, f, k, top):
        return banded(f, "V", (-1.7, "b"), (-0.6, "v")) if top else banded(f, "v", (-0.4, "w"))


class Grouse(Land):
    size = 0.72
    flap = 46
    root, arm, hand, sweep = (1.6, 1.0), 5.4, 7.4, 2.6
    chord = [(3.2, -3.6), (3.8, -3.2), (2.8, -2.6), (0.2, -2.2)]
    length, width = 6.4, 3.6
    head, beak, tail = (7.6, 1.8, 2.5), (1.8, 0.9, "n"), (-5.0, -10.4, 3.2)
    inks = "bBBub.e"
    edge = "B"

    def arm_letters(self, f, k, top):
        return banded(f, "B", (-1.8, "w"), (-0.8, "b")) if top else filled(f.shape, "w")

    def hand_letters(self, f, k, top):
        return banded(f, "B", (0.2 - 2 * k, "b")) if top else banded(f, "B", (-0.8 - 1.5 * k, "w"))

    def body(self):
        super().body()
        # The red brows.
        x, z, r = self.head
        for side in (1, -1):
            self.scene.stamp((x + 0.2, side * r * 0.5, z + r * 0.85), "r")


class Owl(Land):
    size = 0.76
    flap = 34
    root, arm, hand, sweep = (1.6, 1.0), 6.4, 7.6, 1.6
    chord = [(3.4, -4.2), (4.0, -4.0), (3.4, -3.4), (1.4, -2.8)]
    length, width = 6.0, 3.7
    head, beak, tail = (6.2, 0.8, 3.6), (0.8, 0.8, "o"), (-4.8, -8.2, 2.4)
    inks = "lsmwl.e"

    def arm_letters(self, f, k, top):
        return banded(f, "m", (-2.2, "D"), (-1.2, "m"), (0.6, "l")) if top else banded(f, "l", (-2.0, "s"))

    def hand_letters(self, f, k, top):
        return banded(k, "m", (0.3, "D"), (0.45, "m"), (0.65, "D"), (0.8, "m")) if top else banded(f, "l", (0.2, "s"))


class Crow(Land):
    size = 0.74
    root, arm, hand, sweep = (1.4, 1.0), 6.2, 8.6, 3.2
    chord = [(3.2, -3.6), (4.0, -3.2), (3.0, -3.0), (0.2, -2.8)]
    length, width = 6.4, 3.0
    head, beak, tail = (7.8, 1.0, 2.5), (3.0, 0.95, "n"), (-5.2, -10.4, 2.4)
    inks = "ggBbubE"
    edge = "B"
    top_bands, under_bands = ((-1.6, "b"), (2.0, "u")), ((-1, "b"),)


class Raven(Land):
    size = 0.8
    flap = 38
    root, arm, hand, sweep = (1.6, 1.0), 6.8, 9.6, 3.0
    chord = [(3.4, -4.0), (4.4, -3.6), (3.2, -3.2), (0.2, -2.8)]
    length, width = 6.6, 3.1
    head, beak, tail = (8.2, 1.2, 2.7), (3.6, 1.3, "n"), (-5.2, -11.6, 2.8)
    inks = "ubBbubE"
    edge = "B"
    top_bands, under_bands = ((-1.6, "b"), (1.6, "u")), ((-1, "b"),)


class Sparrow(Land):
    size = 0.62
    root, arm, hand, sweep = (1.4, 1.0), 4.6, 6.2, 2.2
    chord = [(3.0, -3.2), (3.6, -2.8), (2.4, -2.4), (0, -2.0)]
    length, width = 5.6, 3.3
    head, beak, tail = (6.0, 1.3, 3.0), (1.4, 1.0, "N"), (-4.6, -9.4, 1.8)
    inks = "mwDvc.e"
    edge = "m"
    top_bands, under_bands = ((-1.4, "l"), (1.4, "m")), ((-9, "v"),)


class Tit(Sparrow):
    inks = "gyBwccE"
    edge = "B"
    top_bands, under_bands = ((-1.4, "b"), (0.4, "w"), (1.0, "b")), ((-9, "w"),)


class Robin(Sparrow):
    inks = "mrDrm.e"
    edge = "D"
    top_bands, under_bands = ((-1.4, "m"), (1.4, "D")), ((-9, "g"),)


class Bullfinch(Sparrow):
    inks = "grBcc.E"
    edge = "B"
    top_bands, under_bands = ((-0.6, "w"), (0.4, "B"), (1.6, "g")), ((-9, "g"),)


class Goldfinch(Sparrow):
    inks = "twBrc.e"
    edge = "B"
    top_bands, under_bands = ((-0.8, "y"), (1.0, "B")), ((-9, "w"),)


class Heron(Land):
    """Broad bowed wings that beat slowly, the neck folded on the shoulders, the legs far behind the tail."""

    size = 0.72
    flap, rest, bend = 32, 8, 30
    root, arm, hand, sweep = (1.5, 1.2), 9.4, 10.0, 2.0
    chord = [(3.0, -5.0), (4.0, -4.8), (3.2, -4.0), (0.6, -2.8)]
    length, width = 6.6, 2.7
    head, beak, tail = (9.0, 2.2, 2.0), (5.6, 0.95, "o"), (-5.0, -8.0, 1.8)
    inks = "lwmwbwe"
    edge = "D"
    top_bands, under_bands = ((-1.6, "l"), (1.8, "s")), ((-0.6, "m"),)

    def body(self):
        super().body()
        for side in (1, -1):
            self.scene.rod((-5.5, side * 0.5, -0.4), (-15.0, side * 0.4, -0.2), 0.75, 0.7, "r", 12)


class Eagle(Land):
    """Long broad wings, their tips spread and raised as it hangs in the air, a golden nape."""

    size = 0.8
    flap, rest, bend = 34, 8, 26
    glide = (9, 7)
    root, arm, hand, sweep = (1.8, 1.2), 9.4, 10.6, 2.4
    chord = [(3.6, -4.6), (4.8, -4.8), (3.8, -4.2), (1.4, -3.0)]
    length, width = 7.0, 3.2
    head, beak, tail = (8.4, 1.0, 2.5), (2.4, 1.0, "o"), (-5.4, -11.0, 3.2)
    inks = "lmDhHhe"
    edge = "D"
    top_bands, under_bands = ((-1.8, "m"), (1.6, "s")), ((-1.0, "m"),)


class Ptarmigan(Grouse):
    """White wings all the year over a mottled back."""

    size = 0.66
    beak = (1.2, 0.8, "n")
    inks = "lwDlb.e"
    edge = "v"

    def arm_letters(self, f, k, top):
        return banded(f, "v", (-1.8, "w")) if top else filled(f.shape, "w")

    def hand_letters(self, f, k, top):
        return banded(f, "v", (-0.8 - 1.5 * k, "w"))


class PtarmiganWhite(Ptarmigan):
    inks = "swDss.e"


FLOCKS = {"goose": Goose, "crane": Crane, "swan": Swan}
LAND = {"duck": Duck, "duck_hen": Duck, "grouse": Grouse, "owl": Owl, "crow": Crow, "raven": Raven, "sparrow": Sparrow, "heron": Heron,
        "tit": Tit, "robin": Robin, "bullfinch": Bullfinch, "goldfinch": Goldfinch,
        "eagle": Eagle, "ptarmigan": Ptarmigan, "ptarmigan_white": PtarmiganWhite}
# The columns of a flight's sheet: beats, a glide, beats of coming down.
BEATS, BRAKES = 12, 4


def seen(bird, outlined=True):
    """The frame {(column, row): letter} of `bird`, about its middle."""
    letters = np.roll(flight_view.letters(bird.scene, outlined=outlined), -bird.lift, 0)
    middle = flight_view.SIZE // 2
    return {(int(x) - middle, int(y) - middle): chr(letters[y, x]) for y, x in zip(*np.nonzero(letters != flight_view.EMPTY))}


def flight(name, plan=False):
    """The rows of a bird of the flocks in the air, one a way of flight_view.WAYS; `plan`: its shadow, from right above."""
    kind = FLOCKS[name]
    out = []
    for yaw in flight_view.WAYS:
        birds = [kind(yaw, 2 * pi * i / BEATS, plan=plan) for i in range(BEATS)] + [kind(yaw, glide=True, plan=plan)]
        birds += [kind(yaw, 2 * pi * i / BRAKES + 0.3, lands=True, plan=plan) for i in range(BRAKES)]
        out.append([seen(bird, not plan) for bird in birds])
    return out


def strokes(name):
    """A beat of the wings of a bird of the land: the side, the front, the back."""
    return [[seen(LAND[name](yaw, 2 * pi * i / BEATS)) for i in range(BEATS)] for yaw in (0, pi / 2, -pi / 2)]
