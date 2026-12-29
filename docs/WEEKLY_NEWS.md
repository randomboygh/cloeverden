# The week in brief

What a player finds new in Cloeverden each week, told shortly and without technical details: the tab
«Week in brief» of «What's new» in the game (`SettingsMenu._add_weeks`) and the news of the README.
`tools/build_info.py` reads this file into `build_info.json` (`weeks`, the newest `WEEKS`), so a week shows
in the next build of main; `python3 tools/doc_index.py` writes it into `README.md` and its translations in
`docs/readme/` (`tools/readme_news.py`): run it after every change here, CI's `lint` fails without it.

This page holds every language itself and has no `_RU` copy. A week, newest first:

- `## YYYY-MM-DD – YYYY-MM-DD`: its Monday and Sunday;
- the week's videos, if it has any, a line each: the poster, a link to the video. Only the README shows them.
  `tools/promo/week_media.py` puts a finished video with its poster into `docs/media/weeks/` and prints its
  line; the link leads to the game's site, which gets the video with main's next build, as GitHub only
  downloads a video kept in a repository;
- `### en`, `### ru`, `### de`…: its text in each of the game's ten languages (weeks before
  2026-12-21 have only English and Russian; the game shows the player's language, else English, and a README
  leaves out a week its language lacks). The first line is the headline; a line `@<icon> <title>` starts a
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

### es
La semana más grande hasta ahora: un personaje dibujado de nuevo, gallinas, ovejas y vacas en el corral, un buceo hasta el fondo del lago y un cielo lleno de sorpresas.
@paw Tu propio corral
- Domestica gallinas, ovejas y vacas salvajes y llévalas a casa: huevos cada mañana, lana para hilar y teñir, leche para mantequilla, queso y tortitas. En el corral nacen pollitos, corderos y terneros.
- Silba, y todos tus animales vendrán corriendo. Por la noche deja la puerta cerrada: puede pasarse un zorro o un lobo.
@person Un personaje nuevo
- Tu personaje está dibujado de nuevo de pies a cabeza, y el pelo, las barbas, los sombreros y la ropa se ajustan a su nuevo aspecto.
- Elige pelo, ojos, cejas, barba y marcas con imágenes sobre el propio personaje, o pulsa «Random» y mira quién sale.
@wind Un tiempo vivo
- El aguacero avanza sobre la tierra como un muro, así que da tiempo a correr bajo techo. Antes de la tormenta brillan relámpagos lejanos, el granizo se queda en el suelo y los tejados humean tras la lluvia de verano.
- Rocío y telarañas en las mañanas claras, un arcoíris junto a la cascada, remolinos de polvo en la estepa y ceniza junto al volcán.
- Los días de invierno son cortos, con largas sombras azules, y el viento arrastra hilos de nieve por el suelo.
@boat Bajo el agua
- Bucea en aguas profundas: rayos de luz, burbujas y tu propio aire, que conviene vigilar.
- En el fondo de los lagos y del mar hay mejillones, conchas, algas y, de vez en cuando, ámbar.
@map_place Tierras lejanas que merecen el viaje
- Volcanes con obsidiana y fuegos azules de noche, colmillos de mamut y esculturas de hielo en la tundra, cacao y caoba en la selva.
- Cuevas de gemas bajo las tierras lejanas: turquesa, esmeralda, amatista, topacio y, en la oscuridad más profunda, rubí. Las joyas hechas con estas piedras brillan suavemente.
@star Fenómenos raros
- Una vez al año la estepa florece, los salmones remontan los ríos, y en primavera y otoño pasan gansos, grullas y cisnes.
- En una noche clara cae un meteorito sobre la taiga: encuentra el cráter y haz un cuchillo o un cuenco cantor de hierro celeste.
- Una vez cada tres años la luna tapa el sol: oscurece en pleno día, los pájaros callan y los lobos despiertan.
@cards Cartas coleccionables
- Un álbum de 134 cartas de lugares, animales, platos y hazañas: reúne las partes, combina las cartas y cuelga las mejores en la pared.
- Los peces trofeo, los insectos y los hallazgos raros también son cartas: cuanto mayor es el hallazgo, más rica es su carta.
@build_roof Construcción
- 50 planos listos, desde una cabaña hasta un puente; copia una casa entera o traza un tejado de un solo gesto.
- Las casas se levantan en las laderas sobre sus propios apoyos, y las paredes y los muebles envejecen con encanto.
- Una habitación cerrada guarda el calor de su fuego, y una puerta abierta lo deja escapar.
@farm_sow Huerto y cocina
- Patatas, repollo, cebollas, remolachas, peras y ciruelas, y con ellas borsch, patatas asadas y mermelada.
- El horno y la hoguera cocinan solos: pon las cosas, vete y vuelve cuando estén listas.
@work_lock El trabajo se hace solo
- Fija el botón de acción y tu personaje tala, pica piedra, recolecta, siega y pesca por su cuenta, y lleva lo obtenido a un cofre.
- Toca un árbol lejano, un cofre o un punto del mapa, y caminará hasta allí.
@duel Caza y combates
- Los arcos, las hondas y las lanzas se tensan: cuanto más aguantas, más certero es el tiro. Los cazadores ven los rastros de los animales.
- Las flechas de fuego iluminan la oscuridad y encienden hogueras. Los golpes sacan chispas, y un hacha o un pico también sirven para pelear.
- Reta a un amigo a un duelo de mutuo acuerdo: sin muerte y sin perder nada.
@team Juntos
- Lanza bolas de nieve a tus amigos y llévalos a la espalda.
- Comercia cara a cara, envía tu propia botella por el mar y comparte con tu equipo el mapa explorado.
- Regala un mundo entero a un amigo en un solo archivo, o cierra el juego en el ordenador y deja su servidor en marcha. Tu personaje pasa a otro dispositivo con un código.
@music Música y aspecto
- Cuatro instrumentos nuevos: una flauta travesera, una kalimba, una lira y campanillas. Los demás, y toda la música del juego, suenan más parecidos a los reales.
- Mira el mundo como en la pantalla de una consola de bolsillo, como un dibujo a tinta, en tonos lila o como una ciudad de juguete: «Ajustes → Gráficos».
@book Más fácil empezar
- Los principiantes están más seguros: un círculo pacífico alrededor del inicio y un minuto de protección después de morir.
- Empieza un mundo nuevo en cualquier tierra que ya hayas visto; «The first day» te guía paso a paso, y los consejos discretos llegan cuando los necesitas.
- El camino de vuelta a tus cosas perdidas está marcado, y tú eliges qué se lleva la muerte.

