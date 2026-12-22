import sys; sys.path.insert(0,'/tmp/drv')
from caps import *
import os
W=[('Персонаж','bag-person'),('Сумка','bag-gear'),('Крафт: очередь','craft-queue-rows'),('Крафт: рецепты','craft-dye'),('Сундук','chest'),('Права на землю','land-rights'),('Команда','team-panel'),('Запросы','team-asks'),('Карточка игрока','team-person'),('Обмен','trade-window'),('Карта','ui-map'),('Книга знаний','ui-book'),('Статья в книге','ui-book-axe'),('Пауза','ui-menu'),
('Настройки: игра','ui-settings-game'),('Настройки: интерфейс','ui-settings-interface'),('Настройки: графика','ui-settings-graphics'),('Настройки: другое','ui-privacy'),('Что нового','ui-changes'),('Стройка: блоки','build-mode-touch'),('Стройка: мебель','x-tab-furniture'),('Готовый чертёж','build-blueprint-phone'),('Моя копия','build-copy-phone'),('Земледелие','ground-farm-mode-touch'),('Экран игры','ui-touch'),('Жесты','gesture-wheel'),('Фразы чата','chat-phrases'),('Фото','photo-ui'),('Музыка','music-melodies'),
('Картина','paintings-window'),('Зеркало','mirror-window'),('Табличка','signs-window'),('Записка','notes-write'),('Своя книга','books-write'),('Чужая книга','books-read'),('Книжный шкаф','books-shelf-window'),('Гибель','death'),('Главное меню','ui-main-menu'),('Загрузить игру','ui-main-menu-worlds'),('Новая игра','ui-setup'),('Присоединиться','ui-main-menu-join'),('Создать сервер','ui-main-menu-host')]
def src(n,way):
    for d in ('re','chk','now'):
        p=f'/tmp/shots/{d}/{n}-{way}.png'
        if os.path.exists(p): return p
    raise SystemExit('missing '+n+way)
out=sys.argv[1]; os.makedirs(out,exist_ok=True)
PER=15; G=12; H=40
for way,cols,(w,h) in (('p',5,(400,869)),('l',3,(652,300))):
    div=3 if way=='p' else 4
    for k in range(0,len(W),PER):
        part=W[k:k+PER]; rows=(len(part)+cols-1)//cols
        s=Image.new('RGB',(cols*(w+G)+G,rows*(h+H+G)+G),BG); d=ImageDraw.Draw(s)
        for i,(t,n) in enumerate(part):
            x=G+(i%cols)*(w+G); y=G+(i//cols)*(h+H+G)
            caption(d,x,y,w,H,t,k+i+1,px=22)
            s.paste(fit(src(n,way),div),(x,y+H))
        f=f"{out}/windows-{'upright' if way=='p' else 'side'}-{k//PER+1}.png"; s.save(f); print(f,s.size,os.path.getsize(f)//1024,'KB')
