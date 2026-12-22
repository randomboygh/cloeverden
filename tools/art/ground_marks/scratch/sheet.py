import sys
from PIL import Image, ImageDraw
# sheet.py out cols scale files...
out=sys.argv[1]; cols=int(sys.argv[2]); sc=float(sys.argv[3]); fs=sys.argv[4:]
ims=[Image.open(f).convert('RGB') for f in fs]
w=int(ims[0].width*sc); h=int(ims[0].height*sc)
rows=(len(ims)+cols-1)//cols
S=Image.new('RGB',(cols*(w+4),rows*(h+18)),(15,15,15)); d=ImageDraw.Draw(S)
for i,(f,im) in enumerate(zip(fs,ims)):
    x=(i%cols)*(w+4); y=(i//cols)*(h+18)
    d.text((x+3,y+3),f.split('/')[-2]+'/'+f.split('/')[-1],fill=(255,255,255))
    S.paste(im.resize((w,h),Image.LANCZOS if sc<1 else Image.NEAREST),(x,y+16))
S.save(out); print(S.size)
