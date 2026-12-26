"""Play draft 1: the pipe, the drum and the gusli, standing, two frames each."""
def F(bob, top, rows, draw, f=True, **kw):
    d = {"bob": bob, "top": top, "r": [0, 0], "a": 0, "f": f, "rows": rows, "draw": draw}
    d.update(kw)
    return d
def px(*pts):
    out = {}
    for c, r, ch in pts:
        out[(c, r)] = ch
    return out
def line(c, r0, r1, chs):
    return [(c, r, chs[(r - r0) % len(chs)]) for r in range(r0, r1 + 1)]

S_LEGS = ["....TT..TT....", "....tt..TT....", "....BB..BB...."]
SE_LEGS = [".....TT.Tt....", ".....KB.KB...."]
E_LEGS = [".....ttt......", "......tTt.....", "......BBb....."]
NE_LEGS = [".....mm.tt....", ".....bb.BB...."]
N_LEGS = ["....mm..mm....", "....bb..bb...."]
S_NECK = "....cVkkVc...."
S_HIPS = "....UUuuUU...."

# --- Pipe: held to the mouth with both hands, the fingers move.
PIPE_S = px(*line(7, 11, 15, "kkkkw"))
PIPE = {
  "s": [
    F(0, 11, [S_NECK, "...cc54CCcc...", "...cCCCC78c...", S_HIPS] + S_LEGS, PIPE_S),
    F(0, 11, [S_NECK, "...cc55CCcc...", "...cCCCC88c...", S_HIPS] + S_LEGS, PIPE_S),
  ],
  "se": [
    F(1, 12, [".....VkkVc....", "....cC54Cc....", "...cCCCC7.....", ".....UUuUU...."] + SE_LEGS,
      px((9, 11, "k"), (9, 12, "k"), (10, 13, "k"), (10, 14, "k"), (11, 15, "w")), of=True),
    F(1, 12, [".....VkkVc....", "....cC55Cc....", "...cCCCC8.....", ".....UUuUU...."] + SE_LEGS,
      px((9, 11, "k"), (9, 12, "k"), (10, 13, "k"), (10, 14, "k"), (11, 15, "w")), of=True),
  ],
  "e": [
    F(1, 12, ["......CVk4....", ".....cCC54....", ".....UU......."] + E_LEGS,
      px((10, 10, "k"), (11, 11, "k"), (11, 12, "k"), (12, 13, "k"), (12, 14, "w"))),
    F(1, 12, ["......CVk5....", ".....cCC55....", ".....UU......."] + E_LEGS,
      px((10, 10, "k"), (11, 11, "k"), (11, 12, "k"), (12, 13, "k"), (12, 14, "w"))),
  ],
  "ne": [
    F(1, 12, [".....VVVC.....", "....ccccCC44..", "...88VcccC55..", "...88uuuuu...."] + NE_LEGS, {}, f=False),
    F(1, 12, [".....VVVC.....", "....ccccCC45..", "...88VcccC55..", "...88uuuuu...."] + NE_LEGS, {}, f=False),
  ],
  "n": [
    F(1, 12, ["...CCVVVVCC...", "..77CccccC44..", "..88CccccC55..", "....uuuuuu...."] + N_LEGS, {}, f=False),
    F(1, 12, ["...CCVVVVCC...", "..78CccccC45..", "..88CccccC55..", "....uuuuuu...."] + N_LEGS, {}, f=False),
  ],
}

# --- Drum: a frame drum in the left hand at the chest, the right hand strikes it.
def drum_s(c, r):  # a round drum seen face on, 4x4, top-left corner (c, r)
    return [(c + 1, r, "k"), (c + 2, r, "k"), (c, r + 1, "k"), (c + 1, r + 1, "r"), (c + 2, r + 1, "r"), (c + 3, r + 1, "k"),
            (c, r + 2, "k"), (c + 1, r + 2, "r"), (c + 2, r + 2, "R"), (c + 3, r + 2, "k"), (c + 1, r + 3, "k"), (c + 2, r + 3, "k")]
