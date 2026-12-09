extends Node2D
## Guild RPG — этап 2: зоны (деревня, лес, шахта, Тёмные земли), интерьеры
## гильдии и дома, членство и ранги «Гильдии авантюристов», задания и история,
## инвентарь с оружием/бронёй, торговля, монстры с уровнями и статами.
## Вид (по решению пользователя): top-down 3/4 пиксель-арт — тайлы 32×32,
## персонажи LPC 64×64, Nearest-фильтр и снап к пикселю (project.godot).
## Вся графика/музыка — скачанные наборы (см. CREDITS.md).
## Интеграция внешних систем (правки этапа 2): инвентарь/экипировка/торговля —
## InventorySystem (Claude, autoload Inventory, claude/inventory_system_claude.gd);
## монстры — MonsterStats (Gemini, gemini/monster_stats_gemini.gd); гильдия —
## GuildSystem (Gemini). Доморощенные реализации заменены ими полностью.
## Закрывающие правки этапа 2: сюжетная цепочка — StoryQuestSystem (Claude,
## autoload StoryQuests, claude/story_quest_system_claude.gd); вся математика
## прогрессии/боя/экономики — BalanceSystem (Gemini, gemini/balance_system_gemini.gd).

const PlayerScript := preload("res://scripts/player.gd")
const MonsterScript := preload("res://scripts/monster.gd")
const ResourceNodeScript := preload("res://scripts/resource_node.gd")
const InteractableScript := preload("res://scripts/interactable.gd")
const PortalScript := preload("res://scripts/portal.gd")
const HudScript := preload("res://scripts/hud.gd")
const RpgMenuScript := preload("res://scripts/rpg_menu.gd")
const Data := preload("res://scripts/data.gd")

# Земля: тайлы 32×32 из LPC terrain atlas (OpenGameArt, CC-BY-SA 3.0).
const TEX_GRASS := preload("res://assets/sprites_new/tiles/grass.png")
const TEX_GRASS_B := preload("res://assets/sprites_new/tiles/grass_b.png")
const TEX_GRASS_FLOWER := preload("res://assets/sprites_new/tiles/grass_flower.png")
const TEX_PATH_C := preload("res://assets/sprites_new/tiles/path_c.png")
const TEX_PATH_N := preload("res://assets/tiles/path_n.png")
const TEX_PATH_S := preload("res://assets/tiles/path_s.png")
const TEX_PATH_W := preload("res://assets/tiles/path_w.png")
const TEX_PATH_E := preload("res://assets/tiles/path_e.png")
const TEX_PATH_NW := preload("res://assets/tiles/path_nw.png")
const TEX_PATH_NE := preload("res://assets/tiles/path_ne.png")
const TEX_PATH_SW := preload("res://assets/tiles/path_sw.png")
const TEX_PATH_SE := preload("res://assets/tiles/path_se.png")
const TEX_DIRT := preload("res://assets/sprites_new/tiles/dirt.png")
const TEX_STONE_FLOOR := preload("res://assets/sprites_new/tiles/stone_floor.png")
const TEX_COBBLE := preload("res://assets/sprites_new/tiles/cobble.png")
const TEX_WOOD_FLOOR := preload("res://assets/sprites_new/tiles/wood_floor.png")
# Объекты мира — из LPC-атласов (terrain/base_out/build/obj_misk).
const TEX_TREE_PINE := preload("res://assets/sprites_new/objects/tree_pine.png")
const TEX_TREE_LEAFY := preload("res://assets/sprites_new/objects/tree_leafy.png")
const TEX_TREE_DEAD := preload("res://assets/sprites_new/objects/tree_dead.png")
const TEX_ROCK := preload("res://assets/sprites_new/objects/rock.png")
const TEX_ROCK_TAN := preload("res://assets/sprites_new/objects/rock_tan.png")
const TEX_CRYSTAL := preload("res://assets/sprites_new/objects/crystal.png")
const TEX_PLANT := preload("res://assets/sprites_new/objects/plant.png")
const TEX_GUILD := preload("res://assets/sprites_new/buildings/guild.png")
const TEX_HOUSE := preload("res://assets/sprites_new/buildings/house.png")
# Целые дома-спрайты из скачанных паков (Shepardskin CC0, Lexaei CC-BY 4.0).
const TEX_HOUSE_2 := preload("res://assets/sprites_new/buildings/house_2.png")
const TEX_HOUSE_3 := preload("res://assets/sprites_new/buildings/house_3.png")
const TEX_HOUSE_4 := preload("res://assets/sprites_new/buildings/house_4.png")
const TEX_HOUSE_5 := preload("res://assets/sprites_new/buildings/house_5.png")
const TEX_STALL := preload("res://assets/sprites_new/objects/stall.png")
const TEX_FENCE := preload("res://assets/sprites_new/objects/fence.png")
const TEX_LANTERN := preload("res://assets/sprites_new/objects/lantern.png")
const TEX_WELL := preload("res://assets/sprites_new/objects/well.png")
const TEX_BARREL := preload("res://assets/sprites_new/objects/barrel.png")
const TEX_CRATE := preload("res://assets/sprites_new/objects/crate.png")
const TEX_SIGN := preload("res://assets/sprites_new/objects/sign.png")
# Интерьеры — из LPC obj_misk atlas.
const TEX_WALL := preload("res://assets/sprites_new/tiles/wall.png")
const TEX_BED := preload("res://assets/sprites_new/objects/bed.png")
const TEX_TABLE := preload("res://assets/sprites_new/objects/table.png")
const TEX_CHAIR := preload("res://assets/sprites_new/objects/chair.png")
const TEX_SHELF := preload("res://assets/sprites_new/objects/shelf.png")
const TEX_BOARD := preload("res://assets/sprites_new/objects/board.png")
const TEX_FORGE := preload("res://assets/sprites_new/objects/forge.png")
const TEX_ANVIL := preload("res://assets/sprites_new/objects/anvil.png")
const TEX_WORKBENCH := preload("res://assets/sprites_new/objects/workbench.png")
const TEX_CAULDRON := preload("res://assets/sprites_new/objects/cauldron.png")
const TEX_POTTED_PLANT := preload("res://assets/sprites_new/objects/potted_plant.png")
const TEX_BOOKSHELF := preload("res://assets/sprites_new/objects/bookshelf.png")
const TEX_COUNTER := preload("res://assets/sprites_new/objects/counter.png")
const TEX_WALL_SWORDS := preload("res://assets/sprites_new/objects/wall_swords.png")
const TEX_ARMOR_SHELF := preload("res://assets/sprites_new/objects/armor_shelf.png")
const TEX_LAMP := preload("res://assets/sprites_new/objects/lamp.png")
# Новый арт (комплект Gemini, листы 1–9): отдельные текстуры вместо общих.
const TEX_HOUSE_HERO := preload("res://assets/sprites_new/buildings/house_hero.png")
const TEX_FOUNTAIN := preload("res://assets/sprites_new/objects/fountain.png")
const TEX_TREE_GLOAM := preload("res://assets/sprites_new/objects/tree_gloam.png")
const TEX_GOLD_ROCK := preload("res://assets/sprites_new/objects/gold_rock.png")
const TEX_STONE_PILE := preload("res://assets/sprites_new/objects/stone_pile.png")
const TEX_WOOD_STUMP := preload("res://assets/sprites_new/objects/wood_stump.png")
const TEX_BERRY := preload("res://assets/sprites_new/objects/berry_bush.png")
const TEX_PILLAR := preload("res://assets/sprites_new/objects/ruin_pillar.png")
const TEX_OBELISK := preload("res://assets/sprites_new/objects/abyss_obelisk.png")
const TEX_ALCHEMY := preload("res://assets/sprites_new/objects/alchemy_table.png")
const TEX_SPELLBOOK := preload("res://assets/sprites_new/objects/spellbook_stand.png")
const TEX_DIG_1 := preload("res://assets/sprites_new/objects/dig_stone_1.png")
const TEX_DIG_2 := preload("res://assets/sprites_new/objects/dig_stone_2.png")
const TEX_DIG_3 := preload("res://assets/sprites_new/objects/dig_stone_3.png")
const TEX_CARCASSES := {
	"shadow_hound": preload("res://assets/sprites_new/objects/carcass_shadow_hound.png"),
	"ash_crawler": preload("res://assets/sprites_new/objects/carcass_ash_crawler.png"),
	"gloam_stalker": preload("res://assets/sprites_new/objects/carcass_gloam_stalker.png"),
}
# Люди — листы Universal LPC Generator (кадр 64×64); NPC — кадр «вниз» ходьбы.
const TEX_NPC_MARTHA := preload("res://assets/characters/lpc/martha.png")
const TEX_NPC_TOM := preload("res://assets/characters/lpc/tom.png")
const TEX_NPC_EDWARD := preload("res://assets/characters/lpc/edward.png")
const TEX_NPC_ANNA := preload("res://assets/characters/lpc/anna.png")
const TEX_NPC_OLEG := preload("res://assets/characters/lpc/oleg.png")
const TEX_NPC_BORIS := preload("res://assets/characters/lpc/boris.png")
const TEX_ICON := preload("res://assets/icon.png") # огненный меч 7Soul1 (CC0), она же иконка проекта
const TEX_SPLASH := preload("res://assets/ninja/boot_splash.png") # сцена деревни из пака Ninja Adventure (CC0) — заставка загрузки и фон титула

## Наполнение карты (2026-12-08): 64 декоративных пропа из 4 листов
## decor_new (присланы пользователем). Data-driven: размер в тайлах + коллизия.
## col: 0 — без коллизии (декаль/арка), 1 — стены на всех клетках следа,
## 2 — «центр» (ворота/арки/крепь 3x2: стены только на боковых колонках).
const PROP_TEX := {
	"decal_dry_cracks": preload("res://assets/decor_new/decor_mystic_0403.png"),
	"decal_forest_fern": preload("res://assets/decor_new/decor_mystic_0401.png"),
	"decal_pebbles_twigs": preload("res://assets/decor_new/decor_mystic_0402.png"),
	"decal_rune_circle": preload("res://assets/decor_new/decor_mystic_0404.png"),
	"decal_wildflowers": preload("res://assets/decor_new/decor_mystic_0304.png"),
	"prop_abyss_fissure": preload("res://assets/decor_new/decor_mystic_0301.png"),
	"prop_beehive": preload("res://assets/decor_new/decor_village_0301.png"),
	"prop_brick_oven": preload("res://assets/decor_new/decor_village_0304.png"),
	"prop_broken_crate_pick": preload("res://assets/decor_new/decor_mine_0204.png"),
	"prop_broken_wagon": preload("res://assets/decor_new/decor_nature_0103.png"),
	"prop_campfire_pot": preload("res://assets/decor_new/decor_nature_0102.png"),
	"prop_cave_puddle": preload("res://assets/decor_new/decor_mine_0401.png"),
	"prop_clothesline": preload("res://assets/decor_new/decor_village_0103.png"),
	"prop_collapsed_tunnel": preload("res://assets/decor_new/decor_mine_0404.png"),
	"prop_crystal_cluster": preload("res://assets/decor_new/decor_mine_0202.png"),
	"prop_crystal_spire": preload("res://assets/decor_new/decor_mystic_0204.png"),
	"prop_deep_altar": preload("res://assets/decor_new/decor_mine_0303.png"),
	"prop_firewood_pile": preload("res://assets/decor_new/decor_nature_0402.png"),
	"prop_flower_bush": preload("res://assets/decor_new/decor_nature_0202.png"),
	"prop_flowerbed": preload("res://assets/decor_new/decor_village_0104.png"),
	"prop_footbridge": preload("res://assets/decor_new/decor_nature_0301.png"),
	"prop_forest_pond": preload("res://assets/decor_new/decor_nature_0403.png"),
	"prop_garden_patch": preload("res://assets/decor_new/decor_village_0302.png"),
	"prop_giant_ribs": preload("res://assets/decor_new/decor_mystic_0101.png"),
	"prop_gloam_fern": preload("res://assets/decor_new/decor_mystic_0201.png"),
	"prop_glow_mushrooms": preload("res://assets/decor_new/decor_mine_0201.png"),
	"prop_hay_stack": preload("res://assets/decor_new/decor_nature_0302.png"),
	"prop_hitching_trough": preload("res://assets/decor_new/decor_village_0202.png"),
	"prop_iron_brazier": preload("res://assets/decor_new/decor_mine_0403.png"),
	"prop_ivy_arch": preload("res://assets/decor_new/decor_village_0402.png"),
	"prop_knight_fountain": preload("res://assets/decor_new/decor_village_0303.png"),
	"prop_lava_crater": preload("res://assets/decor_new/decor_mystic_0102.png"),
	"prop_log_bench": preload("res://assets/decor_new/decor_nature_0304.png"),
	"prop_market_stall": preload("res://assets/decor_new/decor_village_0102.png"),
	"prop_merchant_cart": preload("res://assets/decor_new/decor_village_0101.png"),
	"prop_mine_timber": preload("res://assets/decor_new/decor_mine_0103.png"),
	"prop_mine_winch": preload("res://assets/decor_new/decor_mine_0402.png"),
	"prop_minecart_empty": preload("res://assets/decor_new/decor_mine_0102.png"),
	"prop_minecart_full": preload("res://assets/decor_new/decor_mine_0101.png"),
	"prop_miner_skeleton": preload("res://assets/decor_new/decor_mine_0203.png"),
	"prop_mossy_boulder": preload("res://assets/decor_new/decor_nature_0204.png"),
	"prop_mossy_log": preload("res://assets/decor_new/decor_nature_0201.png"),
	"prop_mossy_statue": preload("res://assets/decor_new/decor_nature_0404.png"),
	"prop_mushrooms_red": preload("res://assets/decor_new/decor_nature_0203.png"),
	"prop_powder_barrels": preload("res://assets/decor_new/decor_mine_0302.png"),
	"prop_rail_buffer": preload("res://assets/decor_new/decor_mine_0301.png"),
	"prop_rubble_pile": preload("res://assets/decor_new/decor_mine_0104.png"),
	"prop_ruin_arch": preload("res://assets/decor_new/decor_mystic_0103.png"),
	"prop_rune_monolith": preload("res://assets/decor_new/decor_mystic_0104.png"),
	"prop_scarecrow": preload("res://assets/decor_new/decor_nature_0401.png"),
	"prop_seal_pedestal": preload("res://assets/decor_new/decor_mystic_0203.png"),
	"prop_skull_totem": preload("res://assets/decor_new/decor_mystic_0302.png"),
	"prop_stalagmites": preload("res://assets/decor_new/decor_mine_0304.png"),
	"prop_stone_bench_lamp": preload("res://assets/decor_new/decor_village_0404.png"),
	"prop_stone_gate": preload("res://assets/decor_new/decor_village_0201.png"),
	"prop_stump_axe": preload("res://assets/decor_new/decor_nature_0104.png"),
	"prop_sword_stone": preload("res://assets/decor_new/decor_mystic_0303.png"),
	"prop_tavern_table": preload("res://assets/decor_new/decor_village_0403.png"),
	"prop_tent": preload("res://assets/decor_new/decor_nature_0101.png"),
	"prop_timber_stack": preload("res://assets/decor_new/decor_village_0204.png"),
	"prop_water_barrel": preload("res://assets/decor_new/decor_village_0203.png"),
	"prop_wayside_shrine": preload("res://assets/decor_new/decor_nature_0303.png"),
	"prop_web_cocoon": preload("res://assets/decor_new/decor_mystic_0202.png"),
	"prop_wood_shed": preload("res://assets/decor_new/decor_village_0401.png"),
}
const PROP_DATA := {
	"decal_dry_cracks": [2, 2, 0],
	"decal_forest_fern": [1, 1, 0],
	"decal_pebbles_twigs": [1, 1, 0],
	"decal_rune_circle": [3, 3, 0],
	"decal_wildflowers": [1, 1, 0],
	"prop_abyss_fissure": [2, 2, 1],
	"prop_beehive": [1, 1, 1],
	"prop_brick_oven": [2, 2, 1],
	"prop_broken_crate_pick": [1, 1, 1],
	"prop_broken_wagon": [2, 2, 1],
	"prop_campfire_pot": [2, 2, 1],
	"prop_cave_puddle": [2, 2, 0],
	"prop_clothesline": [2, 1, 1],
	"prop_collapsed_tunnel": [2, 2, 1],
	"prop_crystal_cluster": [2, 2, 1],
	"prop_crystal_spire": [2, 3, 1],
	"prop_deep_altar": [2, 2, 1],
	"prop_firewood_pile": [2, 1, 1],
	"prop_flower_bush": [1, 1, 0],
	"prop_flowerbed": [2, 1, 1],
	"prop_footbridge": [2, 2, 0],
	"prop_forest_pond": [3, 2, 1],
	"prop_garden_patch": [3, 2, 0],
	"prop_giant_ribs": [3, 2, 1],
	"prop_gloam_fern": [1, 1, 0],
	"prop_glow_mushrooms": [1, 1, 0],
	"prop_hay_stack": [2, 2, 1],
	"prop_hitching_trough": [2, 1, 1],
	"prop_iron_brazier": [1, 2, 1],
	"prop_ivy_arch": [2, 2, 0],
	"prop_knight_fountain": [3, 3, 1],
	"prop_lava_crater": [2, 2, 1],
	"prop_log_bench": [2, 1, 1],
	"prop_market_stall": [2, 2, 1],
	"prop_merchant_cart": [2, 2, 1],
	"prop_mine_timber": [3, 2, 2],
	"prop_mine_winch": [2, 2, 1],
	"prop_minecart_empty": [2, 1, 1],
	"prop_minecart_full": [2, 1, 1],
	"prop_miner_skeleton": [2, 1, 0],
	"prop_mossy_boulder": [2, 2, 1],
	"prop_mossy_log": [2, 1, 1],
	"prop_mossy_statue": [2, 3, 1],
	"prop_mushrooms_red": [1, 1, 0],
	"prop_powder_barrels": [2, 1, 1],
	"prop_rail_buffer": [2, 1, 1],
	"prop_rubble_pile": [2, 1, 1],
	"prop_ruin_arch": [3, 2, 2],
	"prop_rune_monolith": [2, 3, 1],
	"prop_scarecrow": [1, 2, 1],
	"prop_seal_pedestal": [2, 2, 1],
	"prop_skull_totem": [1, 2, 1],
	"prop_stalagmites": [2, 2, 1],
	"prop_stone_bench_lamp": [2, 1, 1],
	"prop_stone_gate": [3, 2, 2],
	"prop_stump_axe": [1, 1, 1],
	"prop_sword_stone": [2, 2, 1],
	"prop_tavern_table": [3, 2, 1],
	"prop_tent": [2, 2, 1],
	"prop_timber_stack": [2, 1, 1],
	"prop_water_barrel": [1, 1, 1],
	"prop_wayside_shrine": [2, 2, 1],
	"prop_web_cocoon": [2, 2, 1],
	"prop_wood_shed": [2, 2, 1],
}
## Тёплый/холодный свет для огненных и светящихся пропов.
const PROP_LIGHT := {
	"prop_iron_brazier": [Color(1.0, 0.55, 0.2), 0.45, 2.2, -40.0],
	"prop_lava_crater": [Color(1.0, 0.45, 0.15), 0.5, 2.6, -40.0],
	"prop_campfire_pot": [Color(1.0, 0.6, 0.25), 0.45, 2.2, -40.0],
	"prop_glow_mushrooms": [Color(0.45, 0.7, 1.0), 0.4, 2.0, -30.0],
}

const SFX_CHOP := preload("res://assets/audio/chop.ogg")
const SFX_SLICE := preload("res://assets/audio/knifeSlice.ogg")
const SFX_METAL := preload("res://assets/audio/metalClick.ogg")
const SFX_COINS := preload("res://assets/audio/handleCoins.ogg")
const MUSIC_TOWN := preload("res://assets/audio/music_town.ogg")
# Музыка опасных зон — «Butterfly Affection» (wriggle), файл пользователя.
const MUSIC_DANGER := preload("res://assets/audio/butterfly_affection.mp3")
# Тема глубин шахты (файл пользователя): уровни шахты со 2-го и глубже.
const MUSIC_MINE := preload("res://assets/audio/mine_depths_theme.ogg")
# Зоны с монстрами на поверхности + шахта 1-го уровня: MUSIC_DANGER.
# Перевалы (часть 2) — тоже опасная дорога: та же музыка, монстров нет.
const DANGER_MUSIC_ZONES: Array[String] = ["forest_3", "hound_forest", "north_forest_2",
	"ash_wastes", "gloam_grove", "abyss_rift", "mine",
	"ash_approach", "gloam_approach", "abyss_approach",
	# Расширение мира: опасные зоны запада и востока (луга и Брод — мирные).
	"west_thicket", "west_canyon",
	"east_ashlands", "east_spire", "east_sanctum"]
# Глубины шахты: MUSIC_MINE.
const MINE_MUSIC_ZONES: Array[String] = ["mine_depths", "mine_depth_3",
	"mine_depth_4", "mine_depth_5"]
var _music_player: AudioStreamPlayer
# Этап 2 (Skinning/Spells): узлы туш на земле и эффекты заклинаний в мире.
var _corpse_nodes := {} # corpse_id -> Interactable (текущая зона)
var _barrier_hp := 0 # барьер Каменного оберега / Эгиды Печати
var _ward_defense_until := 0.0 # +6 защиты Каменного оберега (секунды Time)
var _spell_light_until := 0.0 # Свет Печати: радиус света героя ×1.8
var _spell_crit_until := 0.0 # Зов следопыта: доп. шанс крита
var _spell_crit_bonus := 0.0
var _in_combat := false # трекер боя для combat_state_changed
var _last_combat_sec := 0.0

const SAVE_PATH := "user://guild_rpg_save.json"
const SAVE_VERSION := 6 # v6: + время (TimeSystem) и память зон (ZoneState); v5/v4 грузятся
const APRON := 24 # запас тайлов вокруг зоны: камера никогда не видит пустоту

# Интеграционный проход: мир — биомная карта Gemini (map_layout_biomes_gemini.gd):
# 7 открытых зон 64×48 (по одному виду монстров на биом) + 2 интерьера.
const ZONE_TITLES := {
	"village": "Осколье", "forest": "Опушка Осколья",
	"forest_2": "Тихая дубрава", "forest_3": "Дальний бор",
	"hound_forest": "Охотничьи угодья",
	"ash_wastes": "Пепельные пустоши",
	"gloam_grove": "Сумеречная роща", "mine": "Шахта",
	"mine_depths": "Глубины шахты",
	"mine_depth_3": "Заброшенные штреки", "mine_depth_4": "Базальтовые разломы",
	"mine_depth_5": "Золотое дно", "abyss_rift": "Разлом Бездны",
	"ash_approach": "Пепельный перевал", "gloam_approach": "Сумеречный перевал",
	"abyss_approach": "Перевал Бездны",
	"north_forest_1": "Северная роща", "north_forest_2": "Предгорья шахты",
	"guild_interior": "Гильдия авантюристов — зал",
	"house_interior": "Дом Антонио",
	"marta_house": "Дом Марты", "tom_house": "Дом Тома",
	"anna_house": "Дом Анны", "oleg_house": "Дом Олега",
	"boris_house": "Дом Бориса", "elder_house": "Дом старосты",
	# Расширение мира (10 зон, 2026-12-07): запад + Каменный Брод + восток.
	"west_meadow": "Западные луга", "west_thicket": "Волчья чаща",
	"west_canyon": "Каменное ущелье", "stoneford_village": "Каменный Брод",
	"stoneford_inn_interior": "Постоялый двор «У брода»",
	"stoneford_forge_interior": "Мастерская Каменного Брода",
	"stoneford_herb_house": "Травница Каменного Брода",
	"east_ashlands": "Выжженный кряж", "east_spire": "Кристальные шпили",
	"east_sanctum": "Край Печати",
}
const ZONE_SIZES := {
	"village": Vector2i(96, 72), "forest": Vector2i(96, 72),
	"forest_2": Vector2i(96, 72), "forest_3": Vector2i(96, 72),
	"hound_forest": Vector2i(96, 72),
	"ash_wastes": Vector2i(96, 72), "gloam_grove": Vector2i(96, 72),
	"mine": Vector2i(96, 72), "mine_depths": Vector2i(96, 72),
	"mine_depth_3": Vector2i(96, 72), "mine_depth_4": Vector2i(96, 72),
	"mine_depth_5": Vector2i(96, 72), "abyss_rift": Vector2i(96, 72),
	"ash_approach": Vector2i(96, 72), "gloam_approach": Vector2i(96, 72),
	"abyss_approach": Vector2i(96, 72),
	"north_forest_1": Vector2i(96, 72), "north_forest_2": Vector2i(96, 72),
	# Часть 2: большие интерьеры — гильдия 24×18, жилые дома 18×14.
	"guild_interior": Vector2i(24, 18), "house_interior": Vector2i(18, 14),
	"marta_house": Vector2i(18, 14), "tom_house": Vector2i(18, 14),
	"anna_house": Vector2i(18, 14), "oleg_house": Vector2i(18, 14),
	"boris_house": Vector2i(18, 14), "elder_house": Vector2i(18, 14),
	# Расширение мира: внешние 96×72, интерьеры Брода 18×14.
	"west_meadow": Vector2i(96, 72), "west_thicket": Vector2i(96, 72),
	"west_canyon": Vector2i(96, 72), "stoneford_village": Vector2i(96, 72),
	"stoneford_inn_interior": Vector2i(18, 14),
	"stoneford_forge_interior": Vector2i(18, 14),
	"stoneford_herb_house": Vector2i(18, 14),
	"east_ashlands": Vector2i(96, 72), "east_spire": Vector2i(96, 72),
	"east_sanctum": Vector2i(96, 72),
}
# Ключ зоны в MapLayout (биомная карта) по id зоны игры.
const LAYOUT_KEYS := {
	"village": "village", "forest": "forest", "forest_2": "forest_2",
	"forest_3": "forest_3", "hound_forest": "hound_forest",
	"ash_wastes": "ash_wastes",
	"gloam_grove": "gloam_grove", "mine": "mine", "mine_depths": "mine_depths",
	"mine_depth_3": "mine_depth_3", "mine_depth_4": "mine_depth_4",
	"mine_depth_5": "mine_depth_5",
	"abyss_rift": "abyss_rift", "guild_interior": "guild_hall",
	"ash_approach": "ash_approach", "gloam_approach": "gloam_approach",
	"abyss_approach": "abyss_approach",
	"north_forest_1": "north_forest_1", "north_forest_2": "north_forest_2",
	"house_interior": "hero_house_interior",
	"marta_house": "marta_house_interior", "tom_house": "tom_house_interior",
	"anna_house": "anna_house_interior", "oleg_house": "oleg_house_interior",
	"boris_house": "boris_house_interior", "elder_house": "elder_house_interior",
	# Расширение мира: ключ карты = id зоны.
	"west_meadow": "west_meadow", "west_thicket": "west_thicket",
	"west_canyon": "west_canyon", "stoneford_village": "stoneford_village",
	"stoneford_inn_interior": "stoneford_inn_interior",
	"stoneford_forge_interior": "stoneford_forge_interior",
	"stoneford_herb_house": "stoneford_herb_house",
	"east_ashlands": "east_ashlands", "east_spire": "east_spire",
	"east_sanctum": "east_sanctum",
}
# Зоны-пещеры: ходить можно только по клеткам пола (ROAD_RECTS карты),
# всё остальное — стена (коллизия тайлов + сетка Steering).
const CAVE_ZONES: Array[String] = ["mine", "mine_depths", "mine_depth_3",
	"mine_depth_4", "mine_depth_5", "abyss_rift"]
# Связи порталов: "зона:тип_объекта" -> [зона назначения, клетка спавна].
# Клетки спавна — на 2 тайла внутрь от обратного портала (без мгновенного возврата).
const PORTAL_LINKS := {
	# Часть 2: восток идёт через перевалы (ворота ZoneGateSystem):
	# hound_forest → ash_approach → ash_wastes → gloam_approach →
	# gloam_grove → abyss_approach → abyss_rift. Обратный путь открыт всегда.
	"abyss_rift:portal_gloam_grove": ["abyss_approach", Vector2i(93, 35)],
	"abyss_approach:portal_gloam_grove": ["gloam_grove", Vector2i(93, 35)],
	"abyss_approach:portal_abyss_rift": ["abyss_rift", Vector2i(2, 35)],
	"ash_approach:portal_hound_forest": ["hound_forest", Vector2i(93, 35)],
	"ash_approach:portal_ash_wastes": ["ash_wastes", Vector2i(2, 35)],
	"ash_wastes:portal_gloam_grove": ["gloam_approach", Vector2i(2, 35)],
	"ash_wastes:portal_hound_forest": ["ash_approach", Vector2i(93, 35)],
	"gloam_approach:portal_ash_wastes": ["ash_wastes", Vector2i(93, 35)],
	"gloam_approach:portal_gloam_grove": ["gloam_grove", Vector2i(2, 35)],
	"gloam_grove:portal_abyss_rift": ["abyss_approach", Vector2i(2, 35)],
	"gloam_grove:portal_ash_wastes": ["gloam_approach", Vector2i(93, 35)],
	"anna_house:door_exit": ["village", Vector2i(58, 50)],
	"boris_house:door_exit": ["village", Vector2i(38, 21)],
	"elder_house:door_exit": ["village", Vector2i(40, 50)],
	"forest:portal_forest_2": ["forest_2", Vector2i(2, 35)],
	"forest:portal_village": ["village", Vector2i(93, 36)],
	"forest_2:portal_forest": ["forest", Vector2i(93, 35)],
	"forest_2:portal_forest_3": ["forest_3", Vector2i(2, 35)],
	"forest_3:portal_forest_2": ["forest_2", Vector2i(93, 35)],
	"forest_3:portal_hound_forest": ["hound_forest", Vector2i(2, 35)],
	"guild_interior:door_exit": ["village", Vector2i(28, 25)],
	"hound_forest:portal_ash_wastes": ["ash_approach", Vector2i(2, 35)],
	"hound_forest:portal_forest_3": ["forest_3", Vector2i(93, 35)],
	"house_interior:door_exit": ["village", Vector2i(26, 50)],
	"marta_house:door_exit": ["village", Vector2i(70, 28)],
	"mine:portal_mine_depths": ["mine_depths", Vector2i(47, 69)],
	"mine:portal_north_forest_2": ["north_forest_2", Vector2i(47, 2)],
	"mine_depths:portal_mine": ["mine", Vector2i(47, 2)],
	"mine_depths:portal_mine_depth_3": ["mine_depth_3", Vector2i(47, 69)],
	"mine_depth_3:portal_mine_depths": ["mine_depths", Vector2i(47, 2)],
	"mine_depth_3:portal_mine_depth_4": ["mine_depth_4", Vector2i(47, 69)],
	"mine_depth_4:portal_mine_depth_3": ["mine_depth_3", Vector2i(47, 2)],
	"mine_depth_4:portal_mine_depth_5": ["mine_depth_5", Vector2i(47, 69)],
	"mine_depth_5:portal_mine_depth_4": ["mine_depth_4", Vector2i(47, 2)],
	"north_forest_1:portal_north_forest_2": ["north_forest_2", Vector2i(47, 69)],
	"north_forest_1:portal_village": ["village", Vector2i(47, 2)],
	"north_forest_2:portal_mine": ["mine", Vector2i(47, 69)],
	"north_forest_2:portal_north_forest_1": ["north_forest_1", Vector2i(47, 2)],
	"oleg_house:door_exit": ["village", Vector2i(56, 20)],
	"tom_house:door_exit": ["village", Vector2i(78, 45)],
	# Часть 2: спавн в больших интерьерах — дома (8,11), гильдия (11,15).
	"village:door_anna_house": ["anna_house", Vector2i(8, 11)],
	"village:door_boris_house": ["boris_house", Vector2i(8, 11)],
	"village:door_elder_house": ["elder_house", Vector2i(8, 11)],
	"village:door_guild": ["guild_interior", Vector2i(11, 15)],
	"village:door_hero_house": ["house_interior", Vector2i(8, 11)],
	"village:door_marta_house": ["marta_house", Vector2i(8, 11)],
	"village:door_oleg_house": ["oleg_house", Vector2i(8, 11)],
	"village:door_tom_house": ["tom_house", Vector2i(8, 11)],
	"village:portal_forest": ["forest", Vector2i(2, 35)],
	"village:portal_mine": ["north_forest_1", Vector2i(47, 69)],
	# Расширение мира (10 зон, 2026-12-07): формат пака уже живой
	# ([зона, клетка спавна]), вставлен как есть, кроме одного типа (см. ниже).
	"village:portal_west_meadow": ["west_meadow", Vector2i(93, 35)],
	"west_meadow:portal_village": ["village", Vector2i(2, 36)],
	"west_meadow:portal_west_thicket": ["west_thicket", Vector2i(93, 35)],
	"west_thicket:portal_west_meadow": ["west_meadow", Vector2i(2, 35)],
	"west_thicket:portal_west_canyon": ["west_canyon", Vector2i(93, 35)],
	"west_canyon:portal_west_thicket": ["west_thicket", Vector2i(2, 35)],
	"west_canyon:portal_stoneford": ["stoneford_village", Vector2i(93, 35)],
	"stoneford_village:portal_west_canyon": ["west_canyon", Vector2i(2, 35)],
	"stoneford_village:door_stoneford_inn": ["stoneford_inn_interior", Vector2i(8, 11)],
	"stoneford_inn_interior:door_exit": ["stoneford_village", Vector2i(24, 22)],
	"stoneford_village:door_stoneford_forge": ["stoneford_forge_interior", Vector2i(8, 11)],
	"stoneford_forge_interior:door_exit": ["stoneford_village", Vector2i(60, 20)],
	"stoneford_village:door_stoneford_herb": ["stoneford_herb_house", Vector2i(8, 11)],
	"stoneford_herb_house:door_exit": ["stoneford_village", Vector2i(30, 54)],
	"abyss_rift:portal_east_ashlands": ["east_ashlands", Vector2i(2, 35)],
	# Тип portal_abyss_rift_west вместо portal_abyss_rift из пака: живая
	# подпись "portal_abyss_rift" = "Разлом Бездны ->" для gloam_grove, один
	# тип не может нести две противоположные стрелки.
	"east_ashlands:portal_abyss_rift_west": ["abyss_rift", Vector2i(93, 35)],
	"east_ashlands:portal_east_spire": ["east_spire", Vector2i(2, 35)],
	"east_spire:portal_east_ashlands": ["east_ashlands", Vector2i(93, 35)],
	"east_spire:portal_east_sanctum": ["east_sanctum", Vector2i(2, 35)],
	"east_sanctum:portal_east_spire": ["east_spire", Vector2i(93, 35)],
}
const PORTAL_LABELS := {
	"portal_mine": "Дорога к шахте ↑", "portal_forest": "Дорога в лес →",
	"door_guild": "Вход: Гильдия авантюристов", "door_hero_house": "Вход: дом Антонио",
	"portal_village": "← В деревню", "portal_ash_wastes": "Пепельные пустоши →",
	"portal_gloam_grove": "Сумеречная роща →", "portal_abyss_rift": "Разлом Бездны →",
	"portal_mine_depths": "Спуск в Глубины шахты ↑", "door_exit": "Выйти ↓",
	"door_marta_house": "Вход: дом Марты", "door_tom_house": "Вход: дом Тома",
	"door_anna_house": "Вход: дом Анны", "door_oleg_house": "Вход: дом Олега",
	"door_boris_house": "Вход: дом Бориса", "door_elder_house": "Вход: дом старосты",
	"portal_forest_2": "Тихая дубрава →", "portal_forest_3": "Дальний бор →",
	"portal_hound_forest": "Охотничьи угодья →",
	"portal_north_forest_1": "Северная роща ↑", "portal_north_forest_2": "Предгорья шахты ↑",
	"portal_mine_depth_3": "Спуск: Заброшенные штреки ↑",
	"portal_mine_depth_4": "Спуск: Базальтовые разломы ↑",
	"portal_mine_depth_5": "Спуск: Золотое дно ↑",
	# Расширение мира: подписи новых порталов и дверей Брода.
	"portal_west_meadow": "← Западные луга", "portal_west_thicket": "← Волчья чаща",
	"portal_west_canyon": "← Каменное ущелье", "portal_stoneford": "← Деревня Каменный Брод",
	"door_stoneford_inn": "Вход: Постоялый двор «У брода»",
	"door_stoneford_forge": "Вход: Мастерская Брода",
	"door_stoneford_herb": "Вход: Травница Брода",
	"portal_east_ashlands": "Выжженный кряж →", "portal_east_spire": "Кристальные шпили →",
	"portal_east_sanctum": "Край Печати →", "portal_abyss_rift_west": "← Разлом Бездны",
}

