class_name SkillTreeData
extends RefCounted

## Каталог всех 108 навыков Антонио (3 ветки x 36: 18 боевых + 18 бытовых).
## Используется системами SkillTreeSystem (skill_tree.gd) и RpgMenu (rpg_menu.gd).


## Метаданные веток для меню (RpgMenu): заголовки и цвета вкладок древа.
const BRANCH_META: Dictionary = {
	&"magic": {"title": "Магия", "color": Color(0.45, 0.72, 1.0)},
	&"holiness": {"title": "Святость", "color": Color(1.0, 0.86, 0.42)},
	&"intellect": {"title": "Интеллект", "color": Color(0.48, 0.92, 0.62)},
}

const ORDER: Array[StringName] = [
	# --- МАГИЯ (36) ---
	&"m_c1_spark", &"m_c1_focus", &"m_c1_bolt_range", &"m_u1_mp_pool", &"m_u1_mp_regen", &"m_u1_light_rad",
	&"m_c2_mp_save", &"m_c2_spell_crit", &"m_c2_golem_pierce", &"m_u2_light_dur", &"m_u2_torch_save", &"m_u2_crystal_sense",
	&"m_c3_burn", &"m_c3_cd_cut", &"m_c3_blade_infuse", &"m_u3_deep_mp", &"m_u3_fast_step", &"m_u3_dig_glow",
	&"m_c4_flame_wide", &"m_c4_arcane_power", &"m_c4_stun_arc", &"m_u4_lantern_master", &"m_u4_mana_flow", &"m_u4_crystal_yield",
	&"m_c5_abyss_pierce", &"m_c5_spell_surge", &"m_c5_aegis_thorns", &"m_u5_astral_well", &"m_u5_seal_sight", &"m_u5_rift_walk",
	&"m_c6_archmage", &"m_c6_echo_cast", &"m_c6_seal_wrath", &"m_u6_eternal_lamp", &"m_u6_heart_of_seal", &"m_u6_master_gem",
	# --- СВЯТОСТЬ (36) ---
	&"h_c1_vitality", &"h_c1_iron_skin", &"h_c1_shield_hand", &"h_u1_herb_touch", &"h_u1_good_rest", &"h_u1_guild_favor",
	&"h_c2_ward_boost", &"h_c2_undead_bane", &"h_c2_armor_fit", &"h_u2_stew_warmth", &"h_u2_dark_courage", &"h_u2_gather_herb",
	&"h_c3_fortitude", &"h_c3_holy_strike", &"h_c3_ward_dur", &"h_u3_gather_berry", &"h_u3_honor_gp", &"h_u3_home_blessing",
	&"h_c4_bulwark", &"h_c4_abyss_smite", &"h_c4_sacred_vigor", &"h_u4_elixir_grace", &"h_u4_deep_calm", &"h_u4_pilgrim_pace",
	&"h_c5_aegis_wall", &"h_c5_purity_leech", &"h_c5_titan_blood", &"h_u5_sanctuary_bed", &"h_u5_anna_blessing", &"h_u5_guild_pillar",
	&"h_c6_last_vow", &"h_c6_paladin_seal", &"h_c6_reaper_bane", &"h_u6_living_light", &"h_u6_panacea", &"h_u6_hero_oskolye",
	# --- ИНТЕЛЛЕКТ (36) ---
	&"i_c1_keen_eye", &"i_c1_quick_hand", &"i_c1_beast_lore", &"i_u1_skin_clean", &"i_u1_wood_stone", &"i_u1_haggle_sell",
	&"i_c2_crit_edge", &"i_c2_pulse_ext", &"i_c2_xp_study", &"i_u2_dig_speed", &"i_u2_haggle_buy", &"i_u2_meat_cut",
	&"i_c3_golem_crack", &"i_c3_tempo", &"i_c3_tactician", &"i_u3_ore_eye", &"i_u3_home_economy", &"i_u3_trade_quota",
	&"i_c4_lethal_blow", &"i_c4_spell_tactics", &"i_c4_flurry", &"i_u4_trophy_cut", &"i_u4_deep_miner", &"i_u4_merchant_trust",
	&"i_c5_boss_study", &"i_c5_battle_mind", &"i_c5_master_blade", &"i_u5_gold_vein", &"i_u5_master_craft", &"i_u5_guild_broker",
	&"i_c6_grand_tactician", &"i_c6_executioner", &"i_c6_sage_war", &"i_u6_master_hunter", &"i_u6_geologist", &"i_u6_tycoon",
]

