import sys; sys.path.insert(0,'/tmp/drv')
from caps import *
import os
out=sys.argv[1]; os.makedirs(out,exist_ok=True); G=12
S='/tmp/shots/'
def save(s,n): p=f'{out}/{n}.png'; s.save(p); print(p,s.size,os.path.getsize(p)//1024,'KB')
# 1: buttons, three windows by three sizes, a third of the size
def buttons():
    cols=['Сейчас: 5,5 мм','А: 7,3 мм','Б, самые крупные: 8,8 мм']
    rows=[('m1/bag-gear-p-%d.png',),('m2/craft-queue-rows-p-%d.png',),('m1/ui-settings-interface-p-%d.png',)]
    H=44; w,h=400,869
    s=Image.new('RGB',(3*(w+G)+G,H+len(rows)*(h+G)+G),BG); d=ImageDraw.Draw(s)
    for i,t in enumerate(cols): caption(d,G+i*(w+G),4,w,H-4,t,px=23)
    for j,(f,) in enumerate(rows):
        for i,z in enumerate((30,40,48)): s.paste(fit(S+f%z,3),(G+i*(w+G),H+j*(h+G)))
    save(s,'1-buttons')
# 2: letters at their real size
def text():
    v=[('Сейчас','m1/ui-book-axe-p-30.png',988),('×1,25 во все стороны, как предлагал: шире, буквы чуть неровные','m2/ui-book-axe-p-30-x125.png',988),
       ('Крупный: выше на треть, ширина прежняя','m1/ui-book-axe-p-30-tall.png',988),('Самый крупный: выше на две трети, ширина прежняя','m1/ui-book-axe-p-30-tall2.png',990)]
    H=52; w=1130-60; hh=[470,520,520,570]
    s=Image.new('RGB',(w+2*G,sum(hh)+4*(H+G)+G),BG); d=ImageDraw.Draw(s); y=G
    for (t,f,y0),h in zip(v,hh):
        caption(d,G,y,w,H,t,px=30); s.paste(fit(S+f,1,(60,y0,1130,y0+h)),(G,y+H)); y+=H+h+G
    save(s,'2-letters-real-size')
def whole(src,name): Image.open(S+src).convert('RGB').save(f'{out}/{name}.png'); print(name)
def bar():
    H=44; w,h=400,869; W=2*652+3*G
    s=Image.new('RGB',(W,2*H+h+G+2*(300+G)+H+G),BG); d=ImageDraw.Draw(s); x0=(W-3*w-2*G)//2
    for i,(t,f) in enumerate((('Сейчас','now/build-mode-touch-p.png'),('Новая панель','bar3/build-mode-touch-p.png'),('Открыт список «ещё»','bar2/build-mode-touch-p.png'))):
        x=x0+i*(w+G); caption(d,x,4,w,H-4,t,px=23); s.paste(fit(S+f,3),(x,H))
    y=H+h+G
    for i,(t,f) in enumerate((('На боку сейчас','now/build-mode-touch-l.png'),('На боку новая, список открыт','bar2/build-mode-touch-l.png'),('Готовый чертёж сейчас','chk/build-blueprint-phone-l.png'),('Готовый чертёж, новая','bar3/build-blueprint-phone-l.png'))):
        x=G+(i%2)*(652+G); yy=y+(i//2)*(300+H+G); caption(d,x,yy,652,H,t,px=23); s.paste(fit(S+f,4),(x,yy+H))
    save(s,'3-build-bar')
def bar_real():
    H=52; w=1200; v=[('Сейчас: блоки','now/build-mode-touch-p.png',(0,1540,1200,2230)),('Новая: блоки','bar3/build-mode-touch-p.png',(0,1580,1200,2230)),('Сейчас: готовый чертёж, крестик у края, часы оторвались','chk/build-blueprint-phone-p.png',(0,1700,1200,2230)),('Новая: готовый чертёж','bar3/build-blueprint-phone-p.png',(0,1740,1200,2230))]
    s=Image.new('RGB',(w,sum(b[3]-b[1]+H+G for _,_,b in v)),BG); d=ImageDraw.Draw(s); y=0
    for t,f,b in v: caption(d,G,y,w-2*G,H,t,px=30); s.paste(fit(S+f,1,b),(0,y+H)); y+=H+b[3]-b[1]+G
    save(s,'3-build-bar-real-size')
if len(sys.argv)<3: buttons(); text()
if len(sys.argv)>2: bar(); bar_real()