const QUEST_ORDER: Array[String] = ["f_supplies", "f_hunt", "e_leather", "e_herbs", "d_crystals", "d_gold", "c_hunt", "c_leather"]

# ------------------------------------------------- финальный проход: экономика
# Ассортимент Марты по рангам гильдии (дизайн Gemini, MAP_ECONOMY_DESIGN.md):
# item_id -> минимальный индекс ранга (F=0 … S=6). Интеграционный проход:
# buy_item() гейтится по этой же таблице (фикс аудита №5 — раньше гейт был
# только на витрине, а прямая покупка по API обходила ранг).
const SHOP_GEAR_RANKS := {
	"wooden_sword": 0, "leather_cap": 0, "wooden_shield": 0, "leather_vest": 0,
	"hunter_bow": 1, "iron_sword": 1, "iron_helmet": 1, "iron_shield": 1, "chainmail": 1,
	"steel_axe": 2, "steel_helmet": 2, "tower_shield": 2,
	"steel_plate": 3,
	"mithril_sword": 4, "mithril_chainmail": 4, "mithril_helmet": 4,
	"obsidian_blade": 5, "obsidian_plate": 5, "obsidian_shield": 5,
	# Инструменты добычи (интеграционный проход): топор и деревянная кирка — F,
	# серп — E, железная кирка — D, стальная кирка — B.
	"tool_axe": 0, "pickaxe_wood": 0, "sickle": 1, "pickaxe_iron": 2, "pickaxe_steel": 4,
}
const SHOP_GEAR_ORDER: Array[String] = [
	"wooden_sword", "leather_cap", "wooden_shield", "leather_vest",
	"hunter_bow", "iron_sword", "iron_helmet", "iron_shield", "chainmail",
	"steel_axe", "steel_helmet", "tower_shield", "steel_plate",
	"mithril_sword", "mithril_chainmail", "mithril_helmet",
	"obsidian_blade", "obsidian_plate", "obsidian_shield",
	"tool_axe", "pickaxe_wood", "sickle", "pickaxe_iron", "pickaxe_steel",
]
const SHOP_RES_RANKS := {
	"wood": 0, "berry": 0, "herb": 0,
	"stone": 1, "ore": 1, "leather": 1,
	"crystal": 3, "gold_ore": 3,
}
# Дневные лимиты покупки редких ресурсов у Марты (с ранга C, дизайн Gemini).
const SHOP_RES_LIMITS := {"crystal": 3, "gold_ore": 2}
# Целевая скупка жителей: npc_id -> {item_id: {price, limit}} в день (Gemini).
const BUYBACK := {
	"tom": {"wood": {"price": 2, "limit": 15}, "stone": {"price": 3, "limit": 10}},
	"anna": {"herb": {"price": 4, "limit": 10}, "berry": {"price": 2, "limit": 15}},
	"oleg": {"ore": {"price": 6, "limit": 8}, "crystal": {"price": 18, "limit": 3}},
	"boris": {"leather": {"price": 8, "limit": 6}},
	"edward": {"gold_ore": {"price": 30, "limit": 3}},
}
const NPC_TITLES := {
	"edward": "Глава гильдии Эдвард", "tom": "Плотник Том",
	"anna": "Травница Анна", "oleg": "Кузнец Олег", "boris": "Сторож Борис",
	"elder": "Староста Фёдор", "marta": "Торговка Марта",
}
# Бытовые реплики жителей (по 3): дословных текстов в файле дизайна Gemini нет —
# написаны в духе раздела 3 MAP_ECONOMY_DESIGN.md (роли и подсказки оттуда).
const AMBIENT_LINES := {
	"edward": [
		"Доска не врёт: бери задания по своему рангу — и ранг вырастет быстрее, чем успеешь заметить.",
		"Гильдия держится на тех, кто возвращается с добычей. Возвращайся и ты.",
		"Я в этих краях сорок лет. Лес знаю, шахту знаю... а в Тёмные земли и сам теперь не ходок.",
	],
	"tom": [
		"Дерево бери в лесу на востоке — там хорошие сосны стоят, руби смело.",
		"Я в детстве у шахтёров на побегушках был. Хорошие были люди. Были...",
		"Камень мне нужен всегда: то печь поправить, то забор подпереть. Неси — заплачу честно.",
	],
	"anna": [
		"Траву собирай на лесных полянах, ягоды — на южной. Из травы я варю зелья, из ягод — морс.",
		"Раны из Тёмных земель я лечу быстро, но не даром: травы нынче дороги.",
		"Если Марта даёт за траву мало — неси мне, я знаю ей настоящую цену.",
	],
	"oleg": [
		"В шахте держись главной штольни: кристаллы — на северо-западе, золото — дальше всех, на северо-востоке.",
		"Я из бригады ушёл за год до обвала. До сих пор думаю: а если бы остался...",
		"Руда и кристаллы у меня в цене — кузнечное дело без них не идёт.",
	],
	"elder": [
		"Десять лет я хранил ключи от дома Марко. Дождался-таки его сына.",
		"Деревня у нас маленькая, Антонио, но своя. Что нужно — спрашивай, подскажу.",
		"За третьим лесом начинаются угодья гончих. Без ножа и запаса туда не ходи.",
	],
	"boris": [
		"Гончие быстрые, но по одной ходят редко стаей: не давай себя окружить — и справишься.",
		"Сталкер бьёт и отскакивает. Не гонись за ним: встречай на месте, он сам вернётся.",
		"Кожа с тварей Тёмных земель — лучшая выделка. Не выбрасывай её, неси мне.",
	],
	# Новые NPC сценария (части 1–3): day/dusk-реплики из NpcSocialData.IDLE_BY_PHASE.
	"mira": [
		"Свежие слухи из Златоврата — за кружку чая!",
		"Караванщики съезжаются — сейчас будет жарко!",
	],
	"torin": [
		"Руда сама себя не выкопает — бери кирку!",
		"Хорошая смена. Борода вся в саже.",
	],
	"elara": [
		"Осторожно, пол слегка липкий от нового сиропа!",
		"Мои светящиеся травы наконец зажглись!",
	],
	"kain": [
		"Если спросят — я на секретном задании S-ранга!",
		"Пора ужинать… надеюсь, Мира забыла про долг.",
	],
	"garrick": [
		"Держи щит выше, друг — на кряже сталкеры хитрые.",
		"Разводим костёр! Похлёбка сама себя не сварит.",
	],
	"lyra": [
		"Тише-тише, я записываю резонанс третьего кристалла!",
		"Смотри, как кристаллы ловят последний луч солнца…",
	],
	"veyra": [
		"Архив Четырёх Корней открыт для тебя, Антонио.",
		"Сумерки мягко ложатся на старые камни.",
	],
}
# Заточка у Олега: цена перехода с уровня N на N+1 (индекс = текущий уровень).
const ENCHANT_GOLD: Array[int] = [200, 400, 700, 1100, 1500]
const ENCHANT_RES: Array = [
	{"ore": 2}, {"ore": 3, "crystal": 1}, {"crystal": 2, "gold_ore": 1},
	{"crystal": 3, "gold_ore": 2}, {"gold_ore": 4},
]
const ENCHANT_MAX := 5

# ------------------------------------------------- редо-проход 2: станции, трофеи, баффы
# Трофеи монстров (items_additions Claude, ключи — настоящие id видов;
# шансы — ДОЛИ 0..1, количество min..max). Этап 2: это ЗЕРКАЛО трофейных
# позиций живых таблиц MonsterHardcoreData.LOOT_TABLES (шансы совпадают:
# fang 0.28, golem_core 0.25, miner_lamp 0.35, reaper_essence 1.00) —
# для валидатора, автотестов и паспорта (BRIEF). Живой ролл — ТОЛЬКО
# MonsterHardcoreData.roll_loot в on_monster_killed (он уже включает
# трофеи); отдельный ролл по TROPHY_LOOT здесь НЕ делается, иначе шанс
# трофея дублировался бы (флаг 5 сверки Этапа 2).
const TROPHY_LOOT := {
	"shadow_hound": [
		{"id": "hound_fang", "chance": 0.28, "min": 1, "max": 1},
	],
	# ash_crawler / gloam_stalker: мясо, железа и коготь — ТОЛЬКО через
	# освежевание (Skinning.SKINNABLE); в kill-луте их нет, чтобы не было
	# двойного дропа. Пустые таблицы оставлены: их ждут валидатор и тесты.
	"ash_crawler": [],
	"gloam_stalker": [],
	"crystal_golem": [
		{"id": "golem_core", "chance": 0.25, "min": 1, "max": 1},
	],
	"dread_miner": [
		{"id": "miner_lamp", "chance": 0.35, "min": 1, "max": 1},
	],
	"abyss_reaver": [ # босс — гарантированный дроп
		{"id": "reaper_essence", "chance": 1.00, "min": 1, "max": 1},
	],
}
# Все трофеи и результаты крафта станций (для окна торговли: только продажа).
const TROPHY_IDS: Array[String] = ["hound_meat", "hound_fang", "crawler_gland",
	"stalker_claw", "golem_core", "miner_lamp", "reaper_essence"]
const STATION_ITEM_IDS: Array[String] = ["torch_resin", "lantern_miner", "upgrade_handle",
	"potion_hp_greater", "stew_hunter", "jelly_crawler", "elixir_deepsight", "elixir_abyss",
	"lockpick_stalker", "upgrade_blade_fang", "upgrade_armor_golem", "upgrade_blade_abyss"]
# Эффекты расходников станций при применении из сумки. Длительности —
# игровые минуты (1 игровая минута = 1 реальная секунда по TimeSystem).
const STATION_USE := {
	"potion_hp_greater": {"heal": 120},
	"torch_resin": {"light": 1.25, "minutes": 8.0},
	"lantern_miner": {"light": 2.0, "minutes": 20.0},
	"elixir_deepsight": {"light": 2.0, "minutes": 5.0},
	"stew_hunter": {"heal": 40, "max_hp_bonus": 30, "minutes": 10.0},
	"jelly_crawler": {"gather_pct": 15, "minutes": 10.0},
	"elixir_abyss": {"damage_pct": 40, "lifesteal_pct": 10, "minutes": 3.0},
}
const UPGRADE_IDS: Array[String] = ["upgrade_handle", "upgrade_blade_fang",
	"upgrade_armor_golem", "upgrade_blade_abyss"]
# Подписи биомов для плашки зоны при входе (название — ZONE_TITLES).
const ZONE_SUBTITLES := {
	"village": "Торговля, задания гильдии и отдых",
	"forest": "Древесина и травы • Теневые гончие",
	"ash_wastes": "Камень и руда • Пепельные ползуны",
	"gloam_grove": "Кристаллы и ягоды • Сумеречные сталкеры",
	"mine": "Руда и кристаллы • Кристальные големы",
	"mine_depths": "Золотая руда • Проклятые рудокопы",
	"abyss_rift": "Здесь, у разлома, ждёт Жнец Бездны",
	"guild_interior": "Доска заданий и глава гильдии",
	"forest_2": "Тихий лес: древесина, травы и ягоды",
	"forest_3": "Дальний бор: древесина, травы и ягоды",
	"hound_forest": "Древесина и травы • Теневые гончие",
	"north_forest_1": "Северная роща: древесина, травы и ягоды",
	"north_forest_2": "Предгорья: дорога к шахте",
	"mine_depth_3": "Заброшенные штреки • Проклятые рудокопы",
	"mine_depth_4": "Базальтовые разломы • Проклятые рудокопы",
	"mine_depth_5": "Золотое дно: якорь Печати",
	"ash_approach": "Перевал: дорога в Пепельные пустоши",
	"gloam_approach": "Перевал: дорога в Сумеречную рощу",
	"abyss_approach": "Перевал: дорога к Разлому Бездны",
	"elder_house": "Дом старосты Фёдора",
	"house_interior": "Ваш дом: кровать сохраняет игру",
	"marta_house": "Дом торговца Марты", "tom_house": "Дом Тома",
	"anna_house": "Дом травницы Анны", "oleg_house": "Дом кузнеца Олега",
	"boris_house": "Дом стражника Бориса",
	# Расширение мира: подписи новых зон.
	"west_meadow": "Тихий западный тракт • Лес, травы и ягоды",
	"west_thicket": "Густой хвойный бор • Теневые гончие",
	"west_canyon": "Скалистая дорога к броду • Пепельные ползуны",
	"stoneford_village": "Вторая деревня тракта • Отдых, доска заданий и мастерские",
	"stoneford_inn_interior": "Тёплый приют путников: кровать сохраняет игру",
	"stoneford_forge_interior": "Верстак и наковальня Каменного Брода",
	"stoneford_herb_house": "Алхимический стол и сушёные травы",
	"east_ashlands": "Земли за Разломом • Сумеречные сталкеры",
	"east_spire": "Древние шпили • Кристальные големы и богатые жилы",
	"east_sanctum": "Дальний край Печати • Стражи Бездны и золотые жилы",
}
# ------------------------------------------------- ResidentLife (жители и дома)
const RESIDENTS: Array[String] = ["marta", "tom", "anna", "oleg", "boris", "elder"]
const RESIDENT_HOUSES := {
	"marta": "marta_house", "tom": "tom_house", "anna": "anna_house",
	"oleg": "oleg_house", "boris": "boris_house", "elder": "elder_house",
}
# Двери домов в деревне (клетки объектов door_<id>_house карты;
# перепланировка деревни 2026-12-07: низ-центр следа каждого дома).
const RESIDENT_DOORS := {
	"marta": Vector2i(70, 26), "tom": Vector2i(78, 43), "anna": Vector2i(58, 48),
	"oleg": Vector2i(56, 18), "boris": Vector2i(38, 19), "elder": Vector2i(40, 48),
}
# Уличные посты жителей (перепланировка деревни 2026-12-07: совпадают
# с постами NPC_ROUTES; запасной вариант, если у маршрута нет "post").
const RESIDENT_POST_CELLS := {
	"marta": Vector2i(45, 33), "tom": Vector2i(74, 46), "anna": Vector2i(61, 49),
	"oleg": Vector2i(59, 21), "boris": Vector2i(44, 24), "elder": Vector2i(42, 50),
}
# Точки внутри домов (раскладка интерьеров одинаковая, 18×14, часть 2):
# кровать (2,2) — житель стоит у поста (2,2); стол (8,6); дверь (8,13),
# точка внутри у двери — (8,12).
const RESIDENT_BED_CELL := Vector2i(2, 2)
const RESIDENT_TABLE_CELL := Vector2i(8, 6)
const RESIDENT_DOOR_IN_CELL := Vector2i(8, 12)
const RESIDENT_WORK_CELLS := {
	"marta": Vector2i(8, 5), "tom": Vector2i(9, 2), "anna": Vector2i(9, 2),
	"oleg": Vector2i(9, 2), "boris": Vector2i(8, 5), "elder": Vector2i(8, 5),
}

# ------------------------------------------------------------- состояние героя
# Ресурсы, вещи и экипировка живут в autoload Inventory (InventorySystem, Claude).
# Золото: владелец — main. Каждое изменение объявляется на пульте Events
# (gold_changed через сеттер — так покрыты все места правок в этом файле).
var gold := 35:
	set(value):
		var delta := value - gold
		gold = value
		if delta != 0:
			Events.gold_changed.emit(gold, delta, &"main")
var player_level := 1
var player_xp := 0
var player_xp_next := 100
var base_damage := 10
var player_max_hp := 100
var player_hp := 100
var guild_xp := 0
var guild_rank_index := 0
var guild_rank_name := "F"
var game_day := 1
var quest_history: Array = [] # зеркало истории для HUD: {id,title,day,reward_text}
var completed_quest_ids: Array[String] = []
var guild_system: GuildSystem # система рангов/заданий/истории (Gemini, адаптирована)
var monster_stats: MonsterStats # база видов монстров, статы и лут (Gemini)
var ui_open := false
# Пульт Events: текущий разговор с NPC (npc_interaction_ended при закрытии).
var _events_npc_id := ""
var _events_npc_kind: StringName = &""
var title_layer: CanvasLayer
var _title_continue_btn: Button

# ------------------------------------------------------------- мир
# Атмосфера зон (базовый цвет; поверх умножается фаза суток TimeSystem).
const ZONE_AMBIENCE := {
	"village": Color(1.06, 1.0, 0.9), "forest": Color(0.94, 1.06, 0.94),
	"ash_wastes": Color(1.02, 0.94, 0.82), "gloam_grove": Color(0.72, 0.78, 0.92),
	"forest_2": Color(0.92, 1.05, 0.92), "forest_3": Color(0.9, 1.03, 0.9),
	"hound_forest": Color(0.92, 1.02, 0.9),
	"north_forest_1": Color(0.93, 1.04, 0.95), "north_forest_2": Color(0.9, 1.0, 0.96),
	"mine": Color(0.7, 0.8, 1.02), "mine_depths": Color(0.58, 0.68, 0.95),
	"mine_depth_3": Color(0.52, 0.62, 0.92), "mine_depth_4": Color(0.46, 0.56, 0.9),
	"mine_depth_5": Color(0.4, 0.5, 0.88),
	"ash_approach": Color(1.0, 0.92, 0.8), "gloam_approach": Color(0.72, 0.78, 0.92),
	"abyss_approach": Color(0.62, 0.52, 0.92),
	"abyss_rift": Color(0.62, 0.52, 0.92),
	"guild_interior": Color(1.04, 0.99, 0.9), "house_interior": Color(1.04, 0.99, 0.9),
	"elder_house": Color(1.04, 0.99, 0.9),
	"marta_house": Color(1.04, 0.99, 0.9), "tom_house": Color(1.04, 0.99, 0.9),
	"anna_house": Color(1.04, 0.99, 0.9), "oleg_house": Color(1.04, 0.99, 0.9),
	"boris_house": Color(1.04, 0.99, 0.9),
	# Расширение мира: цвета пака.
	"west_meadow": Color(0.96, 1.05, 0.94), "west_thicket": Color(0.86, 0.98, 0.88),
	"west_canyon": Color(1.00, 0.93, 0.84), "stoneford_village": Color(1.04, 1.00, 0.92),
	"stoneford_inn_interior": Color(1.05, 0.98, 0.88),
	"stoneford_forge_interior": Color(1.04, 0.96, 0.88),
	"stoneford_herb_house": Color(0.98, 1.04, 0.94),
	"east_ashlands": Color(0.96, 0.86, 0.80), "east_spire": Color(0.70, 0.80, 0.98),
	"east_sanctum": Color(0.60, 0.50, 0.88),
}
var ambience: CanvasModulate

var current_zone := "village"
var current_zone_title := "Осколье"
var current_bounds := Rect2i(0, 0, 64, 48)
var ground: TileMapLayer
var walls_layer: TileMapLayer # коллизии стен пещер (шахты, глубины, разлом)
var world: Node2D
var _grid_walls := {} # клетки-препятствия текущей зоны для Steering.set_grid
var _transition_token := 0 # фикс аудита: смерть отменяет отложенные переходы зон
var _inv_screen: InventoryScreen # новый экран инвентаря (Claude, проверен 59/62)
var _inv_layer: CanvasLayer
var player: CharacterBody2D
var monster: CharacterBody2D # последний созданный монстр (для тестов/совместимости)
var hud: CanvasLayer
var guild_spawn := Vector2.ZERO
var respawn_zone := "village"
var respawn_cell := Vector2i(26, 50) # у дома героя (карта 96×72)
var rng := RandomNumberGenerator.new()
# Заточка — СЛОТОВАЯ модель (фикс аудита, интеграционный проход):
# {slot: {"id": item_id, "level": 0..5}} — уровень принадлежит паре
# «слот + конкретный предмет»: дубли в сумке заточку не наследуют, а снятие
# предмета сразу убирает его бонус. Старый плоский формат {item_id: уровень}
# мигрирует при загрузке (_restore_enchant).
var enchant_levels: Dictionary = {}
var buyback_used: Dictionary = {} # {npc_id: {item_id: продано сегодня}}
var shop_bought: Dictionary = {} # {item_id: куплено у Марты сегодня}
var donations_by_rank: Dictionary = {} # {str(rank_index): взносов на этом ранге}
var _map_layout := MapLayout.new()
var _walkers: Array = []
var npc_walk_enabled := true
# Редо-проход 2: окна Claude (торговля и доска) и экран конца игры.
var _trade_window: TradeWindow
var _station_window: StationWindow # единое окно станций (StationWindow), 2026-12-07
var _glossy_hud: GlossyHudTheme # глянцевый HUD вместо тёмного (вариант А), 2026-12-07
var _quest_board: QuestBoard
var _board_layer: CanvasLayer
var _last_killer := ""
# Смерть уже обработана: hero_died с пульта и player.gd зовут
# on_player_death параллельно — дубль отсекает флаг _game_over_shown.
## Звёздное небо интерьеров (часть 1).
var _interior_backdrop: InteriorBackdrop
## Кат-сцена сна (часть 1 «Сон + предметы + графика карты», 2026-12-07).
var _sleep_cutscene: SleepCutscene
## Классический экран GAME OVER (решение пользователя 2026-12-07 11:55).
var _game_over_layer: CanvasLayer
var _game_over_shown := false
## Древо навыков: кэш суммарных бонусов (skill_bonuses_changed) для боевых и
## бытовых потребителей main; узел меню VX Ace и его открытость.
var _skill_bonuses: Dictionary = {}
var _rpg_menu: CanvasLayer
var _rpg_menu_open := false
# Постоянные улучшения upgrade_* (применяются из сумки, пишутся в сейв).
var upgrade_bonuses := {"damage": 0, "defense": 0, "lifesteal_pct": 0, "attack_speed_pct": 0}
# Временные эффекты расходников станций: id -> словарь эффекта + "until"
# (абсолютные игровые минуты). В сейв НЕ пишутся (как бафф CraftingSystem).
var _buffs := {}
var _hero_light: PointLight2D
# ResidentLife: расписания жителей, их актёры в текущей зоне и фокус разговора.
var _life := {} # npc_id -> ResidentLife
var _life_actors := {} # npc_id -> {node, target, reply, steering, face, zzz}
var _life_virtual := {} # npc_id -> Vector2 (позиция жителя вне текущей зоны)
var _life_tick := 0.0
var _life_focus := ""
## Социальная система (часть 3): дружба, подарки, помощь, прогулки жителей.
var _social: SocialVillageLife
## Каталог + яд + молитва + масла/подарки + шахта (заход 2026-12-07):
## узлы-системы, созданные в _ready после _init_state().
var poison_system: PoisonSystem
var world_sources: CatalogWorldSources
var mine_overhaul: MineOverhaulSystem
var oil_magic: WeaponOilMagicSystem
var maidens_gifts: MaidensGiftSystem
## Лесные девы (заход 2026-12-07): Сильвия, Луна, Аурелия — доверие 0..5.
var forest_maidens: ForestMaidensSystem
var new_npcs: NewNpcsSystem
## Откат молитвы, переносимый между зонами (игрок пересоздаётся в load_zone).
var _prayer_cooldown_carry := 0.0

static var _auto_start_after_reload := false

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx := 0
var _changing := false
var _session_started := false


func _ready() -> void:
	add_to_group("game")
	# Остаток отменённой пермасмерти: старый lock удаляется при старте,
	# новый нигде не создаётся (Saves.clear_legacy_lock).
	Saves.clear_legacy_lock()
	rng.seed = 20261205
	_init_state()
	# Каталог + яд + масла/подарки + шахта (заход 2026-12-07): узлы-системы.
	# Созданы ДО load_zone: жилы спавнятся в load_zone, яд нужен газу шахты.
	poison_system = PoisonSystem.new()
	add_child(poison_system)
	poison_system.set_hero_resist_provider(_hero_poison_resist)
	world_sources = CatalogWorldSources.new()
	add_child(world_sources)
	world_sources.bind(self)
	mine_overhaul = MineOverhaulSystem.new()
	add_child(mine_overhaul)
	oil_magic = WeaponOilMagicSystem.new()
	add_child(oil_magic)
	maidens_gifts = MaidensGiftSystem.new()
	add_child(maidens_gifts)
	# Лесные девы (заход 2026-12-07): спавн — в load_zone, диалог — в try_interact.
	forest_maidens = ForestMaidensSystem.new()
	add_child(forest_maidens)
	# Новые NPC сценария (части 1–3): спавн — в load_zone, диалог — в try_interact.
	new_npcs = NewNpcsSystem.new()
	add_child(new_npcs)
	_setup_input()
	_build_audio()
	ambience = CanvasModulate.new()
	add_child(ambience)
	hud = HudScript.new()
	hud.process_mode = Node.PROCESS_MODE_ALWAYS # HUD живёт и на паузе GamePause
	add_child(hud)
	hud.bind_game(self)
	# Глянцевый HUD (вариант А): слой 18, выше живого HUD (1) и окна
	# станций (10), ниже торговли (50) и диалогов (65); корень
	# mouse_filter IGNORE, при открытом окне сам прячется.
	_glossy_hud = GlossyHudTheme.new()
	add_child(_glossy_hud)
	_glossy_hud.bind(self)
	_rpg_menu = RpgMenuScript.new()
	add_child(_rpg_menu)
	# Часть 1: звёздное небо интерьеров.
	_interior_backdrop = InteriorBackdrop.new()
	add_child(_interior_backdrop)
	# Часть 1 «Сон + предметы + графика карты»: кат-сцена сна.
	_sleep_cutscene = SleepCutscene.new()
	add_child(_sleep_cutscene)
	# Часть 3: социальная система (дружба, подарки, помощь, прогулки жителей).
	_social = SocialVillageLife.new()
	add_child(_social)
	_setup_pause_and_time()
	# Спавн героя — spawn_hero карты (26,50), у дома героя.
	load_zone("village", respawn_cell)
	# Запуск — с титульного экрана поверх деревни; мир ждёт за ним.
	# После «Новой игры» поверх старого забега — сразу в игру без повторного титула.
	hud.visible = false
	_build_title()
	if _auto_start_after_reload:
		_auto_start_after_reload = false
		_session_started = true
		_close_title()
		show_message("Добро пожаловать в «Гильдию авантюристов»! Доска заданий — внутри здания гильдии.")
	else:
		set_ui_open(true)


## Интеграция GamePause и TimeSystem (автолоады интеграционного прохода).
func _setup_pause_and_time() -> void:
	GamePause.menu_enabled = false # на титульном экране пауза-меню не нужно
	GamePause.save_callback = func() -> bool: return save_game()
	GamePause.pause_title_requested.connect(show_title)
	TimeSystem.new_day.connect(_on_new_day)
	game_day = TimeSystem.get_day()


## Новый игровой день (06:00 по TimeSystem): дата, воскрешение спавнов
## (ZoneState: монстры — через 7 дней, узлы — через 1) и сброс дневных лимитов.
func _on_new_day(day: int) -> void:
	game_day = day
	ZoneState.on_new_day(day)
	buyback_used.clear()
	shop_bought.clear()
	if hud:
		hud.refresh()


# ---------------------------------------------------------------- title screen
func _build_title() -> void:
	title_layer = CanvasLayer.new()
	title_layer.layer = 10
	add_child(title_layer)
	# Фон титула — та же сцена деревни, что и на заставке загрузки (boot splash).
	var bg := TextureRect.new()
	bg.texture = TEX_SPLASH
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_layer.add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.02, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_layer.add_child(center)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	center.add_child(vbox)
	var emblem := TextureRect.new()
	emblem.texture = TEX_ICON
	emblem.custom_minimum_size = Vector2(136, 136)
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(emblem)
	var title := Label.new()
	title.text = "ГИЛЬДИЯ АВАНТЮРИСТОВ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(1.0, 0.87, 0.55))
	vbox.add_child(title)
	var btn_new := Button.new()
	btn_new.text = "Новая игра"
	btn_new.custom_minimum_size = Vector2(280, 54)
	btn_new.add_theme_font_size_override("font_size", 22)
	btn_new.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_new.pressed.connect(start_new_game)
	vbox.add_child(btn_new)
	_title_continue_btn = Button.new()
	_title_continue_btn.text = "Продолжить"
	_title_continue_btn.custom_minimum_size = Vector2(280, 54)
	_title_continue_btn.add_theme_font_size_override("font_size", 22)
	_title_continue_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_title_continue_btn.disabled = not inspect_save()["ok"]
	_title_continue_btn.pressed.connect(start_continue_game)
	vbox.add_child(_title_continue_btn)


func is_title_open() -> bool:
	return title_layer != null and title_layer.visible


func show_title() -> void:
	if title_layer:
		title_layer.visible = true
	if hud:
		hud.visible = false
	if _title_continue_btn:
		_title_continue_btn.disabled = not inspect_save()["ok"]
	GamePause.menu_enabled = false
	set_ui_open(true)


func _close_title() -> void:
	if title_layer:
		title_layer.visible = false
	if hud:
		hud.visible = true
	GamePause.menu_enabled = true
	set_ui_open(false)


func start_new_game() -> void:
	# Если забег уже шёл (выход в титул живым или GAME OVER) — сбрасываем
	# все переживающие reload автолоады и пересоздаём сцену с чистого листа.
	if _session_started or player_hp <= 0:
		_reset_autoloads_for_new_game()
		_auto_start_after_reload = true
		get_tree().reload_current_scene()
		return
	_session_started = true
	Events.new_game_started.emit()
	_close_title()
	show_message("Добро пожаловать в «Гильдию авантюристов»! Доска заданий — внутри здания гильдии.")


