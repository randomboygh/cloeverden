# Throwaway: writes the 20 ready blueprints as YAML letter layers.
import sys
F = {'n':0,'e':1,'s':2,'w':3}
class BP:
    def __init__(s, id, kind, level, parts, ground=0):
        s.id, s.kind, s.level, s.parts, s.ground = id, kind, level, parts, ground
        s.c = {}; s.things = []; s.extras = []; s.stretch = None
    def set(s, x, y, z, tok): s.c[(x, y, z)] = tok
    def box(s, x0, x1, y0, y1, z0, z1, tok):
        for x in range(x0, x1+1):
            for y in range(y0, y1+1):
                for z in range(z0, z1+1): s.set(x, y, z, tok)
    def ring(s, x0, x1, y0, y1, z0, z1, tok, inside=None):
        for x in range(x0, x1+1):
            for z in range(z0, z1+1):
                edge = x in (x0, x1) or z in (z0, z1)
                for y in range(y0, y1+1):
                    if edge: s.set(x, y, z, tok)
                    elif inside: s.set(x, y, z, inside)
    def thing(s, item, x, y, z, turn=0, extra=False):
        (s.extras if extra else s.things).append([item, x, y, z, turn])
    def gable_x(s, x0, x1, z0, z1, base, part, gable_part):
        # ridge along x over rows z0..z1 (eaves rows included), like places.cabin
        depth = z1 - z0 + 1
        for z in range(z0, z1+1):
            n, so = z - z0, z1 - z
            k = min(n, so, (depth)//2 - 1 if depth % 2 == 0 else depth//2)
            form = None if n == so else ('ramp s' if n < so else 'ramp n')
            for x in range(x0, x1+1):
                eaves = x in (x0, x1)
                gable = x in (x0+1, x1-1)
                if gable and z0 < z < z1 and k > 1:
                    for y in range(base, base+k-1): s.set(x, y, z, gable_part)
                lo = base + (k if eaves else max(k-1, 0))
                for y in range(lo, base+k): s.set(x, y, z, part)
                s.set(x, base+k, z, part + (' ' + form if form else ''))
    def hip(s, x0, x1, z0, z1, base, part, fill=None):
        # rings stepping in, ramps facing inward, hip corners
        y = base
        while x0 <= x1 and z0 <= z1:
            for x in range(x0, x1+1):
                for z in range(z0, z1+1):
                    edge = x in (x0, x1) or z in (z0, z1)
                    if not edge:
                        if fill: s.set(x, y, z, fill)
                        continue
                    if x0 == x1 and z0 == z1: s.set(x, y, z, part); continue
                    if x0 == x1 or z0 == z1:
                        # ridge line
                        if x0 == x1 and z0 != z1 and z in (z0, z1):
                            s.set(x, y, z, part + (' ramp s' if z == z0 else ' ramp n')); continue
                        if z0 == z1 and x0 != x1 and x in (x0, x1):
                            s.set(x, y, z, part + (' ramp e' if x == x0 else ' ramp w')); continue
                        s.set(x, y, z, part); continue
                    north, south, west, east = z == z0, z == z1, x == x0, x == x1
                    if north and west: t = 'hip s'   # rises toward s and next clockwise (w)? see below
                    elif north and east: t = 'hip w'
                    elif south and east: t = 'hip n'
                    elif south and west: t = 'hip e'
                    elif north: t = 'ramp s'
                    elif south: t = 'ramp n'
                    elif west: t = 'ramp e'
                    else: t = 'ramp w'
                    s.set(x, y, z, part + ' ' + t)
            x0 += 1; x1 -= 1; z0 += 1; z1 -= 1; y += 1
    def transpose(s):
        sw = {'n':'w','s':'e','e':'s','w':'n'}
        c = {}
        for (x,y,z),t in s.c.items():
            tk = t.split(' ')
            tk = [sw.get(k,k) for k in tk]
            c[(z,y,x)] = ' '.join(tk)
        s.c = c
        s.things = [[i,z,y,x,1-t if t in (0,1) else t] for i,x,y,z,t in s.things]
        s.extras = [[i,z,y,x,1-t if t in (0,1) else t] for i,x,y,z,t in s.extras]
        if s.stretch: s.stretch = s.stretch.replace('axis: z','axis: x')
    def roof(s, x0, x1, z0, z1, base, kind, side, part, gable_part=None, ring=None, open_ends=False):
        r = plans_roof(x0, x1, z0, z1, kind, side, eaves=ring is not None)
        for (x, dy, z), f in r.items():
            if f == 'wall' and open_ends: continue
            if f == 'wall':
                s.set(x, base+dy, z, gable_part or part)
            else:
                s.set(x, base+dy, z, part + ('' if f is None else ' %s %s' % (f[0], LET[f[1]])))
        if ring:
            # the walls' ring (rx0, rx1, rz0, rz1) filled up under the roof, so no gap shows between wall and slope
            rx0, rx1, rz0, rz1 = ring
            tops = {}
            for (x, dy, z), f in r.items():
                if f != 'wall': tops[(x, z)] = dy
            for (x, z), dy in tops.items():
                if (x in (rx0, rx1) and rz0 <= z <= rz1) or (z in (rz0, rz1) and rx0 <= x <= rx1):
                    for y in range(base, base+dy):
                        if (x, y, z) not in s.c: s.set(x, y, z, gable_part or part)
    def emit(s, out):
        xs = [k[0] for k in s.c] + [t[1] for t in s.things + s.extras]
        ys = [k[1] for k in s.c] + [t[2] for t in s.things + s.extras]
        zs = [k[2] for k in s.c] + [t[3] for t in s.things + s.extras]
        mx, my, mz = min(xs), min(min(ys), 0), min(zs)
        ys = ys + [0]
        W, H, D = max(xs)-mx+1, max(ys)-my+1, max(zs)-mz+1
        toks = sorted(set(s.c.values()))
        letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789'
        leg = {}
        for t in toks:
            if t == '.': continue
            leg[t] = letters[len(leg)]
        out.append(f"- id: {s.id}")
        out.append(f'  title: "[core.blueprints.{s.id}]"')
        out.append(f"  kind: {s.kind}")
        out.append(f"  level: {s.level}")
        out.append(f"  size: [{W}, {H}, {D}]")
        if s.ground - my: out.append(f"  ground: {s.ground - my}")
        out.append("  parts: {" + ", ".join(f"{k}: {v}" for k, v in s.parts.items()) + "}")
        if s.stretch: out.append(f"  stretch: {s.stretch}")
        out.append("  legend:" + ("" if leg else " {}"))
        for t, l in leg.items(): out.append(f'    {l}: "{t}"')
        out.append("  layers:" + ("" if s.c else " []"))
        if not s.c: H = 0
        for y in range(my, my+H):
            rows = []
            for z in range(mz, mz+D):
                r = ''
                for x in range(mx, mx+W):
                    t = s.c.get((x, y, z))
                    r += ' ' if t is None else ('.' if t == '.' else leg[t])
                rows.append('"' + r + '"')
            out.append("    - [" + ", ".join(rows) + "]")
        for key, lst in (('things', s.things), ('extras', s.extras)):
            if lst:
                out.append(f"  {key}:")
                for t in lst: out.append(f"    - [{t[0]}, {t[1]-mx}, {t[2]-my}, {t[3]-mz}, {t[4]}]")

LET = ['n','e','s','w']
def plans_roof(x0, x1, z0, z1, kind, side=0, eaves=False):
    """Port of Plans.roof (plans_shapes.gd): (x, dy, z) -> (form, face) with form None for a cube."""
    out = {}
    across_x = side % 2 == 1
    for x in range(x0, x1+1):
        for z in range(z0, z1+1):
            px, qx, pz, qz = x-x0, x1-x, z-z0, z1-z
            sx = 1 if px < qx else 3
            sz = 2 if pz < qz else 0
            f = None; walled = False
            if kind == 'shed':
                level = ((px if side == 1 else qx) if across_x else (pz if side == 2 else qz))
                f = ('ramp', side)
                walled = (pz == 0 or qz == 0) if across_x else (px == 0 or qx == 0)
                walled = walled or level == ((x1-x0) if across_x else (z1-z0))
            elif kind == 'gable':
                pp = px if across_x else pz; qq = qx if across_x else qz
                level = min(pp, qq)
                f = None if pp == qq else ('ramp', sx if across_x else sz)
                walled = (pz == 0 or qz == 0) if across_x else (px == 0 or qx == 0)
            else:
                dx = min(px, qx); dz = min(pz, qz); level = min(dx, dz)
                rx = dx == level and px != qx; rz = dz == level and pz != qz
                if rx and rz:
                    corner = (0 if sz == 0 else 1) if sx == 1 else (2 if sz == 2 else 3)
                    f = ('hip', corner)
                elif rx: f = ('ramp', sx)
                elif rz: f = ('ramp', sz)
            # A flat cell (a ridge, a hip's apex) flush with the tops of the slopes beside it, not a block above them.
            if f is None and level > 0:
                level -= 1
            out[(x, level, z)] = f
            if walled:
                for y in range(level): out[(x, y, z)] = 'wall'
    if eaves:
        # Over walls with eaves one cell out: the gable ends walled in on the walls' plane, one cell in, not on the eaves.
        moved = {}
        for (x, y, z), f in list(out.items()):
            if f != 'wall': continue
            del out[(x, y, z)]
            if x == x0: moved[(x+1, y, z)] = 'wall'
            elif x == x1: moved[(x-1, y, z)] = 'wall'
            elif z == z0: moved[(x, y, z+1)] = 'wall'
            elif z == z1: moved[(x, y, z-1)] = 'wall'
        for k, v in moved.items():
            if k not in out or out[k] == 'wall': out[k] = v
            else: out[(k[0], k[1], k[2])] = out[k]
    return out
B = []
# ---- Homes
b = BP('hut', 'home', 0, {'wall': 'materials:wattle'}); B.append(b)
for z in range(0, 4):
    b.set(0,1,z,'wall ramp e'); b.set(1,1,z,'wall'); b.set(3,1,z,'wall'); b.set(4,1,z,'wall ramp w')
    b.set(1,2,z,'wall ramp e'); b.set(3,2,z,'wall ramp w'); b.set(2,3,z,'wall')
    b.set(2,1,z,'.'); b.set(2,2,z,'.')
b.set(2,1,0,'wall'); b.set(2,2,0,'wall')
b.thing('tools:grass_mat', 2, 1, 1, 1, True)

b = BP('cabin', 'home', 2, {'wall': 'materials:log_wall', 'floor': 'materials:planks', 'roof': 'materials:roof_slate'}); B.append(b)
b.box(0,4,0,0,0,4,'floor down'); b.ring(0,4,1,3,0,4,'wall','.')
b.set(2,1,4,'.'); b.set(2,2,4,'.')
b.roof(-1,5,-1,5,4,'gable',0,'roof','wall',ring=(0,4,0,4))
b.thing('tools:door',2,1,4,0)
b.thing('tools:wooden_bed',1,1,1,0,True); b.thing('tools:chest',3,1,1,0,True)

b = BP('house', 'home', 5, {'wall': 'materials:planks', 'base': 'materials:cut_stone', 'floor': 'materials:planks', 'roof': 'materials:roof_tiles', 'chimney': 'materials:brick'}); B.append(b)
b.box(0,6,0,0,0,4,'base down'); b.box(1,5,0,0,1,3,'floor down')
b.ring(0,6,1,1,0,4,'base','.'); b.ring(0,6,2,4,0,4,'wall','.')
for y in (1,2): b.set(1,y,4,'.')
for x in (3,4):
    for y in (2,3): b.set(x,y,4,'.')
for y in (2,3): b.set(6,y,2,'.')
b.thing('tools:door',1,1,4,0); b.thing('tools:window_2x2',3,2,4,0); b.thing('tools:window_1x2',6,2,2,1)
b.roof(-1,7,-1,5,5,'gable',0,'roof','wall',ring=(0,6,0,4))
for y in range(1,10):
    if (5,y,0) in b.c and b.c[(5,y,0)].startswith('roof') and y>=7: pass
for y in range(5,10): b.set(5,y,0,'chimney')
b.thing('tools:fireplace',5,1,1,2)
b.thing('tools:wooden_bed',1,1,1,0,True); b.thing('tools:table',3,1,2,0,True)

b = BP('terem', 'home', 8, {'wall': 'materials:brick', 'wall_up': 'materials:log_wall', 'floor': 'materials:planks', 'roof': 'materials:roof_green', 'post': 'resources:log'}); B.append(b)
b.box(0,6,0,0,0,6,'floor down'); b.ring(0,6,1,3,0,6,'wall','.')
b.box(0,6,4,4,0,6,'floor'); b.ring(0,6,5,7,0,6,'wall_up','.')
for y in (1,2): b.set(3,y,6,'.')
for z in (2,3):
    for y in (2,3): b.set(0,y,z,'.'); b.set(6,y,z,'.')
for x in (1,2,4,5):
    for y in (5,6): b.set(x,y,6,'.')
b.set(1,4,1,'.')
b.thing('tools:door',3,1,6,0); b.thing('tools:window_2x2',0,2,2,1); b.thing('tools:window_2x2',6,2,2,1)
b.thing('tools:window_2x2',1,5,6,0); b.thing('tools:window_2x2',4,5,6,0); b.thing('tools:hatch',1,4,1,0)
for y in (1,2,3): b.thing('tools:ladder',1,y,1,0)
b.roof(-1,7,-1,7,8,'hip',0,'roof','wall_up',ring=(0,6,0,6))
b.thing('tools:brick_stove',4,1,1,0,True)

# ---- Work
b = BP('canopy', 'work', 1, {'post': 'resources:log', 'roof': 'materials:planks'}); B.append(b)
for x in (0,3):
    for z in (0,2):
        b.box(x,x,1,2,z,z,'post')
b.roof(-1,4,-1,3,3,'shed',0,'roof','post',ring=(0,3,0,2),open_ends=True)
b.thing('tools:workbench',1,1,1,0,True)

b = BP('cellar', 'work', 3, {'wall': 'materials:cut_stone', 'earth': 'resources:dirt'}, ground=3); B.append(b)
b.box(0,4,0,0,0,4,'wall'); b.ring(0,4,1,3,0,4,'wall','.'); b.box(0,4,4,4,0,4,'wall')
b.set(2,4,4,'.')
b.box(0,4,5,5,0,4,'earth')
for x in range(0,5): b.set(x,5,0,'earth ramp s'); b.set(x,5,4,'earth ramp n')
for z in range(1,4): b.set(0,5,z,'earth ramp e'); b.set(4,5,z,'earth ramp w')
b.set(0,5,0,'earth hip e'); b.set(4,5,0,'earth hip s'); b.set(4,5,4,'earth hip w'); b.set(0,5,4,'earth hip n')
b.set(2,5,4,'.'); b.set(2,5,3,'earth ramp n')
b.thing('tools:hatch',2,4,4,0)
for y in (1,2,3): b.thing('tools:ladder',2,y,3,0)
b.thing('tools:cellar_bin',1,1,1,0,True); b.thing('tools:cellar_bin',3,1,1,0,True)

b = BP('smithy', 'work', 4, {'wall': 'materials:cut_stone', 'post': 'resources:log', 'floor': 'materials:cut_stone', 'roof': 'materials:roof_slate', 'chimney': 'materials:brick'}); B.append(b)
b.box(0,4,0,0,0,3,'floor down')
for y in range(1,4):
    for x in range(0,5): b.set(x,y,0,'wall')
    for z in range(1,4): b.set(0,y,z,'wall'); b.set(4,y,z,'wall')
    for x in range(1,4):
        for z in range(1,4): b.set(x,y,z,'.')
b.set(4,1,3,'post'); b.set(4,2,3,'post'); b.set(4,3,3,'post'); b.set(0,3,3,'post'); b.set(0,1,3,'post'); b.set(0,2,3,'post')
b.roof(-1,5,-1,4,4,'gable',0,'roof','wall',ring=(0,4,0,3))
for y in range(4,9): b.set(3,y,0,'chimney')
b.thing('tools:forge',2,1,1,0); b.thing('tools:anvil',1,1,2,0)

b = BP('glasshouse', 'work', 6, {'path': 'materials:boardwalk'}); B.append(b)
for x in range(0,9): b.set(x,0,4,'path')
b.thing('tools:greenhouse',0,1,0,0); b.thing('tools:greenhouse',5,1,0,0)
b.thing('tools:rain_barrel',4,1,1,0,True); b.thing('plants:compost_bin',4,1,3,0,True)

# ---- Water
def bridge(b, width, length, deck, pile, ramp_ends=True, rails=False):
    for z in range(length):
        for x in range(width):
            if ramp_ends and z == 0: b.set(x,1,z,deck+' ramp s')
            elif ramp_ends and z == length-1: b.set(x,1,z,deck+' ramp n')
            else: b.set(x,1,z,deck)
        if 0 < z < length-1 and z % 3 == 1:
            for x in (0, width-1): b.set(x,0,z,pile+' down')
        if rails and 0 < z < length-1:
            b.thing('tools:fence',0,2,z,1); b.thing('tools:fence',width-1,2,z,1)
b = BP('footbridge', 'water', 1, {'deck': 'materials:planks', 'pile': 'resources:log'}); B.append(b)
bridge(b, 2, 9, 'deck', 'pile'); b.stretch = '{axis: z, from: 1, to: 3}'; b.transpose()
b = BP('pier', 'water', 3, {'deck': 'materials:planks', 'pile': 'resources:log'}); B.append(b)
for z in range(0,8):
    for x in range(3): b.set(x,1,z,'deck')
    if z % 3 == 0:
        for x in (0,2): b.set(x,0,z,'pile down')
b.set(0,2,0,'pile'); b.set(2,2,0,'pile'); b.set(0,2,6,'pile')
b.thing('tools:lantern',2,2,0,0)
for x in range(3): b.set(x,1,8,'deck ramp n')
b.stretch = '{axis: z, from: 1, to: 3}'
b = BP('bridge', 'water', 5, {'deck': 'materials:planks', 'pile': 'resources:log'}); B.append(b)
bridge(b, 3, 11, 'deck', 'pile', rails=True); b.stretch = '{axis: z, from: 1, to: 3}'; b.transpose()
b = BP('stone_bridge', 'water', 7, {'stone': 'materials:cut_stone', 'deck': 'materials:paving'}); B.append(b)
L = []
z = 0
for x in range(3):
    b.set(x,1,0,'stone ramp s'); b.set(x,1,1,'stone'); b.set(x,2,1,'stone ramp s'); b.set(x,1,2,'stone'); b.set(x,2,2,'stone'); b.set(x,3,2,'deck ramp s')
for s0 in (3, 9):
    for x in range(3):
        b.box(x,x,0,2,s0,s0,'stone'); b.set(x,0,s0,'stone down')
        b.set(x,1,s0+1,'stone upper n'); b.set(x,2,s0+1,'stone')
        b.set(x,2,s0+2,'stone upper n')
        b.set(x,2,s0+4,'stone upper s')
        b.set(x,1,s0+5,'stone upper s'); b.set(x,2,s0+5,'stone')
for x in range(3):
    b.box(x,x,0,2,15,15,'stone'); b.set(x,0,15,'stone down')
    b.set(x,1,18,'stone ramp n'); b.set(x,1,17,'stone'); b.set(x,2,17,'stone ramp n'); b.set(x,1,16,'stone'); b.set(x,2,16,'stone'); b.set(x,3,16,'deck ramp n')
for z in range(3,16):
    for x in range(3): b.set(x,3,z,'deck')
    b.set(0,4,z,'stone'); b.set(2,4,z,'stone')
b.stretch = '{axis: z, from: 3, to: 8}'; b.transpose()

# ---- Guard
b = BP('palisade', 'guard', 2, {'wall': 'materials:log_wall', 'post': 'resources:log'}); B.append(b)
for x in range(0,11):
    if 4 <= x <= 6:
        for y in (1,2,3): b.set(x,y,0,'.')
        b.set(x,4,0,'wall')
        continue
    for y in (1,2,3): b.set(x,y,0,'wall')
    b.set(x,4,0,'wall ramp e' if x % 2 == 0 else 'wall ramp w')
for x in (0,10): b.box(x,x,1,4,0,0,'post'); b.set(x,5,0,'post')
b.thing('tools:door_3x3',4,1,0,0)
b.stretch = '{axis: x, from: 1, to: 2}'

b = BP('watchtower', 'guard', 4, {'post': 'resources:log', 'floor': 'materials:planks', 'roof': 'materials:roof_slate'}); B.append(b)
for x in (0,2):
    for z in (0,2):
        b.box(x,x,1,7,z,z,'post'); b.set(x,0,z,'post down')
b.box(0,2,5,5,0,2,'floor')
for x in range(3):
    for z in range(3):
        if (x in (0,2) or z in (0,2)) and not (x in (0,2) and z in (0,2)) and not (x == 1 and z == 2):
            b.thing('tools:fence',x,6,z,0 if z in (0,2) else 1)
for y in range(1,6): b.thing('tools:ladder',1,y,3,0)
b.roof(-1,3,-1,3,8,'hip',0,'roof','post',ring=(0,2,0,2))

b = BP('stone_wall', 'guard', 6, {'stone': 'materials:cut_stone'}); B.append(b)
for x in range(0,13):
    tower = x <= 2 or x >= 10
    for z in range(0,3 if tower else 2):
        top = 5 if tower else 3
        for y in range(1, top+1): b.set(x,y,z - (1 if tower else 0) + (0),'stone')
        b.set(x,0,z - (1 if tower else 0),'stone down')
    if tower:
        for z in (-1,0,1):
            if x in (0,2,10,12) or z in (-1,1):
                if (x + z) % 2 == 0: b.set(x,6,z,'stone')
    else:
        if x % 2 == 1: b.set(x,4,1,'stone')
b.stretch = '{axis: x, from: 3, to: 4}'

b = BP('lighthouse', 'guard', 9, {'white': 'materials:whitewash', 'red': 'materials:brick', 'stone': 'materials:cut_stone', 'roof': 'materials:roof_tiles'}); B.append(b)
# A white cone with red bands round a shaft with ladders: rings by radius from the middle (3, 3), each tier narrower,
# the cells a tier gives up a slope (or a hip corner on the diagonal) rising toward the middle.
import math
C = 3
def inside(x, z, r): return math.hypot(x - C, z - C) <= r + 0.01
def inward(x, z):
    dx, dz = C - x, C - z
    if dx and dz and abs(abs(dx) - abs(dz)) <= 1 and abs(dx) + abs(dz) >= 3:
        sx = 1 if dx > 0 else 3; sz = 2 if dz > 0 else 0
        corner = (0 if sz == 0 else 1) if sx == 1 else (2 if sz == 2 else 3)
        return 'hip ' + LET[corner]
    if abs(dx) >= abs(dz): return 'ramp ' + ('e' if dx > 0 else 'w')
    return 'ramp ' + ('s' if dz > 0 else 'n')
tiers = [(1, 3, 3.2, 'white'), (4, 6, 2.3, 'red'), (7, 9, 2.0, 'white'), (10, 11, 1.5, 'red')]
for x in range(7):
    for z in range(7):
        if inside(x, z, 3.2): b.set(x, 0, z, 'stone down')
prev = None
for y0, y1, r, mat in tiers:
    for x in range(7):
        for z in range(7):
            if prev is not None and inside(x, z, prev) and not inside(x, z, r):
                b.set(x, y0, z, mat_prev + ' ' + inward(x, z))
            if inside(x, z, r):
                for y in range(y0, y1+1): b.set(x, y, z, mat)
    prev, mat_prev = r, mat
# the shaft (3, 4) from the floor to the gallery, the passage from the door (3, 6)
for y in range(1, 13): b.set(3, y, 4, '.')
for y in (1, 2):
    b.set(3, y, 5, '.'); b.set(3, y, 6, '.')
b.thing('tools:door', 3, 1, 6, 0)
for y in range(1, 12): b.thing('tools:ladder', 3, y, 4, 0)
# the gallery round the lantern, its rail, the lantern room's corner posts and a red cap
for x in range(7):
    for z in range(7):
        if inside(x, z, 2.3): b.set(x, 12, z, 'stone')
b.set(3, 12, 4, '.')
for x in range(7):
    for z in range(7):
        if inside(x, z, 2.3) and not inside(x, z, 1.5):
            b.thing('tools:fence', x, 13, z, 0 if abs(z - C) >= abs(x - C) else 1)
for x, z in ((2, 2), (4, 2), (2, 4), (4, 4)):
    b.set(x, 13, z, 'white'); b.set(x, 14, z, 'white')
b.thing('tools:lantern', 3, 13, 3, 0)
b.roof(2, 4, 2, 4, 15, 'hip', 0, 'roof')

# ---- Yard
b = BP('garden', 'yard', 0, {}); B.append(b)
for x in range(0,6):
    for z in range(0,5):
        if x in (0,5) or z in (0,4):
            if (x, z) == (2,4): b.thing('tools:wicket',x,1,z,0)
            else: b.thing('tools:fence',x,1,z,0 if z in (0,4) else 1)
b = BP('stairs', 'yard', 3, {'step': 'materials:cut_stone'}); B.append(b)
for k in range(5):
    z = 4 - k
    for x in range(2):
        for y in range(1, 1+k): b.set(x,y,z,'step')
        b.set(x,1+k,z,'step stairs n')
        b.set(x,0,z,'step down')
b.stretch = '{axis: z, from: 1, to: 1, rise: 1}'
b = BP('gazebo', 'yard', 5, {'post': 'resources:log', 'floor': 'materials:planks', 'roof': 'materials:roof_green'}); B.append(b)
b.box(0,3,0,0,0,3,'floor down')
for x in (0,3):
    for z in (0,3): b.box(x,x,1,3,z,z,'post')
b.roof(-1,4,-1,4,4,'hip',0,'roof','floor',ring=(0,3,0,3))
b.thing('tools:wooden_bench',1,1,0,0,True); b.thing('tools:table',1,1,2,0,True)
b = BP('square', 'yard', 10, {'paving': 'materials:paving', 'stone': 'materials:cut_stone', 'post': 'resources:log', 'roof': 'materials:planks'}); B.append(b)
b.box(0,6,0,0,0,6,'paving')
b.ring(2,4,1,1,2,4,'stone')
for y in (-2,-1,0): b.set(3,y,3,'.')
for y in (2,3): b.set(2,y,3,'post'); b.set(4,y,3,'post')
b.roof(1,5,2,4,4,'gable',0,'roof','roof',open_ends=True)
for x in range(1,6): b.set(x,4,3,'roof')
for (x,z) in ((0,0),(6,0),(0,6),(6,6)): b.thing('tools:lantern',x,1,z,0)
b.thing('tools:wooden_bench',1,1,0,0,True); b.thing('tools:wooden_bench',4,1,0,0,True)
out = ["# The ready blueprints (decision 231): layers bottom up, rows north to south, letters west to east.",
       "# ' ' leaves the cell as it is, '.' must be empty; a legend entry is \"<part or id> [form face] [down]\"."]
for b in B: b.emit(out)
open(sys.argv[1], 'w').write('\n'.join(out) + '\n')
print(len(B))
