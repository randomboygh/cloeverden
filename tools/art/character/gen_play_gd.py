"""Writes tools/art/player_play_art.gd from a play data module (work_proto frames: rows from box
row `top`, `bob` with the stand's drop, `f` the instrument in front of the body, `of` the other
hand in front, `draw` the instrument's pixels {(box column, box row): ToolArt-like letter}).
python3 -I gen_play_gd.py <module> <out.gd>"""
import sys as _s; _s.path.insert(0, __file__.rsplit("/", 1)[0])
import importlib, sys
data = importlib.import_module(sys.argv[1]).ALL
out = sys.argv[2]
# The box's origin in the frame (PlayerArt.ORIGIN): an instrument's `at` is in frame pixels.
ORIGIN = (9, 14)
# The draft's letters (work_proto.TINK, with R and r as play_gif.py has them) as PlayerArt.INK's
# instrument letters, in the oar's layers.
LETTER = {"k": "!", "w": "$", "W": "&", "d": "*", "s": "~", "R": "^", "r": "?", "B": "(", "b": ")"}
REST = {"s": [10, 14], "se": [9, 13], "e": [6, 14], "ne": [3, 14], "n": [3, 14]}
ANIM = {"pipe": "play_pipe", "drum": "play_drum", "gusli": "play_gusli", "flute": "play_flute", "kalimba": "play_kalimba",
        "lyre": "play_lyre", "bells": "play_bells"}


def hand(fr, digits):
    pts = [(x, fr["top"] + y) for y, r in enumerate(fr["rows"]) for x, c in enumerate(r) if c in digits]
    if not pts:
        return None
    low = max(p[1] for p in pts)
    xs = [p[0] for p in pts if p[1] == low]
    return [min(xs, key=lambda v: abs(v - 6.5)), low]


def first(fr, test):
    for y, r in enumerate(fr["rows"]):
        if any(test(c) for c in r):
            return fr["top"] + y
    return None


lines = []
for name, dirs in data.items():
    lines.append(f'\t"{ANIM[name]}": {{')
    for d in ["s", "se", "e", "ne", "n"]:
        lines.append(f'\t\t"{d}": [')
        for fr in dirs[d]:
            assert fr["top"] + len(fr["rows"]) == 18, (name, d, fr)
            bob = fr["bob"]
            r = hand(fr, "456") or REST[d]
            l = hand(fr, "789")
            r = [r[0], r[1] - bob]
            l = [l[0], l[1] - bob] if l else REST[d]
            hips = first(fr, lambda c: c in "Uu")
            neck = first(fr, lambda c: c not in ".456789")
            f = "true" if fr.get("f", True) else "false"
            extra = ', "of": %s' % ("true" if fr["of"] else "false") if "of" in fr else ""
            lines.append(f'\t\t\t{{"bob": {bob}, "top": {fr["top"]}, "neck": {neck}, "hips": {hips}, "hands": [{r}, {l}], "a": -1, "f": {f}{extra}, "bare": true, "rows": ['.replace("'", ""))
            for row in fr["rows"]:
                lines.append(f'\t\t\t\t"{row}",')
            lines.append("\t\t\t],")
            if fr["draw"]:
                xs = [p[0] for p in fr["draw"]]
                ys = [p[1] for p in fr["draw"]]
                x0, y0 = min(xs), min(ys)
                grid = [["."] * (max(xs) - x0 + 1) for _ in range(max(ys) - y0 + 1)]
                for (x, y), c in fr["draw"].items():
                    grid[y - y0][x - x0] = LETTER[c]
                key = "oar" if fr.get("f", True) else "oar_back"
                lines.append(f'\t\t\t"{key}": {{"at": [{ORIGIN[0] + x0}, {ORIGIN[1] + y0}], "rows": [')
                for g in grid:
                    lines.append(f'\t\t\t\t"{"".join(g)}",')
                lines.append("\t\t\t]},")
            lines.append("\t\t\t},")
        lines.append("\t\t],")
    lines.append("\t},")
body = "\n".join(lines)
src = f'''extends RefCounted
## Playing an instrument (decision 210, Music): the pipe at the mouth in both hands, the
## fingers moving; a frame drum in the left hand at the chest, the right striking it; gusli
## hung at the belly, both hands plucking; a flute held across; a kalimba between the thumbs; a lyre
## on the left arm; a rail of bells struck with a stick. Two frames for each drawn direction
## (PlayerArt.VIEW), the west ones mirrored, standing; an item's `play_anim` names its animation
## (player.yaml play_pipe ... play_bells), played as a gesture while its music goes
## on (Gestures.of). The user's pick of 2026-12-14 (draft 1 of the library's
## cloeverden-builds/character/anim/play-poses-1.gif).
##
## A frame is the eat's (EatArt: `bob`, `top`, `neck`, `hips`, `hands`, `a`, `f`, `of`,
## `rows`) with `bare`: the hands hold nothing of the bag (the instrument is drawn in the
## frame), and the instrument in `oar` over the body or in `oar_back` behind it (the raft's
## oar's layers, PaddleArt): its rows of PlayerArt.INK's instrument letters from frame
## pixel `at`. Written by tools/art/character/gen_play_gd.py from a data module there.

const FormsArt := preload("res://tools/art/player_forms_art.gd")

## The frames by animation and drawn direction.
const FRAMES := {{
{body}
}}


## Frame `i` of animation `anim` drawn in direction `dir` (a drawn one), or {{}}.
static func frame(anim: String, dir: String, i: int) -> Dictionary:
	var frames: Array = FRAMES.get(anim, {{}}).get(dir, [])
	return frames[i] if i >= 0 and i < frames.size() else {{}}


## The rows of frame `f` for a body of build `build` and figure `figure`
## (FormsArt.body) drawn in direction `dir`, from row `top`.
static func rows(f: Dictionary, dir: String, build: String, figure: String) -> Array:
	return FormsArt.body(f.rows, dir, build, figure, f.neck - f.top, f.hips - f.top)
'''
open(out, "w").write(src)