func _reset_autoloads_for_new_game() -> void:
	GamePause.reset()
	Progress.load_data({})
	Inventory.load_data({})
	StoryQuests.reset()
	TimeSystem.load_data({})
	ZoneState.load_data({})
	Skinning.load_data({})
	Spells.load_data({})
	Mining.load_data({})
	if has_node("/root/TreeChopping"):
		TreeChopping.load_data({})
	# Достижения при новой игре НЕ сбрасываются (решение пользователя
	# 2026-12-09): остаются между забегами. load_game по-прежнему грузит
	# их из сейва (apply_save_data).
	Merchants.load_data({})
	Crafting.reset_buff()
	NpcSocialData.reset()
	CatalogCraftUpgradesPack.load_data({})
	Events.new_game_started.emit()


func start_continue_game() -> void:
	if load_game():
		_close_title()


func _init_state() -> void:
	guild_system = GuildSystem.new()
	add_child(guild_system)
	guild_system.rank_up.connect(_on_guild_rank_up)
	# Пульт событий Events: проброс сигналов гильдии наружу и владение
	# золотом (запросы на изменение золота исполняет только main).
	guild_system.quest_completed.connect(_on_events_quest_completed)
	guild_system.quest_progress_updated.connect(_on_events_quest_progress)
	Events.gold_change_requested.connect(_on_gold_change_requested)
	# Система «Прогресс» (Claude): уровень, опыт и HP героя живут в ней;
	# main держит только зеркала player_* для HUD и старых мест.
	Events.xp_gained.connect(_on_progress_xp_gained)
	Events.hero_leveled_up.connect(_on_progress_level_up)
	Events.hero_hp_changed.connect(_on_progress_hp_changed)
	Events.hero_died.connect(_on_progress_hero_died)
	# Ворота (часть 2): заблокированный переход — показать hint игроку.
	Events.zone_transition_blocked.connect(_on_zone_transition_blocked)
	# Система «Сохранения» (Saves, Claude): секции подсистем в общий сейв
	# кладут сами подсистемы по своим подпискам на save_collect; гильдия —
	# узел main, поэтому её секцию кладём мы. Свои ключи main и применение
	# загрузки (load_apply → apply_save_data) — тоже здесь.
	Events.save_collect.connect(_on_save_collect_guild)
	Events.save_collect.connect(_on_save_collect_main)
	Events.load_apply.connect(_on_load_apply)
	# Древо навыков и меню VX Ace: бонусы кэшируем для потребителей main;
	# меню — окно стека GamePause, синхронизация снимков — при открытии и
	# при изменениях сумки/заданий, пока меню открыто.
	Events.skill_bonuses_changed.connect(_on_skill_bonuses_changed)
	Events.menu_opened.connect(_on_rpg_menu_opened)
	Events.menu_closed.connect(_on_rpg_menu_closed)
	Events.return_to_title_requested.connect(_on_return_to_title)
	Events.item_use_requested.connect(_on_item_use_requested)
	Inventory.inventory_changed.connect(_on_inventory_changed_for_menu)
	Events.quest_progress_updated.connect(_on_quest_progress_for_menu)
	monster_stats = MonsterStats.new()
	add_child(monster_stats)
	# Этап 2: туши (Skinning), копание (Mining), эффекты заклинаний (Spells).
	Events.corpse_spawned.connect(_on_corpse_spawned)
	Events.corpse_removed.connect(_on_corpse_removed)
	Events.corpse_skinned.connect(_on_corpse_skinned)
	Events.skinning_knife_required.connect(_on_skinning_knife_required)
	Events.dig_stone_broken.connect(_on_dig_stone_broken)
	Events.dig_stone_damaged.connect(_on_dig_stone_damaged)
	Events.mining_rejected.connect(_on_mining_rejected)
	# Рубка леса (TreeChopping) и рука героя: выдача дерева — через main.
	Events.tree_damaged.connect(_on_tree_damaged)
	Events.tree_felled.connect(_on_tree_felled)
	Events.tree_chop_rejected.connect(_on_tree_chop_rejected)
	Events.trees_regrown.connect(_on_trees_regrown)
	Events.inventory_add_requested.connect(_on_inventory_add_requested)
	Inventory.equipment_changed.connect(_on_equipment_changed_hand)
	Events.spell_effect_triggered.connect(_on_spell_effect)
	Events.story_quest_completed.connect(_on_story_completed_spells)
	Events.guild_rank_up.connect(_on_rank_up_spells)
	Events.hero_leveled_up.connect(_on_level_up_spells)
	Events.spell_cast_rejected.connect(_on_spell_cast_rejected)
	Events.spell_unlocked.connect(_on_spell_unlocked)
	# Торговцы (autoload Merchants, Gemini): золото и ранг — через main.
	Merchants.setup(
		func() -> int: return gold,
		func(v: int) -> void: gold = v,
		func() -> int: return int(guild_system.current_rank))
	# Сюжетная система (autoload StoryQuests): награды применяет игра, ранг
	# гильдии сообщаем ей при старте и при каждом повышении.
	StoryQuests.rewards_granted.connect(_on_story_rewards_granted)
	StoryQuests.quest_started.connect(_on_story_quest_started)
	StoryQuests.quest_completed.connect(_on_story_quest_completed)
	StoryQuests.progress_changed.connect(_on_story_progress_changed)
	StoryQuests.quest_unlocked.connect(_on_story_quest_unlocked)
	# Достижения (autoload Achievements, Claude): тост показывает HUD.
	Achievements.achievement_unlocked.connect(_on_achievement_unlocked)
	# Каталог ч.2–5 + улучшения + зелья/масла/подарки (заход 2026-12-07):
	# регистрация в Inventory ДО стартового снаряжения и загрузки сейва.
	# _init_state выполняется и при перезагрузке сцены (GAME OVER -> новая
	# игра), а Inventory и статика ItemCatalogCore переживают перезагрузку —
	# каждый пак регистрируем только если его первого предмета ещё нет в мета.
	_register_catalog_packs()
	# Сброс постоянных улучшений каталога при новой игре (статика переживает
	# перезагрузку сцены, а main — нет; метод, а не лямбда, чтобы подписка
	# умирала вместе с main).
	Events.new_game_started.connect(_on_new_game_started_catalog_reset)
	_setup_resident_life()
	_seed_starting_gear()
	_sync_guild_mirror()
	StoryQuests.set_guild_rank(guild_rank_name)
	_emit_story_sync()
	_recalc_stats(false)
	_emit_active_hand_changed()


## Регистрация паков каталога (ч.2–5, улучшения, зелья/масла/подарки).
## Каждый пак — один раз: проверка по первому предмету пака в мета
## (повторная регистрация при перезагрузке сцены дала бы сотни ошибок
## «Дубликат ID», т.к. Inventory и ItemCatalogCore переживают reload).
func _register_catalog_packs() -> void:
	if ItemCatalogCore.get_item_meta("wpn_oak_club").is_empty():
		var r_wpn: Dictionary = CatalogWeaponsPack.register(Inventory)
		var r_arm: Dictionary = CatalogArmorPack.register(Inventory)
		if not Array(r_wpn["errors"]).is_empty() or not Array(r_arm["errors"]).is_empty():
			push_error("Ошибки регистрации каталога ч.2: %s | %s" % [str(r_wpn["errors"]), str(r_arm["errors"])])
	if ItemCatalogCore.get_item_meta("pick_flint").is_empty():
		var r_pick: Dictionary = CatalogPickaxesPack.register(Inventory)
		var r_axe: Dictionary = CatalogAxesPack.register(Inventory)
		if not Array(r_pick["errors"]).is_empty() or not Array(r_axe["errors"]).is_empty():
			push_error("Ошибки регистрации каталога ч.3: %s | %s" % [str(r_pick["errors"]), str(r_axe["errors"])])
	if ItemCatalogCore.get_item_meta("ore_bog_iron").is_empty():
		var r_ores1: Dictionary = CatalogOresSurfacePack.register(Inventory)
		if not Array(r_ores1["errors"]).is_empty():
			push_error("Ошибки регистрации каталога ч.4: " + str(r_ores1["errors"]))
	if ItemCatalogCore.get_item_meta("ore_deep_shaft_iron").is_empty():
		var r_ores2: Dictionary = CatalogOresDeepPack.register(Inventory)
		if not Array(r_ores2["errors"]).is_empty():
			push_error("Ошибки регистрации каталога ч.5: " + str(r_ores2["errors"]))
	if ItemCatalogCore.get_item_meta("upgrade_copper_rivets").is_empty():
		var r_upg: Dictionary = CatalogCraftUpgradesPack.register(Inventory)
		if not Array(r_upg["errors"]).is_empty():
			push_error("Ошибки регистрации улучшений каталога: " + str(r_upg["errors"]))
	if ItemCatalogCore.get_item_meta("antidote_herb").is_empty():
		var r_pot: Dictionary = CatalogPotionsMagicPack.register(Inventory)
		if not Array(r_pot["errors"]).is_empty():
			push_error("Ошибки регистрации зелий/масел/подарков: " + str(r_pot["errors"]))
	if OS.is_debug_build():
		var check: Dictionary = ItemCatalogValidator.run_all_checks(Inventory)
		assert(bool(check["ok"]), "CatalogValidator failed: " + str(check["errors"]))
		if not Array(check["warnings"]).is_empty():
			push_warning("CatalogValidator warnings: " + str(check["warnings"]))


## Новая игра: постоянные улучшения каталога сбрасываются (статика переживает
## перезагрузку сцены; Inventory и мета каталога — нет, их не трогаем).
func _on_new_game_started_catalog_reset() -> void:
	CatalogCraftUpgradesPack.load_data({})


## Стартовое снаряжение новой игры: деревянный меч и кожаная куртка — выданы
## и надеты. Срабатывает только на пустом инвентаре (не после загрузки сейва).
func _seed_starting_gear() -> void:
	if Inventory.get_equipped(InventorySystem.SLOT_WEAPON) != "":
		return
	if Inventory.get_equipped(InventorySystem.SLOT_CHEST) != "":
		return
	if not Inventory.get_bag().is_empty():
		return
	Inventory.add_item("wooden_sword")
	Inventory.add_item("leather_vest")
	Inventory.equip("wooden_sword")
	Inventory.equip("leather_vest")


# ---------------------------------------------------------------- input
func _setup_input() -> void:
	_add_key_action("move_left", [KEY_A, KEY_LEFT])
	_add_key_action("move_right", [KEY_D, KEY_RIGHT])
	_add_key_action("move_up", [KEY_W, KEY_UP])
	_add_key_action("move_down", [KEY_S, KEY_DOWN])
	_add_key_action("gather", [KEY_E])
	_add_key_action("attack", [KEY_F])
	_add_key_action("sprint", [KEY_SHIFT])
	# Рывок (выносливость v2): пробел — свободен, нигде не используется.
	_add_key_action("dodge", [KEY_SPACE])


