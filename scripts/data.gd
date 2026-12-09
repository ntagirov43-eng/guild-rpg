class_name GuildData
extends RefCounted
## UI-метаданные проекта: порядок ресурсов, иконки предметов и названия слотов.
## Сама база предметов (названия, статы, цены, описания) живёт в InventorySystem
## (autoload Inventory, файл claude/inventory_system_claude.gd) — здесь только то,
## чего в ней нет: иконки и порядок отображения.

# Порядок ресурсов совпадает с базой InventorySystem (ID ресурсов Claude).
const RESOURCE_ORDER: Array[String] = [
	"wood", "stone", "ore", "herb", "berry", "crystal", "gold_ore", "leather"
]

# Иконки: ресурсы — набор 7Soul1 (CC0), оружие/броня — 7Soul1 (CC0),
# щиты — Cethiel (CC0). См. CREDITS.md.
const ICONS := {
	"wood": "res://assets/sprites_new/icons/wood.png",
	"stone": "res://assets/sprites_new/icons/stone.png",
	"ore": "res://assets/sprites_new/icons/ore.png",
	"herb": "res://assets/icons/herbs.png",
	"berry": "res://assets/icons/berries.png",
	"crystal": "res://assets/sprites_new/icons/crystal.png",
	"gold_ore": "res://assets/sprites_new/icons/gold_ore.png",
	"leather": "res://assets/sprites_new/icons/leather.png",
	"wooden_sword": "res://assets/icons/wooden_sword.png",
	"iron_sword": "res://assets/sprites_new/icons/iron_sword.png",
	"hunter_bow": "res://assets/icons/hunter_bow.png",
	"steel_axe": "res://assets/icons/steel_axe.png",
	"leather_cap": "res://assets/icons/leather_cap.png",
	"iron_helmet": "res://assets/icons/iron_helmet.png",
	"steel_helmet": "res://assets/icons/steel_helmet.png",
	"leather_vest": "res://assets/icons/leather_vest.png",
	"chainmail": "res://assets/icons/chainmail.png",
	"steel_plate": "res://assets/sprites_new/icons/steel_plate.png",
	"wooden_shield": "res://assets/icons/wooden_shield.png",
	"iron_shield": "res://assets/sprites_new/icons/iron_shield.png",
	"tower_shield": "res://assets/icons/tower_shield.png",
	# Финальный проход: расходники крафта и снаряжение тиров B/A/S (7Soul1 CC0,
	# обсидиановый щит — Cethiel CC0). См. CREDITS.md.
	"health_potion": "res://assets/sprites_new/icons/health_potion.png",
	"greater_potion": "res://assets/icons/greater_potion.png",
	"battle_elixir": "res://assets/icons/battle_elixir.png",
	"mithril_sword": "res://assets/icons/mithril_sword.png",
	"obsidian_blade": "res://assets/sprites_new/icons/obsidian_blade.png",
	"mithril_helmet": "res://assets/icons/mithril_helmet.png",
	"mithril_chainmail": "res://assets/icons/mithril_chainmail.png",
	"obsidian_plate": "res://assets/icons/obsidian_plate.png",
	"obsidian_shield": "res://assets/icons/obsidian_shield.png",
	# Инструменты добычи (интеграционный проход): спрайты оружия Ninja Adventure
	# (CC0) — топор, молот как кирка, катана как серп (ближайшие по силуэту).
	# Трофеи монстров и крафт станций (7Soul1, CC0 — тот же пак 496 иконок).
	"hound_meat": "res://assets/icons/hound_meat.png",
	"hound_fang": "res://assets/icons/hound_fang.png",
	"crawler_gland": "res://assets/icons/crawler_gland.png",
	"stalker_claw": "res://assets/icons/stalker_claw.png",
	"golem_core": "res://assets/icons/golem_core.png",
	"miner_lamp": "res://assets/icons/miner_lamp.png",
	"reaper_essence": "res://assets/sprites_new/icons/reaper_essence.png",
	"torch_resin": "res://assets/sprites_new/icons/torch_resin.png",
	"lantern_miner": "res://assets/sprites_new/icons/lantern_miner.png",
	"upgrade_handle": "res://assets/icons/upgrade_handle.png",
	"potion_hp_greater": "res://assets/icons/potion_hp_greater.png",
	"stew_hunter": "res://assets/sprites_new/icons/stew_hunter.png",
	"jelly_crawler": "res://assets/icons/jelly_crawler.png",
	"elixir_deepsight": "res://assets/icons/elixir_deepsight.png",
	"elixir_abyss": "res://assets/sprites_new/icons/elixir_abyss.png",
	"lockpick_stalker": "res://assets/icons/lockpick_stalker.png",
	"upgrade_blade_fang": "res://assets/icons/upgrade_blade_fang.png",
	"upgrade_armor_golem": "res://assets/icons/upgrade_armor_golem.png",
	"upgrade_blade_abyss": "res://assets/icons/upgrade_blade_abyss.png",
	"tool_axe": "res://assets/sprites_new/icons/tool_axe.png",
	"pickaxe_wood": "res://assets/sprites_new/icons/pickaxe_wood.png",
	"pickaxe_iron": "res://assets/sprites_new/icons/pickaxe_iron.png",
	"pickaxe_steel": "res://assets/sprites_new/icons/pickaxe_steel.png",
	"sickle": "res://assets/sprites_new/icons/sickle.png",
	# Комплект Gemini (лист 7): нож для освежевания и иконки заклинаний.
	"skinning_knife": "res://assets/sprites_new/icons/skinning_knife.png",
	"spark_bolt": "res://assets/sprites_new/icons/spell_spark_bolt.png",
	"seal_light": "res://assets/sprites_new/icons/spell_seal_light.png",
	"stone_ward": "res://assets/sprites_new/icons/spell_stone_ward.png",
	"hunter_pulse": "res://assets/sprites_new/icons/spell_hunter_pulse.png",
	"flame_arc": "res://assets/sprites_new/icons/spell_flame_arc.png",
	"aegis_of_seal": "res://assets/sprites_new/icons/spell_aegis_of_seal.png",
	# Каталог 410 предметов: иконки 2026-12-07 (8 листов, assets/icons_new/).
	# Карта соответствий — assets/icons_new/MAPPING.txt; проверка: 0 выдуманных id, 0 пробелов.
	# --- Кирки (41) ---
	"pick_flint": "res://assets/icons_new/ico_pick_01.png",
	"pick_bone": "res://assets/icons_new/ico_pick_02.png",
	"pick_oak_wedge": "res://assets/icons_new/ico_pick_03.png",
	"pick_slate": "res://assets/icons_new/ico_pick_01.png",
	"pick_rusty": "res://assets/icons_new/ico_pick_04.png",
	"pick_novice_miner": "res://assets/icons_new/ico_pick_04.png",
	"pick_copper": "res://assets/icons_new/ico_pick_05.png",
	"pick_tin_bronze": "res://assets/icons_new/ico_pick_06.png",
	"pick_bronze_heavy": "res://assets/icons_new/ico_pick_06.png",
	"pick_ash_iron": "res://assets/icons_new/ico_pick_07.png",
	"pick_quarry_hammer": "res://assets/icons_new/ico_pick_07.png",
	"pick_venom_tip": "res://assets/icons_new/ico_pick_14.png",
	"pick_tempered_iron": "res://assets/icons_new/ico_pick_09.png",
	"pick_silver_vein": "res://assets/icons_new/ico_pick_08.png",
	"pick_geologist": "res://assets/icons_new/ico_pick_08.png",
	"pick_bog_iron": "res://assets/icons_new/ico_pick_04.png",
	"pick_crawler_claw": "res://assets/icons_new/ico_pick_02.png",
	"pick_reinforced_steel": "res://assets/icons_new/ico_pick_09.png",
	"pick_cobalt": "res://assets/icons_new/ico_pick_10.png",
	"pick_crystal_edge": "res://assets/icons_new/ico_pick_11.png",
	"pick_shaft_breaker": "res://assets/icons_new/ico_pick_07.png",
	"pick_dread_miner": "res://assets/icons_new/ico_pick_09.png",
	"pick_acid_etched": "res://assets/icons_new/ico_pick_14.png",
	"pick_deep_lantern": "res://assets/icons_new/ico_pick_12.png",
	"pick_mithril": "res://assets/icons_new/ico_pick_13.png",
	"pick_golem_core": "res://assets/icons_new/ico_pick_11.png",
	"pick_basalt_splitter": "res://assets/icons_new/ico_pick_07.png",
	"pick_runic_shaft": "res://assets/icons_new/ico_pick_10.png",
	"pick_emerald_tooth": "res://assets/icons_new/ico_pick_14.png",
	"pick_gold_seeker": "res://assets/icons_new/ico_pick_13.png",
	"pick_obsidian": "res://assets/icons_new/ico_pick_15.png",
	"pick_volcanic_glass": "res://assets/icons_new/ico_pick_15.png",
	"pick_abyss_spike": "res://assets/icons_new/ico_pick_15.png",
	"pick_golden_bottom": "res://assets/icons_new/ico_pick_16.png",
	"pick_plague_crystal": "res://assets/icons_new/ico_pick_14.png",
	"pick_rift_crusher": "res://assets/icons_new/ico_pick_15.png",
	"pick_seal_anchor": "res://assets/icons_new/ico_pick_16.png",
	"pick_star_ore": "res://assets/icons_new/ico_pick_11.png",
	"pick_reaper_beak": "res://assets/icons_new/ico_pick_15.png",
	"pick_sovereign_pick": "res://assets/icons_new/ico_pick_16.png",
	"pick_deep_lantern_pro": "res://assets/icons_new/ico_pick_12.png",
	# --- Топоры (61) ---
	"axe_stone_hatchet": "res://assets/icons_new/ico_axe_01.png",
	"axe_flint_cleaver": "res://assets/icons_new/ico_axe_01.png",
	"axe_camp_hatchet": "res://assets/icons_new/ico_axe_03.png",
	"axe_woodcutter_old": "res://assets/icons_new/ico_axe_03.png",
	"axe_pine_splitter": "res://assets/icons_new/ico_axe_03.png",
	"axe_bone_chopper": "res://assets/icons_new/ico_axe_02.png",
	"axe_twig_billhook": "res://assets/icons_new/ico_axe_04.png",
	"axe_thorn_hatchet": "res://assets/icons_new/ico_axe_04.png",
	"axe_village_carpenter": "res://assets/icons_new/ico_axe_03.png",
	"axe_copper_hatchet": "res://assets/icons_new/ico_axe_05.png",
	"axe_copper_broad": "res://assets/icons_new/ico_axe_05.png",
	"axe_bronze_feller": "res://assets/icons_new/ico_axe_06.png",
	"axe_bronze_bearded": "res://assets/icons_new/ico_axe_06.png",
	"axe_ranger_tomahawk": "res://assets/icons_new/ico_axe_03.png",
	"axe_resin_scraper": "res://assets/icons_new/ico_axe_04.png",
	"axe_iron_hand": "res://assets/icons_new/ico_axe_07.png",
	"axe_iron_forest": "res://assets/icons_new/ico_axe_07.png",
	"axe_sap_collector": "res://assets/icons_new/ico_axe_04.png",
	"axe_iron_double": "res://assets/icons_new/ico_axe_08.png",
	"axe_hunter_feller": "res://assets/icons_new/ico_axe_07.png",
	"axe_bog_hatchet": "res://assets/icons_new/ico_axe_07.png",
	"axe_silver_bark": "res://assets/icons_new/ico_axe_09.png",
	"axe_ash_cleaver": "res://assets/icons_new/ico_axe_07.png",
	"axe_tempered_feller": "res://assets/icons_new/ico_axe_07.png",
	"axe_tom_master": "res://assets/icons_new/ico_axe_07.png",
	"axe_fang_notched": "res://assets/icons_new/ico_axe_02.png",
	"axe_steel_woodsman": "res://assets/icons_new/ico_axe_10.png",
	"axe_cobalt_hatchet": "res://assets/icons_new/ico_axe_11.png",
	"axe_cobalt_feller": "res://assets/icons_new/ico_axe_11.png",
	"axe_gloam_blade": "res://assets/icons_new/ico_axe_12.png",
	"axe_crystal_hatchet": "res://assets/icons_new/ico_axe_13.png",
	"axe_stalker_crescent": "res://assets/icons_new/ico_axe_12.png",
	"axe_crawler_acid": "res://assets/icons_new/ico_axe_15.png",
	"axe_nordic_broad": "res://assets/icons_new/ico_axe_08.png",
	"axe_deepwood_maul": "res://assets/icons_new/ico_axe_08.png",
	"axe_moonbark_axe": "res://assets/icons_new/ico_axe_09.png",
	"axe_mithril_hatchet": "res://assets/icons_new/ico_axe_14.png",
	"axe_mithril_feller": "res://assets/icons_new/ico_axe_14.png",
	"axe_dryad_blessed": "res://assets/icons_new/ico_axe_15.png",
	"axe_golem_edge": "res://assets/icons_new/ico_axe_01.png",
	"axe_runic_lumber": "res://assets/icons_new/ico_axe_10.png",
	"axe_venom_sap": "res://assets/icons_new/ico_axe_15.png",
	"axe_golden_woodcutter": "res://assets/icons_new/ico_axe_06.png",
	"axe_storm_splitter": "res://assets/icons_new/ico_axe_08.png",
	"axe_obsidian_hatchet": "res://assets/icons_new/ico_axe_16.png",
	"axe_obsidian_feller": "res://assets/icons_new/ico_axe_16.png",
	"axe_basalt_cleaver": "res://assets/icons_new/ico_axe_10.png",
	"axe_ember_blade": "res://assets/icons_new/ico_axe_16.png",
	"axe_abyss_lumber": "res://assets/icons_new/ico_axe_16.png",
	"axe_twilight_crescent": "res://assets/icons_new/ico_axe_12.png",
	"axe_plague_bark": "res://assets/icons_new/ico_axe_15.png",
	"axe_seal_keeper": "res://assets/icons_new/ico_axe_15.png",
	"axe_rift_feller": "res://assets/icons_new/ico_axe_16.png",
	"axe_worldtree_edge": "res://assets/icons_new/ico_axe_15.png",
	"axe_eternal_grove": "res://assets/icons_new/ico_axe_15.png",
	"axe_reaper_hatchet": "res://assets/icons_new/ico_axe_12.png",
	"axe_starlight_broad": "res://assets/icons_new/ico_axe_09.png",
	"axe_ancient_oakbane": "res://assets/icons_new/ico_axe_15.png",
	"axe_abyssal_double": "res://assets/icons_new/ico_axe_16.png",
	"axe_sovereign_axe": "res://assets/icons_new/ico_axe_16.png",
	"axe_deep_root_cleaver": "res://assets/icons_new/ico_axe_15.png",
	# --- Оружие (30) ---
	"wpn_oak_club": "res://assets/icons_new/ico_wpn_01.png",
	"wpn_flint_dagger": "res://assets/icons_new/ico_wpn_02.png",
	"wpn_rusty_sabre": "res://assets/icons_new/ico_wpn_03.png",
	"wpn_thorn_knife": "res://assets/icons_new/ico_wpn_02.png",
	"wpn_copper_spear": "res://assets/icons_new/ico_wpn_05.png",
	"wpn_bronze_gladius": "res://assets/icons_new/ico_wpn_06.png",
	"wpn_hunter_machete": "res://assets/icons_new/ico_wpn_03.png",
	"wpn_viper_dagger": "res://assets/icons_new/ico_wpn_04.png",
	"wpn_iron_mace": "res://assets/icons_new/ico_wpn_07.png",
	"wpn_steel_rapier": "res://assets/icons_new/ico_wpn_08.png",
	"wpn_silver_shortblade": "res://assets/icons_new/ico_wpn_08.png",
	"wpn_bog_spear": "res://assets/icons_new/ico_wpn_05.png",
	"wpn_guard_halberd": "res://assets/icons_new/ico_wpn_09.png",
	"wpn_fang_katana": "res://assets/icons_new/ico_wpn_10.png",
	"wpn_cobalt_broadsword": "res://assets/icons_new/ico_wpn_12.png",
	"wpn_ash_warhammer": "res://assets/icons_new/ico_wpn_11.png",
	"wpn_crawler_stinger": "res://assets/icons_new/ico_wpn_02.png",
	"wpn_crystal_estoc": "res://assets/icons_new/ico_wpn_12.png",
	"wpn_stalker_claws": "res://assets/icons_new/ico_wpn_13.png",
	"wpn_mithril_claymore": "res://assets/icons_new/ico_wpn_14.png",
	"wpn_venom_scimitar": "res://assets/icons_new/ico_wpn_04.png",
	"wpn_golem_crusher": "res://assets/icons_new/ico_wpn_11.png",
	"wpn_runic_lance": "res://assets/icons_new/ico_wpn_05.png",
	"wpn_obsidian_greatsword": "res://assets/icons_new/ico_wpn_16.png",
	"wpn_basalt_flail": "res://assets/icons_new/ico_wpn_07.png",
	"wpn_plague_scythe": "res://assets/icons_new/ico_wpn_15.png",
	"wpn_gold_seal_blade": "res://assets/icons_new/ico_wpn_06.png",
	"wpn_abyss_halberd": "res://assets/icons_new/ico_wpn_09.png",
	"wpn_hydra_fang_sword": "res://assets/icons_new/ico_wpn_14.png",
	"wpn_seal_sovereign": "res://assets/icons_new/ico_wpn_16.png",
	# --- Броня (30) ---
	"arm_linen_hood": "res://assets/icons_new/ico_arm_01.png",
	"arm_boar_helm": "res://assets/icons_new/ico_arm_02.png",
	"arm_herb_mask": "res://assets/icons_new/ico_arm_03.png",
	"arm_bronze_sallet": "res://assets/icons_new/ico_arm_02.png",
	"arm_swamp_visor": "res://assets/icons_new/ico_arm_02.png",
	"arm_cobalt_helm": "res://assets/icons_new/ico_arm_02.png",
	"arm_crystal_crown": "res://assets/icons_new/ico_arm_04.png",
	"arm_plague_doctor_mask": "res://assets/icons_new/ico_arm_03.png",
	"arm_obsidian_helm": "res://assets/icons_new/ico_arm_05.png",
	"arm_seal_diadem": "res://assets/icons_new/ico_arm_04.png",
	"arm_padded_gambeson": "res://assets/icons_new/ico_arm_06.png",
	"arm_scout_cloak": "res://assets/icons_new/ico_arm_07.png",
	"arm_copper_brigandine": "res://assets/icons_new/ico_arm_08.png",
	"arm_crawler_carapace": "res://assets/icons_new/ico_arm_09.png",
	"arm_stalker_jerkin": "res://assets/icons_new/ico_arm_06.png",
	"arm_cobalt_cuirass": "res://assets/icons_new/ico_arm_10.png",
	"arm_golem_plate": "res://assets/icons_new/ico_arm_11.png",
	"arm_alchemist_coat": "res://assets/icons_new/ico_arm_07.png",
	"arm_abyss_mantle": "res://assets/icons_new/ico_arm_12.png",
	"arm_seal_aegis_armor": "res://assets/icons_new/ico_arm_10.png",
	"arm_bark_buckler": "res://assets/icons_new/ico_arm_13.png",
	"arm_reinforced_round": "res://assets/icons_new/ico_arm_13.png",
	"arm_bronze_kite": "res://assets/icons_new/ico_arm_14.png",
	"arm_crawler_shell_shield": "res://assets/icons_new/ico_arm_13.png",
	"arm_steel_heater": "res://assets/icons_new/ico_arm_14.png",
	"arm_cobalt_aegis": "res://assets/icons_new/ico_arm_14.png",
	"arm_crystal_bulwark": "res://assets/icons_new/ico_arm_15.png",
	"arm_mithril_pavise": "res://assets/icons_new/ico_arm_15.png",
	"arm_venomguard_shield": "res://assets/icons_new/ico_arm_14.png",
	"arm_seal_bastion": "res://assets/icons_new/ico_arm_16.png",
	# --- Руды поверхности (100) ---
	"ore_bog_iron": "res://assets/icons_new/ico_ore_s_01.png",
	"ore_limonite": "res://assets/icons_new/ico_ore_s_01.png",
	"ore_hematite_red": "res://assets/icons_new/ico_ore_s_02.png",
	"ore_magnetite_raw": "res://assets/icons_new/ico_ore_s_02.png",
	"ore_siderite_brown": "res://assets/icons_new/ico_ore_s_01.png",
	"ore_ochre_iron": "res://assets/icons_new/ico_ore_s_01.png",
	"ore_slag_iron": "res://assets/icons_new/ico_ore_s_02.png",
	"ore_river_iron": "res://assets/icons_new/ico_ore_s_01.png",
	"ore_ash_iron": "res://assets/icons_new/ico_ore_s_02.png",
	"ore_dense_iron": "res://assets/icons_new/ico_ore_s_02.png",
	"ore_native_copper": "res://assets/icons_new/ico_ore_s_03.png",
	"ore_chalcopyrite": "res://assets/icons_new/ico_ore_s_03.png",
	"ore_cuprite_red": "res://assets/icons_new/ico_ore_s_03.png",
	"ore_malachite_ore": "res://assets/icons_new/ico_ore_s_04.png",
	"ore_azurite_ore": "res://assets/icons_new/ico_ore_s_05.png",
	"ore_bornite_peacock": "res://assets/icons_new/ico_ore_s_03.png",
	"ore_chalcocite": "res://assets/icons_new/ico_ore_s_05.png",
	"ore_covellite": "res://assets/icons_new/ico_ore_s_05.png",
	"ore_verdigris_copper": "res://assets/icons_new/ico_ore_s_04.png",
	"ore_steppe_copper": "res://assets/icons_new/ico_ore_s_03.png",
	"ore_cassiterite": "res://assets/icons_new/ico_ore_s_06.png",
	"ore_stream_tin": "res://assets/icons_new/ico_ore_s_06.png",
	"ore_stannite": "res://assets/icons_new/ico_ore_s_06.png",
	"ore_wood_tin": "res://assets/icons_new/ico_ore_s_06.png",
	"ore_dark_tin": "res://assets/icons_new/ico_ore_s_06.png",
	"ore_bronze_blend": "res://assets/icons_new/ico_ore_s_06.png",
	"ore_pewter_raw": "res://assets/icons_new/ico_ore_s_06.png",
	"ore_bell_ore": "res://assets/icons_new/ico_ore_s_06.png",
	"ore_grey_tin": "res://assets/icons_new/ico_ore_s_06.png",
	"ore_pure_tin": "res://assets/icons_new/ico_ore_s_06.png",
	"ore_galena": "res://assets/icons_new/ico_ore_s_07.png",
	"ore_cerussite": "res://assets/icons_new/ico_ore_s_07.png",
	"ore_anglesite": "res://assets/icons_new/ico_ore_s_07.png",
	"ore_sphalerite": "res://assets/icons_new/ico_ore_s_08.png",
	"ore_smithsonite": "res://assets/icons_new/ico_ore_s_08.png",
	"ore_calamine": "res://assets/icons_new/ico_ore_s_08.png",
	"ore_zincite_red": "res://assets/icons_new/ico_ore_s_08.png",
	"ore_heavy_lead": "res://assets/icons_new/ico_ore_s_07.png",
	"ore_brass_vein": "res://assets/icons_new/ico_ore_s_11.png",
	"ore_silver_galena": "res://assets/icons_new/ico_ore_s_13.png",
	"ore_peat_coal": "res://assets/icons_new/ico_ore_s_09.png",
	"ore_brown_coal": "res://assets/icons_new/ico_ore_s_09.png",
	"ore_stone_coal": "res://assets/icons_new/ico_ore_s_09.png",
	"ore_anthracite": "res://assets/icons_new/ico_ore_s_09.png",
	"ore_ash_coke": "res://assets/icons_new/ico_ore_s_09.png",
	"ore_pyrite_fool": "res://assets/icons_new/ico_ore_s_11.png",
	"ore_marcasite": "res://assets/icons_new/ico_ore_s_11.png",
	"ore_native_sulfur": "res://assets/icons_new/ico_ore_s_10.png",
	"ore_brimstone_raw": "res://assets/icons_new/ico_ore_s_10.png",
	"ore_alum_shale": "res://assets/icons_new/ico_ore_s_10.png",
	"ore_pentlandite": "res://assets/icons_new/ico_ore_s_11.png",
	"ore_garnierite": "res://assets/icons_new/ico_ore_s_04.png",
	"ore_nickeline": "res://assets/icons_new/ico_ore_s_08.png",
	"ore_millerite": "res://assets/icons_new/ico_ore_s_10.png",
	"ore_cobaltite": "res://assets/icons_new/ico_ore_s_12.png",
	"ore_skutterudite": "res://assets/icons_new/ico_ore_s_12.png",
	"ore_erythrite_bloom": "res://assets/icons_new/ico_ore_s_14.png",
	"ore_smaltite": "res://assets/icons_new/ico_ore_s_12.png",
	"ore_blue_cobalt": "res://assets/icons_new/ico_ore_s_12.png",
	"ore_white_nickel": "res://assets/icons_new/ico_ore_s_13.png",
	"ore_native_silver": "res://assets/icons_new/ico_ore_s_13.png",
	"ore_argentite": "res://assets/icons_new/ico_ore_s_13.png",
	"ore_chlorargyrite": "res://assets/icons_new/ico_ore_s_13.png",
	"ore_pyrargyrite": "res://assets/icons_new/ico_ore_s_14.png",
	"ore_proustite": "res://assets/icons_new/ico_ore_s_14.png",
	"ore_stephanite": "res://assets/icons_new/ico_ore_s_13.png",
	"ore_polybasite": "res://assets/icons_new/ico_ore_s_13.png",
	"ore_electrum_pale": "res://assets/icons_new/ico_ore_s_16.png",
	"ore_moon_silver": "res://assets/icons_new/ico_ore_s_13.png",
	"ore_frost_silver": "res://assets/icons_new/ico_ore_s_13.png",
	"ore_pyrolusite": "res://assets/icons_new/ico_ore_s_09.png",
	"ore_rhodochrosite": "res://assets/icons_new/ico_ore_s_14.png",
	"ore_manganite": "res://assets/icons_new/ico_ore_s_09.png",
	"ore_chromite": "res://assets/icons_new/ico_ore_s_09.png",
	"ore_crocoite": "res://assets/icons_new/ico_ore_s_08.png",
	"ore_vanadinite": "res://assets/icons_new/ico_ore_s_08.png",
	"ore_patronite": "res://assets/icons_new/ico_ore_s_09.png",
	"ore_steel_manganese": "res://assets/icons_new/ico_ore_s_09.png",
	"ore_mirror_chrome": "res://assets/icons_new/ico_ore_s_13.png",
	"ore_spring_vanadium": "res://assets/icons_new/ico_ore_s_14.png",
	"ore_bauxite_red": "res://assets/icons_new/ico_ore_s_08.png",
	"ore_alunite": "res://assets/icons_new/ico_ore_s_13.png",
	"ore_ilmenite": "res://assets/icons_new/ico_ore_s_07.png",
	"ore_rutile_ore": "res://assets/icons_new/ico_ore_s_13.png",
	"ore_anatase": "res://assets/icons_new/ico_ore_s_13.png",
	"ore_sphene_ore": "res://assets/icons_new/ico_ore_s_10.png",
	"ore_wolframite": "res://assets/icons_new/ico_ore_s_07.png",
	"ore_scheelite": "res://assets/icons_new/ico_ore_s_10.png",
	"ore_ferberite": "res://assets/icons_new/ico_ore_s_07.png",
	"ore_light_titan": "res://assets/icons_new/ico_ore_s_13.png",
	"ore_quartz_gold": "res://assets/icons_new/ico_ore_s_16.png",
	"ore_placer_gold": "res://assets/icons_new/ico_ore_s_16.png",
	"ore_pyrite_gold": "res://assets/icons_new/ico_ore_s_11.png",
	"ore_calaverite": "res://assets/icons_new/ico_ore_s_11.png",
	"ore_sylvanite": "res://assets/icons_new/ico_ore_s_15.png",
	"ore_antimony_stibnite": "res://assets/icons_new/ico_ore_s_07.png",
	"ore_bismuth_raw": "res://assets/icons_new/ico_ore_s_15.png",
	"ore_molybdenite": "res://assets/icons_new/ico_ore_s_07.png",
	"ore_cinnabar_mild": "res://assets/icons_new/ico_ore_s_08.png",
	"ore_electrum_rich": "res://assets/icons_new/ico_ore_s_16.png",
	# --- Руды глубокие (100) ---
	"ore_deep_shaft_iron": "res://assets/icons_new/ico_ore_d_01.png",
	"ore_deep_black_iron": "res://assets/icons_new/ico_ore_d_01.png",
	"ore_deep_magnet_core": "res://assets/icons_new/ico_ore_d_02.png",
	"ore_deep_blood_iron": "res://assets/icons_new/ico_ore_d_02.png",
	"ore_deep_cold_steel": "res://assets/icons_new/ico_ore_d_01.png",
	"ore_deep_meteor_iron": "res://assets/icons_new/ico_ore_d_01.png",
	"ore_deep_echo_iron": "res://assets/icons_new/ico_ore_d_01.png",
	"ore_deep_anvil_ore": "res://assets/icons_new/ico_ore_d_01.png",
	"ore_deep_dread_iron": "res://assets/icons_new/ico_ore_d_02.png",
	"ore_deep_monolith_iron": "res://assets/icons_new/ico_ore_d_01.png",
	"ore_deep_basalt_ore": "res://assets/icons_new/ico_ore_d_03.png",
	"ore_deep_magma_vein": "res://assets/icons_new/ico_ore_d_03.png",
	"ore_deep_cinder_metal": "res://assets/icons_new/ico_ore_d_03.png",
	"ore_deep_ember_ore": "res://assets/icons_new/ico_ore_d_04.png",
	"ore_deep_lava_slag": "res://assets/icons_new/ico_ore_d_04.png",
	"ore_deep_pyro_iron": "res://assets/icons_new/ico_ore_d_04.png",
	"ore_deep_furnace_stone": "res://assets/icons_new/ico_ore_d_03.png",
	"ore_deep_ash_basalt": "res://assets/icons_new/ico_ore_d_03.png",
	"ore_deep_ignis_ore": "res://assets/icons_new/ico_ore_d_04.png",
	"ore_deep_core_basalt": "res://assets/icons_new/ico_ore_d_03.png",
	"ore_deep_arsenic": "res://assets/icons_new/ico_ore_d_05.png",
	"ore_deep_orpiment": "res://assets/icons_new/ico_ore_d_06.png",
	"ore_deep_realgar": "res://assets/icons_new/ico_ore_d_06.png",
	"ore_deep_cinnabar_deep": "res://assets/icons_new/ico_ore_d_06.png",
	"ore_deep_venom_copper": "res://assets/icons_new/ico_ore_d_05.png",
	"ore_deep_acid_pyrite": "res://assets/icons_new/ico_ore_d_05.png",
	"ore_deep_plague_ore": "res://assets/icons_new/ico_ore_d_05.png",
	"ore_deep_viper_stone": "res://assets/icons_new/ico_ore_d_05.png",
	"ore_deep_blight_vein": "res://assets/icons_new/ico_ore_d_05.png",
	"ore_deep_hydra_ore": "res://assets/icons_new/ico_ore_d_05.png",
	"ore_deep_mithril_raw": "res://assets/icons_new/ico_ore_d_07.png",
	"ore_deep_mithril_dust": "res://assets/icons_new/ico_ore_d_07.png",
	"ore_deep_mithril_vein": "res://assets/icons_new/ico_ore_d_07.png",
	"ore_deep_sky_mithril": "res://assets/icons_new/ico_ore_d_08.png",
	"ore_deep_frost_mithril": "res://assets/icons_new/ico_ore_d_07.png",
	"ore_deep_star_mithril": "res://assets/icons_new/ico_ore_d_08.png",
	"ore_deep_silvery_mithril": "res://assets/icons_new/ico_ore_d_07.png",
	"ore_deep_runic_mithril": "res://assets/icons_new/ico_ore_d_08.png",
	"ore_deep_royal_mithril": "res://assets/icons_new/ico_ore_d_08.png",
	"ore_deep_aether_mithril": "res://assets/icons_new/ico_ore_d_08.png",
	"ore_deep_blue_crystal": "res://assets/icons_new/ico_ore_d_09.png",
	"ore_deep_mana_vein": "res://assets/icons_new/ico_ore_d_09.png",
	"ore_deep_prism_ore": "res://assets/icons_new/ico_ore_d_09.png",
	"ore_deep_golem_shard": "res://assets/icons_new/ico_ore_d_09.png",
	"ore_deep_echo_crystal": "res://assets/icons_new/ico_ore_d_09.png",
	"ore_deep_deep_quartz": "res://assets/icons_new/ico_ore_d_10.png",
	"ore_deep_frost_crystal": "res://assets/icons_new/ico_ore_d_09.png",
	"ore_deep_amber_crystal": "res://assets/icons_new/ico_ore_d_10.png",
	"ore_deep_resonator_ore": "res://assets/icons_new/ico_ore_d_10.png",
	"ore_deep_heart_crystal": "res://assets/icons_new/ico_ore_d_10.png",
	"ore_deep_nugget_small": "res://assets/icons_new/ico_ore_d_11.png",
	"ore_deep_vein_gold": "res://assets/icons_new/ico_ore_d_11.png",
	"ore_deep_rose_gold": "res://assets/icons_new/ico_ore_d_11.png",
	"ore_deep_white_gold": "res://assets/icons_new/ico_ore_d_12.png",
	"ore_deep_platinum_raw": "res://assets/icons_new/ico_ore_d_12.png",
	"ore_deep_sun_gold": "res://assets/icons_new/ico_ore_d_11.png",
	"ore_deep_crown_gold": "res://assets/icons_new/ico_ore_d_11.png",
	"ore_deep_orichalcum": "res://assets/icons_new/ico_ore_d_11.png",
	"ore_deep_anchor_gold": "res://assets/icons_new/ico_ore_d_11.png",
	"ore_deep_imperial_nugget": "res://assets/icons_new/ico_ore_d_11.png",
	"ore_deep_obsidian_raw": "res://assets/icons_new/ico_ore_d_13.png",
	"ore_deep_snow_obsidian": "res://assets/icons_new/ico_ore_d_12.png",
	"ore_deep_sheen_obsidian": "res://assets/icons_new/ico_ore_d_13.png",
	"ore_deep_blood_obsidian": "res://assets/icons_new/ico_ore_d_06.png",
	"ore_deep_dense_glass": "res://assets/icons_new/ico_ore_d_13.png",
	"ore_deep_shadow_glass": "res://assets/icons_new/ico_ore_d_13.png",
	"ore_deep_flame_obsidian": "res://assets/icons_new/ico_ore_d_13.png",
	"ore_deep_razor_obsidian": "res://assets/icons_new/ico_ore_d_13.png",
	"ore_deep_void_glass": "res://assets/icons_new/ico_ore_d_13.png",
	"ore_deep_imperial_obsidian": "res://assets/icons_new/ico_ore_d_13.png",
	"ore_deep_gloam_ore": "res://assets/icons_new/ico_ore_d_14.png",
	"ore_deep_dusk_iron": "res://assets/icons_new/ico_ore_d_14.png",
	"ore_deep_moonstone_ore": "res://assets/icons_new/ico_ore_d_14.png",
	"ore_deep_moth_dust_ore": "res://assets/icons_new/ico_ore_d_14.png",
	"ore_deep_stalker_ore": "res://assets/icons_new/ico_ore_d_14.png",
	"ore_deep_night_silver": "res://assets/icons_new/ico_ore_d_14.png",
	"ore_deep_violet_vein": "res://assets/icons_new/ico_ore_d_14.png",
	"ore_deep_star_twilight": "res://assets/icons_new/ico_ore_d_14.png",
	"ore_deep_lunar_alloy": "res://assets/icons_new/ico_ore_d_14.png",
	"ore_deep_eclipse_ore": "res://assets/icons_new/ico_ore_d_14.png",
	"ore_deep_abyss_iron": "res://assets/icons_new/ico_ore_d_15.png",
	"ore_deep_rift_metal": "res://assets/icons_new/ico_ore_d_15.png",
	"ore_deep_void_steel": "res://assets/icons_new/ico_ore_d_15.png",
	"ore_deep_reaper_ore": "res://assets/icons_new/ico_ore_d_15.png",
	"ore_deep_chaos_vein": "res://assets/icons_new/ico_ore_d_15.png",
	"ore_deep_dark_gold": "res://assets/icons_new/ico_ore_d_15.png",
	"ore_deep_soul_ore": "res://assets/icons_new/ico_ore_d_15.png",
	"ore_deep_abyss_crystal_ore": "res://assets/icons_new/ico_ore_d_15.png",
	"ore_deep_nihil_ore": "res://assets/icons_new/ico_ore_d_15.png",
	"ore_deep_heart_abyss": "res://assets/icons_new/ico_ore_d_15.png",
	"ore_deep_seal_bronze": "res://assets/icons_new/ico_ore_d_16.png",
	"ore_deep_ward_metal": "res://assets/icons_new/ico_ore_d_16.png",
	"ore_deep_sun_steel": "res://assets/icons_new/ico_ore_d_16.png",
	"ore_deep_anchor_ore": "res://assets/icons_new/ico_ore_d_16.png",
	"ore_deep_beacon_ore": "res://assets/icons_new/ico_ore_d_16.png",
	"ore_deep_aegis_ore": "res://assets/icons_new/ico_ore_d_16.png",
	"ore_deep_dawn_gold": "res://assets/icons_new/ico_ore_d_16.png",
	"ore_deep_sacred_mithril": "res://assets/icons_new/ico_ore_d_16.png",
	"ore_deep_eternal_ore": "res://assets/icons_new/ico_ore_d_16.png",
	"ore_deep_sovereign_ore": "res://assets/icons_new/ico_ore_d_16.png",
	# --- Зелья/масла/свитки/подарки (36) ---
	"antidote_herb": "res://assets/icons_new/ico_potion_01.png",
	"antidote_elixir": "res://assets/icons_new/ico_potion_01.png",
	"potion_mana_small": "res://assets/icons_new/ico_potion_02.png",
	"potion_mana_greater": "res://assets/icons_new/ico_potion_02.png",
	"potion_stamina": "res://assets/icons_new/ico_potion_03.png",
	"elixir_berserk": "res://assets/icons_new/ico_potion_04.png",
	"elixir_ironskin": "res://assets/icons_new/ico_potion_05.png",
	"potion_regen_dew": "res://assets/icons_new/ico_potion_06.png",
	"elixir_guild_focus": "res://assets/icons_new/ico_potion_03.png",
	"elixir_seal_awakening": "res://assets/icons_new/ico_potion_04.png",
	"oil_venom": "res://assets/icons_new/ico_potion_07.png",
	"oil_ember": "res://assets/icons_new/ico_potion_08.png",
	"oil_silver_moon": "res://assets/icons_new/ico_potion_09.png",
	"oil_vampiric": "res://assets/icons_new/ico_potion_10.png",
	"oil_swiftness": "res://assets/icons_new/ico_potion_09.png",
	"oil_golem_breaker": "res://assets/icons_new/ico_potion_08.png",
	"oil_plague_coat": "res://assets/icons_new/ico_potion_07.png",
	"oil_guild_whetstone": "res://assets/icons_new/ico_misc_ingot_01.png",
	"oil_frost_mint": "res://assets/icons_new/ico_potion_09.png",
	"oil_abyss_coat": "res://assets/icons_new/ico_potion_11.png",
	"scroll_heal_wave": "res://assets/icons_new/ico_scroll_01.png",
	"scroll_flame_nova": "res://assets/icons_new/ico_scroll_02.png",
	"scroll_seal_barrier": "res://assets/icons_new/ico_scroll_03.png",
	"scroll_venom_cloud": "res://assets/icons_new/ico_scroll_01.png",
	"scroll_thunder_strike": "res://assets/icons_new/ico_scroll_03.png",
	"scroll_mana_surge": "res://assets/icons_new/ico_scroll_03.png",
	"scroll_abyss_nova": "res://assets/icons_new/ico_scroll_04.png",
	"scroll_sanctuary": "res://assets/icons_new/ico_scroll_04.png",
	"gift_forest_wreath": "res://assets/icons_new/ico_gift_01.png",
	"gift_wolf_charm": "res://assets/icons_new/ico_gift_02.png",
	"gift_star_brooch": "res://assets/icons_new/ico_gift_03.png",
	"gift_honey_pie": "res://assets/icons_new/ico_gift_04.png",
	"gift_moon_tea": "res://assets/icons_new/ico_gift_05.png",
	"gift_amber_comb": "res://assets/icons_new/ico_gift_06.png",
	"gift_dew_crystal": "res://assets/icons_new/ico_gift_07.png",
	"gift_scarf_scout": "res://assets/icons_new/ico_gift_08.png",
	# --- Улучшения (12) ---
	"upgrade_copper_rivets": "res://assets/icons_new/ico_gift_09.png",
	"upgrade_venom_edge": "res://assets/icons_new/ico_gift_10.png",
	"upgrade_antivenom_lining": "res://assets/icons_new/ico_gift_11.png",
	"upgrade_chromite_temper": "res://assets/icons_new/ico_gift_10.png",
	"upgrade_cobalt_balance": "res://assets/icons_new/ico_gift_13.png",
	"upgrade_silver_rune": "res://assets/icons_new/ico_gift_12.png",
	"upgrade_tungsten_core": "res://assets/icons_new/ico_gift_13.png",
	"upgrade_titan_plates": "res://assets/icons_new/ico_gift_14.png",
	"upgrade_miner_grip": "res://assets/icons_new/ico_gift_11.png",
	"upgrade_lumber_wedge": "res://assets/icons_new/ico_gift_09.png",
	"upgrade_geologist_lens": "res://assets/icons_new/ico_gift_15.png",
	"upgrade_alchemist_filter": "res://assets/icons_new/ico_gift_16.png",
}