### pt
A maior semana até agora: um personagem redesenhado, galinhas, ovelhas e vacas no quintal, um mergulho até o fundo do lago e um céu cheio de surpresas.
@paw Seu próprio quintal
- Domestique galinhas, ovelhas e vacas selvagens e leve-as para casa: ovos toda manhã, lã para fiar e tingir, leite para manteiga, queijo e panquecas. Pintinhos, cordeiros e bezerros nascem no quintal.
- Assobie, e todos os seus animais vêm correndo. À noite, deixe o portão fechado: uma raposa ou um lobo pode aparecer.
@person Um novo personagem
- Seu personagem foi redesenhado da cabeça aos pés, e cabelos, barbas, chapéus e roupas foram ajustados ao novo visual.
- Escolha cabelo, olhos, sobrancelhas, barba e marcas por imagens no próprio personagem, ou toque em “Random” e veja quem aparece.
@wind Clima vivo
- O temporal avança sobre a terra como uma parede, então dá tempo de correr para um teto. Relâmpagos distantes brilham antes da tempestade, o granizo fica no chão e os telhados fumegam depois da chuva de verão.
- Orvalho e teias de aranha nas manhãs claras, um arco-íris na cachoeira, redemoinhos de poeira na estepe e cinzas perto do vulcão.
- Os dias de inverno são curtos, com longas sombras azuis, e o vento leva fios de neve pelo chão.
@boat Debaixo d'água
- Mergulhe em águas profundas: raios de luz, bolhas e o seu próprio fôlego para vigiar.
- No fundo dos lagos e do mar há mexilhões, conchas, algas e, de vez em quando, âmbar.
@map_place Terras distantes que valem a viagem
- Vulcões com obsidiana e fogos azuis à noite, presas de mamute e esculturas de gelo na tundra, cacau e mogno na selva.
- Cavernas de gemas sob as terras distantes: turquesa, esmeralda, ametista, topázio e, na escuridão mais profunda, rubi. As joias feitas com essas pedras brilham suavemente.
@star Fenômenos raros
- Uma vez por ano a estepe floresce, os salmões sobem os rios, e gansos, grous e cisnes passam na primavera e no outono.
- Em uma noite clara, um meteorito cai sobre a taiga: encontre a cratera e faça uma faca ou uma tigela cantante de ferro celeste.
- Uma vez a cada três anos a lua cobre o sol: escurece no meio do dia, os pássaros se calam e os lobos acordam.
@cards Cartas colecionáveis
- Um álbum com 134 cartas de lugares, animais, pratos e feitos: junte as partes, combine as cartas e pendure as melhores na parede.
- Peixes-troféu, insetos e achados raros também são cartas: quanto maior o achado, mais rica a carta.
@build_roof Construção
- 50 plantas prontas, de uma cabana a uma ponte; copie uma casa inteira ou desenhe um telhado com um só gesto.
- As casas ficam nas encostas sobre seus próprios apoios, e paredes e móveis envelhecem com graça.
- Um cômodo fechado guarda o calor do fogo, e uma porta aberta o deixa sair.
@farm_sow Horta e cozinha
- Batatas, repolho, cebolas, beterrabas, peras e ameixas, e com eles borsch, batatas assadas e geleia.
- A fornalha e a fogueira cozinham sozinhas: coloque as coisas, saia e volte quando estiverem prontas.
@work_lock O trabalho se faz sozinho
- Trave o botão de ação, e seu personagem corta árvores, minera, coleta, ceifa e pesca por conta própria e leva tudo para um baú.
- Toque em uma árvore distante, em um baú ou em um ponto do mapa, e ele caminha até lá.
@duel Caça e lutas
- Arcos, fundas e lanças são retesados: quanto mais você segura, mais certeiro é o tiro. Caçadores veem os rastros dos animais.
- Flechas de fogo iluminam a escuridão e acendem fogueiras. Os golpes soltam faíscas, e um machado ou uma picareta também servem na luta.
- Desafie um amigo para um duelo por consentimento: sem morte e sem perder nada.
@team Juntos
- Jogue bolas de neve nos amigos e carregue-os nas costas.
- Troque itens cara a cara, mande sua própria garrafa pelo mar e compartilhe o mapa explorado com a equipe.
- Dê um mundo inteiro a um amigo em um só arquivo, ou feche o jogo no computador e deixe o servidor dele rodando. Seu personagem muda para outro aparelho com um código.
@music Música e visual
- Quatro novos instrumentos: uma flauta transversal, uma kalimba, uma lira e sinos. Os outros, e toda a música do jogo, soam mais próximos dos reais.
- Veja o mundo como na tela de um videogame de bolso, como um desenho a nanquim, em tons lilás ou como uma cidade de brinquedo: “Configurações → Gráficos”.
@book Mais fácil começar
- Os novatos estão mais seguros: um círculo pacífico em volta do início e um minuto de proteção depois da morte.
- Comece um novo mundo em qualquer terra que você já tenha visto; “The first day” guia você passo a passo, e dicas discretas chegam quando são necessárias.
- O caminho de volta às suas coisas perdidas fica marcado, e você escolhe o que a morte leva.

