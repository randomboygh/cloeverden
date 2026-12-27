# The week in brief

What a player finds new in Cloeverden each week, told shortly and without technical details: the tab
«Week in brief» of «What's new» in the game (`SettingsMenu._add_weeks`) and the news of the README.
`tools/build_info.py` reads this file into `build_info.json` (`weeks`, the newest `WEEKS`), so a week shows
in the next build of main; `python3 tools/doc_index.py` writes it into `README.md` and `README_RU.md`
(`tools/readme_news.py`): run it after every change here, CI's `lint` fails without it.

This page holds every language itself and has no `_RU` copy. A week, newest first:

- `## YYYY-MM-DD – YYYY-MM-DD`: its Monday and Sunday;
- the week's videos, if it has any, a line each: the poster, a link to the video. Only the README shows them.
  `tools/promo/week_media.py` puts a finished video with its poster into `docs/media/weeks/` and prints its
  line; the link leads to the game's site, which gets the video with main's next build, as GitHub only
  downloads a video kept in a repository;
- `### en`, `### ru`, `### de`…: its text in a language (English and Russian always; the game shows the
  player's language, else English). The first line is the headline; a line `@<icon> <title>` starts a
  part of the week under a strip with that icon (a name of `src/client/common/ui_icons_later.gd`, such as
  `farm_sow`, `music`, `snow`, `team`); a line starting `- ` is a point of a list; any other line is a
  paragraph. Plain text: no Markdown inside, no links.

The week is written from the «What's new» lines of the PRs merged that week: only what a player notices
and enjoys, grouped into parts by theme (the biggest first), one to three points a part.

The README and the game list the newest 12 weeks (`WEEKS`). A week that leaves the list takes its videos with
it: delete their files and lines (`tools/doc_index.py --check` names them).

## 2026-12-21 – 2026-12-27

[![Winter](media/weeks/2026-12-22-winter.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-22-winter.mp4)
[![Yard](media/weeks/2026-12-25-yard.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-25-yard.mp4)
[![Wild](media/weeks/2026-12-25-wild.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-25-wild.mp4)
[![Adventure](media/weeks/2026-12-25-adventure.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-25-adventure.mp4)
[![Holidays](media/weeks/2026-12-25-holidays.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-25-holidays.mp4)
[![Building](media/weeks/2026-12-22-building.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-22-building.mp4)
[![Garden](media/weeks/2026-12-22-garden.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-22-garden.mp4)
[![Hunting](media/weeks/2026-12-22-hunting.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-22-hunting.mp4)
[![Travel](media/weeks/2026-12-22-travel.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-22-travel.mp4)
[![Strangers](media/weeks/2026-12-22-strangers.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-22-strangers.mp4)
[![Interface](media/weeks/2026-12-22-interface.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-22-interface.mp4)

### en
The biggest week yet: a character drawn anew, hens, sheep and cows in the yard, a dive to the bottom of the lake and a sky full of surprises.
@paw A yard of your own
- Tame wild hens, sheep and cows and lead them home: eggs every morning, wool to spin and dye, milk for butter, cheese and pancakes. Chicks, lambs and calves are born in the yard.
- Whistle, and all your animals come running. At night keep the gate shut: a fox or a wolf may drop by.
@person A new character
- Your character is drawn anew from head to toe, and hair, beards, hats and clothes are fitted to the new look.
- Pick hair, eyes, brows, beard and marks by pictures on the character itself, or press «Random» and see who comes out.
@wind Living weather
- A downpour comes over the land as a wall, so you can run for a roof in time. Heat lightning plays before a thunderstorm, hail lies on the ground, and roofs steam after a summer rain.
- Dew and spiders' webs on clear mornings, a rainbow at a waterfall, dust devils in the steppe and ash by a volcano.
- Winter days are short, with long blue shadows, and the wind drives trickles of snow along the ground.
@boat Under the water
- Dive in deep water: shafts of light, bubbles and your own breath to watch.
- Mussels, seashells, seaweed and now and then amber lie on the bed of lakes and of the sea.
@map_place Far lands worth the trip
- Volcanoes with obsidian and blue fires at night, mammoth tusks and ice sculptures in the tundra, cocoa and mahogany in the jungle.
- Gem caves under the far lands: turquoise, emerald, amethyst, topaz and, in the deepest dark, ruby. The jewelry made of the stones glows softly.
@star Rare sights
- Once a year the steppe bursts into bloom, salmon run up the rivers, and geese, cranes and swans pass over in spring and autumn.
- On a clear night a meteorite falls over the taiga: find the crater and make a knife or a singing bowl of sky iron.
- Once in three years the moon covers the sun: it gets dark in the middle of the day, the birds fall silent and the wolves wake up.
@cards Collectible cards
- An album of 134 cards of places, beasts, dishes and deeds: gather the parts, merge the cards and hang the finest on the wall.
- Trophy fish, insects and rare finds are cards too: the larger the find, the richer its card.
@build_roof Building
- 50 ready blueprints, from a cabin to a bridge; copy a whole house, or draw a roof in one swipe.
- Houses stand on slopes on their own supports, and walls and furniture grow old gracefully.
- A closed room holds the warmth of its fire, and an open door lets it out.
@farm_sow Garden and kitchen
- Potatoes, cabbage, onions, beets, pears and plums, with borscht, baked potatoes and jam to make of them.
- The furnace and the campfire cook by themselves: put things in, walk away and come back to them ready.
@work_lock Work by itself
- Lock the action button, and your character fells trees, mines, gathers, mows and fishes on their own and carries the haul to a chest.
- Tap a faraway tree, chest or spot on the map, and they walk there.
@duel Hunting and fights
- Bows, slings and spears are drawn: the longer you hold, the truer the shot. Hunters see the trails of beasts.
- Fire arrows light the dark and set campfires burning. Blows land with sparks, and an axe or a pickaxe strikes in a fight too.
- Challenge a friend to a duel by consent: no death, nothing lost.
@team Together
- Throw snowballs at friends and carry them on your back.
- Trade face to face, send a bottle of your own across the sea and share the explored map with your team.
- Give a whole world to a friend as one file, or close the game on your computer and leave its server running. Your character moves to another device with a code.
@music Music and looks
- Four new instruments: a flute, a kalimba, a lyre and bells. The others, and all the game's music, sound closer to real ones.
- See the world as on a pocket game's screen, as an ink drawing, in lilac tones or as a toy town: «Settings → Graphics».
@book Easier to begin
- Newcomers are safer: a peaceful circle round the start and a minute of protection after a death.
- Start a new world in any land you have already seen; «The first day» leads you step by step, and quiet hints come when you need them.
- The way back to your lost things is marked, and you choose what a death takes.

### ru
Самая большая неделя: заново нарисованный персонаж, куры, овцы и коровы во дворе, ныряние на дно озера и небо, полное сюрпризов.
@paw Свой двор
- Приручайте диких кур, овец и коров и ведите их домой: каждое утро яйца, шерсть для пряжи и вязания, молоко для масла, сыра и блинов. Во дворе рождаются цыплята, ягнята и телята.
- Свистните, и все ваши животные сбегутся к вам. А на ночь закрывайте калитку: может заглянуть лиса или волк.
@person Новый персонаж
- Персонаж нарисован заново с головы до ног, а причёски, бороды, шапки и одежда подогнаны под новый вид.
- Выбирайте волосы, глаза, брови, бороду и отметины по картинкам прямо на персонаже или нажмите «Случайно» и посмотрите, кто получится.
@wind Живая погода
- Ливень идёт по земле стеной, и можно успеть под крышу. Перед грозой играют зарницы, град лежит на земле, а после летнего дождя от крыш поднимается пар.
- Роса и паутина ясным утром, радуга у водопада, пыльные вихри в степи и пепел у вулкана.
- Зимние дни стали короткими, с длинными синими тенями, а ветер гонит по земле струйки снега.
@boat Под водой
- Ныряйте на глубине: лучи света, пузырьки и запас воздуха, за которым нужно следить.
- На дне озёр и моря лежат мидии, ракушки, водоросли, а иногда и янтарь.
@map_place Дальние земли, ради которых стоит идти
- Вулканы с обсидианом и синими огнями по ночам, бивни мамонтов и ледяные фигуры в тундре, какао и красное дерево в джунглях.
- Самоцветные пещеры под дальними землями: бирюза, изумруды, аметисты, топазы и, в самой глубокой темноте, рубины. Украшения из этих камней мягко светятся.
@star Редкие явления
- Раз в год степь зацветает, лосось идёт вверх по рекам, а весной и осенью над головой пролетают гуси, журавли и лебеди.
- Ясной ночью над тайгой падает метеорит: найдите кратер и сделайте нож или поющую чашу из небесного железа.
- Раз в три года луна закрывает солнце: среди дня темнеет, птицы замолкают, а волки просыпаются.
@cards Коллекционные карточки
- Альбом из 134 карточек: места, звери, блюда и дела. Собирайте части, соединяйте карточки и вешайте лучшие на стену.
- Трофейная рыба, насекомые и редкие находки тоже стали карточками: чем крупнее находка, тем богаче карточка.
@build_roof Стройка
- 50 готовых чертежей, от избы до моста; можно скопировать дом целиком или вывести крышу одним движением.
- Дома стоят на склонах на своих опорах, а стены и мебель красиво стареют.
- Закрытая комната держит тепло очага, а открытая дверь его выпускает.
@farm_sow Огород и кухня
- Картофель, капуста, лук, свёкла, груши и сливы, а из них борщ, печёная картошка и варенье.
- Печь и костёр работают сами: положите вещи, уйдите по делам и вернитесь к готовому.
@work_lock Работа сама собой
- Закрепите кнопку действия, и персонаж сам рубит лес, добывает руду, собирает, косит и рыбачит, а добычу относит в сундук.
- Нажмите на далёкое дерево, сундук или место на карте, и он дойдёт туда сам.
@duel Охота и бой
- Лук, пращу и копьё теперь натягивают: чем дольше держите, тем точнее выстрел. Охотник видит следы зверей.
- Огненные стрелы освещают темноту и поджигают костры. Удары высекают искры, а в бою годятся и топор, и кирка.
- Вызовите друга на дуэль по согласию: без смерти и без потерь.
@team Вместе
- Бросайте в друзей снежки и носите их на спине.
- Обменивайтесь вещами лицом к лицу, отправляйте по морю свою бутылку с посланием и делитесь с командой разведанной картой.
- Отдайте другу целый мир одним файлом или закройте игру на компьютере, а сервер оставьте работать. Персонаж переезжает на другое устройство по коду.
@music Музыка и облик
- Четыре новых инструмента: флейта, калимба, лира и колокольчики. Остальные, как и вся музыка игры, звучат ближе к настоящим.
- Посмотрите на мир как на экране карманной игры, как на рисунок тушью, в сиреневых тонах или как на игрушечный город: «Настройки → Графика».
@book Легче начать
- Новичкам спокойнее: мирный круг у начала мира и минута защиты после смерти.
- Начинайте новый мир в любом краю, где уже бывали; «Первый день» ведёт шаг за шагом, а тихие подсказки приходят, когда нужны.
- Путь к потерянным вещам отмечен, и вы сами решаете, что забирает смерть.

## 2026-12-14 – 2026-12-20

[![Farm](media/weeks/2026-12-18-farm.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-18-farm.mp4)
[![Nature](media/weeks/2026-12-18-nature.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-18-nature.mp4)
[![By water](media/weeks/2026-12-18-water.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-18-water.mp4)
[![Cozy home](media/weeks/2026-12-18-home.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-18-home.mp4)
[![Holidays](media/weeks/2026-12-18-yard.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-18-yard.mp4)
[![Together](media/weeks/2026-12-18-together.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-18-together.mp4)
[![The world](media/weeks/2026-12-19-world.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-19-world.mp4)

### en
A cozy week: a home full of crafts, a garden that grows with you and winter magic in the sky.
@farm_sow Farm and garden
- Every plant and tree now gives seeds. New crops: pumpkin and sunflower.
- A greenhouse for winter, irrigation ditches, scarecrows against crows and, very rarely, a giant vegetable.
@fermenting_barrel Kitchen and pantry
- Bees and honey: settle a hive and gather combs for honey, wax candles, mead, jam and gingerbread.
- A fermenting barrel for kvass, cider, beer and pickles; after three mugs the world starts to sway.
@fish_trap Fishing
- Each fish bites at its own hours, and trophy catches carry their weight and your name.
- Fish ponds, fish traps and crayfish traps.
@snow Winter
- Northern lights, sparkling snow, morning hoarfrost and steam over open water.
- Skate on frozen lakes and warm up sitting by the fire.
@music Music
- Play a pipe, a drum or gusli, compose your own melodies and play them together with friends.
@cupboard Home
- Paintings, patterned rugs, mirrors to change your hairstyle, books you write yourself and furniture you can dye.
@boat Out in the world
- Far islands with coral reefs, gold panning in rivers, flowers that grow over ore and bottles with messages washed up on the shore.
@team Together
- See where your teammates are, call them to a spot on the map and share markers.
- Leave notes and guest-book lines for other travellers.
@sliders Easier to play
- The right tool comes to hand by itself; quick eat and drink buttons; pinned recipes.
- Controls for the left hand and a photo mode.
@person Your character
- Grows thinner or fuller, tans in the sun, and hair and beard grow until cut.

### ru
Уютная неделя: дом, полный ремёсел, сад, который растёт вместе с вами, и зимнее волшебство в небе.
@farm_sow Огород и сад
- Теперь семена даёт каждое растение и дерево. Новые грядки: тыква и подсолнух.
- Теплица для зимы, оросительные канавы, пугала от ворон и, очень редко, овощ-великан.
@fermenting_barrel Кухня и припасы
- Пчёлы и мёд: заселите улей и собирайте соты — мёд, восковые свечи, медовуха, варенье и пряники.
- Бочка для брожения: квас, сидр, пиво и соленья; после трёх кружек мир начинает покачиваться.
@fish_trap Рыбалка
- У каждой рыбы свои часы клёва, а трофейный улов хранит вес и ваше имя.
- Пруд для рыбы, верши и ловушки для раков.
@snow Зима
- Северное сияние, искрящийся снег, утренний иней и пар над открытой водой.
- Катайтесь на коньках по замёрзшим озёрам и грейтесь, сидя у костра.
@music Музыка
- Играйте на дудке, барабане или гуслях, сочиняйте свои мелодии и играйте их вместе с друзьями.
@cupboard Дом
- Картины, ковры с узором, зеркала, чтобы сменить причёску, книги, которые пишете вы сами, и мебель, которую можно покрасить.
@boat В мире
- Далёкие острова с коралловыми рифами, золото в речном песке, цветы, растущие над рудой, и бутылки с посланиями на берегу.
@team Вместе
- Видно, где ваши товарищи; их можно позвать к месту на карте и поделиться метками.
- Оставляйте записки и строчки в гостевых книгах для других путников.
@sliders Играть проще
- Нужный инструмент сам берётся в руку; быстрые кнопки «поесть» и «попить»; закреплённые рецепты.
- Управление для левой руки и фоторежим.
@person Ваш персонаж
- Худеет или полнеет, загорает на солнце, а волосы и борода растут, пока их не подстричь.

## 2026-12-07 – 2026-12-13

[![Week in brief](media/weeks/2026-12-15.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-15.mp4)

### en
A new name, food that keeps all winter and wild nature that can burn: Cloeverden grows up.
@act_eat Kitchen and pantry
- Salt meat and fish, or smoke them in a smokehouse so they never spoil.
- Boil vegetable, mushroom and meat stews and fish soup in a clay pot; a hand quern grinds grain twice as fast, acorns too.
@storm Wild nature
- Dry thunderstorms: lightning sets trees alight, and a forest fire creeps downwind until rain or water stops it.
- The burn heals in stages: morels first, then fireweed for tea, young trees and at last grass.
- Where people walk often, the grass wears into a path that grows over when left alone.
@light Light in the dark
- An oil lamp from the potter's wheel and a mushroom lamp that glows without fire; a burnt-out lantern is refilled, not lost.
- On the highest shadow quality every fire and lantern casts real shadows, of grass and bushes too.
@map_bell Around home
- A bell everyone within 128 m hears; your team sees on the minimap where it rang.
- A compass keeps your own bed, fire and chests at the minimap's edge, and a fish trap catches fish while you are away.
- Treasures to find: gold and silver rings, amber and crystal pendants, goblets for the table.
@backpack Gear
- Snowshoes for deep snow, a tarred cloak against rain and snow, and forge bellows for faster smelting.
- Crafting takes materials from the chests within reach, not only from the bag.
@sliders Easier to play
- The character tab shows what helps and hinders your body right now; the book explains health, warmth and skills.
- Export all your worlds and settings to a file and bring them back on another device.

### ru
Новое имя, еда, которая хранится всю зиму, и дикая природа, которая может загореться: Cloeverden взрослеет.
@act_eat Кухня и припасы
- Солите мясо и рыбу или коптите их в коптильне, чтобы они никогда не портились.
- Варите овощное, грибное и мясное рагу и уху в глиняном горшке; ручная мельница мелет зерно вдвое быстрее, и жёлуди тоже.
@storm Дикая природа
- Сухие грозы: молния поджигает деревья, и лесной пожар ползёт по ветру, пока его не остановит дождь или вода.
- Гарь оживает по шагам: сперва сморчки, потом иван-чай для чая, молодые деревья и наконец трава.
- Где часто ходят, трава вытаптывается в тропинку, которая без людей снова зарастает.
@light Свет в темноте
- Масляная лампа с гончарного круга и грибной светильник, светящий без огня; догоревший фонарь заправляют, а не теряют.
- На самом высоком качестве теней каждый костёр и фонарь отбрасывает настоящие тени, и от травы с кустами тоже.
@map_bell Вокруг дома
- Колокол слышат все в 128 м; ваша команда видит на мини-карте, где он прозвонил.
- Компас держит ваши кровать, костёр и сундуки у края мини-карты, а верша ловит рыбу, пока вас нет.
- Сокровища: золотые и серебряные кольца, подвески из янтаря и хрусталя, кубки для стола.
@backpack Снаряжение
- Снегоступы для глубокого снега, просмолённый плащ от дождя и снега и кузнечные мехи для быстрой плавки.
- Крафт берёт материалы из сундуков рядом, а не только из сумки.
@sliders Играть проще
- Вкладка персонажа показывает, что сейчас помогает и мешает телу; книга объясняет здоровье, тепло и навыки.
- Все миры и настройки можно сохранить в файл и вернуть на другом устройстве.

## 2026-11-30 – 2026-12-06

[![Week in brief](media/weeks/2026-12-08.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-08.mp4)

### en
The world lives by the seasons: autumn colours, winter drifts, hunting packs and a book of everything you learn.
@act_read Book of knowledge
- A book in the pause menu with every recipe, thing and station you know, the animals and plants you met and short articles about the world.
- Skills open new recipes as they grow, and a skill left unused fades only slowly.
@season Seasons
- In autumn each tree turns its own colour and leaves float down rivers; in spring blossom petals fall under the trees.
- Meadow flowers change with the seasons, and cherries and apples ripen on the trees to be picked by hand.
@snow Winter
- Snowdrifts heap up against walls and cliffs, and you can walk on them; fresh snow fills old footprints.
- Thin ice cracks underfoot, puddles freeze overnight, and snow falls off the crowns when you chop or pass by.
@wind Wind and storms
- Wind leans the flames, carries seeds and makes walking hard; a storm can blow an old tree over.
- Storms wash driftwood, shells and amber up on the sea shore.
@trap Hunting
- Wolves hunt in packs, and predators leave carcasses that crows and foxes finish off.
- Animals live by districts: a hunted-out place stays empty for a while. Walk slowly to stalk wary beasts.
@boat Out in the world
- New worlds have grottos and sinkholes into huge halls underground, and water lilies on still shallows.
- A demo world: an island with a castle and a walled town; a rowing boat you can jump from ashore or into the water.
@sliders Easier to play
- Search in the bag and in crafting, things to set down sorted into tabs, and keys you can rebind on a computer.
- Star your favourite worlds; «Load a game» shows your character and a map of the place.

### ru
Мир живёт по сезонам: осенние краски, зимние сугробы, волчьи стаи и книга всего, что вы узнали.
@act_read Книга знаний
- Книга в меню паузы: все известные рецепты, вещи и станки, встреченные звери и растения и короткие статьи о мире.
- С ростом навыков открываются новые рецепты, а заброшенный навык угасает очень медленно.
@season Времена года
- Осенью каждое дерево желтеет по-своему и листья плывут по рекам; весной под деревьями опадают лепестки цветения.
- Луговые цветы меняются по сезонам, а вишни и яблоки зреют на деревьях, и их можно рвать руками.
@snow Зима
- Сугробы наметает у стен и скал, по ним можно ходить; свежий снег засыпает старые следы.
- Тонкий лёд трещит под ногами, лужи замерзают за ночь, а снег сыплется с крон, когда рубите или проходите мимо.
@wind Ветер и бури
- Ветер клонит пламя, разносит семена и мешает идти; буря может повалить старое дерево.
- Шторма выносят на морской берег плавник, ракушки и янтарь.
@trap Охота
- Волки охотятся стаей, а хищники оставляют туши, которые доедают вороны и лисы.
- Звери живут по округам: выбитое место надолго пустеет. Идите медленно, чтобы подкрасться к осторожному зверю.
@boat В мире
- В новых мирах есть гроты и провалы в огромные подземные залы, а на тихом мелководье растут кувшинки.
- Демо-мир: остров с замком и городом за стеной; цельная лодка, из которой можно спрыгнуть на берег или в воду.
@sliders Играть проще
- Поиск в сумке и в крафте, ставящиеся вещи по вкладкам и переназначение клавиш на компьютере.
- Отмечайте любимые миры звездой; «Загрузить игру» показывает персонажа и карту местности.

## 2026-11-23 – 2026-11-29

[![Week in brief](media/weeks/2026-12-01.jpg)](https://randomboygh.github.io/cloeverden/video/2026-12-01.mp4)

### en
Trees grow in 3D, building turns into a blueprint you can undo, and homes get furniture, wells and tiled roofs.
@log Trees in 3D
- Every tree, bush, stump and sapling is drawn in 3D: crowns of leaf clumps and needle fronds, whole from any side.
- Trees blossom in spring, carry snow in winter and sway in the wind; a felled tree falls whole and casts its shadow.
- Logs, fallen and broken trunks lie in the woods to be chopped up.
@build_plane Building
- The blueprint shows the building to be in its real materials, and doors, windows and furniture go into it too.
- Undo and redo, an eyedropper, a paint roller to swap materials and floors switched one by one.
- The ground under a new building levels itself, and a missing material shows in red.
@cupboard Home
- Chairs, benches, stone tables, beds, bookcases and a safe; set a jug, bread or a candlestick on a table.
- A well and a bucket, red, slate and glazed roof tiles, a wreath for the door; doors open by themselves as you walk in.
@snow Winter fun
- Build a snowman from snow, branches, charcoal and a carrot; in the warmth it melts away.
@wind Wind
- Gusts roll over the fields in waves, and campfires glow warm through the fog.
@farm_sow Garden and hunting
- Sow seeds straight on grass without tilling, though fewer come up; a baited trap catches rabbits while you are away.

### ru
Деревья стали объёмными, стройка превратилась в чертёж с отменой, а в домах появились мебель, колодцы и черепица.
@log Деревья в 3D
- Все деревья, кусты, пни и ростки теперь объёмные: кроны из пучков листьев и лап хвои, целые с любой стороны.
- Весной деревья цветут, зимой держат снег и качаются на ветру; срубленное дерево падает целиком и отбрасывает тень.
- В лесу лежат брёвна, упавшие и сломанные стволы, их можно разрубить.
@build_plane Стройка
- Чертёж показывает будущий дом в настоящих материалах, в него ставятся и двери, окна, мебель.
- Отмена и повтор, пипетка, валик для замены материала и переключение этажей.
- Земля под новым домом выравнивается сама, а нехватка материала видна красным.
@cupboard Дом
- Стулья, скамьи, каменные столы, кровати, книжные шкафы и сейф; на стол можно поставить кувшин, хлеб или подсвечник.
- Колодец и ведро, красная, сланцевая и глазурованная черепица, венок на дверь; двери открываются сами, когда вы входите.
@snow Зимние забавы
- Слепите снеговика из снега, веток, угля и морковки; в тепле он тает.
@wind Ветер
- Порывы волнами бегут по полям, а костры тепло светятся сквозь туман.
@farm_sow Огород и охота
- Сейте прямо в траву без вспашки, хоть всходит и меньше; ловушка с приманкой ловит кроликов, пока вас нет.

## 2026-11-16 – 2026-11-22

### en
Make the game your own: a new chibi character with looks and clothes, a content editor and a much wider world.
@person Your character
- The character is now a chibi with a big head: pick hair, skin, eyes, beard, build and figure.
- New clothes, hats, shoes and jewellery, and twelve dyes boiled from plants and minerals to colour them in a dye vat.
@boat A wider world
- Biomes are much larger and rivers longer; caves with glowing mushrooms, crystals, flooded halls and lava.
- Deserts with cacti and tumbleweeds, misty swamps, rare volcanic land and a rainbow after rain.
@rain Water and weather
- Waves wash up low sandy shores and leave foam on wet sand; the wind ripples the water and whitens its crests.
- Water freezes slowly from the shallows; rain fills barrels, catchers and waterskins, and sea water can be boiled fresh.
@trap Animals
- The boar, fox, deer, hare, bear and small birds are redrawn; a killed animal lies where it fell until picked up.
- The black grouse lives in forests and bogs; a struck animal flinches and flashes red.
@gauge New skills
- Hardiness adds health cells, Strength lets you carry more, and roasted food or sleep by a fire gives golden health.
@hammer Ruins and the editor
- Abandoned buildings slowly crack and crumble into ruins; a cracked block is mended for free.
- A content editor: change any item, creature or recipe, paint item models and share your mod as a file or with your server.

### ru
Игра под себя: новый персонаж-чиби с внешностью и одеждой, редактор контента и куда более просторный мир.
@person Ваш персонаж
- Персонаж теперь чиби с большой головой: выбирайте волосы, кожу, глаза, бороду, телосложение и фигуру.
- Новая одежда, шапки, обувь и украшения, а двенадцать красок из растений и минералов окрашивают их в чане.
@boat Мир шире
- Биомы стали намного больше, реки длиннее; пещеры со светящимися грибами, кристаллами, затопленными залами и лавой.
- Пустыни с кактусами и перекати-полем, туманные болота, редкие вулканические земли и радуга после дождя.
@rain Вода и погода
- Волны набегают на низкий песчаный берег и оставляют пену на мокром песке; ветер рябит воду и белит гребни.
- Вода замерзает постепенно от мелководья; дождь наполняет бочки, сборники и бурдюки, а морскую воду можно выпарить.
@trap Звери
- Кабан, лиса, олень, заяц, медведь и мелкие птицы перерисованы; убитый зверь лежит, пока его не подберут.
- В лесах и на болотах живёт тетерев; от удара зверь вздрагивает и вспыхивает красным.
@gauge Новые навыки
- Закалка добавляет клетки здоровья, Сила позволяет нести больше, а жареная еда и сон у костра дают золотое здоровье.
@hammer Руины и редактор
- Брошенные постройки трескаются и рассыпаются в руины; треснувший блок чинится бесплатно.
- Редактор контента: меняйте любую вещь, зверя или рецепт, рисуйте модели вещей и делитесь модом файлом или на своём сервере.

## 2026-11-09 – 2026-11-15

### en
The game comes to Android, and the world fills with small wonders: glowing surf, will-o'-the-wisps and steam over morning water.
@device On Android
- The game installs on Android phones with its own icon: play alone, join a server or host one, even with bots.
- Join a server with other mods: the game downloads what it lacks by itself. The phone vibrates for a bite or a falling tree.
@sun Living air and water
- Reflections in water, the sun's glittering path at dawn and dusk, rings from jumping fish and steam on cold mornings.
- Breath steams in frost, midges and dragonflies dance over water, the air shimmers over fires.
- In winter snowflakes and frost creep in at the screen's edges, and low health makes them pulse red.
@moon Wonders of nature
- Will-o'-the-wisps over swamps at night, surf glowing blue with plankton, and mushroom fairy rings that bring good dreams.
- Giant puffballs, sundew, mimosa and the evening primrose; amber, geodes and ammonites hidden in stone.
- Ferns in the forests and clover meadows where hares and deer come to graze.
@fish_trap Winter fishing
- Cut a hole in the ice with an ice pick or an auger and fish through it with a winter rod.
@build_plane Building
- Drag things to a new place in build mode; they drop into place with a puff of dust and a thud.
- Caves are entered by descents into roomy domed halls.

### ru
Игра пришла на Android, а мир наполнился маленькими чудесами: светящийся прибой, блуждающие огоньки и пар над утренней водой.
@device На Android
- Игра ставится на телефоны Android со своим значком: играйте одни, подключайтесь к серверу или создавайте свой, даже с ботами.
- Можно зайти на сервер с другими модами: игра сама скачает недостающее. Телефон вибрирует от поклёвки или падения дерева.
@sun Живой воздух и вода
- Отражения в воде, солнечная дорожка на рассвете и закате, круги от рыбы и пар над водой холодным утром.
- Пар изо рта на морозе, мошкара и стрекозы над водой, марево над кострами.
- Зимой снежинки и иней ползут по краям экрана, а при малом здоровье края пульсируют красным.
@moon Чудеса природы
- Блуждающие огоньки над болотами ночью, прибой, светящийся синим от планктона, и ведьмины кольца грибов, дарящие добрые сны.
- Гигантские дождевики, росянка, мимоза и ночная примула; янтарь, жеоды и аммониты в камне.
- Папоротники в лесах и клеверные луга, куда приходят пастись зайцы и олени.
@fish_trap Зимняя рыбалка
- Пробейте лунку пешнёй или ледобуром и ловите через неё зимней удочкой.
@build_plane Стройка
- В режиме стройки вещи перетаскиваются на новое место и встают с облачком пыли и стуком.
- В пещеры ведут спуски в просторные залы со сводами.

## 2026-11-02 – 2026-11-08

### en
The week survival took shape: warmth, thirst and sleep, a home with doors and furniture, a garden, teams and land of your own.
@person Survival
- Keep warm with clothes of fibre and fur, drink from lakes or a waterskin, and sleep on a mat or in a bed.
- When every player sleeps, the night passes quickly; after a death you rise at your bed or campfire.
@build_square Building
- A build mode with blueprints of walls, floors and rooms, slopes and steps, built block by block from the bag.
- Doors, windows, ladders, hatches, fences with gates, a brick fireplace and furniture: tables, stools, beds, cupboards.
@farm_sow Garden and animals
- Hoe beds, water them and grow wheat, turnips, carrots, peas and flax through the seasons; plant acorns and cones.
- Tame a hare with carrots and shear its fluff for yarn; animals are redrawn, and boars, bears and wolves attack.
@team Together
- Form teams, set a boundary post to claim land and choose what others may do on it.
- Fight other players where the server allows; greet each other with gestures and write on signs.
@fish_trap Fishing and rivers
- Real fishing with a float and worms for bait, six kinds of fish; rivers flow to the sea and carry rafts and boats.
@star Skills and quality
- Nine skills grow as you work; a skilled hand makes sturdier tools and gathers more, and things have quality from 1 to 100.
- The game speaks ten languages.

### ru
Неделя, когда сложилось выживание: тепло, жажда и сон, дом с дверями и мебелью, огород, команды и своя земля.
@person Выживание
- Грейтесь одеждой из волокна и меха, пейте из озёр или бурдюка и спите на циновке или в кровати.
- Когда спят все игроки, ночь проходит быстро; после смерти вы встаёте у своей кровати или костра.
@build_square Стройка
- Режим стройки с чертежами стен, полов и комнат, скосами и ступенями: дом встаёт блок за блоком из сумки.
- Двери, окна, лестницы, люки, заборы с калитками, кирпичный камин и мебель: столы, табуреты, кровати, шкафы.
@farm_sow Огород и звери
- Вскапывайте грядки тяпкой, поливайте и растите пшеницу, репу, морковь, горох и лён по сезонам; сажайте жёлуди и шишки.
- Приручите зайца морковкой и стригите его пух на пряжу; звери перерисованы, а кабаны, медведи и волки нападают.
@team Вместе
- Собирайтесь в команды, ставьте межевой столб, чтобы занять землю, и решайте, что на ней можно другим.
- Сражайтесь с другими игроками, где позволяет сервер; приветствуйте друг друга жестами и пишите на табличках.
@fish_trap Рыбалка и реки
- Настоящая рыбалка с поплавком и червями для наживки, шесть видов рыбы; реки текут к морю и несут плоты и лодки.
@star Навыки и качество
- Девять навыков растут в работе; умелые руки делают прочнее и собирают больше, а у вещей есть качество от 1 до 100.
- Игра говорит на десяти языках.
