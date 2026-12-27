# Balance tables

Written by `tools/balance_report.gd` from the data of every mod by the same formulas as the game's rules; do not
edit by hand (`-- --check` checks it is fresh). The formulas and what they mean: [GAME_BALANCE_DESIGN.md](GAME_BALANCE_DESIGN.md);
the bounds the tables must keep within: `tests/unit/balance_test.gd`. Time is seconds of real time,
«S0» no skill, «S5» and «S10» the fifth and the last level of the skill of the work; stamina out of 100.

## Tools by class

Power: how much toughness a blow takes off (a tree, stone, a beast); for digging tools a blow on a cell tougher than
the power lasts toughness/power times longer. Era: the step of progress by the content graph (0 hands, 1 stone, 3 copper, 4 bronze, 5 iron, 6 steel).

| Class | Item | Power | Blow, s | Cells | Reach | Durability, blows | Era | Weight |
|---|---|---|---|---|---|---|---|---|
| hands | Hands | 1 | 0.45 | 1 | 8 | — | 0 | — |
| Axes | Stone axe | 2 | 0.60 | 1 | 3 | 360 | 1 | 1.5 |
| Axes | Copper axe | 3 | 0.50 | 1 | 3 | 900 | 3 | 1.8 |
| Axes | Bronze axe | 4 | 0.45 | 1 | 3 | 1500 | 4 | 1.9 |
| Axes | Iron axe | 5 | 0.40 | 1 | 3 | 2400 | 5 | 2.1 |
| Axes | Steel axe | 6 | 0.36 | 1 | 3 | 3600 | 6 | 2.1 |
| Axes | Ivory-handled axe | 6 | 0.36 | 1 | 3 | 7200 | 6 | 2.1 |
| Pickaxes | Wooden pickaxe | 2 | 0.80 | 1 | 10 | 90 | 1 | 1.2 |
| Pickaxes | Stone pickaxe | 2 | 0.55 | 1 | 10 | 450 | 1 | 2.0 |
| Pickaxes | Copper pickaxe | 3 | 0.45 | 1 | 10 | 1050 | 3 | 2.4 |
| Pickaxes | Bronze pickaxe | 4 | 0.40 | 1 | 10 | 1650 | 4 | 2.5 |
| Pickaxes | Iron pickaxe | 5 | 0.36 | 1 | 10 | 2400 | 5 | 2.7 |
| Pickaxes | Steel pickaxe | 6 | 0.32 | 1 | 10 | 3600 | 6 | 2.7 |
| Pickaxes | Ivory-handled pickaxe | 6 | 0.32 | 1 | 10 | 7200 | 6 | 2.7 |
| Shovels | Wooden shovel | 1 | 0.25 | 1 | 10 | 300 | 1 | 1.2 |
| Shovels | Copper shovel | 2 | 0.20 | 1 | 10 | 900 | 3 | 1.6 |
| Shovels | Bronze shovel | 2 | 0.17 | 1 | 10 | 1500 | 4 | 1.7 |
| Shovels | Iron shovel | 3 | 0.14 | 1 | 10 | 2400 | 5 | 1.9 |
| Shovels | Steel shovel | 4 | 0.12 | 1 | 10 | 3600 | 6 | 1.9 |
| Shovels | Ivory-handled shovel | 4 | 0.12 | 1 | 10 | 7200 | 6 | 1.9 |
| Scythes | Wooden scythe | 1 | 0.60 | 2 | 8 | 120 | 1 | 1.0 |
| Scythes | Stone scythe | 1 | 0.50 | 3 | 8 | 450 | 1 | 1.5 |
| Scythes | Copper scythe | 2 | 0.40 | 4 | 8 | 900 | 3 | 1.8 |
| Scythes | Bronze scythe | 2 | 0.36 | 4 | 8 | 1500 | 4 | 1.9 |
| Scythes | Iron scythe | 3 | 0.36 | 4 | 8 | 2400 | 5 | 2.1 |
| Scythes | Steel scythe | 4 | 0.36 | 4 | 8 | 3600 | 6 | 2.1 |
| Sickles | Stone sickle | 1 | 0.45 | 3 | 8 | 360 | 1 | 0.5 |
| Sickles | Copper sickle | 2 | 0.40 | 4 | 8 | 900 | 3 | 0.6 |
| Sickles | Iron sickle | 3 | 0.35 | 5 | 8 | 2400 | 5 | 0.7 |
| Hoes | Stone hoe | 1 | 0.50 | 1 | 8 | 360 | 1 | 1.0 |
| Hoes | Copper hoe | 2 | 0.40 | 2 | 8 | 900 | 3 | 1.3 |
| Hoes | Iron hoe | 3 | 0.35 | 3 | 8 | 2400 | 5 | 1.5 |
| Swords | Wooden sword | 1 | 0.40 | 1 | 8 | 240 | 1 | 1.0 |
| Swords | Stone sword | 2 | 0.40 | 1 | 8 | 360 | 1 | 1.4 |
| Swords | Copper sword | 3 | 0.33 | 1 | 8 | 900 | 3 | 1.6 |
| Swords | Bronze sword | 4 | 0.30 | 1 | 8 | 1500 | 4 | 1.7 |
| Swords | Iron sword | 5 | 0.28 | 1 | 8 | 2400 | 5 | 1.9 |
| Swords | Steel sword | 6 | 0.26 | 1 | 8 | 3600 | 6 | 1.9 |
| Swords | Ivory-handled sword | 6 | 0.26 | 1 | 8 | 7200 | 6 | 1.9 |
| Swords | Obsidian sword | 8 | 0.26 | 1 | 8 | 240 | 6 | 1.4 |
| Knives | Flint knife | 1 | 0.30 | 1 | 4 | 360 | 1 | 0.3 |
| Knives | Copper knife | 2 | 0.30 | 1 | 4 | 750 | 3 | 0.3 |
| Knives | Bronze knife | 3 | 0.30 | 1 | 4 | 1200 | 4 | 0.3 |
| Knives | Iron knife | 4 | 0.30 | 1 | 4 | 2400 | 5 | 0.3 |
| Knives | Steel knife | 5 | 0.30 | 1 | 4 | 3600 | 6 | 0.3 |
| Knives | Ivory-handled knife | 5 | 0.30 | 1 | 4 | 7200 | 6 | 0.3 |
| Knives | Sky iron knife | 5 | 0.30 | 1 | 4 | 7200 | 5 | 0.3 |
| Knives | Obsidian knife | 7 | 0.30 | 1 | 4 | 240 | 6 | 0.3 |
| Spears | Flint spear | 4 | 0.70 | 1 | 4 (throw 14) | 120 | 1 | 1.5 |
| Spears | Bronze spear | 6 | 0.70 | 1 | 4 (throw 14) | 360 | 4 | 1.5 |
| Spears | Iron spear | 8 | 0.70 | 1 | 4 (throw 14) | 750 | 5 | 1.5 |
| Slings | Sling | 2 | 0.60 | 1 | 4 (throw 20) | 450 | 1 | 0.2 |
| Slings | Leather sling | 3 | 0.60 | 1 | 4 (throw 24) | 900 | 2 | 0.2 |
| Bows | Wooden bow | 5 | 0.60 | 1 | 4 (throw 30) | 750 | 1 | 0.8 |
| Bows | Composite bow | 7 | 0.60 | 1 | 4 (throw 36) | 1350 | 3 | 0.9 |
| Fishing rods | Fishing rod | 0 | 0.90 | 1 | 4 (throw 6) | 240 | 1 | 0.6 |
| Fishing rods | Winter rod | 0 | 0.90 | 1 | 4 (throw 2) | 240 | 1 | 0.3 |
| Fish spears | Fish spear | 0 | 0.80 | 1 | 2 | 240 | 1 | 1.4 |

## Felling: tree × axe × skill

Blows = ⌈the tree's toughness / the axe's power⌉; time = blows × the axe's blow × the skill's pace (S10 twice as fast);
stamina = blows × the swing's cost (5) × the skill's share (S10 40% cheaper). The felling skill does not change the blows:
the axes differ the same at any level, and the levels the same with any axe.