DRUM = {
  "s": [
    F(0, 11, [S_NECK, "...44CCCC7c...", "...5cCCCC8c...", S_HIPS] + S_LEGS, px(*drum_s(9, 11))),
    F(0, 11, [S_NECK, "...ccCCCC7c...", "...c5CC44.c...", S_HIPS] + S_LEGS, px(*drum_s(9, 11))),
  ],
  "se": [
    F(1, 12, [".....VkkVc....", "...44CCCC7....", "...5cCCCC8....", ".....UUuUU...."] + SE_LEGS, px(*drum_s(9, 11))),
    F(1, 12, [".....VkkVc....", "....cCCCC7....", "....c5C448....", ".....UUuUU...."] + SE_LEGS, px(*drum_s(9, 11))),
  ],
  "e": [
    F(1, 12, ["....44CVk.....", ".....5CCc.....", ".....UU......."] + E_LEGS,
      px((10, 11, "k"), (10, 12, "r"), (10, 13, "r"), (10, 14, "k"), (11, 12, "k"), (11, 13, "k"))),
    F(1, 12, ["......CVk.....", ".....cC44.....", ".....UU......."] + E_LEGS,
      px((10, 11, "k"), (10, 12, "r"), (10, 13, "r"), (10, 14, "k"), (11, 12, "k"), (11, 13, "k"))),
  ],
  "ne": [
    F(1, 12, [".44..VVVC.....", "..5cccccCC77..", "...cVcccC.88..", "....uuuuu....."] + NE_LEGS, px(*drum_s(10, 11)), f=False),
    F(1, 12, [".....VVVC.....", "...cccccCC77..", "..44VcccC.88..", "....uuuuu....."] + NE_LEGS, px(*drum_s(10, 11)), f=False),
  ],
  "n": [
    F(1, 12, ["44.CCVVVVCC...", ".5CCCccccC77..", "...CCccccC88..", "....uuuuuu...."] + N_LEGS, px(*drum_s(10, 11)), f=False),
    F(1, 12, ["...CCVVVVCC...", "...CCccccC77..", "..44CccccC88..", "....uuuuuu...."] + N_LEGS, px(*drum_s(10, 11)), f=False),
  ],
}