const SKILLS: Dictionary = {
	# ======================== ВЕТКА 1: МАГИЯ (36) ========================
	# Ярус 1 (ур. 1)
	&"m_c1_spark": {"id": &"m_c1_spark", "branch": &"magic", "kind": &"combat", "tier": 1, "req_lv": 1, "cost": 1, "req": [], "name": "Острая Искра", "desc": "+8% к урону заклинаний.", "eff": {&"spell_dmg_pct": 0.08}},
	&"m_c1_focus": {"id": &"m_c1_focus", "branch": &"magic", "kind": &"combat", "tier": 1, "req_lv": 1, "cost": 1, "req": [], "name": "Чёткий жест", "desc": "−5% к расходу MP на каст.", "eff": {&"mp_cost_reduce_pct": 0.05}},
	&"m_c1_bolt_range": {"id": &"m_c1_bolt_range", "branch": &"magic", "kind": &"combat", "tier": 1, "req_lv": 1, "cost": 1, "req": [], "name": "Дальний выстрел", "desc": "+1 тайл к дальности снарядов магии.", "eff": {&"spell_range_add": 1.0}},
	&"m_u1_mp_pool": {"id": &"m_u1_mp_pool", "branch": &"magic", "kind": &"utility", "tier": 1, "req_lv": 1, "cost": 1, "req": [], "name": "Сосуд Печати I", "desc": "+10 к максимальной мане.", "eff": {&"max_mp": 10.0}},
	&"m_u1_mp_regen": {"id": &"m_u1_mp_regen", "branch": &"magic", "kind": &"utility", "tier": 1, "req_lv": 1, "cost": 1, "req": [], "name": "Спокойное дыхание", "desc": "+15% к скорости регенерации MP вне боя.", "eff": {&"mp_regen_pct": 0.15}},
	&"m_u1_light_rad": {"id": &"m_u1_light_rad", "branch": &"magic", "kind": &"utility", "tier": 1, "req_lv": 1, "cost": 1, "req": [], "name": "Ясный огонёк", "desc": "+0.8 тайла к радиусу любого света в шахте.", "eff": {&"light_radius_add": 0.8}},

	# Ярус 2 (ур. 4)
	&"m_c2_mp_save": {"id": &"m_c2_mp_save", "branch": &"magic", "kind": &"combat", "tier": 2, "req_lv": 4, "cost": 1, "req": [&"m_c1_focus"], "name": "Экономная руна", "desc": "−6% к расходу MP на заклинания.", "eff": {&"mp_cost_reduce_pct": 0.06}},
	&"m_c2_spell_crit": {"id": &"m_c2_spell_crit", "branch": &"magic", "kind": &"combat", "tier": 2, "req_lv": 4, "cost": 1, "req": [&"m_c1_spark"], "name": "Вспышка разряда", "desc": "+8% шанс критического удара заклинаний.", "eff": {&"spell_crit_chance": 0.08}},
	&"m_c2_golem_pierce": {"id": &"m_c2_golem_pierce", "branch": &"magic", "kind": &"combat", "tier": 2, "req_lv": 4, "cost": 1, "req": [&"m_c1_bolt_range"], "name": "Раскол кристалла", "desc": "+12% магического урона по големам.", "eff": {&"golem_dmg_pct": 0.12}},
	&"m_u2_light_dur": {"id": &"m_u2_light_dur", "branch": &"magic", "kind": &"utility", "tier": 2, "req_lv": 4, "cost": 1, "req": [&"m_u1_light_rad"], "name": "Долгий Свет Печати", "desc": "+25% к длительности Свет Печати.", "eff": {&"seal_light_dur_pct": 0.25}},
	&"m_u2_torch_save": {"id": &"m_u2_torch_save", "branch": &"magic", "kind": &"utility", "tier": 2, "req_lv": 4, "cost": 1, "req": [&"m_u1_light_rad"], "name": "Магическая искра фитиля", "desc": "+20% к времени горения факелов и фонарей.", "eff": {&"torch_duration_pct": 0.20}},
	&"m_u2_crystal_sense": {"id": &"m_u2_crystal_sense", "branch": &"magic", "kind": &"utility", "tier": 2, "req_lv": 4, "cost": 1, "req": [&"m_u1_mp_pool"], "name": "Чутьё друз", "desc": "+6% шанс доп. кристалла при добыче.", "eff": {&"crystal_bonus_chance": 0.06}},

	# Ярус 3 (ур. 7)
	&"m_c3_burn": {"id": &"m_c3_burn", "branch": &"magic", "kind": &"combat", "tier": 3, "req_lv": 7, "cost": 1, "req": [&"m_c2_spell_crit"], "name": "Тлеющий след", "desc": "Боевые заклинания жгут цель на +6 урона/с (3 с).", "eff": {&"burn_dps": 6.0}},
	&"m_c3_cd_cut": {"id": &"m_c3_cd_cut", "branch": &"magic", "kind": &"combat", "tier": 3, "req_lv": 7, "cost": 1, "req": [&"m_c2_mp_save"], "name": "Беглая формула", "desc": "−10% к перезарядке всех заклинаний.", "eff": {&"spell_cd_reduce_pct": 0.10}},
	&"m_c3_blade_infuse": {"id": &"m_c3_blade_infuse", "branch": &"magic", "kind": &"combat", "tier": 3, "req_lv": 7, "cost": 1, "req": [&"m_c2_golem_pierce"], "name": "Руна на клинке", "desc": "+4 к ближнему урону магической искрой.", "eff": {&"melee_dmg": 4.0}},
	&"m_u3_deep_mp": {"id": &"m_u3_deep_mp", "branch": &"magic", "kind": &"utility", "tier": 3, "req_lv": 7, "cost": 1, "req": [&"m_u2_crystal_sense"], "name": "Сосуд Печати II", "desc": "+18 к максимальной мане.", "eff": {&"max_mp": 18.0}},
	&"m_u3_fast_step": {"id": &"m_u3_fast_step", "branch": &"magic", "kind": &"utility", "tier": 3, "req_lv": 7, "cost": 1, "req": [&"m_u2_light_dur"], "name": "Попутный ветер", "desc": "+6% к скорости ходьбы вне боя.", "eff": {&"move_speed_pct": 0.06}},
	&"m_u3_dig_glow": {"id": &"m_u3_dig_glow", "branch": &"magic", "kind": &"utility", "tier": 3, "req_lv": 7, "cost": 1, "req": [&"m_u2_light_dur"], "name": "Отсвет трещин", "desc": "+2 тайла к радиусу подсветки dig_stone.", "eff": {&"scan_radius_add": 2.0}},

	# Ярус 4 (ур. 10)
	&"m_c4_flame_wide": {"id": &"m_c4_flame_wide", "branch": &"magic", "kind": &"combat", "tier": 4, "req_lv": 10, "cost": 1, "req": [&"m_c3_burn"], "name": "Широкая дуга", "desc": "+12% к урону и радиусу Дуги жара.", "eff": {&"spell_dmg_pct": 0.12, &"flame_arc_range_add": 0.5}},
	&"m_c4_arcane_power": {"id": &"m_c4_arcane_power", "branch": &"magic", "kind": &"combat", "tier": 4, "req_lv": 10, "cost": 1, "req": [&"m_c3_cd_cut"], "name": "Пробой барьера", "desc": "Заклинания игнорируют 15% защиты врага.", "eff": {&"armor_pen_pct": 0.15}},
	&"m_c4_stun_arc": {"id": &"m_c4_stun_arc", "branch": &"magic", "kind": &"combat", "tier": 4, "req_lv": 10, "cost": 1, "req": [&"m_c3_blade_infuse"], "name": "Шоковый импульс", "desc": "+0.5 с к оглушению от Дуги жара.", "eff": {&"stun_bonus_sec": 0.5}},
	&"m_u4_lantern_master": {"id": &"m_u4_lantern_master", "branch": &"magic", "kind": &"utility", "tier": 4, "req_lv": 10, "cost": 1, "req": [&"m_u3_dig_glow"], "name": "Чары фонаря", "desc": "+1.2 тайла света и +20% длительности фонаря.", "eff": {&"light_radius_add": 1.2, &"torch_duration_pct": 0.20}},
	&"m_u4_mana_flow": {"id": &"m_u4_mana_flow", "branch": &"magic", "kind": &"utility", "tier": 4, "req_lv": 10, "cost": 1, "req": [&"m_u3_deep_mp"], "name": "Живой поток", "desc": "+25% к регенерации MP вне боя.", "eff": {&"mp_regen_pct": 0.25}},
	&"m_u4_crystal_yield": {"id": &"m_u4_crystal_yield", "branch": &"magic", "kind": &"utility", "tier": 4, "req_lv": 10, "cost": 1, "req": [&"m_u3_dig_glow"], "name": "Резонанс кристалла", "desc": "+10% шанс доп. кристалла из узлов и dig_stone.", "eff": {&"crystal_bonus_chance": 0.10}},

	# Ярус 5 (ур. 14)
	&"m_c5_abyss_pierce": {"id": &"m_c5_abyss_pierce", "branch": &"magic", "kind": &"combat", "tier": 5, "req_lv": 14, "cost": 2, "req": [&"m_c4_arcane_power"], "name": "Пламя против Бездны", "desc": "+18% урона заклинаний по порождениям Бездны.", "eff": {&"abyss_dmg_pct": 0.18}},
	&"m_c5_spell_surge": {"id": &"m_c5_spell_surge", "branch": &"magic", "kind": &"combat", "tier": 5, "req_lv": 14, "cost": 2, "req": [&"m_c4_flame_wide"], "name": "Перегрузка печати", "desc": "+15% к урону магии и +10% крит магии.", "eff": {&"spell_dmg_pct": 0.15, &"spell_crit_chance": 0.10}},
	&"m_c5_aegis_thorns": {"id": &"m_c5_aegis_thorns", "branch": &"magic", "kind": &"combat", "tier": 5, "req_lv": 14, "cost": 2, "req": [&"m_c4_stun_arc"], "name": "Огненная Эгида", "desc": "+25% к прочности барьеров.", "eff": {&"shield_hp_pct": 0.25}},
	&"m_u5_astral_well": {"id": &"m_u5_astral_well", "branch": &"magic", "kind": &"utility", "tier": 5, "req_lv": 14, "cost": 2, "req": [&"m_u4_mana_flow"], "name": "Сосуд Печати III", "desc": "+30 к максимальной мане.", "eff": {&"max_mp": 30.0}},
	&"m_u5_seal_sight": {"id": &"m_u5_seal_sight", "branch": &"magic", "kind": &"utility", "tier": 5, "req_lv": 14, "cost": 2, "req": [&"m_u4_lantern_master"], "name": "Зрение глубин", "desc": "+1.5 тайла видимости в шахте и подсветка руды.", "eff": {&"light_radius_add": 1.5, &"scan_radius_add": 3.0}},
	&"m_u5_rift_walk": {"id": &"m_u5_rift_walk", "branch": &"magic", "kind": &"utility", "tier": 5, "req_lv": 14, "cost": 2, "req": [&"m_u4_mana_flow"], "name": "Шаг хранителя", "desc": "+8% к скорости передвижения.", "eff": {&"move_speed_pct": 0.08}},

	# Ярус 6 (ур. 18 — Мастерство)
	&"m_c6_archmage": {"id": &"m_c6_archmage", "branch": &"magic", "kind": &"combat", "tier": 6, "req_lv": 18, "cost": 2, "req": [&"m_c5_spell_surge", &"m_c5_abyss_pierce"], "name": "Наследник Марко", "desc": "+25% к урону заклинаний и −12% расхода MP.", "eff": {&"spell_dmg_pct": 0.25, &"mp_cost_reduce_pct": 0.12}},
	&"m_c6_echo_cast": {"id": &"m_c6_echo_cast", "branch": &"magic", "kind": &"combat", "tier": 6, "req_lv": 18, "cost": 2, "req": [&"m_c5_spell_surge"], "name": "Эхо заклинания", "desc": "−15% КД заклинаний и +10 урона горения/с.", "eff": {&"spell_cd_reduce_pct": 0.15, &"burn_dps": 10.0}},
	&"m_c6_seal_wrath": {"id": &"m_c6_seal_wrath", "branch": &"magic", "kind": &"combat", "tier": 6, "req_lv": 18, "cost": 2, "req": [&"m_c5_aegis_thorns"], "name": "Гнев Печати", "desc": "+8 ближнего урона и +15% пробивания брони.", "eff": {&"melee_dmg": 8.0, &"armor_pen_pct": 0.15}},
	&"m_u6_eternal_lamp": {"id": &"m_u6_eternal_lamp", "branch": &"magic", "kind": &"utility", "tier": 6, "req_lv": 18, "cost": 2, "req": [&"m_u5_seal_sight"], "name": "Негасимый свет", "desc": "+2 тайла света и +40% длительности всех источников.", "eff": {&"light_radius_add": 2.0, &"torch_duration_pct": 0.40}},
	&"m_u6_heart_of_seal": {"id": &"m_u6_heart_of_seal", "branch": &"magic", "kind": &"utility", "tier": 6, "req_lv": 18, "cost": 2, "req": [&"m_u5_astral_well"], "name": "Сердце Печати", "desc": "+40 к макс. MP и +35% к регенерации MP.", "eff": {&"max_mp": 40.0, &"mp_regen_pct": 0.35}},
	&"m_u6_master_gem": {"id": &"m_u6_master_gem", "branch": &"magic", "kind": &"utility", "tier": 6, "req_lv": 18, "cost": 2, "req": [&"m_u5_seal_sight", &"m_u5_rift_walk"], "name": "Мастер кристаллов", "desc": "+18% шанс доп. кристалла и +10% шанс золота.", "eff": {&"crystal_bonus_chance": 0.18, &"gold_ore_bonus_chance": 0.10}},

	# ======================== ВЕТКА 2: СВЯТОСТЬ (36) ========================
	# Ярус 1 (ур. 1)
	&"h_c1_vitality": {"id": &"h_c1_vitality", "branch": &"holiness", "kind": &"combat", "tier": 1, "req_lv": 1, "cost": 1, "req": [], "name": "Крепкий дух I", "desc": "+15 к максимальному HP.", "eff": {&"max_hp": 15.0}},
	&"h_c1_iron_skin": {"id": &"h_c1_iron_skin", "branch": &"holiness", "kind": &"combat", "tier": 1, "req_lv": 1, "cost": 1, "req": [], "name": "Стойкость стража I", "desc": "+2 к защите.", "eff": {&"def": 2.0}},
	&"h_c1_shield_hand": {"id": &"h_c1_shield_hand", "branch": &"holiness", "kind": &"combat", "tier": 1, "req_lv": 1, "cost": 1, "req": [], "name": "Твёрдый щит", "desc": "+2 к защите при ношении щита.", "eff": {&"shield_def": 2.0}},
	&"h_u1_herb_touch": {"id": &"h_u1_herb_touch", "branch": &"holiness", "kind": &"utility", "tier": 1, "req_lv": 1, "cost": 1, "req": [], "name": "Целебный отвар", "desc": "+12% к лечению зелий и еды.", "eff": {&"potion_heal_pct": 0.12}},
	&"h_u1_good_rest": {"id": &"h_u1_good_rest", "branch": &"holiness", "kind": &"utility", "tier": 1, "req_lv": 1, "cost": 1, "req": [], "name": "Мирный сон", "desc": "Сон дома даёт +15 временного HP на день.", "eff": {&"sleep_bonus_hp": 15.0}},
	&"h_u1_guild_favor": {"id": &"h_u1_guild_favor", "branch": &"holiness", "kind": &"utility", "tier": 1, "req_lv": 1, "cost": 1, "req": [], "name": "Добрая слава", "desc": "+8% к очкам гильдии за задания.", "eff": {&"gp_bonus_pct": 0.08}},

	# Ярус 2 (ур. 4)
	&"h_c2_ward_boost": {"id": &"h_c2_ward_boost", "branch": &"holiness", "kind": &"combat", "tier": 2, "req_lv": 4, "cost": 1, "req": [&"h_c1_iron_skin"], "name": "Светлый оберег", "desc": "+20% к прочности барьера Каменного оберега.", "eff": {&"shield_hp_pct": 0.20}},
	&"h_c2_undead_bane": {"id": &"h_c2_undead_bane", "branch": &"holiness", "kind": &"combat", "tier": 2, "req_lv": 4, "cost": 1, "req": [&"h_c1_vitality"], "name": "Покой рудокопам", "desc": "+15% урона по проклятым рудокопам.", "eff": {&"undead_dmg_pct": 0.15}},
	&"h_c2_armor_fit": {"id": &"h_c2_armor_fit", "branch": &"holiness", "kind": &"combat", "tier": 2, "req_lv": 4, "cost": 1, "req": [&"h_c1_shield_hand"], "name": "Подгонка лат", "desc": "+3 к защите и +10 к макс. HP.", "eff": {&"def": 3.0, &"max_hp": 10.0}},
	&"h_u2_stew_warmth": {"id": &"h_u2_stew_warmth", "branch": &"holiness", "kind": &"utility", "tier": 2, "req_lv": 4, "cost": 1, "req": [&"h_u1_herb_touch"], "name": "Сытная трапеза", "desc": "+25% к длительности баффов еды и зелий.", "eff": {&"food_buff_pct": 0.25}},
	&"h_u2_dark_courage": {"id": &"h_u2_dark_courage", "branch": &"holiness", "kind": &"utility", "tier": 2, "req_lv": 4, "cost": 1, "req": [&"h_u1_good_rest"], "name": "Смелость во мраке", "desc": "Ослабляет темноту шахты на 10%.", "eff": {&"darkness_resist": 0.10}},
	&"h_u2_gather_herb": {"id": &"h_u2_gather_herb", "branch": &"holiness", "kind": &"utility", "tier": 2, "req_lv": 4, "cost": 1, "req": [&"h_u1_herb_touch"], "name": "Дар лугов", "desc": "+15% шанс доп. травы при сборе.", "eff": {&"herb_berry_bonus_chance": 0.15}},

	# Ярус 3 (ур. 7)
	&"h_c3_fortitude": {"id": &"h_c3_fortitude", "branch": &"holiness", "kind": &"combat", "tier": 3, "req_lv": 7, "cost": 1, "req": [&"h_c2_armor_fit"], "name": "Крепкий дух II", "desc": "+25 к максимальному HP.", "eff": {&"max_hp": 25.0}},
	&"h_c3_holy_strike": {"id": &"h_c3_holy_strike", "branch": &"holiness", "kind": &"combat", "tier": 3, "req_lv": 7, "cost": 1, "req": [&"h_c2_undead_bane"], "name": "Чистый удар", "desc": "+5 к ближнему урону.", "eff": {&"melee_dmg": 5.0}},
	&"h_c3_ward_dur": {"id": &"h_c3_ward_dur", "branch": &"holiness", "kind": &"combat", "tier": 3, "req_lv": 7, "cost": 1, "req": [&"h_c2_ward_boost"], "name": "Стойкий щит веры", "desc": "+3 к защите и +15% к силе барьеров.", "eff": {&"def": 3.0, &"shield_hp_pct": 0.15}},
	&"h_u3_gather_berry": {"id": &"h_u3_gather_berry", "branch": &"holiness", "kind": &"utility", "tier": 3, "req_lv": 7, "cost": 1, "req": [&"h_u2_gather_herb"], "name": "Щедрость рощи", "desc": "+20% шанс доп. ягод и трав при сборе.", "eff": {&"herb_berry_bonus_chance": 0.20}},
	&"h_u3_honor_gp": {"id": &"h_u3_honor_gp", "branch": &"holiness", "kind": &"utility", "tier": 3, "req_lv": 7, "cost": 1, "req": [&"h_u2_dark_courage"], "name": "Клятва гильдии", "desc": "+12% к очкам гильдии и +5% к XP.", "eff": {&"gp_bonus_pct": 0.12, &"xp_bonus_pct": 0.05}},
	&"h_u3_home_blessing": {"id": &"h_u3_home_blessing", "branch": &"holiness", "kind": &"utility", "tier": 3, "req_lv": 7, "cost": 1, "req": [&"h_u2_dark_courage"], "name": "Очаг Осколья", "desc": "Сон дома даёт ещё +20 временного HP.", "eff": {&"sleep_bonus_hp": 20.0}},

	# Ярус 4 (ур. 10)
	&"h_c4_bulwark": {"id": &"h_c4_bulwark", "branch": &"holiness", "kind": &"combat", "tier": 4, "req_lv": 10, "cost": 1, "req": [&"h_c3_fortitude"], "name": "Живой бастион", "desc": "+4 к защите и +20 к макс. HP.", "eff": {&"def": 4.0, &"max_hp": 20.0}},
	&"h_c4_abyss_smite": {"id": &"h_c4_abyss_smite", "branch": &"holiness", "kind": &"combat", "tier": 4, "req_lv": 10, "cost": 1, "req": [&"h_c3_holy_strike"], "name": "Кара Бездны", "desc": "+18% урона по порождениям Бездны.", "eff": {&"abyss_dmg_pct": 0.18}},
	&"h_c4_sacred_vigor": {"id": &"h_c4_sacred_vigor", "branch": &"holiness", "kind": &"combat", "tier": 4, "req_lv": 10, "cost": 1, "req": [&"h_c3_ward_dur"], "name": "Обет стойкости", "desc": "+3% вампиризма от ближних атак.", "eff": {&"lifesteal_pct": 0.03}},
	&"h_u4_elixir_grace": {"id": &"h_u4_elixir_grace", "branch": &"holiness", "kind": &"utility", "tier": 4, "req_lv": 10, "cost": 1, "req": [&"h_u3_gather_berry"], "name": "Милость травницы", "desc": "+18% к силе всех лечебных зелий.", "eff": {&"potion_heal_pct": 0.18}},
	&"h_u4_deep_calm": {"id": &"h_u4_deep_calm", "branch": &"holiness", "kind": &"utility", "tier": 4, "req_lv": 10, "cost": 1, "req": [&"h_u3_home_blessing"], "name": "Свет внутри", "desc": "Ослабляет темноту шахт на 15% и +1 тайл света.", "eff": {&"darkness_resist": 0.15, &"light_radius_add": 1.0}},
	&"h_u4_pilgrim_pace": {"id": &"h_u4_pilgrim_pace", "branch": &"holiness", "kind": &"utility", "tier": 4, "req_lv": 10, "cost": 1, "req": [&"h_u3_honor_gp"], "name": "Шаг паломника", "desc": "+6% к скорости ходьбы и −5% цены у торговцев.", "eff": {&"move_speed_pct": 0.06, &"buy_discount_pct": 0.05}},

	# Ярус 5 (ур. 14)
	&"h_c5_aegis_wall": {"id": &"h_c5_aegis_wall", "branch": &"holiness", "kind": &"combat", "tier": 5, "req_lv": 14, "cost": 2, "req": [&"h_c4_bulwark"], "name": "Несокрушимая Эгида", "desc": "+30% к прочности барьеров и +5 к защите.", "eff": {&"shield_hp_pct": 0.30, &"def": 5.0}},
	&"h_c5_purity_leech": {"id": &"h_c5_purity_leech", "branch": &"holiness", "kind": &"combat", "tier": 5, "req_lv": 14, "cost": 2, "req": [&"h_c4_abyss_smite"], "name": "Очищающий клинок", "desc": "+20% урона по Бездне и +4% вампиризма.", "eff": {&"undead_dmg_pct": 0.20, &"abyss_dmg_pct": 0.20, &"lifesteal_pct": 0.04}},
	&"h_c5_titan_blood": {"id": &"h_c5_titan_blood", "branch": &"holiness", "kind": &"combat", "tier": 5, "req_lv": 14, "cost": 2, "req": [&"h_c4_sacred_vigor"], "name": "Крепкий дух III", "desc": "+45 к максимальному HP.", "eff": {&"max_hp": 45.0}},
	&"h_u5_sanctuary_bed": {"id": &"h_u5_sanctuary_bed", "branch": &"holiness", "kind": &"utility", "tier": 5, "req_lv": 14, "cost": 2, "req": [&"h_u4_deep_calm"], "name": "Благословенный кров", "desc": "Сон дома даёт +35 временного HP и +15 MP.", "eff": {&"sleep_bonus_hp": 35.0, &"max_mp": 15.0}},
	&"h_u5_anna_blessing": {"id": &"h_u5_anna_blessing", "branch": &"holiness", "kind": &"utility", "tier": 5, "req_lv": 14, "cost": 2, "req": [&"h_u4_elixir_grace"], "name": "Чистая алхимия", "desc": "+25% к лечению зелий и +25% к длительности еды.", "eff": {&"potion_heal_pct": 0.25, &"food_buff_pct": 0.25}},
	&"h_u5_guild_pillar": {"id": &"h_u5_guild_pillar", "branch": &"holiness", "kind": &"utility", "tier": 5, "req_lv": 14, "cost": 2, "req": [&"h_u4_pilgrim_pace"], "name": "Опора Осколья", "desc": "+15% к очкам гильдии и +8% к выкупу.", "eff": {&"gp_bonus_pct": 0.15, &"sell_bonus_pct": 0.08}},

	# Ярус 6 (ур. 18 — Мастерство)
	&"h_c6_last_vow": {"id": &"h_c6_last_vow", "branch": &"holiness", "kind": &"combat", "tier": 6, "req_lv": 18, "cost": 2, "req": [&"h_c5_titan_blood"], "name": "Несгибаемый обет", "desc": "+30 к макс. HP и +5 к защите: обет стража держит Антонио в строю до конца.", "eff": {&"max_hp": 30.0, &"def": 5.0}},
	&"h_c6_paladin_seal": {"id": &"h_c6_paladin_seal", "branch": &"holiness", "kind": &"combat", "tier": 6, "req_lv": 18, "cost": 2, "req": [&"h_c5_aegis_wall", &"h_c5_purity_leech"], "name": "Паладин Печати", "desc": "+8 к защите, +8 к урону, +35% прочности барьеров.", "eff": {&"def": 8.0, &"melee_dmg": 8.0, &"shield_hp_pct": 0.35}},
	&"h_c6_reaper_bane": {"id": &"h_c6_reaper_bane", "branch": &"holiness", "kind": &"combat", "tier": 6, "req_lv": 18, "cost": 2, "req": [&"h_c5_purity_leech"], "name": "Бич Жнеца", "desc": "+25% урона по Бездне и боссу.", "eff": {&"abyss_dmg_pct": 0.25, &"boss_dmg_pct": 0.15}},
	&"h_u6_living_light": {"id": &"h_u6_living_light", "branch": &"holiness", "kind": &"utility", "tier": 6, "req_lv": 18, "cost": 2, "req": [&"h_u5_sanctuary_bed"], "name": "Живой маяк", "desc": "Ослабляет темноту на 25% и +1.5 тайла света.", "eff": {&"darkness_resist": 0.25, &"light_radius_add": 1.5}},
	&"h_u6_panacea": {"id": &"h_u6_panacea", "branch": &"holiness", "kind": &"utility", "tier": 6, "req_lv": 18, "cost": 2, "req": [&"h_u5_anna_blessing"], "name": "Живая вода", "desc": "+35% к лечению и 20% шанс не потратить зелье.", "eff": {&"potion_heal_pct": 0.35, &"potion_save_chance": 0.20}},
	&"h_u6_hero_oskolye": {"id": &"h_u6_hero_oskolye", "branch": &"holiness", "kind": &"utility", "tier": 6, "req_lv": 18, "cost": 2, "req": [&"h_u5_guild_pillar", &"h_u5_anna_blessing"], "name": "Заступник Осколья", "desc": "+20% к GP, −10% цены у торговцев, +25% трав/ягод.", "eff": {&"gp_bonus_pct": 0.20, &"buy_discount_pct": 0.10, &"herb_berry_bonus_chance": 0.25}},

	# ======================== ВЕТКА 3: ИНТЕЛЛЕКТ (36) ========================
	# Ярус 1 (ур. 1)
	&"i_c1_keen_eye": {"id": &"i_c1_keen_eye", "branch": &"intellect", "kind": &"combat", "tier": 1, "req_lv": 1, "cost": 1, "req": [], "name": "Зоркий взгляд", "desc": "+4% к шансу критического удара.", "eff": {&"crit_chance": 0.04}},
	&"i_c1_quick_hand": {"id": &"i_c1_quick_hand", "branch": &"intellect", "kind": &"combat", "tier": 1, "req_lv": 1, "cost": 1, "req": [], "name": "Быстрая рука", "desc": "+6% к скорости атаки.", "eff": {&"attack_speed_pct": 0.06}},
	&"i_c1_beast_lore": {"id": &"i_c1_beast_lore", "branch": &"intellect", "kind": &"combat", "tier": 1, "req_lv": 1, "cost": 1, "req": [], "name": "Повадки зверя", "desc": "+12% урона по животным (гончие, ползуны, сталкеры).", "eff": {&"beast_dmg_pct": 0.12}},
	&"i_u1_skin_clean": {"id": &"i_u1_skin_clean", "branch": &"intellect", "kind": &"utility", "tier": 1, "req_lv": 1, "cost": 1, "req": [], "name": "Чистый разрез", "desc": "+15% к шансу доп. шкуры при освежевании.", "eff": {&"skinning_bonus_pct": 0.15}},
	&"i_u1_wood_stone": {"id": &"i_u1_wood_stone", "branch": &"intellect", "kind": &"utility", "tier": 1, "req_lv": 1, "cost": 1, "req": [], "name": "Точный замах", "desc": "+15% шанс доп. дерева и камня при добыче.", "eff": {&"wood_stone_bonus_chance": 0.15}},
	&"i_u1_haggle_sell": {"id": &"i_u1_haggle_sell", "branch": &"intellect", "kind": &"utility", "tier": 1, "req_lv": 1, "cost": 1, "req": [], "name": "Оценка товара", "desc": "+6% к цене выкупа у всех торговцев.", "eff": {&"sell_bonus_pct": 0.06}},

	# Ярус 2 (ур. 4)
	&"i_c2_crit_edge": {"id": &"i_c2_crit_edge", "branch": &"intellect", "kind": &"combat", "tier": 2, "req_lv": 4, "cost": 1, "req": [&"i_c1_keen_eye"], "name": "Точка удара", "desc": "+0.15 к множителю критического урона.", "eff": {&"crit_mult": 0.15}},
	&"i_c2_pulse_ext": {"id": &"i_c2_pulse_ext", "branch": &"intellect", "kind": &"combat", "tier": 2, "req_lv": 4, "cost": 1, "req": [&"i_c1_beast_lore"], "name": "Глаз следопыта", "desc": "+5% к шансу крита и +2 тайла Зову следопыта.", "eff": {&"crit_chance": 0.05, &"scan_radius_add": 2.0}},
	&"i_c2_xp_study": {"id": &"i_c2_xp_study", "branch": &"intellect", "kind": &"combat", "tier": 2, "req_lv": 4, "cost": 1, "req": [&"i_c1_quick_hand"], "name": "Полевые заметки", "desc": "+12% к получаемому опыту за монстров и квесты.", "eff": {&"xp_bonus_pct": 0.12}},
	&"i_u2_dig_speed": {"id": &"i_u2_dig_speed", "branch": &"intellect", "kind": &"utility", "tier": 2, "req_lv": 4, "cost": 1, "req": [&"i_u1_wood_stone"], "name": "Поиск трещин", "desc": "−1 удар киркой по dig_stone и узлам (мин. 1).", "eff": {&"dig_hits_reduce": 1.0}},
	&"i_u2_haggle_buy": {"id": &"i_u2_haggle_buy", "branch": &"intellect", "kind": &"utility", "tier": 2, "req_lv": 4, "cost": 1, "req": [&"i_u1_haggle_sell"], "name": "Умелый торг", "desc": "−6% к ценам покупки в лавках Осколья.", "eff": {&"buy_discount_pct": 0.06}},
	&"i_u2_meat_cut": {"id": &"i_u2_meat_cut", "branch": &"intellect", "kind": &"utility", "tier": 2, "req_lv": 4, "cost": 1, "req": [&"i_u1_skin_clean"], "name": "Ремесло егеря", "desc": "+15% к добыче мяса и желез при освежевании.", "eff": {&"skinning_bonus_pct": 0.15}},

	# Ярус 3 (ур. 7)
	&"i_c3_golem_crack": {"id": &"i_c3_golem_crack", "branch": &"intellect", "kind": &"combat", "tier": 3, "req_lv": 7, "cost": 1, "req": [&"i_c2_crit_edge"], "name": "Слабый шов", "desc": "+15% урона по големам и +10% пробивания брони.", "eff": {&"golem_dmg_pct": 0.15, &"armor_pen_pct": 0.10}},
	&"i_c3_tempo": {"id": &"i_c3_tempo", "branch": &"intellect", "kind": &"combat", "tier": 3, "req_lv": 7, "cost": 1, "req": [&"i_c2_crit_edge"], "name": "Темп схватки", "desc": "+8% к скорости атаки и +3 к ближнему урону.", "eff": {&"attack_speed_pct": 0.08, &"melee_dmg": 3.0}},
	&"i_c3_tactician": {"id": &"i_c3_tactician", "branch": &"intellect", "kind": &"combat", "tier": 3, "req_lv": 7, "cost": 1, "req": [&"i_c2_pulse_ext"], "name": "Холодный расчёт", "desc": "−10% к перезарядке всех заклинаний.", "eff": {&"spell_cd_reduce_pct": 0.10}},
	&"i_u3_ore_eye": {"id": &"i_u3_ore_eye", "branch": &"intellect", "kind": &"utility", "tier": 3, "req_lv": 7, "cost": 1, "req": [&"i_u2_dig_speed"], "name": "Глаз рудознатца", "desc": "+8% к шансу попутной руды из dig_stone и узлов.", "eff": {&"ore_chance_add": 0.08}},
	&"i_u3_home_economy": {"id": &"i_u3_home_economy", "branch": &"intellect", "kind": &"utility", "tier": 3, "req_lv": 7, "cost": 1, "req": [&"i_u2_haggle_buy"], "name": "Бережливый верстак", "desc": "12% шанс вернуть половину сырья при крафте.", "eff": {&"craft_save_chance": 0.12}},
	&"i_u3_trade_quota": {"id": &"i_u3_trade_quota", "branch": &"intellect", "kind": &"utility", "tier": 3, "req_lv": 7, "cost": 1, "req": [&"i_u2_haggle_buy"], "name": "Договор на сбыт", "desc": "+4 шт. к дневному лимиту выкупа у всех торговцев.", "eff": {&"buyback_limit_add": 4.0}},

	# Ярус 4 (ур. 10)
	&"i_c4_lethal_blow": {"id": &"i_c4_lethal_blow", "branch": &"intellect", "kind": &"combat", "tier": 4, "req_lv": 10, "cost": 1, "req": [&"i_c3_golem_crack"], "name": "Смертельная точность", "desc": "+6% шанс крита и +0.20 к множителю крита.", "eff": {&"crit_chance": 0.06, &"crit_mult": 0.20}},
	&"i_c4_spell_tactics": {"id": &"i_c4_spell_tactics", "branch": &"intellect", "kind": &"combat", "tier": 4, "req_lv": 10, "cost": 1, "req": [&"i_c3_tactician"], "name": "Боевой расчёт", "desc": "+10% к урону магии и −6% расхода MP.", "eff": {&"spell_dmg_pct": 0.10, &"mp_cost_reduce_pct": 0.06}},
	&"i_c4_flurry": {"id": &"i_c4_flurry", "branch": &"intellect", "kind": &"combat", "tier": 4, "req_lv": 10, "cost": 1, "req": [&"i_c3_tempo"], "name": "Серия выпадов", "desc": "+10% к скорости атаки и +4 к ближнему урону.", "eff": {&"attack_speed_pct": 0.10, &"melee_dmg": 4.0}},
	&"i_u4_trophy_cut": {"id": &"i_u4_trophy_cut", "branch": &"intellect", "kind": &"utility", "tier": 4, "req_lv": 10, "cost": 1, "req": [&"i_u3_home_economy"], "name": "Сборщик трофеев", "desc": "+15% к шансу редких трофеев (клык, коготь, ядро).", "eff": {&"trophy_bonus_chance": 0.15}},
	&"i_u4_deep_miner": {"id": &"i_u4_deep_miner", "branch": &"intellect", "kind": &"utility", "tier": 4, "req_lv": 10, "cost": 1, "req": [&"i_u3_ore_eye"], "name": "Глубинный проходчик", "desc": "+12% к шансу руды и −1 удар по dig_stone.", "eff": {&"ore_chance_add": 0.12, &"dig_hits_reduce": 1.0}},
	&"i_u4_merchant_trust": {"id": &"i_u4_merchant_trust", "branch": &"intellect", "kind": &"utility", "tier": 4, "req_lv": 10, "cost": 1, "req": [&"i_u3_trade_quota"], "name": "Доверие купцов", "desc": "+8% к выкупу и −6% к ценам в лавках.", "eff": {&"sell_bonus_pct": 0.08, &"buy_discount_pct": 0.06}},

	# Ярус 5 (ур. 14)
	&"i_c5_boss_study": {"id": &"i_c5_boss_study", "branch": &"intellect", "kind": &"combat", "tier": 5, "req_lv": 14, "cost": 2, "req": [&"i_c4_lethal_blow"], "name": "Разбор Разлома", "desc": "+20% урона по боссу и +15% пробивания брони.", "eff": {&"boss_dmg_pct": 0.20, &"armor_pen_pct": 0.15}},
	&"i_c5_battle_mind": {"id": &"i_c5_battle_mind", "branch": &"intellect", "kind": &"combat", "tier": 5, "req_lv": 14, "cost": 2, "req": [&"i_c4_spell_tactics"], "name": "Ясный ум", "desc": "+18% к XP и −12% к КД заклинаний.", "eff": {&"xp_bonus_pct": 0.18, &"spell_cd_reduce_pct": 0.12}},
	&"i_c5_master_blade": {"id": &"i_c5_master_blade", "branch": &"intellect", "kind": &"combat", "tier": 5, "req_lv": 14, "cost": 2, "req": [&"i_c4_flurry"], "name": "Фехтовальщик", "desc": "+8 к ближнему урону и +8% шанс крита.", "eff": {&"melee_dmg": 8.0, &"crit_chance": 0.08}},
	&"i_u5_gold_vein": {"id": &"i_u5_gold_vein", "branch": &"intellect", "kind": &"utility", "tier": 5, "req_lv": 14, "cost": 2, "req": [&"i_u4_deep_miner"], "name": "Золотая жила", "desc": "+15% шанс доп. золотой руды на ур. 3–5 и в Бездне.", "eff": {&"gold_ore_bonus_chance": 0.15}},
	&"i_u5_master_craft": {"id": &"i_u5_master_craft", "branch": &"intellect", "kind": &"utility", "tier": 5, "req_lv": 14, "cost": 2, "req": [&"i_u4_trophy_cut"], "name": "Безотходное дело", "desc": "+18% шанс сэкономить сырьё при крафте.", "eff": {&"craft_save_chance": 0.18}},
	&"i_u5_guild_broker": {"id": &"i_u5_guild_broker", "branch": &"intellect", "kind": &"utility", "tier": 5, "req_lv": 14, "cost": 2, "req": [&"i_u4_merchant_trust"], "name": "Купеческий пай", "desc": "+6 шт. к дневному лимиту выкупа и +10% к выкупу.", "eff": {&"buyback_limit_add": 6.0, &"sell_bonus_pct": 0.10}},

	# Ярус 6 (ур. 18 — Мастерство)
	&"i_c6_grand_tactician": {"id": &"i_c6_grand_tactician", "branch": &"intellect", "kind": &"combat", "tier": 6, "req_lv": 18, "cost": 2, "req": [&"i_c5_boss_study", &"i_c5_battle_mind"], "name": "Стратег гильдии", "desc": "+10% крит, +0.30 множитель крита, +15% по боссу.", "eff": {&"crit_chance": 0.10, &"crit_mult": 0.30, &"boss_dmg_pct": 0.15}},
	&"i_c6_executioner": {"id": &"i_c6_executioner", "branch": &"intellect", "kind": &"combat", "tier": 6, "req_lv": 18, "cost": 2, "req": [&"i_c5_master_blade"], "name": "Безупречный клинок", "desc": "+12 ближнего урона и +12% скорости атаки.", "eff": {&"melee_dmg": 12.0, &"attack_speed_pct": 0.12}},
	&"i_c6_sage_war": {"id": &"i_c6_sage_war", "branch": &"intellect", "kind": &"combat", "tier": 6, "req_lv": 18, "cost": 2, "req": [&"i_c5_battle_mind"], "name": "Мудрость боя", "desc": "+15% к урону магии, −10% КД и +20% к XP.", "eff": {&"spell_dmg_pct": 0.15, &"spell_cd_reduce_pct": 0.10, &"xp_bonus_pct": 0.20}},
	&"i_u6_master_hunter": {"id": &"i_u6_master_hunter", "branch": &"intellect", "kind": &"utility", "tier": 6, "req_lv": 18, "cost": 2, "req": [&"i_u5_master_craft"], "name": "Великий егерь", "desc": "+30% освежевание и +20% редкие трофеи.", "eff": {&"skinning_bonus_pct": 0.30, &"trophy_bonus_chance": 0.20}},
	&"i_u6_geologist": {"id": &"i_u6_geologist", "branch": &"intellect", "kind": &"utility", "tier": 6, "req_lv": 18, "cost": 2, "req": [&"i_u5_gold_vein"], "name": "Мастер недр", "desc": "+20% руда, +20% золото, +15% кристаллы.", "eff": {&"ore_chance_add": 0.20, &"gold_ore_bonus_chance": 0.20, &"crystal_bonus_chance": 0.15}},
	&"i_u6_tycoon": {"id": &"i_u6_tycoon", "branch": &"intellect", "kind": &"utility", "tier": 6, "req_lv": 18, "cost": 2, "req": [&"i_u5_guild_broker", &"i_u5_master_craft"], "name": "Хозяин рынка", "desc": "+15% выкуп, −10% цены, +10 к лимиту выкупа.", "eff": {&"sell_bonus_pct": 0.15, &"buy_discount_pct": 0.10, &"buyback_limit_add": 10.0}},
}