| Tree | Toughness | Stone: blows / s S0 / s S10 / stamina S0 / stamina S10 | Copper: blows / s S0 / s S10 / stamina S0 / stamina S10 | Bronze: blows / s S0 / s S10 / stamina S0 / stamina S10 | Iron: blows / s S0 / s S10 / stamina S0 / stamina S10 | Steel: blows / s S0 / s S10 / stamina S0 / stamina S10 |
|---|---|---|---|---|---|---|
| Bird cherry | 12 | 6 / 3.6 / 1.8 / 30 / 18 | 4 / 2.0 / 1.0 / 20 / 12 | 3 / 1.4 / 0.7 / 15 / 9 | 3 / 1.2 / 0.6 / 15 / 9 | 2 / 0.7 / 0.4 / 10 / 6 |
| Cherry | 12 | 6 / 3.6 / 1.8 / 30 / 18 | 4 / 2.0 / 1.0 / 20 / 12 | 3 / 1.4 / 0.7 / 15 / 9 | 3 / 1.2 / 0.6 / 15 / 9 | 2 / 0.7 / 0.4 / 10 / 6 |
| Dead tree | 12 | 6 / 3.6 / 1.8 / 30 / 18 | 4 / 2.0 / 1.0 / 20 / 12 | 3 / 1.4 / 0.7 / 15 / 9 | 3 / 1.2 / 0.6 / 15 / 9 | 2 / 0.7 / 0.4 / 10 / 6 |
| Plum tree | 12 | 6 / 3.6 / 1.8 / 30 / 18 | 4 / 2.0 / 1.0 / 20 / 12 | 3 / 1.4 / 0.7 / 15 / 9 | 3 / 1.2 / 0.6 / 15 / 9 | 2 / 0.7 / 0.4 / 10 / 6 |
| Rowan | 12 | 6 / 3.6 / 1.8 / 30 / 18 | 4 / 2.0 / 1.0 / 20 / 12 | 3 / 1.4 / 0.7 / 15 / 9 | 3 / 1.2 / 0.6 / 15 / 9 | 2 / 0.7 / 0.4 / 10 / 6 |
| Fan palm | 14 | 7 / 4.2 / 2.1 / 35 / 21 | 5 / 2.5 / 1.2 / 25 / 15 | 4 / 1.8 / 0.9 / 20 / 12 | 3 / 1.2 / 0.6 / 15 / 9 | 3 / 1.1 / 0.5 / 15 / 9 |
| Acacia | 16 | 8 / 4.8 / 2.4 / 40 / 24 | 6 / 3.0 / 1.5 / 30 / 18 | 4 / 1.8 / 0.9 / 20 / 12 | 4 / 1.6 / 0.8 / 20 / 12 | 3 / 1.1 / 0.5 / 15 / 9 |
| Apple tree | 16 | 8 / 4.8 / 2.4 / 40 / 24 | 6 / 3.0 / 1.5 / 30 / 18 | 4 / 1.8 / 0.9 / 20 / 12 | 4 / 1.6 / 0.8 / 20 / 12 | 3 / 1.1 / 0.5 / 15 / 9 |
| Birch | 16 | 8 / 4.8 / 2.4 / 40 / 24 | 6 / 3.0 / 1.5 / 30 / 18 | 4 / 1.8 / 0.9 / 20 / 12 | 4 / 1.6 / 0.8 / 20 / 12 | 3 / 1.1 / 0.5 / 15 / 9 |
| Fir | 16 | 8 / 4.8 / 2.4 / 40 / 24 | 6 / 3.0 / 1.5 / 30 / 18 | 4 / 1.8 / 0.9 / 20 / 12 | 4 / 1.6 / 0.8 / 20 / 12 | 3 / 1.1 / 0.5 / 15 / 9 |
| Larch | 16 | 8 / 4.8 / 2.4 / 40 / 24 | 6 / 3.0 / 1.5 / 30 / 18 | 4 / 1.8 / 0.9 / 20 / 12 | 4 / 1.6 / 0.8 / 20 / 12 | 3 / 1.1 / 0.5 / 15 / 9 |
| Mangrove | 16 | 8 / 4.8 / 2.4 / 40 / 24 | 6 / 3.0 / 1.5 / 30 / 18 | 4 / 1.8 / 0.9 / 20 / 12 | 4 / 1.6 / 0.8 / 20 / 12 | 3 / 1.1 / 0.5 / 15 / 9 |
| Palm | 16 | 8 / 4.8 / 2.4 / 40 / 24 | 6 / 3.0 / 1.5 / 30 / 18 | 4 / 1.8 / 0.9 / 20 / 12 | 4 / 1.6 / 0.8 / 20 / 12 | 3 / 1.1 / 0.5 / 15 / 9 |
| Poplar | 16 | 8 / 4.8 / 2.4 / 40 / 24 | 6 / 3.0 / 1.5 / 30 / 18 | 4 / 1.8 / 0.9 / 20 / 12 | 4 / 1.6 / 0.8 / 20 / 12 | 3 / 1.1 / 0.5 / 15 / 9 |
| Spruce | 16 | 8 / 4.8 / 2.4 / 40 / 24 | 6 / 3.0 / 1.5 / 30 / 18 | 4 / 1.8 / 0.9 / 20 / 12 | 4 / 1.6 / 0.8 / 20 / 12 | 3 / 1.1 / 0.5 / 15 / 9 |
| Pear tree | 18 | 9 / 5.4 / 2.7 / 45 / 27 | 6 / 3.0 / 1.5 / 30 / 18 | 5 / 2.2 / 1.1 / 25 / 15 | 4 / 1.6 / 0.8 / 20 / 12 | 3 / 1.1 / 0.5 / 15 / 9 |
| Rubber tree | 20 | 10 / 6.0 / 3.0 / 50 / 30 | 7 / 3.5 / 1.8 / 35 / 21 | 5 / 2.2 / 1.1 / 25 / 15 | 4 / 1.6 / 0.8 / 20 / 12 | 4 / 1.4 / 0.7 / 20 / 12 |
| Linden | 20 | 10 / 6.0 / 3.0 / 50 / 30 | 7 / 3.5 / 1.8 / 35 / 21 | 5 / 2.2 / 1.1 / 25 / 15 | 4 / 1.6 / 0.8 / 20 / 12 | 4 / 1.4 / 0.7 / 20 / 12 |
| Maple | 20 | 10 / 6.0 / 3.0 / 50 / 30 | 7 / 3.5 / 1.8 / 35 / 21 | 5 / 2.2 / 1.1 / 25 / 15 | 4 / 1.6 / 0.8 / 20 / 12 | 4 / 1.4 / 0.7 / 20 / 12 |
| Pine | 20 | 10 / 6.0 / 3.0 / 50 / 30 | 7 / 3.5 / 1.8 / 35 / 21 | 5 / 2.2 / 1.1 / 25 / 15 | 4 / 1.6 / 0.8 / 20 / 12 | 4 / 1.4 / 0.7 / 20 / 12 |
| Red maple | 20 | 10 / 6.0 / 3.0 / 50 / 30 | 7 / 3.5 / 1.8 / 35 / 21 | 5 / 2.2 / 1.1 / 25 / 15 | 4 / 1.6 / 0.8 / 20 / 12 | 4 / 1.4 / 0.7 / 20 / 12 |
| Willow | 20 | 10 / 6.0 / 3.0 / 50 / 30 | 7 / 3.5 / 1.8 / 35 / 21 | 5 / 2.2 / 1.1 / 25 / 15 | 4 / 1.6 / 0.8 / 20 / 12 | 4 / 1.4 / 0.7 / 20 / 12 |
| Oak | 24 | 12 / 7.2 / 3.6 / 60 / 36 | 8 / 4.0 / 2.0 / 40 / 24 | 6 / 2.7 / 1.4 / 30 / 18 | 5 / 2.0 / 1.0 / 25 / 15 | 4 / 1.4 / 0.7 / 20 / 12 |
| Ceiba | 32 | 16 / 9.6 / 4.8 / 80 / 48 | 11 / 5.5 / 2.8 / 55 / 33 | 8 / 3.6 / 1.8 / 40 / 24 | 7 / 2.8 / 1.4 / 35 / 21 | 6 / 2.2 / 1.1 / 30 / 18 |
| Mahogany | 40 | 20 / 12.0 / 6.0 / 100 / 60 | 14 / 7.0 / 3.5 / 70 / 42 | 10 / 4.5 / 2.2 / 50 / 30 | 8 / 3.2 / 1.6 / 40 / 24 | 7 / 2.5 / 1.3 / 35 / 21 |

### Control table: Oak (toughness 24), every axe at every level of felling

Seconds a tree (blows). The spec's sample check, a tree of toughness 8 with axes of 2/4/6, would give 4/2/2 blows:
a toughness of 8 is too small against the best axe, so the trees' goes from 12 to 40.

| Level | Pace | Stone (power 2) | Copper (power 3) | Bronze (power 4) | Iron (power 5) | Steel (power 6) |
|---|---|---|---|---|---|---|
| 0 | ×1.00 | 7.2 (12) | 4.0 (8) | 2.7 (6) | 2.0 (5) | 1.4 (4) |
| 1 | ×1.10 | 6.5 (12) | 3.6 (8) | 2.5 (6) | 1.8 (5) | 1.3 (4) |
| 2 | ×1.20 | 6.0 (12) | 3.3 (8) | 2.3 (6) | 1.7 (5) | 1.2 (4) |
| 3 | ×1.30 | 5.5 (12) | 3.1 (8) | 2.1 (6) | 1.5 (5) | 1.1 (4) |
| 4 | ×1.40 | 5.1 (12) | 2.9 (8) | 1.9 (6) | 1.4 (5) | 1.0 (4) |
| 5 | ×1.50 | 4.8 (12) | 2.7 (8) | 1.8 (6) | 1.3 (5) | 1.0 (4) |
| 6 | ×1.60 | 4.5 (12) | 2.5 (8) | 1.7 (6) | 1.2 (5) | 0.9 (4) |
| 7 | ×1.70 | 4.2 (12) | 2.4 (8) | 1.6 (6) | 1.2 (5) | 0.8 (4) |
| 8 | ×1.80 | 4.0 (12) | 2.2 (8) | 1.5 (6) | 1.1 (5) | 0.8 (4) |
| 9 | ×1.90 | 3.8 (12) | 2.1 (8) | 1.4 (6) | 1.1 (5) | 0.8 (4) |
| 10 | ×2.00 | 3.6 (12) | 2.0 (8) | 1.4 (6) | 1.0 (5) | 0.7 (4) |

## Digging: cell × tool × skill

Seconds a cell = blow × max(1, toughness / power) × the skill's pace; «—» the tool does not take it (hardness above
the power, or not the class). Hands dig soft ground 2.0 times slower than their swing.

### With a pickaxe

| Cell | Hardness | Toughness | Wooden pickaxe: s S0 / s S10 | Stone pickaxe: s S0 / s S10 | Copper pickaxe: s S0 / s S10 | Bronze pickaxe: s S0 / s S10 | Iron pickaxe: s S0 / s S10 | Steel pickaxe: s S0 / s S10 |
|---|---|---|---|---|---|---|---|---|
| Stone | 2 | 3 | 1.20 / 0.60 | 0.83 / 0.41 | 0.45 / 0.23 | 0.40 / 0.20 | 0.36 / 0.18 | 0.32 / 0.16 |
| Brick | 2 | 3 | 1.20 / 0.60 | 0.83 / 0.41 | 0.45 / 0.23 | 0.40 / 0.20 | 0.36 / 0.18 | 0.32 / 0.16 |
| Copper ore | 2 | 4 | 1.60 / 0.80 | 1.10 / 0.55 | 0.60 / 0.30 | 0.40 / 0.20 | 0.36 / 0.18 | 0.32 / 0.16 |
| Deep rock | 2 | 4 | 1.60 / 0.80 | 1.10 / 0.55 | 0.60 / 0.30 | 0.40 / 0.20 | 0.36 / 0.18 | 0.32 / 0.16 |
| Reef | 2 | 2 | 0.80 / 0.40 | 0.55 / 0.28 | 0.45 / 0.23 | 0.40 / 0.20 | 0.36 / 0.18 | 0.32 / 0.16 |
| Ice | 1 | 2 | 0.80 / 0.40 | 0.55 / 0.28 | 0.45 / 0.23 | 0.40 / 0.20 | 0.36 / 0.18 | 0.32 / 0.16 |
| Basalt | 5 | 6 | — | — | — | — | 0.43 / 0.22 | 0.32 / 0.16 |
| Cut basalt | 2 | 4 | 1.60 / 0.80 | 1.10 / 0.55 | 0.60 / 0.30 | 0.40 / 0.20 | 0.36 / 0.18 | 0.32 / 0.16 |
| Cut stone | 2 | 4 | 1.60 / 0.80 | 1.10 / 0.55 | 0.60 / 0.30 | 0.40 / 0.20 | 0.36 / 0.18 | 0.32 / 0.16 |
| Whitewashed stone | 2 | 4 | 1.60 / 0.80 | 1.10 / 0.55 | 0.60 / 0.30 | 0.40 / 0.20 | 0.36 / 0.18 | 0.32 / 0.16 |
| Paved road | 1 | 2 | 0.80 / 0.40 | 0.55 / 0.28 | 0.45 / 0.23 | 0.40 / 0.20 | 0.36 / 0.18 | 0.32 / 0.16 |
| Iron ore | 4 | 8 | — | — | — | 0.80 / 0.40 | 0.58 / 0.29 | 0.43 / 0.21 |
| Tin ore | 3 | 5 | — | — | 0.75 / 0.38 | 0.50 / 0.25 | 0.36 / 0.18 | 0.32 / 0.16 |
| Gold ore | 4 | 8 | — | — | — | 0.80 / 0.40 | 0.58 / 0.29 | 0.43 / 0.21 |
| Gold block | 3 | 6 | — | — | 0.90 / 0.45 | 0.60 / 0.30 | 0.43 / 0.22 | 0.32 / 0.16 |
| Platinum ore | 4 | 8 | — | — | — | 0.80 / 0.40 | 0.58 / 0.29 | 0.43 / 0.21 |
| Platinum block | 3 | 6 | — | — | 0.90 / 0.45 | 0.60 / 0.30 | 0.43 / 0.22 | 0.32 / 0.16 |
| Silver ore | 4 | 8 | — | — | — | 0.80 / 0.40 | 0.58 / 0.29 | 0.43 / 0.21 |
| Silver block | 3 | 6 | — | — | 0.90 / 0.45 | 0.60 / 0.30 | 0.43 / 0.22 | 0.32 / 0.16 |
| Roof tiles | 2 | 3 | 1.20 / 0.60 | 0.83 / 0.41 | 0.45 / 0.23 | 0.40 / 0.20 | 0.36 / 0.18 | 0.32 / 0.16 |
| Slate | 2 | 3 | 1.20 / 0.60 | 0.83 / 0.41 | 0.45 / 0.23 | 0.40 / 0.20 | 0.36 / 0.18 | 0.32 / 0.16 |
| Green roof tiles | 2 | 3 | 1.20 / 0.60 | 0.83 / 0.41 | 0.45 / 0.23 | 0.40 / 0.20 | 0.36 / 0.18 | 0.32 / 0.16 |
| Rock crystal | 2 | 2 | 0.80 / 0.40 | 0.55 / 0.28 | 0.45 / 0.23 | 0.40 / 0.20 | 0.36 / 0.18 | 0.32 / 0.16 |
| Amethyst | 5 | 3 | — | — | — | — | 0.36 / 0.18 | 0.32 / 0.16 |
| Emerald | 5 | 3 | — | — | — | — | 0.36 / 0.18 | 0.32 / 0.16 |
| Topaz | 5 | 3 | — | — | — | — | 0.36 / 0.18 | 0.32 / 0.16 |
| Ruby | 6 | 4 | — | — | — | — | — | 0.32 / 0.16 |
| Turquoise | 5 | 3 | — | — | — | — | 0.36 / 0.18 | 0.32 / 0.16 |
| Hot meteorite | 5 | 4 | — | — | — | — | 0.36 / 0.18 | 0.32 / 0.16 |
| Meteorite | 5 | 4 | — | — | — | — | 0.36 / 0.18 | 0.32 / 0.16 |

