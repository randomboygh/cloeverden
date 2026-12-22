# Captions and sheets for the player's eye. Used by the sheet scripts (python3 -I with sys.path set).
from PIL import Image, ImageDraw, ImageFont
B='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'; R='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
BG=(24,22,20); INK=(240,232,210); AMB=(232,176,75); MUT=(176,166,146)
def font(px,bold=True): return ImageFont.truetype(B if bold else R,px)
def caption(d,x,y,w,h,text,num=None,px=22,sub=None):
    f=font(px); tx=x+2
    if num is not None:
        t=str(num); r=h-8; bw=max(r,int(f.getlength(t))+16)
        d.rounded_rectangle((x,y+4,x+bw,y+4+r),radius=8,fill=AMB)
        d.text((x+bw/2,y+4+r/2),t,font=f,fill=(24,18,10),anchor='mm'); tx=x+bw+10
    while f.getlength(text)>w-(tx-x)-4 and px>12: px-=1; f=font(px)
    d.text((tx,y+h/2),text,font=f,fill=INK,anchor='lm')
    if sub: d.text((tx+f.getlength(text)+12,y+h/2),sub,font=font(max(12,px-4),False),fill=MUT,anchor='lm')
def fit(path,div,crop=None):
    im=Image.open(path).convert('RGB')
    if crop: im=im.crop(crop)
    return im.resize((im.width//div,im.height//div),Image.BOX) if div>1 else im