func _add_key_action(action_name: StringName, keycodes: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for kc in keycodes:
		var ev := InputEventKey.new()
		ev.physical_keycode = kc
		InputMap.action_add_event(action_name, ev)


# ---------------------------------------------------------------- stats
func _recalc_stats(heal_to_full := false) -> void:
	# Прогрессия героя — система «Прогресс» (Progress, таблицы BalanceSystem);
	# main держит только зеркала player_* — их обновляет _sync_progress_mirror.
	# Временный бонус к макс. HP от эффектов считает main (баффы живут здесь).
	Progress.set_max_hp_bonus(_active_max_hp_bonus())
	if heal_to_full:
		Progress.heal(Progress.get_max_hp())
	_sync_progress_mirror()


## Единственная точка обновления зеркал состояния героя из Progress
## (источник правды — Progress; HUD читает зеркала как раньше).
func _sync_progress_mirror() -> void:
	player_level = Progress.get_level()
	player_xp = Progress.get_xp() - BalanceSystem.total_xp_for_level(player_level)
	var next_need := BalanceSystem.xp_to_next(player_level)
	player_xp_next = next_need if next_need > 0 else maxi(player_xp, 1)
	player_max_hp = Progress.get_max_hp()
	base_damage = Progress.get_base_damage()
	player_hp = Progress.get_hp()
	if player:
		player.set_hp_from_state(player_hp, player_max_hp)


## Пульт Events: опыт получен — зеркала и HUD.
func _on_progress_xp_gained(_amount: int, _source: StringName) -> void:
	_sync_progress_mirror()
	if hud:
		hud.refresh()


## Пульт Events: HP изменилось — зеркала, полоса HP и HUD.
func _on_progress_hp_changed(_hp: int, _max_hp: int) -> void:
	_sync_progress_mirror()
	# Зеркало hero_hp_changed под именем части 2 (player_hp_changed).
	Events.player_hp_changed.emit(player_hp, player_max_hp)
	if hud:
		hud.update_hp(player_hp, player_max_hp)
		hud.refresh()


## Пульт Events: новый уровень. Поведение до переезда состояния: ап лечил
## полностью (старый add_xp звал _recalc_stats(true)), а Progress сам даёт
## только +20 к текущему HP — долечиваем здесь, сообщение и достижение тоже.
func _on_progress_level_up(new_level: int) -> void:
	Progress.heal(Progress.get_max_hp())
	_sync_progress_mirror()
	Achievements.notify_level_changed(new_level)
	show_message("Новый уровень героя: %d! HP и урон выросли." % new_level)
	if hud:
		hud.refresh()


## Пульт Events: герой погиб — классический GAME OVER. Отложенно:
## сигнал приходит изнутри Progress.apply_damage (внутри удара монстра),
## а player.gd параллельно зовёт on_player_death сам — дубль отсечёт флаг.
func _on_progress_hero_died(_killer_id: String) -> void:
	call_deferred("on_player_death")


## Кэш бонусов древа для потребителей main (бой, GP, добыча, свет, сон...).
func _on_skill_bonuses_changed(bonuses: Dictionary) -> void:
	_skill_bonuses = bonuses.duplicate(true)
	_recalc_stats(false)
	if hud:
		hud.refresh()


func _skill_bonus(key: StringName) -> float:
	return float(_skill_bonuses.get(key, 0.0))


func _on_item_use_requested(item_id: String) -> void:
	use_consumable(item_id)


func _on_rpg_menu_opened() -> void:
	_rpg_menu_open = true
	if _rpg_menu != null:
		GamePause.push_window(&"rpg_menu", _rpg_menu)
	_sync_menu_all()


func _on_rpg_menu_closed() -> void:
	_rpg_menu_open = false
	GamePause.pop_window(&"rpg_menu")


func _on_return_to_title() -> void:
	show_title()


func _on_inventory_changed_for_menu() -> void:
	if _rpg_menu_open:
		_sync_menu_inventory()


func _on_quest_progress_for_menu(_quest_id: String, _current: int, _required: int) -> void:
	if _rpg_menu_open:
		_sync_menu_quests()


## Снимки состояния для меню VX Ace (RpgMenu читает только шину).
func _sync_menu_all() -> void:
	_sync_menu_hero()
	_sync_menu_inventory()
	_sync_menu_quests()


func _sync_menu_hero() -> void:
	var now := TimeSystem.now()
	Events.menu_hero_state_synced.emit({
		"name": "Антонио",
		"level": player_level,
		"hp": player_hp,
		"max_hp": player_max_hp,
		"mp": Spells.get_current_mp(),
		"max_mp": Spells.get_max_mp(),
		"xp": player_xp,
		"xp_next": player_xp_next,
		"base_dmg": Progress.get_base_damage(),
		"gear_dmg": _weapon_bonus_total(),
		"gear_def": Inventory.total_defense() + _equipped_enchant_bonus().y + int(upgrade_bonuses.get("defense", 0)),
		"gold": gold,
		"rank_index": int(guild_system.current_rank) if guild_system != null else 0,
		"day": game_day,
		"time_str": "%02d:%02d" % [int(now.get("hour", 8)), int(now.get("minute", 0))],
		"zone_title": String(ZONE_TITLES.get(current_zone, current_zone)),
	})


func _sync_menu_inventory() -> void:
	var bag := Inventory.get_bag()
	var equipped: Dictionary = {}
	var catalog: Dictionary = {}
	for slot in Inventory.SLOTS:
		var eq := Inventory.get_equipped(slot)
		equipped[slot] = eq
		if eq != "":
			catalog[eq] = _menu_item_entry(eq)
	for item_id in bag.keys():
		catalog[String(item_id)] = _menu_item_entry(String(item_id))
	Events.inventory_synced.emit(bag)
	Events.equipment_synced.emit(equipped, catalog)


func _menu_item_entry(item_id: String) -> Dictionary:
	var info := Inventory.get_item_info(item_id)
	return {"name": String(info.get("name", item_id)), "type": String(info.get("type", "resource"))}


func _sync_menu_quests() -> void:
	var out: Array = []
	if guild_system != null:
		for qid in guild_system.active_quests.keys():
			var q: Dictionary = guild_system.quests_db.get(qid, {})
			out.append({
				"title": String(q.get("title", qid)),
				"progress": "%d / %d" % [int(guild_system.active_quests[qid]), int(q.get("required_amount", 1))],
			})
	var story_active := StoryQuests.get_active_quest_id()
	if story_active != "":
		var q := StoryQuests.get_quest(story_active)
		out.append({
			"title": String(q.get("title", story_active)),
			"progress": StoryQuests.get_progress_text(story_active),
		})
	Events.quests_synced.emit(out)


## Бонусы заточки надетых вещей: оружие — к урону, броня/щит/шлем — к защите.
func _equipped_enchant_bonus() -> Vector2i:
	var dmg := 0
	var def := 0
	var wpn := Inventory.get_equipped(InventorySystem.SLOT_WEAPON)
	if wpn != "":
		dmg += get_enchant_level(wpn)
	for slot in [InventorySystem.SLOT_HELMET, InventorySystem.SLOT_CHEST, InventorySystem.SLOT_SHIELD]:
		var it := Inventory.get_equipped(slot)
		if it != "":
			def += get_enchant_level(it)
	return Vector2i(dmg, def)


## Полный бонус оружия для формул боя: база Inventory + заточка + эликсир.
func _weapon_bonus_total() -> int:
	return Inventory.total_damage_bonus() + _equipped_enchant_bonus().x + Crafting.get_damage_buff()


## Номинальный урон без броска (для профиля и тестов): база + оружие + эффекты.
## Постоянные улучшения upgrade_* прибавляются здесь же; процентный бафф
## «Эликсира Бездны» (+40%) применяется поверх итога, пока активен.
func get_player_damage() -> int:
	var dmg := base_damage + _weapon_bonus_total() + int(upgrade_bonuses.get("damage", 0)) + int(_skill_bonus(&"melee_dmg")) + _oil_gift_damage()
	if _buff_active("elixir_abyss"):
		dmg = roundi(dmg * (1.0 + float(STATION_USE["elixir_abyss"]["damage_pct"]) / 100.0))
	return dmg


## Бонус к урону от масла на клинке и от даров девушек (подарки/масла).
func _oil_gift_damage() -> int:
	var bonus := 0
	if oil_magic != null:
		bonus += oil_magic.get_bonus_damage()
	bonus += int(_gift_bonuses().get("damage", 0))
	return bonus


## Суммарные бонусы от подарков девушкам (0, если система ещё не создана).
func _gift_bonuses() -> Dictionary:
	if maidens_gifts == null:
		return {"max_hp": 0, "damage": 0, "defense": 0, "poison_resist": 0.0}
	return maidens_gifts.get_total_bonuses()


## Сопротивление героя яду для PoisonSystem: броня каталога + улучшения +
## эликсиры + дары Аурелии.
func _hero_poison_resist() -> float:
	var total: float = ItemCatalogCore.get_equipped_poison_resist(Inventory)
	total += CatalogCraftUpgradesPack.get_upgrade_float("poison_resist")
	if oil_magic != null:
		total += oil_magic.get_bonus_poison_resist()
	total += float(_gift_bonuses().get("poison_resist", 0.0))
	return clampf(total, 0.0, PoisonSystem.MAX_RESIST)


## Яд при ударе: ядовитое оружие (каталог ч.2, + шанс улучшения
## «Ядовитая заточка») и масло на клинке. Каждый источник — свой бросок.
func _apply_poison_on_hit(target: Node) -> void:
	if target == null or poison_system == null:
		return
	var w_poison: Dictionary = ItemCatalogCore.get_equipped_weapon_poison(Inventory)
	if not w_poison.is_empty():
		var chance: float = float(w_poison.get("chance", 0.0)) + CatalogCraftUpgradesPack.get_upgrade_float("poison_chance_add")
		if rng.randf() < clampf(chance, 0.0, 1.0):
			poison_system.apply_poison_to_monster(target,
				float(w_poison.get("dps", 3.0)), float(w_poison.get("duration", 4.0)),
				int(w_poison.get("stacks", 1)))
	if oil_magic != null:
		var oil_hit: Dictionary = oil_magic.get_oil_poison_hit()
		if not oil_hit.is_empty() and rng.randf() < float(oil_hit.get("chance", 0.0)):
			poison_system.apply_poison_to_monster(target,
				float(oil_hit.get("dps", 4.0)), float(oil_hit.get("duration", 5.0)),
				int(oil_hit.get("stacks", 1)))


## Категория монстра для бонусов древа (beast/golem/abyss/boss_dmg_pct).
## Босс игры — Жнец Бездны (abyss_reaver); твари Бездны — он же (разлом).
func _monster_damage_mult(monster_id: String) -> float:
	var mult := 1.0
	match monster_id:
		"shadow_hound", "ash_crawler", "gloam_stalker":
			mult *= 1.0 + _skill_bonus(&"beast_dmg_pct")
		"crystal_golem":
			mult *= 1.0 + _skill_bonus(&"golem_dmg_pct")
		"abyss_reaver":
			mult *= 1.0 + _skill_bonus(&"abyss_dmg_pct")
			mult *= 1.0 + _skill_bonus(&"boss_dmg_pct")
	return mult


## Фактический урон одного удара: BalanceSystem — разброс ±10% и крит ×1.5.
## Древо: плоский melee_dmg — в базу броска, crit_chance/crit_mult — в бросок,
## по типу цели — множитель поверх (target передаёт player.gd, может быть null).
func roll_player_hit_damage(target: Node = null) -> int:
	var crit_chance := 0.10 + _skill_bonus(&"crit_chance")
	if oil_magic != null:
		crit_chance += oil_magic.get_bonus_crit_pct()
	var dmg := BalanceSystem.player_hit_damage(player_level,
		_weapon_bonus_total() + int(upgrade_bonuses.get("damage", 0)) + int(_skill_bonus(&"melee_dmg")) + _oil_gift_damage(), rng,
		crit_chance, BalanceSystem.CRIT_MULTIPLIER + _skill_bonus(&"crit_mult"))
	if target != null:
		var tmult := _monster_damage_mult(String(target.get("monster_id")))
		if tmult != 1.0:
			dmg = maxi(1, roundi(float(dmg) * tmult))
		_apply_poison_on_hit(target)
	# Зов следопыта (Spells): дополнительный шанс крита поверх броска.
	if _now_sec() < _spell_crit_until and rng.randf() < _spell_crit_bonus:
		dmg = roundi(dmg * BalanceSystem.CRIT_MULTIPLIER)
	if _buff_active("elixir_abyss"):
		dmg = roundi(dmg * (1.0 + float(STATION_USE["elixir_abyss"]["damage_pct"]) / 100.0))
	return dmg


## Этап 1: максимум выносливости героя (100 + 5 за уровень).
func get_player_stamina_max() -> float:
	return CombatStatusData.STAMINA_BASE + float(maxi(player_level, 1) - 1) * CombatStatusData.STAMINA_PER_LEVEL


## Глянцевый HUD: текущая выносливость героя (через player._combat).
func get_player_stamina() -> float:
	if player != null and player.has_method("get_stamina"):
		return float(player.get_stamina())
	return 0.0


## Этап 1: тип урона героя — по оружию в руке (obsidian_blade — тьма,
## остальное живое оружие — физический; без оружия — физический).
func get_player_damage_type() -> int:
	return CombatStatusData.damage_type_of(Inventory.get_equipped(InventorySystem.SLOT_WEAPON))


func get_player_defense() -> int:
	var def := Inventory.total_defense() + _equipped_enchant_bonus().y + int(upgrade_bonuses.get("defense", 0)) + int(_skill_bonus(&"def"))
	if oil_magic != null:
		def += oil_magic.get_bonus_defense()
	def += int(_gift_bonuses().get("defense", 0))
	# Твёрдый щит (h_c1_shield_hand): +2 только когда щит надет.
	if Inventory.get_equipped(InventorySystem.SLOT_SHIELD) != "":
		def += int(_skill_bonus(&"shield_def"))
	if _now_sec() < _ward_defense_until:
		def += 6 # Каменный оберег (Spells)
	return def


## Барьер заклинаний (вызывает player.take_damage ДО снятия HP):
## поглощает до _barrier_hp урона, возвращает остаток.
func absorb_spell_barrier(amount: int) -> int:
	if amount <= 0 or _barrier_hp <= 0:
		return amount
	var absorbed := mini(_barrier_hp, amount)
	_barrier_hp -= absorbed
	return amount - absorbed


func _now_sec() -> float:
	return Time.get_ticks_msec() / 1000.0


## Отметка боя: герой бьёт или получает урон (для combat_state_changed).
func _note_combat() -> void:
	_last_combat_sec = _now_sec()
	if not _in_combat:
		_in_combat = true
		Events.combat_state_changed.emit(true)


## Множитель скорости атаки героя (улучшение «Усиленная рукоять» и т.п.).
func get_attack_speed_mult() -> float:
	var mult := 1.0 + float(int(upgrade_bonuses.get("attack_speed_pct", 0))) / 100.0 + _skill_bonus(&"attack_speed_pct")
	if oil_magic != null:
		mult += oil_magic.get_bonus_attack_speed_pct()
	return mult


## Множитель скорости ходьбы от древа (move_speed_pct суммарно; навык
## «Попутный ветер» по desc — вне боя, но бонусы суммируются в один словарь,
## поэтому множитель общий — приближение зафиксировано в EVENT_MAP).
func get_move_speed_mult() -> float:
	var mult := 1.0 + _skill_bonus(&"move_speed_pct")
	if oil_magic != null:
		mult += oil_magic.get_bonus_move_speed_pct()
	return mult


## Вампиризм: доля нанесённого урона возвращается здоровьем (улучшения +
## активный «Эликсир Бездны»). Вызывает player.gd после успешного удара.
func apply_lifesteal(damage_dealt: int) -> void:
	if damage_dealt > 0:
		_note_combat()
	var pct := int(upgrade_bonuses.get("lifesteal_pct", 0))
	if _buff_active("elixir_abyss"):
		pct += int(STATION_USE["elixir_abyss"]["lifesteal_pct"])
	var total_pct := float(pct) / 100.0 + _skill_bonus(&"lifesteal_pct")
	if oil_magic != null:
		total_pct += oil_magic.get_bonus_lifesteal_pct()
	if total_pct <= 0.0 or damage_dealt <= 0 or player_hp <= 0:
		return
	var heal := int(float(damage_dealt) * total_pct)
	if heal > 0 and player_hp < player_max_hp:
		set_player_hp(player_hp + heal)


## Тост достижения: имя берём из справочника AchievementSystem.
func _on_achievement_unlocked(ach_id: String) -> void:
	if hud == null:
		return
	for a in Achievements.get_all():
		if String(a["id"]) == ach_id:
			hud.show_achievement_toast(String(a["name"]))
			return


func set_player_hp(value: int) -> void:
	# HP героя живёт в Progress: абсолютное значение переводим в урон или
	# лечение; зеркала и HUD обновит обработчик hero_hp_changed.
	var target := clampi(value, 0, player_max_hp)
	var current := Progress.get_hp()
	if target < current:
		_note_combat()
		Progress.apply_damage(current - target, "")
	elif target > current:
		Progress.heal(target - current)


func set_ui_open(value: bool) -> void:
	ui_open = value
	# Пульт Events: закрытие окон разговора — конец взаимодействия с NPC
	# (set_ui_open(false) зовут все пути закрытия панелей и окон).
	if not value and _events_npc_id != "":
		Events.npc_interaction_ended.emit(_events_npc_id, _events_npc_kind)
		_events_npc_id = ""
		_events_npc_kind = &""


func add_xp(amount: int) -> void:
	# Опыт начисляет система «Прогресс»; зеркала обновятся по её событиям
	# (xp_gained / hero_leveled_up), сообщение и достижение — в обработчике апа.
	Progress.gain_xp(amount, &"main")


func _sync_guild_mirror() -> void:
	guild_xp = guild_system.guild_points
	guild_rank_index = int(guild_system.current_rank)
	guild_rank_name = guild_system.get_rank_name()


func _update_rank() -> void:
	_sync_guild_mirror()


func _on_guild_rank_up(_new_rank: int) -> void:
	Events.guild_rank_up.emit(int(_new_rank))
	_sync_guild_mirror()
	StoryQuests.set_guild_rank(guild_rank_name)
	Achievements.notify_rank_changed(guild_rank_name)
	show_message("Ранг в «Гильдии авантюристов» повышен до %s!" % guild_rank_name)
	if hud:
		hud.refresh()


## Пульт Events: зеркало сдачи задания доски (у GuildSystem ДВА аргумента).
func _on_events_quest_completed(quest_id: String, reward: Dictionary) -> void:
	Events.quest_completed.emit(quest_id, reward)


## Пульт Events: зеркало прогресса задания доски.
func _on_events_quest_progress(quest_id: String, current: int, required: int) -> void:
	Events.quest_progress_updated.emit(quest_id, current, required)


## Пульт Events: владелец золота исполняет запросы на его изменение.
## Списание, на которое золота не хватает, отклоняется без изменения суммы
## (gold_changed при этом не объявляется; само изменение объявит сеттер).
func _on_gold_change_requested(delta: int, _reason: StringName) -> void:
	if delta < 0 and gold + delta < 0:
		return
	gold += delta


## Тонкий адаптер начисления очков гильдии для сюжетных наград.
## У GuildSystem (Gemini) публичного метода «добавить очки» нет: очки
## начисляет только complete_quest() заданий доски, а пересчёт ранга у него
## приватный (_check_rank_up). Файл Gemini НЕ трогаем — здесь повторяем его
## же логику снаружи: прибавляем guild_points, сверяемся с публичной таблицей
## RANK_THRESHOLDS, при повышении выставляем current_rank и шлём rank_up
## (его обработчик синхронизирует зеркало и сообщает ранг сюжетной системе).
func add_guild_points(amount: int) -> void:
	# Бонус древа gp_bonus_pct: очки гильдии начисляются с надбавкой.
	if amount > 0 and _skill_bonus(&"gp_bonus_pct") > 0.0:
		amount = maxi(1, roundi(float(amount) * (1.0 + _skill_bonus(&"gp_bonus_pct"))))
	if amount <= 0:
		return
	guild_system.guild_points += amount
	var new_rank := int(guild_system.current_rank)
	for r in GuildSystem.RANK_THRESHOLDS.keys():
		if guild_system.guild_points >= int(GuildSystem.RANK_THRESHOLDS[r]):
			new_rank = maxi(new_rank, int(r))
	if new_rank > int(guild_system.current_rank):
		guild_system.current_rank = new_rank as GuildSystem.Rank
		guild_system.rank_up.emit(guild_system.current_rank)
	_sync_guild_mirror()
	StoryQuests.set_guild_rank(guild_rank_name)
	if hud:
		hud.refresh()


# ---------------------------------------------------------------- временные эффекты (расходники станций)
## Абсолютные игровые минуты по TimeSystem (для сроков баффов).
func _now_abs_minutes() -> float:
	var t := TimeSystem.now()
	return float(int(t.get("day", 1))) * 1440.0 + float(int(t.get("hour", 0))) * 60.0 + float(int(t.get("minute", 0)))


func _buff_active(buff_id: String) -> bool:
	if not _buffs.has(buff_id):
		return false
	return float(Dictionary(_buffs[buff_id]).get("until", 0.0)) > _now_abs_minutes()


## Суммарный временный бонус к макс. HP от активных эффектов (рагу охотника).
func _active_max_hp_bonus() -> int:
	var total := 0
	for buff_id in _buffs.keys():
		if _buff_active(String(buff_id)):
			total += int(Dictionary(_buffs[buff_id]).get("max_hp_bonus", 0))
	total += CatalogCraftUpgradesPack.get_upgrade_int("max_hp")
	total += int(_gift_bonuses().get("max_hp", 0))
	return total


## Срок истёк — убрать баффы; при смене бонуса макс. HP пересчитать статы.
func _process_buffs() -> void:
	if _buffs.is_empty():
		return
	var now_abs := _now_abs_minutes()
	var expired := false
	for buff_id in _buffs.keys():
		if float(Dictionary(_buffs[buff_id]).get("until", 0.0)) <= now_abs:
			_buffs.erase(buff_id)
			expired = true
	if expired:
		_recalc_stats(false)
		if player_hp > player_max_hp:
			set_player_hp(player_max_hp)
		if hud:
			hud.refresh()


## Свет героя от факела/фонаря/эликсира зрения: радиус — наибольший из
## активных, энергия — пока горит хоть один источник.
func _update_hero_light() -> void:
	if _hero_light == null:
		return
	var scale_mult := 0.0
	for buff_id in ["torch_resin", "lantern_miner", "elixir_deepsight"]:
		if _buff_active(buff_id):
			scale_mult = maxf(scale_mult, float(Dictionary(STATION_USE[buff_id]).get("light", 0.0)))
	if _now_sec() < _spell_light_until:
		scale_mult = maxf(scale_mult, 1.8) # Свет Печати (Spells)
	if scale_mult > 0.0:
		_hero_light.energy = 0.55
		# texture_scale ~ радиус в тайлах (текстура 64px): бонус древа прибавляем как есть.
		_hero_light.texture_scale = 2.2 * scale_mult + _skill_bonus(&"light_radius_add")
	else:
		_hero_light.energy = 0.0


# ---------------------------------------------------------------- story quests
## Награда сюжетного задания от StoryQuests: золото применяем здесь, опыт
## начислит Progress по Events.story_quest_completed, очки гильдии — через
## адаптер выше; предметы система уже выдала в Inventory.
func _on_story_rewards_granted(reward: Dictionary) -> void:
	gold += int(reward.get("gold", 0))
	Achievements.notify_gold_earned(int(reward.get("gold", 0)))
	add_guild_points(int(reward.get("guild_points", 0)))
	if hud:
		hud.refresh()


func _story_reward_text(reward: Dictionary) -> String:
	var parts: Array[String] = ["%d золота" % int(reward.get("gold", 0)),
		"%d опыта" % int(reward.get("xp", 0)), "%d гильд. опыта" % int(reward.get("guild_points", 0))]
	var items: Dictionary = reward.get("items", {})
	for item_id in items.keys():
		var info := Inventory.get_item_info(String(item_id))
		if not info.is_empty():
			parts.append("вещь: %s" % String(info["name"]))
	return ", ".join(parts)


## Пролог story_01 (аудит part 2 — стартовое трение): Фёдор отдаёт Антонио
## отцовский топор — иначе дерево для первого задания недоступно (топор 40 з.,
## у героя на старте 35), а диалог про топор вообще не упоминает.
func _on_story_quest_started(quest_id: String) -> void:
	_emit_story_sync()
	if quest_id != "story_01":
		return
	if Inventory.get_count("tool_axe") > 0:
		return
	Inventory.add_item("tool_axe", 1)
	show_message("Фёдор отдал тебе топор отца: «Он давно ждал твою руку».")
	if hud:
		hud.refresh()


func _on_story_quest_completed(quest_id: String, reward: Dictionary) -> void:
	# Пульт Events: зеркало завершения сюжетного задания (опыт — Progress).
	Events.story_quest_completed.emit(quest_id, reward)
	_emit_story_sync()
	Achievements.notify_story_quest_completed(quest_id)
	var q := StoryQuests.get_quest(quest_id)
	var title := String(q.get("title", quest_id))
	var reward_text := _story_reward_text(reward)
	quest_history.append({
		"id": quest_id, "title": title, "day": game_day,
		"reward_text": reward_text,
	})
	play_sfx(SFX_COINS, 1.1)
	var kind_label := "Сюжетное задание" if String(q.get("category", "story")) == "story" else "Задание"
	show_message("%s выполнено: «%s»! Награда: %s." % [kind_label, title, reward_text])
	if hud:
		hud.refresh()


func _on_story_progress_changed(_quest_id: String) -> void:
	if hud:
		hud.refresh()


func _on_story_quest_unlocked(_quest_id: String) -> void:
	if hud:
		hud.refresh()


## Текст трекера сюжета для HUD и профиля: активное задание с прогрессом
## или подсказка, у кого берётся следующее.
func get_story_tracker_text() -> String:
	var active_id := StoryQuests.get_active_quest_id()
	if active_id != "":
		var q := StoryQuests.get_quest(active_id)
		var prog := StoryQuests.get_progress_text(active_id).replace("\n", "; ")
		var kind_label := "Сюжет" if String(q.get("category", "story")) == "story" else "Задание"
		return "%s: «%s» — %s" % [kind_label, String(q.get("title", active_id)), prog]
	var avail := StoryQuests.get_available_quests()
	for q_var in avail:
		var q0: Dictionary = q_var
		if String(q0.get("category", "story")) != "story":
			continue
		var giver := String(q0.get("giver", ""))
		var gname := String(StoryQuestSystem.NPC_NAMES.get(giver, giver))
		return "Сюжет: «%s» — выдаёт %s" % [String(q0.get("title", "")), gname]
	return ""


## Разговор с сюжетным NPC. Возвращает true, если разговор обработан сюжетом
## (диалог выдачи/сдачи показан или шаг «поговорить» засчитан); false —
## вызывающий показывает обычную реакцию NPC (торговля, справка и т.п.).
func talk_to_npc(npc_id: String) -> bool:
	# 1) У этого NPC есть доступное задание — выдача.
	# Только если нет активного задания: активно только одно, а start_quest
	# при активном вернул бы false — и ветка 1 всё равно вернула бы true,
	# закрыв сдачу/шаги активного задания. До сценария доступных заданий
	# было не больше одного на всех, а side-квесты (части 1–3) сделали
	# доступных заданий у одного NPC несколько — без guard'а story_01
	# нельзя было сдать (регрессия, автотесты 346/16, 2026-12-08).
	if StoryQuests.get_active_quest_id() == "":
		for q in StoryQuests.get_available_quests():
			if String(q["giver"]) != npc_id:
				continue
			var qid := String(q["id"])
			var title := String(q["title"])
			var lines := StoryQuests.get_dialogue(qid, "intro")
			var kind_label := "Сюжетное задание" if String(q.get("category", "story")) == "story" else "Задание"
			if lines.is_empty():
				# Диалогов у заданий 4–10 и у sq/job/leg нет: выдаём сразу, с описанием.
				StoryQuests.start_quest(qid)
				show_message("%s принято: «%s». %s" % [kind_label, title, String(q["description"])])
			else:
				hud.show_story_dialogue(lines, func() -> void:
					Events.dialogue_finished.emit(npc_id)
					StoryQuests.start_quest(qid)
					show_message("%s принято: «%s»" % [kind_label, title])
					if hud:
						hud.refresh())
			if hud:
				hud.refresh()
			return true
	var active_id := StoryQuests.get_active_quest_id()
	if active_id == "":
		return false
	# 2) Активное задание готово к сдаче именно у этого NPC.
	if StoryQuests.can_turn_in(active_id) and StoryQuests.get_turn_in_npc(active_id) == npc_id:
		var lines2 := StoryQuests.get_dialogue(active_id, "turn_in")
		if lines2.is_empty():
			StoryQuests.try_turn_in(active_id, npc_id)
			StoryQuests.notify_talked_to(npc_id)
		else:
			hud.show_story_dialogue(lines2, func() -> void:
				Events.dialogue_finished.emit(npc_id)
				StoryQuests.try_turn_in(active_id, npc_id)
				StoryQuests.notify_talked_to(npc_id)
				if hud:
					hud.refresh())
		if hud:
			hud.refresh()
		return true
	# 3) Шаг «поговорить» с этим NPC: засчитываем, если прогресс реально сдвинулся.
	var prog_before := StoryQuests.get_progress_text(active_id)
	StoryQuests.notify_talked_to(npc_id)
	if StoryQuests.get_progress_text(active_id) != prog_before:
		if hud:
			hud.refresh()
		return true
	return false


# ---------------------------------------------------------------- resources & items (всё — через Inventory)
func add_resource(kind: String, amount: int) -> void:
	Inventory.add_item(kind, amount)
	Achievements.notify_gathered(kind, amount)
	if hud:
		hud.refresh()


func get_resource_count(kind: String) -> int:
	return Inventory.get_count(kind)


## Слот экипировки предмета: из базы, а у инструментов без ключа slot —
## слот "tool" (рука героя).
func _equip_slot_for(item_id: String) -> String:
	var info := Inventory.get_item_info(item_id)
	var slot := String(info.get("slot", ""))
	if slot == "" and String(info.get("type", "")) == "tool":
		slot = "tool"
	return slot


## Вещь принадлежит герою: лежит в сумке или надета в своём слоте.
func is_item_owned(item_id: String) -> bool:
	if Inventory.get_count(item_id) > 0:
		return true
	var slot := _equip_slot_for(item_id)
	if slot != "":
		return Inventory.get_equipped(slot) == item_id
	return false


func toggle_equip(item_id: String) -> bool:
	var info := Inventory.get_item_info(item_id)
	var slot := _equip_slot_for(item_id)
	if slot == "":
		return false
	var ok := false
	if Inventory.get_equipped(slot) == item_id:
		ok = Inventory.unequip(slot)
		if ok:
			show_message("Убрано из руки: %s" % String(info["name"]) if slot == "tool" else "Снято: %s" % String(info["name"]))
	else:
		ok = Inventory.equip(item_id)
		if ok:
			show_message("В руке: %s" % String(info["name"]) if slot == "tool" else "Надето: %s" % String(info["name"]))
	if ok:
		if player and player.has_method("refresh_equipment"):
			player.refresh_equipment()
		if hud:
			hud.refresh()
	return ok


func buy_item(item_id: String) -> bool:
	var info := Inventory.get_item_info(item_id)
	if info.is_empty() or is_item_owned(item_id):
		return false
	# Фикс аудита №5: гейт по рангу гильдии прямо в buy_item (по проектной
	# таблице SHOP_GEAR_RANKS), а не только на витрине Марты.
	if SHOP_GEAR_RANKS.has(item_id) and guild_rank_index < int(SHOP_GEAR_RANKS[item_id]):
		show_message("«%s» продаётся с ранга %s. Ваш ранг: %s." % [
			String(info["name"]), Data.rank_name(int(SHOP_GEAR_RANKS[item_id])), guild_rank_name])
		return false
	var price := int(info["price"])
	if gold < price:
		show_message("Не хватает золота: нужно %d, у вас %d." % [price, gold])
		return false
	gold -= price
	Inventory.add_item(item_id)
	play_sfx(SFX_COINS, 1.0)
	show_message("Куплено: %s" % String(info["name"]))
	if hud:
		hud.refresh()
	return true


## Продажа всех ресурсов торговцу: покупка — по полной цене базы
## InventorySystem, продажа — BalanceSystem.sell_price (50% базовой цены).
func sell_all_resources() -> int:
	var total := 0
	for kind in Data.RESOURCE_ORDER:
		var count := Inventory.get_count(kind)
		if count <= 0:
			continue
		total += count * BalanceSystem.sell_price(int(Inventory.get_item_info(kind)["price"]))
		Inventory.remove_item(kind, count)
	if total > 0:
		gold += total
		Achievements.notify_gold_earned(total)
		play_sfx(SFX_COINS, 1.0)
		show_message("Продано ресурсов на %d золота." % total)
	if hud:
		hud.refresh()
	return total


# ---------------------------------------------------------------- quests
func _reward_text_from_dict(reward: Dictionary) -> String:
	var parts: Array[String] = ["%d золота" % int(reward.get("gold", 0)), "%d опыта" % int(reward.get("exp", 0)), "%d гильд. опыта" % int(reward.get("guild_points", 0))]
	var item_id := String(reward.get("item", ""))
	if item_id != "":
		var info := Inventory.get_item_info(item_id)
		if not info.is_empty():
			parts.append("вещь: %s" % String(info["name"]))
	return ", ".join(parts)


func _quest_reward_text(qid: String) -> String:
	return _reward_text_from_dict(guild_system.quests_db[qid]["reward"])


## Для GATHER/DELIVER прогресс = сколько целевого ресурса сейчас в инвентаре.
func _sync_gather_progress() -> void:
	for qid in guild_system.active_quests.keys():
		var q: Dictionary = guild_system.quests_db[qid]
		if int(q["type"]) != GuildSystem.QuestType.KILL:
			var have := Inventory.get_count(String(q["target"]))
			var cur := int(guild_system.active_quests[qid])
			if have > cur:
				guild_system.add_progress(qid, have - cur)


func _quest_progress_text(qid: String) -> String:
	var q: Dictionary = guild_system.quests_db[qid]
	var required := int(q["required_amount"])
	if int(q["type"]) == GuildSystem.QuestType.KILL:
		return "Побед: %d / %d" % [int(guild_system.active_quests.get(qid, 0)), required]
	return "%s: %d/%d" % [String(Inventory.get_item_info(String(q["target"]))["name"]),
		Inventory.get_count(String(q["target"])), required]


func quest_ready(qid: String) -> bool:
	_sync_gather_progress()
	if not guild_system.is_quest_ready(qid):
		return false
	var q: Dictionary = guild_system.quests_db[qid]
	if int(q["type"]) != GuildSystem.QuestType.KILL:
		return Inventory.get_count(String(q["target"])) >= int(q["required_amount"])
	return true


func accept_quest(qid: String) -> bool:
	if not guild_system.quests_db.has(qid):
		return false
	if guild_system.active_quests.has(qid):
		return false
	# Фикс аудита экономики: задание доски — одноразовое. Повторный приём
	# того же задания после сдачи (эксплойт «купил у Марты → сдал → +золото
	# и +очки гильдии бесконечно») запрещён; повтор возможен только через
	# платное обновление доски у Эдварда (refresh_board_paid чистит
	# completed_quest_ids — теперь это реальный сброс, а не фикция).
	if completed_quest_ids.has(qid):
		show_message("Это задание уже выполнено. Эдвард может вывесить свежие контракты — спросите про обновление доски.")
		return false
	var need_rank := int(guild_system.quests_db[qid]["required_rank"])
	if guild_rank_index < need_rank:
		show_message("Нужен ранг %s. Ваш ранг: %s. Выполняйте задания доступного ранга." % [
			Data.rank_name(need_rank), guild_rank_name])
		if hud:
			hud.show_dialog("Доска заданий", "Это задание доступно с ранга %s. Ваш текущий ранг — %s.\nВыполняйте задания своего ранга, чтобы повысить его." % [
				Data.rank_name(need_rank), guild_rank_name])
		return false
	if guild_system.take_quest(qid):
		show_message("Задание принято: %s" % String(guild_system.quests_db[qid]["title"]))
		if hud:
			hud.refresh()
		return true
	return false


func turn_in_quest(qid: String) -> bool:
	if not quest_ready(qid):
		return false
	var q: Dictionary = guild_system.quests_db[qid]
	if int(q["type"]) != GuildSystem.QuestType.KILL:
		Inventory.remove_item(String(q["target"]), int(q["required_amount"]))
	var reward: Dictionary = guild_system.complete_quest(qid, game_day)
	if reward.is_empty():
		return false
	gold += int(reward.get("gold", 0))
	Achievements.notify_gold_earned(int(reward.get("gold", 0)))
	Achievements.notify_board_quest_completed()
	var item_id := String(reward.get("item", ""))
	if item_id != "":
		Inventory.add_item(item_id)
	if not completed_quest_ids.has(qid):
		completed_quest_ids.append(qid)
	quest_history.append({
		"id": qid, "title": String(q["title"]), "day": game_day,
		"reward_text": _reward_text_from_dict(reward),
	})
	# Опыт начислит Progress по Events.quest_completed (мост выше).
	_sync_guild_mirror()
	play_sfx(SFX_COINS, 1.1)
	show_message("Задание выполнено: %s. Награда получена." % String(q["title"]))
	if hud:
		hud.refresh()
	return true


func get_all_quests() -> Array:
	_sync_gather_progress()
	var out: Array = []
	for qid in QUEST_ORDER:
		var q: Dictionary = guild_system.quests_db[qid]
		var is_active: bool = guild_system.active_quests.has(qid)
		var status := "active" if is_active else "available"
		var status_text := "активно" if is_active else "доступно"
		if is_active:
			status_text += " (%s)" % _quest_progress_text(qid)
			if quest_ready(qid):
				status_text += " — можно сдать"
		elif completed_quest_ids.has(qid):
			status_text += " (уже выполнялось)"
		out.append({
			"id": qid, "title": String(q["title"]), "desc": String(q["description"]),
			"rank_name": Data.rank_name(int(q["required_rank"])), "rank_ok": guild_rank_index >= int(q["required_rank"]),
			"reward_text": _quest_reward_text(qid), "status": status,
			"status_text": status_text, "ready": quest_ready(qid),
			"progress_text": _quest_progress_text(qid),
		})
	return out


func get_active_quests() -> Array:
	var out: Array = []
	for q in get_all_quests():
		if String(q["status"]) == "active":
			out.append(q)
	return out


# ---------------------------------------------------------------- zones
## Переход между зонами через портал/дверь: ворота ZoneGateSystem (часть 2)
## проверяют ранг/квест/предмет ТОЛЬКО на входе с внешней стороны; обратный
## путь всегда открыт, а прямые load_zone (сейвы, восстановление) ворота
## не проходят. При отказе — hint игроку, переход не ставится в очередь.
func request_zone_change(zone_id: String, spawn_cell: Vector2i) -> void:
	if _changing:
		return
	if ZoneGateSystem.is_gated(zone_id):
		var gates := ZoneGateSystem.new()
		var rank_idx := int(guild_system.current_rank) if guild_system != null else 0
		var ok := gates.request_transition(current_zone, zone_id, rank_idx,
			StoryQuests.get_completed_ids(),
			func(item_id: String) -> bool: return ZoneGateSystem._has_required_item(item_id))
		if not ok:
			return
	_changing = true
	# Токен поколения переходов: смерть (respawn_player) увеличивает токен,
	# и отложенный переход, запрошенный до смерти, молча отменяется —
	# респавн остаётся единственным перемещением после смерти (фикс аудита).
	call_deferred("_do_zone_change", zone_id, spawn_cell, _transition_token)


func _do_zone_change(zone_id: String, spawn_cell: Vector2i, token: int) -> void:
	_changing = false
	if token != _transition_token:
		return # переход отменён смертью игрока
	load_zone(zone_id, spawn_cell)


## Подсказка при входе в глубокие уровни шахты без света (аудит part 2):
## темнота 0.72–0.92, а ближайший стационарный фонарь — в 14–18 клетках
## от лестницы подъёма (47, 69): в темноте легко не заметить dread_miner.
func _mine_light_warning_needed(zone_id: String) -> bool:
	if zone_id != "mine_depth_3" and zone_id != "mine_depth_4" and zone_id != "mine_depth_5":
		return false
	# Активный свет: бафф факела/фонаря/эликсира зрения.
	for key in _buffs.keys():
		var fx: Dictionary = _buffs[key]
		if fx.has("light") and float(fx.get("until", 0.0)) > _now_abs_minutes():
			return false
	# Свет Печати активен.
	if _now_sec() < _spell_light_until:
		return false
	# Свет в сумке.
	if Inventory.get_count("torch_resin") > 0 or Inventory.get_count("lantern_miner") > 0 or Inventory.get_count("elixir_deepsight") > 0:
		return false
	return true


## Есть ли стена между двумя точками мира (для атаки сквозь стены, аудит):
## идём по клеткам отрезка; конечные клетки не проверяем (в них стоят боец и цель).
func has_wall_between(a: Vector2, b: Vector2) -> bool:
	if ground == null:
		return false
	var ca := ground.local_to_map(a)
	var cb := ground.local_to_map(b)
	var dx := cb.x - ca.x
	var dy := cb.y - ca.y
	var steps := maxi(absi(dx), absi(dy))
	if steps <= 1:
		return false
	for i in range(1, steps):
		var t := float(i) / float(steps)
		var cell := Vector2i(ca.x + int(roundf(float(dx) * t)), ca.y + int(roundf(float(dy) * t)))
		if _grid_walls.has(cell):
			return true
	return false


func load_zone(zone_id: String, spawn_cell: Vector2i) -> void:
	var from_zone := current_zone
	current_zone = zone_id
	current_zone_title = String(ZONE_TITLES[zone_id])
	var size: Vector2i = ZONE_SIZES[zone_id]
	current_bounds = Rect2i(0, 0, size.x, size.y)
	_walkers.clear()
	_dig_nodes.clear()
	_trees.clear()
	_corpse_nodes.clear()
	_life_actors.clear() # узлы жителей умирают вместе со старым миром зоны
	_grid_walls.clear()
	# Откат молитвы переносим между зонами (игрок пересоздаётся в _spawn_player).
	if player != null and is_instance_valid(player):
		var old_prayer := player.get_node_or_null("Prayer") as Node
		if old_prayer != null and old_prayer.has_method("get_cooldown_left"):
			_prayer_cooldown_carry = float(old_prayer.get_cooldown_left())
	if ground:
		remove_child(ground)
		ground.free()
		ground = null
	if walls_layer:
		remove_child(walls_layer)
		walls_layer.free()
		walls_layer = null
	if world:
		remove_child(world)
		world.free()
	monster = null
	_build_ground(zone_id, size)
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	if CAVE_ZONES.has(zone_id):
		_build_cave_walls(zone_id, size)
	_register_zone_spawns(zone_id)
	_build_zone_objects(zone_id)
	# Жилы каталога (ч.1–4) и глубинные жилы шахты (ч.5) — после объектов зоны
	# (снап к полу пещер читает _grid_walls, заполненную выше).
	if world_sources != null:
		world_sources.spawn_for_zone(self, zone_id)
	if mine_overhaul != null:
		mine_overhaul.spawn_for_zone(self, zone_id)
	# Лесные девы — после объектов зоны (спавн в своей зоне по клеткам данных).
	if forest_maidens != null:
		forest_maidens.spawn_for_zone(self, zone_id)
	# Новые NPC сценария — после дев (спавн в своей зоне по NEW_NPC_SPAWNS).
	if new_npcs != null:
		new_npcs.spawn_for_zone(self, zone_id)
	# Сетка навигации зоны для Steering (монстры и жители).
	Steering.set_grid(_grid_walls, size, Vector2i.ZERO)
	# Сейв со старой раскладки может хранить клетку, ставшую стеной
	# (дом/дверь переехали): сдвигаем спавн к ближайшей свободной.
	var safe_spawn := Steering.snap_free(spawn_cell, 12)
	if safe_spawn != Steering.NO_CELL:
		spawn_cell = safe_spawn
	_spawn_player(spawn_cell)
	# Оборотень + стаи волков (WolfPackSpawner, Gemini v2): после спавна
	# игрока — оборотню нужна клетка входа для выбора дальнего спота.
	WolfPackSpawner.spawn_for_zone(self, zone_id, spawn_cell)
	_spawn_corpse_nodes_for_zone(zone_id)
	_update_music_for_zone(zone_id)
	Achievements.notify_zone_visited(zone_id)
	Events.zone_changed.emit(from_zone, zone_id)
	# Плашка зоны: название + одна строка описания биома (тапы сквозь неё).
	if hud and hud.has_method("show_zone_banner"):
		hud.show_zone_banner(current_zone_title, String(ZONE_SUBTITLES.get(zone_id, "")))
	if _mine_light_warning_needed(zone_id):
		show_message("Здесь почти непроглядная тьма. Без факела или фонаря дальше лучше не идти — свет продаётся у Тома.")
	if hud:
		hud.refresh()
	# Часть 1: звёздное небо — только в интерьерах (fade 0.22 с).
	if _interior_backdrop:
		_interior_backdrop.set_zone(zone_id)


## Регистрация всех спавнов зоны в ZoneState ДО построения: убитые монстры и
## собранные узлы не воскресают при пересборке зоны до срока респавна.
func _register_zone_spawns(zone_id: String) -> void:
	var spawns: Array[Dictionary] = []
	for o in MapLayout.get_zone_objects(String(LAYOUT_KEYS[zone_id])):
		var t := String(o["object"])
		if t.begins_with("spawn_") and t != "spawn_hero" and not t.begins_with("spawn_hero_"):
			spawns.append({"id": _spawn_id(t, o), "kind": "monster"})
	for d in Data.DEPOSITS.get(zone_id, []):
		spawns.append({"id": _spawn_id(String(d["type"]), d), "kind": "node", "charges": 1})
	# Оборотень + стаи волков (WolfPackSpawner, Gemini v2): экстра-спавны
	# регистрируются в ZoneState до register_zone — иначе respawn 7 дней
	# их не видит (мертвые не воскресают, живые не теряются при пересборке).
	spawns.append_array(WolfPackSpawner.get_extra_spawn_records(zone_id))
	ZoneState.register_zone(zone_id, spawns)


func _spawn_id(type_name: String, o: Dictionary) -> String:
	return "%s:%d:%d" % [type_name, int(o["x"]), int(o["y"])]


# Источники тайлсета (индекс = id источника): 0 трава, 1 трава-вар., 2 цветы,
# 3–11 переходы дорожки (центр/стороны/углы), 12 земля, 13 камень, 14 дерево.
func _make_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_shape = TileSet.TILE_SHAPE_SQUARE
	ts.tile_size = Vector2i(32, 32)
	var textures: Array[Texture2D] = [TEX_GRASS, TEX_GRASS_B, TEX_GRASS_FLOWER,
		TEX_PATH_C, TEX_PATH_N, TEX_PATH_S, TEX_PATH_W, TEX_PATH_E,
		TEX_PATH_NW, TEX_PATH_NE, TEX_PATH_SW, TEX_PATH_SE,
		TEX_DIRT, TEX_STONE_FLOOR, TEX_WOOD_FLOOR, TEX_COBBLE]
	for i in textures.size():
		var src := TileSetAtlasSource.new()
		src.texture = textures[i]
		src.texture_region_size = Vector2i(32, 32)
		src.create_tile(Vector2i(0, 0))
		ts.add_source(src, i)
	return ts


## Тайл перехода дорожки по соседям: трава остаётся с тех сторон, где
## дорожка не продолжается (набор переходов LPC terrain atlas).
func _path_tile(path: Dictionary, cell: Vector2i) -> int:
	var miss := {}
	if not path.has(cell + Vector2i(0, -1)):
		miss["n"] = true
	if not path.has(cell + Vector2i(0, 1)):
		miss["s"] = true
	if not path.has(cell + Vector2i(-1, 0)):
		miss["w"] = true
	if not path.has(cell + Vector2i(1, 0)):
		miss["e"] = true
	if miss.is_empty():
		return 3 # path_c
	if miss.size() == 1:
		if miss.has("n"):
			return 4 # path_n
		if miss.has("s"):
			return 5 # path_s
		if miss.has("w"):
			return 6 # path_w
		return 7 # path_e
	if miss.size() == 2:
		if miss.has("n") and miss.has("w"):
			return 8 # path_nw
		if miss.has("n") and miss.has("e"):
			return 9 # path_ne
		if miss.has("s") and miss.has("w"):
			return 10 # path_sw
		if miss.has("s") and miss.has("e"):
			return 11 # path_se
	return 3


## Дороги/полы зоны по биомной карте: клетка -> имя тайла карты.
func _road_cells(zone_id: String) -> Dictionary:
	var out := {}
	for r in MapLayout.ROAD_RECTS.get(String(LAYOUT_KEYS[zone_id]), []):
		for x in range(int(r["x1"]), int(r["x2"]) + 1):
			for y in range(int(r["y1"]), int(r["y2"]) + 1):
				out[Vector2i(x, y)] = String(r["tile"])
	return out


func _build_ground(zone_id: String, size: Vector2i) -> void:
	ground = TileMapLayer.new()
	ground.tile_set = _make_tileset()
	add_child(ground)
	var roads := _road_cells(zone_id)
	var dirt := {}
	for c in roads.keys():
		if String(roads[c]) in ["dirt", "dark_dirt"]:
			dirt[c] = true
	var room := Rect2i(0, 0, size.x, size.y) # интерьер — комната на весь холст зоны
	for x in range(-APRON, size.x + APRON):
		for y in range(-APRON, size.y + APRON):
			var cell := Vector2i(x, y)
			var inside := x >= 0 and y >= 0 and x < size.x and y < size.y
			var src_id := 0
			match zone_id:
				# Расширение мира: луга/чаща/Брод/шпили — трава, как gloam_grove.
				"village", "forest", "forest_2", "forest_3", "hound_forest", "north_forest_1", "north_forest_2", "gloam_grove", "gloam_approach", "west_meadow", "west_thicket", "stoneford_village", "east_spire":
					src_id = 1 if (x * 7 + y * 13) % 5 == 0 else 0
					if (x * 11 + y * 7) % 61 == 0:
						src_id = 2
					if inside and roads.has(cell):
						# Площади — светлая брусчатка cemkalyoncu (источник 15);
						# тёмный stone_floor (13) остался пещерам и Разлому.
						src_id = 15 if String(roads[cell]) == "cobble" else _path_tile(dirt, cell)
				"ash_wastes", "ash_approach", "west_canyon", "east_ashlands":
					# Пепельная земля: равномерный грунт (часть 1 «Сон +
					# предметы + графика карты»: редкие зелёные квадраты
					# grass_b смотрелись как ошибка — трава в пустошах не
					# растёт; дорога — камень 13).
					src_id = 12
					if inside and roads.has(cell):
						src_id = 13 # ash_road — выбитая каменная дорога
				"mine", "mine_depths", "mine_depth_3", "mine_depth_4", "mine_depth_5":
					# Пол пещеры — камень (клетки ROAD_RECTS), вокруг — скала (грунт).
					if inside and roads.has(cell):
						src_id = 12 if (x * 11 + y * 7) % 8 == 0 else 13
					else:
						src_id = 12
				"abyss_rift", "abyss_approach", "east_sanctum":
					src_id = 13 if (inside and roads.has(cell)) else 12
				"guild_interior", "house_interior", "marta_house", "tom_house", "anna_house", "oleg_house", "boris_house", "elder_house", "stoneford_inn_interior", "stoneford_forge_interior", "stoneford_herb_house":
					src_id = 14 if room.has_point(cell) else 13
			ground.set_cell(cell, src_id, Vector2i(0, 0))


## Стены пещерных зон: все клетки вне пола — сплошная скала. Коллизии —
## рядами-прогонами (один прямоугольник на непрерывный ряд клеток строки),
## визуал не нужен: под ними уже лежит тайл скалы из _build_ground.
func _build_cave_walls(zone_id: String, size: Vector2i) -> void:
	var floors := _road_cells(zone_id)
	var body := StaticBody2D.new()
	body.name = "CaveWalls"
	world.add_child(body) # умирает вместе с миром зоны в load_zone
	for y in size.y:
		var x := 0
		while x < size.x:
			if floors.has(Vector2i(x, y)):
				x += 1
				continue
			var x0 := x
			while x < size.x and not floors.has(Vector2i(x, y)):
				_grid_walls[Vector2i(x, y)] = true
				x += 1
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2((x - x0) * 32.0, 32.0)
			shape.shape = rect
			shape.position = Vector2((x0 + (x - x0) / 2.0) * 32.0, y * 32.0 + 16.0)
			body.add_child(shape)


func cell_center(cell: Vector2i) -> Vector2:
	return ground.map_to_local(cell)


func clamp_actor(a: Node2D) -> void:
	var cell := ground.local_to_map(a.global_position)
	var clamped := Vector2i(
		clampi(cell.x, current_bounds.position.x, current_bounds.position.x + current_bounds.size.x - 1),
		clampi(cell.y, current_bounds.position.y, current_bounds.position.y + current_bounds.size.y - 1))
	if clamped != cell:
		a.global_position = ground.map_to_local(clamped)


# ---------------------------------------------------------------- sprites & objects
func _place_sprite(parent: Node, tex: Texture2D, pos: Vector2, sc: float, anchor: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.offset = -anchor
	s.position = pos
	s.scale = Vector2.ONE * sc
	parent.add_child(s)
	return s


func _bottom_anchor(tex: Texture2D) -> Vector2:
	var sz := tex.get_size()
	return Vector2(sz.x / 2.0, sz.y)


func _add_static_sprite(tex: Texture2D, pos: Vector2, sc: float, col_size: Vector2, col_off: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = pos
	world.add_child(body)
	_place_sprite(body, tex, Vector2.ZERO, sc, _bottom_anchor(tex))
	if col_size.length() > 0.1:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = col_size
		shape.shape = rect
		shape.position = col_off
		body.add_child(shape)
	return body


## Статика с регистрацией клетки (и прямоугольника здания) в сетке Steering.
func _add_static_cell(tex: Texture2D, cell: Vector2i, sc: float, col_size: Vector2, col_off: Vector2, tint := Color.WHITE) -> StaticBody2D:
	var body := _add_static_sprite(tex, cell_center(cell), sc, col_size, col_off)
	if tint != Color.WHITE:
		for c in body.get_children():
			if c is Sprite2D:
				c.modulate = tint
	_grid_walls[cell] = true
	return body


## Тёплый/холодный свет фонарей, окон и кристаллов (PointLight2D).
func _add_light(cell: Vector2i, color: Color, energy: float, tex_scale: float, y_off := -40.0) -> void:
	var light := PointLight2D.new()
	light.texture = Data.light_texture()
	light.color = color
	light.energy = energy
	light.texture_scale = tex_scale
	light.position = cell_center(cell) + Vector2(0, y_off)
	world.add_child(light)


## Дома в деревне визуально ×1.25 (часть 2): масштаб спрайта ×1.25,
## коллизия — по телу здания (формула по следу: col_w = minf(col_width *
## HOUSE_VISUAL_SCALE, maxf(col_width, footprint_w - 4.0)), col_h =
## maxf(34.0, footprint_h - 44.0)), сетка тайлов (след 5×5 / 8×6) не
## меняется — дверь спрайта остаётся над дверной клеткой, сетка дверей цела.
const HOUSE_VISUAL_SCALE := 1.25


## Здание по левому-верхнему углу из карты: спрайт ставится нижним краем на
## нижнюю границу своего прямоугольника тайлов; весь след здания — в сетку.
## Визуальный масштаб HOUSE_VISUAL_SCALE: нижний край на месте (якорь
## _bottom_anchor масштабируется вместе со спрайтом), ширина растёт
## симметрично — дверь остаётся по центру следа.
func _place_building(tex: Texture2D, top_left: Vector2i, col_width: float) -> void:
	var sz := tex.get_size()
	var pos := Vector2(top_left.x * 32.0 + sz.x / 2.0, top_left.y * 32.0 + sz.y)
	var footprint_w := sz.x
	var footprint_h := sz.y
	var col_w := minf(col_width * HOUSE_VISUAL_SCALE, maxf(col_width, footprint_w - 4.0))
	var col_h := maxf(34.0, footprint_h - 44.0)
	var col_off := Vector2(0.0, 3.0 - col_h * 0.5)
	_add_static_sprite(tex, pos, HOUSE_VISUAL_SCALE, Vector2(col_w, col_h), col_off)
	var tw := int(round(sz.x / 32.0))
	var th := int(round(sz.y / 32.0))
	for dx in tw:
		for dy in th:
			_grid_walls[top_left + Vector2i(dx, dy)] = true


## Целый дом-спрайт произвольного размера (скачанные дома Shepardskin/Lexaei):
## ширина спрайта масштабируется под след 5×5 тайлов, низ спрайта — на нижней
## границе следа, а дверь спрайта (door_frac — доля его ширины) встаёт точно
## над дверной клеткой — нижним центром следа. Коллизия и сетка — как у
## обычного дома из _place_building.
func _place_building_fit(tex: Texture2D, top_left: Vector2i, col_width: float, door_frac: float) -> void:
	var sz := tex.get_size()
	var fit_w := 160.0 * HOUSE_VISUAL_SCALE
	var sc := fit_w / sz.x
	var center := Vector2(top_left.x * 32.0 + 80.0, (top_left.y + 5) * 32.0)
	var body := StaticBody2D.new()
	body.position = center
	world.add_child(body)
	_place_sprite(body, tex, Vector2((0.5 - door_frac) * fit_w, 0.0), sc, _bottom_anchor(tex))
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	var footprint_w := 160.0
	var footprint_h := 160.0
	var col_w := minf(col_width * HOUSE_VISUAL_SCALE, maxf(col_width, footprint_w - 4.0))
	var col_h := maxf(34.0, footprint_h - 44.0)
	rect.size = Vector2(col_w, col_h)
	shape.shape = rect
	shape.position = Vector2(0.0, 3.0 - col_h * 0.5)
	body.add_child(shape)
	for dx in 5:
		for dy in 5:
			_grid_walls[top_left + Vector2i(dx, dy)] = true


## Одна клетка забора биомной карты: fence_h/fence_v/fence_post. У спрайта
## штакетника (TEX_FENCE 96×32, «Fences, Walls and a Gate» by .bee, CC0)
## отдельного сегмента-столба нет: средний кусок 32×32 бесшовно стыкуется сам
## с собой, а его первая штакетина шире остальных и читается как столб —
## поэтому все клетки берут один и тот же средний регион. Вертикальный
## сегмент — тот же спрайт повёрнутым.
func _place_fence_cell(kind: String, cell: Vector2i) -> void:
	var at := AtlasTexture.new()
	at.atlas = TEX_FENCE
	at.region = Rect2(32, 0, 32, 32)
	at.filter_clip = true
	var body := StaticBody2D.new()
	body.position = cell_center(cell)
	world.add_child(body)
	var s := Sprite2D.new()
	s.texture = at
	s.centered = true
	if kind == "fence_v":
		s.rotation = PI / 2.0
	body.add_child(s)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(10, 30) if kind == "fence_v" else Vector2(30, 10)
	shape.shape = rect
	body.add_child(shape)
	_grid_walls[cell] = true


## Копаемый камень (карта v2): монолит 32×32, клетка непроходима, пока
## камень не разбит. Разбитые клетки помнит Mining (Этап 2): при постройке
## зоны уже разбитые не ставятся. Взаимодействие — handle_interaction.
var _dig_nodes := {} # Vector2i -> Interactable текущей зоны
var _trees := {} # Vector2i -> {"type": String, "node": StaticBody2D, "scale": float} текущей зоны


func _place_dig_stone(cell: Vector2i) -> void:
	var mining := get_node_or_null("/root/Mining")
	if mining != null and mining.has_method("is_dig_broken") \
			and bool(mining.is_dig_broken(current_zone, cell)):
		return # ход уже пробит в прошлых заходах — остаётся открытым
	var dig_tex: Texture2D = TEX_DIG_1
	if mining != null and mining.has_method("dig_layer_for"):
		match int(mining.dig_layer_for(current_zone, cell)):
			2:
				dig_tex = TEX_DIG_2
			3:
				dig_tex = TEX_DIG_3
	var node := _add_interactable("dig_stone", "Копаемый камень", dig_tex, cell,
		0.85, Vector2(32, 32))
	node.set_meta("dig_cell", cell)
	_dig_nodes[cell] = node
	_grid_walls[cell] = true


## Живое дерево (рубка леса): статика с коллизией, как раньше, плюс
## регистрация в _trees для ударов топором. Срубленные сегодня деревья
## TreeChopping не ставит — они отрастают на следующее утро.
func _place_tree(cell: Vector2i, tree_type: StringName) -> void:
	var chopping := get_node_or_null("/root/TreeChopping")
	if chopping != null and chopping.has_method("is_tree_felled") \
			and bool(chopping.is_tree_felled(current_zone, cell)):
		return
	var tex: Texture2D = TEX_TREE_LEAFY
	var sc := 0.55
	match tree_type:
		&"tree_pine_whole":
			tex = TEX_TREE_PINE
			sc = 0.8
		&"tree_gloam_whole":
			tex = TEX_TREE_GLOAM
			sc = 0.9
	var body := _add_static_cell(tex, cell, sc, Vector2(26, 18), Vector2(0, -7))
	_trees[cell] = {"type": String(tree_type), "node": body, "scale": sc}


## Новый декоративный проп (data-driven, PROP_DATA): спрайт 128x128 ставится
## нижним центром на нижнюю границу следа; масштаб — max(w,h)*32/128.
## col 1 — стены на всех клетках следа, col 2 — только боковые колонки
## (ворота/арки/крепь: центр проходимый), col 0 — просто спрайт без тела.
## Пропы НЕ рубимые деревья: в _trees не регистрируются.
func _place_prop(prop_id: String, cell: Vector2i) -> void:
	var data: Array = PROP_DATA[prop_id]
	var w: int = int(data[0])
	var h: int = int(data[1])
	var col_mode: int = int(data[2])
	var tex: Texture2D = PROP_TEX[prop_id]
	var sc: float = float(maxi(w, h)) * 32.0 / 128.0
	# Нижний центр следа в пикселях (нижняя граница последней строки).
	var tl := cell_center(cell)
	var br := cell_center(cell + Vector2i(w - 1, h - 1))
	var bottom_center := Vector2((tl.x + br.x) * 0.5, br.y + 16.0)
	if col_mode == 0:
		var ground_spr := _place_sprite(world, tex, bottom_center, sc, _bottom_anchor(tex))
		ground_spr.z_index = -1
	else:
		var body := _add_static_sprite(tex, bottom_center, sc, Vector2.ZERO, Vector2.ZERO)
		for dx in w:
			for dy in h:
				if col_mode == 2 and dx != 0 and dx != w - 1:
					continue
				var wc := cell + Vector2i(dx, dy)
				_grid_walls[wc] = true
				var shape := CollisionShape2D.new()
				var rect := RectangleShape2D.new()
				rect.size = Vector2(28, 20)
				shape.shape = rect
				shape.position = cell_center(wc) - bottom_center + Vector2(0, -6)
				body.add_child(shape)
	if PROP_LIGHT.has(prop_id):
		var lp: Array = PROP_LIGHT[prop_id]
		_add_light(cell + Vector2i(w / 2, h - 1), lp[0], float(lp[1]), float(lp[2]), float(lp[3]))


## Удар топором по ближайшему живому дереву рядом с героем (до 80 px).
## true — дерево рядом есть и удар ушёл в TreeChopping (даже если тот
## отказал: нет топора / деревня — игрок видит причину сообщением).
func try_chop_nearest_tree() -> bool:
	if player == null:
		return false
	var best_cell := Vector2i(-1, -1)
	var best_dist := 80.0
	for cell in _trees.keys():
		var rec: Dictionary = _trees[cell]
		var n := rec.get("node") as Node2D
		if n == null or not is_instance_valid(n):
			continue
		var d := player.global_position.distance_to(n.global_position)
		if d < best_dist:
			best_dist = d
			best_cell = cell
	if best_cell.x < 0:
		return false
	var rec2: Dictionary = _trees[best_cell]
	Events.tree_hit_requested.emit(current_zone, best_cell, StringName(String(rec2.get("type", ""))))
	return true


## Житель на маршруте биомной карты: ходит между точками по сетке Steering
## (не сквозь объекты), с паузами wait_sec на точках.
func _add_walker(node: Node2D, cells: Array, wait_sec: float, speed := 52.0) -> void:
	var points: Array[Vector2] = []
	for c in cells:
		points.append(cell_center(c))
	_walkers.append({
		"node": node, "points": points, "idx": 1 if points.size() > 1 else 0,
		"wait": wait_sec * randf_range(0.5, 1.0), "wait_sec": wait_sec,
		"speed": speed, "steering": Steering.new(), "dir": Vector2.DOWN,
		"face": "down",
	})


func _process(delta: float) -> void:
	# Атмосфера: базовый цвет зоны × фаза суток TimeSystem (плавная смена).
	if ambience:
		var amb: Color = ZONE_AMBIENCE.get(current_zone, Color.WHITE)
		# Древо: darkness_resist ослабляет темноту шахтных зон.
		if Mining.DARKNESS.has(current_zone) and _skill_bonus(&"darkness_resist") > 0.0:
			amb = amb.lerp(Color.WHITE, _skill_bonus(&"darkness_resist"))
		ambience.color = amb * TimeSystem.get_ambient_color()
	_process_buffs()
	_update_hero_light()
	# Выход из боя: 4 секунды без ударов и урона (Spells останавливает реген маны в бою).
	if _in_combat and _now_sec() - _last_combat_sec > 4.0:
		_in_combat = false
		Events.combat_state_changed.emit(false)
	# Расписания жителей: опрос ResidentLife раз в 0.25 с + движение актёров.
	_life_tick += delta
	if _life_tick >= 0.25:
		_life_tick = 0.0
		_life_update_all()
	# Соц-тик — ДО _process_life_actors: уличных жителей (post/patrol) ведёт
	# SocialVillageLife и ставит им social_driving, остальных ведёт ResidentLife.
	if _social != null:
		_social.tick_village_actors(self, delta)
	_process_life_actors(delta)
	if not npc_walk_enabled or ui_open:
		return
	for w in _walkers:
		var node: Node2D = w["node"]
		if not is_instance_valid(node):
			continue
		var points: Array = w["points"]
		if points.size() < 2:
			continue
		if float(w["wait"]) > 0.0:
			w["wait"] = float(w["wait"]) - delta
			_set_npc_anim(node, String(w["face"]), false)
			continue
		var target: Vector2 = points[int(w["idx"])]
		if node.global_position.distance_to(target) < 6.0:
			w["idx"] = (int(w["idx"]) + 1) % points.size()
			w["wait"] = float(w["wait_sec"]) * randf_range(0.8, 1.4)
			continue
		var steering: Steering = w["steering"]
		var dir := steering.next_dir(Steering.world_to_cell(node.global_position),
			Steering.world_to_cell(target), Vector2(w["dir"]), node.global_position)
		if dir.length() < 0.01:
			dir = (target - node.global_position).normalized()
		w["dir"] = dir
		node.global_position += dir * float(w["speed"]) * delta
		steering.report_motion(node.global_position, delta, float(w["speed"]))
		var face := String(w["face"])
		if absf(dir.x) > absf(dir.y):
			face = "right" if dir.x > 0.0 else "left"
		elif absf(dir.y) > 0.01:
			face = "down" if dir.y > 0.0 else "up"
		w["face"] = face
		_set_npc_anim(node, face, true)


## Анимация NPC по направлению: ходьба или покой (кадр idle того же листа).
func _set_npc_anim(node: Node2D, face: String, walking: bool) -> void:
	var spr := node.get("anim_sprite") as AnimatedSprite2D
	if spr == null or spr.sprite_frames == null:
		return
	var anim := ("walk_" if walking else "idle_") + face
	if spr.sprite_frames.has_animation(anim) and spr.animation != anim:
		spr.play(anim)




func _add_interactable(action_id: String, title: String, tex: Texture2D, cell: Vector2i, sc: float, col_size: Vector2, shadow := false, label_y := 0.0, frames: SpriteFrames = null) -> Node2D:
	var node: StaticBody2D = InteractableScript.new()
	node.position = cell_center(cell)
	world.add_child(node)
	# Подпись — на 16 px выше видимого верха спрайта своего размера.
	if label_y == 0.0:
		label_y = -(tex.get_size().y * sc) - 16.0 if tex else -56.0
	node.setup(self, action_id, title, tex, sc, col_size, shadow, label_y, frames)
	return node


func _add_portal(target_zone: String, target_cell: Vector2i, cell: Vector2i, label_text: String) -> void:
	var p: Area2D = PortalScript.new()
	p.position = cell_center(cell)
	world.add_child(p)
	p.setup(self, target_zone, target_cell, label_text)


func _add_node(kind: String, tex: Texture2D, cell: Vector2i, sc: float, yield_amount: int, hits: int, tint := Color.WHITE, node_type := "", spawn_id := "") -> void:
	var node: StaticBody2D = ResourceNodeScript.new()
	node.position = cell_center(cell)
	world.add_child(node)
	node.setup(self, kind, tex, sc, yield_amount, hits, tint, node_type, spawn_id)
	_grid_walls[cell] = true


## Попытка добычи по узлу: GatheringRules проверяет инструмент; без нужного
## инструмента узел не бьётся, а игрок видит причину (reason модуля).
## Выход при истощении — yield_count (серп даёт +1 травам/ягодам), сбор
## запоминает ZoneState по spawn_id.
func try_gather_node(node: Node) -> void:
	var node_type := String(node.get("node_type"))
	Events.gather_requested.emit(node_type, current_zone)
	var r := GatheringRules.check(node_type, Inventory)
	if not bool(r.get("ok", false)):
		show_message(String(r.get("reason", "Нужен подходящий инструмент.")))
		return
	node.apply_hit()
	if bool(node.get("is_depleted")):
		var kind := GatheringRules.resource_id(node_type)
		if kind == "":
			kind = String(node.get("kind"))
		var amount := GatheringRules.yield_count(node_type, String(r.get("tool_id", "")), rng)
		# «Ягодное желе»: +15% к добыче — каждая единица с шансом 15% даёт +1.
		if _buff_active("jelly_crawler"):
			var bonus := 0
			for i in amount:
				if rng.randf() < 0.15:
					bonus += 1
			amount += bonus
		# Древо навыков: шанс дополнительной единицы по виду ресурса.
		var skill_chance := 0.0
		match kind:
			"ore":
				skill_chance = _skill_bonus(&"ore_chance_add")
			"crystal":
				skill_chance = _skill_bonus(&"crystal_bonus_chance")
			"gold_ore":
				skill_chance = _skill_bonus(&"gold_ore_bonus_chance")
			"herb", "berry":
				skill_chance = _skill_bonus(&"herb_berry_bonus_chance")
			"wood", "stone":
				skill_chance = _skill_bonus(&"wood_stone_bonus_chance")
		if skill_chance > 0.0:
			var skill_bonus_units := 0
			for i in amount:
				if rng.randf() < skill_chance:
					skill_bonus_units += 1
			amount += skill_bonus_units
		add_resource(kind, amount)
		var tool_name := String(r.get("tool_id", ""))
		var tool_info := Inventory.get_item_info(tool_name)
		var suffix := "" if tool_name == "" else " (%s)" % String(tool_info.get("name", tool_name))
		show_message("Добыто: +%d %s%s" % [amount,
			String(ResourceNodeScript.KIND_NAMES.get(kind, kind)), suffix])
		var sid := String(node.get("spawn_id"))
		if sid != "":
			ZoneState.mark_gathered(current_zone, sid, game_day)


func _spawn_player(spawn_cell: Vector2i) -> void:
	player = PlayerScript.new()
	player.position = cell_center(spawn_cell)
	world.add_child(player)
	player.set_hp_from_state(player_hp, player_max_hp)
	# Молитва v2 (Claude): узел — дочерний у игрока; награда +25 HP, вещь и
	# телепорт — по её сигналам; гейт — окно/мёртвый/титул; границы телепорта —
	# живые клетки текущей зоны; откат переносится между зонами.
	var prayer := Prayer.new()
	prayer.name = "Prayer"
	prayer.item_pool = PackedStringArray([
		"health_potion", "herb", "berry", "torch_resin",
		"crystal", "gift_moon_tea", "potion_mana_small", "antidote_herb",
	])
	prayer.teleport_bounds = current_bounds
	prayer.gate = func() -> bool: return not _any_window_open() and player_hp > 0 and not is_title_open()
	prayer.set_cooldown_left(_prayer_cooldown_carry)
	prayer.prayer_completed.connect(_on_prayer_completed)
	prayer.prayer_item_rolled.connect(_on_prayer_item_rolled)
	player.add_child(prayer)
	# Свет героя для факела/фонаря/эликсира зрения (энергия 0 без эффектов).
	_hero_light = PointLight2D.new()
	_hero_light.texture = Data.light_texture()
	_hero_light.energy = 0.0
	_hero_light.texture_scale = 2.2
	_hero_light.position = Vector2(0, -16)
	player.add_child(_hero_light)


## Молитва завершена: награда +25 HP — ВМЕСТЕ с вещью и телепортом (v2).
func _on_prayer_completed(_blessing_id: StringName) -> void:
	set_player_hp(player_hp + 25)
	forest_maidens.on_prayer_completed()
	if hud:
		hud.refresh()


## Молитва: выпала вещь — в сумку, с именем (тост молитвы показывает имя сам).
func _on_prayer_item_rolled(item_id: String) -> void:
	if Inventory.add_item(item_id, 1):
		show_message("Молитва: получено — %s." % String(Inventory.get_item_info(item_id).get("name", item_id)))
	if hud:
		hud.refresh()


## Монстр по виду из базы MonsterStats (статы, скорость и XP — оттуда);
## визуал и масштаб выбирает monster.gd по ID вида (листы Ninja Adventure).
## Этап 2: статы переопределяет MonsterHardcoreData.build_spawn_stats —
## усиленные HP/урон/защита/опыт/золото, элитка (детерминированно по
## zone|spawn|day), босс арены (68,36 в abyss_rift), +10% за ярус для
## dread_miner на mine_depth_3..5. SAVE_VERSION не меняется (6).
func _spawn_monster(cell: Vector2i, monster_id: String, spawn_id := "") -> CharacterBody2D:
	var m: CharacterBody2D = MonsterScript.new()
	m.position = cell_center(cell)
	world.add_child(m)
	var stats := MonsterHardcoreData.build_spawn_stats(monster_id,
		monster_stats.get_stats(monster_id), current_zone, cell, spawn_id, game_day)
	m.setup(self, stats, 150.0, spawn_id)
	monster = m
	return m


# ---------------------------------------------------------------- zone objects
## Универсальный строитель зоны по биомной карте Gemini: порталы (PORTAL_LINKS),
## здания, декор, цельные деревья, заборы по клеткам, спавны монстров (по одному
## виду на биом), NPC на постах с маршрутами NPC_ROUTES и месторождения
## ресурсов из GuildData.DEPOSITS (узлы карты заменены месторождениями).
const NPC_SHEETS := {
	"marta": preload("res://assets/sprites_new/chars/marta.png"),
	"tom": preload("res://assets/sprites_new/chars/tom.png"),
	"anna": preload("res://assets/sprites_new/chars/anna.png"),
	"oleg": preload("res://assets/sprites_new/chars/oleg.png"),
	"boris": preload("res://assets/sprites_new/chars/boris.png"),
	"edward": preload("res://assets/sprites_new/chars/edward.png"),
	"elder": preload("res://assets/sprites_new/chars/elder.png"),
}
const NPC_ACTIONS := {
	"marta": "trader", "tom": "villager", "anna": "villager_c",
	"oleg": "villager_a", "boris": "villager_b", "edward": "guild_master",
	"elder": "elder",
}
const NPC_LABELS := {
	"marta": "Торговка Марта", "tom": "Плотник Том", "anna": "Травница Анна",
	"oleg": "Кузнец Олег", "boris": "Сторож Борис", "edward": "Глава гильдии Эдвард",
	"elder": "Староста Фёдор",
}
# Параметры узлов добычи по типу: [текстура-ключ, масштаб, ударов до истощения].
const NODE_HITS := {
	"wood_node": 3, "stone_node": 3, "ore_rock": 4,
	"crystal_node": 4, "gold_ore_node": 5, "herb_node": 2, "berry_node": 2,
}


func _build_zone_objects(zone_id: String) -> void:
	var layout_key := String(LAYOUT_KEYS[zone_id])
	var posts := {}
	for o in MapLayout.get_zone_objects(layout_key):
		var cell := Vector2i(int(o["x"]), int(o["y"]))
		var t := String(o["object"])
		if t.begins_with("npc_post_"):
			posts[t.trim_prefix("npc_post_")] = cell
			continue
		if t.begins_with("spawn_"):
			# Спавны монстров: только живые по ZoneState.
			if t.begins_with("spawn_hero"):
				continue
			var mid := t.trim_prefix("spawn_")
			var sid := _spawn_id(t, o)
			if ZoneState.is_available(zone_id, sid):
				_spawn_monster(cell, mid, sid)
			continue
		if PORTAL_LINKS.has(zone_id + ":" + t):
			var link: Array = PORTAL_LINKS[zone_id + ":" + t]
			_add_portal(String(link[0]), link[1], cell,
				String(PORTAL_LABELS.get(t, "Переход")))
			continue
		if PROP_DATA.has(t):
			_place_prop(t, cell)
			continue
		match t:
			"guild_house":
				_place_building(TEX_GUILD, cell, 210.0)
				guild_spawn = cell_center(cell + Vector2i(3, 7))
			"hero_house":
				_place_building(TEX_HOUSE_HERO, cell, 140.0)
			"villager_house":
				_place_building(TEX_HOUSE, cell, 140.0)
			"villager_house_2":
				_place_building_fit(TEX_HOUSE_2, cell, 140.0, 0.498)
			"villager_house_3":
				_place_building_fit(TEX_HOUSE_3, cell, 140.0, 0.50)
			"villager_house_4":
				_place_building_fit(TEX_HOUSE_4, cell, 140.0, 0.508)
			"villager_house_5":
				_place_building_fit(TEX_HOUSE_5, cell, 140.0, 0.469)
			"fountain":
				_add_static_cell(TEX_FOUNTAIN, cell, 1.5, Vector2(42, 24), Vector2(0, -8))
			"well":
				_add_static_cell(TEX_WELL, cell, 1.2, Vector2(30, 20), Vector2(0, -8))
			"stall":
				_add_static_cell(TEX_STALL, cell, 0.55, Vector2(52, 24), Vector2(0, -8))
			"lantern":
				_add_static_cell(TEX_LANTERN, cell, 1.0, Vector2(14, 12), Vector2(0, -5))
				_add_light(cell, Color(1.0, 0.82, 0.55), 0.5, 2.5, -70.0)
			"lamp":
				# Настольная лампа (кроп из LPC House Insides) — вместо уличных
				# фонарных столбов в интерьерах.
				_add_static_cell(TEX_LAMP, cell, 1.0, Vector2(16, 10), Vector2(0, -4))
				_add_light(cell, Color(1.0, 0.82, 0.55), 0.45, 2.2, -24.0)
			"sign":
				_add_static_cell(TEX_SIGN, cell, 1.2, Vector2(18, 14), Vector2(0, -6))
			"barrel":
				_add_static_cell(TEX_BARREL, cell, 1.0, Vector2(24, 16), Vector2(0, -6))
			"crate":
				_add_static_cell(TEX_CRATE, cell, 1.0, Vector2(26, 20), Vector2(0, -8))
			"tree_leafy_whole":
				# Живое дерево: рубится топором в руке (TreeChopping),
				# в деревне — защищённая зона, не рубится.
				_place_tree(cell, &"tree_leafy_whole")
			"tree_pine_whole":
				_place_tree(cell, &"tree_pine_whole")
			"tree_dead_whole":
				_add_static_cell(TEX_TREE_DEAD, cell, 0.9, Vector2(26, 18), Vector2(0, -7))
			"tree_gloam_whole":
				_place_tree(cell, &"tree_gloam_whole")
			"rock":
				_add_static_cell(TEX_ROCK, cell, 0.85, Vector2(44, 22), Vector2(0, -8))
			"dig_stone":
				_place_dig_stone(cell)
			"home_workbench":
				_place_home_station(cell, "home_workbench", "Верстак Антонио", TEX_WORKBENCH)
			"home_alchemy":
				_place_home_station(cell, "home_alchemy", "Алхимический стол", TEX_ALCHEMY)
			"spellbook_stand":
				_place_home_station(cell, "spellbook_stand", "Книга заклинаний", TEX_SPELLBOOK)
			"fence_h", "fence_v", "fence_post":
				_place_fence_cell(t, cell)
			"ruin_pillar":
				_add_static_cell(TEX_PILLAR, cell, 1.05, Vector2(30, 20), Vector2(0, -8))
			"abyss_obelisk":
				_add_static_cell(TEX_OBELISK, cell, 1.25, Vector2(36, 22), Vector2(0, -8))
				_add_light(cell, Color(0.55, 0.35, 1.0), 0.5, 2.6, -30.0)
			"quest_board":
				_add_interactable("guild_board", "Доска заданий", TEX_BOARD, cell, 1.0, Vector2(90, 24))
				_grid_walls[cell] = true
			"bed":
				_add_interactable("bed", "Кровать — отдохнуть", TEX_BED, cell, 1.0, Vector2(60, 26))
				_grid_walls[cell] = true
			"bed_decor":
				_add_static_cell(TEX_BED, cell, 1.0, Vector2(60, 26), Vector2(0, -10))
			"plant_decor":
				_add_static_cell(TEX_PLANT, cell, 1.1, Vector2(20, 14), Vector2(0, -6))
			"potted_plant":
				# Комнатное растение в горшке (кроп из LPC House Insides) —
				# вместо уличного ягодного куста plant_decor в интерьерах.
				_add_static_cell(TEX_POTTED_PLANT, cell, 1.0, Vector2(22, 14), Vector2(0, -6))
			"table":
				_add_static_cell(TEX_TABLE, cell, 1.0, Vector2(58, 26), Vector2(0, -10))
			"chair":
				_add_static_cell(TEX_CHAIR, cell, 1.0, Vector2(20, 16), Vector2(0, -6))
			"forge":
				_add_static_cell(TEX_FORGE, cell, 1.0, Vector2(58, 26), Vector2(0, -8))
			"anvil":
				_add_static_cell(TEX_ANVIL, cell, 1.0, Vector2(30, 14), Vector2(0, -4))
			"workbench":
				_add_static_cell(TEX_WORKBENCH, cell, 1.0, Vector2(64, 24), Vector2(0, -8))
			"cauldron":
				_add_static_cell(TEX_CAULDRON, cell, 1.0, Vector2(24, 14), Vector2(0, -4))
			"bookshelf":
				_add_static_cell(TEX_BOOKSHELF, cell, 1.0, Vector2(46, 20), Vector2(0, -8))
			"counter":
				_add_static_cell(TEX_COUNTER, cell, 0.8, Vector2(64, 22), Vector2(0, -8))
			"shelf":
				_add_static_cell(TEX_SHELF, cell, 1.0, Vector2(58, 20), Vector2(0, -8))
			"armor_shelf":
				_add_static_cell(TEX_ARMOR_SHELF, cell, 1.0, Vector2(26, 16), Vector2(0, -6))
			"wall_swords":
				# Настенный декор без коллизии и без клетки в сетке Steering.
				var ws_body := _add_static_sprite(TEX_WALL_SWORDS, cell_center(cell) + Vector2(0, -6), 1.5, Vector2.ZERO, Vector2.ZERO)
				ws_body.z_index = 1
	# Месторождения ресурсов (вместо разрозненных узлов карты).
	for d in Data.DEPOSITS.get(zone_id, []):
		_place_deposit_node(zone_id, d)
	# NPC на постах с маршрутами карты. Жители с домами живут по расписанию
	# ResidentLife: их расставляет _place_resident (в деревне — если сейчас
	# «на улице», в своём доме — если «дома»).
	var routes: Dictionary = MapLayout.get_npc_routes(layout_key)
	for npc_id in posts.keys():
		if RESIDENTS.has(npc_id):
			_place_resident(npc_id, zone_id)
		else:
			_place_npc(npc_id, posts[npc_id], routes.get(npc_id, {}))
	# Интерьеры — по суффиксу (как InteriorBackdrop.is_interior): все _house
	# и _interior, включая 3 интерьера Каменного Брода.
	if zone_id.ends_with("_interior") or zone_id.ends_with("_house"):
		_build_interior_walls(ZONE_SIZES[zone_id])


## NPC: анимированный лист LPC (кадр 64×64) + маршрут из NPC_ROUTES.
func _place_npc(npc_id: String, cell: Vector2i, route: Dictionary) -> void:
	var sheet: Texture2D = NPC_SHEETS.get(npc_id, NPC_SHEETS["tom"])
	var node := _add_interactable(String(NPC_ACTIONS.get(npc_id, "villager")),
		NpcIdentity.get_display_name(npc_id), null, cell, 1.0, Vector2(26, 18), true,
		-86.0, GuildData.char_frames(sheet))
	NpcIdentity.attach_badge(node, npc_id)
	var waypoints: Array = route.get("waypoints", [])
	if waypoints.size() >= 2:
		_add_walker(node, waypoints, float(route.get("wait_sec", 4.0)))
	elif route.has("post"):
		_add_walker(node, [route["post"]], float(route.get("wait_sec", 0.0)))


# ---------------------------------------------------------------- ResidentLife
## Настройка расписаний жителей: двери (деревня ↔ свой дом), кровать, пост
## и рабочее место — по данным карты Claude; маршруты улицы — NPC_ROUTES.
func _setup_resident_life() -> void:
	var routes: Dictionary = MapLayout.get_npc_routes("village")
	for npc_id in RESIDENTS:
		var life := ResidentLife.new(npc_id)
		var route: Dictionary = routes.get(npc_id, {})
		var post_cell: Vector2i = route.get("post",
			RESIDENT_POST_CELLS.get(npc_id, RESIDENT_DOORS[npc_id]))
		life.setup(
			[{"out": _cell_pos(RESIDENT_DOORS[npc_id]), "in": _cell_pos(RESIDENT_DOOR_IN_CELL)}],
			_cell_pos(RESIDENT_BED_CELL), _cell_pos(post_cell),
			_cell_pos(RESIDENT_WORK_CELLS[npc_id]),
			{"table": _cell_pos(RESIDENT_TABLE_CELL), "seat": _cell_pos(RESIDENT_TABLE_CELL)})
		var rest: Array = []
		for wp in route.get("waypoints", []):
			if Vector2i(wp) != post_cell:
				rest.append(_cell_pos(Vector2i(wp)))
		life.set_route(rest)
		_life[npc_id] = life
		_life_virtual[npc_id] = _cell_pos(RESIDENT_DOORS[npc_id])


## Мировая позиция центра клетки (все зоны живут в одних координатах 32 px).
func _cell_pos(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * 32.0 + 16.0, cell.y * 32.0 + 16.0)


## Расстановка жителя при постройке зоны: snap() по текущему времени решает,
## где он сейчас. В деревне житель есть, только если он «на улице»; в своём
## доме — только если он «дома»; в чужих зонах жителей нет.
func _place_resident(npc_id: String, zone_id: String) -> void:
	if not _life.has(npc_id):
		return
	var life: ResidentLife = _life[npc_id]
	var snap := life.snap(TimeSystem.now())
	var inside := bool(snap.get("inside", false))
	if zone_id == "village" and inside:
		return
	if RESIDENT_HOUSES.get(npc_id, "") == zone_id and not inside:
		return
	if zone_id != "village" and RESIDENT_HOUSES.get(npc_id, "") != zone_id:
		return
	var pos: Vector2 = snap.get("teleport", snap.get("target", Vector2.ZERO))
	_spawn_resident_node(npc_id, pos, snap)


## Узел жителя: тот же интерактив, что у обычных NPC, плюс подпись «Zzz».
func _spawn_resident_node(npc_id: String, pos: Vector2, reply: Dictionary) -> void:
	var sheet: Texture2D = NPC_SHEETS.get(npc_id, NPC_SHEETS["tom"])
	var node: StaticBody2D = InteractableScript.new()
	node.position = pos
	world.add_child(node)
	node.setup(self, String(NPC_ACTIONS.get(npc_id, "villager")),
		NpcIdentity.get_display_name(npc_id), null, 1.0, Vector2(26, 18), true,
		-86.0, GuildData.char_frames(sheet))
	# Бейдж профессии — до Zzz, чтобы «Zzz» спящего жителя рисовалась поверх.
	NpcIdentity.attach_badge(node, npc_id)
	var zzz := Label.new()
	zzz.name = "ZzzLabel"
	zzz.text = "Zzz"
	zzz.position = Vector2(14, -112) # выше таблички с именем, чтобы не сливались
	zzz.add_theme_font_size_override("font_size", 17)
	zzz.add_theme_color_override("font_color", Color(0.75, 0.85, 1.0))
	zzz.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	zzz.add_theme_constant_override("shadow_offset_x", 1)
	zzz.add_theme_constant_override("shadow_offset_y", 1)
	zzz.visible = false
	node.add_child(zzz)
	_life_actors[npc_id] = {
		"node": node, "target": reply.get("target", pos), "reply": reply,
		"steering": Steering.new(), "face": "down", "zzz": zzz,
	}
	_life_virtual[npc_id] = pos


func _despawn_resident(npc_id: String) -> void:
	var actor: Dictionary = _life_actors.get(npc_id, {})
	if actor.has("node") and is_instance_valid(actor["node"]):
		actor["node"].queue_free()
	_life_actors.erase(npc_id)


## Опрос расписаний раз в 0.25 с: прерывание на время разговора, переходы
## через дверь (в текущей зоне житель появляется/исчезает), телепорты snap.
func _life_update_all() -> void:
	for npc_id in RESIDENTS:
		var life: ResidentLife = _life.get(npc_id)
		if life == null:
			continue
		# Разговор с жителем (его панель/торговля открыта) — расписание на паузе.
		if _life_focus == npc_id and _any_window_open():
			life.interrupt(&"talk")
		else:
			life.resume(&"talk")
		var actor: Dictionary = _life_actors.get(npc_id, {})
		var pos: Vector2 = _life_virtual.get(npc_id, Vector2.ZERO)
		if actor.has("node") and is_instance_valid(actor["node"]):
			pos = actor["node"].global_position
		var reply := life.update(TimeSystem.now(), pos)
		_life_virtual[npc_id] = reply.get("target", pos)
		if actor.has("node") and is_instance_valid(actor["node"]):
			actor["target"] = reply.get("target", pos)
			actor["reply"] = reply
		var door_event := String(reply.get("door_event", ""))
		if door_event != "" and reply.has("teleport"):
			var dest: Vector2 = reply["teleport"]
			if door_event == "enter":
				if current_zone == "village":
					_despawn_resident(npc_id) # ушёл к себе домой
					_life_virtual[npc_id] = dest
				elif RESIDENT_HOUSES.get(npc_id, "") == current_zone:
					_spawn_resident_node(npc_id, dest, reply) # пришёл домой
			elif door_event == "exit":
				if current_zone == "village":
					_spawn_resident_node(npc_id, dest, reply) # вышел на улицу
				elif RESIDENT_HOUSES.get(npc_id, "") == current_zone:
					_despawn_resident(npc_id) # вышел из дома
					_life_virtual[npc_id] = dest
		elif reply.has("teleport") and actor.has("node") and is_instance_valid(actor["node"]):
			# snap/анти-застревание внутри своей стороны: просто переставить.
			actor["node"].global_position = reply["teleport"]
			_life_virtual[npc_id] = reply["teleport"]


## Движение жителей к целям расписания (как ходоки маршрутов: Steering,
## скорость 52, стоп у цели) + позы: сон — idle вниз и «Zzz», работа/сидение —
## idle, остальное — по направлению.
func _process_life_actors(delta: float) -> void:
	if ui_open or not npc_walk_enabled:
		return
	for npc_id in _life_actors.keys():
		var actor: Dictionary = _life_actors[npc_id]
		var node: Node2D = actor["node"]
		if not is_instance_valid(node):
			continue
		if bool(actor.get("social_driving", false)):
			continue # жителя ведёт SocialVillageLife (прогулка по маршруту)
		var reply: Dictionary = actor["reply"]
		var target: Vector2 = actor["target"]
		var zzz: Label = actor["zzz"]
		if bool(reply.get("arrived", false)):
			var anim := String(reply.get("anim", "idle"))
			if anim == "sleep":
				_set_npc_anim(node, "down", false)
			else:
				_set_npc_anim(node, String(actor["face"]), false)
			if zzz:
				zzz.visible = bool(reply.get("show_zzz", false))
			continue
		if zzz:
			zzz.visible = false
		if node.global_position.distance_to(target) < 6.0:
			continue
		var steering: Steering = actor["steering"]
		var dir := steering.next_dir(Steering.world_to_cell(node.global_position),
			Steering.world_to_cell(target), Vector2.DOWN, node.global_position)
		if dir.length() < 0.01:
			dir = (target - node.global_position).normalized()
		node.global_position += dir * 52.0 * delta
		steering.report_motion(node.global_position, delta, 52.0)
		var face := String(actor["face"])
		if absf(dir.x) > absf(dir.y):
			face = "right" if dir.x > 0.0 else "left"
		elif absf(dir.y) > 0.01:
			face = "down" if dir.y > 0.0 else "up"
		actor["face"] = face
		_set_npc_anim(node, face, true)


## Открыто ли хоть какое-то окно разговора (панель HUD, торговля, доска).
func _any_window_open() -> bool:
	if hud and hud.is_panel_open():
		return true
	if _trade_window != null and _trade_window.visible:
		return true
	if _station_window != null and _station_window.is_open():
		return true
	if _quest_board != null and _quest_board.is_open():
		return true
	if hud and hud.has_method("is_dialogue_active") and hud.is_dialogue_active():
		return true
	return false


## Узел месторождения: спрайт по типу, доступность — по ZoneState.
func _place_deposit_node(zone_id: String, d: Dictionary) -> void:
	var t := String(d["type"])
	var cell := Vector2i(int(d["x"]), int(d["y"]))
	var sid := _spawn_id(t, d)
	if not ZoneState.is_available(zone_id, sid):
		return # собран сегодня: узел появится после дня респавна ZoneState
	var kind := GatheringRules.resource_id(t)
	match t:
		"wood_node":
			_add_node(kind, TEX_WOOD_STUMP, cell, 0.8, 2, NODE_HITS[t], Color.WHITE, t, sid)
		"stone_node":
			_add_node(kind, TEX_STONE_PILE, cell, 0.85, 2, NODE_HITS[t], Color.WHITE, t, sid)
		"ore_rock":
			_add_node(kind, TEX_ROCK_TAN, cell, 0.85, 2, NODE_HITS[t], Color.WHITE, t, sid)
		"crystal_node":
			_add_node(kind, TEX_CRYSTAL, cell, 0.9, 2, NODE_HITS[t], Color.WHITE, t, sid)
			_add_light(cell, Color(0.45, 0.85, 1.1), 0.5, 2.4, -26.0)
		"gold_ore_node":
			_add_node(kind, TEX_GOLD_ROCK, cell, 0.85, 2, NODE_HITS[t], Color.WHITE, t, sid)
		"herb_node":
			_add_node(kind, TEX_PLANT, cell, 1.1, 2, NODE_HITS[t], Color.WHITE, t, sid)
		"berry_node":
			_add_node(kind, TEX_BERRY, cell, 1.15, 2, NODE_HITS[t], Color.WHITE, t, sid)


## Северная стена интерьеров — панели LPC по верхней кромке комнаты.
func _build_interior_walls(size: Vector2i) -> void:
	for x in range(0, size.x, 3):
		_add_static_sprite(TEX_WALL, cell_center(Vector2i(x + 1, 1)), 1.0, Vector2(92, 18), Vector2(0, -6))
		for dx in range(x, mini(x + 3, size.x)):
			_grid_walls[Vector2i(dx, 0)] = true
			_grid_walls[Vector2i(dx, 1)] = true


# ---------------------------------------------------------------- interactions
func try_interact() -> bool:
	if player == null:
		return false
	# Лесные девы — раньше обычных интерактивов (у них своя система диалогов).
	if forest_maidens != null and forest_maidens.try_interact_near(self, player.global_position):
		return true
	# Новые NPC сценария — тоже раньше обычных интерактивов.
	if new_npcs != null and new_npcs.try_interact_near(self, player.global_position):
		return true
	var best: Node2D = null
	var best_dist := 80.0
	for n in get_tree().get_nodes_in_group("interactables"):
		var d := player.global_position.distance_to(n.global_position)
		if d < best_dist:
			best_dist = d
			best = n
	if best == null:
		# Жилы каталога и шахты — только если рядом нет интерактива
		# (NPC, кровать, dig_stone, туша важнее жилы).
		if world_sources != null and world_sources.try_mine_near(self, player.global_position):
			return true
		if mine_overhaul != null and mine_overhaul.try_mine_near(self, player.global_position):
			return true
		return false
	best.activate()
	return true


func handle_interaction(action_id: String) -> void:
	# Пульт Events: начало разговора с NPC (kind — по роли/станции жителя).
	var npc_kinds := {
		"guild_master": ["edward", &"guild"],
		"trader": ["marta", &"shop"],
		"villager": ["tom", &"craft"],
		"villager_a": ["oleg", &"enchant"],
		"villager_b": ["boris", &"talk"],
		"villager_c": ["anna", &"heal"],
		"elder": ["elder", &"talk"],
	}
	if npc_kinds.has(action_id):
		_events_npc_id = String(npc_kinds[action_id][0])
		_events_npc_kind = StringName(npc_kinds[action_id][1])
		Events.npc_interaction_started.emit(_events_npc_id, _events_npc_kind)
	# Житель, с которым говорим, встаёт с расписания (ResidentLife.interrupt).
	match action_id:
		"trader":
			_life_focus = "marta"
		"villager":
			_life_focus = "tom"
		"villager_a":
			_life_focus = "oleg"
		"villager_b":
			_life_focus = "boris"
		"villager_c":
			_life_focus = "anna"
		"elder":
			_life_focus = "elder"
		_:
			_life_focus = ""
	match action_id:
		"guild_board":
			if hud:
				hud.open_board()
		"guild_master":
			# Сначала сюжет Эдварда, затем его панель: скупка, фонд, доска.
			if hud and not talk_to_npc("edward"):
				_open_resident_window("edward")
		"trader":
			# У Марты сначала сюжет (выдача/сдача её заданий), торговля — когда сюжет молчит.
			if hud and not talk_to_npc("marta"):
				hud.open_trade()
		"villager":
			if hud and not talk_to_npc("tom"):
				_open_resident_window("tom")
		"villager_a":
			if hud and not talk_to_npc("oleg"):
				_open_resident_window("oleg")
		"villager_b":
			# Борис выдаёт job_hunter_1/2 (сценарий, части 1–3) — сначала сюжет.
			if hud and not talk_to_npc("boris"):
				_open_resident_window("boris")
		"villager_c":
			if hud and not talk_to_npc("anna"):
				_open_resident_window("anna")
		"elder":
			# Староста: сначала сюжет (он выдаёт story_01), потом его панель.
			if hud and not talk_to_npc("elder"):
				_open_resident_window("elder")
		"bed":
			_rest_at_bed()
		"dig_stone":
			_dig_nearest_stone()
		"corpse":
			_skin_nearest_corpse()
		"home_workbench":
			_open_station_window("home_workbench")
		"home_alchemy":
			_open_station_window("home_alchemy")
		"spellbook_stand":
			_open_station_window("spellbook")


# ------------------------------------------------- панели жителей и услуги
## Панель жителя: бытовая реплика + кнопки услуг (скупка по лимитам, лечение,
## заточка, фонд гильдии, обновление доски) — по дизайну экономики Gemini.
func open_resident_panel(npc_id: String) -> void:
	if hud == null:
		return
	var lines: Array = AMBIENT_LINES.get(npc_id, ["..."])
	var line := String(lines[rng.randi() % lines.size()])
	hud.open_npc_panel(NpcIdentity.get_display_name(npc_id), line,
		func() -> Array: return _resident_actions(npc_id))


func _resident_actions(npc_id: String) -> Array:
	var out: Array = []
	if Merchants.has_merchant(StringName(npc_id)) \
			and not Merchants.get_shop_items(StringName(npc_id)).is_empty():
		out.append({"label": "Торговля: %s" % String(
			Merchants.get_merchant_info(StringName(npc_id)).get("title", npc_id)),
			"disabled": false,
			"action": Callable(self, "open_trade_window").bind(npc_id)})
	if BUYBACK.has(npc_id):
		for item_id in BUYBACK[npc_id].keys():
			var price := get_buyback_price(npc_id, item_id)
			var left := get_buyback_left(npc_id, item_id)
			var owned := Inventory.get_count(item_id)
			var n := mini(owned, left)
			var iname := String(Inventory.get_item_info(item_id)["name"])
			var label := ""
			var dis := false
			if npc_id == "edward" and guild_rank_index < 2:
				label = "Скупка: %s по %d з. — с ранга D" % [iname, price]
				dis = true
			elif n <= 0:
				label = "Продать: %s (%d з./шт) — нет товара или дневной лимит исчерпан" % [iname, price]
				dis = true
			else:
				label = "Продать: %s ×%d за %d з. (сегодня ещё приму: %d)" % [iname, n, price * n, left]
			out.append({"label": label, "disabled": dis,
				"action": Callable(self, "sell_to_resident").bind(npc_id, item_id, n)})
	if npc_id == "edward":
		var dleft := 2 - int(donations_by_rank.get(str(guild_rank_index), 0))
		out.append({"label": "Внести в фонд гильдии: 250 з. → +50 очков гильдии (на ранге %s осталось взносов: %d)" % [guild_rank_name, dleft],
			"disabled": dleft <= 0 or gold < 250, "action": Callable(self, "donate_to_fund")})
		var price := 200 if guild_rank_index == 3 else 350
		out.append({"label": "Обновить доску заданий: %d з. — свежие контракты (с ранга C)" % price,
			"disabled": guild_rank_index < 3 or gold < price, "action": Callable(self, "refresh_board_paid")})
	if npc_id == "anna":
		out.append({"label": "Лечение у Анны: полностью восстановить здоровье за %d з." % heal_cost(),
			"disabled": player_hp >= player_max_hp or gold < heal_cost(),
			"action": Callable(self, "heal_at_anna")})
	if npc_id == "oleg":
		out.append({"label": "Улучшить снаряжение (заточка +1..+5 у Олега)",
			"disabled": false, "action": Callable(self, "_open_enchant_from_panel")})
	# Крафт ТОЛЬКО у станций (CraftingStations): Том — верстак, Анна —
	# алхимия, Олег — кузня. Кнопка рецепта всегда активна: модуль сам
	# честно объяснит, чего не хватает (can_craft даёт reason/missing).
	var station := ""
	match npc_id:
		"tom":
			station = CraftingStations.WORKBENCH
		"anna":
			station = CraftingStations.ALCHEMY
		"oleg":
			station = CraftingStations.FORGE
	if station != "":
		for recipe_id in CraftingStations.recipes_for_station(station):
			var chk := CraftingStations.can_craft(recipe_id, station, Inventory)
			var recipe: Dictionary = CraftingStations.RECIPES[recipe_id]
			var result_id := String(recipe["result"])
			var label := "Сделать: %s (%s)" % [
				String(CraftingStations.item_name(result_id)), _craft_cost_text(recipe["ingredients"])]
			if not bool(chk.get("ok", false)):
				label += " — " + String(chk.get("reason", ""))
			out.append({"label": label, "disabled": false,
				"action": Callable(self, "craft_at_station").bind(recipe_id, station)})
	# Рецепты зелий/масел/подарков каталога — в CatalogTradeIntegration.build_master_actions
	# (тот же список ниже через append_array); дубль здесь удалён (аудит 4.5).
	# Торговля каталогом (ч.2–4 + улучшения): скупка руд, витрина, рецепты.
	out.append_array(CatalogTradeIntegration.build_master_actions(self, npc_id))
	# Масла/зелья у Эдварда и подарки девушкам (Марта, Анна).
	if npc_id == "edward" and oil_magic != null:
		out.append_array(oil_magic.build_guild_alchemy_actions(self))
	if maidens_gifts != null:
		out.append_array(maidens_gifts.build_gift_actions(self, npc_id))
	# Социальные кнопки (часть 3): разговор, подарок, помощь друга.
	# Тот же список строит и панель HUD (open_resident_panel), и StationWindow
	# (open_resident) — Эдвард в guild_interior получает их тем же путём.
	if _social != null:
		out.append_array(_social.build_social_actions(self, npc_id))
	# Новые NPC сценария: разговор/подарок (доверие 0..5, NpcSocialData).
	# Для жителей возвращает [] — их кнопки строит SocialVillageLife.
	out.append_array(NpcSocialData.build_new_npc_actions(self, npc_id))
	return out


func _open_enchant_from_panel() -> void:
	if hud:
		hud.open_enchant()


# ------------------------------------------------- экономика (дизайн Gemini)
## Цена скупки жителя с клампом (часть 1): никогда не выше цены покупки
## этого предмета у Марты − 1. Без клампа скидка древа (до 25%) + фикс.
## цена скупки печатали золото: камень у Марты 2 з., Том скупал по 3 з.
func get_buyback_price(npc_id: String, item_id: String) -> int:
	if not BUYBACK.has(npc_id) or not BUYBACK[npc_id].has(item_id):
		return 0
	var price := int(BUYBACK[npc_id][item_id]["price"])
	var shop_price := Merchants.get_buy_price(StringName(item_id))
	if shop_price > 1:
		price = mini(price, shop_price - 1)
	return maxi(1, price)


func get_buyback_left(npc_id: String, item_id: String) -> int:
	if not BUYBACK.has(npc_id) or not BUYBACK[npc_id].has(item_id):
		return 0
	var limit := int(BUYBACK[npc_id][item_id]["limit"])
	var used := int(Dictionary(buyback_used.get(npc_id, {})).get(item_id, 0))
	return maxi(limit - used, 0)


## Целевая скупка жителя: цена с клампом (см. get_buyback_price), дневной
## лимит; возвращает, сколько продано.
func sell_to_resident(npc_id: String, item_id: String, count: int) -> int:
	if not BUYBACK.has(npc_id) or not BUYBACK[npc_id].has(item_id):
		return 0
	if npc_id == "edward" and guild_rank_index < 2:
		show_message("Эдвард скупает золотую руду только с ранга D.")
		return 0
	var n := mini(count, mini(Inventory.get_count(item_id), get_buyback_left(npc_id, item_id)))
	if n <= 0:
		return 0
	var price := get_buyback_price(npc_id, item_id)
	Inventory.remove_item(item_id, n)
	if not buyback_used.has(npc_id):
		buyback_used[npc_id] = {}
	buyback_used[npc_id][item_id] = int(buyback_used[npc_id].get(item_id, 0)) + n
	gold += price * n
	Achievements.notify_gold_earned(price * n)
	play_sfx(SFX_COINS, 1.0)
	show_message("Продано жителю: %s ×%d за %d золота." % [
		String(Inventory.get_item_info(item_id)["name"]), n, price * n])
	if hud:
		hud.refresh()
	return n


## Взнос в фонд гильдии у Эдварда: 250 з. → +50 очков, максимум 2 на ранг.
func donate_to_fund() -> bool:
	var key := str(guild_rank_index)
	if int(donations_by_rank.get(key, 0)) >= 2:
		show_message("На ранге %s лимит взносов в фонд исчерпан (2). Повышайте ранг." % guild_rank_name)
		return false
	if gold < 250:
		show_message("Не хватает золота: взнос — 250.")
		return false
	gold -= 250
	donations_by_rank[key] = int(donations_by_rank.get(key, 0)) + 1
	add_guild_points(50)
	play_sfx(SFX_COINS, 1.1)
	show_message("Взнос в фонд гильдии принят: +50 очков гильдии.")
	if hud:
		hud.refresh()
	return true


## Платное обновление доски у Эдварда: 100 з. (ранг C) / 250 з. (B и выше) —
## выполненные контракты снова свежие (сброс отметок выполнения).
func refresh_board_paid() -> bool:
	if guild_rank_index < 3:
		show_message("Обновление доски доступно с ранга C.")
		return false
	var price := 200 if guild_rank_index == 3 else 350 # аудит экономики:
	# самый прибыльный повтор (c_leather: кожа 60 -> награда 200, маржа +140)
	# при цене 100/250 оставался прибыльным (+40 з. и +400 очков за цикл без
	# дневного лимита) — обновление обязано быть стоком, а не источником.
	if gold < price:
		show_message("Не хватает золота: обновление доски — %d." % price)
		return false
	gold -= price
	completed_quest_ids.clear()
	play_sfx(SFX_COINS, 1.0)
	show_message("Эдвард вывесил свежие контракты: выполненные задания доски снова как новые.")
	if hud:
		hud.refresh()
	return true


## Цена экспресс-лечения у Анны по рангу: F–E 25, D–C 50, B–S 100 (Gemini).
func heal_cost() -> int:
	if guild_rank_index <= 1:
		return 25
	if guild_rank_index <= 3:
		return 50
	return 100


## Лечение у Анны: 100% HP на месте, без сохранения игры.
func heal_at_anna() -> bool:
	if player_hp >= player_max_hp:
		show_message("Здоровье и так полное.")
		return false
	var price := heal_cost()
	if gold < price:
		show_message("Не хватает золота: лечение у Анны — %d." % price)
		return false
	gold -= price
	set_player_hp(player_max_hp)
	play_sfx(SFX_COINS, 1.0)
	show_message("Анна перевязала раны и напоила отваром: здоровье полностью восстановлено.")
	if hud:
		hud.refresh()
	return true


# ------------------------------------------------- витрина Марты по рангам
func shop_item_unlocked(item_id: String) -> bool:
	if SHOP_GEAR_RANKS.has(item_id):
		return guild_rank_index >= int(SHOP_GEAR_RANKS[item_id])
	if SHOP_RES_RANKS.has(item_id):
		return guild_rank_index >= int(SHOP_RES_RANKS[item_id])
	return false


func get_shop_gear() -> Array:
	var out: Array = []
	for item_id in SHOP_GEAR_ORDER:
		out.append({"id": item_id, "unlocked": shop_item_unlocked(item_id),
			"rank_name": Data.rank_name(int(SHOP_GEAR_RANKS[item_id]))})
	return out


func get_shop_resources() -> Array:
	var out: Array = []
	for item_id in Data.RESOURCE_ORDER:
		var limit := int(SHOP_RES_LIMITS.get(item_id, 0))
		var left := -1
		if limit > 0:
			left = maxi(limit - int(shop_bought.get(item_id, 0)), 0)
		out.append({"id": item_id, "unlocked": shop_item_unlocked(item_id),
			"rank_name": Data.rank_name(int(SHOP_RES_RANKS.get(item_id, 99))),
			"limit": limit, "left": left})
	return out


## Покупка ресурса у Марты по 100% цены; редкие — с дневным лимитом (Gemini).
func buy_resource(item_id: String) -> bool:
	if not SHOP_RES_RANKS.has(item_id) or not shop_item_unlocked(item_id):
		show_message("Марта пока не торгует этим с вашим рангом.")
		return false
	var limit := int(SHOP_RES_LIMITS.get(item_id, 0))
	if limit > 0 and int(shop_bought.get(item_id, 0)) >= limit:
		show_message("Дневной запас у Марты исчерпан: %s будет завтра (после сна)." %
			String(Inventory.get_item_info(item_id)["name"]))
		return false
	var price := int(Inventory.get_item_info(item_id)["price"])
	if gold < price:
		show_message("Не хватает золота: нужно %d, у вас %d." % [price, gold])
		return false
	gold -= price
	Inventory.add_item(item_id)
	if limit > 0:
		shop_bought[item_id] = int(shop_bought.get(item_id, 0)) + 1
	play_sfx(SFX_COINS, 1.0)
	show_message("Куплено у Марты: %s" % String(Inventory.get_item_info(item_id)["name"]))
	if hud:
		hud.refresh()
	return true


# ------------------------------------------------- крафт и расходники
## Применение расходника из инвентаря. Лечение при полном HP не тратится
## (проверка до Crafting.use_item — требование автора системы). Изделия
## станций (STATION_USE) и постоянные улучшения (UPGRADE_IDS) обрабатываются
## здесь же, до старых рецептов CraftingSystem.
## Живая вода (h_u6_panacea): шанс не потратить зелье при применении.
## true — зелье сохраняется (не списывать / вернуть в сумку).
func _roll_potion_save(item_id: String) -> bool:
	if item_id != "health_potion" and item_id != "greater_potion" and item_id != "potion_hp_greater":
		return false
	var chance := _skill_bonus(&"potion_save_chance")
	if chance <= 0.0:
		return false
	return randf() < chance


func use_consumable(item_id: String) -> bool:
	if Inventory.get_count(item_id) < 1:
		return false
	# Постоянные улучшения каталога (12 upgrade_*): эффекты из UPGRADE_EFFECTS,
	# включая poison_chance_add / max_hp / poison_resist — ДО ветки UPGRADE_IDS
	# (та знает только 4 ключа upgrade_bonuses и молча потеряла бы остальные).
	if CatalogCraftUpgradesPack.try_apply_upgrade_item(self, item_id):
		return true
	# Зелья/масла/свитки каталога (масло — только при надетом оружии).
	if oil_magic != null and oil_magic.try_use_item(self, item_id):
		return true
	var info := Inventory.get_item_info(item_id)
	var iname := String(info.get("name", item_id))
	if UPGRADE_IDS.has(item_id):
		# Постоянное улучшение: бонусы из stats предмета суммируются в забег.
		var stats: Dictionary = info.get("stats", {})
		for key in stats.keys():
			if upgrade_bonuses.has(key):
				upgrade_bonuses[key] = int(upgrade_bonuses[key]) + int(stats[key])
		Inventory.remove_item(item_id, 1)
		Events.item_used.emit(item_id)
		_recalc_stats(false)
		show_message("Улучшение применено: %s. Бонусы действуют постоянно." % iname)
		play_sfx(SFX_METAL, 1.2)
		if hud:
			hud.refresh()
		return true
	if STATION_USE.has(item_id):
		var fx: Dictionary = STATION_USE[item_id]
		if fx.has("heal") and not fx.has("max_hp_bonus") and player_hp >= player_max_hp:
			show_message("Здоровье полное — %s не потрачено." % iname)
			return false
		_buffs[item_id] = fx.duplicate()
		# Длительности с бонусами древа: еда — food_buff_pct, свет — torch_duration_pct.
		var minutes := float(fx.get("minutes", 0.0))
		if item_id == "stew_hunter" or item_id == "jelly_crawler":
			minutes *= 1.0 + _skill_bonus(&"food_buff_pct")
		if fx.has("light"):
			minutes *= 1.0 + _skill_bonus(&"torch_duration_pct")
		_buffs[item_id]["until"] = _now_abs_minutes() + minutes
		var potion_saved := _roll_potion_save(item_id)
		if not potion_saved:
			Inventory.remove_item(item_id, 1)
		Events.item_used.emit(item_id)
		if fx.has("max_hp_bonus"):
			_recalc_stats(false)
		if fx.has("heal"):
			# Зелье станции лечит сильнее с бонусом древа potion_heal_pct.
			var heal_amt := int(fx["heal"])
			if item_id == "potion_hp_greater":
				heal_amt = roundi(float(heal_amt) * (1.0 + _skill_bonus(&"potion_heal_pct")))
			set_player_hp(player_hp + heal_amt)
		var parts: Array[String] = []
		if fx.has("heal"):
			parts.append("+%d HP" % int(fx["heal"]))
		if potion_saved:
			parts.append("зелье не потрачено (Живая вода)")
		if fx.has("light"):
			parts.append("свет вокруг героя")
		if fx.has("max_hp_bonus"):
			parts.append("+%d к макс. HP" % int(fx["max_hp_bonus"]))
		if fx.has("gather_pct"):
			parts.append("+%d%% к добыче" % int(fx["gather_pct"]))
		if fx.has("damage_pct"):
			parts.append("+%d%% к урону и вампиризм %d%%" % [int(fx["damage_pct"]), int(fx["lifesteal_pct"])])
		show_message("%s: %s." % [iname, ", ".join(parts)])
		play_sfx(SFX_METAL, 1.3)
		if hud:
			hud.refresh()
		return true
	var effect := Crafting.get_use_effect(item_id)
	if effect.is_empty():
		return false
	if effect.has("heal") and player_hp >= player_max_hp:
		show_message("Здоровье полное — %s не потрачено." % iname)
		return false
	var res := Crafting.use_item(item_id)
	if not bool(res.get("ok", false)):
		return false
	if res.has("heal"):
		# Лечебные зелья CraftingSystem — с бонусом древа potion_heal_pct.
		var heal_amt := int(res["heal"])
		if item_id == "health_potion" or item_id == "greater_potion":
			heal_amt = roundi(float(heal_amt) * (1.0 + _skill_bonus(&"potion_heal_pct")))
		set_player_hp(player_hp + heal_amt)
		var msg := "%s: восстановлено %d HP." % [iname, heal_amt]
		if _roll_potion_save(item_id):
			Inventory.add_item(item_id, 1)
			msg += " Зелье не потрачено (Живая вода)."
		show_message(msg)
	if res.has("damage_buff"):
		show_message("%s: +%d к урону на %d секунд!" % [iname, int(res["damage_buff"]), int(res.get("duration", 60.0))])
	play_sfx(SFX_METAL, 1.3)
	if hud:
		hud.refresh()
	Events.item_used.emit(item_id)
	return true


# ------------------------------------------------- новый экран инвентаря
## Экран InventoryScreen (Claude, проверен на настоящем Inventory 59/62 +
## механические правки API при встраивании): кукла, сетка 6×4, карточка.
## Паузу ставит GamePause (use_game_pause), золото читает из main.gold.
func open_inventory_screen() -> void:
	if _inv_screen == null:
		_inv_layer = CanvasLayer.new()
		_inv_layer.layer = 60
		_inv_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_inv_layer)
		_inv_screen = InventoryScreen.new()
		_inv_screen.use_game_pause = true
		_inv_screen.gold_provider = func() -> int: return gold
		# Использование — только через пульт Events: экран объявляет
		# item_use_requested, исполняет main._on_item_use_requested →
		# use_consumable (раньше был ещё прямой connect — двойное списание).
		_inv_screen.use_requested.connect(func(item_id: String) -> void: Events.item_use_requested.emit(item_id))
		_inv_screen.sell_requested.connect(sell_one_item)
		_inv_layer.add_child(_inv_screen)
	if not _inv_screen.closed.is_connected(_on_inventory_screen_closed):
		_inv_screen.closed.connect(_on_inventory_screen_closed)
	_inv_screen.open()
	set_ui_open(true)


func _on_inventory_screen_closed() -> void:
	set_ui_open(false)
	if hud:
		hud.refresh()


## Продажа одной копии предмета из экрана инвентаря (цена — BalanceSystem 50%).
func sell_one_item(item_id: String) -> bool:
	if Inventory.get_count(item_id) < 1:
		return false
	var info := Inventory.get_item_info(item_id)
	if info.is_empty():
		return false
	var price := BalanceSystem.sell_price(int(info["price"]))
	if not Inventory.remove_item(item_id):
		return false
	gold += price
	Achievements.notify_gold_earned(price)
	play_sfx(SFX_COINS, 1.0)
	show_message("Продано: %s за %d золота." % [String(info["name"]), price])
	if hud:
		hud.refresh()
	return true


# ------------------------------------------------- заточка у Олега
func get_enchant_level(item_id: String) -> int:
	var info := Inventory.get_item_info(item_id)
	var slot := String(info.get("slot", ""))
	if slot == "":
		return 0
	var rec: Variant = enchant_levels.get(slot, {})
	if rec is Dictionary and String(Dictionary(rec).get("id", "")) == item_id:
		return int(Dictionary(rec).get("level", 0))
	return 0


## Восстановление заточки из сейва: новый слотовый формат и миграция старого
## плоского {item_id: уровень} (v5 и старше).
func _restore_enchant(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for k in Dictionary(raw).keys():
			var v: Variant = Dictionary(raw)[k]
			if v is Dictionary:
				out[String(k)] = {"id": String(Dictionary(v).get("id", "")),
					"level": int(Dictionary(v).get("level", 0))}
			else: # старый формат: ключ — item_id, значение — уровень
				var slot := String(Inventory.get_item_info(String(k)).get("slot", ""))
				if slot != "":
					out[slot] = {"id": String(k), "level": int(v)}
	return out


## Цена перехода с текущего уровня на следующий: {gold, res: {item_id: кол-во}}.
func enchant_cost(item_id: String) -> Dictionary:
	var lvl := get_enchant_level(item_id)
	if lvl >= ENCHANT_MAX:
		return {}
	return {"gold": int(ENCHANT_GOLD[lvl]), "res": Dictionary(ENCHANT_RES[lvl]).duplicate()}


func _enchant_res_text(res: Dictionary) -> String:
	var parts: Array[String] = []
	for rid in res.keys():
		parts.append("%s ×%d" % [String(Inventory.get_item_info(String(rid))["name"]), int(res[rid])])
	return ", ".join(parts)


## Список снаряжения героя для окна заточки (строки строит игра, рисует HUD).
func get_enchant_list() -> Array:
	var out: Array = []
	for item_id in Data.GEAR_ORDER:
		if not is_item_owned(item_id):
			continue
		var info := Inventory.get_item_info(item_id)
		var istats: Dictionary = info.get("stats", {})
		var stat := int(istats.get("damage", 0)) + int(istats.get("defense", 0))
		var lvl := get_enchant_level(item_id)
		var text := "%s +%d (стат: %d)" % [String(info["name"]), lvl, stat + lvl]
		var button := "Макс."
		var can := false
		if lvl < ENCHANT_MAX:
			var cost := enchant_cost(item_id)
			text += ". Улучшение до +%d: %d з. + %s" % [lvl + 1, int(cost["gold"]), _enchant_res_text(cost["res"])]
			button = "Улучшить"
			can = gold >= int(cost["gold"])
			if can:
				for rid in Dictionary(cost["res"]).keys():
					if Inventory.get_count(String(rid)) < int(cost["res"][rid]):
						can = false
		out.append({"id": item_id, "text": text, "button": button, "can": can})
	return out


## Заточка +1: без случайности и поломок; бонус — через _equipped_enchant_bonus.
func enchant_item(item_id: String) -> bool:
	if not is_item_owned(item_id):
		return false
	var cost := enchant_cost(item_id)
	if cost.is_empty():
		show_message("Заточка уже максимальная (+%d)." % ENCHANT_MAX)
		return false
	if gold < int(cost["gold"]):
		show_message("Не хватает золота на заточку: нужно %d." % int(cost["gold"]))
		return false
	for rid in Dictionary(cost["res"]).keys():
		if Inventory.get_count(String(rid)) < int(cost["res"][rid]):
			show_message("Не хватает ресурсов на заточку: нужно %s." % _enchant_res_text(cost["res"]))
			return false
	gold -= int(cost["gold"])
	for rid in Dictionary(cost["res"]).keys():
		Inventory.remove_item(String(rid), int(cost["res"][rid]))
	var eslot := String(Inventory.get_item_info(item_id).get("slot", ""))
	if eslot != "":
		enchant_levels[eslot] = {"id": item_id, "level": get_enchant_level(item_id) + 1}
	play_sfx(SFX_METAL, 1.1)
	show_message("Олег заточил: %s теперь +%d." % [
		String(Inventory.get_item_info(item_id)["name"]), get_enchant_level(item_id)])
	if hud:
		hud.refresh()
	return true


func _rest_at_bed() -> void:
	# Кат-сцена сна (3.4 с, пропуск по тапу после 0.6 с): перемотка времени
	# и все эффекты сна — в midpoint (1.7 с), диалог — по завершении.
	var now := TimeSystem.now()
	_sleep_cutscene.play_sleep(int(now.get("hour", 20)), int(now.get("minute", 0)),
		game_day + 1, _on_sleep_midpoint, _on_sleep_finished)


## Середина кат-сцены сна: перемотка TimeSystem к 06:00 следующего дня
## (сигнал new_day поднимет game_day, воскресит спавны и сбросит лимиты),
## бафф сна, лечение, сброс боевых состояний, автосейв. Раньше это тело
## было синхронным в _rest_at_bed; time_to() вызывается ОДИН раз за сон:
## раньше второй вызов внутри расчёта баффа перематывал ещё на сутки
## вперёд, а бафф тут же истекал (until == текущее время) — фикс аудита.
func _on_sleep_midpoint() -> void:
	Events.sleep_requested.emit()
	# Сон = перемотка TimeSystem к 06:00 следующего дня.
	var slept_minutes := TimeSystem.time_to(6)
	# Древо: сон дома даёт временный запас HP на день (sleep_bonus_hp) —
	# бафф до следующего утра; потолок пересчитает _recalc_stats ниже по стеку
	# (set_player_hp зажмёт по новому максимуму).
	var sleep_bonus := int(_skill_bonus(&"sleep_bonus_hp"))
	if sleep_bonus > 0:
		_buffs["skill_rest"] = {"max_hp_bonus": sleep_bonus,
			"until": _now_abs_minutes() + 1440.0}
		_recalc_stats(false)
	Events.hero_slept.emit(slept_minutes, game_day)
	set_player_hp(player_max_hp)
	# Этап 1: сон сбрасывает боевое состояние — статусы, стан, i-frames,
	# отбрасывание; выносливость восстанавливается полностью.
	if player and player.has_method("reset_combat_state"):
		player.reset_combat_state()
	respawn_zone = "village"
	respawn_cell = Vector2i(26, 50)
	Events.save_requested.emit() # автосейв после сна: файл пишет координатор Saves по пульту
	if hud:
		hud.refresh()


## Конец кат-сцены сна: пауза уже снята (окно снято со стека GamePause
## до вызова), управление возвращено игроку.
func _on_sleep_finished() -> void:
	if hud:
		hud.refresh()
		hud.show_dialog("Дом героя", "Вы отдохнули. Наступил день %d, здоровье полностью восстановлено.\nПрогресс сохранён (точка сохранения — дом героя)." % game_day)


## Имя последнего атаковавшего монстра — строка на экране GAME OVER.
func note_attacker(attacker_name: String) -> void:
	_last_killer = attacker_name


## СМЕРТЬ = КОНЕЦ ИГРЫ (решение пользователя 2026-12-07 11:55): классический
## GAME OVER — экран «ВЫ ПОГИБЛИ» с кнопками «Загрузить сохранение» /
## «В титульный экран». Сейв НЕ стирается, lock не создаётся, штрафа нет,
## пробуждения дома нет. Дубль (пульт hero_died + вызов из player.gd)
## отсекает флаг _game_over_shown.
func on_player_death() -> void:
	if _game_over_shown:
		return
	_game_over_shown = true
	# Смерть отменяет все отложенные переходы зон и закрывает окна.
	_transition_token += 1
	_changing = false
	if hud and hud.is_panel_open():
		hud.close_panels(true)
	_close_game_windows()
	Achievements.notify_death()
	GamePause.reset()
	GamePause.menu_enabled = false
	_show_game_over_screen()


## Экран GAME OVER: затемнение, «ВЫ ПОГИБЛИ», имя убийцы и две кнопки.
## Кнопки — обычные Button (клики работают: слой process_mode ALWAYS).
func _show_game_over_screen() -> void:
	if _game_over_layer != null:
		return
	_game_over_layer = CanvasLayer.new()
	_game_over_layer.name = "GameOverScreen"
	_game_over_layer.layer = 200
	_game_over_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_game_over_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.04, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_game_over_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_game_over_layer.add_child(center)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.07, 0.97)
	sb.border_color = Color(0.75, 0.25, 0.22)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 36.0
	sb.content_margin_right = 36.0
	sb.content_margin_top = 24.0
	sb.content_margin_bottom = 24.0
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)
	var title := Label.new()
	title.text = "ВЫ ПОГИБЛИ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(0.95, 0.30, 0.25))
	vb.add_child(title)
	var sub := Label.new()
	sub.text = "Тебя убил: %s" % _last_killer if _last_killer != "" else "Герой пал в бою."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 20)
	sub.add_theme_color_override("font_color", Color(0.92, 0.88, 0.80))
	vb.add_child(sub)
	var load_btn := Button.new()
	load_btn.name = "LoadSaveButton"
	load_btn.text = "Загрузить сохранение"
	load_btn.custom_minimum_size = Vector2(340, 52)
	load_btn.add_theme_font_size_override("font_size", 22)
	load_btn.disabled = not bool(inspect_save().get("ok", false))
	load_btn.pressed.connect(_on_game_over_load_pressed)
	vb.add_child(load_btn)
	var title_btn := Button.new()
	title_btn.name = "TitleButton"
	title_btn.text = "В титульный экран"
	title_btn.custom_minimum_size = Vector2(340, 52)
	title_btn.add_theme_font_size_override("font_size", 22)
	title_btn.pressed.connect(_on_game_over_title_pressed)
	vb.add_child(title_btn)
	JellyUI.attach_button(load_btn, "gold")
	JellyUI.attach_button(title_btn, "gold")


