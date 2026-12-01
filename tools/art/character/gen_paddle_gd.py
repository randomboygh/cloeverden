"""gen_paddle_gd.py <data module> <out .gd>: writes tools/art/player_paddle_art.gd from a paddling data module
(PADDLE: by drawn direction, eight frames {bob, top, rows, oar | oar_back: {at, rows}}, see paddle_a)."""
import sys as _s
_s.path.insert(0, __file__.rsplit("/", 1)[0])
import importlib
import sys

data = importlib.import_module(sys.argv[1])
out = sys.argv[2]
DIRS = ["s", "se", "e", "ne", "n"]
# The waistband's row of the sit each direction keeps (as the rowing's, gen_row_gd.py), and the waistband
# where it is on the last row, under the feet.
HIPS = {"s": 16, "se": 17, "e": 16, "ne": 17, "n": 17}
WAIST = {"se": ".....UUuUU....", "ne": ".....uuuuu....", "n": "....uuuuuu...."}
# The box's corner in the frame (PlayerArt.ORIGIN): the oar's place is in the frame's pixels.
ORIGIN = (9, 14)


def hand(rows, top, digits):
    """The fist's lowest pixel nearest the body's middle, or None."""
    pts = [(x, top + y) for y, r in enumerate(rows) for x, c in enumerate(r) if c in digits]
    if not pts:
        return None
    low = max(p[1] for p in pts)
    xs = [p[0] for p in pts if p[1] == low]
    return [min(xs, key=lambda v: abs(v - 6.5)), low]


lines = []
for d in DIRS:
    lines.append(f'\t"{d}": [')
    for f in data.PADDLE[d]:
        rows = list(f["rows"])
        top = f["top"]
        assert top + len(rows) == 18, (d, top, len(rows))
        assert all(len(r) == 14 for r in rows), d
        last = "".join(c if c in "456789" else "." for c in rows[-1])
        if d in WAIST:
            last = "".join(c if c != "." else w for c, w in zip(last, WAIST[d]))
        rows[-1] = last
        bob = f["bob"]
        neck = top if d == "s" else 11 + bob
        hands = []
        for digits in ("456", "789"):
            h = hand(rows, top, digits)
            hands.append([h[0], h[1] - bob] if h else [6, 14])
        lines.append(f'\t\t{{"bob": {bob}, "top": {top}, "neck": {min(neck, HIPS[d] - 2)}, "hips": {HIPS[d]}, '
                     f'"hands": [[{hands[0][0]}, {hands[0][1]}], [{hands[1][0]}, {hands[1][1]}]], "rows": [')
        for row in rows:
            lines.append(f'\t\t\t"{row}",')
        lines.append("\t\t],")
        for key in ("oar", "oar_back"):
            if key in f:
                o = f[key]
                lines.append(f'\t\t"{key}": {{"at": [{o["at"][0] + ORIGIN[0]}, {o["at"][1] + ORIGIN[1]}], "rows": [')
                for row in o["rows"]:
                    lines.append(f'\t\t\t"{row}",')
                lines.append("\t\t]},")
        lines.append("\t\t},")
    lines.append("\t],")
body = "\n".join(lines)
src = f'''extends RefCounted
## The paddling (a vessel of one oar, its item's `oars` 1: the raft), drawn whole as the
## rowing is (RowArt): eight frames for each drawn direction (PlayerArt.VIEW), the west
## ones mirrored, played in time with the strokes (Boats.paddle_stroke): four of a stroke on
## the right side (the catch forward, the pull, the blade out behind, carried forward over
## the water), four on the left, as from a canoe (plan/backlog.md, answer 2). The body
## sits as in the rowing, its legs the sit's; the fists hold the oar, the far one on its
## grip and the stroke side's down its shaft.
##
## A frame is the rowing's (RowArt: `bob`, `top`, `neck`, `hips`, `hands`, `rows`) with the
## oar in `oar`, drawn over the body, or in `oar_back`, behind it (the far side of a body
## turned away): its rows of PlayerArt.INK letters from frame pixel `at`, not cut to the
## figure's box. What would be under the feet's row is under the deck, not drawn.
## Written by tools/art/character/gen_paddle_gd.py from a data module there.

const FormsArt := preload("res://tools/art/player_forms_art.gd")

## The frames by drawn direction: the right side's stroke, then the left's.
const FRAMES := {{
{body}
}}


## Frame `i` of the paddling drawn in direction `dir` (a drawn one), or {{}}.
static func frame(dir: String, i: int) -> Dictionary:
	var frames: Array = FRAMES.get(dir, [])
	return frames[i] if i >= 0 and i < frames.size() else {{}}


## The rows of frame `f` for a body of build `build` and figure `figure`
## (FormsArt.body) drawn in direction `dir`, from row `top`.
static func rows(f: Dictionary, dir: String, build: String, figure: String) -> Array:
	return FormsArt.body(f.rows, dir, build, figure, f.neck - f.top, f.hips - f.top)
'''
open(out, "w").write(src)
print("wrote", out)
