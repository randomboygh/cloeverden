"""The playing cards of durak and poker (src/client/ui/things/card_face.gd), drawn as pixels and saved as the parts a card is laid of,
assets/ui/playing_cards.png: python3 tools/art/board/playing_cards.py

Three looks, picked in the settings (the user's pick 2026-12-30): plain ones, the forest court (usual suits; a hare, a fox and a
bear for the jack, the queen and the king) and forest suits (a leaf, an acorn, a berry and a flower with the same court). A
card is W by H: its paper, the rank's sign, the small suit under it and the large one or the court's head. The signs of the
ranks are white, drawn in the suit's colour, since they are letters of the player's language. The rows of the picture are told by
the numbers of card_face.gd.
"""
import os
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "../../../assets/ui/playing_cards.png")
W, H = 26, 34
def h(s): return tuple(int(s[i:i+2], 16) for i in (1, 3, 5)) + (255,)
def rows(t): return [r for r in t.strip("\n").split("\n")]
S7={'s':"""
...#...
..###..
.#####.
#######
#######
.#.#.#.
..###..""",'h':"""
.##.##.
#######
#######
#######
.#####.
..###..
...#...""",'d':"""
...#...
..###..
.#####.
#######
.#####.
..###..
...#...""",'c':"""
..###..
..###..
##.#.##
#######
##.#.##
...#...
..###.."""}
S13={'s':"""
......#......
.....###.....
....#####....
...#######...
..#########..
.###########.
#############
#############
#############
.####.#.####.
..##..#..##..
.....###.....
....#####....""",'h':"""
..###...###..
.#####.#####.
#############
#############
#############
#############
.###########.
.###########.
..#########..
...#######...
....#####....
.....###.....
......#......""",'d':"""
......#......
.....###.....
....#####....
...#######...
..#########..
.###########.
#############
.###########.
..#########..
...#######...
....#####....
.....###.....
......#......""",'c':"""
.....###.....
....#####....
....#####....
....#####....
.##..###..##.
####.###.####
#############
#############
####.###.####
.##...#...##.
......#......
.....###.....
....#####...."""}
INK={'s':h('#2b2a38'),'c':h('#2b2a38'),'h':h('#b3262e'),'d':h('#b3262e')}
LIT={'s':h('#55546e'),'c':h('#55546e'),'h':h('#e0564f'),'d':h('#e0564f')}
SHD={'s':h('#17161f'),'c':h('#17161f'),'h':h('#7d1622'),'d':h('#7d1622')}
# forest suits: letters are colours
FC={'O':h('#3a2115'),'B':h('#a8692f'),'b':h('#cf9148'),'C':h('#6b4526'),'c':h('#8a6034'),'G':h('#3f7a34'),'g':h('#68a848'),'D':h('#24502a'),
 'R':h('#b3262e'),'r':h('#e0564f'),'d':h('#7d1622'),'Y':h('#dc9a26'),'y':h('#f4c95a'),'q':h('#a4651a'),'W':h('#fff4d8')}