func _hide_game_over_screen() -> void:
	_game_over_shown = false
	if _game_over_layer != null:
		_game_over_layer.queue_free()
		_game_over_layer = null


## GAME OVER → «Загрузить сохранение»: герой жив, прогресс — из сейва
## (apply_save_data: зона, HP, золото, вещи; игрок перерождается в load_zone).
func _on_game_over_load_pressed() -> void:
	if load_game():
		_hide_game_over_screen()
		_close_title()
	else:
		show_message("Сохранение не найдено.")


## GAME OVER → «В титульный экран»: сейв не трогается, продолжить можно позже.
func _on_game_over_title_pressed() -> void:
	_hide_game_over_screen()
	show_title()


## Ворота (часть 2): переход заблокирован — показать hint, что не хватает.
func _on_zone_transition_blocked(_from_zone: String, _to_zone: String, _reason: StringName, hint: String) -> void:
	if hint != "":
		show_message(hint)


## Снимок сюжета на пульт (часть 2, story_quests_synced): сданные story_XX
## и активное задание — потребители: ZoneGateSystem, меню.
func _emit_story_sync() -> void:
	Events.story_quests_synced.emit(StoryQuests.get_completed_ids(), StoryQuests.get_active_quest_id())


func on_monster_killed(m: Node) -> void:
	# ZoneState: монстр помечается мёртвым по стабильному spawn_id и не
	# воскресает при пересборке зоны до срока респавна (7 дней).
	var m_spawn := String(m.get("spawn_id"))
	if m_spawn != "":
		ZoneState.mark_dead(current_zone, m_spawn, game_day)
	# Лут — Этап 2: ЕДИНСТВЕННЫЙ ролл MonsterHardcoreData.roll_loot
	# (ресурсы + трофеи вида + бонус элитки / лут босса). Отдельный ролл
	# TROPHY_LOOT убран: он дублировал бы шанс трофея. Шкуры/мясо/железы
	# и когти — по-прежнему только через освежевание туши (Skinning).
	var is_elite := bool(m.get("is_elite"))
	var is_boss := bool(m.get("is_boss"))
	var mid := String(m.get("monster_id"))
	var drops := MonsterHardcoreData.roll_loot(mid, is_elite, is_boss, rng,
		_skill_bonus(&"trophy_bonus_chance"))
	var loot_parts: Array[String] = []
	for item_id in drops.keys():
		var qty := int(drops[item_id])
		Inventory.add_item(String(item_id), qty)
		loot_parts.append("+%d %s" % [qty, String(Inventory.get_item_info(String(item_id)).get("name", item_id))])
	# Золото с монстра — Этап 2: диапазон MonsterHardcoreData.roll_gold
	# (элитка x2, босс 180-240, рудокоп +10% за ярус 3-5).
	var gold_drop := MonsterHardcoreData.roll_gold(mid, is_elite, is_boss, current_zone, rng)
	if gold_drop > 0:
		gold += gold_drop
		Achievements.notify_gold_earned(gold_drop)
		loot_parts.append("+%d золота" % gold_drop)
	play_sfx(SFX_COINS, 1.0)
	# Опыт: Progress даёт БАЗОВЫЙ опыт вида по monster_killed (таблица
	# MONSTER_XP); надбавку элитки (x2) и босса (950) начисляем здесь
	# напрямую — сигнал несёт только monster_id.
	var xp_total := int(m.get("xp_reward"))
	var xp_base := int(Progress.MONSTER_XP.get(mid, 0))
	if xp_total > xp_base:
		add_xp(xp_total - xp_base)
	# Сюжетная система считает убийства параллельно доске заданий.
	StoryQuests.notify_monster_killed(mid)
	Achievements.notify_monster_killed(mid)
	# Прогресс заданий на убийство — по виду монстра (цель задания = ID вида).
	# Раньше считался только в «darklands»; теперь у каждого биома свой вид,
	# поэтому убийства засчитываются в любой зоне.
	for qid in guild_system.active_quests.keys():
		var q: Dictionary = guild_system.quests_db[qid]
		if int(q["type"]) == GuildSystem.QuestType.KILL and String(q["target"]) == mid:
			guild_system.add_progress(qid, 1)
	# Опыт за убийство начислит Progress по событию пульта (таблица вида).
	Events.monster_killed.emit(mid, current_zone, (m as Node2D).global_position)
	var loot_text := ", ".join(loot_parts) if not loot_parts.is_empty() else "ничего не выпало"
	show_message("%s повержен! Добыча: %s, +%d опыта" % [String(m.get("monster_name")), loot_text, int(m.get("xp_reward"))])
	if hud:
		hud.refresh()