### fr
La plus grosse semaine à ce jour : un personnage entièrement redessiné, des poules, des moutons et des vaches dans la cour, une plongée au fond du lac et un ciel plein de surprises.
@paw Votre propre basse-cour
- Apprivoisez poules, moutons et vaches sauvages et ramenez-les à la maison : des œufs chaque matin, de la laine à filer et à teindre, du lait pour le beurre, le fromage et les crêpes. Poussins, agneaux et veaux naissent dans la cour.
- Sifflez, et tous vos animaux accourent. La nuit, gardez le portail fermé : un renard ou un loup pourrait passer.
@person Un nouveau personnage
- Votre personnage est redessiné de la tête aux pieds, et les cheveux, les barbes, les chapeaux et les vêtements sont ajustés à sa nouvelle allure.
- Choisissez cheveux, yeux, sourcils, barbe et marques par des images sur le personnage lui-même, ou appuyez sur « Random » et voyez qui apparaît.
@wind Une météo vivante
- L'averse avance sur le pays comme un mur : on a le temps de courir s'abriter. Des éclairs de chaleur précèdent l'orage, la grêle reste au sol et les toits fument après une pluie d'été.
- Rosée et toiles d'araignée par les matins clairs, un arc-en-ciel près de la cascade, des tourbillons de poussière dans la steppe et de la cendre près du volcan.
- Les jours d'hiver sont courts, avec de longues ombres bleues, et le vent pousse des filets de neige au ras du sol.
@boat Sous l'eau
- Plongez en eau profonde : des rais de lumière, des bulles et votre souffle à surveiller.
- Moules, coquillages, algues et parfois de l'ambre reposent au fond des lacs et de la mer.
@map_place Des terres lointaines qui valent le voyage
- Des volcans avec de l'obsidienne et des feux bleus la nuit, des défenses de mammouth et des sculptures de glace dans la toundra, du cacao et de l'acajou dans la jungle.
- Des grottes de gemmes sous les terres lointaines : turquoise, émeraude, améthyste, topaze et, dans l'obscurité la plus profonde, rubis. Les bijoux faits de ces pierres luisent doucement.
@star Des phénomènes rares
- Une fois par an, la steppe se couvre de fleurs, les saumons remontent les rivières, et oies, grues et cygnes passent au printemps et en automne.
- Par une nuit claire, une météorite tombe sur la taïga : trouvez le cratère et faites un couteau ou un bol chantant en fer céleste.
- Une fois tous les trois ans, la lune couvre le soleil : il fait sombre en plein jour, les oiseaux se taisent et les loups se réveillent.
@cards Cartes à collectionner
- Un album de 134 cartes de lieux, de bêtes, de plats et d'exploits : rassemblez les parties, fusionnez les cartes et accrochez les plus belles au mur.
- Poissons trophées, insectes et trouvailles rares sont aussi des cartes : plus la prise est grande, plus sa carte est riche.
@build_roof Construction
- 50 plans prêts à l'emploi, de la cabane au pont ; copiez une maison entière ou tracez un toit d'un seul geste.
- Les maisons tiennent sur les pentes grâce à leurs propres appuis, et les murs et les meubles vieillissent joliment.
- Une pièce fermée garde la chaleur de son feu, et une porte ouverte la laisse s'échapper.
@farm_sow Potager et cuisine
- Pommes de terre, choux, oignons, betteraves, poires et prunes, pour en faire du bortsch, des pommes de terre au four et de la confiture.
- Le fourneau et le feu de camp cuisent tout seuls : déposez les choses, partez et revenez quand c'est prêt.
@work_lock Le travail se fait tout seul
- Verrouillez le bouton d'action, et votre personnage abat des arbres, extrait du minerai, cueille, fauche et pêche de lui-même, puis porte le butin dans un coffre.
- Touchez un arbre lointain, un coffre ou un point de la carte, et il s'y rend à pied.
@duel Chasse et combats
- Arcs, frondes et lances se bandent : plus vous tenez, plus le tir est précis. Les chasseurs voient les pistes des bêtes.
- Les flèches enflammées éclairent la nuit et allument les feux de camp. Les coups font jaillir des étincelles, et une hache ou une pioche sert aussi au combat.
- Défiez un ami en duel consenti : pas de mort, rien de perdu.
@team Ensemble
- Lancez des boules de neige à vos amis et portez-les sur votre dos.
- Échangez face à face, envoyez votre propre bouteille à travers la mer et partagez la carte explorée avec votre équipe.
- Donnez un monde entier à un ami en un seul fichier, ou fermez le jeu sur votre ordinateur et laissez son serveur tourner. Votre personnage passe sur un autre appareil avec un code.
@music Musique et apparence
- Quatre nouveaux instruments : une flûte, une kalimba, une lyre et des clochettes. Les autres, comme toute la musique du jeu, sonnent plus proches des vrais.
- Voyez le monde comme sur l'écran d'une console de poche, comme un dessin à l'encre, dans des tons lilas ou comme une ville miniature : « Réglages → Graphismes ».
@book Des débuts plus faciles
- Les nouveaux venus sont plus à l'abri : un cercle paisible autour du départ et une minute de protection après une mort.
- Commencez un nouveau monde dans n'importe quelle contrée déjà vue ; « The first day » vous guide pas à pas, et des conseils discrets arrivent quand il en faut.
- Le chemin vers vos affaires perdues est indiqué, et vous choisissez ce que la mort emporte.