### With a shovel and the hands

| Cell | Hardness | Toughness | Hands: s S0 / s S10 | Wooden shovel: s S0 / s S10 | Copper shovel: s S0 / s S10 | Bronze shovel: s S0 / s S10 | Iron shovel: s S0 / s S10 | Steel shovel: s S0 / s S10 |
|---|---|---|---|---|---|---|---|---|
| Grass | 1 | 1 | 0.90 / 0.45 | 0.25 / 0.12 | 0.20 / 0.10 | 0.17 / 0.09 | 0.14 / 0.07 | 0.12 / 0.06 |
| Land | 1 | 1 | 0.90 / 0.45 | 0.25 / 0.12 | 0.20 / 0.10 | 0.17 / 0.09 | 0.14 / 0.07 | 0.12 / 0.06 |
| Mycelium | 1 | 1 | 0.90 / 0.45 | 0.25 / 0.12 | 0.20 / 0.10 | 0.17 / 0.09 | 0.14 / 0.07 | 0.12 / 0.06 |
| Moss | 1 | 1 | 0.90 / 0.45 | 0.25 / 0.12 | 0.20 / 0.10 | 0.17 / 0.09 | 0.14 / 0.07 | 0.12 / 0.06 |
| Peat | 1 | 2 | 1.80 / 0.90 | 0.50 / 0.25 | 0.20 / 0.10 | 0.17 / 0.09 | 0.14 / 0.07 | 0.12 / 0.06 |
| Salt | 1 | 1 | 0.90 / 0.45 | 0.25 / 0.12 | 0.20 / 0.10 | 0.17 / 0.09 | 0.14 / 0.07 | 0.12 / 0.06 |
| Snow | 1 | 1 | 0.90 / 0.45 | 0.25 / 0.12 | 0.20 / 0.10 | 0.17 / 0.09 | 0.14 / 0.07 | 0.12 / 0.06 |
| Sand | 1 | 1 | 0.90 / 0.45 | 0.25 / 0.12 | 0.20 / 0.10 | 0.17 / 0.09 | 0.14 / 0.07 | 0.12 / 0.06 |
| Clay | 1 | 2 | 1.80 / 0.90 | 0.50 / 0.25 | 0.20 / 0.10 | 0.17 / 0.09 | 0.14 / 0.07 | 0.12 / 0.06 |
| Garden bed | 1 | 1 | 0.90 / 0.45 | 0.25 / 0.12 | 0.20 / 0.10 | 0.17 / 0.09 | 0.14 / 0.07 | 0.12 / 0.06 |
| Wet garden bed | 1 | 1 | 0.90 / 0.45 | 0.25 / 0.12 | 0.20 / 0.10 | 0.17 / 0.09 | 0.14 / 0.07 | 0.12 / 0.06 |
| Trodden path | 1 | 1 | 0.90 / 0.45 | 0.25 / 0.12 | 0.20 / 0.10 | 0.17 / 0.09 | 0.14 / 0.07 | 0.12 / 0.06 |
| Scorched ground | 1 | 1 | 0.90 / 0.45 | 0.25 / 0.12 | 0.20 / 0.10 | 0.17 / 0.09 | 0.14 / 0.07 | 0.12 / 0.06 |
| Old burn | 1 | 1 | 0.90 / 0.45 | 0.25 / 0.12 | 0.20 / 0.10 | 0.17 / 0.09 | 0.14 / 0.07 | 0.12 / 0.06 |
| Overgrowing burn | 1 | 1 | 0.90 / 0.45 | 0.25 / 0.12 | 0.20 / 0.10 | 0.17 / 0.09 | 0.14 / 0.07 | 0.12 / 0.06 |
| Scree | 1 | 2 | 1.80 / 0.90 | 0.50 / 0.25 | 0.20 / 0.10 | 0.17 / 0.09 | 0.14 / 0.07 | 0.12 / 0.06 |
| Black sand | 1 | 1 | 0.90 / 0.45 | 0.25 / 0.12 | 0.20 / 0.10 | 0.17 / 0.09 | 0.14 / 0.07 | 0.12 / 0.06 |
| Ash | 3 | 3 | — | — | — | — | 0.14 / 0.07 | 0.12 / 0.06 |

## Hunting: beast × weapon × skill

Blow = the weapon's power, with the hunting skill × (1 + 0.50 × the share of levels), rounded; blows = ⌈health / blow⌉; time: blows
in a row × swing × pace (no chase: a wounded beast flees 8 s). Beasts do not hit the player: a fight with them is time and a chase.

