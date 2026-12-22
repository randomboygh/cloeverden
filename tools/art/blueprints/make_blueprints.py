# The ready blueprints (decision 231) as letter layers: writes content/core/data/blueprints.yaml, the core's
# `blueprints` records (src/shared/content/blueprints.gd). Run: python3 tools/art/blueprints/make_blueprints.py
# [out.yaml]. The big ones are taken from the demo world as it is built (demo_buildings.json, written by
# demo_export.gd beside this file).
import sys
F = {'n':0,'e':1,'s':2,'w':3}
class BP:
    def __init__(s, id, kind, level, parts, ground=0):
        s.id, s.kind, s.level, s.parts, s.ground = id, kind, level, parts, ground
        s.c = {}; s.things = []; s.extras = []; s.stretch = None; s.title = ''
        s.opts = None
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
    def move(s, item, at, to):
        """Moves thing `item` from cell `at` to `to`, both off the lowest corner (as the yaml names them)."""
        low = [min([k[i] for k in s.c] + [t[1+i] for t in s.things + s.extras]) for i in (0, 1, 2)]
        [t] = [t for t in s.things + s.extras if t[0] == item and all(t[1+i] - low[i] == at[i] for i in (0, 1, 2))]
        for i in (0, 1, 2): t[1+i] = to[i] + low[i]
    def light(s, item, x, y, z, hang=0):
        """A light built with it: standing (0), hung on its wall north 1, east 2, south 3, west 4, from the ceiling 5."""
        s.things.append([item, x, y, z, 0, hang])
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
        hang = {1: 4, 4: 1, 2: 3, 3: 2}
        def tr(t):
            i, x, y, z, tn = t[:5]
            return [i, z, y, x, 1-tn if tn in (0,1) else tn] + [hang.get(h, h) for h in t[5:]]
        s.things = [tr(t) for t in s.things]
        s.extras = [tr(t) for t in s.extras]
        if s.stretch: s.stretch = s.stretch.replace('axis: z','axis: x')
    def rotate(s, sizes=None):
        """A quarter turn clockwise seen from above (north to east), about the cells' box."""
        sizes = sizes or {}
        xs = [k[0] for k in s.c] + [t[1] for t in s.things + s.extras]
        zs = [k[2] for k in s.c] + [t[3] for t in s.things + s.extras]
        z0, z1, x0 = min(zs), max(zs), min(xs)
        nx = {'n':'e','e':'s','s':'w','w':'n'}
        c = {}
        for (x,y,z),t in s.c.items():
            c[(z1 - (z - z0), y, x - x0)] = ' '.join(nx.get(k,k) for k in t.split(' '))
        s.c = c
        def turn(t):
            n = sizes.get(t[0], 1)
            return [t[0], z1 - (t[3] - z0) - (n - 1), t[2], t[1] - x0, (t[4] + 1) % 4] + [h % 4 + 1 if 1 <= h <= 4 else h for h in t[5:]]
        s.things = [turn(t) for t in s.things]
        s.extras = [turn(t) for t in s.extras]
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
        if s.stretch:
            st = dict(kv.split(': ') for kv in s.stretch.strip('{}').split(', '))
            out.append(f"  stretch: [{st['from']}, {st['to']}]")
            if st['axis'] != 'x': out.append(f"  stretch_axis: {st['axis']}")
            if 'rise' in st: out.append(f"  rise: {st['rise']}")
        swap = {k: SWAPS[g] for k, v in s.parts.items() for g in SWAP_OF.get(k, ()) if v in SWAPS[g]}
        if swap:
            out.append("  swap:")
            for k, v in swap.items(): out.append(f"    {k}: [{', '.join(v)}]")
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
                for t in lst:
                    hang = f", hang: {t[5]}" if len(t) > 5 and t[5] else ""
                    out.append(f"    - {{item: {t[0]}, at: [{t[1]-mx}, {t[2]-my}, {t[3]-mz}], turn: {t[4]}{hang}}}")
        if s.title: out.insert(out.index(f'  title: "[core.blueprints.{s.id}]"') + 1, f"  # {s.title}")

