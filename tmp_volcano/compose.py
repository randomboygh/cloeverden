from PIL import Image, ImageDraw, ImageFont
R='/home/user/cloeverden/content/'
F='/usr/share/fonts/truetype/dejavu/'
TITLE=ImageFont.truetype(F+'DejaVuSans-Bold.ttf',58)
BODY=ImageFont.truetype(F+'DejaVuSans.ttf',36)
BOLD=ImageFont.truetype(F+'DejaVuSans-Bold.ttf',36)
CAP=ImageFont.truetype(F+'DejaVuSans-Bold.ttf',30)
BG=(38,31,27); CREAM=(240,228,204); GOLD=(246,196,98); DIM=(190,176,152)
W=1280; M=36

def wrap(d,text,font,width):
    out=[];line=''
    for w in text.split():
        t=(line+' '+w).strip()
        if d.textlength(t,font=font)<=width: line=t
        else: out.append(line); line=w
    return out+[line]

def icon(name,k=9):
    im=Image.open(R+name).convert('RGBA'); return im.resize((im.width*k,im.height*k),0)

def crop(path,box,k=2):
    im=Image.open(path).convert('RGB').crop(box); return im.resize((im.width*k,im.height*k),0)

def cube(tex,k=5):
    # The block as an icon: its top over its side.
    t=Image.open(R+tex).convert('RGBA'); s=t.width//3
    top=t.crop((0,0,s,s)); side=t.crop((s,0,2*s,s))
    im=Image.new('RGBA',(s*k,s*k*2-s*k//2)); im.paste(top.resize((s*k,s*k),0),(0,0)); im.paste(side.resize((s*k,s*k),0),(0,s*k))
    return im

def sheet(out,title,icons,rows,facts):
    # rows: lists of (image, caption); facts: (bold, text)
    probe=ImageDraw.Draw(Image.new('RGB',(10,10)))
    head=150
    h=head
    for r in rows: h+=max(i.height for i,_ in r)+16
    blocks=[]
    for b,t in facts:
        first=probe.textlength(b+' ',font=BOLD)
        lines=wrap(probe,b+'\u00a0'+t if False else t,BODY,W-2*M-230)
        blocks.append((b,lines)); h+=len(lines)*46+18
    h+=24
    s=Image.new('RGB',(W,h),BG); d=ImageDraw.Draw(s)
    d.text((M,42),title,font=TITLE,fill=GOLD)
    x=W-M
    for ic in reversed(icons):
        x-=ic.width; s.paste(ic,(x,(head-ic.height)//2),ic); x-=22
    y=head
    for r in rows:
        x=0; rh=max(i.height for i,_ in r)
        for im,cap in r:
            s.paste(im,(x,y))
            if cap:
                tw=d.textlength(cap,font=CAP)
                d.rectangle((x+14,y+rh-60,x+14+tw+28,y+rh-14),fill=BG)
                d.text((x+28,y+rh-56),cap,font=CAP,fill=CREAM)
            x+=im.width+16
        y+=rh+16
    y+=6
    for b,lines in blocks:
        d.text((M,y),b,font=BOLD,fill=GOLD)
        for l in lines:
            d.text((M+230,y),l,font=BODY,fill=CREAM); y+=46
        y+=18
    s.save(out); print(out,s.size)

S='/tmp/shots/'
V='resources/volcanic/icons/'; O='tools/obsidian/icons/'
sheet('/tmp/sheets/1-obsidian.png','1. Обсидиан',[icon(V+'obsidian.png'),icon(O+'obsidian_knife.png'),icon(O+'obsidian_sword.png'),icon(O+'mirror_obsidian.png')],
  [[(crop(S+'n/ground-obsidian.png',(330,140,970,510)),'осколки на склоне, меч в руке')],
   [(crop(S+'r/ground-mirror.png',(266,150,906,440)),'чёрное зеркало между бронзовым и серебряным')]],
  [('Где','чёрные осколки на склонах вулкана: берутся рукой и вырастают снова. В лавовой пещере попадаются в стенах.'),
   ('Что даёт','нож бьёт на 7 (стальной на 5). Деревянный меч с обсидиановыми лезвиями бьёт на 8 (стальной на 6). Круглое чёрное зеркало на стену.'),
   ('Цена','хрупкий: хватает на 240 ударов (стали на 3600). Чинится куском обсидиана, делать с 4 уровня Ремесла.')])
sheet('/tmp/sheets/2-basalt.png','2. Тёсаный базальт',[],
  [[(Image.open(S+'p/ground-tower-turn.png').convert('RGB'),'тёсаный камень, тёсаный базальт, белёный камень с базальтом')],
   [(Image.open(S+'m2/ground-tower.png').convert('RGB').crop((0,70,1280,500)),'')]],
  [('Где','любой базальт вулкана киркой. Сейчас он даёт обычный камень, станет давать свой.'),
   ('Что даёт','тёмную кладку. Сверху блок шестигранный, как базальтовые столбы: полы, дворы, башни.'),
   ('Цена','2 базальта на верстаке, как тёсаный камень. Занимает одно из 5 последних мест под новые виды блоков, пещерам с самоцветами останется 4.')])
sheet('/tmp/sheets/3-ash.png','3. Вулканический пепел',[icon(V+'volcanic_ash.png')],
  [[(crop(S+'n/ground-ash.png',(330,20,970,380)),'')]],
  [('На снимке','слева обычные грядки, справа посаженные в тот же день, но с пеплом. Пепел виден светлой крошкой.'),
   ('Где','серые поля у кратера, лопатой. Сейчас там копается обычная земля.'),
   ('Что даёт','растёт в 1,5 раза быстрее, как с компостом, но одной горсти хватает на три урожая, а не на один.'),
   ('Цена','только дорога к вулкану.')])
sheet('/tmp/sheets/4-sulfur.png','4. Сера',[icon(V+'sulfur.png'),icon(O+'sulfur_torch.png')],
  [[(crop(S+'n/ground-sulfur.png',(396,150,712,430)),'корка у источника'),(crop(S+'q/ground-sulfur-night.png',(480,150,796,430)),'серный факел ночью')],
   [(crop(S+'q/ground-crater-night.png',(440,0,1080,330)),'вариант Б: ночные огни у кратера')]],
  [('Где','жёлтая корка у горячих источников, берётся рукой и нарастает снова.'),
   ('Что даёт','факел и фонарь с синим огнём.'),
   ('Вариант Б','ещё и сера вокруг кратера ночью горит синими огнями, как на вулкане Иджен на Яве. На это стоит прийти посмотреть.')])
sheet('/tmp/sheets/5-pumice.png','5. Пемза',[icon(V+'pumice.png')],
  [[(crop(S+'n/ground-pumice.png',(420,60,1060,400)),'светлые камни на пепле')]],
  [('Где','лёгкие светлые камни на пепле у кратера, берутся рукой.'),
   ('Что даёт','кусок пемзы в грядке держит воду: грядка сохнет 4 дня, а не 2.'),
   ('Минус','полив уже облегчают канавы и капельная бочка, а в бурдюке вода и так безопасная, фильтр не нужен.')])
