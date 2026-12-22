# sheet.py <out> <scale-divisor> <files...>: pictures side by side, each shrunk by a whole divisor
import sys
from PIL import Image
out,d=sys.argv[1],int(sys.argv[2]); ims=[]
for a in sys.argv[3:]:
    f,_,c=a.partition('@')
    im=Image.open(f).convert('RGB')
    if c:
        x0,y0,x1,y1=map(int,c.split(',')); im=im.crop((x0,y0,x1,y1))
    ims.append(im.resize((im.width//d,im.height//d),Image.BOX))
s=Image.new('RGB',(sum(i.width for i in ims)+10*(len(ims)-1),max(i.height for i in ims)),(20,20,20)); x=0
for i in ims: s.paste(i,(x,0)); x+=i.width+10
s.save(out)