| Beast | Health | Hands: blows S0 (s) / blows S10 (s) | Wooden sword: blows S0 (s) / blows S10 (s) | Stone sword: blows S0 (s) / blows S10 (s) | Copper sword: blows S0 (s) / blows S10 (s) | Bronze sword: blows S0 (s) / blows S10 (s) | Iron sword: blows S0 (s) / blows S10 (s) | Steel sword: blows S0 (s) / blows S10 (s) | Obsidian sword: blows S0 (s) / blows S10 (s) | Flint knife: blows S0 (s) / blows S10 (s) | Copper knife: blows S0 (s) / blows S10 (s) | Bronze knife: blows S0 (s) / blows S10 (s) | Iron knife: blows S0 (s) / blows S10 (s) | Steel knife: blows S0 (s) / blows S10 (s) | Obsidian knife: blows S0 (s) / blows S10 (s) | Flint spear: blows S0 (s) / blows S10 (s) | Bronze spear: blows S0 (s) / blows S10 (s) | Iron spear: blows S0 (s) / blows S10 (s) | Sling: blows S0 (s) / blows S10 (s) | Leather sling: blows S0 (s) / blows S10 (s) | Wooden bow: blows S0 (s) / blows S10 (s) | Composite bow: blows S0 (s) / blows S10 (s) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Hen | 2 | 2 (0.9) / 1 (0.2) | 2 (0.8) / 1 (0.2) | 1 (0.4) / 1 (0.2) | 1 (0.3) / 1 (0.2) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 2 (0.6) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) |
| Black grouse | 2 | 2 (0.9) / 1 (0.2) | 2 (0.8) / 1 (0.2) | 1 (0.4) / 1 (0.2) | 1 (0.3) / 1 (0.2) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 2 (0.6) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) |
| Crow | 3 | 3 (1.4) / 2 (0.5) | 3 (1.2) / 2 (0.4) | 2 (0.8) / 1 (0.2) | 1 (0.3) / 1 (0.2) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 3 (0.9) / 2 (0.3) | 2 (0.6) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 2 (1.2) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) |
| Rooster | 3 | 3 (1.4) / 2 (0.5) | 3 (1.2) / 2 (0.4) | 2 (0.8) / 1 (0.2) | 1 (0.3) / 1 (0.2) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 3 (0.9) / 2 (0.3) | 2 (0.6) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 2 (1.2) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) |
| Duck | 3 | 3 (1.4) / 2 (0.5) | 3 (1.2) / 2 (0.4) | 2 (0.8) / 1 (0.2) | 1 (0.3) / 1 (0.2) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 3 (0.9) / 2 (0.3) | 2 (0.6) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 2 (1.2) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) |
| Hedgehog | 3 | 3 (1.4) / 2 (0.5) | 3 (1.2) / 2 (0.4) | 2 (0.8) / 1 (0.2) | 1 (0.3) / 1 (0.2) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 3 (0.9) / 2 (0.3) | 2 (0.6) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 2 (1.2) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) |
| Squirrel | 3 | 3 (1.4) / 2 (0.5) | 3 (1.2) / 2 (0.4) | 2 (0.8) / 1 (0.2) | 1 (0.3) / 1 (0.2) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 3 (0.9) / 2 (0.3) | 2 (0.6) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 2 (1.2) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) |
| Owl | 3 | 3 (1.4) / 2 (0.5) | 3 (1.2) / 2 (0.4) | 2 (0.8) / 1 (0.2) | 1 (0.3) / 1 (0.2) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 3 (0.9) / 2 (0.3) | 2 (0.6) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 2 (1.2) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) |
| Wild cat | 4 | 4 (1.8) / 2 (0.5) | 4 (1.6) / 2 (0.4) | 2 (0.8) / 2 (0.4) | 2 (0.7) / 1 (0.2) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 4 (1.2) / 2 (0.3) | 2 (0.6) / 2 (0.3) | 2 (0.6) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 2 (1.2) / 2 (0.6) | 2 (1.2) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) |
| Hare | 4 | 4 (1.8) / 2 (0.5) | 4 (1.6) / 2 (0.4) | 2 (0.8) / 2 (0.4) | 2 (0.7) / 1 (0.2) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 4 (1.2) / 2 (0.3) | 2 (0.6) / 2 (0.3) | 2 (0.6) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 2 (1.2) / 2 (0.6) | 2 (1.2) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) |
| Crane | 4 | 4 (1.8) / 2 (0.5) | 4 (1.6) / 2 (0.4) | 2 (0.8) / 2 (0.4) | 2 (0.7) / 1 (0.2) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 4 (1.2) / 2 (0.3) | 2 (0.6) / 2 (0.3) | 2 (0.6) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 2 (1.2) / 2 (0.6) | 2 (1.2) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) |
| Goose | 4 | 4 (1.8) / 2 (0.5) | 4 (1.6) / 2 (0.4) | 2 (0.8) / 2 (0.4) | 2 (0.7) / 1 (0.2) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 4 (1.2) / 2 (0.3) | 2 (0.6) / 2 (0.3) | 2 (0.6) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 2 (1.2) / 2 (0.6) | 2 (1.2) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) |
| Fox | 5 | 5 (2.2) / 3 (0.7) | 5 (2.0) / 3 (0.6) | 3 (1.2) / 2 (0.4) | 2 (0.7) / 1 (0.2) | 2 (0.6) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 5 (1.5) / 3 (0.4) | 3 (0.9) / 2 (0.3) | 2 (0.6) / 1 (0.1) | 2 (0.6) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 2 (1.4) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 3 (1.8) / 2 (0.6) | 2 (1.2) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) |
| Swan | 5 | 5 (2.2) / 3 (0.7) | 5 (2.0) / 3 (0.6) | 3 (1.2) / 2 (0.4) | 2 (0.7) / 1 (0.2) | 2 (0.6) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 5 (1.5) / 3 (0.4) | 3 (0.9) / 2 (0.3) | 2 (0.6) / 1 (0.1) | 2 (0.6) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 2 (1.4) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 3 (1.8) / 2 (0.6) | 2 (1.2) / 1 (0.3) | 1 (0.6) / 1 (0.3) | 1 (0.6) / 1 (0.3) |
| Lamb | 6 | 6 (2.7) / 3 (0.7) | 6 (2.4) / 3 (0.6) | 3 (1.2) / 2 (0.4) | 2 (0.7) / 2 (0.3) | 2 (0.6) / 1 (0.1) | 2 (0.6) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 6 (1.8) / 3 (0.4) | 3 (0.9) / 2 (0.3) | 2 (0.6) / 2 (0.3) | 2 (0.6) / 1 (0.1) | 2 (0.6) / 1 (0.1) | 1 (0.3) / 1 (0.1) | 2 (1.4) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 1 (0.7) / 1 (0.3) | 3 (1.8) / 2 (0.6) | 2 (1.2) / 2 (0.6) | 2 (1.2) / 1 (0.3) | 1 (0.6) / 1 (0.3) |
| Calf | 10 | 10 (4.5) / 5 (1.1) | 10 (4.0) / 5 (1.0) | 5 (2.0) / 4 (0.8) | 4 (1.3) / 2 (0.3) | 3 (0.9) / 2 (0.3) | 2 (0.6) / 2 (0.3) | 2 (0.5) / 2 (0.3) | 2 (0.5) / 1 (0.1) | 10 (3.0) / 5 (0.8) | 5 (1.5) / 4 (0.6) | 4 (1.2) / 2 (0.3) | 3 (0.9) / 2 (0.3) | 2 (0.6) / 2 (0.3) | 2 (0.6) / 1 (0.1) | 3 (2.1) / 2 (0.7) | 2 (1.4) / 2 (0.7) | 2 (1.4) / 1 (0.3) | 5 (3.0) / 4 (1.2) | 4 (2.4) / 2 (0.6) | 2 (1.2) / 2 (0.6) | 2 (1.2) / 1 (0.3) |
| Foal | 18 | 18 (8.1) / 9 (2.0) | 18 (7.2) / 9 (1.8) | 9 (3.6) / 6 (1.2) | 6 (2.0) / 4 (0.7) | 5 (1.5) / 3 (0.4) | 4 (1.1) / 3 (0.4) | 3 (0.8) / 2 (0.3) | 3 (0.8) / 2 (0.3) | 18 (5.4) / 9 (1.3) | 9 (2.7) / 6 (0.9) | 6 (1.8) / 4 (0.6) | 5 (1.5) / 3 (0.4) | 4 (1.2) / 3 (0.4) | 3 (0.9) / 2 (0.3) | 5 (3.5) / 3 (1.0) | 3 (2.1) / 2 (0.7) | 3 (2.1) / 2 (0.7) | 9 (5.4) / 6 (1.8) | 6 (3.6) / 4 (1.2) | 4 (2.4) / 3 (0.9) | 3 (1.8) / 2 (0.6) |
| Sheep | 20 | 20 (9.0) / 10 (2.2) | 20 (8.0) / 10 (2.0) | 10 (4.0) / 7 (1.4) | 7 (2.3) / 4 (0.7) | 5 (1.5) / 4 (0.6) | 4 (1.1) / 3 (0.4) | 4 (1.0) / 3 (0.4) | 3 (0.8) / 2 (0.3) | 20 (6.0) / 10 (1.5) | 10 (3.0) / 7 (1.1) | 7 (2.1) / 4 (0.6) | 5 (1.5) / 4 (0.6) | 4 (1.2) / 3 (0.4) | 3 (0.9) / 2 (0.3) | 5 (3.5) / 4 (1.4) | 4 (2.8) / 3 (1.0) | 3 (2.1) / 2 (0.7) | 10 (6.0) / 7 (2.1) | 7 (4.2) / 4 (1.2) | 4 (2.4) / 3 (0.9) | 3 (1.8) / 2 (0.6) |
| Wolf | 22 | 22 (9.9) / 11 (2.5) | 22 (8.8) / 11 (2.2) | 11 (4.4) / 8 (1.6) | 8 (2.6) / 5 (0.8) | 6 (1.8) / 4 (0.6) | 5 (1.4) / 3 (0.4) | 4 (1.0) / 3 (0.4) | 3 (0.8) / 2 (0.3) | 22 (6.6) / 11 (1.6) | 11 (3.3) / 8 (1.2) | 8 (2.4) / 5 (0.8) | 6 (1.8) / 4 (0.6) | 5 (1.5) / 3 (0.4) | 4 (1.2) / 2 (0.3) | 6 (4.2) / 4 (1.4) | 4 (2.8) / 3 (1.0) | 3 (2.1) / 2 (0.7) | 11 (6.6) / 8 (2.4) | 8 (4.8) / 5 (1.5) | 5 (3.0) / 3 (0.9) | 4 (2.4) / 2 (0.6) |
| Ram | 24 | 24 (10.8) / 12 (2.7) | 24 (9.6) / 12 (2.4) | 12 (4.8) / 8 (1.6) | 8 (2.6) / 5 (0.8) | 6 (1.8) / 4 (0.6) | 5 (1.4) / 3 (0.4) | 4 (1.0) / 3 (0.4) | 3 (0.8) / 2 (0.3) | 24 (7.2) / 12 (1.8) | 12 (3.6) / 8 (1.2) | 8 (2.4) / 5 (0.8) | 6 (1.8) / 4 (0.6) | 5 (1.5) / 3 (0.4) | 4 (1.2) / 3 (0.4) | 6 (4.2) / 4 (1.4) | 4 (2.8) / 3 (1.0) | 3 (2.1) / 2 (0.7) | 12 (7.2) / 8 (2.4) | 8 (4.8) / 5 (1.5) | 5 (3.0) / 3 (0.9) | 4 (2.4) / 3 (0.9) |
| Deer | 26 | 26 (11.7) / 13 (2.9) | 26 (10.4) / 13 (2.6) | 13 (5.2) / 9 (1.8) | 9 (3.0) / 6 (1.0) | 7 (2.1) / 5 (0.8) | 6 (1.7) / 4 (0.6) | 5 (1.3) / 3 (0.4) | 4 (1.0) / 3 (0.4) | 26 (7.8) / 13 (1.9) | 13 (3.9) / 9 (1.3) | 9 (2.7) / 6 (0.9) | 7 (2.1) / 5 (0.8) | 6 (1.8) / 4 (0.6) | 4 (1.2) / 3 (0.4) | 7 (4.9) / 5 (1.8) | 5 (3.5) / 3 (1.0) | 4 (2.8) / 3 (1.0) | 13 (7.8) / 9 (2.7) | 9 (5.4) / 6 (1.8) | 6 (3.6) / 4 (1.2) | 4 (2.4) / 3 (0.9) |
| Boar | 32 | 32 (14.4) / 16 (3.6) | 32 (12.8) / 16 (3.2) | 16 (6.4) / 11 (2.2) | 11 (3.6) / 7 (1.2) | 8 (2.4) / 6 (0.9) | 7 (2.0) / 4 (0.6) | 6 (1.6) / 4 (0.5) | 4 (1.0) / 3 (0.4) | 32 (9.6) / 16 (2.4) | 16 (4.8) / 11 (1.6) | 11 (3.3) / 7 (1.1) | 8 (2.4) / 6 (0.9) | 7 (2.1) / 4 (0.6) | 5 (1.5) / 3 (0.4) | 8 (5.6) / 6 (2.1) | 6 (4.2) / 4 (1.4) | 4 (2.8) / 3 (1.0) | 16 (9.6) / 11 (3.3) | 11 (6.6) / 7 (2.1) | 7 (4.2) / 4 (1.2) | 5 (3.0) / 3 (0.9) |
| Horse | 36 | 36 (16.2) / 18 (4.0) | 36 (14.4) / 18 (3.6) | 18 (7.2) / 12 (2.4) | 12 (4.0) / 8 (1.3) | 9 (2.7) / 6 (0.9) | 8 (2.2) / 5 (0.7) | 6 (1.6) / 4 (0.5) | 5 (1.3) / 3 (0.4) | 36 (10.8) / 18 (2.7) | 18 (5.4) / 12 (1.8) | 12 (3.6) / 8 (1.2) | 9 (2.7) / 6 (0.9) | 8 (2.4) / 5 (0.8) | 6 (1.8) / 4 (0.6) | 9 (6.3) / 6 (2.1) | 6 (4.2) / 4 (1.4) | 5 (3.5) / 3 (1.0) | 18 (10.8) / 12 (3.6) | 12 (7.2) / 8 (2.4) | 8 (4.8) / 5 (1.5) | 6 (3.6) / 4 (1.2) |
| Cow | 40 | 40 (18.0) / 20 (4.5) | 40 (16.0) / 20 (4.0) | 20 (8.0) / 14 (2.8) | 14 (4.6) / 8 (1.3) | 10 (3.0) / 7 (1.1) | 8 (2.2) / 5 (0.7) | 7 (1.8) / 5 (0.7) | 5 (1.3) / 4 (0.5) | 40 (12.0) / 20 (3.0) | 20 (6.0) / 14 (2.1) | 14 (4.2) / 8 (1.2) | 10 (3.0) / 7 (1.1) | 8 (2.4) / 5 (0.8) | 6 (1.8) / 4 (0.6) | 10 (7.0) / 7 (2.4) | 7 (4.9) / 5 (1.8) | 5 (3.5) / 4 (1.4) | 20 (12.0) / 14 (4.2) | 14 (8.4) / 8 (2.4) | 8 (4.8) / 5 (1.5) | 6 (3.6) / 4 (1.2) |
| Bear | 50 | 50 (22.5) / 25 (5.6) | 50 (20.0) / 25 (5.0) | 25 (10.0) / 17 (3.4) | 17 (5.6) / 10 (1.7) | 13 (3.9) / 9 (1.3) | 10 (2.8) / 7 (1.0) | 9 (2.3) / 6 (0.8) | 7 (1.8) / 5 (0.7) | 50 (15.0) / 25 (3.8) | 25 (7.5) / 17 (2.5) | 17 (5.1) / 10 (1.5) | 13 (3.9) / 9 (1.3) | 10 (3.0) / 7 (1.1) | 8 (2.4) / 5 (0.8) | 13 (9.1) / 9 (3.1) | 9 (6.3) / 6 (2.1) | 7 (4.9) / 5 (1.8) | 25 (15.0) / 17 (5.1) | 17 (10.2) / 10 (3.0) | 10 (6.0) / 7 (2.1) | 8 (4.8) / 5 (1.5) |
| Bull | 50 | 50 (22.5) / 25 (5.6) | 50 (20.0) / 25 (5.0) | 25 (10.0) / 17 (3.4) | 17 (5.6) / 10 (1.7) | 13 (3.9) / 9 (1.3) | 10 (2.8) / 7 (1.0) | 9 (2.3) / 6 (0.8) | 7 (1.8) / 5 (0.7) | 50 (15.0) / 25 (3.8) | 25 (7.5) / 17 (2.5) | 17 (5.1) / 10 (1.5) | 13 (3.9) / 9 (1.3) | 10 (3.0) / 7 (1.1) | 8 (2.4) / 5 (0.8) | 13 (9.1) / 9 (3.1) | 9 (6.3) / 6 (2.1) | 7 (4.9) / 5 (1.8) | 25 (15.0) / 17 (5.1) | 17 (10.2) / 10 (3.0) | 10 (6.0) / 7 (2.1) | 8 (4.8) / 5 (1.5) |

## Player against player

Damage = the weapon's power × `pvp_damage` (4) of 100 health; skills do not change a blow on a player, there is no armour. Blows to death and
seconds of blows in a row (each one hit).