F7={'s':"""
...D...
..gGD..
.ggGGD.
.gGgGD.
.gGGGD.
..GDD..
...D...""",'h':"""
...G...
.gGGGD.
.rRRRd.
rWRRWRd
.RRWRd.
..RRd..
...d...""",'d':"""
..yyY..
.yYYYq.
yYqqqYq
yYqCqYq
YYqqqYq
.YYYqq.
..Yqq..""",'c':"""
...C...
.ccCCO.
cCcCCCO
.bBBBO.
.bBBBO.
..BBO..
...O..."""}
F13={'s':"""
......D......
.....gGD.....
....ggGGD....
...ggGDGGD...
..ggGGDGGGD..
..gGDGDGDGD..
..gGGDDDGGD..
..gGDGDGDGD..
..gGGDDDGGD..
...gGGDGGD...
....GGDGD....
......D......
......D......""",'h':"""
......G......
...gGGGGGD...
..gGgGGGDGD..
.rrRGRRGRRRd.
rrRRRRRRRRRRd
rRRWRRRRWRRRd
rRRRRRWRRRRRd
.RRRRRRRRRRd.
.RRWRRRRWRRd.
..RRRRWRRRd..
...RRRRRRd...
....RRRdd....
.....ddd.....""",'d':"""
.....yyY.....
.yyY.yYY.yYq.
.yYYYyYYYYYq.
..YYYqqqYYq..
.yYYqCCCqYYY.
yyYqCcCcCqYYq
yYYqCCcCCqYYq
YYYqCcCcCqYYq
.YYYqCCCqYYq.
..YYYqqqYYq..
.yYYYYYYYYYq.
.YYq.YYq.Yqq.
.....Yqq.....""",'c':"""
......C......
.....CC......
...ccccCCO...
..ccCcCCCCO..
.ccCcCcCCCCO.
.cCcCCCCCCCO.
.OOOOOOOOOOO.
..bbBBBBBBO..
..bbBBBBBBO..
..bBBBBBBOO..
...BBBBBBO...
....BBBOO....
......O......"""}
A={'J':("""
..OOO...
.OHPO...
.OHPO...
.OHPHO..
.OHPHO..
..OHHO..
..OHHOOO
.OHHHHHH
.OHHHHHH
.OHHKHHH
.OHHKHHH
.OHHWWWH
.OHWWWPP
..OWWWWP
...OWWWK
.TTTOOOO
.TTTTTTT
..TtTTTT""",{'O':'#4a3a34','H':'#a99a8c','P':'#e0a09a','W':'#efe6d6','K':'#1c140d','T':'#4d7fae','t':'#7fb0d8'}),
'Q':("""
.O...Y.Y
OFO..YYY
OFFO.YrY
OFDFOYYY
OFDDFFFF
OFFFFFFF
OFFFFFFF
OFFFFFFF
OFFKKFFF
OWFFKFFF
OWWWFFFF
.OWWWWFF
..OWWWWF
...OWWWK
....OWWK
.TTTTOOO
.TTTTTTT
..TtTTTT""",{'O':'#5a2612','F':'#e08038','D':'#7a3a1c','W':'#fbeed6','K':'#1c140d','Y':'#f0be3c','r':'#c23a3a','T':'#8a3f78','t':'#c078ac'}),
'K':("""
...Y..YY
...YY.YY
...YYYYr
.OOYYYYY
OBBOOOOO
OBPBBBBB
OBBBBBBB
.OBBBBBB
.OBBKKBB
.OBBBKBB
.OBBBLLL
.OBBLLKK
.OBBLLKK
..OBLLLK
...OBLLL
.TTTOOOO
.TTTTTTT
..TtTTTT""",{'O':'#33190d','B':'#8a5530','P':'#c98a5c','L':'#d8ab78','K':'#1c140d','Y':'#f0be3c','r':'#3a7fc2','T':'#a8323a','t':'#e0665c'})}
# The signs of the ranks: the numbers, then the letters of the languages.
SIGNS = {
 "2": "####. ....# ....# .###. #.... #.... #####", "3": "####. ....# ....# .###. ....# ....# ####.", "4": "#..#. #..#. #..#. ##### ...#. ...#. ...#.",
 "5": "##### #.... ####. ....# ....# ....# ####.", "6": ".###. #.... #.... ####. #...# #...# .###.", "7": "##### ....# ...#. ..#.. ..#.. ..#.. ..#..",
 "8": ".###. #...# #...# .###. #...# #...# .###.", "9": ".###. #...# #...# .#### ....# ....# .###.", "10": "#..##. #.#..# #.#..# #.#..# #.#..# #.#..# #..##.",
 "J": "..### ...#. ...#. ...#. ...#. #..#. .##..", "Q": ".###. #...# #...# #...# #.#.# #..#. .##.#", "K": "#...# #..#. #.#.. ##... #.#.. #..#. #...#",
 "A": ".###. #...# #...# ##### #...# #...# #...#", "B": "####. #...# #...# ####. #...# #...# ####.", "D": "####. #...# #...# #...# #...# #...# ####.",
 "V": "#...# #...# #...# #...# #...# .#.#. ..#..", "R": "####. #...# #...# ####. #.#.. #..#. #...#", "W": "#...# #...# #...# #.#.# #.#.# ##.## #...#",
 "T": "##### ..#.. ..#.. ..#.. ..#.. ..#.. ..#..", "Д": ".###. .#.#. .#.#. .#.#. .#.#. ##### #...#",
}
def put(im,rs,x,y,pal):
    for j,r in enumerate(rs):
        for i,c in enumerate(r):
            if c in pal: im.putpixel((x+i,y+j),pal[c])
def shaded(im,rs,x,y,s):
    n=len(rs)
    at=lambda i,j: 0<=j<n and 0<=i<len(rs[j]) and rs[j][i]=='#'
    for j,r in enumerate(rs):
        for i,c in enumerate(r):
            if c!='#': continue
            k=INK[s]
            if n>7:
                if not at(i-1,j) or not at(i,j-1): k=LIT[s] if i<=n//2 else INK[s]
                elif not at(i+1,j) or not at(i,j+1): k=SHD[s]
            im.putpixel((x+i,y+j),k)
PAPER,PSH,PED,PLT=h('#f4e8cc'),h('#dcc9a0'),h('#5e4630'),h('#fff8e6')
# How many pixels of a row are cut off at each end, from the card's top down (its foot the same): the round corners.
ROUND = [4, 2, 1, 1]
def inside(x, y, w=W, h=H, cut=ROUND):
    row = min(y, h - 1 - y)
    off = cut[row] if 0 <= row < len(cut) else 0
    return 0 <= row and off <= x < w - off