# Месторождения ресурсов по зонам: раскладка посчитана скриптом по правилам
# паспорта BRIEF v93d660 (кластеры с центрами и разбросом <=2, все ограничения
# проверены независимо; 99 узлов). В шахтах узлы сидят на 1 тайл за кромкой
# пола и добываются с соседней клетки пола.
const DEPOSITS := {
	"forest": [
		{"type": "herb_node", "x": 46, "y": 59},
		{"type": "herb_node", "x": 48, "y": 58},
		{"type": "herb_node", "x": 50, "y": 59},
		{"type": "herb_node", "x": 47, "y": 61},
		{"type": "herb_node", "x": 49, "y": 61},
		{"type": "herb_node", "x": 48, "y": 62},
		{"type": "berry_node", "x": 80, "y": 17},
		{"type": "berry_node", "x": 82, "y": 16},
		{"type": "berry_node", "x": 84, "y": 17},
		{"type": "berry_node", "x": 81, "y": 19},
		{"type": "berry_node", "x": 83, "y": 19},
		{"type": "berry_node", "x": 82, "y": 20},
	],
	"forest_2": [
		{"type": "berry_node", "x": 14, "y": 14},
		{"type": "berry_node", "x": 16, "y": 13},
		{"type": "berry_node", "x": 18, "y": 14},
		{"type": "berry_node", "x": 15, "y": 16},
		{"type": "berry_node", "x": 17, "y": 16},
		{"type": "berry_node", "x": 16, "y": 17},
		{"type": "herb_node", "x": 76, "y": 59},
		{"type": "herb_node", "x": 78, "y": 58},
		{"type": "herb_node", "x": 80, "y": 59},
		{"type": "herb_node", "x": 77, "y": 61},
		{"type": "herb_node", "x": 79, "y": 61},
		{"type": "herb_node", "x": 78, "y": 62},
	],
	"forest_3": [
		{"type": "herb_node", "x": 18, "y": 11},
		{"type": "herb_node", "x": 20, "y": 10},
		{"type": "herb_node", "x": 22, "y": 11},
		{"type": "herb_node", "x": 19, "y": 13},
		{"type": "herb_node", "x": 21, "y": 13},
		{"type": "herb_node", "x": 20, "y": 14},
		{"type": "berry_node", "x": 76, "y": 57},
		{"type": "berry_node", "x": 78, "y": 56},
		{"type": "berry_node", "x": 80, "y": 57},
		{"type": "berry_node", "x": 77, "y": 59},
		{"type": "berry_node", "x": 79, "y": 59},
		{"type": "berry_node", "x": 78, "y": 60},
	],
	"north_forest_1": [
		{"type": "berry_node", "x": 76, "y": 18},
		{"type": "berry_node", "x": 78, "y": 17},
		{"type": "berry_node", "x": 80, "y": 18},
		{"type": "berry_node", "x": 77, "y": 20},
		{"type": "berry_node", "x": 79, "y": 20},
		{"type": "berry_node", "x": 78, "y": 21},
		{"type": "herb_node", "x": 74, "y": 54},
		{"type": "herb_node", "x": 76, "y": 53},
		{"type": "herb_node", "x": 78, "y": 54},
		{"type": "herb_node", "x": 75, "y": 56},
		{"type": "herb_node", "x": 77, "y": 56},
		{"type": "herb_node", "x": 76, "y": 57},
	],
	"north_forest_2": [
		{"type": "herb_node", "x": 13, "y": 54},
		{"type": "herb_node", "x": 15, "y": 53},
		{"type": "herb_node", "x": 17, "y": 54},
		{"type": "herb_node", "x": 14, "y": 56},
		{"type": "herb_node", "x": 16, "y": 56},
		{"type": "herb_node", "x": 15, "y": 57},
		{"type": "berry_node", "x": 80, "y": 34},
		{"type": "berry_node", "x": 82, "y": 33},
		{"type": "berry_node", "x": 84, "y": 34},
		{"type": "berry_node", "x": 81, "y": 36},
		{"type": "berry_node", "x": 83, "y": 36},
		{"type": "berry_node", "x": 82, "y": 37},
	],
	"hound_forest": [
		{"type": "herb_node", "x": 47, "y": 61},
		{"type": "herb_node", "x": 49, "y": 60},
		{"type": "herb_node", "x": 51, "y": 61},
		{"type": "herb_node", "x": 48, "y": 63},
		{"type": "herb_node", "x": 50, "y": 63},
		{"type": "herb_node", "x": 49, "y": 64},
		{"type": "berry_node", "x": 77, "y": 24},
		{"type": "berry_node", "x": 79, "y": 23},
		{"type": "berry_node", "x": 81, "y": 24},
		{"type": "berry_node", "x": 78, "y": 26},
		{"type": "berry_node", "x": 80, "y": 26},
		{"type": "berry_node", "x": 79, "y": 27},
	],
	"ash_wastes": [
		{"type": "stone_node", "x": 32, "y": 11},
		{"type": "stone_node", "x": 34, "y": 10},
		{"type": "stone_node", "x": 36, "y": 11},
		{"type": "stone_node", "x": 33, "y": 13},
		{"type": "stone_node", "x": 35, "y": 13},
		{"type": "stone_node", "x": 34, "y": 14},
		{"type": "ore_rock", "x": 83, "y": 18},
		{"type": "ore_rock", "x": 85, "y": 19},
		{"type": "herb_node", "x": 23, "y": 60},
		{"type": "herb_node", "x": 25, "y": 59},
		{"type": "herb_node", "x": 27, "y": 60},
		{"type": "herb_node", "x": 24, "y": 62},
		{"type": "herb_node", "x": 26, "y": 62},
	],
	"gloam_grove": [
		{"type": "berry_node", "x": 10, "y": 59},
		{"type": "berry_node", "x": 12, "y": 58},
		{"type": "berry_node", "x": 14, "y": 59},
		{"type": "berry_node", "x": 11, "y": 61},
		{"type": "berry_node", "x": 13, "y": 61},
		{"type": "crystal_node", "x": 80, "y": 11},
		{"type": "crystal_node", "x": 82, "y": 12},
		{"type": "herb_node", "x": 77, "y": 60},
		{"type": "herb_node", "x": 79, "y": 59},
		{"type": "herb_node", "x": 81, "y": 60},
		{"type": "herb_node", "x": 78, "y": 62},
		{"type": "herb_node", "x": 80, "y": 62},
	],
	"abyss_rift": [
		{"type": "gold_ore_node", "x": 33, "y": 13},
		{"type": "gold_ore_node", "x": 35, "y": 13},
		{"type": "crystal_node", "x": 75, "y": 68},
		{"type": "crystal_node", "x": 76, "y": 68},
		{"type": "crystal_node", "x": 77, "y": 68},
	],
	"mine": [
		{"type": "stone_node", "x": 87, "y": 55},
		{"type": "stone_node", "x": 87, "y": 56},
		{"type": "stone_node", "x": 87, "y": 57},
		{"type": "stone_node", "x": 87, "y": 58},
		{"type": "stone_node", "x": 85, "y": 59},
		{"type": "stone_node", "x": 86, "y": 59},
		{"type": "ore_rock", "x": 11, "y": 49},
		{"type": "ore_rock", "x": 12, "y": 49},
		{"type": "ore_rock", "x": 13, "y": 49},
		{"type": "crystal_node", "x": 12, "y": 9},
	],
	"mine_depths": [
		{"type": "ore_rock", "x": 93, "y": 37},
		{"type": "ore_rock", "x": 93, "y": 38},
		{"type": "ore_rock", "x": 93, "y": 39},
		{"type": "crystal_node", "x": 2, "y": 37},
		{"type": "crystal_node", "x": 2, "y": 39},
	],
	"mine_depth_3": [
		{"type": "ore_rock", "x": 17, "y": 15},
		{"type": "ore_rock", "x": 19, "y": 15},
		{"type": "ore_rock", "x": 21, "y": 15},
		{"type": "crystal_node", "x": 83, "y": 52},
		{"type": "crystal_node", "x": 83, "y": 54},
		{"type": "gold_ore_node", "x": 92, "y": 24},
		{"type": "gold_ore_node", "x": 92, "y": 25},
		{"type": "gold_ore_node", "x": 92, "y": 26},
	],
	"mine_depth_4": [
		{"type": "ore_rock", "x": 3, "y": 41},
		{"type": "ore_rock", "x": 3, "y": 43},
		{"type": "crystal_node", "x": 93, "y": 40},
		{"type": "crystal_node", "x": 93, "y": 42},
		{"type": "crystal_node", "x": 93, "y": 44},
		{"type": "gold_ore_node", "x": 46, "y": 31},
		{"type": "gold_ore_node", "x": 48, "y": 31},
	],
	"mine_depth_5": [
		{"type": "crystal_node", "x": 3, "y": 35},
		{"type": "crystal_node", "x": 3, "y": 37},
		{"type": "gold_ore_node", "x": 45, "y": 5},
		{"type": "gold_ore_node", "x": 47, "y": 5},
		{"type": "gold_ore_node", "x": 49, "y": 5},
	],
	"west_meadow": [
		{"type": "herb_node", "x": 22, "y": 55},
		{"type": "herb_node", "x": 24, "y": 54},
		{"type": "herb_node", "x": 26, "y": 56},
		{"type": "herb_node", "x": 23, "y": 57},
		{"type": "herb_node", "x": 25, "y": 58},
		{"type": "herb_node", "x": 22, "y": 58},
		{"type": "berry_node", "x": 74, "y": 15},
		{"type": "berry_node", "x": 76, "y": 14},
		{"type": "berry_node", "x": 78, "y": 16},
		{"type": "berry_node", "x": 75, "y": 17},
		{"type": "berry_node", "x": 77, "y": 18},
		{"type": "berry_node", "x": 74, "y": 18},
	],
	"west_thicket": [
		{"type": "herb_node", "x": 18, "y": 57},
		{"type": "herb_node", "x": 20, "y": 56},
		{"type": "herb_node", "x": 22, "y": 58},
		{"type": "herb_node", "x": 19, "y": 59},
		{"type": "herb_node", "x": 21, "y": 60},
		{"type": "herb_node", "x": 18, "y": 60},
		{"type": "berry_node", "x": 76, "y": 15},
		{"type": "berry_node", "x": 78, "y": 14},
		{"type": "berry_node", "x": 80, "y": 16},
		{"type": "berry_node", "x": 77, "y": 17},
		{"type": "berry_node", "x": 79, "y": 18},
		{"type": "berry_node", "x": 76, "y": 18},
	],
	"west_canyon": [
		{"type": "stone_node", "x": 22, "y": 57},
		{"type": "stone_node", "x": 24, "y": 56},
		{"type": "stone_node", "x": 26, "y": 58},
		{"type": "stone_node", "x": 23, "y": 59},
		{"type": "stone_node", "x": 25, "y": 60},
		{"type": "stone_node", "x": 22, "y": 60},
		{"type": "ore_rock", "x": 72, "y": 15},
		{"type": "ore_rock", "x": 74, "y": 14},
		{"type": "ore_rock", "x": 76, "y": 16},
		{"type": "ore_rock", "x": 74, "y": 17},
	],
	"east_ashlands": [
		{"type": "ore_rock", "x": 20, "y": 15},
		{"type": "ore_rock", "x": 22, "y": 14},
		{"type": "ore_rock", "x": 23, "y": 17},
		{"type": "crystal_node", "x": 74, "y": 55},
		{"type": "crystal_node", "x": 76, "y": 54},
		{"type": "crystal_node", "x": 77, "y": 57},
	],
	"east_spire": [
		{"type": "crystal_node", "x": 20, "y": 55},
		{"type": "crystal_node", "x": 22, "y": 54},
		{"type": "crystal_node", "x": 24, "y": 56},
		{"type": "crystal_node", "x": 21, "y": 57},
		{"type": "gold_ore_node", "x": 74, "y": 55},
		{"type": "gold_ore_node", "x": 76, "y": 54},
		{"type": "gold_ore_node", "x": 77, "y": 57},
	],
	"east_sanctum": [
		{"type": "gold_ore_node", "x": 46, "y": 13},
		{"type": "gold_ore_node", "x": 48, "y": 12},
		{"type": "gold_ore_node", "x": 50, "y": 14},
		{"type": "crystal_node", "x": 46, "y": 57},
		{"type": "crystal_node", "x": 48, "y": 56},
		{"type": "crystal_node", "x": 50, "y": 58},
		{"type": "crystal_node", "x": 48, "y": 59},
	],
}
const GEAR_ORDER: Array[String] = [
	"wooden_sword", "hunter_bow", "iron_sword", "steel_axe", "mithril_sword", "obsidian_blade",
	"leather_cap", "iron_helmet", "steel_helmet", "mithril_helmet",
	"leather_vest", "chainmail", "steel_plate", "mithril_chainmail", "obsidian_plate",
	"wooden_shield", "iron_shield", "tower_shield", "obsidian_shield",
]