| Weapon | Power | Damage | Blows | Seconds |
|---|---|---|---|---|
| Hands | 1 | 4 | 25 | 11.2 |
| Wooden sword | 1 | 4 | 25 | 10.0 |
| Stone sword | 2 | 8 | 13 | 5.2 |
| Copper sword | 3 | 12 | 9 | 3.0 |
| Bronze sword | 4 | 16 | 7 | 2.1 |
| Iron sword | 5 | 20 | 5 | 1.4 |
| Steel sword | 6 | 24 | 5 | 1.3 |
| Obsidian sword | 8 | 32 | 4 | 1.0 |
| Flint knife | 1 | 4 | 25 | 7.5 |
| Copper knife | 2 | 8 | 13 | 3.9 |
| Bronze knife | 3 | 12 | 9 | 2.7 |
| Iron knife | 4 | 16 | 7 | 2.1 |
| Steel knife | 5 | 20 | 5 | 1.5 |
| Obsidian knife | 7 | 28 | 4 | 1.2 |
| Flint spear | 4 | 16 | 7 | 4.9 |
| Bronze spear | 6 | 24 | 5 | 3.5 |
| Iron spear | 8 | 32 | 4 | 2.8 |
| Sling | 2 | 8 | 13 | 7.8 |
| Leather sling | 3 | 12 | 9 | 5.4 |
| Wooden bow | 5 | 20 | 5 | 3.0 |
| Composite bow | 7 | 28 | 4 | 2.4 |

## Skills: levels and their cost

Points: seconds of useful work without the skill (a swing that did something; a recipe's time, the same one in a row less),
or `each`: for a whole thing (an animal, a fish, a new block) or the least a recipe gives. The first level is `first` points, each
next `growth` times dearer. The hours: the points as seconds of work, for building the swings of the blueprint that set so many
blocks. What a level gives, as the share of levels of the skill's most: pace (×), cheaper in stamina, the chance of one more, a stronger blow, quality points (of what is got or the ceiling of what is made), care of the tool.

| Skill | Work | Levels | first | growth | each | Points to 1 / 5 / 10 | Hours of work to 5 / 10 | At the last: pace | stamina | one more | blow | quality | care |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Forage | gather | 10 | 120 | 1.45 | — | 120 / 1443 / 10689 | 0.40 / 2.97 | ×2.00 | −40% | 60% | +0% | +30 | 50% |
| Chopping | chop | 10 | 120 | 1.45 | — | 120 / 1443 / 10689 | 0.40 / 2.97 | ×2.00 | −40% | 50% | +0% | +30 | 50% |
| Digging | dig | 10 | 120 | 1.45 | — | 120 / 1443 / 10689 | 0.40 / 2.97 | ×2.00 | −40% | 40% | +0% | +30 | 50% |
| Craftsmanship | craft | 10 | 120 | 1.45 | — | 120 / 1443 / 10689 | 0.40 / 2.97 | ×2.00 | −0% | 0% | +0% | +50 | 50% |
| Smithing | smith | 10 | 30 | 1.45 | 12.0 | 30 / 361 / 2672 | 0.10 / 0.74 | ×2.00 | −0% | 0% | +0% | +50 | 50% |
| Building | build | 10 | 120 | 1.45 | 1.0 | 120 / 1443 / 10689 | 0.12 / 0.89 | ×2.00 | −40% | 0% | +0% | +0 | 50% |
| Cook | cook | 10 | 120 | 1.45 | 12.0 | 120 / 1443 / 10689 | 0.40 / 2.97 | ×2.00 | −0% | 60% | +0% | +30 | 50% |
| Herbalism | heal | 10 | 120 | 1.45 | 8.0 | 120 / 1443 / 10689 | 0.40 / 2.97 | ×2.00 | −0% | 30% | +0% | +30 | 0% |
| Hunt | hunt | 10 | 120 | 1.45 | 30.0 | 120 / 1443 / 10689 | 0.40 / 2.97 | ×2.00 | −40% | 60% | +50% | +30 | 50% |
| Fishing | fish | 10 | 120 | 1.45 | 20.0 | 120 / 1443 / 10689 | 0.40 / 2.97 | ×1.50 | −0% | 50% | +0% | +30 | 50% |
| Swim | swim | 10 | 120 | 1.45 | — | 120 / 1443 / 10689 | 0.40 / 2.97 | ×2.00 | −40% | 0% | +0% | +0 | 0% |
| Farm | farm | 10 | 120 | 1.45 | — | 120 / 1443 / 10689 | 0.40 / 2.97 | ×2.00 | −40% | 60% | +0% | +30 | 50% |
| Physique | endure | 10 | 120 | 1.45 | 4.0 | 120 / 1443 / 10689 | 0.40 / 2.97 | ×1.00 | −0% | 0% | +0% | +0 | 0% |

### The curve of one skill (Chopping)

| Level | Points in all | Minutes of work | Pace | Stamina a swing | Chance of one more | Care |
|---|---|---|---|---|---|---|
| 0 | 0 | 0 | ×1.00 | 100% | 0% | 0% |
| 1 | 120 | 2 | ×1.10 | 96% | 5% | 5% |
| 2 | 294 | 5 | ×1.20 | 92% | 10% | 10% |
| 3 | 546 | 9 | ×1.30 | 88% | 15% | 15% |
| 4 | 912 | 15 | ×1.40 | 84% | 20% | 20% |
| 5 | 1443 | 24 | ×1.50 | 80% | 25% | 25% |
| 6 | 2212 | 37 | ×1.60 | 76% | 30% | 30% |
| 7 | 3327 | 55 | ×1.70 | 72% | 35% | 35% |
| 8 | 4944 | 82 | ×1.80 | 68% | 40% | 40% |
| 9 | 7289 | 121 | ×1.90 | 64% | 45% | 45% |
| 10 | 10689 | 178 | ×2.00 | 60% | 50% | 50% |

## Mastery of a kind of thing

A thing made gives its kind a point and 0.25 more for each level its recipe asks for; the same thing again gives less, as it gives
the skill of the work (down to 20%). Counted here for things made in turn, none of the last 4 again.

| Kind | Role | Recipes | Their levels | Things to hallmarks 1 / 2 / 3 / 4 / 5: the simplest | the hardest |
|---|---|---|---|---|---|
| Tools | tools | 63 | 0–9 | 5 / 13 / 25 / 44 / 73 | 2 / 4 / 8 / 14 / 23 |
| Weapons | arms | 15 | 0–9 | 5 / 13 / 25 / 44 / 73 | 2 / 4 / 8 / 14 / 23 |
| Clothes | clothes | 38 | 0–7 | 5 / 13 / 25 / 44 / 73 | 2 / 5 / 10 / 16 / 27 |
| Ornaments | ornaments | 20 | 0–10 | 5 / 13 / 25 / 44 / 73 | 2 / 4 / 8 / 13 / 21 |
| Furniture | furniture | 49 | 0–10 | 5 / 13 / 25 / 44 / 73 | 2 / 4 / 8 / 13 / 21 |

What a hallmark gives a thing of the best materials at the last level of the work's skill (100 without a hallmark; past 100 a masterpiece,
which swings no faster than one of 100, ×1.15):

| Hallmark | Better by | Quality | Lasts, warms |
|---|---|---|---|
| — | +0 | 100 | ×1.50 |
| 1 | +4 | 104 | ×1.54 |
| 2 | +8 | 108 | ×1.58 |
| 3 | +12 | 112 | ×1.62 |
| 4 | +16 | 116 | ×1.66 |
| 5 | +20 | 120 | ×1.70 |

## Stamina of work without a break

Rest 12/s, while working (1.0 s after a paid swing) 7/s. Spent a second = the swing's cost × the skill's share /
the swing's time; work that spends less than the rest gives does not tire at all («∞»). Seconds to zero: from a full 100. A better
tool does more a swing, it does not spend less: the cost of one tree or cell falls with the tool (fewer blows) and the skill (a cheaper swing).

| Work | Tool | Swing cost S0 / S10 | Blow, s | Spent a s S0 / S10 | Seconds to zero S0 / S10 |
|---|---|---|---|---|---|
| chop | Stone axe | 5.0 / 3.0 | 0.60 | 1.1 / 2.8 | 88 / 36 |
| chop | Copper axe | 5.0 / 3.0 | 0.50 | 2.8 / 4.8 | 36 / 21 |
| chop | Bronze axe | 5.0 / 3.0 | 0.45 | 3.9 / 6.1 | 26 / 16 |
| chop | Iron axe | 5.0 / 3.0 | 0.40 | 5.3 / 7.8 | 19 / 13 |
| chop | Steel axe | 5.0 / 3.0 | 0.36 | 6.7 / 9.5 | 15 / 11 |
| dig | Hands | 3.0 / 1.8 | 0.90 | -3.9 / -3.2 | ∞ / ∞ |
| dig | Wooden pickaxe | 3.0 / 1.8 | 1.20 | -4.7 / -4.2 | ∞ / ∞ |
| dig | Stone pickaxe | 3.0 / 1.8 | 0.83 | -3.6 / -2.8 | ∞ / ∞ |
| dig | Copper pickaxe | 3.0 / 1.8 | 0.45 | -0.5 / 0.8 | ∞ / 125 |
| dig | Bronze pickaxe | 3.0 / 1.8 | 0.40 | 0.3 / 1.8 | 333 / 56 |
| dig | Iron pickaxe | 3.0 / 1.8 | 0.36 | 1.1 / 2.8 | 88 / 36 |
| dig | Steel pickaxe | 3.0 / 1.8 | 0.32 | 2.2 / 4.0 | 46 / 25 |
| swing | Hands | 0.5 / 0.3 | 0.45 | -6.1 / -5.9 | ∞ / ∞ |
| swing | Wooden sword | 0.5 / 0.3 | 0.40 | -5.9 / -5.7 | ∞ / ∞ |
| swing | Stone sword | 0.5 / 0.3 | 0.40 | -5.9 / -5.7 | ∞ / ∞ |
| swing | Copper sword | 0.5 / 0.3 | 0.33 | -5.7 / -5.4 | ∞ / ∞ |
| swing | Bronze sword | 0.5 / 0.3 | 0.30 | -5.5 / -5.2 | ∞ / ∞ |
| swing | Iron sword | 0.5 / 0.3 | 0.28 | -5.4 / -5.1 | ∞ / ∞ |
| swing | Steel sword | 0.5 / 0.3 | 0.26 | -5.3 / -4.9 | ∞ / ∞ |
| swing | Obsidian sword | 0.5 / 0.3 | 0.26 | -5.3 / -4.9 | ∞ / ∞ |

## A tool's cost against its life

The first recipe of each tool: what it takes, where and how many seconds; depth: steps of making from the start (the graph);
blows a thing of the recipe: durability / the number of things taken (how much work each thing of the recipe buys).

