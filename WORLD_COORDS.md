# WORLD_COORDS.md — координатный справочник мира Guild RPG (карта v2, 26 зон)

**Система координат.** Тайловые клетки `(x, y)`, начало — левый верхний угол зоны, X вправо, Y вниз. Тайл 32×32 px; центр клетки = `(x*32+16, y*32+16)`. Координаты внутри каждой зоны свои.

**Источники (факт кода):** `gemini/map_layout_biomes_gemini.gd` (MapLayout: ZONE_SIZES / ROAD_RECTS / OBJECTS / BIOME_MONSTERS), `scripts/data.gd` (GuildData.DEPOSITS — реальные узлы добычи), `scripts/main.gd` (PORTAL_LINKS, LAYOUT_KEYS, ZONE_TITLES). Файл сгенерирован `tools/gen_world_coords.gd` — руками не править.

**Факты строителя.** Узлы добычи игра берёт только из DEPOSITS. Клетки `dig_stone` — копаемый камень: стена до разбития киркой нужного слоя (система Mining; слой считается по клетке). Здания занимают прямоугольник от якоря: guild_house 8×6, дома 5×5.

**Цепочки зон.** Восток: village → forest → forest_2 → forest_3 → hound_forest → ash_approach → ash_wastes → gloam_approach → gloam_grove → abyss_approach → abyss_rift (перевалы — без монстров, вход по воротам ZoneGateSystem: ранг/квест/предмет). Север: village → north_forest_1 → north_forest_2 → mine → mine_depths → mine_depth_3 → mine_depth_4 → mine_depth_5. Буферные леса (forest, forest_2, forest_3, north_forest_1, north_forest_2) — без монстров.

## Перевал Бездны — зона `abyss_approach` (ключ карты `abyss_approach`), размер 96×72

- Биом: монстров нет
- Порталы и двери: `portal_gloam_grove` (0,35) → gloam_grove (93,35); `portal_abyss_rift` (95,35) → abyss_rift (2,35)
- Дорог/полов (ROAD_RECTS): 2 прямоугольников

## Разлом Бездны — зона `abyss_rift` (ключ карты `abyss_rift`), размер 96×72

- Биом: abyss_reaver
- Порталы и двери: `portal_gloam_grove` (0,35) → abyss_approach (93,35)
- Спавны монстров: abyss_reaver ×7
- Месторождения (DEPOSITS): gold_ore_node ×2, crystal_node ×3
- Дорог/полов (ROAD_RECTS): 11 прямоугольников

## Дом Анны — зона `anna_house` (ключ карты `anna_house_interior`), размер 18×14

- Биом: монстров нет
- Порталы и двери: `door_exit` (8,13) → village (62,51)
- Посты NPC: anna (2,2)
- Дорог/полов (ROAD_RECTS): 0 прямоугольников

## Пепельный перевал — зона `ash_approach` (ключ карты `ash_approach`), размер 96×72

- Биом: монстров нет
- Порталы и двери: `portal_hound_forest` (0,35) → hound_forest (93,35); `portal_ash_wastes` (95,35) → ash_wastes (2,35)
- Дорог/полов (ROAD_RECTS): 2 прямоугольников

## Пепельные пустоши — зона `ash_wastes` (ключ карты `ash_wastes`), размер 96×72

- Биом: ash_crawler
- Порталы и двери: `portal_hound_forest` (0,35) → ash_approach (93,35); `portal_gloam_grove` (95,35) → gloam_approach (2,35)
- Спавны монстров: ash_crawler ×9
- Месторождения (DEPOSITS): stone_node ×6, ore_rock ×2, herb_node ×5
- Дорог/полов (ROAD_RECTS): 6 прямоугольников

## Дом Бориса — зона `boris_house` (ключ карты `boris_house_interior`), размер 18×14

- Биом: монстров нет
- Порталы и двери: `door_exit` (8,13) → village (34,20)
- Посты NPC: boris (2,2)
- Дорог/полов (ROAD_RECTS): 0 прямоугольников

## Дом старосты — зона `elder_house` (ключ карты `elder_house_interior`), размер 18×14

- Биом: монстров нет
- Порталы и двери: `door_exit` (8,13) → village (76,58)
- Посты NPC: elder (2,2)
- Дорог/полов (ROAD_RECTS): 0 прямоугольников

## Опушка Осколья — зона `forest` (ключ карты `forest`), размер 96×72

- Биом: shadow_hound
- Порталы и двери: `portal_village` (0,35) → village (93,36); `portal_forest_2` (95,35) → forest_2 (2,35)
- Месторождения (DEPOSITS): herb_node ×6, berry_node ×6
- Дорог/полов (ROAD_RECTS): 8 прямоугольников