# Расходники крафта (CraftingSystem): применимы из инвентаря кнопкой «Использовать».
# Трава и ягоды — тоже расходники (часть 1 «Сон + предметы + графика карты»).
const CONSUMABLE_ORDER: Array[String] = ["health_potion", "greater_potion", "battle_elixir", "herb", "berry"]

# Слоты экипировки InventorySystem и их русские названия.
# «tool» — рука героя: топор, кирка, нож или серп (см. InventorySystem.SLOT_TOOL).
const SLOT_ORDER: Array[String] = ["weapon", "tool", "helmet", "chest", "shield"]
const SLOT_NAMES := {
	"weapon": "Оружие", "tool": "В руке", "helmet": "Шлем", "chest": "Нагрудник", "shield": "Щит",
}

# Ассортимент торговца (порядок полок): всё снаряжение базы Claude, кроме стартового.
const SHOP_ORDER: Array[String] = [
	"iron_sword", "hunter_bow", "steel_axe",
	"leather_cap", "iron_helmet", "steel_helmet",
	"chainmail", "steel_plate",
	"wooden_shield", "iron_shield", "tower_shield",
]

# Пороги гильдейского опыта для рангов F..S (индекс = ранг).
const RANK_NAMES: Array[String] = ["F", "E", "D", "C", "B", "A", "S"]
const RANK_THRESHOLDS: Array[int] = [0, 100, 300, 700, 1500, 3000, 4500] # пороги GuildSystem (Gemini); S=4500 — фикс аудита экономики: честный максимум до S равен 4810 (доска 1460 + сюжет до story_09 2750 + взносы 600), порог 6000 был недостижим без эксплойта

