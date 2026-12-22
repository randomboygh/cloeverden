import sys
from PIL import Image
# crop.py out cols scale file:x,y,w,h ...
out=sys.argv[1]; cols=int(sys.argv[2]); sc=float(sys.argv[3]); ims=[]
for a in sys.argv[4:]:
    f,b=a.rsplit(':',1); x,y,w,h=map(int,b.split(','))
    im=Image.open(f).convert('RGB').crop((x,y,x+w,y+h)); ims.append(im.resize((int(w*sc),int(h*sc)),Image.NEAREST))
W=max(i.width for i in ims); H=max(i.height for i in ims); rows=(len(ims)+cols-1)//cols
S=Image.new('RGB',(cols*(W+6),rows*(H+6)),(255,0,255))
for n,i in enumerate(ims): S.paste(i,((n%cols)*(W+6),(n//cols)*(H+6)))
S.save(out); print(S.size)
