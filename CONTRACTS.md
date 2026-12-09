# CONTRACTS.md — «Гильдия авантюристов» (Godot 4.7.2)
# Единый реестр контрактов архитектуры. Только живой код; источник — файл:строка.
# Сгенерировано автоматически: python3 tools/gen_contracts.py. Руками не править.
# BRIEF v42e236 (2026-12-09); детали — BRIEF.md; живой код главнее паспорта.

## 1. CanvasLayer: кто на каком слое (больше число — выше)
# -100  interior_backdrop (scripts/interior_backdrop.gd:74)
#    1  hud (scripts/hud.gd:1)
#    1  prayer (scripts/prayer.gd:283)
#   10  station_window (scripts/station_window.gd:73)
#   10  title_layer (scripts/main.gd:948)
#   18  glossy_hud_theme (scripts/glossy_hud_theme.gd:109)
#   50  rpg_menu (scripts/rpg_menu.gd:140)
#   50  trade_window (claude/trade_window_claude.gd:37)
#   55  board_layer (scripts/main.gd:4390)
#   55  quest_board (claude/quest_board_claude.gd) — Control, слой родителя
#   60  dialog_window2 (claude/dialog_window2_claude.gd:23)
#   60  inv_layer (scripts/main.gd:3852)
#   60  inventory_screen (scripts/inventory_screen.gd) — Control, слой родителя
#   62  maiden_chat_window (scripts/maidens_ai/maiden_chat_window.gd:12)
#   65  dialog_window (claude/dialog_window_claude.gd) — Control, слой родителя
#   65  hud.dlg_layer (scripts/hud.gd:377)
#  128  pause_menu (claude/game_pause.gd:17)
#  160  sleep_cutscene (scripts/sleep_cutscene.gd:156)
#  200  game_over_layer (scripts/main.gd:4074)
# ВНИМАНИЕ: слои заняты дважды — 1: hud, prayer; 10: station_window, title_layer; 50: rpg_menu, trade_window; 60: dialog_window2, inv_layer; порядок внутри одного слоя решает дерево сцены.

## 2. Пауза: GamePause (claude/game_pause.gd) — координатор паузы (get_tree().paused); прямой доступ вне него — см. линте §5
# push_window(name, node=null): дедупликация (повторный push поднимает окно наверх);
#   пауза-меню (&"pause_menu") всегда выше окон. С node — авто-pop при tree_exiting (_watch).
# pop_window(name): повторный/лишний вызов безопасен. is_blocked() — есть ли окна в стеке.
# open_menu()/close_menu()/toggle_menu()/is_menu_open(); сигнал window_close_requested(name).
# КТО PUSHИТ (имя окна): dialog (claude/dialog_window2_claude.gd:143; pop: да); dialog_window (claude/dialog_window_claude.gd:80; pop: да); enchant (scripts/hud.gd:629 (StringName(mode)); pop: да); inventory (scripts/inventory_screen.gd:139; pop: да); maiden_chat (scripts/maidens_ai/maiden_chat_window.gd:269; pop: да); npc (scripts/hud.gd:629 (StringName(mode)); pop: да); pause_menu (claude/game_pause.gd:133; pop: да); profile (scripts/hud.gd:629 (StringName(mode)); pop: да); quest_board (claude/quest_board_claude.gd:91; pop: да); rpg_menu (scripts/main.gd:1313; pop: да); sleep_cutscene (scripts/sleep_cutscene.gd:195; pop: да); station_window (scripts/station_window.gd:139; pop: да); trade (claude/trade_window_claude.gd:203; pop: да)
# back_closes_top_window=false (дефолт); ставит в true: никто
# На window_close_requested подписаны: claude/dialog_window2_claude.gd:104, claude/dialog_window_claude.gd:42, claude/trade_window_claude.gd:175, scripts/maidens_ai/maiden_chat_window.gd:42