static func rank_index_for_guild_xp(guild_xp: int) -> int:
	var idx := 0
	for i in RANK_THRESHOLDS.size():
		if guild_xp >= RANK_THRESHOLDS[i]:
			idx = i
	return idx

static func rank_name(rank_index: int) -> String:
	return RANK_NAMES[clampi(rank_index, 0, RANK_NAMES.size() - 1)]

static func icon_for(id: String) -> String:
	return String(ICONS.get(id, ""))


# ---------------------------------------------------------------- тени под ногами
# В скачанных паках отдельного спрайта тени нет — мягкая овальная тень делается
# движковой GradientTexture2D (радиальный градиент), как разрешено в задании.
static var _shadow_tex: Texture2D

static func shadow_texture() -> Texture2D:
	if _shadow_tex:
		return _shadow_tex
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0.42))
	grad.set_color(1, Color(0, 0, 0, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	_shadow_tex = gt
	return gt


static var _light_tex: Texture2D

static func light_texture() -> Texture2D:
	if _light_tex:
		return _light_tex
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.9))
	grad.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	_light_tex = gt
	return gt


# ------------------------------------------------- листы LPC (Universal LPC)
# Классическая раскладка LPC: кадр 64×64; блок ходьбы — ряды 8–11
# (0 — вверх, 1 — влево, 2 — вниз, 3 — вправо внутри блока направлений
# [up, left, down, right]); idle — кадр 0 ряда ходьбы.
const LPC_WALK_ROWS := {"up": 8, "left": 9, "down": 10, "right": 11}