def rim(x, y, w=W, h=H, cut=ROUND):
    return inside(x, y, w, h, cut) and not all(inside(x + i, y + j, w, h, cut) for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))
def blank(fill=PAPER):
    im=Image.new('RGBA',(W,H))
    for y in range(H):
        for x in range(W):
            if not inside(x, y): continue
            near = lambda i, j: rim(x + i, y + j)
            im.putpixel((x, y), PED if rim(x, y) else PLT if near(-1, 0) or near(0, -1) else PSH if near(1, 0) or near(0, 1) else fill)
    return im
def outline(w, h, cut):
    """A white outline, drawn in the colour it is asked for: an empty place, the frame round a card."""
    im = Image.new("RGBA", (w, h))
    for y in range(h):
        for x in range(w):
            if rim(x, y, w, h, cut): im.putpixel((x, y), (255, 255, 255, 255))
    return im
def back():
    im=blank(h('#2d4f7c')); D,M,L=h('#223c63'),h('#4a74a8'),h('#e9d9a8')
    for y in range(2,H-2):
        for x in range(2,W-2):
            # A light line along the edge, two pixels in.
            if rim(x-2,y-2,W-4,H-4,[2,1]): im.putpixel((x,y),L)
            elif not inside(x-2,y-2,W-4,H-4,[2,1]): continue
            elif (x+y)%6==0 or (x-y)%6==0+3-3: im.putpixel((x,y),D)
    fir=rows("""
.....L.....
....LLL....
...LLLLL...
....LLL....
...LLLLL...
..LLLLLLL..
...LLLLL...
..LLLLLLL..
.LLLLLLLLL.
.....l.....
.....l.....""")
    put(im,[r[:] for r in fir],8,12,{'L':L,'l':h('#b99b62')})

    return im
# chips: slices of a branch, 1 5 25 100
def chip(ring,wood,lit):
    t=rows("""
...OOOOOO...
.OORRllRROO.
ORRllllllRRO
ORllLLLLllRO
ORllLllLllRO
ORRllLLllRRO
ODRRllllRRDO
ODDDRRRRDDDO
.OODDDDDDOO.
...OOOOOO...""")
    im=Image.new('RGBA',(12,10)); put(im,t,0,0,{'O':h('#1c100a'),'R':h(ring),'D':tuple(int(v*.66) for v in h(ring)[:3])+(255,),'l':h(wood),'L':h(lit)}); return im

def sheet():
    """Row 0 the paper and the back; then the small suits (usual, forest), the large ones, the court of each suit, the crowns of the
    plain look, the ranks' signs, the chips and the two outlines."""
    im = Image.new("RGBA", (W * 12, 170))
    im.paste(blank(), (0, 0)); im.paste(back(), (W, 0))
    im.paste(outline(W, H, ROUND), (0, 100)); im.paste(outline(W + 4, H + 4, [5, 3, 2, 1, 1]), (W, 100))
    for i, s in enumerate("schd"):
        shaded(im, rows(S7[s]), i * 8, 34, s); put(im, rows(F7[s]), 32 + i * 8, 34, FC)
        shaded(im, rows(S13[s]), i * 14, 42, s); put(im, rows(F13[s]), 56 + i * 14, 42, FC)
        for j, r in enumerate("JQK"):
            rs, pal = A[r]
            col = {"s": ("#3a4a7a", "#6f83bd"), "c": ("#2f6a4a", "#5fa27a"), "h": ("#a8323a", "#e0665c"), "d": ("#b8702a", "#e8a552")}[s]
            put(im, [a + a[:-1][::-1] for a in rows(rs)], (i * 3 + j) * 16, 56, {k: h(v) for k, v in dict(pal, T=col[0], t=col[1]).items()})
    for j, cr in enumerate((["..TTT..", ".TTTTT.", "TTTTTTT"], ["..Y.Y..", ".YYYYY.", ".YYYYY."], ["Y..Y..Y", "YY.Y.YY", "YYYYYYY", "YYYYYYY"])):
        put(im, cr, j * 8, 76 + 4 - len(cr), {"Y": h("#d99a26"), "T": h("#4d7fae")})
    for i, k in enumerate(SIGNS):
        put(im, SIGNS[k].split(), i * 7, 82, {"#": h("#ffffff")})
    for i, k in enumerate(["#d9c29a", "#b3363a", "#3f7a4a", "#2f3a5e"]):
        im.paste(chip(k, "#cf9f62", "#9c6a38"), (i * 12, 90))
    return im.crop((0, 0, W * 12, 140))

if __name__ == "__main__":
    sheet().save(OUT)