## 3. Сейвы user://
# guild_rpg_save.json, v6 (scripts/main.gd). Ключи get_save_data и save_data() по системам; живой путь записи — только через Events.save_collect (координатор Saves, tmp+rename).
# main.get_save_data (scripts/main.gd): version, zone, spawn_cell, inventory, gold, player_level, player_xp, player_xp_next, player_hp, game_day, time, zone_state, guild, story, achievements, upgrades, catalog_upgrades, enchant, economy{buyback_used,shop_bought,donations}, merchants, skill_tree, completed_quest_ids, respawn_zone, respawn_cell
# Inventory (claude/inventory_system_claude.gd): version, resources, gear, equipped
# GuildSystem (gemini/guild_system_gemini.gd): guild_points, current_rank, current_day, active_quests, completed_history
# StoryQuests (claude/story_quest_system_claude.gd): version, completed, side_completed, unlocked, active, step, progress, pending_items
# Achievements (claude/achievement_system_claude.gd): unlocked, total_kills, kills_by_monster, total_gathered, gathered_by_item, board_quests_completed, max_level, total_gold_earned, visited_world_zones, deaths
# ZoneState (claude/zone_state_claude.gd): zones
# TimeSystem (claude/time_system_claude.gd): day, hour, minute
# Spells (scripts/spells.gd): unlocked, slots, current_mp, max_mp
# SkillTree (scripts/skill_tree.gd): available_sp, total_sp, highest_level_awarded, highest_rank_awarded, learned
# Skinning (scripts/skinning.gd): corpses, next_corpse_id
# Mining (scripts/mining.gd): broken_dig, depleted, depleted_day, dig_progress, deposit_progress
# TreeChopping (scripts/tree_chopping.gd): current_day, felled_trees
# SocialVillageLife (scripts/social_village_life.gd): trust, gifted_day, favor_day, npc_social
# MaidensGiftSystem (scripts/maidens_gift_system.gd): affection, gifts_today
# Merchants (scripts/merchants.gd): daily_buyback_used, daily_stock_bought
# ForestMaidens (scripts/forest_maidens.gd): met, trust, chat_idx, gifted_day, blessed_day, activity_day
# WeaponOilMagic (scripts/weapon_oil_magic_system.gd): oil, oil_left, elixirs
# MineOverhaul (scripts/mine_overhaul_system.gd): save_data() нет
# Progress (scripts/progress.gd): level, xp, hp
# bucket save_collect: achievements, catalog_upgrades, completed_quest_ids, economy, enchant, forest_maidens, game_day, gold, guild, inventory, maidens_gifts, merchants, mine_deep_depleted, mining, oil_magic, player_hp, player_level, player_xp, player_xp_next, respawn_cell, respawn_zone, rich_veins_depleted, skill_tree, skinning, social_village, spawn_cell, spells, story, time, tree_chopping, upgrades, zone, zone_state
# MaidenLLM.save_config (scripts/maidens_ai/maiden_llm.gd): enabled, api_key, base_url, model
# MaidenMemory ai_memory.json (scripts/maidens_ai/maiden_memory.gd): player{name,level,rank,story_step,last_prayer_day,boss_kills}, maidens{id:{trust,met_day,last_talk_day,facts,chat,pending_suggestion,offended_day,last_mood,gifts_received,shared_day}}
# Crafting (claude/crafting_system_claude.gd): save_data() нет — крафт/баффы не персистятся.
# ai_memory.json (scripts/maidens_ai/maiden_memory.gd) — см. MaidenMemory выше; ai_llm_config.json (scripts/maidens_ai/maiden_llm.gd) — save_config: enabled, api_key, base_url, model.

