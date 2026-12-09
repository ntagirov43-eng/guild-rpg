BRIEF v42e236 | 2026-12-09 | i55 m6 z36 r16 n7 q18 w6 p1
# ПАСПОРТ ИГРЫ — «Гильдия авантюристов» (Guild RPG), Godot 4.7.2. Сгенерировано автоматически: `python3 tools/gen_brief.py`. Руками не править.
ЗАКОН: чего здесь нет, того не существует. Не хватает данных — спроси списком, код не пиши. В конце каждого ответа: ASSUMED — что предположил сверх паспорта, и версия BRIEF, с которой работал.
## 0. КЛЮЧ (правила чтения карточек; легенда главнее чата)
тип: i предмет, m монстр, n NPC, z зона, s спавн, e выход/портал, o узел добычи, r рецепт, q квест, w окно, p игрок
формат: тип id | поле=значение | поле=значение; порядок полей любой; id — целиком, без сокращений
поля: price= цена; kind= вид предмета (R ресурс, W оружие, A броня, T инструмент); lv= уровень; hp= здоровье; dmg= урон (stats damage); def= защита (stats defense); at= где (зона или зона x,y); from= ингредиенты id:n,id:n; gives= эффект или награда; chance= шанс долей 0..1 (не %); rank= ранг; station= станция; slot= слот экипировки; loot= дроп item:n-m chance=доля; gold= золото min-max; groups= стаи монстра по зонам: зона:размер@cx,cy,...; tool= чем добывается узел (тип инструмента или hand/тип); min_tier= минимальный tier инструмента для узла; buyback= скупка у NPC: item:цена/дневной лимит; donate= взнос в фонд гильдии: gold->gp, лимит взносов на ранг; tool_tier= tier инструмента (1..6); yield_bonus= бонус добычи/урожая, +N; attack_speed_pct= скорость атаки, %; lifesteal_pct= вампиризм, % от урона; objects= объекты зоны: тип:количество,...; spawn= клетка появления героя в зоне; exit= выход зоны: объект at=x,y back=зона x,y; sleep= точка сна NPC (дом@x,y в интерьере); work= рабочее место NPC; seat= точка сидения/еды NPC
кластер узлов добычи: at=зона:N@cx,cy — N узлов в кластере, cx,cy — центр кластера в тайлах; правила раскладки кластеров — в разделе 4
незнакомая буква типа или поле — спроси, не гадай; поля вне таблицы не выдумываются — они лежат в разделе «БЕЗ ЛЕГЕНДЫ»
## НОВОЕ (изменения карточек с прошлой выгрузки)
- без изменений с прошлой выгрузки
## 1. Масштаб
- Жанр: гильдейская RPG, вид top-down 3/4, тайл 32 px, тач-управление (Android).
- Цикл: гильдия → задания доски и сюжета → зоны/биомы → добыча и охота → продажа/крафт по станциям → снаряжение и ранги F–S.
- Счётчики: зон 36 (открытых 25 по 96×72 + интерьеров 11), монстров 6, предметов 55, рецептов крафта 16, NPC 7, заданий доски 8, сюжетных 10. Время: 1 реальная секунда = 1 игровая минута; день с 06:00; фазы dawn 5 / day 8 / dusk 18 / night 21. Смерть героя = конец игры (game over), продолжить можно только загрузкой сохранения.
## 2. Контракты (сигнатуры без тел; типы опущены, кроме Dictionary)
### Inventory — autoload, claude/inventory_system_claude.gd
- Сигналы: inventory_changed, equipment_changed
- _def(id, title, kind, stats: Dictionary, price, desc, slot="")
- add_item(id, count=1) -> bool; remove_item(id, count=1) -> bool; get_count(id) -> int; equip(id) -> bool; unequip(slot) -> bool; get_equipped(slot) -> String
- total_damage_bonus() -> int; total_defense() -> int; get_item_info(id) -> Dictionary; get_bag() -> Dictionary; save_data() -> Dictionary; load_data(d: Dictionary) — get_item_info(id) -> ключи: id, name, type, stats, price, desc (+ slot только у экипировки; имя — name, вид — type).
### GuildSystem — экземпляр main.guild_system (НЕ autoload), gemini/guild_system_gemini.gd
- Сигналы: quest_completed(quest_id: String, reward: Dictionary), rank_up(new_rank: Rank), quest_progress_updated(quest_id: String, current: int, required: int)
- can_take_quest(quest_id) -> bool; take_quest(quest_id) -> bool; add_progress(quest_id, amount=1); is_quest_ready(quest_id) -> bool; complete_quest(quest_id, game_day=-1) -> Dictionary; get_rank_name(rank=current_rank) -> String
- get_available_quests() -> Array; save_data() -> Dictionary; load_data(d: Dictionary) Словарь задания: ключи id, title, description, type, target, required_amount, required_rank, reward; reward = {gold, exp, guild_points, item}; active_quests = {id: прогресс}.
### GamePause — autoload, claude/game_pause.gd
- push_window(window_name: StringName, node=null); pop_window(window_name: StringName); is_blocked() -> bool; top_window() -> StringName; open_windows() -> Array; reset()
- open_menu(); close_menu() Сигнал: window_close_requested(window_name) — «назад» при back_closes_top_window=true.
### TimeSystem — autoload, claude/time_system_claude.gd
- Сигналы: new_day(day), hour_changed(hour), phase_changed(phase). get_phase() -> enum int (DAWN=0..NIGHT=3); имя фазы — get_phase_name().
- now() -> Dictionary; get_day() -> int; format_time() -> String; advance(minutes); time_to(target_hour, target_minute=0) -> int; get_phase_name() -> StringName
- get_ambient_color() -> Color; save_data() -> Dictionary; load_data(d: Dictionary)
### MonsterAI — RefCounted, экземпляр на монстра, claude/monster_ai_claude.gd
- State (int enum): IDLE=0, PATROL=1, CHASE=2, ATTACK=3, RETREAT=4, RETURN=5, FLEE=6, STUNNED=7, WINDUP=8
- setup(monster_id, spawn_position); set_param(name, value); apply_stun(duration); get_state() -> int; reset(); update(delta, self_pos, self_hp_fraction, target_pos, target_alive) -> Dictionary update() -> {state, move_dir, want_attack, speed_mult, healed}; поля can_see НЕТ — видимость гейтится через target_alive.
### MonsterStats — gemini/monster_stats_gemini.gd
- get_stats(monster_id, level=0) -> Dictionary; roll_loot(monster_id) -> Dictionary; has_monster(monster_id) -> bool
### BalanceSystem — статические функции, gemini/balance_system_gemini.gd
- xp_to_next(level) -> int; total_xp_for_level(level) -> int; hp_for_level(level) -> int; base_damage_for_level(level) -> int; player_hit_damage(level, weapon_bonus, rng, crit_chance=CRIT_CHANCE, crit_mult=CRIT_MULTIPLIER) -> int; damage_taken(raw_damage, defense) -> int
- monster_gold(monster_id, level, rng) -> int; sell_price(base_price) -> int sell_ratio = 0.5; уровни героя 1–20.
### CraftingStations — статические функции, claude/crafting_stations_claude.gd
- recipes_for_station(station) -> Array; item_name(item_id) -> String; can_craft(recipe_id, station, inventory) -> Dictionary; craft(recipe_id, station, inventory) -> Dictionary Станции: workbench (константа WORKBENCH), alchemy (константа ALCHEMY), forge (константа FORGE). can_craft/craft -> {ok, reason, ...}; крафт атомарный.
### ResidentLife — RefCounted, экземпляр на жителя, claude/resident_life_claude.gd
- setup(doors, home_point, post_point, work_point=Vector2.INF, spots: Dictionary={}); set_route(points); interrupt(reason: StringName=&"talk"); resume(reason: StringName=&""); snap(time) -> Dictionary; update(time, npc_pos) -> Dictionary update(time, npc_pos) -> {target, activity, anim, show_zzz, label, inside, arrived, door_event[, teleport]}; anim in walk/work/sit/sleep/idle.
### Автозагрузки (project.godot [autoload]: имя = путь)
- Events=res://scripts/events.gd; Progress=res://scripts/progress.gd; Saves=res://scripts/saves.gd; Merchants=res://scripts/merchants.gd; Skinning=res://scripts/skinning.gd; Spells=res://scripts/spells.gd
- SkillTree=res://scripts/skill_tree.gd; Mining=res://scripts/mining.gd; TreeChopping=res://scripts/tree_chopping.gd; Settings=res://scripts/settings.gd; Inventory=res://claude/inventory_system_claude.gd; StoryQuests=res://claude/story_quest_system_claude.gd
- Crafting=res://claude/crafting_system_claude.gd; Achievements=res://claude/achievement_system_claude.gd; GamePause=res://claude/game_pause.gd; ZoneState=res://claude/zone_state_claude.gd; TimeSystem=res://claude/time_system_claude.gd
### Main — Node2D, scripts/main.gd (координатор: зоны, золото, сейвы, торговля, крафт, диалоги)
- start_new_game(); start_continue_game(); get_save_data() -> Dictionary; apply_save_data(data: Dictionary); save_game() -> bool; load_game() -> bool
- add_xp(amount); add_guild_points(amount); get_player_damage() -> int; roll_player_hit_damage(target=null) -> int; get_player_stamina_max() -> float; get_attack_speed_mult() -> float
- get_move_speed_mult() -> float; apply_lifesteal(damage_dealt); set_player_hp(value); set_ui_open(value); talk_to_npc(npc_id) -> bool; add_resource(kind, amount)
- get_resource_count(kind) -> int; toggle_equip(item_id) -> bool; buy_item(item_id) -> bool; sell_to_resident(npc_id, item_id, count) -> int; donate_to_fund() -> bool; heal_at_anna() -> bool
- craft_at_station(recipe_id, station); cast_spell_slot(slot); try_gather_node(node); try_chop_nearest_tree() -> bool; request_zone_change(zone_id, spawn_cell); load_zone(zone_id, spawn_cell)
- get_buyback_price(npc_id, item_id) -> int; open_inventory_screen(); open_trade_window(merchant_id="marta"); open_quest_board(); get_enchant_level(item_id) -> int; enchant_item(item_id) -> bool
- on_player_death(); on_monster_killed(m); play_sfx(stream, pitch=1.0); show_message(text)
### Player — CharacterBody2D, scripts/player.gd
- refresh_equipment(); is_sprinting() -> bool; get_facing_vec() -> Vector2; try_action() -> bool; try_attack() -> bool; try_dodge() -> bool
- take_damage(amount, from_pos=Vector2.ZERO, damage_type=CombatStatusData.DamageType.PHYSICAL, status=CombatStatusData.StatusEffect.NONE, status_chance=0.0); get_stamina() -> float; get_stamina_max() -> float; set_stamina(value); restore_stamina_full(); get_active_status_labels() -> Array
- has_status(status_id) -> bool; is_stunned() -> bool; apply_status(status_id, duration=-1.0, dps=-1.0, source_name="") -> bool; reset_combat_state(); set_hp_from_state(p_hp, p_max_hp)
### HUD — CanvasLayer, scripts/hud.gd (панели profile/npc/enchant — push_window(StringName(mode)); open_inventory/open_board/open_trade делегируют в main)
- bind_game(game); show_zone_banner(title, subtitle); show_achievement_toast(ach_name); close_panels(force=false); is_panel_open() -> bool; refresh()
- show_message(text); show_dialog(title, body); open_profile(); open_inventory(); open_board(); open_trade()
- open_npc_panel(title, text, provider); open_enchant()
### RpgMenu — class RpgMenu, CanvasLayer, layer=50, scripts/rpg_menu.gd
- open_menu(section: StringName=&"overview"); close_menu(); is_menu_open() -> bool; show_toast(text, is_error=false)
### Spells — autoload, Node, scripts/spells.gd (MP и слоты заклинаний; сейв — bucket spells)
- get_current_mp() -> int; get_max_mp() -> int; restore_mp(amount); unlocked_spells() -> Array; active_slots() -> Array; save_data() -> Dictionary
- load_data(data: Dictionary)
### Prayer — class Prayer, Node, scripts/prayer.gd (молитва: +HP, вещь, телепорт; откат 60 с; слой 1)
- Сигналы: prayer_started, prayer_progress, prayer_completed, prayer_cancelled, prayer_unavailable, prayer_item_rolled, prayer_teleported, prayer_teleport_failed
- start_prayer(); cancel_prayer(reason: StringName=&"manual"); reset_cooldown(); get_cooldown_left() -> float; set_cooldown_left(v)
### ForestMaidens — class ForestMaidensSystem, Node, scripts/forest_maidens.gd (лесные девы: доверие, подарки, благословения, чат; сейв — bucket forest_maidens)
- get_trust(maiden_id) -> int; get_active_zone_for_maiden(maiden_id) -> String; spawn_for_zone(game, zone_id); clear_spawned(); try_interact_near(game, player_pos) -> bool; interact(game, maiden_id)
- play_dialogue(game, maiden_id, lines, on_done=Callable()); save_data() -> Dictionary; load_data(data: Dictionary); on_prayer_completed(); get_llm_status() -> Dictionary
### MaidenAI — class MaidenAI, RefCounted, scripts/maidens_ai/maiden_ai.gd (офлайн-мозг дев, Этап А)
- clear(); register_actor(game, maiden_id, zone_id, node, sprite, is_indoor=false); retreat_home(maiden_id); get_waypoint_count(maiden_id) -> int; get_actor_pos(maiden_id) -> Vector2; get_nearby_summary(game, maiden_id) -> String
- tick(game, delta); execute_action(maiden_id, action, waypoint_idx, game) -> String; build_dialogue_lines(game, maiden_id, memory, trust, blessed_today, chat_idx) -> Array
### MaidenLLM — class MaidenLLM, Node, scripts/maidens_ai/maiden_llm.gd (живой ИИ дев, Этап Б; конфиг user://ai_llm_config.json: enabled, api_key, base_url, model)
- load_config(); save_config(api_key, base_url, model, enabled) -> bool; is_available() -> bool; get_unavailable_reason() -> String; format_error(reason, code=0) -> String; request_reply(game, maiden_id, memory, ai, trust, blessed_today, callback, player_text="", allow_suggestion=false)
### MaidenMemory — class MaidenMemory, RefCounted, scripts/maidens_ai/maiden_memory.gd (память дев, user://ai_memory.json)
- load_memory(); save_memory(); reset(); get_player_profile() -> Dictionary; update_player_profile(patch: Dictionary); record_boss_kill(boss_id)
- sync_maiden_state(maiden_id, trust, met_day=-1, last_talk_day=-1); record_fact(maiden_id, text, day); get_facts(maiden_id, limit=MAX_FACTS_PER_MAIDEN) -> Array; record_chat(maiden_id, role, text, day, mood="neutral"); get_chat(maiden_id, limit=MAX_CHAT_ENTRIES) -> Array; get_pending_suggestion(maiden_id) -> Dictionary
- set_pending_suggestion(maiden_id, kind, text, day); record_gift_received(maiden_id, item_id); get_gifts_received(maiden_id) -> Dictionary
### MaidenChatWindow — class MaidenChatWindow, CanvasLayer LAYER=62, scripts/maidens_ai/maiden_chat_window.gd
- open(game, maiden_id, history, mood, llm_ready, unavailable_text, pending_suggestion: Dictionary, on_send, on_closed); close(); is_chat_open() -> bool; set_portrait_mood(mood); append_message(role, text, mood="neutral"); show_error(error_text)
- finish_waiting(); show_suggestion(suggestion: Dictionary)
### StoryQuests — class StoryQuestSystem, autoload, claude/story_quest_system_claude.gd
- Сигналы: quest_unlocked, quest_started, progress_changed, quest_completed, rewards_granted
- set_guild_rank(rank_name); get_available_quests() -> Array; start_quest(quest_id) -> bool; notify_monster_killed(monster_id); notify_talked_to(npc_id); can_turn_in(quest_id) -> bool
- try_turn_in(quest_id, npc_id) -> bool; get_progress_text(quest_id) -> String; get_dialogue(quest_id, phase) -> Array; get_quest(quest_id) -> Dictionary; get_active_quest_id() -> String; is_completed(quest_id) -> bool
- save_data() -> Dictionary; load_data(d: Dictionary); reset()
### Crafting — class CraftingSystem, autoload, claude/crafting_system_claude.gd; save_data() НЕТ — крафт и баффы не персистятся (только сессия)
- Сигналы: recipe_crafted, buff_started, buff_ended
- get_recipes() -> Array; can_craft(recipe_id) -> bool; craft(recipe_id) -> bool; use_item(item_id) -> Dictionary; get_use_effect(item_id) -> Dictionary; get_damage_buff() -> int
- reset_buff()
### Achievements — class AchievementSystem, autoload, claude/achievement_system_claude.gd (при новой игре НЕ сбрасываются)
- Сигналы: achievement_unlocked
- notify_monster_killed(monster_id); notify_gathered(item_id, count); notify_board_quest_completed(); notify_story_quest_completed(quest_id); notify_rank_changed(rank_name); notify_level_changed(level)
- notify_gold_earned(amount); notify_zone_visited(zone_id); notify_death(); get_all() -> Array; get_unlocked_count() -> int; is_unlocked(achievement_id) -> bool
- save_data() -> Dictionary; load_data(d: Dictionary)
### ZoneState — autoload, Node, claude/zone_state_claude.gd (состояние зон: мёртвые монстры, собранные узлы)
- register_zone(zone_id, spawns); is_available(zone_id, spawn_id) -> bool; mark_dead(zone_id, spawn_id, day); mark_gathered(zone_id, spawn_id, day); on_new_day(day); save_data() -> Dictionary
- load_data(d: Dictionary)
### Events — autoload, Node, scripts/events.gd (шина: 134 сигналов; системы не зовут друг друга напрямую)
- new_game_started, zone_changed, zone_transition_requested, zone_transition_approved, zone_transition_blocked, npc_interaction_started, npc_interaction_ended, gold_change_requested
- gold_changed, monster_killed, hero_hp_changed, player_hp_changed, hero_died, hero_damaged, monster_damaged, status_applied
- boss_phase_changed, stamina_changed, xp_gained, hero_leveled_up, gather_requested, gather_failed, item_gain_requested, item_remove_requested
- item_added, item_removed, equip_requested, unequip_requested, item_equipped, item_unequipped, item_use_requested, item_used
- trade_buy_requested, trade_sell_requested, trade_sell_all_requested, item_bought, item_sold, trade_rejected, quest_take_requested, quest_taken
- quest_turn_in_requested, quest_progress_updated, quest_completed, guild_rank_up, guild_donate_requested, guild_donated, story_quest_started, story_step_completed
- story_quest_completed, story_quests_synced, dialogue_requested, dialogue_finished, craft_requested, craft_completed, craft_failed, enchant_requested
- enchant_applied, enchant_failed, achievement_unlocked, day_started, hour_changed, phase_changed, sleep_requested, hero_slept
- resident_door_event, trust_changed, save_requested, save_collect, game_saved, load_requested, load_apply, game_loaded
- time_minute_passed, skin_corpse_requested, corpse_spawned, corpse_removed, corpse_skinned, skinning_knife_required, spell_unlock_requested, spell_unlocked
- spell_equip_requested, spell_slots_changed, spell_cast_requested, spell_cast_started, spell_cast_rejected, spell_effect_triggered, mana_changed, combat_state_changed
- dig_stone_hit_requested, dig_stone_damaged, dig_stone_broken, deposit_hit_requested, deposit_harvested, deposits_respawned, monsters_respawned, mine_light_updated
- mining_rejected, setting_change_requested, settings_changed, settings_loaded, settings_reset_requested, skill_learn_requested, skill_tree_reset_requested, skill_tree_sync_requested
- skill_learned, skill_learn_rejected, skill_points_changed, skill_bonuses_changed, skill_tree_synced, menu_toggle_requested, menu_open_requested, menu_close_requested
- menu_hero_state_synced, menu_opened, menu_closed, inventory_synced, equipment_synced, quests_synced, return_to_title_requested, active_hand_changed
- tree_hit_requested, tree_damaged, tree_felled, tree_chop_rejected, trees_regrown, inventory_add_requested, llm_config_save_requested, llm_config_requested
- llm_config_loaded, llm_config_saved, maiden_suggestion_offered, maiden_suggestion_accepted, maiden_suggestion_declined, maiden_hit_requested
### Окна и слои CanvasLayer (больше число — выше; слой из живого кода)
- слой -100: interior_backdrop
- слой 1: hud, prayer
- слой 10: station_window, title_layer
- слой 18: glossy_hud_theme
- слой 50: rpg_menu, trade_window
- слой 55: board_layer, quest_board (в родителе)
- слой 60: dialog_window2, inv_layer, inventory_screen (в родителе)
- слой 62: maiden_chat_window
- слой 65: hud.dlg_layer, dialog_window (в родителе)
- слой 128: pause_menu
- слой 160: sleep_cutscene
- слой 200: game_over_layer
- КОНФЛИКТЫ слоёв (один слой — два независимых окна): 1: hud, prayer; 10: station_window, title_layer; 50: rpg_menu, trade_window; 60: dialog_window2, inv_layer
### Пауза: кто push_window (имя окна в GamePause)
- rpg_menu <- main (pop: да); profile <- hud (StringName(mode)) (pop: да); npc <- hud (StringName(mode)) (pop: да)
- enchant <- hud (StringName(mode)) (pop: да); inventory <- inventory_screen (pop: да); station_window <- station_window (pop: да)
- sleep_cutscene <- sleep_cutscene (pop: да); maiden_chat <- maiden_chat_window (pop: да); dialog_window <- dialog_window_claude (pop: да)
- dialog <- dialog_window2_claude (pop: да); quest_board <- quest_board_claude (pop: да); trade <- trade_window_claude (pop: да)
- pause_menu <- game_pause (pop: да)
### Сейвы (ключи; файл guild_rpg_save.json v6, координатор Saves через Events.save_collect; main.get_save_data() живых вызовов не имеет — живой путь только через save_collect)
- main.get_save_data (scripts/main.gd): version, zone, spawn_cell, inventory, gold, player_level, player_xp, player_xp_next, player_hp, game_day, time, zone_state, guild, story, achievements, upgrades, catalog_upgrades, enchant, economy{buyback_used,shop_bought,donations}, merchants, skill_tree, completed_quest_ids, respawn_zone, respawn_cell
- Inventory (claude/inventory_system_claude.gd): version, resources, gear, equipped
- GuildSystem (gemini/guild_system_gemini.gd): guild_points, current_rank, current_day, active_quests, completed_history
- StoryQuests (claude/story_quest_system_claude.gd): version, completed, side_completed, unlocked, active, step, progress, pending_items
- Achievements (claude/achievement_system_claude.gd): unlocked, total_kills, kills_by_monster, total_gathered, gathered_by_item, board_quests_completed, max_level, total_gold_earned, visited_world_zones, deaths
- ZoneState (claude/zone_state_claude.gd): zones
- TimeSystem (claude/time_system_claude.gd): day, hour, minute
- Spells (scripts/spells.gd): unlocked, slots, current_mp, max_mp
- SkillTree (scripts/skill_tree.gd): available_sp, total_sp, highest_level_awarded, highest_rank_awarded, learned
- Skinning (scripts/skinning.gd): corpses, next_corpse_id
- Mining (scripts/mining.gd): broken_dig, depleted, depleted_day, dig_progress, deposit_progress
- TreeChopping (scripts/tree_chopping.gd): current_day, felled_trees
- SocialVillageLife (scripts/social_village_life.gd): trust, gifted_day, favor_day, npc_social
- MaidensGiftSystem (scripts/maidens_gift_system.gd): affection, gifts_today
- Merchants (scripts/merchants.gd): daily_buyback_used, daily_stock_bought
- ForestMaidens (scripts/forest_maidens.gd): met, trust, chat_idx, gifted_day, blessed_day, activity_day
- WeaponOilMagic (scripts/weapon_oil_magic_system.gd): oil, oil_left, elixirs
- MineOverhaul (scripts/mine_overhaul_system.gd): save_data() нет
- Progress (scripts/progress.gd): level, xp, hp
- BUCKETS save_collect: achievements, catalog_upgrades, completed_quest_ids, economy, enchant, forest_maidens, game_day, gold, guild, inventory, maidens_gifts, merchants, mine_deep_depleted, mining, oil_magic, player_hp, player_level, player_xp, player_xp_next, respawn_cell, respawn_zone, rich_veins_depleted, skill_tree, skinning, social_village, spawn_cell, spells, story, time, tree_chopping, upgrades, zone, zone_state
- MaidenLLM.save_config (scripts/maidens_ai/maiden_llm.gd): enabled, api_key, base_url, model
- MaidenMemory ai_memory.json (scripts/maidens_ai/maiden_memory.gd): player{name,level,rank,story_step,last_prayer_day,boss_kills}, maidens{id:{trust,met_day,last_talk_day,facts,chat,pending_suggestion,offended_day,last_mood,gifts_received,shared_day}}
- Crafting (claude/crafting_system_claude.gd): save_data() нет
- Progress: save_data есть, но в сейв напрямую не пишется — зеркала player_level/player_xp/player_hp в main
## 3. Реестры и карточки (закрытые списки; одна строка = одна запись)
- kind: resource | weapon | armor | tool — других нет; ресурсы: wood, stone, ore, herb, berry, crystal, gold_ore, leather. Слоты экипировки: weapon, tool, helmet, chest, shield (tool — рука героя, слот для инструментов); статы предметов: damage→dmg=, defense→def=, hp→hp=; прочих ключей stats вне легенды нет.
### Предметы (55; ещё 0 — в «БЕЗ ЛЕГЕНДЫ»)
- i wood | kind=R | price=2 || i stone | kind=R | price=3 || i ore | kind=R | price=8
- i herb | kind=R | price=5 || i berry | kind=R | price=2 || i crystal | kind=R | price=25
- i gold_ore | kind=R | price=40 || i leather | kind=R | price=10 || i health_potion | kind=R | price=30
- i greater_potion | kind=R | price=80 || i battle_elixir | kind=R | price=60 || i wooden_sword | kind=W | dmg=3 | price=25 | slot=weapon
- i iron_sword | kind=W | dmg=7 | price=120 | slot=weapon || i hunter_bow | kind=W | dmg=6 | price=100 | slot=weapon || i steel_axe | kind=W | dmg=11 | price=260 | slot=weapon
- i mithril_sword | kind=W | dmg=16 | price=1200 | slot=weapon || i obsidian_blade | kind=W | dmg=22 | price=2400 | slot=weapon || i leather_cap | kind=A | def=1 | price=20 | slot=helmet
- i iron_helmet | kind=A | def=3 | price=90 | slot=helmet || i steel_helmet | kind=A | def=5 | price=220 | slot=helmet || i mithril_helmet | kind=A | def=8 | price=800 | slot=helmet
- i leather_vest | kind=A | def=2 | price=35 | slot=chest || i chainmail | kind=A | def=5 | price=150 | slot=chest || i steel_plate | kind=A | def=9 | price=400 | slot=chest
- i mithril_chainmail | kind=A | def=12 | price=1100 | slot=chest || i obsidian_plate | kind=A | def=16 | price=2200 | slot=chest || i wooden_shield | kind=A | def=2 | price=30 | slot=shield
- i iron_shield | kind=A | def=4 | price=110 | slot=shield || i tower_shield | kind=A | def=7 | price=300 | slot=shield || i obsidian_shield | kind=A | def=11 | price=1600 | slot=shield
- i tool_axe | kind=T | tool_tier=1 | price=40 || i pickaxe_wood | kind=T | tool_tier=1 | price=30 || i pickaxe_iron | kind=T | tool_tier=2 | price=120
- i pickaxe_steel | kind=T | tool_tier=3 | price=300 || i skinning_knife | kind=T | tool_tier=1 | price=35 || i sickle | kind=T | yield_bonus=1 | price=60
- i hound_meat | kind=R | price=8 || i hound_fang | kind=R | price=14 || i crawler_gland | kind=R | price=10
- i stalker_claw | kind=R | price=20 || i golem_core | kind=R | price=40 || i miner_lamp | kind=R | price=28
- i reaper_essence | kind=R | price=180 || i torch_resin | kind=R | price=6 || i lantern_miner | kind=R | price=45
- i upgrade_handle | kind=R | attack_speed_pct=8 | price=60 || i potion_hp_greater | kind=R | price=55 || i stew_hunter | kind=R | price=40
- i jelly_crawler | kind=R | price=30 || i elixir_deepsight | kind=R | price=70 || i elixir_abyss | kind=R | price=300
- i lockpick_stalker | kind=R | price=25 || i upgrade_blade_fang | kind=R | dmg=6 | price=120 || i upgrade_armor_golem | kind=R | def=8 | price=150
- i upgrade_blade_abyss | kind=R | dmg=15 | lifesteal_pct=8 | price=600
### Монстры (6)
- m shadow_hound | lv=1 | hp=75 | xp=35 | at=forest_2,hound_forest,ash_approach,west_thicket | loot=crystal:1 chance=0.12, health_potion:1 chance=0.08, hound_fang:1 chance=0.28 | gold=5-9 | groups=forest_2:1@16,52,1@80,18;hound_forest:1@20,52,1@24,54,1@44,24,1@48,27,1@51,23,1@74,50,2@76,54;ash_approach:1@24,22,1@28,24,1@66,46,1@66,52;west_thicket:3@24,19,3@48,22,2@76,55
- m ash_crawler | lv=1 | hp=95 | xp=42 | at=ash_wastes,gloam_approach,north_forest_2,west_canyon | loot=ore:1 chance=0.45, gold_ore:1 chance=0.3, torch_resin:1 chance=0.15 | gold=7-12 | groups=ash_wastes:1@62,11,1@66,13,1@68,9,1@48,59,2@50,63,1@74,54,2@77,58;gloam_approach:1@26,48,1@30,50,1@68,22,1@72,24;north_forest_2:1@22,28,1@30,28,1@74,20,1@72,50;west_canyon:3@25,17,3@49,57,3@74,54
- m gloam_stalker | lv=2 | hp=150 | xp=75 | at=gloam_grove,abyss_approach,east_ashlands | loot=crystal:1 chance=0.42, health_potion:1 chance=0.12 | gold=12-20 | groups=gloam_grove:3@48,9,3@48,34,3@48,62;abyss_approach:1@26,22,1@30,24,1@66,46,1@70,48;east_ashlands:3@25,55,3@49,46,3@75,19
- m crystal_golem | lv=3 | hp=260 | xp=125 | at=mine,east_spire | loot=crystal:1-3 chance=0.85, stone:2-3 chance=0.6, gold_ore:1-2 chance=0.45, golem_core:1 chance=0.25 | gold=20-32 | groups=mine:1@17,34,1@21,38,1@43,33,1@51,33,1@47,39,1@73,14,1@79,14,1@76,19;east_spire:2@24,18,3@49,56,3@75,19
- m dread_miner | lv=4 | hp=340 | xp=185 | at=mine_depths,mine_depth_3,mine_depth_4,mine_depth_5 | loot=gold_ore:1-3 chance=0.85, ore:1-2 chance=0.5, crystal:1 chance=0.35, leather:1-2 chance=0.5, miner_lamp:1 chance=0.35 | gold=30-46 | groups=mine_depths:1@17,10,1@22,10,1@20,14,1@43,38,1@51,38,1@47,43,1@71,10,1@77,10,1@74,14;mine_depth_3:1@17,41,1@22,45,1@18,50,1@45,34,1@51,34,1@48,40,1@73,25,1@78,29,1@75,34;mine_depth_4:1@17,36,1@22,43,1@18,50,1@74,36,1@79,43,1@75,50,1@44,16,1@50,16,1@47,21;mine_depth_5:1@43,36,1@51,36,1@47,41,1@17,32,1@21,36,1@18,41,1@75,32,1@79,36,1@76,41
- m abyss_reaver | lv=5 | hp=460 | xp=290 | at=abyss_rift,east_sanctum | loot=crystal:2-4 chance=0.9, gold_ore:2-3 chance=0.75, leather:2 chance=0.6, reaper_essence:1 chance=1 | gold=50-75 | groups=abyss_rift:3@34,17,3@34,55,1@68,36;east_sanctum:1@26,17,1@30,19,1@26,53,1@30,55,1@66,35,1@72,35
### Узлы добычи (7)
- o wood_node | at=trees (рубка живых деревьев) | gives=wood | tool=axe | min_tier=1
- o stone_node | at=ash_wastes:6,mine:6,west_canyon:6 | gives=stone | tool=pickaxe | min_tier=1
- o ore_rock | at=ash_wastes:2,mine:3,mine_depths:3,mine_depth_3:3,mine_depth_4:2,west_canyon:4,east_ashlands:3 | gives=ore | tool=pickaxe | min_tier=1
- o crystal_node | at=gloam_grove:2,mine:1,mine_depths:2,mine_depth_3:2,mine_depth_4:3,mine_depth_5:2,abyss_rift:3,east_ashlands:3,east_spire:4,east_sanctum:4 | gives=crystal | tool=pickaxe | min_tier=1
- o gold_ore_node | at=mine_depth_3:3,mine_depth_4:2,mine_depth_5:3,abyss_rift:2,east_spire:3,east_sanctum:3 | gives=gold_ore | tool=pickaxe | min_tier=2
- o herb_node | at=forest:6,forest_2:6,forest_3:6,hound_forest:6,ash_wastes:5,gloam_grove:5,north_forest_1:6,north_forest_2:6,west_meadow:6,west_thicket:6 | gives=herb | tool=hand/sickle | min_tier=1
- o berry_node | at=forest:6,forest_2:6,forest_3:6,hound_forest:6,gloam_grove:5,north_forest_1:6,north_forest_2:6,west_meadow:6,west_thicket:6 | gives=berry | tool=hand/sickle | min_tier=1
### Рецепты (16)
- r torch_resin | from=wood:2,crawler_gland:1 | gives=torch_resin:3; Горит 8 мин вместо 3, свет +25% | station=tom || r lantern_miner | from=wood:3,crystal:1,miner_lamp:1 | gives=20 мин света, радиус ×2 | station=tom
- r upgrade_handle | from=wood:2,leather:2,stalker_claw:1 | gives=Оружие: +8% скорость атаки | station=tom || r potion_hp_greater | from=herb:3,berry:1,crawler_gland:1 | gives=heal=120 | station=anna
- r stew_hunter | from=hound_meat:2,herb:1,berry:2 | gives=heal=40, +30 макс. HP и +20% рег на 10 мин | station=anna || r jelly_crawler | from=berry:3,crawler_gland:1 | gives=jelly_crawler:2; +15% скорость добычи на 10 мин | station=anna
- r elixir_deepsight | from=herb:2,crystal:1,miner_lamp:1 | gives=Радиус света ×2 на 5 мин, подсветка руды и сундуков | station=anna || r elixir_abyss | from=herb:3,crystal:2,reaper_essence:1 | gives=+40% урона, 10% вампиризма на 3 мин | station=anna
- r lockpick_stalker | from=ore:1,stalker_claw:1 | gives=lockpick_stalker:2; Вскрывает сундук глубин, одноразовая | station=oleg || r upgrade_blade_fang | from=ore:3,stone:1,hound_fang:2 | gives=Оружие: +6 атаки | station=oleg
- r upgrade_armor_golem | from=ore:4,stone:3,golem_core:1 | gives=Броня: +8 защиты | station=oleg || r upgrade_blade_abyss | from=ore:4,gold_ore:2,crystal:2,reaper_essence:1 | gives=Оружие: +15 атаки и 8% вампиризма | station=oleg
- r health_potion | from=herb:2,berry:1 | gives=heal=40 | station=anna || r greater_potion | from=herb:3,crystal:1 | gives=heal=100 | station=anna
- r battle_elixir | from=berry:3,crystal:1 | gives=+5 к урону на 60 секунд | station=anna || r leather_vest | from=leather:4 | gives=Броня из кожи | station=tom
### Окна (6)
- w trade_window | class=TradeWindow | extends=CanvasLayer | file=claude/trade_window_claude.gd | signals=buy_requested(id), sell_requested(id), sell_all_requested, closed | funcs=setup(shop_items, gold, rank_index, merchant=""); refresh(gold, items=null); open(); close(); static sell_price(item: Dictionary) -> int; static sellable_count(item: Dictionary) -> int | controls=Control, ColorRect, PanelContainer, VBoxContainer, HBoxContainer, Label, Button, ScrollContainer, HFlowContainer, TextureRect, CenterContainer, _CoinIcon, _LockIcon
- w dialog_window2 | class=DialogWindow2 | extends=CanvasLayer | file=claude/dialog_window2_claude.gd | signals=closed | funcs=show_dialogue(lines, on_done=Callable()); close(); is_active() -> bool | controls=Control, VBoxContainer, MarginContainer, PanelContainer, Label, HBoxContainer, TextureRect, RichTextLabel, _Triangle
- w quest_board | class=QuestBoard | extends=Control | file=claude/quest_board_claude.gd | signals=closed, quest_take_requested(quest_id: String), quest_turn_in_requested(quest_id: String) | funcs=setup(guild_system, completed_ids=[]); open(); close(); is_open() -> bool | controls=ColorRect, CenterContainer, GoldPanel, VBoxContainer, HBoxContainer, ScrollContainer
- w inventory_screen | class=InventoryScreen | extends=Control | file=scripts/inventory_screen.gd | signals=closed, use_requested(item_id: String), sell_requested(item_id: String) | funcs=open(); close() | controls=ColorRect, CenterContainer, PanelContainer, VBoxContainer, HBoxContainer, GridContainer, ScrollContainer, Label, Control, Button, TextureRect
- w pause_menu | class=(без class_name) | extends=Control | file=claude/pause_menu.gd | signals=resume_pressed, save_pressed, title_pressed | funcs=open(); close(); show_status(text, seconds=1.5) | controls=ColorRect, CenterContainer, PanelContainer, MarginContainer, VBoxContainer, Label, Button
- w guild_ui | class=GuildUI | extends=RefCounted | file=claude/guild_ui_claude.gd | signals=нет | funcs=static box(bg, border, border_w=2, radius=6, margin=12) -> StyleBoxFlat; static make_label(text, font_size=FONT_BODY, color=TEXT, wrap=false) -> Label; static make_separator() -> ColorRect; static make_button(text, accent=false, min_size=Vector2(132, TOUCH_MIN)) -> Button; static make_chip(text, color) -> PanelContainer; static make_progress(cur, need) -> ProgressBar; static style_scroll(sc) | controls=Label, ColorRect, Button, PanelContainer, ProgressBar, GoldPanel(PanelContainer), InnerFrame, LockIcon
### NPC (7)
- n marta | at=village 45,33 | role=shop | house=marta_house | sleep=marta_house@2,2 | work=marta_house@8,5 | seat=marta_house@8,6
- n tom | at=village 74,46 | station=workbench | buyback=wood:2/15,stone:3/10 | house=tom_house | sleep=tom_house@2,2 | work=tom_house@9,2 | seat=tom_house@8,6
- n anna | at=village 61,49 | station=alchemy | role=heal | buyback=herb:4/10,berry:2/15 | house=anna_house | sleep=anna_house@2,2 | work=anna_house@9,2 | seat=anna_house@8,6
- n oleg | at=village 59,21 | station=forge | role=enchant | buyback=ore:6/8,crystal:18/3 | house=oleg_house | sleep=oleg_house@2,2 | work=oleg_house@9,2 | seat=oleg_house@8,6
- n boris | at=village 44,24 | buyback=leather:8/6 | house=boris_house | sleep=boris_house@2,2 | work=boris_house@8,5 | seat=boris_house@8,6
- n edward | at=guild_interior 10,3 | role=guild | buyback=gold_ore:30/3 | donate=gold:250->gp:50 max=2/rank
- n elder | at=village 42,50 | house=elder_house | sleep=elder_house@2,2 | work=elder_house@8,5 | seat=elder_house@8,6
### Игрок
- p hero | hp=100 | dmg=10 | speed=170 | bag=unlimited | slots=weapon,tool,helmet,chest,shield | gold=main.gold start=35
### Магазин Марты (ассортимент по рангам; цена — за единицу)
- shop marta | gear:F | wooden_sword:25,leather_cap:20,wooden_shield:30,leather_vest:35,tool_axe:40,pickaxe_wood:30 || shop marta | gear:E | hunter_bow:100,iron_sword:120,iron_helmet:90,iron_shield:110,chainmail:150,sickle:60
- shop marta | gear:D | steel_axe:260,steel_helmet:220,tower_shield:300,pickaxe_iron:120 || shop marta | gear:C | steel_plate:400
- shop marta | gear:B | mithril_sword:1200,mithril_chainmail:1100,mithril_helmet:800,pickaxe_steel:300 || shop marta | gear:A | obsidian_blade:2400,obsidian_plate:2200,obsidian_shield:1600
- shop marta | res | wood:2 rank=F, berry:2 rank=F, herb:5 rank=F, stone:3 rank=E, ore:8 rank=E, leather:10 rank=E, crystal:25 rank=C limit=3/day, gold_ore:40 rank=C limit=2/day
### Квесты доски (8)
- q f_supplies | rank=F | type=deliver | target=wood:8 | gives=gold:30, exp:25, gp:50 || q f_hunt | rank=F | type=kill | target=shadow_hound:3 | gives=gold:45, exp:35, gp:60 || q e_leather | rank=E | type=deliver | target=leather:3 | gives=gold:70, exp:50, gp:110, item:wooden_shield
- q e_herbs | rank=E | type=gather | target=herb:6 | gives=gold:55, exp:45, gp:100, item:iron_helmet || q d_crystals | rank=D | type=gather | target=crystal:4 | gives=gold:120, exp:80, gp:200, item:steel_axe || q d_gold | rank=D | type=deliver | target=gold_ore:2 | gives=gold:150, exp:95, gp:220
- q c_hunt | rank=C | type=kill | target=crystal_golem:2 | gives=gold:180, exp:120, gp:320, item:hunter_bow || q c_leather | rank=C | type=deliver | target=leather:6 | gives=gold:200, exp:140, gp:400, item:chainmail
### Квесты сюжета (10)
- q story_01 | rank=F | giver=elder | steps=wood:6, berry:4, skinning_knife:1, talk:elder | gives=gold:60, exp:40, gp:40, item:leather_cap || q story_02 | rank=F | giver=edward | steps=kill:shadow_hound:4, leather:3, hound_meat:2 | gives=gold:95, exp:75, gp:60, item:leather_vest || q story_03 | rank=E | giver=marta | steps=kill:ash_crawler:3, stone:5, ore:4, talk:tom | gives=gold:160, exp:120, gp:90, item:iron_sword
- q story_04 | rank=E | giver=edward | steps=kill:gloam_stalker:5, leather:5, stalker_claw:2, crystal:2 | gives=gold:230, exp:190, gp:110, item:iron_shield || q story_05 | rank=D | giver=oleg | steps=kill:crystal_golem:3, crystal:4, ore:5 | gives=gold:380, exp:310, gp:180, item:chainmail || q story_06 | rank=D | giver=tom | steps=kill:dread_miner:4, miner_lamp:2, gold_ore:1, talk:edward | gives=gold:520, exp:440, gp:220, item:steel_axe
- q story_07 | rank=C | giver=anna | steps=kill:dread_miner:5, herb:6, crystal:4, gold_ore:2, talk:elder | gives=gold:900, exp:700, gp:450, item:steel_plate || q story_08 | rank=B | giver=edward | steps=kill:dread_miner:5, gold_ore:4 | gives=gold:1400, exp:1000, gp:600, item:steel_helmet || q story_09 | rank=A | giver=marta | steps=kill:abyss_reaver:2, gold_ore:6, crystal:8, talk:oleg | gives=gold:2200, exp:1600, gp:1000, item:tower_shield
- q story_10 | rank=S | giver=edward | steps=kill:abyss_reaver:1, reaper_essence:1, talk:tom, talk:elder, talk:edward | gives=gold:4000, exp:2800, gp:1500, item:gold_ore:10
- Ранги (очки гильдии): F=0, E=100, D=300, C=700, B=1500, A=3000, S=4500; QuestType: GATHER=0, KILL=1, DELIVER=2.
## 4. Карта-граф (клетки — тайлы; спавн = куда прибывает герой)
- цепочка E: village → forest → forest_2 → forest_3 → hound_forest → ash_approach → ash_wastes → gloam_approach → gloam_grove → abyss_approach → abyss_rift → east_ashlands → east_spire → east_sanctum
- цепочка N: village → north_forest_1 → north_forest_2 → mine → mine_depths → mine_depth_3 → mine_depth_4 → mine_depth_5
- e door_anna_house | at=village 58,48 | to=anna_house 8,11 | back=58,50; e door_boris_house | at=village 38,19 | to=boris_house 8,11 | back=38,21; e door_elder_house | at=village 40,48 | to=elder_house 8,11 | back=40,50
- e door_guild | at=village 28,23 | to=guild_interior 11,15 | back=28,25; e door_hero_house | at=village 26,48 | to=house_interior 8,11 | back=26,50; e door_marta_house | at=village 70,26 | to=marta_house 8,11 | back=70,28
- e door_oleg_house | at=village 56,18 | to=oleg_house 8,11 | back=56,20; e door_tom_house | at=village 78,43 | to=tom_house 8,11 | back=78,45
- z village | title=Осколье | size=96x72 | s spawn_hero at=26,50 | e portal_mine at=47,0 to=north_forest_1 side=N, portal_forest at=95,36 to=forest side=E, portal_west_meadow at=0,36 to=west_meadow side=W | respawn=26,50
- z forest | title=Опушка Осколья | size=96x72 | o herb_node:6 at=48,60, berry_node:6 at=82,18 | e portal_village at=0,35 to=village side=W, portal_forest_2 at=95,35 to=forest_2 side=E
- z forest_2 | title=Тихая дубрава | size=96x72 | s shadow_hound count=2 packs=1:16,52;1:80,18 | o berry_node:6 at=16,15, herb_node:6 at=78,60 | e portal_forest at=0,35 to=forest side=W, portal_forest_3 at=95,35 to=forest_3 side=E
- z forest_3 | title=Дальний бор | size=96x72 | o herb_node:6 at=20,12, berry_node:6 at=78,58 | e portal_forest_2 at=0,35 to=forest_2 side=W, portal_hound_forest at=95,35 to=hound_forest side=E
- z hound_forest | title=Охотничьи угодья | size=96x72 | s shadow_hound count=8 packs=1:20,52;1:24,54;1:44,24;1:48,27;1:51,23;1:74,50;2:76,54 | o herb_node:6 at=49,62, berry_node:6 at=79,25 | e portal_forest_3 at=0,35 to=forest_3 side=W, portal_ash_wastes at=95,35 to=ash_approach side=E
- z ash_wastes | title=Пепельные пустоши | size=96x72 | s ash_crawler count=9 packs=1:62,11;1:66,13;1:68,9;1:48,59;2:50,63;1:74,54;2:77,58 | o stone_node:6 at=34,12, ore_rock:2 at=84,18, herb_node:5 at=25,61 | e portal_hound_forest at=0,35 to=ash_approach side=W, portal_gloam_grove at=95,35 to=gloam_approach side=E
- z gloam_grove | title=Сумеречная роща | size=96x72 | s gloam_stalker count=9 packs=3:48,9;3:48,34;3:48,62 | o berry_node:5 at=12,60, crystal_node:2 at=81,12, herb_node:5 at=79,61 | e portal_ash_wastes at=0,35 to=gloam_approach side=W, portal_abyss_rift at=95,35 to=abyss_approach side=E
- z mine | title=Шахта | size=96x72 | s crystal_golem count=8 packs=1:17,34;1:21,38;1:43,33;1:51,33;1:47,39;1:73,14;1:79,14;1:76,19 | o stone_node:6 at=86,57, ore_rock:3 at=12,49, crystal_node:1 at=12,9 | e portal_north_forest_2 at=47,71 to=north_forest_2 side=S, portal_mine_depths at=47,0 to=mine_depths side=N
- z mine_depths | title=Глубины шахты | size=96x72 | s dread_miner count=9 packs=1:17,10;1:22,10;1:20,14;1:43,38;1:51,38;1:47,43;1:71,10;1:77,10;1:74,14 | o ore_rock:3 at=93,38, crystal_node:2 at=2,38 | e portal_mine at=47,71 to=mine side=S, portal_mine_depth_3 at=47,0 to=mine_depth_3 side=N
- z mine_depth_3 | title=Заброшенные штреки | size=96x72 | s dread_miner count=9 packs=1:17,41;1:22,45;1:18,50;1:45,34;1:51,34;1:48,40;1:73,25;1:78,29;1:75,34 | o ore_rock:3 at=19,15, crystal_node:2 at=83,53, gold_ore_node:3 at=92,25 | e portal_mine_depths at=47,71 to=mine_depths side=S, portal_mine_depth_4 at=47,0 to=mine_depth_4 side=N
- z mine_depth_4 | title=Базальтовые разломы | size=96x72 | s dread_miner count=9 packs=1:17,36;1:22,43;1:18,50;1:74,36;1:79,43;1:75,50;1:44,16;1:50,16;1:47,21 | o ore_rock:2 at=3,42, crystal_node:3 at=93,42, gold_ore_node:2 at=47,31 | e portal_mine_depth_3 at=47,71 to=mine_depth_3 side=S, portal_mine_depth_5 at=47,0 to=mine_depth_5 side=N
- z mine_depth_5 | title=Золотое дно | size=96x72 | s dread_miner count=9 packs=1:43,36;1:51,36;1:47,41;1:17,32;1:21,36;1:18,41;1:75,32;1:79,36;1:76,41 | o crystal_node:2 at=3,36, gold_ore_node:3 at=47,5 | e portal_mine_depth_4 at=47,71 to=mine_depth_4 side=S
- z abyss_rift | title=Разлом Бездны | size=96x72 | s abyss_reaver count=7 packs=3:34,17;3:34,55;1:68,36 | o gold_ore_node:2 at=34,13, crystal_node:3 at=76,68 | e portal_gloam_grove at=0,35 to=abyss_approach side=W, portal_east_ashlands at=95,35 to=east_ashlands side=E | arena=56,24 25x25 boss=abyss_reaver at=68,36
- z ash_approach | title=Пепельный перевал | size=96x72 | s shadow_hound count=4 packs=1:24,22;1:28,24;1:66,46;1:66,52 | e portal_hound_forest at=0,35 to=hound_forest side=W, portal_ash_wastes at=95,35 to=ash_wastes side=E
- z gloam_approach | title=Сумеречный перевал | size=96x72 | s ash_crawler count=4 packs=1:26,48;1:30,50;1:68,22;1:72,24 | e portal_ash_wastes at=0,35 to=ash_wastes side=W, portal_gloam_grove at=95,35 to=gloam_grove side=E
- z abyss_approach | title=Перевал Бездны | size=96x72 | s gloam_stalker count=4 packs=1:26,22;1:30,24;1:66,46;1:70,48 | e portal_gloam_grove at=0,35 to=gloam_grove side=W, portal_abyss_rift at=95,35 to=abyss_rift side=E
- z north_forest_1 | title=Северная роща | size=96x72 | o berry_node:6 at=78,19, herb_node:6 at=76,55 | e portal_village at=47,71 to=village side=S, portal_north_forest_2 at=47,0 to=north_forest_2 side=N
- z north_forest_2 | title=Предгорья шахты | size=96x72 | s ash_crawler count=4 packs=1:22,28;1:30,28;1:74,20;1:72,50 | o herb_node:6 at=15,55, berry_node:6 at=82,35 | e portal_north_forest_1 at=47,71 to=north_forest_1 side=S, portal_mine at=47,0 to=mine side=N
- z west_meadow | title=Западные луга | size=96x72 | o herb_node:6 at=24,56, berry_node:6 at=76,16 | e portal_west_thicket at=0,35 to=west_thicket side=W, portal_village at=95,35 to=village side=E
- z west_thicket | title=Волчья чаща | size=96x72 | s shadow_hound count=8 packs=3:24,19;3:48,22;2:76,55 | o herb_node:6 at=20,58, berry_node:6 at=78,16 | e portal_west_canyon at=0,35 to=west_canyon side=W, portal_west_meadow at=95,35 to=west_meadow side=E
- z west_canyon | title=Каменное ущелье | size=96x72 | s ash_crawler count=9 packs=3:25,17;3:49,57;3:74,54 | o stone_node:6 at=24,58, ore_rock:4 at=74,16 | e portal_stoneford at=0,35 to=stoneford_village side=W, portal_west_thicket at=95,35 to=west_thicket side=E
- z stoneford_village | title=Каменный Брод | size=96x72 | e portal_west_canyon at=95,35 to=west_canyon side=E
- z east_ashlands | title=Выжженный кряж | size=96x72 | s gloam_stalker count=9 packs=3:25,55;3:49,46;3:75,19 | o ore_rock:3 at=22,15, crystal_node:3 at=76,55 | e portal_abyss_rift_west at=0,35 to=abyss_rift side=W, portal_east_spire at=95,35 to=east_spire side=E
- z east_spire | title=Кристальные шпили | size=96x72 | s crystal_golem count=8 packs=2:24,18;3:49,56;3:75,19 | o crystal_node:4 at=22,56, gold_ore_node:3 at=76,55 | e portal_east_ashlands at=0,35 to=east_ashlands side=W, portal_east_sanctum at=95,35 to=east_sanctum side=E
- z east_sanctum | title=Край Печати | size=96x72 | s abyss_reaver count=6 packs=1:26,17;1:30,19;1:26,53;1:30,55;1:66,35;1:72,35 | o gold_ore_node:3 at=48,13, crystal_node:4 at=48,58 | e portal_east_spire at=0,35 to=east_spire side=W
### Объекты карты, дома и интерьеры
- Схема объектов карты: MapLayout.OBJECTS[зона_карты] — массив записей {"type": id, "x": int, "y": int} в тайлах; спрайт, масштаб и коллизию типа задаёт main.gd (_build_zone_objects) — см. манифест obj ниже; MapLayout.get_zone_objects(зона) добавляет ключи zone, type, object, x, y.
- Живые примеры OBJECTS: экстерьер — {"type": "villager_house", "x": 36, "y": 15} (village); интерьер — {"type": "bed_decor", "x": 1, "y": 2} (marta_house_interior).
- obj guild_house | tex=res://assets/sprites_new/buildings/guild.png | size=8x6 | col=да || obj hero_house | tex=res://assets/sprites_new/buildings/house_hero.png | size=5x5 | col=да || obj villager_house | tex=res://assets/sprites_new/buildings/house.png | size=5x5 | col=да
- obj villager_house_2 | tex=res://assets/sprites_new/buildings/house_2.png | size=5x5 | col=да || obj villager_house_3 | tex=res://assets/sprites_new/buildings/house_3.png | size=5x5 | col=да || obj villager_house_4 | tex=res://assets/sprites_new/buildings/house_4.png | size=5x5 | col=да
- obj villager_house_5 | tex=res://assets/sprites_new/buildings/house_5.png | size=5x5 | col=да || obj stall | tex=res://assets/sprites_new/objects/stall.png | size=2x4 | col=да || obj bed | tex=res://assets/sprites_new/objects/bed.png | size=2x3 | col=да
- obj bed_decor | tex=res://assets/sprites_new/objects/bed.png | size=2x3 | col=да || obj table | tex=res://assets/sprites_new/objects/table.png | size=2x2 | col=да || obj chair | tex=res://assets/sprites_new/objects/chair.png | size=1x1 | col=да
- obj quest_board | tex=res://assets/sprites_new/objects/board.png | size=3x2 | col=да || obj shelf | tex=res://assets/sprites_new/objects/shelf.png | size=3x1 | col=да || obj plant_decor | tex=res://assets/sprites_new/objects/plant.png | size=1x1 | col=да
- obj potted_plant | tex=res://assets/sprites_new/objects/potted_plant.png | size=1x2 | col=да || obj barrel | tex=res://assets/sprites_new/objects/barrel.png | size=1x1 | col=да || obj crate | tex=res://assets/sprites_new/objects/crate.png | size=1x1 | col=да
- obj lantern | tex=res://assets/sprites_new/objects/lantern.png | size=1x3 | col=да || obj lamp | tex=res://assets/sprites_new/objects/lamp.png | size=1x1 | col=да || obj sign | tex=res://assets/sprites_new/objects/sign.png | size=1x2 | col=да
- obj well | tex=res://assets/sprites_new/objects/well.png | size=1x2 | col=да || obj fountain | tex=res://assets/sprites_new/objects/fountain.png | size=3x3 | col=да || obj fence_h | tex=res://assets/sprites_new/objects/fence.png | size=1x1 | col=да
- obj fence_v | tex=res://assets/sprites_new/objects/fence.png | size=1x1 | col=да || obj fence_post | tex=res://assets/sprites_new/objects/fence.png | size=1x1 | col=да || obj forge | tex=res://assets/sprites_new/objects/forge.png | size=2x4 | col=да
- obj anvil | tex=res://assets/sprites_new/objects/anvil.png | size=1x1 | col=да || obj workbench | tex=res://assets/sprites_new/objects/workbench.png | size=2x2 | col=да || obj cauldron | tex=res://assets/sprites_new/objects/cauldron.png | size=1x1 | col=да
- obj bookshelf | tex=res://assets/sprites_new/objects/bookshelf.png | size=2x2 | col=да || obj counter | tex=res://assets/sprites_new/objects/counter.png | size=2x2 | col=да || obj wall_swords | tex=res://assets/sprites_new/objects/wall_swords.png | size=2x1 | col=нет
- obj armor_shelf | tex=res://assets/sprites_new/objects/armor_shelf.png | size=1x2 | col=да
- houses village | guild_house 8x6 at=24,18 | hero_house 5x5 at=24,44 | villager_house 5x5 at=36,15;13,24 | villager_house_2 5x5 at=68,22;38,44 | villager_house_3 5x5 at=76,39;66,55 | villager_house_4 5x5 at=56,44 | villager_house_5 5x5 at=54,14
- z guild_interior | title=Гильдия авантюристов — зал | size=24x18 | spawn=11,15 | exit=door_exit at=11,17 back=village 28,25 | objects=quest_board:1,counter:1,chair:9,bookshelf:3,armor_shelf:1,wall_swords:2,table:3,lamp:5,barrel:2,crate:3,potted_plant:3
- z house_interior | title=Дом Антонио | size=18x14 | spawn=8,11 | exit=door_exit at=8,13 back=village 26,50 | objects=bed:1,lamp:2,bookshelf:1,potted_plant:1,table:1,chair:2,barrel:1,crate:2,home_workbench:1,home_alchemy:1,spellbook_stand:1
- z marta_house | title=Дом Марты | size=18x14 | spawn=8,11 | exit=door_exit at=8,13 back=village 70,28 | objects=bed_decor:1,lamp:1,table:1,chair:2,shelf:1,bookshelf:1,crate:3,barrel:2
- z tom_house | title=Дом Тома | size=18x14 | spawn=8,11 | exit=door_exit at=8,13 back=village 78,45 | objects=bed_decor:1,lamp:1,table:1,chair:2,shelf:1,workbench:1,crate:3,barrel:2
- z anna_house | title=Дом Анны | size=18x14 | spawn=8,11 | exit=door_exit at=8,13 back=village 58,50 | objects=bed_decor:1,lamp:1,table:1,chair:2,shelf:1,bookshelf:1,cauldron:1,potted_plant:4,barrel:2,crate:2
- z oleg_house | title=Дом Олега | size=18x14 | spawn=8,11 | exit=door_exit at=8,13 back=village 56,20 | objects=bed_decor:1,lamp:1,table:1,chair:2,bookshelf:1,forge:1,anvil:1,barrel:2,crate:2
- z boris_house | title=Дом Бориса | size=18x14 | spawn=8,11 | exit=door_exit at=8,13 back=village 38,21 | objects=bed_decor:1,lamp:1,table:1,chair:2,wall_swords:1,armor_shelf:1,crate:3,barrel:2
- z elder_house | title=Дом старосты | size=18x14 | spawn=8,11 | exit=door_exit at=8,13 back=village 40,50 | objects=bed_decor:1,lamp:1,table:1,chair:2,bookshelf:1,shelf:1,counter:1,potted_plant:2,barrel:1,crate:1
- z stoneford_inn_interior | title=Постоялый двор «У брода» | size=18x14 | spawn=8,11 | exit=door_exit at=8,13 back=stoneford_village 24,22 | objects=bed:1,lamp:2,counter:1,bookshelf:1,table:2,chair:4,barrel:1,crate:1,potted_plant:2
- z stoneford_forge_interior | title=Мастерская Каменного Брода | size=18x14 | spawn=8,11 | exit=door_exit at=8,13 back=stoneford_village 60,20 | objects=forge:1,anvil:1,home_workbench:1,armor_shelf:1,wall_swords:1,table:1,chair:2,lamp:1,barrel:1,crate:2
- z stoneford_herb_house | title=Травница Каменного Брода | size=18x14 | spawn=8,11 | exit=door_exit at=8,13 back=stoneford_village 30,54 | objects=home_alchemy:1,cauldron:1,bookshelf:1,shelf:1,lamp:1,table:1,chair:2,potted_plant:4,barrel:1
- Отдельных типов объектов нет: крыш, окон — дома ставятся цельными спрайтами (guild_house / hero_house / villager_house и варианты villager_house_2..5), крыши и окна отдельно не размещаются.
- Каркас интерьеров: стены строит код (_build_interior_walls в main.gd) — ряды y=0..1 непроходимы (спрайты TEX_WALL сегментами по 3 тайла), остальное поле проходимо; спавн героя и выход — в карточках z интерьеров выше.
### Данные и правила раскладки узлов (DEPOSITS)
- Схема: DEPOSITS = {zone: [{type, x, y}]} (scripts/data.gd); координаты — тайлы, (0,0) — левый верхний угол зоны 96×72; узлы в игре строятся из DEPOSITS, а не из объектов карты.
- counts forest | herb_node=6, berry_node=6 | всего=12 || counts forest_2 | berry_node=6, herb_node=6 | всего=12
- counts forest_3 | herb_node=6, berry_node=6 | всего=12 || counts north_forest_1 | berry_node=6, herb_node=6 | всего=12
- counts north_forest_2 | herb_node=6, berry_node=6 | всего=12 || counts hound_forest | herb_node=6, berry_node=6 | всего=12
- counts ash_wastes | stone_node=6, ore_rock=2, herb_node=5 | всего=13 || counts gloam_grove | berry_node=5, crystal_node=2, herb_node=5 | всего=12
- counts abyss_rift | gold_ore_node=2, crystal_node=3 | всего=5 || counts mine | stone_node=6, ore_rock=3, crystal_node=1 | всего=10
- counts mine_depths | ore_rock=3, crystal_node=2 | всего=5 || counts mine_depth_3 | ore_rock=3, crystal_node=2, gold_ore_node=3 | всего=8
- counts mine_depth_4 | ore_rock=2, crystal_node=3, gold_ore_node=2 | всего=7 || counts mine_depth_5 | crystal_node=2, gold_ore_node=3 | всего=5
- counts west_meadow | herb_node=6, berry_node=6 | всего=12 || counts west_thicket | herb_node=6, berry_node=6 | всего=12
- counts west_canyon | stone_node=6, ore_rock=4 | всего=10 || counts east_ashlands | ore_rock=3, crystal_node=3 | всего=6
- counts east_spire | crystal_node=4, gold_ore_node=3 | всего=7 || counts east_sanctum | gold_ore_node=3, crystal_node=4 | всего=7
- Итого узлов: 191. Состав типов зоны и количества выше зафиксированы: менять нельзя — меняется только раскладка клеток.
- Раскладка: тип в зоне делится не более чем на 2 кластера; узел — не дальше 2 тайлов от центра кластера по каждой оси; центры кластеров разных типов ≥20 тайлов друг от друга, одного типа ≥12; до порталов ≥8; на клетки дорог (roads ниже) узлы не ставить.
- Пещеры (mine, mine_depths, abyss_rift): ходить можно только по полу; узел — только на клетке, у которой есть ортогонально соседняя клетка пола (floor ниже).
- Арена abyss_rift: (56,24) — левый верхний угол, размер 25×25, центр (68,36); узлы внутри арены запрещены.
- floor mine: 46,0-48,71; 41,62-53,69; 40,30-54,42; 26,35-39,37; 13,30-25,42; 11,10-25,22; 17,23-19,29; 11,50-25,62; 17,43-19,49; 55,35-77,37; 68,9-84,23; 75,24-77,34; 75,38-77,45; 70,46-86,58
- floor mine_depths: 46,49-48,71; 41,62-53,69; 38,32-56,48; 46,17-48,31; 39,8-55,16; 46,0-48,7; 23,33-37,35; 8,28-22,41; 7,37-7,39; 3,36-6,40; 13,6-27,18; 17,19-19,27; 28,11-38,13; 57,33-72,35; 73,28-87,41; 88,37-88,39; 89,36-92,40; 67,6-81,18; 75,19-77,27; 56,11-66,13
- floor abyss_rift: 0,32-8,38; 9,34-55,36; 56,24-80,48; 33,22-35,33; 29,14-39,21; 33,37-35,50; 29,51-39,58; 67,12-69,23; 67,4-77,11; 67,49-69,60; 67,61-77,67; 81,34-95,36
- roads village: 40,30-56,42; 46,0-48,29; 57,35-95,37; 0,35-39,37; 46,43-48,54; 24,24-32,27; 27,28-29,34; 33,25-45,27; 36,20-45,22; 52,19-64,24; 49,20-51,22; 54,25-56,29; 57,27-73,29; 69,30-71,34; 72,38-74,44; 71,44-82,48; 22,51-66,53; 25,49-27,50; 39,49-41,50; 57,49-59,50; 20,38-22,52; 66,45-70,53
- roads forest: 0,34-30,36; 28,26-30,36; 28,26-66,28; 64,26-66,36; 64,34-95,36; 18,16-20,33; 47,29-49,54; 76,20-78,33
- roads ash_wastes: 0,34-40,36; 41,29-55,41; 56,34-95,36; 28,16-30,33; 24,37-26,55; 72,20-74,33
- roads gloam_grove: 0,34-40,36; 41,29-55,41; 56,34-95,36; 47,14-49,28; 47,42-49,56; 21,17-23,33; 17,37-19,55; 73,17-75,33; 73,37-75,55
## 5. Грабли (правила из истории багов)
- kind вне списка resource|weapon|armor|tool не стакается и сохраняется в сейв поштучно как gear. • Игроку никогда не показывать сырые id и ключи (item_name бери из Inventory.get_item_info(id)["name"]). • GamePause.pop_window(window_name) — ОДИН аргумент; push_window(window_name, node).
- Сигнал quest_completed(quest_id, reward) — ДВА аргумента; сигнала quest_taken не существует. • get_available_quests() возвращает только доступные задания (без активных и закрытых по рангу); все задания — в quests_db. • Золото — main.gold (int), это НЕ предмет инвентаря.
- Инструменты (kind=tool) экипируются в слот tool (рука героя): equip() выводит слот из kind; слоты weapon/tool/helmet/chest/shield. • Шансы лута и трофеев — доли 0..1, не проценты. • GuildSystem — экземпляр main.guild_system, не синглтон и не autoload; StoryQuests/Crafting/Achievements/Inventory/TimeSystem/GamePause/ZoneState — autoload.
- Экипировка при equip() УХОДИТ из сумки: get_count считает только сумку. • Расходники (зелья, эликсиры, еда) имеют kind=resource, отдельного типа potion/food нет. • get_phase() возвращает enum int, не строку; имя фазы — get_phase_name().
- Таймеры игровой логики при паузе: create_timer(t, false) — иначе тикают сквозь паузу. • Смерть = game over: BalanceSystem.death_gold_penalty и штраф +4 часа НЕ применять, сейв при смерти не перезаписывать. • Цены скупки BUYBACK в карточках NPC — номинальные: main.get_buyback_price клампит их к цене покупки у Марты − 1 (wood 2→1, stone 3→2, berry 2→1; со скидкой древа кламп ещё ниже).
- Узлы добычи в игре строятся из GuildData.DEPOSITS (scripts/data.gd), а не из объектов карты; добыча требует инструмент по GatheringRules (кирка/топор). • Монстры живут по одному виду на биом (BIOME_MONSTERS карты); уровней у монстров в игре нет — get_stats зовётся на базовом уровне. • ИСКЛЮЧЕНИЯ ИМЁН: ore_rock — id узла добычи, хотя без суффикса _node; не выдумывать iron_ore_node. house_interior — дом ГЕРОЯ; остальные дома жителей — <owner>_house (marta_house и т.д.); id hero_house_interior не существует. Id не образуются по шаблону: бери только из паспорта.
- У инструментов в базе ключа slot нет — слот tool выводится из kind=tool (Inventory.SLOTS = weapon/tool/helmet/chest/shield); поэтому в карточках предметов slot= у kind=T не выводится.
## 6. БЕЗ ЛЕГЕНДЫ (карточки с полями вне таблицы полей раздела 0; данные не выброшены — поле ждёт места в легенде)
- пусто