LET = ['n','e','s','w']
# The blocks a part may be swapped for before the blueprint is laid (its `swap`): the walls' and the roofs', by the
# part's name, when its own block is one of them.
SWAPS = {'walls': ['materials:log_wall', 'materials:planks', 'materials:cut_stone', 'materials:brick', 'materials:whitewash'],
         'roofs': ['materials:roof_slate', 'materials:roof_tiles', 'materials:roof_green', 'materials:planks']}
SWAP_OF = {'wall': ('walls',), 'frame': ('walls',), 'brick': ('walls',), 'roof': ('roofs',)}
def plans_roof(x0, x1, z0, z1, kind, side=0, eaves=False):
    """Port of Plans.roof (plans_shapes.gd): (x, dy, z) -> (form, face) with form None for a cube."""
    out = {}
    across_x = side % 2 == 1
    # a hipped roof over an odd short side is flat on top, the ends of its ridge too (#1616)
    short = min(x1 - x0, z1 - z0) + 1
    flat_top = short // 2 if short % 2 == 1 else -1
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
                if level == flat_top: pass
                elif rx and rz:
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

b = BP('cabin', 'home', 2, {'wall': 'materials:log_wall', 'floor': 'materials:planks', 'roof': 'materials:roof_slate'}); B.append(b)
b.box(0,4,0,0,0,4,'floor down'); b.ring(0,4,1,3,0,4,'wall','.')
b.set(2,1,4,'.'); b.set(2,2,4,'.')
b.roof(-1,5,-1,5,4,'gable',0,'roof','wall',ring=(0,4,0,4))
b.thing('tools:door',2,1,4,0)
b.thing('tools:wooden_bed',1,1,1,0,True); b.thing('tools:cupboard',3,1,1,0,True)
b.light('tools:oil_lamp',1,2,2,4)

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
b.thing('tools:fireplace',4,1,1,0)
b.thing('tools:wooden_bed',1,1,1,0,True); b.thing('tools:table',3,1,2,0,True)
b.light('tools:oil_lamp',1,3,2,4)

b = BP('terem', 'home', 8, {'wall': 'materials:brick', 'wall_up': 'materials:log_wall', 'floor': 'materials:planks', 'roof': 'materials:roof_green', 'post': 'resources:log'}); B.append(b)
b.box(0,6,0,0,0,6,'floor down'); b.ring(0,6,1,3,0,6,'wall','.')
b.box(0,6,4,4,0,6,'floor'); b.ring(0,6,5,7,0,6,'wall_up','.')
for y in (1,2): b.set(3,y,6,'.')
for z in (2,3):
    for y in (2,3): b.set(0,y,z,'.'); b.set(6,y,z,'.')
for x in (1,2,4,5):
    for y in (5,6): b.set(x,y,6,'.')
b.set(1,4,1,'.')
b.thing('tools:door',3,1,6,0); b.thing('tools:window_2x2',-1,2,2,1); b.thing('tools:window_2x2',6,2,2,3)
b.thing('tools:window_2x2',1,5,6,0); b.thing('tools:window_2x2',4,5,6,0); b.thing('tools:hatch',1,4,1,0)
for y in (1,2,3): b.thing('tools:ladder',1,y,1,0)
b.roof(-1,7,-1,7,8,'hip',0,'roof','wall_up',ring=(0,6,0,6))
b.thing('tools:brick_stove',4,1,1,0,True)
b.light('tools:lantern',3,3,3,5); b.light('tools:oil_lamp',3,6,1,1)

# ---- Work
b = BP('canopy', 'work', 1, {'post': 'resources:log', 'roof': 'materials:planks'}); B.append(b)
for x in (0,3):
    for z in (0,2):
        b.box(x,x,1,2,z,z,'post')
b.roof(-1,4,-1,3,3,'shed',0,'roof','post',ring=(0,3,0,2),open_ends=True)
b.thing('tools:workbench',1,1,1,0,True)