### de
Die bisher größte Woche: eine neu gezeichnete Figur, Hühner, Schafe und Kühe auf dem Hof, ein Tauchgang bis zum Grund des Sees und ein Himmel voller Überraschungen.
@paw Ein eigener Hof
- Zähme wilde Hühner, Schafe und Kühe und führe sie nach Hause: jeden Morgen Eier, Wolle zum Spinnen und Färben, Milch für Butter, Käse und Pfannkuchen. Küken, Lämmer und Kälber kommen auf dem Hof zur Welt.
- Pfeife, und alle deine Tiere kommen gelaufen. Halte nachts das Tor geschlossen: Ein Fuchs oder ein Wolf könnte vorbeischauen.
@person Eine neue Figur
- Deine Figur ist von Kopf bis Fuß neu gezeichnet, und Haare, Bärte, Hüte und Kleidung sind an das neue Aussehen angepasst.
- Wähle Haare, Augen, Brauen, Bart und Merkmale über Bilder direkt an der Figur, oder drücke „Random“ und schau, wer dabei herauskommt.
@wind Lebendiges Wetter
- Ein Wolkenbruch zieht wie eine Wand über das Land, sodass du rechtzeitig unter ein Dach laufen kannst. Vor dem Gewitter flackert Wetterleuchten, Hagel bleibt am Boden liegen, und nach einem Sommerregen dampfen die Dächer.
- Tau und Spinnweben an klaren Morgen, ein Regenbogen am Wasserfall, Staubteufel in der Steppe und Asche am Vulkan.
- Die Wintertage sind kurz, mit langen blauen Schatten, und der Wind treibt feine Schneefahnen über den Boden.
@boat Unter Wasser
- Tauche in tiefem Wasser: Lichtstrahlen, Blasen und dein eigener Atem, auf den du achten musst.
- Am Grund der Seen und des Meeres liegen Muscheln, Schneckenhäuser, Seetang und ab und zu Bernstein.
@map_place Ferne Länder, die die Reise lohnen
- Vulkane mit Obsidian und blauen Feuern bei Nacht, Mammutstoßzähne und Eisskulpturen in der Tundra, Kakao und Mahagoni im Dschungel.
- Edelsteinhöhlen unter den fernen Ländern: Türkis, Smaragd, Amethyst, Topas und, in der tiefsten Dunkelheit, Rubin. Schmuck aus diesen Steinen leuchtet sanft.
@star Seltene Erscheinungen
- Einmal im Jahr erblüht die Steppe, Lachse ziehen die Flüsse hinauf, und im Frühling und Herbst fliegen Gänse, Kraniche und Schwäne vorüber.
- In einer klaren Nacht fällt ein Meteorit über der Taiga: Finde den Krater und mache aus dem Himmelseisen ein Messer oder eine Klangschale.
- Alle drei Jahre verdeckt der Mond die Sonne: Mitten am Tag wird es dunkel, die Vögel verstummen und die Wölfe erwachen.
@cards Sammelkarten
- Ein Album mit 134 Karten von Orten, Tieren, Gerichten und Taten: Sammle die Teile, verschmelze die Karten und hänge die schönsten an die Wand.
- Trophäenfische, Insekten und seltene Funde sind ebenfalls Karten: je größer der Fund, desto prächtiger seine Karte.
@build_roof Bauen
- 50 fertige Baupläne, von der Hütte bis zur Brücke; kopiere ein ganzes Haus oder ziehe ein Dach mit einem Wisch.
- Häuser stehen an Hängen auf eigenen Stützen, und Wände und Möbel altern in Würde.
- Ein geschlossener Raum hält die Wärme seines Feuers, eine offene Tür lässt sie hinaus.
@farm_sow Garten und Küche
- Kartoffeln, Kohl, Zwiebeln, Rote Bete, Birnen und Pflaumen, und daraus Borschtsch, Ofenkartoffeln und Marmelade.
- Ofen und Lagerfeuer kochen von allein: Lege die Dinge hinein, geh weg und komm zurück, wenn sie fertig sind.
@work_lock Arbeit wie von selbst
- Stelle die Aktionstaste fest, und deine Figur fällt Bäume, baut Erz ab, sammelt, mäht und angelt von allein und trägt die Ausbeute in eine Truhe.
- Tippe auf einen fernen Baum, eine Truhe oder einen Ort auf der Karte, und sie läuft dorthin.
@duel Jagd und Kämpfe
- Bögen, Schleudern und Speere werden gespannt: Je länger du hältst, desto genauer der Schuss. Jäger sehen die Fährten der Tiere.
- Brandpfeile erhellen die Dunkelheit und entzünden Lagerfeuer. Hiebe schlagen Funken, und auch Axt oder Spitzhacke taugen im Kampf.
- Fordere einen Freund zu einem Duell in gegenseitigem Einvernehmen heraus: kein Tod, kein Verlust.
@team Gemeinsam
- Wirf Schneebälle auf Freunde und trage sie auf dem Rücken.
- Tausche von Angesicht zu Angesicht, schicke deine eigene Flaschenpost übers Meer und teile die erkundete Karte mit deinem Team.
- Schenke einem Freund eine ganze Welt als eine Datei, oder schließe das Spiel am Computer und lass seinen Server weiterlaufen. Deine Figur zieht mit einem Code auf ein anderes Gerät um.
@music Musik und Aussehen
- Vier neue Instrumente: eine Querflöte, eine Kalimba, eine Leier und Glöckchen. Die anderen und die ganze Musik des Spiels klingen echter.
- Sieh die Welt wie auf dem Bildschirm eines Taschenspiels, als Tuschezeichnung, in Fliedertönen oder als Spielzeugstadt: „Einstellungen → Grafik“.
@book Leichterer Einstieg
- Neulinge sind sicherer: ein friedlicher Kreis um den Startpunkt und eine Minute Schutz nach einem Tod.
- Beginne eine neue Welt in jedem Land, das du schon gesehen hast; „The first day“ führt dich Schritt für Schritt, und leise Hinweise kommen, wenn du sie brauchst.
- Der Weg zu deinen verlorenen Sachen ist markiert, und du bestimmst, was ein Tod dir nimmt.