# ---------------------------------------------------------------- окна торговли и доски (Claude)
## Собирает список товаров для TradeWindow: снаряжение (покупка), ресурсы
## (покупка с лимитом дня), трофеи и расходники станций (только продажа),
## старые расходники CraftingSystem (только продажа). Поле rank — индекс
## ранга проекта (F=0…S=6), окно сверяет с переданным ему рангом.
func _trade_items() -> Array:
	var items: Array = []
	var gs: GuildSystem = guild_system
	for id in SHOP_GEAR_ORDER:
		var info := Inventory.get_item_info(id)
		var owned := Inventory.get_count(id)
		var equipped := false
		for slot in Inventory.SLOTS:
			if Inventory.get_equipped(slot) == id:
				equipped = true
				owned += 1
		items.append({
			"id": id, "name": String(info.get("name", id)), "price": int(info.get("price", 0)),
			"desc": String(info.get("desc", "")), "stats": info.get("stats", {}),
			"icon": Data.icon_for(id), "rank": int(SHOP_GEAR_RANKS.get(id, 0)),
			"owned": owned, "equipped": equipped, "for_sale": true,
		})
	for id in Data.RESOURCE_ORDER:
		var info := Inventory.get_item_info(id)
		var entry := {
			"id": id, "name": String(info.get("name", id)), "price": int(info.get("price", 0)),
			"desc": String(info.get("desc", "")), "stats": info.get("stats", {}),
			"icon": Data.icon_for(id), "rank": int(SHOP_RES_RANKS.get(id, 0)),
			"owned": Inventory.get_count(id), "equipped": false, "for_sale": true,
		}
		if SHOP_RES_LIMITS.has(id):
			entry["stock_max"] = int(SHOP_RES_LIMITS[id])
			entry["stock_left"] = maxi(0, int(SHOP_RES_LIMITS[id]) - int(shop_bought.get(id, 0)))
		items.append(entry)
	# Только продажа: трофеи, изделия станций, зелья CraftingSystem. Предметы,
	# нужные активным заданиям доски (не «Охота»), окно помечает квестовыми.
	var quest_targets := {}
	if gs != null:
		for qid in gs.active_quests.keys():
			var q: Dictionary = gs.quests_db.get(qid, {})
			if int(q.get("type", -1)) != GuildSystem.QuestType.KILL:
				quest_targets[String(q.get("target", ""))] = true
	var sell_only: Array = []
	sell_only.append_array(TROPHY_IDS)
	sell_only.append_array(STATION_ITEM_IDS)
	sell_only.append_array(["health_potion", "greater_potion", "battle_elixir"])
	for id in sell_only:
		var info := Inventory.get_item_info(id)
		items.append({
			"id": id, "name": String(info.get("name", id)), "price": int(info.get("price", 0)),
			"desc": String(info.get("desc", "")), "stats": info.get("stats", {}),
			"icon": Data.icon_for(id), "rank": 0, "owned": Inventory.get_count(id),
			"equipped": false, "for_sale": false, "quest": quest_targets.has(id),
		})
	return items


