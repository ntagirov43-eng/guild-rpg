# Дизайн карт и биомов от Gemini (получен 2026-12-05, PDF от пользователя)

## Диагноз текущих карт (от Gemini, совпадает с плейтстом)
1. Зоны 40×30/44×32 слишком малы; в Тёмных землях все 6 монстров в одной куче за входом.
2. Деревья: ствол и крона — раздельные спрайты со сбитым смещением, кроны левитируют; в деревне tree_leafy как куст без ствола.
3. Заборы: _append_fence_rect строил сплошные линии-«мосты», вертикальные секции не отрисовались.
4. Площадь: тайл cobble замаплен на чёрный блок; в Шахте Т-коридор поверх полосатых стен.
5. Нет биомов: все монстры в darklands, Лес и Шахта без врагов.

## Новая структура мира: 7 открытых зон, все 64×48
- village (мирная) — порталы: север (31,0)→mine, восток (63,23)→forest; двери guild_hall, hero_house
- forest — ТОЛЬКО shadow_hound ×8; ресурсы wood/herb/berry; запад→village, восток→ash_wastes
- ash_wastes (НОВАЯ) — ТОЛЬКО ash_crawler ×9; stone/ore/herb; запад→forest, восток→gloam_grove
- gloam_grove (НОВАЯ, Сумеречная роща) — ТОЛЬКО gloam_stalker ×9; wood/herb/berry/crystal; запад→ash_wastes, восток→abyss_rift
- mine — ТОЛЬКО crystal_golem ×8; stone/ore/crystal; юг→village, север→mine_depths
- mine_depths (НОВАЯ, Глубины шахты) — ТОЛЬКО dread_miner ×9; gold_ore/crystal/ore; юг→mine
- abyss_rift (Разлом Бездны, замена darklands) — ТОЛЬКО abyss_reaver ×6; crystal/gold_ore; запад→gloam_grove
- guild_hall 18×14; hero_house_interior 12×10
- Все спавны монстров 17–53 тайла от порталов (норма ≥11).

## Файл map_layout.gd (в PDF, код частично побит экстракцией!)
Константы: ZONE_SIZES, BIOME_MONSTERS, OBJECT_RENDER_RULES (дерево = один цельный спрайт, anchor bottom_center, collision 1×1; fence_h/fence_v/fence_post отдельными типами), ROAD_RECTS (тракты 3 тайла, тропы 2–3; новые тайлы дорог: ash_road, dark_dirt, mine_floor, deep_mine_floor, obsidian_road), NPC_ROUTES (marta post (42,17); boris (28,23); oleg (31,10); tom (55,23); anna (45,35); edward guild_hall (10,3)), OBJECTS по зонам (полные списки в PDF: порталы, здания, фонтан (31,23), 3 прилавка Марты, заборы короткими секциями с воротами, цельные деревья tree_leafy_whole/tree_pine_whole/tree_dead_whole/tree_gloam_whole, спавны, кластеры ресурсов, ruin_pillar, abyss_obelisk).
Хелперы: get_zone_objects(zone), get_all_objects(), get_npc_routes(zone).
⚠️ Нужен ОРИГИНАЛЬНЫЙ .gd файл от Gemini (кнопка «Скачать код») или share-ссылка: экстракция PDF перемешала блоки guild_hall/hero_house и шапку OBJECTS.

## Не хватает графики (список Gemini, искать CC0/CC-BY)
- Цельные деревья: LPC Trees / LPC Foliage (OGA), Kenney Nature (CC0)
- Заборы + светлая брусчатка: LPC Base Assets — Terrains & Fences (Sharm/Lanea Zimmerman, OGA)
- Пепельный грунт/ash_road: LPC Terrains Volcano/Ash extension (OGA)
- Сумеречная роща: LPC Cursed / Dark Forest Tileset (OGA) + ruin_pillar из LPC Ruins
- Глубины/Разлом: LPC Cave/Dungeon, Kenney Tiny Dungeon (CC0), LPC Obsidian & Crystal Tiles; abyss_obelisk

## Заметки интегратору (от Gemini + мои)
- Дерево: один StaticBody2D + один Sprite2D, offset.y = -h/2 + 16, y_sort_enabled на контейнере.
- Достижение explorer: WORLD_ZONES расширить до 7 открытых зон (или оставить 4 базовые).
- ВНИМАНИЕ (моё): переезд монстров по биомам затрагивает сюжетные квесты (story_02 убийства в лесу ок; story_04 сталкеры теперь в gloam_grove; story_05 големы в mine ок; story_06 рудокопы в mine_depths; story_07/09/10 жнецы в abyss_rift) и доску заданий — при интеграции проверить тексты/подсказки зон и AchievementSystem WORLD_ZONES.