| Item | The recipe takes | Station | Time, s | Depth | Durability | Blows a thing of the recipe | Mended |
|---|---|---|---|---|---|---|---|
| Stone axe | Flint ×1, Branch ×2, Cord ×1 | Workbench | 5 | 3 | 360 | 90 | Flint ×1, Cord ×1 |
| Copper axe | Copper ingot ×2, Planks ×1 | Workbench | 6 | 7 | 900 | 300 | Copper ingot ×1 |
| Bronze axe | Bronze ingot ×2, Planks ×1 | Workbench | 6 | 10 | 1500 | 500 | Bronze ingot ×1 |
| Iron axe | Iron ingot ×2, Planks ×1 | Anvil | 6 | 14 | 2400 | 800 | Iron ingot ×1 |
| Steel axe | Steel ingot ×2, Planks ×1 | Anvil | 6 | 14 | 3600 | 1200 | Steel ingot ×1 |
| Ivory-handled axe | Steel ingot ×2, Mammoth tusk ×1 | Anvil | 6 | 15 | 7200 | 2400 | Steel ingot ×1 |
| Wooden pickaxe | Branch ×3, Cord ×1 | hands | 4 | 2 | 90 | 22 | Branch ×1 |
| Stone pickaxe | Flint ×2, Branch ×2, Cord ×1 | Workbench | 6 | 3 | 450 | 90 | Flint ×1, Cord ×1 |
| Copper pickaxe | Copper ingot ×3, Planks ×1 | Workbench | 7 | 7 | 1050 | 262 | Copper ingot ×1 |
| Bronze pickaxe | Bronze ingot ×3, Planks ×1 | Workbench | 7 | 10 | 1650 | 412 | Bronze ingot ×1 |
| Iron pickaxe | Iron ingot ×3, Planks ×1 | Anvil | 7 | 14 | 2400 | 600 | Iron ingot ×1 |
| Steel pickaxe | Steel ingot ×3, Planks ×1 | Anvil | 7 | 14 | 3600 | 900 | Steel ingot ×1 |
| Ivory-handled pickaxe | Steel ingot ×3, Mammoth tusk ×1 | Anvil | 7 | 15 | 7200 | 1800 | Steel ingot ×1 |
| Wooden shovel | Planks ×2, Branch ×1 | Workbench | 5 | 5 | 300 | 100 | Planks ×1 |
| Copper shovel | Copper ingot ×2, Planks ×1 | Workbench | 6 | 7 | 900 | 300 | Copper ingot ×1 |
| Bronze shovel | Bronze ingot ×2, Planks ×1 | Workbench | 6 | 10 | 1500 | 500 | Bronze ingot ×1 |
| Iron shovel | Iron ingot ×2, Planks ×1 | Anvil | 6 | 14 | 2400 | 800 | Iron ingot ×1 |
| Steel shovel | Steel ingot ×2, Planks ×1 | Anvil | 6 | 14 | 3600 | 1200 | Steel ingot ×1 |
| Ivory-handled shovel | Steel ingot ×2, Mammoth tusk ×1 | Anvil | 6 | 15 | 7200 | 2400 | Steel ingot ×1 |
| Wooden scythe | Branch ×3, Cord ×2 | hands | 4 | 2 | 120 | 24 | Branch ×1 |
| Stone scythe | Flint ×2, Branch ×2, Cord ×2 | Workbench | 6 | 3 | 450 | 75 | Flint ×1, Cord ×1 |
| Copper scythe | Copper ingot ×2, Planks ×2 | Workbench | 7 | 7 | 900 | 225 | Copper ingot ×1 |
| Bronze scythe | Bronze ingot ×2, Planks ×2 | Workbench | 7 | 10 | 1500 | 375 | Bronze ingot ×1 |
| Iron scythe | Iron ingot ×2, Planks ×2 | Anvil | 7 | 14 | 2400 | 600 | Iron ingot ×1 |
| Steel scythe | Steel ingot ×2, Planks ×2 | Anvil | 7 | 14 | 3600 | 900 | Steel ingot ×1 |
| Stone sickle | Flint ×2, Branch ×1, Cord ×1 | hands | 4 | 2 | 360 | 90 | Flint ×1, Cord ×1 |
| Copper sickle | Copper ingot ×1, Branch ×1 | Workbench | 5 | 7 | 900 | 450 | Copper ingot ×1 |
| Iron sickle | Iron ingot ×1, Branch ×1 | Anvil | 5 | 14 | 2400 | 1200 | Iron ingot ×1 |
| Stone hoe | Flint ×1, Branch ×1, Cord ×1 | hands | 4 | 2 | 360 | 120 | Flint ×1, Cord ×1 |
| Copper hoe | Copper ingot ×1, Planks ×1 | Workbench | 5 | 7 | 900 | 450 | Copper ingot ×1 |
| Iron hoe | Iron ingot ×1, Planks ×1 | Anvil | 5 | 14 | 2400 | 1200 | Iron ingot ×1 |
| Wooden sword | Branch ×2, Cord ×1 | hands | 5 | 2 | 240 | 80 | Branch ×1 |
| Stone sword | Flint ×2, Branch ×1, Cord ×1 | Workbench | 5 | 3 | 360 | 90 | Flint ×1, Cord ×1 |
| Copper sword | Copper ingot ×2, Planks ×1 | Workbench | 6 | 7 | 900 | 300 | Copper ingot ×1 |
| Bronze sword | Bronze ingot ×2, Planks ×1 | Workbench | 6 | 10 | 1500 | 500 | Bronze ingot ×1 |
| Iron sword | Iron ingot ×2, Planks ×1 | Anvil | 6 | 14 | 2400 | 800 | Iron ingot ×1 |
| Steel sword | Steel ingot ×2, Planks ×1 | Anvil | 6 | 14 | 3600 | 1200 | Steel ingot ×1 |
| Ivory-handled sword | Steel ingot ×2, Mammoth tusk ×1 | Anvil | 6 | 15 | 7200 | 2400 | Steel ingot ×1 |
| Obsidian sword | Obsidian ×4, Planks ×1, Cord ×1 | Workbench | 6 | 15 | 240 | 40 | Obsidian ×2 |
| Flint knife | Flint ×1, Branch ×1, Cord ×1 | hands | 4 | 2 | 360 | 120 | Flint ×1 |
| Copper knife | Copper ingot ×1, Planks ×1 | Workbench | 5 | 7 | 750 | 375 | Copper ingot ×1 |
| Bronze knife | Bronze ingot ×1, Planks ×1 | Workbench | 5 | 10 | 1200 | 600 | Bronze ingot ×1 |
| Iron knife | Iron ingot ×1, Planks ×1 | Anvil | 5 | 14 | 2400 | 1200 | Iron ingot ×1 |
| Steel knife | Steel ingot ×1, Planks ×1 | Anvil | 5 | 14 | 3600 | 1800 | Steel ingot ×1 |
| Ivory-handled knife | Steel ingot ×1, Mammoth tusk ×1 | Anvil | 5 | 15 | 7200 | 3600 | Steel ingot ×1 |
| Sky iron knife | Meteoric iron ×3, Planks ×1 | Anvil | 8 | 15 | 7200 | 1800 | Meteoric iron ×1 |
| Obsidian knife | Obsidian ×1, Branch ×1, Cord ×1 | Workbench | 5 | 15 | 240 | 80 | Obsidian ×1 |
| Flint spear | Branch ×2, Flint ×1, Cord ×1 | hands | 5 | 2 | 120 | 30 | Flint ×1 |
| Bronze spear | Bronze ingot ×1, Planks ×1 | Workbench | 5 | 10 | 360 | 180 | Bronze ingot ×1 |
| Iron spear | Iron ingot ×1, Planks ×1 | Anvil | 5 | 14 | 750 | 375 | Iron ingot ×1 |
| Sling | Cord ×2, Fiber ×2 | hands | 4 | 2 | 450 | 112 | Cord ×1 |
| Leather sling | Leather ×1, Cord ×1 | hands | 5 | 5 | 900 | 450 | Leather ×1 |
| Wooden bow | Planks ×1, Cord ×2 | Workbench | 6 | 5 | 750 | 250 | Cord ×1 |
| Composite bow | Wooden bow ×1, Bone ×2, Bone glue ×1, Leather ×1 | Workbench | 10 | 9 | 1350 | 270 | Bone glue ×1 |
| Fishing rod | Branch ×2, Cord ×2, Flint ×1 | hands | 4 | 2 | 240 | 48 | Cord ×1 |
| Winter rod | Branch ×1, Cord ×2, Flint ×1 | hands | 4 | 2 | 240 | 60 | Cord ×1 |
| Fish spear | Branch ×2, Bone ×3, Cord ×2 | hands | 6 | 2 | 240 | 34 | Bone ×1 |

## The price of a step

Minutes of the work itself: from bare hands to a set of tools of each metal (axe, pickaxe, shovel, scythe, sword), step after step, and from
the copper step to the ready blueprint «House with windows». Walking, searching, carrying, eating and resting are not counted, nor the
stations' fuel; how it is worked out: `tools/balance_steps.gd`.

- The recipes alone: what the things take, as if every recipe were open.
- With the levels: the work for the levels the recipes ask for is done on the way too. A recipe repeated teaches less
  (×0.85 each time, down to ×0.2) until other recipes come between: after every 10 of it here, or never («in a row»).
- In stations: what a kiln, a forge, a bloomery or a rack does by itself with nobody by it, the minutes one slot of it is busy when
  filled full each time (it has 6 at once). No work of the player's, so it is not counted in all.
- Raw things: all that is used up; a bag carries 40 kg. Tools worn out: in whole tools; a worn one is made again, which is counted.

| Step | Counted | Gathering | Crafting | In stations | Building | In all, min | From the start | Raw things, kg (bags) | Tools worn out |
|---|---|---|---|---|---|---|---|---|---|
| Stone tools | the recipes alone | 0.7 | 0.8 | 0.0 | 0.0 | 1.6 | 1.6 | 13 (0.3) | shovels 0.1 |
| Copper | the recipes alone | 0.9 | 1.0 | 8.8 | 0.0 | 1.9 | 3.4 | 162 (4.0) | pickaxes 0.1, shovels 0.1 |
| Copper | with the levels, other work between | 7.0 | 7.8 | 13.1 | 0.0 | 14.9 | 16.4 | 973 (24) | axes 1.7, pickaxes 0.1, shovels 0.1 |
| Copper | with the levels, in a row | 14.8 | 18.5 | 23.1 | 0.0 | 33.3 | 34.8 | 2245 (56) | axes 3.8, pickaxes 0.2, shovels 0.1 |
| Bronze | the recipes alone | 0.6 | 0.8 | 14.0 | 0.0 | 1.4 | 4.8 | 172 (4.3) | — |
| Bronze | with the levels, other work between | 0.8 | 0.5 | 17.9 | 0.0 | 1.3 | 17.7 | 227 (5.7) | pickaxes 0.1 |
| Bronze | with the levels, in a row | 1.4 | 0.5 | 30.9 | 0.0 | 1.9 | 36.8 | 437 (11) | axes 0.1, pickaxes 0.1 |
| Iron | the recipes alone | 0.5 | 0.7 | 13.7 | 0.0 | 1.2 | 6.0 | 149 (3.7) | — |
| Iron | with the levels, other work between | 1.2 | 0.5 | 31.2 | 0.0 | 1.7 | 19.4 | 464 (12) | pickaxes 0.1 |
| Iron | with the levels, in a row | 2.1 | 0.5 | 60.1 | 0.0 | 2.7 | 39.5 | 954 (24) | axes 0.1, pickaxes 0.1 |
| Steel | the recipes alone | 0.2 | 0.5 | 15.6 | 0.0 | 0.7 | 6.6 | 106 (2.6) | — |
| Steel | with the levels, other work between | 1.9 | 0.3 | 59.8 | 0.0 | 2.2 | 21.6 | 956 (24) | pickaxes 0.1 |
| Steel | with the levels, in a row | 4.2 | 0.3 | 138.3 | 0.0 | 4.5 | 44.0 | 2431 (61) | axes 0.1, pickaxes 0.2 |
| House with windows | the recipes alone | 2.3 | 5.4 | 22.4 | 0.9 | 8.6 | 12.0 | 637 (16) | axes 0.2, pickaxes 0.1, shovels 0.1 |
| House with windows | with the levels, other work between | 7.2 | 2.8 | 20.4 | 6.4 | 16.4 | 32.8 | 2561 (64) | axes 0.3, pickaxes 0.1, shovels 1.5 |
| House with windows | with the levels, in a row | 5.8 | 2.8 | 47.4 | 6.4 | 15.1 | 49.9 | 2831 (71) | axes 0.1, pickaxes 0.1, shovels 1.5 |

### What the levels ask for on the way

The work done only to open a level, before the step can go on; what it gives is kept and used where it can be.

| Step | Level | Repeated for it | Times, other work between | Times in a row |
|---|---|---|---|---|
| Copper | Chopping 1 | Blows of an axe at a tree | 192 | 192 |
| Copper | Craftsmanship 2 | Planks | 150 | 374 |
| Copper | Smithing 3 | Copper ingot | 21 | 41 |
| Bronze | Smithing 5 | Copper ingot | 23 | 51 |
| Iron | Smithing 7 | Copper ingot | 44 | 109 |
| Steel | Smithing 9 | Copper ingot | 115 | 312 |
| House with windows | Chopping 3 | Blows of an axe at a tree | 320 | 0 |
| House with windows | Digging 1 | Blows of a pickaxe at stone | 54 | 0 |
| House with windows | Building 5 | New blocks by the blueprint | 1443 | 1443 |
| House with windows | Craftsmanship 3 | Charcoal | 5 | 59 |

