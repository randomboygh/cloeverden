# Builds a voxel figure from four orthographic views (back, side from +x, side from -x, front)
# as the visual hull; every voxel a view sees takes that view's pixel colour exactly.
import sys
from PIL import Image
src, out = sys.argv[1], sys.argv[2]
im = Image.open(src).convert('RGBA').resize((80, 80), Image.NEAREST)
px = im.load()
BG = (160, 194, 84)
OUTLINE = {(181, 110, 75), (145, 88, 65)}
def crop(x0, y0, w, h):
    return [[None if px[x0 + u, y0 + v][:3] == BG else px[x0 + u, y0 + v][:3] for u in range(w)] for v in range(h)]
H = 15
front = crop(34, 48, 12, H)
back = crop(34, 16, 12, H)
side_px = crop(19, 32, 10, H)   # faces left: seen from +x
side_nx = crop(51, 32, 10, H)   # faces right: seen from -x
W, D = 12, 10
def solid(x, y, z):
    v = H - 1 - y
    return (front[v][x] and back[v][W - 1 - x] and side_px[v][D - 1 - z] and side_nx[v][z])
vox = {(x, y, z) for x in range(W) for y in range(H) for z in range(D) if solid(x, y, z)}
col, prio = {}, {}
def paint(p, c):
    pr = 2 if c in OUTLINE else 1
    if p not in col or pr > prio[p]:
        col[p], prio[p] = c, pr
seen = {}
def ray(p, c, view):
    paint(p, c); seen.setdefault(p, set()).add(view)
for y in range(H):
    v = H - 1 - y
    for x in range(W):
        zs = [z for z in range(D) if (x, y, z) in vox]
        if zs:
            ray((x, y, max(zs)), front[v][x], 'f'); ray((x, y, min(zs)), back[v][W - 1 - x], 'b')
    for z in range(D):
        xs = [x for x in range(W) if (x, y, z) in vox]
        if xs:
            ray((max(xs), y, z), side_px[v][D - 1 - z], 'r'); ray((min(xs), y, z), side_nx[v][z], 'l')
# voxels no view sees: the nearest painted colour (tops seen from above, the inside)
import collections
q = collections.deque(p for p, c in col.items() if c not in OUTLINE)
while q:
    p = q.popleft()
    for d in ((1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(0,0,1),(0,0,-1)):
        n = (p[0]+d[0], p[1]+d[1], p[2]+d[2])
        if n in vox and n not in col:
            col[n] = col[p]; q.append(n)
S = 12
img = Image.new('RGBA', (S * H, S), (0, 0, 0, 0))
for (x, y, z), c in col.items():
    img.putpixel((y * S + x, z + (S - D) // 2), c + (255,))
img.save(out)
conf = sum(1 for p in vox if p in seen and len(seen[p]) > 1)
print('voxels', len(vox), 'seen by 2+ views', conf)
