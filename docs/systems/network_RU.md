# Протокол и сервер

Английская версия: [network.md](network.md) (она основная, эта — копия).

Статус: ACTIVE (этапы С2.1–С6 сервера, решение 153; план `plan/architecture/server.md`).

Эта страница — обзор; подробности разнесены по темам в `network/`. Прочтите обзор, затем только ту
страницу, которой касается правка (если она длинная, сначала `grep -n '^#' docs/systems/network/<страница>_RU.md`).

**Назначение.** То, что клиент просит у правил, идёт сообщениями: запрос `[вид, номер, аргументы]`, ответ
`[номер, значение]`; то, что одна сторона сообщает другой без ответа, — событие `[вид, аргументы]`. Байты —
`var_to_bytes` без объектов. Персонаж и мастерская игрока живут на сервере (`src/server/player.gd`), вещи,
часы и звери — в сеансе сервера; на клиенте — их копии, которые кормит `Mirror`. В одиночной игре те же байты
идут через петлю в своём процессе (`LocalHost`, сервер внутри игры); по сети — через WebSocket к серверу из
терминала (`--server`, вход по `--join ws://…` или «Присоединиться» в меню). Клиент играет через протокол
всегда. Сервер ничему из присланного сокетом не верит: проверяются досягаемость, права на землю, типы и
границы каждого аргумента, запросы делаются по одному, номер не выше последнего второй раз не делается.

**Где смотреть**

| Тема | Страница | Главные файлы |
|---|---|---|
| Полное назначение, сообщения, `hello`, `enter`/приглашение, запросы, которые делает сервер | [network/protocol_RU.md](network/protocol_RU.md) | `src/shared/net/protocol.gd`, `src/server/requests.gd` |
| Сервер: персонаж, связь игрока, узел сервера, сохранение, настройки, туннель, консоль | [network/server_RU.md](network/server_RU.md) | `src/server/*` |
| Кто игрок для сервера: код его персонажа, пара ключей устройства, печать соединения, старые персонажи | [network/identity.md](network/identity.md) | `src/shared/net/seal.gd`, `character_code.gd`, `old_keys.gd`, `src/client/net/player_key.gd`, `player_code.gd` |
| Сервер, работающий отдельно от игры, кто держит мир на компьютере: метка, дверь, стук | [network/apart.md](network/apart.md) | `src/shared/world/world_hold.gd`, `src/shared/world/door.gd`, `src/server/host_door.gd`, `src/client/net/apart_server.gd` |
| Клиентская сторона: соединение, копии мира, файлы модов, сервер внутри игры, связь | [network/client_RU.md](network/client_RU.md) | `src/client/net/*`, `src/client/game/character.gd` |
| Кто зовёт протокол, что остаётся прямым, подводные камни | [network/pitfalls_RU.md](network/pitfalls_RU.md) | `Reply`, `WorldActions` |
| Серверы, которые находятся сами в домашней сети (UDP рядом с WebSocket) | [network/lan.md](network/lan.md) | `src/shared/net/lan.gd`, `src/server/lan_beacon.gd`, `src/client/net/lan_finder.gd` |
| Что сервер говорит о себе до приветствия, его сообщение дня | [network/server-facts.md](network/server-facts.md) | `src/shared/net/server_facts.gd`, `motd.gd`, `src/client/net/server_asker.gd` |
| Сервер для проверки на GitHub, тесты | [network/testing_RU.md](network/testing_RU.md) | `.github/workflows/playtest.yml`, `tests/server_test.gd` |

Правила безопасности: [NETWORK_SECURITY](../security/NETWORK_SECURITY_RU.md), [ANTI_CHEAT](../security/ANTI_CHEAT_RU.md),
[COMMAND_PERMISSIONS](../security/COMMAND_PERMISSIONS_RU.md).
