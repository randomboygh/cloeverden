# Звери

Английская версия: [wildlife.md](wildlife.md) (она основная, эта — копия).

Статус: ACTIVE.

**Назначение.** Животные мира. Вид задаёт только свойства; кто кому еда и угроза, выводят общие правила.
Звери появляются вокруг людей, бродят, пасутся, отдыхают вне своих часов, убегают от угроз, охотятся
голодными (стая вместе берёт добычу покрупнее, погоня утомляет, убитый оставляет тело, которое едят охотники и падальщики; вороны клюют спелые грядки, которые видят, кроме тех, что охраняет пугало); сколько их живёт,
ведётся по округам (убийства людей оставляют округ с недостачей и напуганным, весной приходит молодняк); стаи идут за вожаком, летуны ночуют в кронах, лазающие ходоки забираются на деревья, пловцы
держатся открытой воды, вид с `biomes` появляется только на своей земле.

**Где смотреть.** Эта страница — обзор; файлы и подробности разнесены по темам в `wildlife/`: читайте только
ту страницу, которой касается изменение.

| Тема | Страница |
|---|---|
| `wildlife.gd` и его цепочка частей. | [wildlife/rules_RU.md](wildlife/rules_RU.md) |
| День зверя: голод, вода, отдых, дождь, оглядывание, хромота. | [wildlife/day.md](wildlife/day.md) |
| Логова, зимний сон, детёныши весной и мать, которая их бережёт. | [wildlife/homes.md](wildlife/homes.md) |
| Как зверь бьёт, рывок с его пути, волчья стая зимой. | [wildlife/strikes.md](wildlife/strikes.md) |
| Правила по свойствам, копия клиента, рисование, голоса. | [wildlife/client_RU.md](wildlife/client_RU.md) |
| Вид `creatures` и его поля. | [wildlife/data_RU.md](wildlife/data_RU.md) |
| Двор: как домашние животные едят, пьют, дают, размножаются и спят. | [wildlife/yard.md](wildlife/yard.md) |
| Как животное начинает доверять людям, его имя, нрав и родители. | [wildlife/bonds.md](wildlife/bonds.md) |
| Птицы-спутники хозяина (ворон): что приносят, о чём предупреждают, как лечатся. | [wildlife/companions.md](wildlife/companions.md) |
| Езда: седло, сумки, шаг и силы лошади; вьюки осла и телега. | [wildlife/riding.md](wildlife/riding.md) |
| Следы: путь, которым пришёл дикий зверь, насколько далеко его показывает навык охотника. | [wildlife/trails.md](wildlife/trails.md) |

**Кто использует.** Сеанс мира (`session.gd`: создаёт, `start_wildlife` после готовности мира, шаг
`step_wildlife` каждый кадр из Main), `player_link.gd` (события для клиента); копию — `creatures.gd`,
`voices.gd`, следы, `fire_shadows.gd` (тени зверей у огня); тесты и `tools/shot.gd` пишут в
`main.session.wildlife`.

**Ограничения.** Ходок не достаёт пловца и наоборот, летун достаёт обоих. Биом столбца берётся из
`gen.lay_out`. Ныряет только рыба (см. «Глубина»); сторона зверя у клиента выводится из его движения, сервер её
не знает. Голоса бандл приносит готовыми `.wav` (синтез — таблица в `tools/make_sounds.gd`).

**Тесты.** `tests/unit/beasts/wildlife_test.gd` (`ai_relations`, `wildlife`, `climbers`, `biomes`, `swimmers`, `fishing`,
`birds`, `shore`, `jostle`, `hunting`, `fire`, `taming`, `attacks`), `tests/unit/beasts/wildlife_day_test.gd` (день),
`tests/unit/beasts/wildlife_homes_test.gd` (логова и детёныши), `tests/unit/beasts/wildlife_strikes_test.gd` (удары, копьё, стая),
`tests/unit/beasts/wildlife_herds_test.gd` (численность по округам: убийства, уловы, страх, весна, уход охотников,
сохранения), `tests/unit/beasts/wildlife_feed_test.gd` (стаи, усталость, тела, падальщики, гниение, вороны у грядок и пугало;
стая ждёт тактов мышления, а не порядка случайных чисел), `tests/unit/beasts/yard_test.gd` и `tests/unit/beasts/yard_flock_test.gd`
(двор), `tests/unit/beasts/raven_test.gd` (ворон); рисованные: `tests/unit/view/view_creatures_test.gd` (`animal_flinch`,
`boar_states`: кадры кабана и его тело, `fox_states`: лисы, `grouse_states`: взмахи крыльев и шаги тетерева,
`deer_states`: оленя).

**Подробнее.** `plan/design/creatures-ai.md`; `plan/architecture/ai.md` — замысел движка поведения
(формулы помечены как черновик, в коде проще).