b = BP('cellar', 'work', 3, {'wall': 'materials:cut_stone', 'earth': 'resources:dirt'}, ground=3); B.append(b)
b.box(0,4,0,0,0,4,'wall'); b.ring(0,4,1,3,0,4,'wall','.'); b.box(0,4,4,4,0,4,'wall')
for y in (1,2,3,4): b.set(2,y,4,'.')
b.box(0,4,5,5,0,4,'earth')
for x in range(0,5): b.set(x,5,0,'earth ramp s'); b.set(x,5,4,'earth ramp n')
for z in range(1,4): b.set(0,5,z,'earth ramp e'); b.set(4,5,z,'earth ramp w')
b.set(0,5,0,'earth hip e'); b.set(4,5,0,'earth hip s'); b.set(4,5,4,'earth hip w'); b.set(0,5,4,'earth hip n')
b.set(2,5,4,'.'); b.set(2,5,3,'earth ramp n')
b.thing('tools:hatch',2,4,4,0)
# Its back to the earth, not to the room: at the foot the stick into the room walks in, not up.
for y in (1,2,3): b.thing('tools:ladder',2,y,4,2)
b.thing('tools:cellar_bin',1,1,1,0,True); b.thing('tools:barrel',3,1,1,0,True)
b.light('tools:oil_lamp',2,3,1,1)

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
b.thing('tools:forge',2,1,1,0); b.thing('tools:anvil',1,1,3,0)
b.light('tools:oil_lamp',1,3,1,1)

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
b.light('tools:lantern',2,3,0)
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
b.light('tools:lantern', 3, 13, 3)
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
b.set(3,-2,3,'stone')
for y in (-1,0): b.set(3,y,3,'.')
for y in (2,3): b.set(2,y,3,'post'); b.set(4,y,3,'post')
b.roof(1,5,2,4,4,'gable',0,'roof','roof',open_ends=True)
for x in range(1,6): b.set(x,4,3,'roof')
for (x,z) in ((0,0),(6,0),(0,6),(6,6)): b.light('tools:lantern',x,1,z)
b.thing('tools:wooden_bench',1,1,0,0,True); b.thing('tools:wooden_bench',4,1,0,0,True)
# ---- The thirty more (user 2026-12-21: ten of each kind; the big ones taken from the demo world as it is built,
# tools/art/blueprints/demo_buildings.json written by tools/art/blueprints/demo_export.gd).
import json, os
DEMO = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'demo_buildings.json')))
SIZES = {'tools:table': 2, 'tools:wooden_bed': 2, 'tools:wide_cupboard': 2, 'tools:rug': 2, 'tools:wooden_bench': 2,
         'tools:stone_bench': 2, 'tools:stone_table': 2, 'tools:iron_bed': 2, 'tools:iron_safe': 2, 'tools:hide_rug': 2,
         'tools:wide_bookcase': 2, 'tools:well': 2, 'tools:anvil': 2, 'tools:forge': 2, 'tools:bloomery': 2, 'tools:loom': 2,
         'tools:workbench': 2, 'tools:chest': 2, 'tools:big_chest': 2, 'tools:drying_rack': 2, 'tools:fireplace': 2,
         'tools:gate': 2, 'tools:door_2x3': 2, 'tools:door_3x3': 3, 'tools:window_2x2': 2, 'tools:window_2x1': 2,
         'tools:window_3x2': 3, 'tools:canvas_small': 2, 'tools:canvas_tall': 2, 'tools:canvas_wide': 4,
         'tools:canvas_large': 4, 'tools:mirror_bronze': 2, 'tools:mirror_silver': 2, 'tools:rug_large_hung': 4,
         'tools:rug_wide_hung': 3, 'tools:bell': 2, 'tools:kiln': 2,
         'tools:potters_wheel': 2, 'tools:greenhouse': 4}
PART_OF = {'materials:cut_stone': 'stone', 'materials:wattle': 'wattle', 'materials:log_wall': 'frame',
           'materials:roof_tiles': 'roof', 'materials:roof_slate': 'roof', 'materials:roof_green': 'roof',
           'materials:planks': 'floor', 'materials:brick': 'brick', 'materials:whitewash': 'wall'}
