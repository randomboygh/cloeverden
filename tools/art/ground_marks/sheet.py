"""All marks of the kinds over their material's tiles, x4."""
import sys, numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0,'/tmp/work/art')
import make_marks as M, kinds2, kinds3, kinds4
R='/home/user/cloeverden/content/'
TEX={'soil':'core/textures/dirt','rock':'core/textures/stone','turf':'core/textures/grass','sand':'resources/soil/textures/sand','clay':'resources/soil/textures/clay','basalt':'resources/volcanic/textures/basalt','ice':'resources/snow/textures/ice','snow':'resources/snow/textures/snow','salt':'resources/salt/textures/salt','peat':'resources/peat/textures/peat','ash':'resources/volcanic/textures/ash','scree':'resources/stone/textures/scree','mycelium':'resources/caves/textures/mycelium','moss':'plants/moss/textures/moss_ground','reef':'materials/coral/textures/reef'}
def tile(kind,k):
    im=np.asarray(Image.open(R+TEX[kind]+'.png').convert('RGB')).astype(float)
    return im[:,k*16:k*16+16]
def over(base,art):
    f=art.f; o=art.own[...,None]
    return np.where(o,f*255,np.clip(base*f,0,255))
def row(kind):
    s=M.strip(kind); S=4; cells=[]
    for grp,k,n in (('ts',0,16),('tl',0,32),('ws',1,16),('wl',1,32)):
        for a in s[grp]:
            b=np.tile(tile(kind,k),(2,2,1))[:n+4 if n==16 else 32,:n+4 if n==16 else 32]
            if n==16:
                c=b.copy(); c[2:18,2:18]=over(b[2:18,2:18],a); cells.append(c)
            else: cells.append(over(b,a))
    W=max(8*22, 4*34*2); 
    sm=[c for c in cells if c.shape[0]==20]; lg=[c for c in cells if c.shape[0]==32]
    H=22*2+0; can=np.full((34+22+22,8*34,3),20.)
    for i,c in enumerate(lg): can[0:32,i*34:i*34+32]=c
    for i,c in enumerate(sm): 
        y=34+(i//8)*22 if True else 0; x=(i%8)*22; can[y:y+20,x:x+20]=c
    im=Image.fromarray(can.astype(np.uint8)).resize((can.shape[1]*S,can.shape[0]*S),Image.NEAREST)
    d=ImageDraw.Draw(im); d.text((8*22*S+10,34*S+10),kind,fill=(255,255,255)); return im
ims=[row(k) for k in sys.argv[2:]]
H=sum(i.height for i in ims); W=max(i.width for i in ims)
o=Image.new('RGB',(W,H)); y=0
for i in ims: o.paste(i,(0,y)); y+=i.height
o.save(sys.argv[1]); print(o.size)