# --- Gusli: hung at the belly on a strap, wing-shaped, both hands pluck over the strings.
GUS_S = [(c, 13, "s" if c % 2 else "W") for c in range(3, 11)] + [(c, 14, "d") for c in range(3, 11)] + [(c, 15, "k") for c in range(4, 10)] + [(2, 13, "k"), (11, 12, "k"), (11, 13, "k")]
GUSLI = {
  "s": [
    F(0, 11, [S_NECK, "...ccCCCCcc...", "...cC44CC77...", S_HIPS] + S_LEGS, px(*GUS_S)),
    F(0, 11, [S_NECK, "...ccCCCCcc...", "...c44CCC77...", S_HIPS] + S_LEGS, px(*GUS_S)),
  ],
  "se": [
    F(1, 12, [".....VkkVc....", "....cCCCCc....", "....c44CC77...", ".....UUuUU...."] + SE_LEGS,
      px(*([(c, 13, "s" if c % 2 else "W") for c in range(4, 12)] + [(c, 14, "d") for c in range(4, 12)] + [(c, 15, "k") for c in range(5, 11)] + [(12, 12, "k"), (12, 13, "k")]))),
    F(1, 12, [".....VkkVc....", "....cCCCCc....", "....44CCC77...", ".....UUuUU...."] + SE_LEGS,
      px(*([(c, 13, "s" if c % 2 else "W") for c in range(4, 12)] + [(c, 14, "d") for c in range(4, 12)] + [(c, 15, "k") for c in range(5, 11)] + [(12, 12, "k"), (12, 13, "k")]))),
  ],
  "e": [
    F(1, 12, ["......CVk.....", ".....cC44.....", ".....UU......."] + E_LEGS,
      px((9, 13, "s"), (10, 13, "W"), (11, 13, "s"), (12, 12, "k"), (9, 14, "d"), (10, 14, "d"), (11, 14, "d"), (12, 13, "k"))),
    F(1, 12, ["......CVk.....", ".....cCC44....", ".....UU......."] + E_LEGS,
      px((9, 13, "s"), (10, 13, "W"), (11, 13, "s"), (12, 12, "k"), (9, 14, "d"), (10, 14, "d"), (11, 14, "d"), (12, 13, "k"))),
  ],
  "ne": [
    F(1, 12, [".....VVVC.....", "....ccccCCC...", "...88VcccC44..", "...88uuuuu...."] + NE_LEGS, {}, f=False),
    F(1, 12, [".....VVVC.....", "....ccccCCC...", "...87VcccC45..", "...88uuuuu...."] + NE_LEGS, {}, f=False),
  ],
  "n": [
    F(1, 12, ["...CCVVVVCC...", "...CCccccCC...", "..77CccccC44..", "..88uuuuuu...."] + N_LEGS, {}, f=False),
    F(1, 12, ["...CCVVVVCC...", "...CCccccCC...", "..78CccccC45..", "..88uuuuuu...."] + N_LEGS, {}, f=False),
  ],
}
# --- Flute: held across to the figure's right, blown at its side, the fingers of both hands moving.
FLUTE = {
  "s": [
    F(0, 11, ["....cVkkVc....", "..54cC87Ccc...", "..cccCCCCcc...", S_HIPS] + S_LEGS,
      px((-1, 11, "w"), *[(c, 11, "r" if c % 3 else "d") for c in range(0, 8)], (8, 11, "w"))),
    F(0, 11, ["....cVkkVc....", "..55cC88Ccc...", "..cccCCCCcc...", S_HIPS] + S_LEGS,
      px((-1, 11, "w"), *[(c, 11, "r" if c % 3 else "d") for c in range(0, 8)], (8, 11, "w"))),
  ],
  "se": [
    F(1, 12, [".....VkkVc....", "...54C87Cc....", "...ccCCCc.....", ".....UUuUU...."] + SE_LEGS,
      px((10, 11, "w"), (9, 11, "r"), (8, 11, "d"), (7, 11, "r"), (6, 12, "r"), (5, 12, "d"), (4, 12, "r"), (3, 13, "r"), (2, 13, "r"), (1, 13, "w")), of=True),
    F(1, 12, [".....VkkVc....", "...55C88Cc....", "...ccCCCc.....", ".....UUuUU...."] + SE_LEGS,
      px((10, 11, "w"), (9, 11, "r"), (8, 11, "d"), (7, 11, "r"), (6, 12, "r"), (5, 12, "d"), (4, 12, "r"), (3, 13, "r"), (2, 13, "r"), (1, 13, "w")), of=True),
  ],
  "e": [
    F(1, 12, ["......CVk7....", ".....cCC.54...", ".....UU......."] + E_LEGS,
      px((9, 11, "w"), (10, 11, "r"), (11, 12, "d"), (12, 13, "r"), (13, 14, "r"), (14, 15, "w"))),
    F(1, 12, ["......CVk8....", ".....cCC.55...", ".....UU......."] + E_LEGS,
      px((9, 11, "w"), (10, 11, "r"), (11, 12, "d"), (12, 13, "r"), (13, 14, "r"), (14, 15, "w"))),
  ],
  "ne": [
    F(1, 12, [".....VVVC.44..", "....ccccCCc5..", ".....VcccC....", "....uuuuu....."] + NE_LEGS,
      px(*[(c, 11, "r" if c % 3 else "d") for c in range(9, 15)], (15, 11, "w")), f=False),
    F(1, 12, [".....VVVC.45..", "....ccccCCc5..", ".....VcccC....", "....uuuuu....."] + NE_LEGS,
      px(*[(c, 11, "r" if c % 3 else "d") for c in range(9, 15)], (15, 11, "w")), f=False),
  ],
  "n": [
    F(1, 12, ["...CCVVVVCC44.", "...CCccccCCc5.", "...CCccccCC...", "....uuuuuu...."] + N_LEGS,
      px(*[(c, 11, "r" if c % 3 else "d") for c in range(9, 15)], (15, 11, "w")), f=False),
    F(1, 12, ["...CCVVVVCC45.", "...CCccccCCc5.", "...CCccccCC...", "....uuuuuu...."] + N_LEGS,
      px(*[(c, 11, "r" if c % 3 else "d") for c in range(9, 15)], (15, 11, "w")), f=False),
  ],
}

# --- Kalimba: a little box in both hands before the belly, the thumbs plucking its tongues in turn.
def box(c, r):  # 4x4: the tongues over the box's face
    return [(c, r, "s"), (c + 1, r, "w"), (c + 2, r, "s"), (c + 3, r, "w"), (c, r + 1, "s"), (c + 1, r + 1, "s"), (c + 2, r + 1, "s"), (c + 3, r + 1, "s"),
            (c, r + 2, "W"), (c + 1, r + 2, "k"), (c + 2, r + 2, "W"), (c + 3, r + 2, "W"), (c, r + 3, "w"), (c + 1, r + 3, "w"), (c + 2, r + 3, "w"), (c + 3, r + 3, "d")]