## Текущий торговец открытого окна торговли (id жителя из Merchants).
var _current_merchant := "marta"


## Список окна торговли для конкретного торговца: покупка — ассортимент
## Merchants.get_shop_items (ранги и дневные лимиты — системы торговцев),
## продажа — то, что этот торговец принимает из сумки (Merchants buyback).
func _trade_items_for(merchant_id: String) -> Array:
	var items: Array = []
	var seen := {}
	# Квестовые цели — для пометки «Квестовый» и во вкладке продажи.
	var quest_targets := {}
	for qid in guild_system.active_quests.keys():
		var q: Dictionary = guild_system.quests_db[qid]
		if int(q["type"]) != GuildSystem.QuestType.KILL:
			quest_targets[String(q["target"])] = true
	for entry in Merchants.get_shop_items(StringName(merchant_id)):
		var id := String(entry["id"])
		var info := Inventory.get_item_info(id)
		var owned := Inventory.get_count(id)
		var equipped := false
		for slot in Inventory.SLOTS:
			if Inventory.get_equipped(slot) == id:
				equipped = true
				owned += 1
		var e := {
			"id": id, "name": String(entry.get("name", String(info.get("name", id)))),
			"price": int(entry.get("price", 0)),
			"desc": String(entry.get("desc", "")), "stats": entry.get("stats", {}),
			"icon": Data.icon_for(id), "rank": int(entry.get("required_rank", 0)),
			"owned": owned, "equipped": equipped, "for_sale": true,
			"quest": quest_targets.has(id),
			"sell_price": Merchants.get_sell_price(StringName(id)),
		}
		if int(entry.get("daily_limit", 0)) > 0:
			e["stock_max"] = int(entry["daily_limit"])
			e["stock_left"] = int(entry.get("stock_left", 0))
		items.append(e)
		seen[id] = true
	# Продажа: предметы сумки, которые торговец принимает (без надетых).
	# Предмет, уже есть в витрине, второй раз не добавляем: иначе во вкладке
	# продажи он показывается дважды с разными ценами (витринной и базовой),
	# а витринная запись уже несёт owned и реальную цену выкупа.
	for id in Inventory.get_bag().keys():
		var sid := String(id)
		if seen.has(sid):
			continue
		if not Merchants.can_merchant_buy_item(StringName(merchant_id), StringName(sid)):
			continue
		var info := Inventory.get_item_info(sid)
		items.append({
			"id": sid, "name": String(info.get("name", sid)), "price": int(info.get("price", 0)),
			"desc": String(info.get("desc", "")), "stats": info.get("stats", {}),
			"icon": Data.icon_for(sid), "rank": 0, "owned": Inventory.get_count(sid),
			"equipped": false, "for_sale": false, "quest": quest_targets.has(sid),
			"sell_price": Merchants.get_sell_price(StringName(sid)),
		})
	return items


## Открыть торговлю окном TradeWindow (Claude) у конкретного жителя:
## ассортимент и исполнение сделок — система Merchants через шину Events
## (trade_buy/sell/sell_all_requested исполняет Merchants, не main).
func open_trade_window(merchant_id := "marta") -> void:
	_current_merchant = merchant_id
	if _trade_window == null:
		_trade_window = TradeWindow.new()
		add_child(_trade_window)
		_trade_window.buy_requested.connect(_on_trade_buy)
		_trade_window.sell_requested.connect(_on_trade_sell)
		_trade_window.sell_all_requested.connect(_on_trade_sell_all)
		_trade_window.closed.connect(func() -> void: set_ui_open(false))
	set_ui_open(true)
	var minfo := Merchants.get_merchant_info(StringName(merchant_id))
	_trade_window.setup(_trade_items_for(merchant_id), gold,
		int(guild_system.current_rank), String(minfo.get("name", merchant_id)))
	_trade_window.open()
	# Часть 1: желейная физика кнопок торговли (идемпотентно).
	JellyUI.attach_recursive(_trade_window, "gold")


func _trade_refresh() -> void:
	if _trade_window != null and _trade_window.visible:
		_trade_window.refresh(gold, _trade_items_for(_current_merchant))
		JellyUI.attach_recursive(_trade_window, "gold")


## Сделки окна исполняет Merchants по запросам шины; main только объявляет
## запрос с id текущего торговца и обновляет окно по факту исполнения.
func _on_trade_buy(item_id: String) -> void:
	Events.trade_buy_requested.emit(_current_merchant, item_id)
	_trade_refresh()
	if hud:
		hud.refresh()


func _on_trade_sell(item_id: String) -> void:
	Events.trade_sell_requested.emit(_current_merchant, item_id)
	_trade_refresh()
	if hud:
		hud.refresh()


func _on_trade_sell_all() -> void:
	Events.trade_sell_all_requested.emit(_current_merchant)
	_trade_refresh()
	if hud:
		hud.refresh()


## Открыть доску заданий окном QuestBoard (Claude): карточки из quests_db
## системы гильдии, свои сигналы окна ведут в accept_quest/turn_in_quest.
func open_quest_board() -> void:
	if _quest_board == null:
		_board_layer = CanvasLayer.new()
		_board_layer.layer = 55
		_board_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_board_layer)
		_quest_board = QuestBoard.new()
		_board_layer.add_child(_quest_board)
		_quest_board.quest_take_requested.connect(accept_quest)
		_quest_board.quest_turn_in_requested.connect(turn_in_quest)
		# Пульт Events: те же запросы объявляются на пульте (исполняет main).
		_quest_board.quest_take_requested.connect(func(qid: String) -> void: Events.quest_take_requested.emit(qid))
		_quest_board.quest_turn_in_requested.connect(func(qid: String) -> void: Events.quest_turn_in_requested.emit(qid))
		_quest_board.closed.connect(func() -> void: set_ui_open(false))
	set_ui_open(true)
	_quest_board.setup(guild_system, completed_quest_ids)
	_quest_board.open()


## Закрыть окна Claude (смерть, загрузка, титул): без сигналов в игру.
func _close_game_windows() -> void:
	if _trade_window != null and _trade_window.visible:
		_trade_window.close()
	if _quest_board != null and _quest_board.is_open():
		_quest_board.close()
	if _station_window != null and _station_window.is_open():
		_station_window.close_window()
	if _inv_screen != null and _inv_screen.visible:
		_inv_screen.close()
	if _rpg_menu != null and _rpg_menu.is_menu_open():
		_rpg_menu.close_menu()


# ---------------------------------------------------------------- крафт у станций (Claude CraftingStations)
## Крафт ТОЛЬКО у станций: Том — верстак, Анна — алхимия, Олег — кузня.
## Атомарность и откат гарантирует сам модуль; здесь — сообщение игроку.
func craft_at_station(recipe_id: String, station: String) -> void:
	var res := CraftingStations.craft(recipe_id, station, Inventory)
	if bool(res.get("ok", false)):
		var result_id := String(res.get("result_id", ""))
		var note := _apply_craft_save_bonus(Dictionary(CraftingStations.RECIPES[recipe_id]["ingredients"]))
		show_message("Готово: %s ×%d.%s" % [Inventory.get_item_info(result_id)["name"], int(res.get("count", 1)), note])
	else:
		show_message(String(res.get("reason", "Не удалось создать предмет.")))
	if hud:
		hud.refresh()


## Крафт рецепта зелий/масел/подарков (каталог) — как craft_at_station,
## но через CatalogPotionsMagicPack.craft.
func _craft_potions_recipe(recipe_id: String) -> void:
	var res := CatalogPotionsMagicPack.craft(recipe_id, Inventory)
	if bool(res.get("ok", false)):
		var result_id := String(res.get("result_id", ""))
		var note := _apply_craft_save_bonus(Dictionary(CatalogPotionsMagicPack.RECIPES[recipe_id]["ingredients"]))
		show_message("Готово: %s ×%d.%s" % [Inventory.get_item_info(result_id)["name"], int(res.get("count", 1)), note])
	else:
		show_message(String(res.get("reason", "Не удалось создать предмет.")))
	if hud:
		hud.refresh()


## Древо навыков: каждый ингредиент с шансом craft_save_chance не потрачен.
## Возвращает приписку к сообщению («» — ничего не сэкономлено).
func _apply_craft_save_bonus(ingredients: Dictionary) -> String:
	var save_chance := _skill_bonus(&"craft_save_chance")
	if save_chance <= 0.0:
		return ""
	var saved_any := false
	for ing_id in ingredients.keys():
		if rng.randf() < save_chance:
			Inventory.add_item(String(ing_id), int(ingredients[ing_id]))
			saved_any = true
	return " Часть сырья сэкономлена навыком." if saved_any else ""


## Кнопки рецептов одной станции для панели жителя (Том/Анна/Олег).
func _station_actions(station: String) -> Array:
	var acts: Array = []
	for recipe_id in CraftingStations.recipes_for_station(station):
		var chk := CraftingStations.can_craft(recipe_id, station, Inventory)
		var recipe: Dictionary = CraftingStations.RECIPES[recipe_id]
		var result_id := String(recipe["result"])
		var text := "Сделать: %s (%s)" % [
			String(CraftingStations.item_name(result_id)), _craft_cost_text(recipe["ingredients"])]
		if not bool(chk.get("ok", false)):
			text += " — " + String(chk.get("reason", ""))
		acts.append({"label": text, "action": func() -> void: craft_at_station(recipe_id, station)})
	return acts


func _craft_cost_text(inputs: Dictionary) -> String:
	var parts: Array[String] = []
	for id in inputs.keys():
		parts.append("%s ×%d" % [String(CraftingStations.item_name(String(id))), int(inputs[id])])
	return ", ".join(parts)


# ------------------------------------------------- этап 2: туши, копание, заклинания, дом Антонио
## Размещение домашней станции (верстак / алхимия / книга) в доме героя:
## интерактив + стена в клетке, как у dig_stone.
func _place_home_station(cell: Vector2i, action: String, title: String, tex: Texture2D) -> void:
	var node: StaticBody2D = InteractableScript.new()
	node.position = cell_center(cell)
	node.setup(self, action, title, tex, 1.0, Vector2(30, 20))
	world.add_child(node)
	_grid_walls[cell] = true


## Копание: удар по ближайшему камню dig_stone рядом с героем (Mining считает
## слой по клетке, проверяет кирку и выдаёт добычу через шину).
func _dig_nearest_stone() -> void:
	if player == null:
		return
	var best_cell := Vector2i(-1, -1)
	var best_dist := 56.0
	for cell in _dig_nodes.keys():
		var d := player.global_position.distance_to((_dig_nodes[cell] as Node2D).global_position)
		if d < best_dist:
			best_dist = d
			best_cell = cell
	if best_cell.x >= 0:
		Events.dig_stone_hit_requested.emit(current_zone, best_cell)


func _on_dig_stone_damaged(zone_id: String, cell: Vector2i, hits_left: int, _hits_needed: int) -> void:
	if zone_id != current_zone:
		return
	if _dig_nodes.has(cell):
		play_sfx(SFX_CHOP)
	show_message("Камень треснул. Осталось ударов: %d." % hits_left)


func _on_dig_stone_broken(zone_id: String, cell: Vector2i, loot: Dictionary) -> void:
	if zone_id == current_zone and _dig_nodes.has(cell):
		(_dig_nodes[cell] as Node).queue_free()
		_dig_nodes.erase(cell)
		_grid_walls.erase(cell)
		Steering.set_grid(_grid_walls, current_bounds.size, Vector2i.ZERO)
	var parts: Array[String] = []
	for item_id in loot.keys():
		parts.append("%s ×%d" % [String(Inventory.get_item_info(String(item_id)).get("name", item_id)), int(loot[item_id])])
	show_message("Камень разбит! Добыто: %s." % ", ".join(parts))


func _on_mining_rejected(reason: String) -> void:
	if reason == "need_better_pickaxe":
		show_message("Порода слишком твёрдая: для этого слоя нужна кирка крепче.")
	else:
		show_message("Копать здесь нельзя.")


# ---------------------------------------------------------------- рубка леса и рука
## Дерево повреждено: спрайт сжимается, как у узлов добычи, + звук рубки.
func _on_tree_damaged(zone_id: String, cell: Vector2i, hits_left: int, hits_needed: int) -> void:
	if zone_id != current_zone or not _trees.has(cell):
		return
	var rec: Dictionary = _trees[cell]
	var body := rec.get("node") as Node2D
	if body == null or not is_instance_valid(body):
		return
	play_sfx(SFX_CHOP)
	for c in body.get_children():
		if c is Sprite2D:
			var k := 0.55 + 0.45 * float(hits_left) / float(maxi(hits_needed, 1))
			(c as Sprite2D).scale = Vector2.ONE * float(rec.get("scale", 1.0)) * k
	show_message("Треск! Осталось ударов: %d." % hits_left)


## Дерево срублено: убрать статику и освободить клетку в сетке Steering.
func _on_tree_felled(zone_id: String, cell: Vector2i, wood_amount: int) -> void:
	if zone_id == current_zone and _trees.has(cell):
		var rec: Dictionary = _trees[cell]
		var body := rec.get("node") as Node
		if body != null and is_instance_valid(body):
			body.queue_free()
		_trees.erase(cell)
		_grid_walls.erase(cell)
		Steering.set_grid(_grid_walls, current_bounds.size, Vector2i.ZERO)
	play_sfx(SFX_CHOP, 1.5)
	show_message("Срублено! Добыто древесины: %d." % wood_amount)


func _on_tree_chop_rejected(reason: String) -> void:
	show_message(reason)


## Деревья отросли: доставить недостающие живые деревья текущей зоны.
func _on_trees_regrown(_day: int) -> void:
	var layout_key := String(LAYOUT_KEYS[current_zone])
	for o in MapLayout.get_zone_objects(layout_key):
		var t := String(o["object"])
		if t != "tree_leafy_whole" and t != "tree_pine_whole" and t != "tree_gloam_whole":
			continue
		var cell := Vector2i(int(o["x"]), int(o["y"]))
		if not _trees.has(cell):
			_place_tree(cell, StringName(t))


## Выдача предмета в сумку по просьбе системы (TreeChopping: древесина).
func _on_inventory_add_requested(item_id: StringName, count: int, _source: StringName) -> void:
	add_resource(String(item_id), count)


# ---------------------------------------------------------------- рука героя
## Предмет в руке: инструмент из слота tool, иначе оружие, иначе пусто.
func get_active_hand_item() -> String:
	var tool := Inventory.get_equipped("tool")
	if tool != "":
		return tool
	return Inventory.get_equipped("weapon")


## Режим руки для систем: axe / pickaxe / knife / sickle / weapon / hand.
func get_hand_mode() -> StringName:
	var item_id := get_active_hand_item()
	# Каталог ч.3: 40 кирок + 60 топоров — по meta category, а не по списку id.
	var meta: Dictionary = ItemCatalogCore.get_item_meta(item_id)
	match String(meta.get("category", "")):
		"pickaxe":
			return &"pickaxe"
		"axe":
			return &"axe"
	match item_id:
		"tool_axe", "steel_axe":
			return &"axe"
		"pickaxe_wood", "pickaxe_iron", "pickaxe_steel":
			return &"pickaxe"
		"skinning_knife":
			return &"knife"
		"sickle":
			return &"sickle"
		"":
			return &"hand"
		_:
			return &"weapon"


func _emit_active_hand_changed() -> void:
	Events.active_hand_changed.emit(get_hand_mode(), StringName(get_active_hand_item()))


func _on_equipment_changed_hand() -> void:
	_emit_active_hand_changed()


## Переключатель руки (кнопка HUD): цикл по инструментам героя —
## топор → кирки → нож → серп → пустая рука (оружие). Надетый инструмент
## возвращается в сумку, следующий надевается в слот tool.
func cycle_hand_tool() -> void:
	var owned: Array[String] = []
	for tid in ["tool_axe", "pickaxe_wood", "pickaxe_iron", "pickaxe_steel", "skinning_knife", "sickle"]:
		if Inventory.get_count(tid) > 0 or Inventory.get_equipped("tool") == tid:
			owned.append(tid)
	# Каталог ч.3: новые кирки/топоры — по meta category, в порядке id.
	var catalog_tools: Array[String] = []
	for cid in Inventory.get_bag().keys():
		var cs := String(cid)
		if Inventory.get_count(cs) > 0:
			var cmeta: Dictionary = ItemCatalogCore.get_item_meta(cs)
			if String(cmeta.get("category", "")) in ["pickaxe", "axe"]:
				catalog_tools.append(cs)
	var eq_tool := Inventory.get_equipped("tool")
	if eq_tool != "" and not catalog_tools.has(eq_tool):
		var emeta: Dictionary = ItemCatalogCore.get_item_meta(eq_tool)
		if String(emeta.get("category", "")) in ["pickaxe", "axe"]:
			catalog_tools.append(eq_tool)
	catalog_tools.sort()
	owned.append_array(catalog_tools)
	if owned.is_empty():
		show_message("У вас нет инструментов. Топор и кирку продаёт Марта.")
		return
	var cur := Inventory.get_equipped("tool")
	var idx := owned.find(cur)
	var next_idx := 0 if idx < 0 else (idx + 1) % (owned.size() + 1)
	if next_idx >= owned.size():
		if Inventory.unequip("tool"):
			show_message("Рука свободна: действует оружие.")
	else:
		var next_id: String = owned[next_idx]
		if Inventory.equip(next_id):
			show_message("В руке: %s" % String(Inventory.get_item_info(next_id).get("name", next_id)))
	if player and player.has_method("refresh_equipment"):
		player.refresh_equipment()
	if hud:
		hud.refresh()