FORM_OF = {1: 'ramp', 2: 'upper', 3: 'stairs', 16: 'notch', 17: 'hip'}
# The lights: built with it as ghost lights, standing or hung as they hang in the demo world.
LIGHTS = ('tools:lantern', 'tools:oil_lamp', 'tools:tallow_candle', 'tools:torch')
# What a blueprint builds with its walls (doors, windows, the hearth); the rest is furniture (extras).
BUILT_IN = ('tools:door', 'tools:window', 'tools:fireplace', 'tools:brick_stove', 'tools:forge',
            'tools:hatch', 'tools:ladder', 'tools:bell', 'tools:gate')
# The stairs of the demo world are the old thing no one makes since steps are a cell's form (2026-11-06): a blueprint
# lays each as a block of steps rising the same way, a part of its own (`steps`), so a swap of the walls leaves it alone.
OLD_STAIRS = 'tools:stairs'
# What only lies about in the demo world: no one can set it down (an item with no `prop`), so no blueprint has it.
LOOSE = ('tools:drum', 'tools:gusli')
def joined(cells):
    """Those of `cells` that hold together, touching by a face, an edge or a corner: the most of them. A piece of a
    neighbour's eaves reaching into the building's box hangs alone and is left out."""
    left = {tuple(c[:3]): c for c in cells}
    best = []
    while left:
        at, c = left.popitem()
        part, todo = [c], [at]
        while todo:
            x, y, z = todo.pop()
            for n in [(x+i, y+j, z+k) for i in (-1,0,1) for j in (-1,0,1) for k in (-1,0,1)]:
                if n in left: part.append(left.pop(n)); todo.append(n)
        if len(part) > len(best): best = part
    keep = {tuple(c[:3]) for c in best}
    return [c for c in cells if tuple(c[:3]) in keep]
def from_demo(id, kind, level, name, turns, keep=None, things_keep=None, z_from=None, drop=None, steps='materials:log_wall'):
    """Blueprint `id` from demo building `name`: its blocks (joined, but those `drop`(x, y, z, block) names) with their
    forms (a part per material), the cells inside
    it under its top marked empty, its stairs as steps of `steps` (log walls in the houses, cut stone in the towers:
    each step shows on the floors there, the user's pick 2026-12-22), its doors and windows, its furniture; turned
    `turns` quarters so its door faces south."""
    d = DEMO[name]
    cells = joined([c for c in d['cells'] if (keep is None or c[3] in keep) and (z_from is None or c[2] >= z_from)
                    and (drop is None or not drop(*c[:4]))])
    parts = {}
    for c in cells:
        parts.setdefault(PART_OF[c[3]], c[3])
    # two materials of one part (two roofs): the second its own part
    names = {}
    for c in cells:
        p = PART_OF[c[3]]
        if parts[p] != c[3]:
            p = p + '2'; parts[p] = c[3]
        names[c[3]] = p
    b = BP(id, kind, level, parts)
    tops = {}
    for x, y, z, m, f in cells:
        tok = names[m]
        k = f & 3 | f & 16
        if k in FORM_OF:
            tok += ' %s %s' % (FORM_OF[k], LET[(f >> 2) & 3])
        if y == 0: tok += ' down'
        b.set(x, y, z, tok)
        tops[(x, z)] = max(tops.get((x, z), 0), y)
    for (x, z), top in tops.items():
        for y in range(1, top):
            if (x, y, z) not in b.c: b.set(x, y, z, '.')
    for t in d['things']:
        item = t[0]
        if item in LOOSE or things_keep is not None and item not in things_keep: continue
        if z_from is not None and t[3] < z_from: continue
        more = t[5] if len(t) > 5 and isinstance(t[5], dict) else {}
        if item in LIGHTS:
            # one standing in the ground's top level (the road before the gate) stands on it
            hang = int(more.get('hang', 0))
            b.light(item, t[1], 1 if hang == 0 and t[2] == 0 else t[2], t[3], hang); continue
        if item == OLD_STAIRS:
            b.parts['steps'] = steps
            b.set(t[1], t[2], t[3], 'steps stairs ' + LET[t[4]]); continue
        b.thing(item, t[1], t[2], t[3], t[4], extra=not item.startswith(BUILT_IN))
    for _ in range(turns): b.rotate(SIZES)
    return b