static func _lpc_frame(sheet: Texture2D, col: int, row: int) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = sheet
	at.region = Rect2(col * 64, row * 64, 64, 64)
	at.filter_clip = true
	return at


## Анимации walk_<dir> (кадры 1–8) и idle_<dir> (кадр 0) из листа LPC.
static func lpc_frames(sheet: Texture2D) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for dir_name in LPC_WALK_ROWS:
		var row := int(LPC_WALK_ROWS[dir_name])
		frames.add_animation("walk_" + dir_name)
		frames.set_animation_loop("walk_" + dir_name, true)
		frames.set_animation_speed("walk_" + dir_name, 10.0)
		for c in range(1, 9):
			frames.add_frame("walk_" + dir_name, _lpc_frame(sheet, c, row))
		frames.add_animation("idle_" + dir_name)
		frames.set_animation_loop("idle_" + dir_name, true)
		frames.add_frame("idle_" + dir_name, _lpc_frame(sheet, 0, row))
	return frames


## Анимации из нового арт-листа персонажа (комплект Gemini, лист 8):
## сетка 4×4 кадра 64×64, строки — [down, up, left, right], кадры 0–3.
## walk_<dir> — кадры по WALK_SEQ [0,1,2,1] (8 fps), idle_<dir> — кадр 0;
## slash_/shoot_ дублируют walk (у новых листов отдельных поз атаки нет) —
## _play_anim героя находит анимацию по имени и не зависает без неё.
## Строки left и right листа обе нарисованы профилем вправо: вправо герой
## идёт левым рядом с flip_h (см. player._play_anim).
const CHAR_WALK_SEQ: Array[int] = [0, 1, 2, 1]