KALIMBA = {
  "s": [
    F(0, 11, [S_NECK, "...ccCC44Cc...".replace("44", "CC"), "...c4CCCCcc...", "....5UuuU7...."] + S_LEGS, px(*box(5, 12))),
    F(0, 11, [S_NECK, "...ccCCCCcc...", "...ccCCCC7c...", "....4UuuU8...."] + S_LEGS, px(*box(5, 12))),
  ],
  "se": [
    F(1, 12, [".....VkkVc....", "....cCCCCc....", "....c4CCCc....", ".....5UuUU7..."] + SE_LEGS, px(*box(6, 13))),
    F(1, 12, [".....VkkVc....", "....cCCCCc....", "....ccCCCc7...", ".....4UuUU8..."] + SE_LEGS, px(*box(6, 13))),
  ],
  "e": [
    F(1, 12, ["......CVk.....", ".....cC44.....", ".....UU......."] + E_LEGS,
      px((9, 13, "s"), (10, 12, "s"), (11, 12, "s"), (9, 14, "W"), (10, 13, "W"), (11, 13, "w"), (10, 14, "w"), (11, 14, "d"))),
    F(1, 12, ["......CVk.....", ".....cCC......", ".....UU54....."] + E_LEGS,
      px((9, 13, "s"), (10, 12, "s"), (11, 12, "s"), (9, 14, "W"), (10, 13, "W"), (11, 13, "w"), (10, 14, "w"), (11, 14, "d"))),
  ],
  "ne": [
    F(1, 12, [".....VVVC.....", "....ccccCCC...", "....cVcccCc...", "....uuuuu44..."] + NE_LEGS, {}, f=False),
    F(1, 12, [".....VVVC.....", "....ccccCCC...", "....cVcccC44..", "....uuuuu....."] + NE_LEGS, {}, f=False),
  ],
  "n": [
    F(1, 12, ["...CCVVVVCC...", "...CCccccCC...", "...7CccccCc...", "....uuuuuu...."] + N_LEGS, {}, f=False),
    F(1, 12, ["...CCVVVVCC...", "...CCccccCC...", "...cCccccC4...", "....uuuuuu...."] + N_LEGS, {}, f=False),
  ],
}

# --- Lyre: stood on the left arm against the shoulder, the right hand plucks its strings.
def lyre(c, r):  # 5 wide, 7 high: the yoke, two horns, the strings, the sound box
    out = [(c + i, r, "W") for i in range(5)]
    for y in range(1, 5):
        out += [(c, r + y, "k"), (c + 1, r + y, "s"), (c + 2, r + y, "d"), (c + 3, r + y, "s"), (c + 4, r + y, "k")]
    out += [(c, r + 5, "w"), (c + 1, r + 5, "W"), (c + 2, r + 5, "W"), (c + 3, r + 5, "W"), (c + 4, r + 5, "w"),
            (c + 1, r + 6, "d"), (c + 2, r + 6, "d"), (c + 3, r + 6, "d")]
    return out
LYRE = {
  "s": [
    F(0, 11, [S_NECK, "...ccCCC44....", "...cCCCCC5c7..", S_HIPS] + S_LEGS, px(*lyre(10, 10))),
    F(0, 11, [S_NECK, "...ccCCCCc....", "...cCCCC544c7.", S_HIPS] + S_LEGS, px(*lyre(10, 10))),
  ],
  "se": [
    F(1, 12, [".....VkkVc....", "....cCC44.....", "....cCCC5.7...", ".....UUuUU...."] + SE_LEGS, px(*lyre(9, 10))),
    F(1, 12, [".....VkkVc....", "....cCCCC.....", "....cCC544.7..", ".....UUuUU...."] + SE_LEGS, px(*lyre(9, 10))),
  ],
  "e": [
    F(1, 12, ["......CVk44...", ".....cCC5.....", ".....UU......."] + E_LEGS,
      px(*[(10 + i, 11, "W") for i in range(3)], *[(10, y, "s") for y in range(12, 14)], *[(11, y, "d") for y in range(12, 14)],
         *[(12, y, "k") for y in range(12, 14)], (10, 14, "W"), (11, 14, "W"), (12, 14, "w"), (10, 15, "d"), (11, 15, "d"))),
    F(1, 12, ["......CVk.....", ".....cCC544...", ".....UU......."] + E_LEGS,
      px(*[(10 + i, 11, "W") for i in range(3)], *[(10, y, "s") for y in range(12, 14)], *[(11, y, "d") for y in range(12, 14)],
         *[(12, y, "k") for y in range(12, 14)], (10, 14, "W"), (11, 14, "W"), (12, 14, "w"), (10, 15, "d"), (11, 15, "d"))),
  ],
  "ne": [
    F(1, 12, ["..77.VVVC.....", "...8ccccCCC...", ".....VcccC44..", "....uuuuu....."] + NE_LEGS, px(*lyre(0, 9)), f=False),
    F(1, 12, ["..77.VVVC.....", "...8ccccCCC4..", ".....VcccC.5..", "....uuuuu....."] + NE_LEGS, px(*lyre(0, 9)), f=False),
  ],
  "n": [
    F(1, 12, ["...CCVVVVCC...", "..7CCccccCC...", "...CCccccC44..", "....uuuuuu...."] + N_LEGS, px(*lyre(-1, 9)), f=False),
    F(1, 12, ["...CCVVVVCC...", "..7CCccccCC4..", "...CCccccC.5..", "....uuuuuu...."] + N_LEGS, px(*lyre(-1, 9)), f=False),
  ],
}

