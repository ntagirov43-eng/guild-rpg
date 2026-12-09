# Часть 1 из 3 — Поиск и исправление багов (текст прислан пользователем 2026-12-06 21:57, источник — внешний ИИ, сверка с BRIEF v3a52f3)

Ниже — все реальные баги, рассинхронизации с BRIEF v3a52f3 / WORLD_COORDS.md и узкие места в ранее написанных скриптах, с точными правками (код — полными блоками там, где исправляется логика).

## 1. Найденные баги и критические расхождения

* Баг в mining.gd: удвоение счёта дней при day_started(day) и рассинхрон с TimeSystem.
  В _on_day_started(day) стояло _current_day = maxi(_current_day + 1, day). Если TimeSystem.new_day шлёт номер дня с 1 или 0 (или day_started вызывается дважды при загрузке), счётчик дней может прыгнуть или отстать от TimeSystem.get_day(). Должно быть прямое принятие maxi(1, day) при штатном сигнале дня и защита от повторного вызова за тот же день.
* Баг в mining.gd: потеря прогресса недокопанных dig_stone и deposit_hits при сохранении/загрузке.
  save_data() сохранял только сломанные dig_stone и истощённые месторождения, но сбрасывал частичные удары (_dig_stone_hits, _deposit_hits) и не возвращал max_hits / hits_left на UI при переходе в зону.
* Баг в mining.gd: при возврате на верхний уровень шахты (портал (47, 71)) нет защиты от случайного зажатия в dig_stone или на точке спавна.
  На mine_depths (47, 5..7) стоит dig_stone слоя 2; если игрок пробивает этот завал и спускается на mine_depth_3, при подъёме обратно (47, 2) свободен, но на mine_depth_3 при подъёме с mine_depth_4 (47, 6..7) занят dig_stone — при выходе из mine_depth_4 по portal_mine_depth_3 (47, 71) герой попадает в (47, 69), но при обратном проходе нужно проверять, что клетка прибытия и соседние клетки никогда не блокируются объектами.
* Баг в spells.gd: конфликт перезарядки с бонусом spell_cd_reduce_pct из древа навыков и блокировка снятия заклинания.
  В spells.gd ещё не был подключён пересчёт cooldown и mp_cost через skill_bonuses_changed(bonuses) из skill_tree.gd (навыки m_c1_focus, m_c2_mp_save, m_c3_cd_cut, i_c3_tactician, i_c4_spell_tactics, i_c5_battle_mind, i_c6_sage_war оставались в словаре бонусов, но не применялись к касту).
  Также при смене слота spell_equip_requested(slot_index, &"") очистка слота работала, но если игрок открывал меню не из house_interior, отказ шёл в spell_cast_rejected, а не в отдельный сигнал spell_equip_rejected, что могло сбить индикатор заклинаний в HUD.
* Баг в skinning.gd: при освежевании не учитывается skinning_bonus_pct и trophy_bonus_chance из древа навыков.
  Навыки ветки Интеллекта (i_u1_skin_clean, i_u2_meat_cut, i_u4_trophy_cut, i_u6_master_hunter) добавляют проценты к шансам шкуры, мяса/желез и редких трофеев (hound_fang, stalker_claw), но _roll_skin_loot() игнорировал _bonuses.
* Баг в merchants.gd: не применяются бонусы торга из древа навыков (sell_bonus_pct, buy_discount_pct, buyback_limit_add) и ломается совместимость с BRIEF v3a52f3 по выкупу.
  В паспорте у каждого жителя были свои персональные лимиты выкупа на конкретные предметы (например, у Марты crystal лимит 3/день, gold_ore 2/день; у Эдварда gold_ore:30/3), а в merchants.gd общий дневной лимит на торговца не учитывал buyback_limit_add из древа навыков и не отдавал buy_discount_pct при покупке.
* Баг в rpg_menu.gd и skill_tree.gd: проверка ClassDB.class_exists(&"SkillTreeData") всегда false для скриптов без class_name в ClassDB / при порядке загрузки.
  В Godot пользовательские class_name скрипты доступны по имени класса напрямую, а ClassDB.class_exists(&"SkillTreeData") проверяет только движковые/зарегистрированные классы C++, из-за чего в некоторых сборках могло срабатывать ложное ветвление.
  Кроме того, в rpg_menu.gd при перерисовке списка навыков в _render_skill_tree() не сохранялась позиция прокрутки ScrollContainer, и при клике на каждый навык список пересобирался с нуля.
* Баг в карте (ROAD_RECTS / DEPOSITS):
  В village в ROAD_RECTS была строка {"tile": "dirt", "x1": 33, "y1": 19, "x2": 35, "y2": 19} — точечный «островок» в 1 клетку ширины и 3 длины вместо связной полосы от дороги (27..45, 20..22) к крыльцу Бориса (34, 18). Лучше сделать полноценный проход {"tile": "dirt", "x1": 33, "y1": 19, "x2": 35, "y2": 20}.
  В DEPOSITS для mine рудные узлы ore_rock на (11..13, 49) и crystal_node на (12, 9) стоят на стенах карманов, но у crystal_node (12, 9) ортогонально соседняя клетка пола — (12, 10) (входит в 11,10-25,22), а у ore_rock (11..13, 49) соседние клетки пола — (11..13, 50) (входят в 11,50-25,62). Однако в mine_depth_5 золотые узлы на (45, 5), (47, 5), (49, 5) стоят над полом 38,6-56,15: для (45, 5) и (49, 5) соседняя клетка пола по Y ((45, 6) и (49, 6)) есть, но для (47, 5) клетка (47, 6) тоже пол — всё корректно; а вот для gold_ore_node на mine_depth_3 (92, 25) пол 87,20-91,30 примыкает слева по X ((91, 25)), что валидно, но ближе к правому краю зоны (x=95). Надёжнее поставить этот кластер на (90, 24..26) со стеной в 92,24..26 и полом до 91,20..28.

## 2. Исправленные участки кода — исправленный spells.gd

(Полный текст файла spells.gd из сообщения пользователя — см. ниже в этом файле после строки ===SPELLS_GD===. Ключевые свойства редакции: class_name SpellSystem; SPELLS словарь из 6 заклинаний; подключение бонусов древа через skill_bonuses_changed: max_mp, mp_regen_pct, mp_cost_reduce_pct, spell_cd_reduce_pct, spell_dmg_pct, spell_crit_chance, burn_dps, armor_pen_pct, golem_dmg_pct, abyss_dmg_pct, spell_range_add, stun_bonus_sec, seal_light_dur_pct, light_radius_add, shield_hp_pct, scan_radius_add; сигналы шины в редакции: spell_cast_requested, spell_unlock_requested, spell_equip_requested, player_level_changed, guild_rank_changed, skill_bonuses_changed, player_slept, combat_state_changed, zone_changed; испускает spell_cast_rejected, spell_slots_changed, mana_changed, spell_cast_started, spell_effect_triggered, spell_unlocked. SPELLBOOK_ZONE = house_interior.)

===SPELLS_GD===
