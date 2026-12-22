# grid.py <out> <divisor> <cols> <way> <names...>
import sys
from PIL import Image
out,d,cols,way=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),sys.argv[4]; names=sys.argv[5:]
ims=[Image.open(f'/tmp/shots/now/{n}-{way}.png').convert('RGB') for n in names]
w,h=ims[0].width//d,ims[0].height//d
rows=(len(ims)+cols-1)//cols
s=Image.new('RGB',(cols*(w+8)-8,rows*(h+8)-8),(20,20,20))
for i,im in enumerate(ims): s.paste(im.resize((w,h),Image.BOX),((i%cols)*(w+8),(i//cols)*(h+8)))
s.save(out)