## Тихая дубрава — зона `forest_2` (ключ карты `forest_2`), размер 96×72

- Биом: монстров нет
- Порталы и двери: `portal_forest` (0,35) → forest (93,35); `portal_forest_3` (95,35) → forest_3 (2,35)
- Месторождения (DEPOSITS): berry_node ×6, herb_node ×6
- Дорог/полов (ROAD_RECTS): 8 прямоугольников

## Дальний бор — зона `forest_3` (ключ карты `forest_3`), размер 96×72

- Биом: монстров нет
- Порталы и двери: `portal_forest_2` (0,35) → forest_2 (93,35); `portal_hound_forest` (95,35) → hound_forest (2,35)
- Месторождения (DEPOSITS): herb_node ×6, berry_node ×6
- Дорог/полов (ROAD_RECTS): 9 прямоугольников

## Сумеречный перевал — зона `gloam_approach` (ключ карты `gloam_approach`), размер 96×72

- Биом: монстров нет
- Порталы и двери: `portal_ash_wastes` (0,35) → ash_wastes (93,35); `portal_gloam_grove` (95,35) → gloam_grove (2,35)
- Дорог/полов (ROAD_RECTS): 2 прямоугольников

## Сумеречная роща — зона `gloam_grove` (ключ карты `gloam_grove`), размер 96×72

- Биом: gloam_stalker
- Порталы и двери: `portal_ash_wastes` (0,35) → gloam_approach (93,35); `portal_abyss_rift` (95,35) → abyss_approach (2,35)
- Спавны монстров: gloam_stalker ×9
- Месторождения (DEPOSITS): berry_node ×5, crystal_node ×2, herb_node ×5
- Дорог/полов (ROAD_RECTS): 9 прямоугольников

## Гильдия авантюристов — зал — зона `guild_interior` (ключ карты `guild_hall`), размер 24×18

- Биом: монстров нет
- Порталы и двери: `door_exit` (11,17) → village (21,21)
- Спавны монстров: hero_guild ×1
- Посты NPC: edward (10,3)
- Дорог/полов (ROAD_RECTS): 0 прямоугольников

## Охотничьи угодья — зона `hound_forest` (ключ карты `hound_forest`), размер 96×72

- Биом: shadow_hound
- Порталы и двери: `portal_forest_3` (0,35) → forest_3 (93,35); `portal_ash_wastes` (95,35) → ash_approach (2,35)
- Спавны монстров: shadow_hound ×8
- Месторождения (DEPOSITS): herb_node ×6, berry_node ×6
- Дорог/полов (ROAD_RECTS): 8 прямоугольников

## Дом Антонио — зона `house_interior` (ключ карты `hero_house_interior`), размер 18×14

- Биом: монстров нет
- Порталы и двери: `door_exit` (8,13) → village (18,56)
- Дорог/полов (ROAD_RECTS): 0 прямоугольников

## Дом Марты — зона `marta_house` (ключ карты `marta_house_interior`), размер 18×14

- Биом: монстров нет
- Порталы и двери: `door_exit` (8,13) → village (82,30)
- Посты NPC: marta (2,2)
- Дорог/полов (ROAD_RECTS): 0 прямоугольников

## Шахта — зона `mine` (ключ карты `mine`), размер 96×72

- Биом: crystal_golem
- Порталы и двери: `portal_north_forest_2` (47,71) → north_forest_2 (47,2); `portal_mine_depths` (47,0) → mine_depths (47,69)
- Спавны монстров: crystal_golem ×8
- Копаемый камень dig_stone: 9 клеток
- Месторождения (DEPOSITS): stone_node ×6, ore_rock ×3, crystal_node ×1
- Дорог/полов (ROAD_RECTS): 14 прямоугольников

## Заброшенные штреки — зона `mine_depth_3` (ключ карты `mine_depth_3`), размер 96×72

- Биом: dread_miner
- Порталы и двери: `portal_mine_depths` (47,71) → mine_depths (47,2); `portal_mine_depth_4` (47,0) → mine_depth_4 (47,69)
- Спавны монстров: dread_miner ×9
- Копаемый камень dig_stone: 24 клеток
- Месторождения (DEPOSITS): ore_rock ×3, crystal_node ×2, gold_ore_node ×3
- Дорог/полов (ROAD_RECTS): 16 прямоугольников

## Базальтовые разломы — зона `mine_depth_4` (ключ карты `mine_depth_4`), размер 96×72