## 4. Сигналы (scripts/events.gd — шина; кто объявляет → кто реагирует)
# Всего сигналов шины: 134. Детально — сигналы LLM/дев:
# llm_config_save_requested: эмитит scripts/rpg_menu.gd:765 → подписаны scripts/forest_maidens.gd:480
# llm_config_requested: эмитит scripts/rpg_menu.gd:186, scripts/rpg_menu.gd:316, scripts/rpg_menu.gd:911 → подписаны scripts/forest_maidens.gd:481
# llm_config_loaded: эмитит scripts/forest_maidens.gd:783 → подписаны scripts/rpg_menu.gd:822
# llm_config_saved: эмитит scripts/forest_maidens.gd:773, scripts/forest_maidens.gd:779 → подписаны scripts/rpg_menu.gd:823
# maiden_suggestion_offered: эмитит scripts/forest_maidens.gd:588 → подписаны —
# maiden_suggestion_accepted: эмитит scripts/maidens_ai/maiden_chat_window.gd:200 → подписаны scripts/forest_maidens.gd:482
# maiden_suggestion_declined: эмитит scripts/maidens_ai/maiden_chat_window.gd:212 → подписаны scripts/forest_maidens.gd:483
# maiden_hit_requested: эмитит scripts/player.gd:603 → подписаны scripts/forest_maidens.gd:484
# Все сигналы шины: new_game_started, zone_changed, zone_transition_requested, zone_transition_approved, zone_transition_blocked, npc_interaction_started, npc_interaction_ended, gold_change_requested, gold_changed, monster_killed, hero_hp_changed, player_hp_changed, hero_died, hero_damaged, monster_damaged, status_applied, boss_phase_changed, stamina_changed, xp_gained, hero_leveled_up, gather_requested, gather_failed, item_gain_requested, item_remove_requested, item_added, item_removed, equip_requested, unequip_requested, item_equipped, item_unequipped, item_use_requested, item_used, trade_buy_requested, trade_sell_requested, trade_sell_all_requested, item_bought, item_sold, trade_rejected, quest_take_requested, quest_taken, quest_turn_in_requested, quest_progress_updated, quest_completed, guild_rank_up, guild_donate_requested, guild_donated, story_quest_started, story_step_completed, story_quest_completed, story_quests_synced, dialogue_requested, dialogue_finished, craft_requested, craft_completed, craft_failed, enchant_requested, enchant_applied, enchant_failed, achievement_unlocked, day_started, hour_changed, phase_changed, sleep_requested, hero_slept, resident_door_event, trust_changed, save_requested, save_collect, game_saved, load_requested, load_apply, game_loaded, time_minute_passed, skin_corpse_requested, corpse_spawned, corpse_removed, corpse_skinned, skinning_knife_required, spell_unlock_requested, spell_unlocked, spell_equip_requested, spell_slots_changed, spell_cast_requested, spell_cast_started, spell_cast_rejected, spell_effect_triggered, mana_changed, combat_state_changed, dig_stone_hit_requested, dig_stone_damaged, dig_stone_broken, deposit_hit_requested, deposit_harvested, deposits_respawned, monsters_respawned, mine_light_updated, mining_rejected, setting_change_requested, settings_changed, settings_loaded, settings_reset_requested, skill_learn_requested, skill_tree_reset_requested, skill_tree_sync_requested, skill_learned, skill_learn_rejected, skill_points_changed, skill_bonuses_changed, skill_tree_synced, menu_toggle_requested, menu_open_requested, menu_close_requested, menu_hero_state_synced, menu_opened, menu_closed, inventory_synced, equipment_synced, quests_synced, return_to_title_requested, active_hand_changed, tree_hit_requested, tree_damaged, tree_felled, tree_chop_rejected, trees_regrown, inventory_add_requested, llm_config_save_requested, llm_config_requested, llm_config_loaded, llm_config_saved, maiden_suggestion_offered, maiden_suggestion_accepted, maiden_suggestion_declined, maiden_hit_requested

