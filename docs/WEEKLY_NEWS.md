# The week in brief

What a player finds new in Cloeverden each week, told shortly and without technical details: the tab
«Week in brief» of «What's new» in the game (`SettingsMenu._add_weeks`). `tools/build_info.py` reads this
file into `build_info.json` (`weeks`, the newest `WEEKS`), so a week shows in the next build of main.

This page holds every language itself and has no `_RU` copy. A week, newest first:

- `## YYYY-MM-DD – YYYY-MM-DD`: its Monday and Sunday;
- `### en`, `### ru`, `### de`…: its text in a language (English and Russian always; the game shows the
  player's language, else English). The first line is the headline; a line `@<icon> <title>` starts a
  part of the week under a strip with that icon (a name of `src/client/common/ui_icons.gd`, such as
  `farm_sow`, `music`, `snow`, `team`); a line starting `- ` is a point of a list; any other line is a
  paragraph. Plain text: no Markdown inside, no links.

The week is written from the «What's new» lines of the PRs merged that week: only what a player notices
and enjoys, grouped into parts by theme (the biggest first), one to three points a part.

## 2026-12-14 – 2026-12-20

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