# --- Bells: a rail of little bronze bells in the left hand before the belly, the right strikes them with a stick.
def rail(c, r, n):
    out = [(c + i, r, "W" if i % 2 else "w") for i in range(2 * n + 1)]
    for i in range(n):
        out += [(c + 2 * i, r + 1, "B"), (c + 2 * i, r + 2, "b")]
    return out
BELLS = {
  "s": [
    F(0, 11, [S_NECK, "...44CCCCcc...", "...5CCCCCCc...", "....UUuuUU77.."] + S_LEGS, px(*rail(4, 13, 4), (5, 11, "w"), (6, 12, "d"))),
    F(0, 11, [S_NECK, "...ccC44CCc...", "...cCC5CCCc...", "....UUuuUU77.."] + S_LEGS, px(*rail(4, 13, 4), (8, 11, "w"), (9, 12, "d"))),
  ],
  "se": [
    F(1, 12, [".....VkkVc....", "....44CCCc....", "....5CCCCc....", ".....UUuUU77.."] + SE_LEGS, px(*rail(5, 14, 4)[:-1], (6, 12, "w"), (7, 13, "d"))),
    F(1, 12, [".....VkkVc....", "....cCC44c....", "....cCC5Cc....", ".....UUuUU77.."] + SE_LEGS, px(*rail(5, 14, 4)[:-1], (9, 12, "w"), (10, 13, "d"))),
  ],
  "e": [
    F(1, 12, ["......CVk44...", ".....cCC5.....", ".....UU......."] + E_LEGS, px(*rail(9, 13, 2), (11, 11, "w"), (12, 12, "d"))),
    F(1, 12, ["......CVk.....", ".....cC44.....", ".....UU......."] + E_LEGS, px(*rail(9, 13, 2), (9, 11, "w"), (10, 12, "d"))),
  ],
  "ne": [
    F(1, 12, [".....VVVC44...", "....ccccCC5...", "....cVcccC....", "....uuuuu....."] + NE_LEGS, px(*rail(9, 14, 2)), f=False),
    F(1, 12, [".....VVVC.....", "....ccccCC44..", "....cVcccC5...", "....uuuuu....."] + NE_LEGS, px(*rail(9, 14, 2)), f=False),
  ],
  "n": [
    F(1, 12, ["...CCVVVVCC44.", "...CCccccCC5..", "..77CccccC....", "....uuuuuu...."] + N_LEGS, {}, f=False),
    F(1, 12, ["...CCVVVVCC...", "...CCccccCC44.", "..77CccccC5...", "....uuuuuu...."] + N_LEGS, {}, f=False),
  ],
}
ALL = {"pipe": PIPE, "drum": DRUM, "gusli": GUSLI, "flute": FLUTE, "kalimba": KALIMBA, "lyre": LYRE, "bells": BELLS}
for name, data in ALL.items():
    for d, frs in data.items():
        for i, f in enumerate(frs):
            assert f["top"] + len(f["rows"]) == 18, (name, d, i)
            assert all(len(r) == 14 for r in f["rows"]), (name, d, i, [len(r) for r in f["rows"]])