## 5. ЛИНТ — предупреждения (проверяется при каждой генерации)
# ! КОНФЛИКТ СЛОЁВ: layer 1 занят окнами: hud, prayer
# ! КОНФЛИКТ СЛОЁВ: layer 10 занят окнами: station_window, title_layer
# ! КОНФЛИКТ СЛОЁВ: layer 50 занят окнами: rpg_menu, trade_window
# ! КОНФЛИКТ СЛОЁВ: layer 60 занят окнами: dialog_window2, inv_layer
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: boss_phase_changed — эмитится (scripts/monster.gd:316), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: buff_ended — эмитится (claude/crafting_system_claude.gd:179), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: buff_started — эмитится (claude/crafting_system_claude.gd:189), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: deposit_harvested — эмитится (scripts/mining.gd:190), подписчика нет
# ! СИГНАЛ БЕЗ ЭМИТТЕРА: deposit_hit_requested — обработчик есть (scripts/mining.gd:64), эмиттера нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: deposits_respawned — эмитится (scripts/mining.gd:209), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: dialogue_finished — эмитится (scripts/main.gd:1884, scripts/main.gd:1903), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: gather_requested — эмитится (scripts/main.gd:2835), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: healed — эмитится (claude/monster_ai_claude.gd:439), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: hero_damaged — эмитится (scripts/player.gd:692), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: hero_poison_changed — эмитится (scripts/poison_system.gd:85, scripts/poison_system.gd:96 (+3)), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: hour_changed — эмитится (claude/time_system_claude.gd:241, claude/time_system_claude.gd:242), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: item_added — эмитится (claude/inventory_system_claude.gd:105), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: item_equipped — эмитится (claude/inventory_system_claude.gd:143), подписчика нет
# ! СИГНАЛ БЕЗ ЭМИТТЕРА: item_remove_requested — обработчик есть (claude/inventory_system_claude.gd:56), эмиттера нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: item_removed — эмитится (claude/inventory_system_claude.gd:115), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: item_unequipped — эмитится (claude/inventory_system_claude.gd:156), подписчика нет
# ! СИГНАЛ БЕЗ ЭМИТТЕРА: load_requested — обработчик есть (scripts/saves.gd:33), эмиттера нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: maiden_suggestion_offered — эмитится (scripts/forest_maidens.gd:588), подписчика нет
# ! СИГНАЛ БЕЗ ЭМИТТЕРА: menu_close_requested — обработчик есть (scripts/rpg_menu.gd:811), эмиттера нет
# ! СИГНАЛ БЕЗ ЭМИТТЕРА: menu_open_requested — обработчик есть (scripts/rpg_menu.gd:810), эмиттера нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: mine_light_updated — эмитится (scripts/mining.gd:84, scripts/mining.gd:198), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: monster_damaged — эмитится (scripts/monster.gd:426, scripts/werewolf_hunter.gd:478), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: npc_interaction_ended — эмитится (scripts/main.gd:1634), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: npc_interaction_started — эмитится (scripts/main.gd:3399), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: pause_save_requested — эмитится (claude/game_pause.gd:230), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: phase_changed — эмитится (claude/time_system_claude.gd:246, claude/time_system_claude.gd:247), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: player_hp_changed — эмитится (scripts/main.gd:1269), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: prayer_cancelled — эмитится (scripts/prayer.gd:149), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: prayer_progress — эмитится (scripts/prayer.gd:121), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: prayer_started — эмитится (scripts/prayer.gd:141), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: prayer_teleport_failed — эмитится (scripts/prayer.gd:201), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: prayer_teleported — эмитится (scripts/prayer.gd:211), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: prayer_unavailable — эмитится (scripts/prayer.gd:135), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: recipe_crafted — эмитится (claude/crafting_system_claude.gd:133), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: skill_learned — эмитится (scripts/skill_tree.gd:266), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: skill_points_changed — эмитится (scripts/skill_tree.gd:294), подписчика нет
# ! СИГНАЛ БЕЗ ЭМИТТЕРА: skill_tree_reset_requested — обработчик есть (scripts/skill_tree.gd:205), эмиттера нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: sleep_requested — эмитится (scripts/main.gd:4009), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: spell_cast_started — эмитится (scripts/spells.gd:146), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: story_quests_synced — эмитится (scripts/main.gd:4162), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: target_cured — эмитится (scripts/poison_system.gd:97), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: target_poisoned — эмитится (scripts/poison_system.gd:86, scripts/poison_system.gd:123), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: trade_rejected — эмитится (scripts/merchants.gd:606), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: trust_changed — эмитится (scripts/social_village_life.gd:141), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: zone_transition_approved — эмитится (scripts/zone_gates.gd:193), подписчика нет
# ! СИГНАЛ БЕЗ ПОДПИСЧИКА: zone_transition_requested — эмитится (scripts/zone_gates.gd:190), подписчика нет
# ! BACK_CLOSES МЁРТВ: back_closes_top_window=false (claude/game_pause.gd) и никто в коде не ставит его в true — сигнал window_close_requested («назад» Android) не шлётся
# ! ПАУЗА В ОБХОД: scripts/inventory_screen.gd:121 трогает get_tree().paused напрямую, мимо GamePause
# ! ПАУЗА В ОБХОД: scripts/inventory_screen.gd:142 трогает get_tree().paused напрямую, мимо GamePause
# ! ПАУЗА В ОБХОД: scripts/inventory_screen.gd:156 трогает get_tree().paused напрямую, мимо GamePause
# (инфо) динамический эмит (сигнал передан как Callable, эмитится через переменную .emit()): resume_pressed (claude/pause_menu.gd:90), save_pressed (claude/pause_menu.gd:91), title_pressed (claude/pause_menu.gd:92)
# (инфо) объявлены, но ни разу не эмитятся и не подписываются: craft_failed, craft_requested, dialogue_requested, enchant_applied, enchant_failed, enchant_requested, gather_failed, guild_donate_requested, guild_donated, monsters_respawned, quest_taken, resident_door_event, story_quest_started, story_step_completed

## 6. Формат данных КЛЮЧ и BRIEF (одна строка)
# тип id | поле=значение | …; i предмет, m монстр, n NPC, z зона, s спавн, e выход, o узел, r рецепт,
# q квест, w окно, p игрок; шанс — доля 0..1; незнакомая буква/поле — спроси, не гадай.
# BRIEF v42e236 (2026-12-09); детали — BRIEF.md; живой код главнее паспорта.