## Building: blocks to a level

A block, a road, a fence or a thing set where none stood before gives 1.0 point, by the blueprint and by hand alike. The lower ready
blueprints: the blocks and things of all those opened below the level, each built once. The recipes of the trade teach it by their
time: making roof tiles once (4 s) is worth 4 blocks, less when repeated.

| Level | Points in all | Blocks | In the lower ready blueprints | Opens |
|---|---|---|---|---|
| 0 | 0 | 0 | 0 | Wattle shelter, Woodshed, Stepping-stone ford, Wattle fence, Fenced garden |
| 1 | 120 | 120 | 163 | Dugout, Canopy, Footbridge, Path with a kerb, whitewashed stone, door 2×2, door 2×3, gate 3×3, hatch 2×2, deck boards |
| 2 | 294 | 294 | 441 | Log cabin, Shed, Well with a roof, Palisade, Flower bed with benches, setts, plank coop, frame hive, roof tiles, green roof tiles |
| 3 | 546 | 547 | 832 | Whitewashed hut, Cellar, Pier, Log gate, Steps up a slope, window, window 1×2, window 2×1, window 2×2, window 3×2 |
| 4 | 912 | 913 | 1498 | Timber-framed house, Smithy, Boathouse, Watchtower, Market stalls |
| 5 | 1443 | 1443 | 2433 | House with windows, Bakery, Railed bridge, Bell tower, Gazebo |
| 6 | 2212 | 2212 | 3754 | Brick house, Glasshouse, Fisher's hut on piles, Stone wall with towers, Street with lanterns |
| 7 | 3327 | 3328 | 4675 | Inn, Barn, Stone arch bridge, Round tower |
| 8 | 4944 | 4945 | 6712 | Two-storey terem, Pottery, Covered bridge, Barracks, Church |
| 9 | 7289 | 7290 | 9316 | Shop, Lighthouse, Feasting hall |
| 10 | 10689 | 10690 | 11021 | Keep, Embankment, Town gate, Square with a well |

## Ready blueprints: what a building takes

All a blueprint is built of (walls, roof, doors, windows, hearth, lights; not the furniture), made from raw things with the stations
standing, copper tools (a better one where copper does not take the ore) and no skill. The columns as in «The price of a step».

| Blueprint | Level | Blocks and things | Raw things, kg (bags) | Gathering | Crafting | In stations | Building | In all, min |
|---|---|---|---|---|---|---|---|---|
| Stepping-stone ford | 0 | 18 | 36 (0.9) | 0.1 | 0.0 | 0.0 | 0.1 | 0.2 |
| Fenced garden | 0 | 18 | 11 (0.3) | 0.2 | 0.8 | 0.0 | 0.1 | 1.1 |
| Wattle shelter | 0 | 30 | 36 (0.9) | 0.4 | 1.5 | 0.0 | 0.1 | 2.1 |
| Wattle fence | 0 | 24 | 74 (1.9) | 0.4 | 0.6 | 0.0 | 0.1 | 1.1 |
| Woodshed | 0 | 73 | 103 (2.6) | 1.2 | 3.5 | 0.0 | 0.4 | 5.0 |
| Canopy | 1 | 58 | 215 (5.4) | 1.0 | 0.8 | 0.0 | 0.3 | 2.0 |
| Dugout | 1 | 172 | 384 (9.6) | 1.5 | 3.1 | 0.0 | 0.9 | 5.5 |
| Footbridge | 1 | 24 | 75 (1.9) | 0.3 | 0.5 | 0.0 | 0.1 | 0.9 |
| Path with a kerb | 1 | 24 | 42 (1.1) | 0.1 | 0.0 | 0.0 | 0.1 | 0.2 |
| Log cabin | 2 | 144 | 356 (8.9) | 1.5 | 5.9 | 1.4 | 0.7 | 8.1 |
| Flower bed with benches | 2 | 27 | 103 (2.6) | 0.4 | 0.3 | 4.4 | 0.1 | 0.8 |
| Palisade | 2 | 38 | 165 (4.1) | 0.7 | 1.4 | 0.0 | 0.2 | 2.3 |
| Shed | 2 | 121 | 319 (8.0) | 1.4 | 4.6 | 0.0 | 0.6 | 6.6 |
| Well with a roof | 2 | 61 | 255 (6.4) | 1.1 | 2.2 | 0.0 | 0.3 | 3.6 |
| Cellar | 3 | 123 | 438 (11) | 1.7 | 6.7 | 1.4 | 0.6 | 8.9 |
| Log gate | 3 | 131 | 385 (9.6) | 1.8 | 4.7 | 0.0 | 0.7 | 7.1 |
| Whitewashed hut | 3 | 335 | 1076 (27) | 5.7 | 8.0 | 68.8 | 1.7 | 15.4 |
| Pier | 3 | 37 | 146 (3.6) | 0.6 | 0.8 | 2.5 | 0.2 | 1.7 |
| Steps up a slope | 3 | 40 | 160 (4.0) | 0.6 | 2.7 | 0.0 | 0.2 | 3.5 |
| Boathouse | 4 | 180 | 448 (11) | 1.9 | 7.5 | 1.4 | 0.9 | 10.3 |
| Smithy | 4 | 119 | 467 (12) | 1.8 | 7.4 | 11.4 | 0.6 | 9.8 |
| Market stalls | 4 | 74 | 123 (3.1) | 0.3 | 0.3 | 12.4 | 0.4 | 1.0 |
| Timber-framed house | 4 | 484 | 1570 (39) | 5.8 | 12.5 | 91.3 | 2.4 | 20.7 |
| Watchtower | 4 | 78 | 261 (6.5) | 1.1 | 2.3 | 0.0 | 0.4 | 3.9 |
| Bakery | 5 | 406 | 1558 (39) | 5.7 | 23.7 | 66.4 | 2.0 | 31.4 |
| Bell tower | 5 | 578 | 2034 (51) | 11.2 | 38.3 | 8.1 | 2.9 | 52.3 |
| Railed bridge | 5 | 57 | 124 (3.1) | 0.6 | 1.6 | 0.0 | 0.3 | 2.5 |
| Gazebo | 5 | 76 | 184 (4.6) | 0.7 | 0.7 | 20.0 | 0.4 | 1.8 |
| House with windows | 5 | 204 | 614 (15) | 2.3 | 5.7 | 23.6 | 1.0 | 9.0 |
| Brick house | 6 | 470 | 1747 (44) | 6.3 | 24.0 | 70.9 | 2.3 | 32.7 |
| Fisher's hut on piles | 6 | 211 | 535 (13) | 2.1 | 3.9 | 17.4 | 1.1 | 7.1 |
| Glasshouse | 6 | 11 | 188 (4.7) | 0.7 | 1.6 | 14.4 | 0.1 | 2.4 |
| Stone wall with towers | 6 | 176 | 704 (18) | 2.6 | 11.7 | 0.0 | 0.9 | 15.3 |
| Street with lanterns | 6 | 53 | 242 (6.0) | 0.9 | 3.6 | 8.8 | 0.3 | 4.8 |
| Barn | 7 | 632 | 1666 (42) | 6.8 | 30.3 | 19.2 | 3.2 | 40.2 |
| Inn | 7 | 931 | 3505 (88) | 12.3 | 21.0 | 233.4 | 4.7 | 37.9 |
| Round tower | 7 | 310 | 1178 (29) | 4.5 | 20.5 | 7.2 | 1.5 | 26.5 |
| Stone arch bridge | 7 | 164 | 568 (14) | 2.1 | 10.6 | 0.0 | 0.8 | 13.6 |
| Barracks | 8 | 819 | 2297 (57) | 9.1 | 41.1 | 45.8 | 4.1 | 54.3 |
| Church | 8 | 1072 | 4971 (124) | 18.3 | 72.4 | 192.8 | 5.4 | 96.0 |
| Covered bridge | 8 | 202 | 484 (12) | 2.0 | 8.1 | 0.0 | 1.0 | 11.2 |
| Pottery | 8 | 172 | 335 (8.4) | 1.0 | 2.6 | 27.6 | 0.9 | 4.5 |
| Two-storey terem | 8 | 339 | 952 (24) | 3.6 | 6.1 | 81.9 | 1.7 | 11.4 |
| Feasting hall | 9 | 1022 | 3149 (79) | 10.2 | 19.7 | 230.2 | 5.1 | 35.0 |
| Lighthouse | 9 | 343 | 1103 (28) | 11.2 | 19.1 | 21.1 | 1.7 | 32.0 |
| Shop | 9 | 340 | 1361 (34) | 4.5 | 7.3 | 104.4 | 1.7 | 13.6 |
| Embankment | 10 | 44 | 157 (3.9) | 0.7 | 2.7 | 4.4 | 0.2 | 3.6 |
| Keep | 10 | 1203 | 5478 (137) | 20.8 | 69.0 | 117.7 | 6.0 | 95.8 |
| Square with a well | 10 | 80 | 306 (7.7) | 1.2 | 4.3 | 8.8 | 0.4 | 6.0 |
| Town gate | 10 | 1144 | 4294 (107) | 16.2 | 77.0 | 4.4 | 5.7 | 98.9 |

Not counted, as no recipe and no gathering gives it: fat ×2 (Church).

## Food against hunger

Satiety goes down by 60 a game day (40 min of real time at the usual pace of the clock, 10 times slower than the 4-minute one),
water by 70, healing 50 a day with satiety above 50. A day: how many to eat in a game day so as not to go hungry.