# Homes
b = BP('dugout', 'home', 1, {'wall': 'materials:log_wall', 'floor': 'materials:planks', 'earth': 'resources:dirt'}, ground=2); B.append(b)
b.title = 'Землянка'
b.box(0,4,0,0,0,5,'wall'); b.box(1,3,0,0,1,4,'floor')
b.ring(0,4,1,3,0,5,'wall','.')
b.box(0,4,4,4,0,5,'wall')
b.roof(-1,5,-1,6,5,'hip',0,'earth')
for y in (1,2): b.set(2,y,5,'.')
# The cell before the door is flat: a body on a step there has its head in the lintel. Its block has it dug out.
b.set(2,0,6,'wall'); b.box(2,2,1,2,6,6,'.'); b.set(2,1,7,'wall stairs s'); b.set(2,2,7,'.'); b.set(2,2,8,'wall stairs s'); b.set(2,3,8,'.')
b.thing('tools:door',2,1,5,0)
b.thing('tools:wooden_bed',1,1,1,0,True); b.thing('tools:cupboard',3,1,1,0,True)
B.append(from_demo('mud_hut', 'home', 3, 'white', 2)); B[-1].title = 'Мазанка'
B.append(from_demo('timber_house', 'home', 4, 'timber', 2)); B[-1].title = 'Фахверковый дом'
B.append(from_demo('brick_house', 'home', 6, 'brick_hip', 2)); B[-1].title = 'Кирпичный дом'
B.append(from_demo('inn', 'home', 7, 'inn', 1, things_keep=None)); B[-1].title = 'Трактир'
B.append(from_demo('keep', 'home', 10, 'keep', 3, steps='materials:cut_stone')); B[-1].title = 'Донжон'
# (the demo world hangs a mirror where the keep's stairs go up)
B[-1].move('tools:mirror_silver', (1, 11, 7), (1, 11, 2))

# Work
b = BP('woodshed', 'work', 0, {'post': 'resources:log', 'wall': 'materials:wattle'}); B.append(b)
b.title = 'Дровяник'
for x in range(0,5):
    for y in (1,2): b.set(x,y,0,'wall')
for x in (0,4):
    for y in (1,2): b.set(x,y,2,'post')
b.roof(-1,5,-1,3,3,'shed',0,'wall','wall',ring=(0,4,0,2),open_ends=True)
b = BP('shed', 'work', 2, {'wall': 'materials:planks', 'floor': 'materials:planks', 'post': 'resources:log', 'roof': 'materials:roof_slate'}); B.append(b)
b.title = 'Сарай'
b.box(0,4,0,0,0,3,'floor down'); b.ring(0,4,1,3,0,3,'wall','.')
for (x,z) in ((0,0),(4,0),(0,3),(4,3)): b.box(x,x,1,3,z,z,'post')
for y in (1,2): b.set(2,y,3,'.')
b.roof(-1,5,-1,4,4,'gable',0,'roof','wall',ring=(0,4,0,3))
b.thing('tools:door',2,1,3,0)
b.thing('tools:chest',1,1,1,0,True); b.thing('tools:barrel',3,1,1,0,True)
B.append(from_demo('bakery', 'work', 5, 'bakery', 2)); B[-1].title = 'Пекарня'
B.append(from_demo('barn', 'work', 7, 'barn', 2)); B[-1].title = 'Амбар'
b = BP('pottery', 'work', 8, {'wall': 'materials:brick', 'floor': 'materials:paving', 'post': 'materials:log_wall', 'roof': 'materials:roof_tiles'}); B.append(b)
b.title = 'Гончарня'
b.box(0,6,0,0,0,4,'floor down')
for y in range(1,4):
    for x in range(0,7): b.set(x,y,0,'wall')
    for z in range(1,4): b.set(0,y,z,'wall'); b.set(6,y,z,'wall')
    for x in range(1,6):
        for z in range(1,5): b.set(x,y,z,'.')
    for x in (0,3,6): b.set(x,y,4,'post')