static func char_frames(sheet: Texture2D) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var dirs := ["down", "up", "left", "right"]
	for r in 4:
		var dir_name: String = dirs[r]
		for anim_kind in ["walk", "slash", "shoot"]:
			var anim: String = String(anim_kind) + "_" + dir_name
			frames.add_animation(anim)
			frames.set_animation_loop(anim, anim_kind == "walk")
			frames.set_animation_speed(anim, 8.0 if anim_kind == "walk" else 12.0)
			var cols: Array[int] = CHAR_WALK_SEQ if anim_kind == "walk" else ([0, 1, 2, 3] as Array[int])
			for c in cols:
				var at := AtlasTexture.new()
				at.atlas = sheet
				at.region = Rect2(c * 64, r * 64, 64, 64)
				at.filter_clip = true
				frames.add_frame(anim, at)
		frames.add_animation("idle_" + dir_name)
		frames.set_animation_loop("idle_" + dir_name, true)
		var at0 := AtlasTexture.new()
		at0.atlas = sheet
		at0.region = Rect2(0, r * 64, 64, 64)
		at0.filter_clip = true
		frames.add_frame("idle_" + dir_name, at0)
	return frames


## Кадры монстра из нового арт-листа (комплект Gemini, лист 9): сетка
## 4×4 кадра fw×fh, строки — [down, up, left, right]. MonsterVisual ищет
## walk_<dir>/idle_<dir>; общие walk/idle = ряд вниз (страховка).
static func monster_frames_grid(tex: Texture2D, fw: int, fh: int, fps: float) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var dirs := ["down", "up", "left", "right"]
	for r in 4:
		var dir_name: String = dirs[r]
		var anim := "walk_" + dir_name
		frames.add_animation(anim)
		frames.set_animation_loop(anim, true)
		frames.set_animation_speed(anim, fps)
		frames.add_animation("idle_" + dir_name)
		frames.set_animation_loop("idle_" + dir_name, true)
		for c in 4:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(c * fw, r * fh, fw, fh)
			at.filter_clip = true
			frames.add_frame(anim, at)
			if c == 0:
				frames.add_frame("idle_" + dir_name, at)
			if r == 0:
				if not frames.has_animation("walk"):
					frames.add_animation("walk")
					frames.set_animation_loop("walk", true)
					frames.set_animation_speed("walk", fps)
					frames.add_animation("idle")
					frames.set_animation_loop("idle", true)
				frames.add_frame("walk", at)
				if c == 0:
					frames.add_frame("idle", at)
	return frames