| Food | Satiety | Heals | Quenches | Weight | Spoils, days | A day | Satiety a kg |
|---|---|---|---|---|---|---|---|
| Cheese flatbread | 52 | 5 | 0 | 0.35 | 4.0 | 1.2 | 149 |
| Goose with apples | 48 | 8 | 0 | 0.50 | 4.0 | 1.2 | 96 |
| Mushroom omelette | 45 | 6 | 0 | 0.35 | 2.0 | 1.3 | 129 |
| Pancakes | 44 | 5 | 0 | 0.35 | 3.0 | 1.4 | 126 |
| Meat stew | 42 | 6 | 10 | 0.50 | 2.0 | 1.4 | 84 |
| Syrniki | 41 | 6 | 0 | 0.30 | 3.0 | 1.5 | 137 |
| Flatbread with roe | 36 | 6 | 0 | 0.25 | 6.0 | 1.7 | 144 |
| Fried eggs | 32 | 3 | 0 | 0.20 | 2.0 | 1.9 | 160 |
| Aged cheese | 30 | 4 | 0 | 0.40 | never | 2.0 | 75 |
| Roast meat | 30 | 5 | 5 | 0.25 | 4.0 | 2.0 | 120 |
| Milk porridge | 28 | 3 | 5 | 0.40 | 2.0 | 2.1 | 70 |
| Shellfish chowder | 26 | 4 | 10 | 0.40 | 2.0 | 2.3 | 65 |
| Smoked meat | 26 | 4 | 0 | 0.15 | never | 2.3 | 173 |
| Chocolate | 25 | 0 | 0 | 0.10 | never | 2.4 | 250 |
| Flatbread | 25 | 3 | 2 | 0.20 | never | 2.4 | 125 |
| Cheese | 24 | 2 | 0 | 0.40 | 40.0 | 2.5 | 60 |
| Fish soup | 24 | 3 | 10 | 0.40 | 2.0 | 2.5 | 60 |
| Poppy-seed roll | 22 | 2 | 0 | 0.15 | 12.0 | 2.7 | 147 |
| Puffball | 22 | 0 | 0 | 0.40 | 2.0 | 2.7 | 55 |
| Crayfish soup | 22 | 3 | 10 | 0.40 | 2.0 | 2.7 | 55 |
| Salted meat | 20 | 3 | 0 | 0.30 | 60.0 | 3.0 | 67 |
| Borscht | 20 | 3 | 8 | 0.40 | 2.0 | 3.0 | 50 |
| Cottage cheese | 18 | 2 | 0 | 0.40 | 3.0 | 3.3 | 45 |
| Jerky | 18 | 3 | 0 | 0.12 | never | 3.3 | 150 |
| Roast fish | 18 | 4 | 5 | 0.30 | 3.0 | 3.3 | 60 |
| Roast mushrooms | 18 | 3 | 4 | 0.15 | 3.0 | 3.3 | 120 |
| Honey gingerbread | 18 | 2 | 0 | 0.10 | 20.0 | 3.3 | 180 |
| Mushroom stew | 18 | 2 | 8 | 0.40 | 2.0 | 3.3 | 45 |
| Shchi | 17 | 2 | 10 | 0.40 | 2.0 | 3.5 | 43 |
| Smoked fish | 16 | 3 | 0 | 0.15 | never | 3.8 | 107 |
| Cherry jam | 16 | 2 | 0 | 0.30 | never | 3.8 | 53 |
| Pear jam | 16 | 1 | 0 | 0.30 | never | 3.8 | 53 |
| Vegetable stew | 16 | 2 | 8 | 0.40 | 2.0 | 3.8 | 40 |
| Apple jam | 15 | 1 | 0 | 0.30 | never | 4.0 | 50 |
| Raspberry jam | 15 | 2 | 0 | 0.30 | never | 4.0 | 50 |
| Roasted acorns | 15 | 2 | 2 | 0.10 | never | 4.0 | 150 |
| Cocoa with milk | 14 | 0 | 14 | 0.30 | 2.0 | 4.3 | 47 |
| Young cheese | 14 | 0 | 0 | 0.50 | 6.0 | 4.3 | 28 |
| Blueberry jam | 14 | 2 | 0 | 0.30 | never | 4.3 | 47 |
| Plum jam | 14 | 2 | 0 | 0.35 | never | 4.3 | 40 |
| Currant jam | 13 | 3 | 0 | 0.30 | never | 4.6 | 43 |
| Baked shellfish | 12 | 2 | 2 | 0.20 | 2.0 | 5.0 | 60 |
| Boiled egg | 12 | 1 | 0 | 0.06 | 6.0 | 5.0 | 200 |
| Butter | 12 | 0 | 0 | 0.20 | 20.0 | 5.0 | 60 |
| Salted fish | 12 | 2 | 0 | 0.30 | 40.0 | 5.0 | 40 |
| Cabbage | 12 | 0 | 2 | 0.80 | 30.0 | 5.0 | 15 |
| Cloudberry jam | 12 | 2 | 0 | 0.30 | never | 5.0 | 40 |
| Cranberry jam | 12 | 3 | 0 | 0.30 | never | 5.0 | 40 |
| Dried mushrooms | 12 | 0 | 0 | 0.03 | never | 5.0 | 400 |
| Honey | 12 | 2 | 0 | 0.30 | never | 5.0 | 40 |
| Pumpkin | 12 | 0 | 3 | 2.00 | 60.0 | 5.0 | 6 |
| Roasted seeds | 12 | 1 | 0 | 0.10 | never | 5.0 | 120 |
| Rose hip jam | 12 | 4 | 0 | 0.30 | never | 5.0 | 40 |
| Sour turnip | 12 | 1 | 0 | 0.20 | 120.0 | 5.0 | 60 |
| Rowan jam | 11 | 3 | 0 | 0.30 | never | 5.5 | 37 |
| Sour beet | 11 | 1 | 0 | 0.20 | 120.0 | 5.5 | 55 |
| Salted roe | 10 | 3 | 0 | 0.10 | 40.0 | 6.0 | 100 |
| Baked potato | 10 | 0 | 0 | 0.15 | 3.0 | 6.0 | 67 |
| Baked pumpkin | 10 | 1 | 0 | 0.30 | 3.0 | 6.0 | 33 |
| Pickled mushrooms | 10 | 0 | 0 | 0.20 | 60.0 | 6.0 | 50 |
| Sour carrot | 10 | 1 | 0 | 0.20 | 120.0 | 6.0 | 50 |
| Turnip | 10 | 0 | 0 | 0.20 | 24.0 | 6.0 | 50 |
| Pastila | 9 | 1 | 0 | 0.05 | never | 6.7 | 180 |
| Porcini | 9 | 0 | 0 | 0.08 | 3.0 | 6.7 | 113 |
| Sauerkraut | 9 | 1 | 3 | 0.20 | 120.0 | 6.7 | 45 |
| Catfish | 8 | 0 | 0 | 1.60 | 1.5 | 7.5 | 5 |
| Sour milk | 8 | 0 | 10 | 0.50 | 4.0 | 7.5 | 16 |
| Beet | 8 | 0 | 1 | 0.20 | 40.0 | 7.5 | 40 |
| Dried pears | 8 | 0 | 0 | 0.04 | never | 7.5 | 200 |
| Honeycomb | 8 | 1 | 0 | 0.30 | never | 7.5 | 27 |
| Hot cocoa | 8 | 0 | 15 | 0.30 | 2.0 | 7.5 | 27 |
| Mead | 8 | 0 | 12 | 0.40 | 60.0 | 7.5 | 20 |
| Berry ice | 8 | 0 | 10 | 0.40 | never | 7.5 | 20 |
| Atlantic salmon with roe | 7 | 0 | 0 | 1.30 | 1.5 | 8.6 | 5 |
| Pink salmon with roe | 7 | 0 | 0 | 0.90 | 1.5 | 8.6 | 8 |
| Sockeye with roe | 7 | 0 | 0 | 1.00 | 1.5 | 8.6 | 7 |
| Salmon | 7 | 0 | 0 | 1.00 | 1.5 | 8.6 | 7 |
| Atlantic salmon in spawning dress | 7 | 0 | 0 | 1.60 | 1.5 | 8.6 | 4 |
| Pink salmon in spawning dress | 7 | 0 | 0 | 1.00 | 1.5 | 8.6 | 7 |
| Sockeye in spawning dress | 7 | 0 | 0 | 1.20 | 1.5 | 8.6 | 6 |
| Morels | 7 | 0 | 0 | 0.05 | 2.0 | 8.6 | 140 |
| Pear | 7 | 0 | 0 | 0.18 | 6.0 | 8.6 | 39 |
| Dried seaweed | 7 | 0 | 0 | 0.05 | never | 8.6 | 140 |
| Burbot | 6 | 0 | 0 | 1.00 | 1.5 | 10.0 | 6 |
| Cod | 6 | 0 | 0 | 0.90 | 1.5 | 10.0 | 7 |
| Milk | 6 | 0 | 14 | 0.50 | 2.0 | 10.0 | 12 |
| Pike | 6 | 0 | 0 | 1.20 | 1.5 | 10.0 | 5 |
| Raw meat | 6 | 0 | 0 | 0.30 | 2.0 | 10.0 | 20 |
| Apple | 6 | 0 | 0 | 0.15 | 8.0 | 10.0 | 40 |
| Beer | 6 | 0 | 12 | 0.40 | 30.0 | 10.0 | 15 |
| Carrot | 6 | 0 | 1 | 0.10 | 16.0 | 10.0 | 60 |
| Chanterelles | 6 | 0 | 0 | 0.04 | 3.0 | 10.0 | 150 |
| Coconut | 6 | 0 | 0 | 0.60 | never | 10.0 | 10 |
| Dried berries | 6 | 0 | 0 | 0.03 | never | 10.0 | 200 |
| Parrotfish | 5 | 0 | 0 | 0.70 | 1.5 | 12.0 | 7 |
| Red roe | 5 | 0 | 0 | 0.10 | 1.5 | 12.0 | 50 |
| Tench | 5 | 0 | 0 | 0.60 | 1.5 | 12.0 | 8 |
| Banana | 5 | 0 | 0 | 0.15 | 4.0 | 12.0 | 33 |
| Honey fungus | 5 | 0 | 0 | 0.05 | 2.0 | 12.0 | 100 |
| Mushroom | 5 | 0 | 0 | 0.05 | 2.0 | 12.0 | 100 |
| Prunes | 5 | 1 | 0 | 0.03 | never | 12.0 | 167 |
| Boiled crayfish | 5 | 1 | 1 | 0.10 | 2.0 | 12.0 | 50 |
| Egg | 4 | 0 | 0 | 0.06 | 30.0 | 15.0 | 67 |
| Perch | 4 | 0 | 0 | 0.50 | 1.5 | 15.0 | 8 |
| Blueberry | 4 | 0 | 0 | 0.10 | 3.0 | 15.0 | 40 |
| Cider | 4 | 0 | 12 | 0.40 | 40.0 | 15.0 | 10 |
| Frosted cranberries | 4 | 0 | 0 | 0.05 | 12.0 | 15.0 | 80 |
| Potato | 4 | 0 | 0 | 0.15 | 60.0 | 15.0 | 27 |
| Raspberry | 4 | 0 | 0 | 0.10 | 2.0 | 15.0 | 40 |
| Frosted rose hips | 4 | 0 | 0 | 0.05 | 10.0 | 15.0 | 80 |
| Frosted rowan | 4 | 0 | 0 | 0.05 | 8.0 | 15.0 | 80 |
| Frosted guelder rose | 4 | 0 | 0 | 0.05 | 11.0 | 15.0 | 80 |
| Clam | 3 | 0 | 0 | 0.12 | 1.5 | 20.0 | 25 |
| Pearl mussel | 3 | 0 | 0 | 0.15 | 1.5 | 20.0 | 20 |
| Roach | 3 | 0 | 0 | 0.30 | 1.5 | 20.0 | 10 |
| Prickly pear fruit | 3 | 0 | 0 | 0.10 | 6.0 | 20.0 | 30 |
| Kvass | 3 | 0 | 15 | 0.40 | 6.0 | 20.0 | 8 |
| Onion | 3 | 0 | 1 | 0.10 | 60.0 | 20.0 | 30 |
| Plums | 3 | 0 | 0 | 0.06 | 5.0 | 20.0 | 50 |
| Cloudberry | 3 | 0 | 0 | 0.05 | 30.0 | 20.0 | 60 |
| Seaweed | 3 | 0 | 0 | 0.15 | 2.0 | 20.0 | 20 |
| Apple juice | 2 | 0 | 10 | 0.40 | 2.0 | 30.0 | 5 |
| Cherries | 2 | 0 | 0 | 0.10 | 4.0 | 30.0 | 20 |
| Cranberry | 2 | 0 | 0 | 0.05 | 6.0 | 30.0 | 40 |
| Currant | 2 | 0 | 0 | 0.10 | 5.0 | 30.0 | 20 |
| Glowing mushroom | 2 | 0 | 0 | 0.05 | 2.0 | 30.0 | 40 |
| Peas | 2 | 0 | 0 | 0.02 | never | 30.0 | 100 |
| Rose hip | 2 | 0 | 0 | 0.05 | 5.0 | 30.0 | 40 |
| Rowan | 2 | 0 | 0 | 0.05 | 4.0 | 30.0 | 40 |
| Fly agaric | 1 | 0 | 0 | 0.06 | 2.0 | 60.0 | 17 |
| Sunflower seeds | 1 | 0 | 0 | 0.01 | never | 60.0 | 100 |
| Guelder rose berries | 1 | 0 | 0 | 0.05 | 6.0 | 60.0 | 20 |