### it
La settimana più ricca finora: un personaggio ridisegnato, galline, pecore e mucche nel cortile, un'immersione fino al fondo del lago e un cielo pieno di sorprese.
@paw Un cortile tutto tuo
- Addomestica galline, pecore e mucche selvatiche e portale a casa: uova ogni mattina, lana da filare e tingere, latte per burro, formaggio e frittelle. Pulcini, agnelli e vitelli nascono nel cortile.
- Fischia, e tutti i tuoi animali accorrono. Di notte tieni chiuso il cancello: potrebbe passare una volpe o un lupo.
@person Un nuovo personaggio
- Il tuo personaggio è ridisegnato da capo a piedi, e capelli, barbe, cappelli e vestiti sono adattati al nuovo aspetto.
- Scegli capelli, occhi, sopracciglia, barba e segni con le immagini sul personaggio stesso, oppure premi «Random» e guarda chi viene fuori.
@wind Un tempo vivo
- L'acquazzone avanza sulla terra come un muro, così fai in tempo a correre al coperto. Prima del temporale balenano i lampi di calore, la grandine resta a terra e i tetti fumano dopo una pioggia estiva.
- Rugiada e ragnatele nelle mattine limpide, un arcobaleno alla cascata, mulinelli di polvere nella steppa e cenere vicino al vulcano.
- Le giornate invernali sono corte, con lunghe ombre blu, e il vento spinge rivoli di neve lungo il suolo.
@boat Sott'acqua
- Immergiti nell'acqua profonda: raggi di luce, bolle e il tuo fiato da tenere d'occhio.
- Sul fondo dei laghi e del mare ci sono cozze, conchiglie, alghe e, ogni tanto, ambra.
@map_place Terre lontane che valgono il viaggio
- Vulcani con ossidiana e fuochi blu di notte, zanne di mammut e sculture di ghiaccio nella tundra, cacao e mogano nella giungla.
- Grotte di gemme sotto le terre lontane: turchese, smeraldo, ametista, topazio e, nel buio più profondo, rubino. I gioielli fatti con queste pietre brillano dolcemente.
@star Fenomeni rari
- Una volta all'anno la steppa fiorisce, i salmoni risalgono i fiumi, e in primavera e in autunno passano oche, gru e cigni.
- In una notte limpida un meteorite cade sulla taiga: trova il cratere e fai un coltello o una campana tibetana di ferro celeste.
- Una volta ogni tre anni la luna copre il sole: si fa buio in pieno giorno, gli uccelli tacciono e i lupi si svegliano.
@cards Carte da collezione
- Un album di 134 carte di luoghi, animali, piatti e imprese: raccogli le parti, unisci le carte e appendi le più belle alla parete.
- Anche i pesci da trofeo, gli insetti e i ritrovamenti rari sono carte: più grande è il ritrovamento, più ricca è la sua carta.
@build_roof Costruzione
- 50 progetti pronti, dalla capanna al ponte; copia una casa intera o disegna un tetto con un solo gesto.
- Le case stanno sui pendii su sostegni propri, e pareti e mobili invecchiano con grazia.
- Una stanza chiusa trattiene il calore del suo fuoco, e una porta aperta lo lascia uscire.
@farm_sow Orto e cucina
- Patate, cavoli, cipolle, barbabietole, pere e prugne, e con loro borscht, patate al forno e marmellata.
- La fornace e il falò cuociono da soli: metti dentro le cose, vai via e torna quando sono pronte.
@work_lock Il lavoro si fa da solo
- Blocca il pulsante azione, e il tuo personaggio abbatte alberi, estrae minerali, raccoglie, falcia e pesca da solo e porta tutto in una cassa.
- Tocca un albero lontano, una cassa o un punto della mappa, e ci va a piedi.
@duel Caccia e combattimenti
- Archi, fionde e lance si tendono: più a lungo tieni, più preciso è il tiro. I cacciatori vedono le tracce degli animali.
- Le frecce infuocate illuminano il buio e accendono i falò. I colpi fanno scintille, e anche un'ascia o un piccone servono in combattimento.
- Sfida un amico a un duello consensuale: niente morte, niente perdite.
@team Insieme
- Tira palle di neve agli amici e portali sulla schiena.
- Scambia faccia a faccia, manda una tua bottiglia attraverso il mare e condividi con la squadra la mappa esplorata.
- Regala un mondo intero a un amico in un solo file, o chiudi il gioco sul computer e lascia acceso il suo server. Il tuo personaggio passa a un altro dispositivo con un codice.
@music Musica e aspetto
- Quattro nuovi strumenti: un flauto, una kalimba, una lira e delle campanelle. Gli altri, e tutta la musica del gioco, suonano più vicini a quelli veri.
- Guarda il mondo come sullo schermo di una console tascabile, come un disegno a china, in toni lilla o come una città giocattolo: «Impostazioni → Grafica».
@book Più facile cominciare
- I nuovi arrivati sono più al sicuro: un cerchio pacifico attorno alla partenza e un minuto di protezione dopo una morte.
- Comincia un nuovo mondo in qualsiasi terra tu abbia già visto; «The first day» ti guida passo passo, e suggerimenti discreti arrivano quando servono.
- La via del ritorno alle tue cose perdute è segnata, e sei tu a scegliere che cosa si prende la morte.