## Кадры монстра из листа-полосы фронтальной ходьбы (fw×fh × count):
## одна анимация walk (все кадры) и idle (первый кадр) — MonsterVisual
## находит их по пустому суффиксу направления.
static func monster_frames(tex: Texture2D, fw: int, fh: int, count: int, fps: float) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("walk")
	frames.set_animation_loop("walk", true)
	frames.set_animation_speed("walk", fps)
	frames.add_animation("idle")
	frames.set_animation_loop("idle", true)
	for i in count:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * fw, 0, fw, fh)
		at.filter_clip = true
		frames.add_frame("walk", at)
		if i == 0:
			frames.add_frame("idle", at)
	return frames


# ------------------------------------------------- листы Ninja Adventure (CC0)
# Раскладка пака: кадр 16×16, сетка 4 колонки × N рядов. Колонки — направления
# [вниз, вверх, вправо, влево]; строки 0–3 — кадры ходьбы; у персонажей
# (лист 64×112) строка 4 — поза атаки, строка 6 — смерть. Масштаб ×2 (Nearest).
const NINJA_DIRS: Array[String] = ["down", "up", "right", "left"]

static func _ninja_frame(sheet: Texture2D, col: int, row: int) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = sheet
	at.region = Rect2(col * 16, row * 16, 16, 16)
	at.filter_clip = true
	return at


