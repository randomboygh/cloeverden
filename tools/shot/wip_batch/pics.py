from PIL import Image, ImageDraw, ImageFont
import os
SRC='/tmp/w/s4/'
OUT='/mnt/project-files/cloeverden-builds/crafting/batch-furnaces/'
os.makedirs(OUT, exist_ok=True)
F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',46)
f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',36)
BG=(24,18,14); INK=(240,226,196); DIM=(196,178,140)
def band(w,lines):
    h=24+sum(58 if i==0 else 46 for i in range(len(lines)))+10
    im=Image.new('RGB',(w,h),BG); d=ImageDraw.Draw(im); y=20
    for i,t in enumerate(lines):
        d.text((36,y),t,font=F if i==0 else f,fill=INK if i==0 else DIM); y+=58 if i==0 else 46
        assert d.textlength(t,font=F if i==0 else f) < w-60, t
    return im
def stack(parts):
    w=parts[0].width; W=Image.new('RGB',(w,sum(p.height for p in parts)),BG); y=0
    for p in parts: W.paste(p,(0,y)); y+=p.height
    return W
def shot(n,box=None):
    im=Image.open(SRC+n+'.png').convert('RGB')
    return im.crop(box) if box else im
def save(im,n): im.save(OUT+n); print(n,im.size)
TOP=(0,540,1200,2230)
save(stack([band(1200,['А. Кнопка «Партия»','Одно касание загружает одну ячейку печи']),shot('a2-working',TOP)]),'1-a-button.png')
save(stack([band(1200,['Б. Переключатель способа','MAX, ×5 и молоток делают так, как выбрано']),shot('b2-batch',TOP)]),'2-b-switch.png')
save(stack([band(1200,['В. Без кнопок','Ушёл от станка: он сам доделает очередь']),shot('c1-queue',(0,480,1200,2230))]),'3-c-walk-away.png')

# The station's own line in its states: the lower half of the window.
def lower(n,top=1700,bottom=1840): return shot(n,(0,top,1200,bottom))
import sys
rows=[('Пустая печь: огня на 12 часов','a1-empty'),('Одна ячейка готова, две в работе','a2-working'),('Огня не хватит: часы красные','a5-short'),('Печь погасла: партия ждёт огня','a4-cold'),('Горн с мехами: партия идёт быстрее','a3-forge')]
save(stack([p for t,n in rows for p in (band(1200,[t]),lower(n))]),'4-states.png')
save(stack([band(1200,['Печь, открытая из сумки','Готовое можно забрать и отсюда']),shot('d1-bag',(0,700,1200,1680))]),'5-bag.png')