for y in (2,3): b.set(0,y,2,'.')
b.roof(-1,7,-1,5,4,'gable',0,'roof','wall',ring=(0,6,0,4))
b.thing('tools:window_1x2',0,2,2,1)
b.thing('tools:kiln',1,1,2,0); b.thing('tools:potters_wheel',4,1,2,0,True)
# the town gate's west tower reaches into the shop's box, up to the shop's corner: its stone and its slate are left out
def gate_tower(x, y, z, block):
    return block == 'materials:roof_slate' or block == 'materials:cut_stone' and (z == 7 or x == 14 or z == 6 and y >= 2)
B.append(from_demo('shop', 'work', 9, 'shop', 2, drop=gate_tower)); B[-1].title = 'Лавка'

# Water
b = BP('ford', 'water', 0, {'stone': 'resources:stone'}); B.append(b)
b.title = 'Брод из камней'
for z in range(9):
    for x in ((0,1) if (z // 2) % 2 == 0 else (1,2)): b.set(x,0,z,'stone down')
b.stretch = '{axis: z, from: 1, to: 4}'
b = BP('well_roof', 'water', 2, {'ring': 'materials:cut_stone', 'post': 'resources:log', 'roof': 'materials:planks'}); B.append(b)
b.title = 'Колодец с навесом'
for x in range(4):
    for z in range(4):
        if x in (0,3) or z in (0,3): b.set(x,0,z,'ring')
for z in (0,3): b.box(0,0,1,3,z,z,'post'); b.box(3,3,1,3,z,z,'post')
b.roof(-1,4,-1,4,4,'gable',0,'roof','roof',open_ends=True)
b.thing('tools:well',1,1,1,0)
b = BP('boathouse', 'water', 4, {'deck': 'materials:planks', 'pile': 'resources:log', 'wall': 'materials:planks', 'roof': 'materials:roof_slate'}); B.append(b)
b.title = 'Лодочный сарай'
for z in range(8):
    for x in range(5):
        if z == 0 or x in (0,4): b.set(x,1,z,'deck')
    if z % 3 == 1 or z == 7:
        for x in (0,4): b.set(x,0,z,'pile down')
for y in range(2,5):
    for x in range(5): b.set(x,y,0,'wall')
    for z in range(1,8): b.set(0,y,z,'wall'); b.set(4,y,z,'wall')
for y in (2,3): b.set(2,y,0,'.')
for x in range(1,4):
    for z in range(1,8):
        for y in range(2,5): b.set(x,y,z,'.')
b.roof(-1,5,-1,8,5,'gable',1,'roof','wall',ring=(0,4,0,7))
b.thing('tools:door',2,2,0,0); b.light('tools:oil_lamp',1,3,7,4)
b.opts = {'water': [-1, 1, 5, 9, 2], 'stand': [7, -2]}
b = BP('fisher_hut', 'water', 6, {'wall': 'materials:log_wall', 'floor': 'materials:planks', 'pile': 'resources:log', 'roof': 'materials:roof_tiles'}); B.append(b)
b.title = 'Рыбацкая изба на сваях'
for x in range(7):
    for z in range(8):
        b.set(x,1,z,'floor')
for (x,z) in ((0,0),(6,0),(0,4),(6,4),(0,7),(6,7),(3,7)): b.set(x,0,z,'pile down')
b.ring(0,6,2,4,0,4,'wall','.')
for y in (2,3): b.set(3,y,4,'.')
for y in (2,3): b.set(0,y,2,'.'); b.set(6,y,2,'.')
b.roof(-1,7,-1,5,5,'gable',0,'roof','wall',ring=(0,6,0,4))
b.thing('tools:door',3,2,4,0); b.thing('tools:window_1x2',0,2,2,1); b.thing('tools:window_1x2',6,2,2,1)
for x in (0,6): b.thing('tools:fence',x,2,6,1)
b.thing('tools:wooden_bed',1,2,1,0,True)
b.opts = {'water': [-2, 2, 8, 10, 2], 'stand': [3, -3]}
b = BP('covered_bridge', 'water', 8, {'deck': 'materials:planks', 'pile': 'resources:log', 'wall': 'materials:planks', 'post': 'materials:log_wall', 'roof': 'materials:roof_slate'}); B.append(b)
b.title = 'Крытый мост'
for z in range(13):
    for x in range(5):
        if z == 0: b.set(x,1,z,'deck ramp s')
        elif z == 12: b.set(x,1,z,'deck ramp n')
        else: b.set(x,1,z,'deck')
    if 0 < z < 12:
        if z % 3 == 0:
            for x in (0,4): b.set(x,0,z,'pile down')
        for x in (0,4):
            post = z % 3 == 0 or z in (1,11)
            b.set(x,2,z,'post' if post else 'wall'); b.set(x,3,z,'post' if post else '.'); b.set(x,4,z,'post')
        for x in range(1,4):
            for y in (2,3,4): b.set(x,y,z,'.')
b.roof(-1,5,1,11,5,'gable',1,'roof','post',open_ends=True)
b.stretch = '{axis: z, from: 3, to: 5}'
b.opts = {'water': [-1, 2, 5, 10, 2], 'stand': [2, 14]}
b = BP('embankment', 'water', 10, {'stone': 'materials:cut_stone', 'paving': 'materials:paving'}); B.append(b)
b.title = 'Набережная'
for x in range(10):
    for z in range(2): b.set(x,0,z,'paving')
    if x not in (4,5):
        b.set(x,0,2,'stone down'); b.thing('tools:fence',x,1,2,0)
    else:
        b.set(x,0,2,'stone stairs n'); b.set(x,-1,3,'stone stairs n'); b.set(x,-2,3,'stone down')
for x in (0,9): b.light('tools:lantern',x,1,0)
b.stretch = '{axis: x, from: 1, to: 3}'
b.opts = {'water': [-1, 3, 10, 6, 2], 'stand': [4, -3]}

# Guard
b = BP('wattle_fence', 'guard', 0, {'wall': 'materials:wattle', 'post': 'resources:log'}); B.append(b)
b.title = 'Плетень'
for x in range(10):
    if x % 3 == 0: b.box(x,x,1,3,0,0,'post')
    else: b.box(x,x,1,2,0,0,'wall')
b.stretch = '{axis: x, from: 1, to: 3}'
b = BP('log_gate', 'guard', 3, {'wall': 'materials:log_wall', 'floor': 'materials:planks', 'roof': 'materials:roof_slate'}); B.append(b)
b.title = 'Бревенчатые ворота'
for x0 in (0,6):
    b.box(x0,x0+2,0,0,0,2,'wall down'); b.ring(x0,x0+2,1,4,0,2,'wall','.')
    b.box(x0,x0+2,5,5,0,2,'floor')
    for x in range(x0, x0+3):
        for z in range(3):
            if (x in (x0, x0+2) or z in (0,2)) and (x + z) % 2 == 0: b.set(x,6,z,'wall')
    # Leaning to the passage: up it the stick leads onto the floor over the gates, not out between the teeth.
    for y in range(1,5): b.thing('tools:ladder',x0+1,y,1,1 if x0 == 0 else 3)
    b.set(x0+1,5,1,'.')
    b.thing('tools:hatch',x0+1,5,1,0)
for x in range(3,6):
    b.set(x,4,1,'wall'); b.set(x,5,0,'floor'); b.set(x,5,1,'floor'); b.set(x,5,2,'floor')
    for y in (1,2,3): b.set(x,y,1,'.')
for z in (0,2):
    for x in (3,5): b.set(x,6,z,'wall')
b.set(1,1,2,'.'); b.set(1,2,2,'.'); b.set(7,1,2,'.'); b.set(7,2,2,'.')
b.thing('tools:door',1,1,2,0); b.thing('tools:door',7,1,2,0)
b.thing('tools:door_3x3',3,1,1,0)
B.append(from_demo('bell_tower', 'guard', 5, 'bell_tower', 0, steps='materials:cut_stone')); B[-1].title = 'Колокольня'
b = BP('round_tower', 'guard', 7, {'stone': 'materials:cut_stone', 'floor': 'materials:planks', 'roof': 'materials:roof_slate'}); B.append(b)
b.title = 'Круглая башня'
for x in range(7):
    for z in range(7):
        if inside(x, z, 3.2):
            b.set(x,0,z,'stone down')
            edge = not inside(x, z, 2.2)
            for y in range(1,9): b.set(x,y,z,'stone' if edge else '.')
            if not edge: b.set(x,5,z,'floor')
            if edge and (x + z) % 2 == 0: b.set(x,9,z,'stone')
for y in (1,2): b.set(3,y,6,'.')
b.thing('tools:door',3,1,6,0)
for y in (1,2,3,4): b.thing('tools:ladder',3,y,1,0)
b.set(3,5,1,'.'); b.thing('tools:hatch',3,5,1,0)
for y in (6,7): b.set(0,y,3,'.'); b.set(6,y,3,'.'); b.set(3,y,0,'.')
b.thing('tools:window_1x2',0,6,3,1); b.thing('tools:window_1x2',6,6,3,1); b.thing('tools:window_1x2',3,6,0,0)
prev = 3.2
for y, r in ((9, 2.6), (10, 1.6), (11, 0.8)):
    for x in range(7):
        for z in range(7):
            if inside(x, z, prev) and not inside(x, z, r) and not (y == 9 and (x, 9, z) in b.c and b.c[(x,9,z)] == 'stone'):
                b.set(x, y, z, 'roof ' + inward(x, z))
            elif inside(x, z, r): b.set(x, y, z, 'roof')
    prev = r
b.set(3,12,3,'roof')
B.append(from_demo('barracks', 'guard', 8, 'barracks', 1)); B[-1].title = 'Казарма'
B.append(from_demo('town_gate', 'guard', 10, 'gate', 0, keep=('materials:cut_stone', 'materials:roof_slate'),
    things_keep=('tools:door_3x3', 'tools:lantern'), z_from=3)); B[-1].title = 'Крепостные ворота'

# Yard
b = BP('path', 'yard', 1, {'edge': 'resources:stone', 'sand': 'resources:sand'}); B.append(b)
b.title = 'Дорожка с бордюром'
for z in range(6):
    b.set(0,0,z,'edge'); b.set(3,0,z,'edge'); b.set(1,0,z,'sand'); b.set(2,0,z,'sand')
b.stretch = '{axis: z, from: 1, to: 1}'
b = BP('flower_bed', 'yard', 2, {'edge': 'resources:stone', 'earth': 'resources:dirt'}); B.append(b)
b.title = 'Клумба с лавками'
for x in range(5):
    for z in range(5):
        b.set(x,0,z,'edge' if x in (0,4) or z in (0,4) else 'earth')
b.thing('tools:wooden_bench',1,1,-2,2,True); b.thing('tools:wooden_bench',1,1,5,0,True)
b.light('tools:lantern',-1,1,-1); b.light('tools:lantern',5,1,5)
B.append(from_demo('stall', 'yard', 4, 'stall', 0)); B[-1].title = 'Торговый ряд'
b = BP('street', 'yard', 6, {'paving': 'materials:paving', 'kerb': 'materials:cut_stone'}); B.append(b)
b.title = 'Улица с фонарями'
for z in range(7):
    for x in range(7): b.set(x,0,z,'kerb' if x in (0,6) else 'paving')
for z in (0,6): b.light('tools:lantern',0,1,z); b.light('tools:lantern',6,1,z)
b.stretch = '{axis: z, from: 1, to: 6}'
B.append(from_demo('church', 'yard', 8, 'church', 3)); B[-1].title = 'Церковь'
B.append(from_demo('hall', 'yard', 9, 'hall', 0)); B[-1].title = 'Пиршественный зал'

out = ["# The ready blueprints (decision 231), written by tools/art/blueprints/make_blueprints.py: do not edit by hand.",
       "# Fields: content_schema.gd «blueprints». Layers bottom up, rows north to south, letters west to east; ' ' leaves",
       "# the cell as it is, '.' must be empty; a legend entry is \"<part or id> [ramp|upper|stairs|hip|notch n|e|s|w] [down]\"."]
for b in B: b.emit(out)
open(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..',
     'content', 'core', 'data', 'blueprints.yaml'), 'w').write('\n'.join(out) + '\n')
print(len(B))