## Кадры ходьбы/покоя (+ атака и смерть, если лист персонажа 64×112).
## Анимации: walk_<dir>, idle_<dir>, attack_<dir>, death.
static func ninja_frames(sheet: Texture2D) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var is_char := sheet.get_height() >= 112
	for d in 4:
		var dir_name: String = NINJA_DIRS[d]
		frames.add_animation("walk_" + dir_name)
		frames.set_animation_loop("walk_" + dir_name, true)
		frames.set_animation_speed("walk_" + dir_name, 8.0)
		for r in 4:
			frames.add_frame("walk_" + dir_name, _ninja_frame(sheet, d, r))
		frames.add_animation("idle_" + dir_name)
		frames.set_animation_loop("idle_" + dir_name, true)
		frames.add_frame("idle_" + dir_name, _ninja_frame(sheet, d, 0))
		if is_char:
			frames.add_animation("attack_" + dir_name)
			frames.set_animation_loop("attack_" + dir_name, false)
			frames.set_animation_speed("attack_" + dir_name, 6.0)
			frames.add_frame("attack_" + dir_name, _ninja_frame(sheet, d, 4))
	if is_char:
		frames.add_animation("death")
		frames.set_animation_loop("death", false)
		frames.add_frame("death", _ninja_frame(sheet, 0, 6))
	return frames


static func make_shadow(scale_xy: Vector2, y_off: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = "Shadow"
	s.texture = shadow_texture()
	s.scale = scale_xy
	s.position = Vector2(0, y_off)
	s.z_index = -10
	s.z_as_relative = true
	return s
