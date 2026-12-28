"""The goats standing, as parts of letters: the doe, the buck and the kid, in the form of small_parts.py.

The forequarters, the neck and the head have letters of their own (a, b, c and C, c), so that a pinto coat is dark in front and
white behind with no patches drawn.
"""

from small_kit import half, mirrored, part
from small_parts import BEASTS, far


def goat(stage):
    """The doe with a full udder ("doe") or milked ("milked"), the buck in his long down ("downy") or combed ("combed")."""
    buck = stage in ("downy", "combed")

    def views(breed):
        tail = part(-1, 4, """
T.
Tt
.t
""")
        body = part(0, 5, """
.DDDDDDDaa
111111aaaa
1111122aab
2222222bbb
.33ww33bb.
""")
        if stage == "downy":
            body = part(0, 5, """
.DDDDDDDaa
111121aaaa
1121112aab
2212212aba
1221221bab
21221221ba
22121222ab
3.23.2.b.b
""")
        elif stage == "doe":
            body = part(0, 5, """
.DDDDDDDaa
111111aaaa
1111122aab
2222222bbb
.33uuu3bb.
...uUu....
""")
        neck = part(7, 3, """
.Daa
Daab
aabb
""")
        if buck:
            neck = part(7, 3, """
.Daab
Daabb
aabbc
.abbc
""")
        head = part(9, 0, """
..CCC..
xxCEeC.
.yCeeFF
..CCFFn
...cqq.
...B...
""")
        horns = part(7, -2, """
.hhh..
h..jh.
....jh
""")
        if buck:
            head = part(9, 0, """
..CCC..
xxCEeC.
.yCeeFF
..CCFFn
...cqq.
...BB..
...BB..
...B...
""")
            horns = part(5, -4, """
..hhhh..
.hjjjhh.
hj...jhh
h.....jh
......jh
""")
        hind = part(1, 9, """
22.
2L.
Ll.
Ll.
HH.
""")
        fore = part(7, 9, """
bb.
Ll.
Ll.
Ll.
HH.
""")
        if stage == "downy":
            hind, fore = [(p[0], 11, p[2][2:]) for p in (hind, fore)]
        side = ([far(hind, 2, -1, "goat"), far(fore, 2, -1, "goat"), tail], [body], [hind, fore], [neck, horns, head])
        body_front = half(1, 6, """
.aaa
1aab
1abb
2abb
.bbc
""")
        if stage == "downy":
            body_front = half(1, 6, """
.aaa
1aab
1aba
2bab
1abb
2.ab
""")
        face = half(0, 1, """
..CCC
xxCCF
.yEeF
..eeF
..CFF
...qn
....q
....B
""")
        horns = part(1, -2, """
h..
hh.
.jh
""")
        if buck:
            face = half(0, 1, """
..CCC
xxCCF
.yEeF
..eeF
..CFF
...qn
...Bq
...BB
....B
""")
            horns = part(-1, -4, """
hh...
jh...
.hh..
.jhh.
..jhh
""")
        leg = part(1, 10, """
bb
Ll
Ll
HH
""")
        front = ([], [body_front], [leg, mirrored(leg, 9)], [face, horns, mirrored(horns, 9)])
        head_back = half(0, 1, """
..CCC
xxCCC
..CCC
..aaa
""")
        neck_back = part(2, 5, "aaaaa\n.aaa.")
        body_back = half(1, 5, """
..1D
.11D
111D
1112
2222
.223
""")
        if stage == "downy":
            body_back = half(1, 5, """
..1D
.11D
121D
1121
2122
2212
1221
2.12
""")
        leg = part(1, 10, """
22
Ll
Ll
HH
""")
        under = [part(4, 11, "u")] if stage == "doe" else []
        tail_back = [half(4, 7, """
T
t
""")]
        back = (
            under,
            [horns, mirrored(horns, 9), head_back, neck_back, body_back],
            [leg, mirrored(leg, 9)],
            tail_back,
        )
        return side, front, back

    return views


for stage in ("doe", "milked", "downy", "combed"):
    BEASTS[("goat " if stage in ("doe", "milked") else "buck ") + stage] = goat(stage)


def kid(breed):
    body = part(0, 4, """
.DDDDa
1111aa
2222bb
.3w3b.
""")
    head = part(5, 0, """
..CC..
xxEeC.
.yeeFn
..CFq.
.aab..
""")
    nub = part(6, -1, "h")
    hind = part(0, 7, """
2.
L.
L.
H.
""")
    fore = part(4, 7, """
b.
L.
L.
H.
""")
    side = ([far(hind, 2, 0, "goat"), far(fore, 2, 0, "goat"), part(-1, 3, "T\nt")], [body], [hind, fore], [nub, head])
    face = half(0, 0, """
.CCC
xCCF
.EeF
.eeF
..qn
""")
    nubs = part(2, -1, "h")
    body_front = half(1, 3, """
.aa
.aa
.aa
1ab
1ab
.bb
""")
    leg = part(1, 8, """
L
L
H
""")
    front = ([], [body_front], [leg, mirrored(leg, 7)], [face, nubs, mirrored(nubs, 7)])
    head_back = half(0, 0, """
.CCC
xCCC
.CCC
..aa
""")
    neck_back = part(2, 4, "aaa\naaa")
    body_back = half(1, 4, """
.1D
11D
112
222
.23
""")
    back = ([], [nubs, mirrored(nubs, 7), head_back, neck_back, body_back], [leg, mirrored(leg, 7)], [half(3, 5, "T\nt")])
    return side, front, back


BEASTS["kid"] = kid
