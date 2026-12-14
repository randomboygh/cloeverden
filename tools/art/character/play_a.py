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
ALL = {"pipe": PIPE, "drum": DRUM, "gusli": GUSLI}
for name, data in ALL.items():
    for d, frs in data.items():
        for i, f in enumerate(frs):
            assert f["top"] + len(f["rows"]) == 18, (name, d, i)
            assert all(len(r) == 14 for r in f["rows"]), (name, d, i, [len(r) for r in f["rows"]])
