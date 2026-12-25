"""The birds of the flocks in the air: goose, crane, swan, their bodies in the numbers of flight_view.py (a unit is a pixel of
the game), their wings by the phase of a beat. Written by write_flocks.py.

The letters: k the outline, D, d, m, l the feathers from dark to light, w, W the belly and the rump, o, O the beak and the
legs, e the eye (the crane's red cap), h, H the neck and its shade.
"""
from math import cos, radians, sin

import numpy as np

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
    # A beat (degrees): how far the arm swings and from where, how far the hand lags behind it; how much it folds coming up,
    # how many pixels the body bobs.
    flap, rest, bend = 38, 6, 26
    fold, bob = 0.75, 0.8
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

        self.scene.sheet([on_hand(chord[1][0], 0), on_hand(chord[2][0], 0.55), on_hand(chord[3][0], 1.0), on_hand(chord[3][1], 0.97),
                          on_hand(chord[2][1], 0.55), on_hand(chord[1][1], 0)], paint_hand)
        self.scene.sheet([on_arm(chord[0][0], 0), on_arm(chord[1][0], 1), on_arm(chord[1][1], 1), on_arm(chord[0][1], 0)], paint_arm, 0.01)


class Goose(Bird):
    size = 0.94
    PAL = {"k": "#1b1719", "D": "#453c38", "d": "#685c53", "m": "#8f8275", "l": "#b8ab9a", "w": "#ddd3c1", "W": "#f7f2e6",
           "o": "#ec8d3a", "O": "#c2672c", "e": "#0f0c0e", "h": "#a9977f", "H": "#857463"}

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
                sc.sheet([(2.0, side * 0.6, -6.3), (5.0, side * 0.1, -5.2), (5.0, side * 2.9, -5.2), (2.0, side * 2.4, -6.3)], "o")


class Crane(Bird):
    PAL = {"k": "#17171c", "D": "#2c2f38", "d": "#5d646e", "m": "#8b939c", "l": "#adb5bc", "w": "#ced5d9", "W": "#eef1f1",
           "o": "#b9a98a", "O": "#3f3a3a", "e": "#c8402f", "h": "#eef1f1", "H": "#2c2f38"}
    size = 0.97
    flap, rest, bend = 34, 7, 24
    fold, bob = 0.7, 0.9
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
    PAL = {"k": "#23232b", "D": "#737f96", "d": "#8e9ab0", "m": "#a9b4c6", "l": "#c5cdda", "w": "#dde2ea", "W": "#e6eaf0",
           "o": "#f0b52e", "O": "#26242a", "e": "#26242a", "h": "#dde2ea", "H": "#c5cdda"}
    size = 0.95
    flap, rest, bend = 36, 8, 26
    fold, bob = 0.75, 1.0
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
