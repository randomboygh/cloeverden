import sys
from PIL import Image, ImageDraw, ImageFont
F='/home/user/cloeverden/assets/fonts/PressStart2P.ttf'
src='/tmp/shots/p4/'
big=ImageFont.truetype(F,48); small=ImageFont.truetype(F,32)
BG=(28,20,13); INK=(243,231,204); AMBER=(233,180,76)
def label(d,x,y,letter,text,f=big,g=small):
    d.text((x,y),letter,font=f,fill=AMBER)
    d.text((x+int(f.getlength(letter+' ')),y+10),text,font=g,fill=INK)
def upright():
    p=[Image.open(src+'phone-%s.png'%n).convert('RGB') for n in ['list','marks','numbers']]
    t=[('А','список'),('Б','слова у кнопок'),('В','список и номера')]
    out=Image.new('RGB',(1200*3+40*4,2608+120+40),BG); d=ImageDraw.Draw(out)
    for i,im in enumerate(p):
        x=40+i*1240; label(d,x,38,*t[i]); out.paste(im,(x,120))
    out.save('/tmp/work/sheets/phone-upright-1.png')
def side():
    p=[Image.open(src+'side-%s.png'%n).convert('RGB') for n in ['list','marks','numbers']]
    t=[('А','список'),('Б','слова у кнопок'),('В','список и номера')]
    out=Image.new('RGB',(2608+80,3*(1200+120)+40),BG); d=ImageDraw.Draw(out)
    for i,im in enumerate(p):
        y=i*1320; label(d,40,y+38,*t[i]); out.paste(im,(40,y+120))
    out.save('/tmp/work/sheets/phone-side-1.png')
def pc():
    a=Image.open(src+'pc-list.png').convert('RGB'); b=Image.open(src+'pc-marks.png').convert('RGB')
    c=Image.open('/tmp/shots/base/ui-keys-help-pc.png').convert('RGB')
    crops=[(480,270),(480,300),(960,540)]
    t=[('А','список клавиш, справа крупно'),('Б','слова у кнопок, справа крупно'),('Сейчас','список в углу, справа крупно')]
    out=Image.new('RGB',(1920*2+120,3*(1080+120)+40),BG); d=ImageDraw.Draw(out)
    for i,im in enumerate([a,b,c]):
        y=i*1200; label(d,40,y+38,*t[i]); out.paste(im,(40,y+120))
        x0,y0=crops[i]; out.paste(im.crop((x0,y0,x0+960,y0+540)).resize((1920,1080),Image.NEAREST),(2000,y+120))
    out.save('/tmp/work/sheets/pc-1.png')
upright(); side(); pc()