- Биом: dread_miner
- Порталы и двери: `portal_mine_depth_3` (47,71) → mine_depth_3 (47,2); `portal_mine_depth_5` (47,0) → mine_depth_5 (47,69)
- Спавны монстров: dread_miner ×9
- Копаемый камень dig_stone: 24 клеток
- Месторождения (DEPOSITS): ore_rock ×2, crystal_node ×3, gold_ore_node ×2
- Дорог/полов (ROAD_RECTS): 18 прямоугольников

## Золотое дно — зона `mine_depth_5` (ключ карты `mine_depth_5`), размер 96×72

- Биом: dread_miner
- Порталы и двери: `portal_mine_depth_4` (47,71) → mine_depth_4 (47,2)
- Спавны монстров: dread_miner ×9
- Копаемый камень dig_stone: 15 клеток
- Месторождения (DEPOSITS): crystal_node ×2, gold_ore_node ×3
- Дорог/полов (ROAD_RECTS): 12 прямоугольников

## Глубины шахты — зона `mine_depths` (ключ карты `mine_depths`), размер 96×72

- Биом: dread_miner
- Порталы и двери: `portal_mine` (47,71) → mine (47,2); `portal_mine_depth_3` (47,0) → mine_depth_3 (47,69)
- Спавны монстров: dread_miner ×9
- Копаемый камень dig_stone: 12 клеток
- Месторождения (DEPOSITS): ore_rock ×3, crystal_node ×2
- Дорог/полов (ROAD_RECTS): 20 прямоугольников

## Северная роща — зона `north_forest_1` (ключ карты `north_forest_1`), размер 96×72

- Биом: монстров нет
- Порталы и двери: `portal_village` (47,71) → village (47,2); `portal_north_forest_2` (47,0) → north_forest_2 (47,69)
- Месторождения (DEPOSITS): berry_node ×6, herb_node ×6
- Дорог/полов (ROAD_RECTS): 8 прямоугольников

## Предгорья шахты — зона `north_forest_2` (ключ карты `north_forest_2`), размер 96×72

- Биом: монстров нет
- Порталы и двери: `portal_north_forest_1` (47,71) → north_forest_1 (47,2); `portal_mine` (47,0) → mine (47,69)
- Месторождения (DEPOSITS): herb_node ×6, berry_node ×6
- Дорог/полов (ROAD_RECTS): 8 прямоугольников

## Дом Олега — зона `oleg_house` (ключ карты `oleg_house_interior`), размер 18×14

- Биом: монстров нет
- Порталы и двери: `door_exit` (8,13) → village (58,12)
- Посты NPC: oleg (2,2)
- Дорог/полов (ROAD_RECTS): 0 прямоугольников

## Дом Тома — зона `tom_house` (ключ карты `tom_house_interior`), размер 18×14

- Биом: монстров нет
- Порталы и двери: `door_exit` (8,13) → village (84,50)
- Посты NPC: tom (2,2)
- Дорог/полов (ROAD_RECTS): 0 прямоугольников

## Осколье — зона `village` (ключ карты `village`), размер 96×72

- Биом: монстров нет
- Порталы и двери: `portal_mine` (47,0) → north_forest_1 (47,69); `portal_forest` (95,36) → forest (2,35); `door_guild` (28,23) → guild_interior (11,15); `door_hero_house` (26,48) → house_interior (8,11); `door_boris_house` (38,19) → boris_house (8,11); `door_oleg_house` (56,18) → oleg_house (8,11); `door_marta_house` (70,26) → marta_house (8,11); `door_tom_house` (78,43) → tom_house (8,11); `door_anna_house` (58,48) → anna_house (8,11); `door_elder_house` (40,48) → elder_house (8,11)
- Выходы из домов (дверь + 2 клетки вниз): гильдия (28,25), Антонио (26,50), Борис (38,21), Олег (56,20), Марта (70,28), Том (78,45), Анна (58,50), Фёдор (40,50)
- Спавн героя: (26,50) — у дома Антонио, на дороге южного променада
- Посты NPC: marta (45,33), tom (74,46), anna (61,49), oleg (59,21), boris (44,24), elder (42,50)
- Кварталы (перепланировка 2026-12-07): площадь cobble (40,30–56,42) с фонтаном (48,36) и прилавками (43,31)/(52,31); СЗ — гильдия (24,18) 8×6 и дом Бориса (36,15); СВ — Олег (54,14), Марта (68,22), Том (76,39); юг — Антонио (24,44), Фёдор (38,44), Анна (56,44); декоративные дома (13,24) и (66,55) без дверей; деревьев 39 (3 перенесены с новых дорог)
- Дорог/полов (ROAD_RECTS): 22 прямоугольника