### pl
Największy tydzień do tej pory: postać narysowana od nowa, kury, owce i krowy na podwórzu, nurkowanie na dno jeziora i niebo pełne niespodzianek.
@paw Własne podwórze
- Oswajaj dzikie kury, owce i krowy i prowadź je do domu: co rano jajka, wełna do przędzenia i farbowania, mleko na masło, ser i naleśniki. Na podwórzu rodzą się pisklęta, jagnięta i cielęta.
- Zagwiżdż, a wszystkie twoje zwierzęta przybiegną. Na noc zamykaj furtkę: może zajrzeć lis albo wilk.
@person Nowa postać
- Twoja postać jest narysowana od nowa od stóp do głów, a włosy, brody, czapki i ubrania dopasowano do nowego wyglądu.
- Wybieraj włosy, oczy, brwi, brodę i znamiona z obrazków na samej postaci albo naciśnij „Random” i zobacz, kto z tego wyjdzie.
@wind Żywa pogoda
- Ulewa idzie przez krainę jak ściana, więc zdążysz schronić się pod dachem. Przed burzą migoczą dalekie błyskawice, grad leży na ziemi, a po letnim deszczu dachy parują.
- Rosa i pajęczyny w pogodne poranki, tęcza przy wodospadzie, wiry pyłu na stepie i popiół przy wulkanie.
- Zimowe dni są krótkie, z długimi niebieskimi cieniami, a wiatr pędzi po ziemi strużki śniegu.
@boat Pod wodą
- Nurkuj w głębokiej wodzie: smugi światła, bąbelki i własny oddech, którego trzeba pilnować.
- Na dnie jezior i morza leżą małże, muszle, wodorosty, a czasem i bursztyn.
@map_place Dalekie krainy warte podróży
- Wulkany z obsydianem i niebieskimi ogniami nocą, ciosy mamutów i lodowe rzeźby w tundrze, kakao i mahoń w dżungli.
- Jaskinie klejnotów pod dalekimi krainami: turkus, szmaragd, ametyst, topaz, a w najgłębszej ciemności rubin. Biżuteria z tych kamieni łagodnie świeci.
@star Rzadkie zjawiska
- Raz w roku step zakwita, łososie płyną w górę rzek, a wiosną i jesienią przelatują gęsi, żurawie i łabędzie.
- W pogodną noc nad tajgą spada meteoryt: znajdź krater i zrób nóż albo misę dźwiękową z niebiańskiego żelaza.
- Raz na trzy lata księżyc zasłania słońce: w środku dnia robi się ciemno, ptaki milkną, a wilki się budzą.
@cards Karty kolekcjonerskie
- Album 134 kart miejsc, zwierząt, potraw i czynów: zbieraj części, łącz karty i wieszaj najpiękniejsze na ścianie.
- Rekordowe ryby, owady i rzadkie znaleziska też są kartami: im większe znalezisko, tym bogatsza jego karta.
@build_roof Budowanie
- 50 gotowych planów, od chaty po most; skopiuj cały dom albo narysuj dach jednym pociągnięciem.
- Domy stoją na zboczach na własnych podporach, a ściany i meble pięknie się starzeją.
- Zamknięty pokój trzyma ciepło ognia, a otwarte drzwi je wypuszczają.
@farm_sow Ogród i kuchnia
- Ziemniaki, kapusta, cebula, buraki, gruszki i śliwki, a z nich barszcz, pieczone ziemniaki i dżem.
- Piec i ognisko gotują same: włóż rzeczy, odejdź i wróć, gdy będą gotowe.
@work_lock Praca robi się sama
- Zablokuj przycisk akcji, a twoja postać sama rąbie drzewa, wydobywa rudę, zbiera, kosi i łowi ryby, a zdobycz zanosi do skrzyni.
- Dotknij dalekiego drzewa, skrzyni albo miejsca na mapie, a postać tam dojdzie.
@duel Polowanie i walka
- Łuki, proce i włócznie się napina: im dłużej trzymasz, tym celniejszy strzał. Myśliwi widzą tropy zwierząt.
- Ogniste strzały rozświetlają mrok i rozpalają ogniska. Ciosy krzeszą iskry, a w walce przyda się też siekiera albo kilof.
- Wyzwij przyjaciela na pojedynek za obopólną zgodą: bez śmierci i bez strat.
@team Razem
- Rzucaj w przyjaciół śnieżkami i noś ich na plecach.
- Handluj twarzą w twarz, wyślij przez morze własną butelkę z listem i dziel się z drużyną odkrytą mapą.
- Podaruj przyjacielowi cały świat w jednym pliku albo zamknij grę na komputerze i zostaw jej serwer włączony. Twoja postać przenosi się na inne urządzenie za pomocą kodu.
@music Muzyka i wygląd
- Cztery nowe instrumenty: flet, kalimba, lira i dzwonki. Pozostałe, tak jak cała muzyka w grze, brzmią bliżej prawdziwych.
- Zobacz świat jak na ekranie kieszonkowej konsoli, jak rysunek tuszem, w odcieniach liliowych albo jak miasteczko z zabawek: „Ustawienia → Grafika”.
@book Łatwiejszy początek
- Nowi gracze są bezpieczniejsi: spokojny krąg wokół startu i minuta ochrony po śmierci.
- Zacznij nowy świat w dowolnej krainie, którą już znasz; „The first day” prowadzi krok po kroku, a ciche podpowiedzi przychodzą, gdy są potrzebne.
- Droga do utraconych rzeczy jest oznaczona, a ty wybierasz, co zabiera śmierć.