## Туши (Skinning): узел на земле там, где пал зверь; освежевание — по действию.
func _on_corpse_spawned(corpse_id: String, monster_id: String, world_pos: Vector2, zone_id: String) -> void:
	if zone_id != current_zone or _corpse_nodes.has(corpse_id):
		return
	_make_corpse_node(corpse_id, monster_id, world_pos)


func _make_corpse_node(corpse_id: String, monster_id: String, world_pos: Vector2) -> void:
	var mname := String(monster_stats.get_stats(monster_id).get("name", "Зверь"))
	var node: StaticBody2D = InteractableScript.new()
	node.position = world_pos
	if TEX_CARCASSES.has(monster_id):
		node.setup(self, "corpse", "Туша: %s" % mname,
			TEX_CARCASSES[monster_id], 0.8, Vector2(28, 14))
	else:
		node.setup(self, "corpse", "Туша: %s" % mname, TEX_ROCK, 0.8, Vector2(28, 14))
		node.modulate = Color(0.62, 0.45, 0.4)
	node.set_meta("corpse_id", corpse_id)
	world.add_child(node)
	_corpse_nodes[corpse_id] = node


func _spawn_corpse_nodes_for_zone(zone_id: String) -> void:
	if not has_node("/root/Skinning"):
		return
	for c in Skinning.get_corpses_for_zone(zone_id):
		_make_corpse_node(String(c["corpse_id"]), String(c["monster_id"]), c["world_pos"])


func _on_corpse_removed(corpse_id: String, _reason: String) -> void:
	if _corpse_nodes.has(corpse_id):
		(_corpse_nodes[corpse_id] as Node).queue_free()
		_corpse_nodes.erase(corpse_id)


func _skin_nearest_corpse() -> void:
	if player == null:
		return
	var best_id := ""
	var best_dist := 56.0
	for corpse_id in _corpse_nodes.keys():
		var d := player.global_position.distance_to((_corpse_nodes[corpse_id] as Node2D).global_position)
		if d < best_dist:
			best_dist = d
			best_id = corpse_id
	if best_id != "":
		Events.skin_corpse_requested.emit(best_id)


func _on_corpse_skinned(_corpse_id: String, _monster_id: String, loot: Dictionary) -> void:
	var parts: Array[String] = []
	for item_id in loot.keys():
		parts.append("%s ×%d" % [String(Inventory.get_item_info(String(item_id)).get("name", item_id)), int(loot[item_id])])
	show_message("Освежевано: %s." % ", ".join(parts))


func _on_skinning_knife_required(_corpse_id: String, message: String) -> void:
	show_message(message)


## Заклинания: клавиши слотов 1/2/3 — каст через шину (Spells проверяет
## открытие, слот, кулдаун и ману; эффект приходит spell_effect_triggered).
func _unhandled_input(event: InputEvent) -> void:
	# Esc в чистом игровом поле — меню VX Ace (RpgMenu). Когда открыты другие
	# окна или титул — Esc обрабатывают GamePause и само меню, как раньше.
	if event.is_action_pressed("ui_cancel") and not is_title_open() \
			and GamePause.open_windows().is_empty() and player_hp > 0:
		Events.menu_toggle_requested.emit()
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey):
		return
	var k := event as InputEventKey
	if not k.pressed or k.echo:
		return
	var slot := -1
	match k.keycode:
		KEY_1: slot = 0
		KEY_2: slot = 1
		KEY_3: slot = 2
	if slot >= 0:
		cast_spell_slot(slot)


## Каст активного заклинания из слота 0..2 (клавиши 1/2/3 и сенсорные кнопки HUD).
func cast_spell_slot(slot: int) -> void:
	if slot < 0 or player == null or ui_open or player_hp <= 0:
		return
	var slots: Array = Spells.active_slots()
	if slot >= slots.size():
		return
	var spell_id := String(slots[slot])
	if spell_id == "":
		return
	Events.spell_cast_requested.emit(spell_id, _spell_aim_dir())


## Открытия заклинаний по сюжету (карточки Spells): story_02 — Искра,
## story_03 — Свет, story_06 — Дуга жара, story_08 — Эгида.
const SPELL_UNLOCK_BY_STORY := {
	"story_02": "spark_bolt", "story_03": "seal_light",
	"story_06": "flame_arc", "story_08": "aegis_of_seal",
}
const RANK_INDEX_D := 2 # F=0, E=1, D=2, C=3, B=4, A=5, S=6


func _on_story_completed_spells(quest_id: String, _reward: Dictionary) -> void:
	if SPELL_UNLOCK_BY_STORY.has(quest_id):
		Events.spell_unlock_requested.emit(String(SPELL_UNLOCK_BY_STORY[quest_id]))


func _on_rank_up_spells(new_rank: int) -> void:
	if new_rank >= RANK_INDEX_D:
		Events.spell_unlock_requested.emit("stone_ward") # Каменный оберег — ранг D
	_check_hunter_pulse()


func _on_level_up_spells(_new_level: int) -> void:
	_check_hunter_pulse()


## Зов следопыта: уровень 5 + ранг гильдии D (проверяется при обоих событиях
## и после загрузки сейва из apply_save_data).
func _check_hunter_pulse() -> void:
	if player_level >= 5 and guild_system and int(guild_system.current_rank) >= RANK_INDEX_D:
		Events.spell_unlock_requested.emit("hunter_pulse")


## Направление каста: ближайший видимый живой монстр до 320 px, иначе — взгляд героя.
func _spell_aim_dir() -> Vector2:
	var best: Node2D = null
	var best_dist := 320.0
	for m in get_tree().get_nodes_in_group("monsters"):
		if not is_instance_valid(m) or bool(m.get("is_dead")):
			continue
		var m_pos := (m as Node2D).global_position
		var d := player.global_position.distance_to(m_pos)
		if d < best_dist and not has_wall_between(player.global_position, m_pos):
			best_dist = d
			best = m
	if best != null:
		return (best.global_position - player.global_position).normalized()
	if player != null and player.has_method("get_facing_vec"):
		return Vector2(player.get_facing_vec())
	return Vector2.DOWN


func _on_spell_cast_rejected(spell_id: String, reason: String) -> void:
	var title := String(Spells.SPELLS.get(spell_id, {}).get("title", spell_id))
	var text := ""
	match reason:
		"not_enough_mp":
			text = "Не хватает маны на «%s»." % title
		"cooldown":
			text = "«%s» ещё не готово." % title
		"not_unlocked":
			text = "Заклинание «%s» ещё не открыто." % title
		"not_equipped":
			text = "«%s» нет в активных слотах (книга заклинаний — дома)." % title
		_:
			text = "Не удалось сотворить «%s»." % title
	show_message(text)


func _on_spell_unlocked(_spell_id: String, title: String) -> void:
	show_message("Открыто заклинание: «%s»! Слоты выбираются в книге заклинаний дома." % title)


## Эффекты заклинаний в мире: урон по монстрам, барьер, свет, крит.
## Этап 1: Дуга жара накладывает ожог и РЕАЛЬНЫЙ стан (MonsterAI.apply_stun
## через monster.apply_stun); ответный урон Эгиды не реализован — у урона
## по герою нет источника-узла (как и до Этапа 1).
func _on_spell_effect(spell_id: String, payload: Dictionary) -> void:
	if player == null:
		return
	var now := _now_sec()
	var origin := player.global_position + Vector2(0.0, -18.0)
	match spell_id:
		"spark_bolt":
			var rng_px := float(payload.get("range_tiles", 6.0)) * 32.0
			var target := _nearest_monster(rng_px)
			play_sfx(SFX_SLICE, 1.45)
			if target != null:
				var tpos := (target as Node2D).global_position + Vector2(0.0, -16.0)
				_spawn_spell_vfx("bolt", origin, tpos, Color(1.0, 0.78, 0.25), 22.0, 0.22)
				target.apply_combat_hit(int(payload.get("damage", 0)),
					CombatStatusData.DamageType.FIRE, player.global_position)
				_note_combat()
			else:
				var aim_s: Vector2 = payload.get("aim_dir", _spell_aim_dir())
				_spawn_spell_vfx("bolt", origin, origin + aim_s * minf(rng_px, 140.0), Color(1.0, 0.78, 0.25), 14.0, 0.20)
				show_message("Искра Печати: рядом нет цели.")
		"flame_arc":
			var aim: Vector2 = payload.get("aim_dir", Vector2.DOWN)
			var arc_radius := maxf(120.0, float(payload.get("radius_tiles", 3.0)) * 32.0)
			play_sfx(SFX_SLICE, 0.85)
			_spawn_spell_vfx("cone", origin, origin + aim * arc_radius, Color(1.0, 0.42, 0.14), arc_radius, 0.28)
			var hit_any := false
			for m in get_tree().get_nodes_in_group("monsters"):
				if not is_instance_valid(m) or bool(m.get("is_dead")):
					continue
				var to_m: Vector2 = (m as Node2D).global_position - player.global_position
				if to_m.length() <= arc_radius and absf(aim.angle_to(to_m.normalized())) < deg_to_rad(55.0):
					m.apply_combat_hit(int(payload.get("damage", 0)),
						CombatStatusData.DamageType.FIRE, player.global_position, false,
						CombatStatusData.StatusEffect.BURN, 1.0)
					m.apply_stun(float(payload.get("stun_sec", 1.2)))
					hit_any = true
			if hit_any:
				_note_combat()
		"seal_light":
			_spell_light_until = now + float(payload.get("duration_sec", 180.0))
			_update_hero_light()
			play_sfx(SFX_METAL, 1.5)
			_spawn_spell_vfx("ring", origin, origin, Color(1.0, 0.92, 0.55), 88.0, 0.38)
		"stone_ward":
			_barrier_hp = maxi(_barrier_hp, int(payload.get("barrier_hp", 35)))
			_ward_defense_until = now + float(payload.get("duration_sec", 30.0))
			play_sfx(SFX_METAL, 0.75)
			_spawn_spell_vfx("ring", origin, origin, Color(0.86, 0.70, 0.42), 54.0, 0.34)
			show_message("Каменный оберег: барьер %d, защита +6." % _barrier_hp)
		"aegis_of_seal":
			_barrier_hp = maxi(_barrier_hp, int(payload.get("barrier_hp", 80)))
			play_sfx(SFX_METAL, 1.25)
			_spawn_spell_vfx("ring", origin, origin, Color(0.55, 0.85, 1.0), 68.0, 0.40)
			show_message("Эгида Печати: барьер %d." % _barrier_hp)
		"hunter_pulse":
			_spell_crit_bonus = float(payload.get("crit_bonus", 0.15))
			_spell_crit_until = now + float(payload.get("duration_sec", 20.0))
			play_sfx(SFX_SLICE, 1.7)
			_spawn_spell_vfx("ring", origin, origin, Color(0.45, 0.95, 0.58), 115.0, 0.42)
			show_message("Зов следопыта: чутьё обострено, криты чаще.")


func _spawn_spell_vfx(kind: String, from_pos: Vector2, to_pos: Vector2, col: Color, radius: float, duration: float) -> void:
	if world == null:
		return
	var vfx := _SpellVfx.new()
	vfx.kind = kind
	vfx.position = from_pos
	vfx.rel_to = to_pos - from_pos
	vfx.color = col
	vfx.radius = radius
	vfx.z_index = 18
	world.add_child(vfx)
	var tw := vfx.create_tween()
	if kind == "ring":
		vfx.scale = Vector2(0.3, 0.3)
		tw.tween_property(vfx, "scale", Vector2.ONE, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(vfx, "modulate:a", 0.0, duration)
	else:
		tw.tween_property(vfx, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(vfx.queue_free)


class _SpellVfx extends Node2D:
	var kind := "ring"
	var rel_to := Vector2.ZERO
	var color := Color.WHITE
	var radius := 48.0

	func _draw() -> void:
		match kind:
			"bolt":
				draw_line(Vector2.ZERO, rel_to, color, 5.0, true)
				draw_line(Vector2.ZERO, rel_to, Color(1.0, 1.0, 1.0, 0.85), 2.0, true)
				draw_circle(rel_to, radius * 0.55, Color(color.r, color.g, color.b, 0.55))
				draw_arc(rel_to, radius, 0.0, TAU, 16, color, 2.5, true)
			"cone":
				var ang := rel_to.angle() if rel_to.length_squared() > 0.01 else PI * 0.5
				var half := deg_to_rad(55.0)
				var pts := PackedVector2Array([Vector2.ZERO])
				for i in range(11):
					var a := ang - half + (2.0 * half) * float(i) / 10.0
					pts.append(Vector2.from_angle(a) * radius)
				draw_colored_polygon(pts, Color(color.r, color.g, color.b, 0.38))
				draw_arc(Vector2.ZERO, radius, ang - half, ang + half, 16, Color(1.0, 0.85, 0.35, 0.9), 3.5, true)
			_:
				draw_circle(Vector2.ZERO, radius * 0.88, Color(color.r, color.g, color.b, 0.22))
				draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, color, 3.5, true)


func _nearest_monster(max_dist: float) -> Node:
	var best: Node = null
	var best_dist := max_dist
	for m in get_tree().get_nodes_in_group("monsters"):
		if not is_instance_valid(m) or bool(m.get("is_dead")):
			continue
		var d := player.global_position.distance_to((m as Node2D).global_position)
		if d < best_dist:
			best_dist = d
			best = m
	return best


## Домашние станции Антонио: верстак (свет, отмычка, кожаная броня) и
## алхимия (базовые зелья и еда) — подмножества рецептов CraftingStations;
## станция крафта у каждого рецепта — своя родная (can_craft проверяет её).
const HOME_WORKBENCH_RECIPES: Array = [
	["torch_resin", "workbench"], ["lantern_miner", "workbench"],
	["lockpick_stalker", "forge"], ["leather_vest", "workbench"],
]
const HOME_ALCHEMY_RECIPES: Array = [
	["health_potion", "alchemy"], ["stew_hunter", "alchemy"],
	["jelly_crawler", "alchemy"], ["battle_elixir", "alchemy"],
]


func _open_home_station(kind: String) -> void:
	if hud == null:
		return
	var pairs: Array = HOME_WORKBENCH_RECIPES if kind == "home_workbench" else HOME_ALCHEMY_RECIPES
	var title := "Верстак Антонио" if kind == "home_workbench" else "Алхимический стол Антонио"
	var line := "Станция отца: всё под рукой, как десять лет назад."
	hud.open_npc_panel(title, line, func() -> Array: return _recipe_actions(pairs))


## Кнопки рецептов по явным парам [рецепт, станция] — как _station_actions,
## но список задаёт вызывающий (домашние станции — подмножества).
func _recipe_actions(pairs: Array) -> Array:
	var acts: Array = []
	for pair in pairs:
		var recipe_id := String(pair[0])
		var station := String(pair[1])
		var chk := CraftingStations.can_craft(recipe_id, station, Inventory)
		var recipe: Dictionary = CraftingStations.RECIPES[recipe_id]
		var result_id := String(recipe["result"])
		var text := "Сделать: %s (%s)" % [
			String(CraftingStations.item_name(result_id)), _craft_cost_text(recipe["ingredients"])]
		if not bool(chk.get("ok", false)):
			text += " — " + String(chk.get("reason", ""))
		acts.append({"label": text, "action": func() -> void: craft_at_station(recipe_id, station)})
	return acts


## Книга заклинаний: выбор до 3 активных заклинаний из открытых.
func _open_spellbook() -> void:
	if hud == null:
		return
	hud.open_npc_panel("Книга заклинаний", "Запечатанная книга хранителей Печати. Открытые страницы светятся.",
		func() -> Array: return _spellbook_actions())


func _spellbook_actions() -> Array:
	var acts: Array = []
	var unlocked: Array = Spells.unlocked_spells()
	var slots: Array = Spells.active_slots()
	if unlocked.is_empty():
		acts.append({"label": "Страницы пусты: заклинания откроются по сюжету.", "action": func() -> void: pass})
		return acts
	var free_slot := -1
	for i in slots.size():
		if String(slots[i]) == "":
			free_slot = i
			break
	for spell_id in unlocked:
		var title := String(Spells.SPELLS[spell_id].get("title", spell_id))
		var cost := int(Spells.SPELLS[spell_id].get("mp_cost", 0))
		if slots.has(spell_id):
			var idx := slots.find(spell_id)
			acts.append({"label": "Убрать из слота %d: «%s»" % [idx + 1, title],
				"action": func() -> void: Events.spell_equip_requested.emit(idx, "")})
		elif free_slot >= 0:
			acts.append({"label": "В слот %d: «%s» (%d маны)" % [free_slot + 1, title, cost],
				"action": func() -> void: Events.spell_equip_requested.emit(free_slot, spell_id)})
		else:
			acts.append({"label": "«%s» (%d маны) — слоты заняты" % [title, cost],
				"action": func() -> void: show_message("Все 3 слота заняты: сначала уберите заклинание из слота.")})
	return acts


# ------------------------------------------------- окно станций (StationWindow)
## Единое окно станций в стиле торговли Марты (решение пользователя 2026-12-07):
## домашние станции, книга заклинаний и панели жителей открываются здесь.
## Старые открыватели _open_home_station/_open_spellbook/open_resident_panel
## оставлены: их используют пробы (stage2_probe, gui_probe).
func _ensure_station_window() -> StationWindow:
	if _station_window == null:
		_station_window = StationWindow.new()
		add_child(_station_window)
		_station_window.bind_game(self)
	return _station_window


func _open_station_window(kind: String) -> void:
	if kind == "spellbook":
		_ensure_station_window().open_spellbook("Книга заклинаний",
			"Запечатанная книга хранителей Печати. Открытые страницы светятся.")
		return
	var pairs: Array = HOME_WORKBENCH_RECIPES if kind == "home_workbench" else HOME_ALCHEMY_RECIPES
	var title := "Верстак Антонио" if kind == "home_workbench" else "Алхимический стол Антонио"
	_ensure_station_window().open_station(title,
		"Станция отца: всё под рукой, как десять лет назад.", pairs)


func _open_resident_window(npc_id: String) -> void:
	var lines: Array = AMBIENT_LINES.get(npc_id, ["..."])
	var line := String(lines[rng.randi() % lines.size()])
	_ensure_station_window().open_resident(npc_id,
		NpcIdentity.get_display_name(npc_id), line,
		func() -> Array: return _resident_actions(npc_id))


# ---------------------------------------------------------------- saves
## Пульт Events / Saves: секция гильдии в общем сейве. GuildSystem — узел
## main и подписаться на пульт раньше main не может, поэтому кладём мы.
func _on_save_collect_guild(data: Dictionary) -> void:
	data["guild"] = guild_system.save_data()


## Пульт Events / Saves: собственные ключи main в общем сейве — те же
## значения, что в get_save_data(), но без «version» (её ставит Saves)
## и без секций подсистем (их кладут сами подсистемы по своим подпискам).
## player_* — зеркала Progress, как в get_save_data().
func _on_save_collect_main(data: Dictionary) -> void:
	var cell := Vector2i.ZERO
	if player and ground:
		cell = ground.local_to_map(player.global_position)
	data["zone"] = current_zone
	data["spawn_cell"] = [cell.x, cell.y]
	data["gold"] = gold
	data["player_level"] = player_level
	data["player_xp"] = player_xp
	data["player_xp_next"] = player_xp_next
	data["player_hp"] = player_hp
	data["game_day"] = game_day
	data["upgrades"] = upgrade_bonuses.duplicate() # постоянные улучшения upgrade_* (v6 читает отсутствие как нули)
	data["catalog_upgrades"] = CatalogCraftUpgradesPack.save_data() # постоянные улучшения каталога (max_hp, яд, добыча)
	data["enchant"] = enchant_levels.duplicate(true)
	data["economy"] = {
		"buyback_used": buyback_used.duplicate(true),
		"shop_bought": shop_bought.duplicate(),
		"donations": donations_by_rank.duplicate(),
	}
	data["merchants"] = Merchants.save_data()
	data["completed_quest_ids"] = completed_quest_ids.duplicate()
	data["respawn_zone"] = respawn_zone
	data["respawn_cell"] = [respawn_cell.x, respawn_cell.y]


## Пульт Events / Saves: координатор прочитал файл и раздал словарь —
## применяем существующим apply_save_data (порядок и миграции — в нём;
## game_loaded он объявит сам в конце успешной загрузки).
func _on_load_apply(data: Dictionary) -> void:
	apply_save_data(data)
	# Ранговые/уровневые открытия заклинаний могли наступить до загрузки.
	if guild_system and int(guild_system.current_rank) >= RANK_INDEX_D:
		Events.spell_unlock_requested.emit("stone_ward")
	_check_hunter_pulse()
	# Рука после загрузки: экипировка восстановлена — объявить её системам.
	_emit_active_hand_changed()


func get_save_data() -> Dictionary:
	var cell := Vector2i.ZERO
	if player and ground:
		cell = ground.local_to_map(player.global_position)
	return {
		"version": SAVE_VERSION, # v6: + время TimeSystem и память зон ZoneState (v5/v4 грузятся)
		"zone": current_zone, "spawn_cell": [cell.x, cell.y],
		"inventory": Inventory.save_data(),
		"gold": gold,
		"player_level": player_level, "player_xp": player_xp, "player_xp_next": player_xp_next,
		"player_hp": player_hp,
		"game_day": game_day,
		"time": TimeSystem.save_data(),
		"zone_state": ZoneState.save_data(),
		"guild": guild_system.save_data(),
		"story": StoryQuests.save_data(),
		"achievements": Achievements.save_data(),
		"upgrades": upgrade_bonuses.duplicate(), # постоянные улучшения upgrade_* (v6 читает отсутствие как нули)
		"catalog_upgrades": CatalogCraftUpgradesPack.save_data(),
		"enchant": enchant_levels.duplicate(true),
		"economy": {
			"buyback_used": buyback_used.duplicate(true),
			"shop_bought": shop_bought.duplicate(),
			"donations": donations_by_rank.duplicate(),
		},
		"merchants": Merchants.save_data(),
		"skill_tree": SkillTree.save_data(),
		"completed_quest_ids": completed_quest_ids.duplicate(),
		"respawn_zone": respawn_zone, "respawn_cell": [respawn_cell.x, respawn_cell.y],
	}


func _restore_int_dict(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for k in Dictionary(raw).keys():
			out[String(k)] = int(Dictionary(raw)[k])
	return out


func _restore_nested_int_dict(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for k in Dictionary(raw).keys():
			out[String(k)] = _restore_int_dict(Dictionary(raw)[k])
	return out


func apply_save_data(data: Dictionary) -> void:
	# Загрузка снимает экран GAME OVER (если был показан).
	_game_over_shown = false
	# Загрузка поверх открытой игры: окна закрываем принудительно (force) —
	# сюжетный колбэк при этом осознанно отменяется (фикс аудита).
	if hud and hud.is_panel_open():
		hud.close_panels(true)
	_close_game_windows()
	# Постоянные улучшения upgrade_*; у старых сейвов секции нет — нули.
	upgrade_bonuses = {"damage": 0, "defense": 0, "lifesteal_pct": 0, "attack_speed_pct": 0}
	var saved_upgrades: Dictionary = data.get("upgrades", {})
	for key in upgrade_bonuses.keys():
		upgrade_bonuses[key] = int(saved_upgrades.get(key, 0))
	# Постоянные улучшения каталога (max_hp, poison_resist, poison_chance_add,
	# mining/wood/rare); у старых сейвов секции нет — нули.
	CatalogCraftUpgradesPack.load_data(Dictionary(data.get("catalog_upgrades", {})))
	# Временные эффекты станций в сейв не пишутся (как бафф CraftingSystem).
	_buffs.clear()
	Inventory.load_data(data.get("inventory", {}))
	gold = int(data.get("gold", 0))
	game_day = int(data.get("game_day", 1))
	player_level = int(data.get("player_level", 1))
	player_xp = int(data.get("player_xp", 0))
	# Порог следующего уровня пересчитываем по кривой BalanceSystem.
	var next_need := BalanceSystem.xp_to_next(player_level)
	player_xp_next = next_need if next_need > 0 else int(data.get("player_xp_next", 100))
	# Состояние героя переезжает в Progress: сейв хранит уровень и опыт
	# ВНУТРИ уровня, Progress ждёт суммарный опыт; HP он зажмёт в 1..max сам
	# (баффы выше уже сброшены — потолок базовый, как у старого зажима).
	Progress.load_data({
		"xp": BalanceSystem.total_xp_for_level(player_level) + player_xp,
		"hp": int(data.get("player_hp", BalanceSystem.hp_for_level(player_level))),
	})
	guild_system.load_data(data.get("guild", {}))
	StoryQuests.load_data(data.get("story", {}))
	# Системы этапа 2 (Skinning/Spells/Mining): main.load_game идёт мимо
	# Saves, поэтому секции раздаём здесь, как Inventory и Progress выше.
	Skinning.load_data(data.get("skinning", {}))
	Spells.load_data(data.get("spells", {}))
	Mining.load_data(data.get("mining", {}))
	if has_node("/root/TreeChopping"):
		TreeChopping.load_data(Dictionary(data.get("tree_chopping", {})))
	# Социальная система (часть 3): та же причина — мимо Saves.
	if _social != null:
		_social.load_data(data.get("social_village", {}))
	# Лесные девы (заход 2026-12-07): та же причина — мимо Saves.
	if forest_maidens != null:
		forest_maidens.load_data(Dictionary(data.get("forest_maidens", {})))
	# Древо навыков: секция + синхронизация уровня/ранга (SP-миграция старых сейвов).
	SkillTree.load_data(data.get("skill_tree", {}))
	SkillTree.sync_progression(player_level, int(guild_system.current_rank), data.has("skill_tree"))
	# Достижения грузятся без сигналов; notify_level_changed при загрузке НЕ
	# вызываем (фикс аудита — достижения начисляются только живыми событиями).
	Achievements.load_data(data.get("achievements", {}))
	enchant_levels = _restore_enchant(data.get("enchant", {}))
	# Время и память зон: у старых сейвов (v5 и старше) секций нет — время
	# стартует с сохранённого счётчика дней в 06:00, зоны — с чистого листа.
	if data.has("time"):
		TimeSystem.load_data(data.get("time", {}))
	else:
		TimeSystem.load_data({"day": game_day})
	game_day = TimeSystem.get_day()
	ZoneState.load_data(data.get("zone_state", {}))
	Merchants.load_data(data.get("merchants", {}))
	var eco: Dictionary = data.get("economy", {})
	buyback_used = _restore_nested_int_dict(eco.get("buyback_used", {}))
	shop_bought = _restore_int_dict(eco.get("shop_bought", {}))
	donations_by_rank = _restore_int_dict(eco.get("donations", {}))
	# Бафф эликсира в сейв не пишется: при загрузке снимается (правило Crafting).
	Crafting.reset_buff()
	completed_quest_ids.clear()
	for cid in data.get("completed_quest_ids", []):
		completed_quest_ids.append(String(cid))
	quest_history.clear()
	for entry in guild_system.completed_history:
		quest_history.append({
			"id": "", "title": String(entry.get("title", "")), "day": int(entry.get("day", 1)),
			"reward_text": _reward_text_from_dict(entry.get("reward", {})),
		})
	# Сюжетная история восстанавливается из сданных заданий цепочки.
	for qid in StoryQuests.get_completed_ids():
		var q := StoryQuests.get_quest(qid)
		quest_history.append({
			"id": qid, "title": String(q.get("title", qid)), "day": game_day,
			"reward_text": _story_reward_text(q.get("reward", {})),
		})
	_sync_guild_mirror()
	StoryQuests.set_guild_rank(guild_rank_name)
	_emit_story_sync()
	# Зеркала героя (в т.ч. HP) подтянет из Progress; зажим HP уже сделан
	# внутри Progress.load_data.
	_recalc_stats(false)
	# Миграция зон старых сейвов: «darklands» этапа 2 — теперь Пепельные пустоши.
	var zone_id := String(data.get("zone", "village"))
	if zone_id == "darklands":
		zone_id = "ash_wastes"
	if not ZONE_SIZES.has(zone_id):
		zone_id = "village"
	var raw_sc: Variant = data.get("spawn_cell", [26, 50])
	var sc: Array = [26, 50]
	if raw_sc is Array and (raw_sc as Array).size() >= 2:
		sc = raw_sc
	var zsize: Vector2i = ZONE_SIZES[zone_id]
	load_zone(zone_id, Vector2i(
		clampi(int(sc[0]), 0, zsize.x - 1), clampi(int(sc[1]), 0, zsize.y - 1)))
	if hud:
		hud.refresh()
	# Успешная загрузка объявляется на пульт. Все пути загрузки (титул,
	# запрос load_requested) сходятся сюда, в apply_save_data.
	Events.game_loaded.emit()


## Проверка сейва для титульного экрана и загрузки (фикс аудита): файл есть,
## JSON парсится в словарь, версия в поддерживаемом диапазоне [4..SAVE_VERSION].
## Битый сейв даёт ok=false — кнопка «Продолжить» при этом неактивна.
func inspect_save() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {"ok": false, "reason": "missing"}
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return {"ok": false, "reason": "unreadable"}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return {"ok": false, "reason": "corrupt"}
	var ver := int(Dictionary(parsed).get("version", 0))
	if ver < 4 or ver > SAVE_VERSION:
		return {"ok": false, "reason": "version"}
	return {"ok": true, "reason": "", "data": parsed}


func save_game() -> bool:
	# Страж аудита: сейв в состоянии смерти запрещён — иначе загрузка
	# воскрешала бы героя поверх отложенного респавна и штрафа.
	if player_hp <= 0:
		return false
	return _save_via_bus()


## Запись сейва делает только координатор Saves: шлём запрос на пульт и
## синхронно ждём его ответ game_saved (Saves соберёт куски всех систем
## через save_collect и запишет файл сам, через tmp+rename). Прямой записи
## файла здесь больше нет; bool нужен GamePause для статуса меню и тестам.
func _save_via_bus() -> bool:
	var outcome := [false]
	var capture := func(ok: bool) -> void: outcome[0] = ok
	Events.game_saved.connect(capture, CONNECT_ONE_SHOT)
	Events.save_requested.emit()
	# Ответа не было (Saves заблокирован смертью): одноразовую подписку
	# снимаем руками, чтобы не висела до чужого сохранения.
	if Events.game_saved.is_connected(capture):
		Events.game_saved.disconnect(capture)
	return bool(outcome[0])


func load_game() -> bool:
	var info := inspect_save()
	if not bool(info["ok"]):
		return false
	_session_started = true
	Events.load_apply.emit(info["data"])
	return true


# ---------------------------------------------------------------- audio & messages
func _build_audio() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.process_mode = Node.PROCESS_MODE_ALWAYS # музыка не глохнет на паузе окон
	_music_player.bus = "Music" # громкость — настройка music_volume (Settings)
	var stream: AudioStream = MUSIC_TOWN
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_music_player.stream = stream
	_music_player.volume_db = -8.0
	add_child(_music_player)
	_music_player.play()
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		p.bus = "SFX" # громкость — настройка sfx_volume (Settings)
		add_child(p)
		_sfx_pool.append(p)


## Музыка по зоне: поверхность с монстрами и шахта-1 — Butterfly Affection,
## глубины шахты — тема глубин, остальные зоны — городской трек.
## Тот же трек при смене зоны не перезапускается.
func _update_music_for_zone(zone_id: String) -> void:
	if _music_player == null:
		return
	var want: AudioStream = MUSIC_TOWN
	if MINE_MUSIC_ZONES.has(zone_id):
		want = MUSIC_MINE
	elif DANGER_MUSIC_ZONES.has(zone_id):
		want = MUSIC_DANGER
	if _music_player.stream != want:
		_music_player.stream = want
		_music_player.play()
	elif not _music_player.playing:
		_music_player.play()


func play_sfx(stream: AudioStream, pitch := 1.0) -> void:
	if _sfx_pool.is_empty():
		return
	var p := _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	p.stream = stream
	p.pitch_scale = pitch
	p.play()


func play_gather_sound(kind: String) -> void:
	match kind:
		"wood":
			play_sfx(SFX_CHOP, 1.0)
		"stone":
			play_sfx(SFX_CHOP, 0.55)
		"ore", "crystal", "gold_ore":
			play_sfx(SFX_METAL, 1.0)
		"herb", "berry":
			play_sfx(SFX_CHOP, 1.5)


func play_attack_sound() -> void:
	play_sfx(SFX_SLICE, 1.0)


func show_message(text: String) -> void:
	if hud:
		hud.show_message(text)