### tr
Şimdiye kadarki en büyük hafta: yeniden çizilmiş bir karakter, avluda tavuklar, koyunlar ve inekler, gölün dibine bir dalış ve sürprizlerle dolu bir gökyüzü.
@paw Kendi avlun
- Yabani tavukları, koyunları ve inekleri evcilleştirip eve götür: her sabah yumurta, eğirip boyamak için yün, tereyağı, peynir ve krep için süt. Civcivler, kuzular ve buzağılar avluda doğar.
- Islık çal, bütün hayvanların koşarak gelsin. Geceleri kapıyı kapalı tut: bir tilki ya da kurt uğrayabilir.
@person Yeni bir karakter
- Karakterin baştan ayağa yeniden çizildi; saçlar, sakallar, şapkalar ve giysiler yeni görünüme uyduruldu.
- Saçı, gözleri, kaşları, sakalı ve izleri karakterin üzerindeki resimlerden seç ya da “Random” düğmesine bas ve kimin çıktığını gör.
@wind Yaşayan hava
- Sağanak, toprağın üzerinden bir duvar gibi gelir; bir çatının altına koşacak vaktin olur. Fırtınadan önce uzak şimşekler çakar, dolu yerde kalır, yaz yağmurundan sonra çatılardan buhar tüter.
- Açık sabahlarda çiy ve örümcek ağları, şelalede bir gökkuşağı, bozkırda toz hortumları, yanardağın yanında kül.
- Kış günleri kısadır, gölgeler uzun ve mavidir; rüzgâr yerde ince kar akıntıları sürükler.
@boat Suyun altında
- Derin suya dal: ışık huzmeleri, kabarcıklar ve gözlemen gereken kendi nefesin.
- Göllerin ve denizin dibinde midyeler, deniz kabukları, yosunlar ve ara sıra kehribar bulunur.
@map_place Yolculuğa değer uzak diyarlar
- Obsidyenli ve geceleri mavi ateşli yanardağlar, tundrada mamut dişleri ve buz heykeller, ormanda kakao ve maun.
- Uzak diyarların altında değerli taş mağaraları: turkuaz, zümrüt, ametist, topaz ve en derin karanlıkta yakut. Bu taşlardan yapılan takılar hafifçe parlar.
@star Nadir görüntüler
- Yılda bir kez bozkır çiçeğe durur, somonlar nehirlerden yukarı çıkar, ilkbaharda ve sonbaharda kazlar, turnalar ve kuğular geçer.
- Açık bir gecede taygaya bir göktaşı düşer: krateri bul, gök demirinden bir bıçak ya da ses çanağı yap.
- Üç yılda bir ay güneşi örter: gün ortasında hava kararır, kuşlar susar, kurtlar uyanır.
@cards Koleksiyon kartları
- Yerlerin, hayvanların, yemeklerin ve işlerin 134 kartlık albümü: parçaları topla, kartları birleştir ve en güzellerini duvara as.
- Ödüllük balıklar, böcekler ve nadir buluntular da karttır: buluntu ne kadar büyükse kartı o kadar zengindir.
@build_roof İnşa
- Kulübeden köprüye 50 hazır plan; koca bir evi kopyala ya da tek hareketle bir çatı çiz.
- Evler yamaçlarda kendi destekleri üzerinde durur, duvarlar ve mobilyalar zarifçe eskir.
- Kapalı bir oda ateşinin sıcaklığını tutar, açık bir kapı onu dışarı bırakır.
@farm_sow Bahçe ve mutfak
- Patates, lahana, soğan, pancar, armut ve erik; bunlardan borş, fırında patates ve reçel.
- Ocak ve kamp ateşi kendi kendine pişirir: malzemeleri koy, uzaklaş ve hazır olunca dön.
@work_lock Kendi kendine yürüyen işler
- Eylem düğmesini kilitle; karakterin kendi başına ağaç keser, maden çıkarır, toplar, biçer, balık tutar ve topladıklarını bir sandığa taşır.
- Uzaktaki bir ağaca, bir sandığa ya da haritada bir yere dokun, oraya yürüsün.
@duel Av ve dövüş
- Yaylar, sapanlar ve mızraklar gerilir: ne kadar uzun tutarsan atış o kadar isabetli olur. Avcılar hayvan izlerini görür.
- Ateşli oklar karanlığı aydınlatır ve kamp ateşlerini yakar. Darbeler kıvılcım saçar, dövüşte balta ya da kazma da iş görür.
- Bir arkadaşını karşılıklı rızayla düelloya davet et: ölüm yok, kayıp yok.
@team Birlikte
- Arkadaşlarına kartopu at ve onları sırtında taşı.
- Yüz yüze takas yap, denize kendi şişeni bırak ve keşfedilen haritayı takımınla paylaş.
- Bir arkadaşına koca bir dünyayı tek dosyada ver ya da bilgisayarında oyunu kapatıp sunucusunu çalışır bırak. Karakterin bir kodla başka bir cihaza taşınır.
@music Müzik ve görünüm
- Dört yeni çalgı: flüt, kalimba, lir ve çanlar. Diğerleri ve oyunun bütün müziği gerçeğine daha yakın duyuluyor.
- Dünyayı bir cep oyun konsolunun ekranındaki gibi, mürekkep çizimi gibi, leylak tonlarında ya da oyuncak bir kasaba gibi gör: “Ayarlar → Grafik”.
@book Başlamak daha kolay
- Yeni gelenler daha güvende: başlangıcın çevresinde barışçıl bir halka ve ölümden sonra bir dakikalık koruma.
- Daha önce gördüğün herhangi bir diyarda yeni bir dünyaya başla; “The first day” seni adım adım yönlendirir, sessiz ipuçları gerektiğinde gelir.
- Kaybettiğin eşyalara dönüş yolu işaretlidir ve ölümün neyi alacağını sen seçersin.

### uk
Найбільший тиждень досі: заново намальований персонаж, кури, вівці й корови на подвір'ї, пірнання на дно озера й небо, повне сюрпризів.
@paw Власне подвір'я
- Приручайте диких курей, овець і корів та ведіть їх додому: щоранку яйця, вовна для прядіння й фарбування, молоко для масла, сиру й млинців. На подвір'ї народжуються курчата, ягнята й телята.
- Свисніть, і всі ваші тварини збіжаться. На ніч зачиняйте хвіртку: може навідатися лисиця або вовк.
@person Новий персонаж
- Ваш персонаж намальований заново з голови до ніг, а зачіски, бороди, шапки й одяг припасовані до нового вигляду.
- Обирайте волосся, очі, брови, бороду й позначки за картинками на самому персонажі або натисніть «Random» і подивіться, хто вийде.
@wind Жива погода
- Злива йде землею як стіна, тож можна встигнути під дах. Перед грозою грають зірниці, град лежить на землі, а після літнього дощу дахи парують.
- Роса й павутиння ясними ранками, веселка біля водоспаду, пилові вихори в степу й попіл біля вулкана.
- Зимові дні короткі, з довгими синіми тінями, а вітер жене землею струмочки снігу.
@boat Під водою
- Пірнайте на глибині: промені світла, бульбашки й власний подих, за яким треба стежити.
- На дні озер і моря лежать мідії, мушлі, водорості, а часом і бурштин.
@map_place Далекі землі, варті мандрівки
- Вулкани з обсидіаном і синіми вогнями вночі, бивні мамонтів і крижані скульптури в тундрі, какао й червоне дерево в джунглях.
- Печери самоцвітів під далекими землями: бірюза, смарагд, аметист, топаз і, в найглибшій темряві, рубін. Прикраси з цих каменів м'яко світяться.
@star Рідкісні явища
- Раз на рік розквітає степ, лосось іде вгору річками, а навесні й восени пролітають гуси, журавлі й лебеді.
- Ясної ночі над тайгою падає метеорит: знайдіть кратер і зробіть ніж або співочу чашу з небесного заліза.
- Раз на три роки місяць закриває сонце: серед дня темніє, птахи замовкають, а вовки прокидаються.
@cards Колекційні картки
- Альбом зі 134 карток місць, звірів, страв і вчинків: збирайте частини, поєднуйте картки й вішайте найкращі на стіну.
- Трофейна риба, комахи й рідкісні знахідки — теж картки: що більша знахідка, то багатша її картка.
@build_roof Будівництво
- 50 готових креслень, від хатини до моста; скопіюйте цілий будинок або проведіть дах одним рухом.
- Будинки стоять на схилах на власних опорах, а стіни й меблі гарно старіють.
- Зачинена кімната тримає тепло вогню, а відчинені двері його випускають.
@farm_sow Город і кухня
- Картопля, капуста, цибуля, буряк, груші й сливи, а з них борщ, печена картопля й варення.
- Піч і багаття готують самі: покладіть речі, відійдіть і поверніться до готового.
@work_lock Робота сама собою
- Закріпіть кнопку дії, і персонаж сам рубає дерева, добуває руду, збирає, косить і рибалить, а здобич відносить у скриню.
- Торкніться далекого дерева, скрині чи місця на мапі, і він дійде туди сам.
@duel Полювання й бої
- Луки, пращі й списи натягують: що довше тримаєте, то влучніший постріл. Мисливці бачать сліди звірів.
- Вогняні стріли освітлюють темряву й запалюють багаття. Удари крешуть іскри, а в бою згодяться і сокира, і кайло.
- Викличте друга на дуель за згодою: без смерті й без втрат.
@team Разом
- Кидайте в друзів сніжки й носіть їх на спині.
- Обмінюйтеся речами віч-на-віч, відправте морем власну пляшку з посланням і діліться з командою розвіданою мапою.
- Подаруйте другові цілий світ одним файлом або закрийте гру на комп'ютері, а її сервер залиште працювати. Персонаж переїздить на інший пристрій за кодом.
@music Музика й вигляд
- Чотири нові інструменти: флейта, калімба, ліра й дзвіночки. Решта, як і вся музика гри, звучать ближче до справжніх.
- Подивіться на світ як на екрані кишенькової гри, як на малюнок тушшю, у бузкових тонах або як на іграшкове містечко: «Налаштування → Графіка».
@book Легше почати
- Новачкам безпечніше: мирне коло навколо початку й хвилина захисту після смерті.
- Починайте новий світ у будь-якому краю, де вже бували; «The first day» веде крок за кроком, а тихі підказки приходять, коли потрібні.
- Шлях до втрачених речей позначено, і ви самі обираєте, що забирає смерть.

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
