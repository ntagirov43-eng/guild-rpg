extends Node
# Общий пульт событий «Гильдии авантюристов» (Godot 4.7.2). Autoload с именем `Events`.
# Паспорт: BRIEF v022397.
#
# Только объявления сигналов: без данных, без игровой логики, без вызовов других систем.
# Регистрация: Project Settings → Globals → Autoload → путь к этому файлу, имя `Events`.
# class_name здесь НЕ добавлять: он конфликтует с именем автозагрузки.
#
# Правила:
#  • Факт — прошедшее время (monster_killed). Просьба — суффикс _requested (gold_change_requested).
#  • У каждого общего данного один владелец: золото — main.gold; предметы и экипировка — Inventory;
#    опыт, уровень и здоровье героя — хранитель «Прогресс» (заглушка). Читать можно у владельца,
#    менять — только просьбой к нему.
#  • id (предметы, монстры, зоны, NPC, задания, рецепты) — String из паспорта, без сокращений.
#  • reason / source / kind — короткая метка причины (StringName), напр. &"loot", &"trade_buy".
#  • Шансы — доли 0..1. Игроку сырые id не показывать (имя: Inventory.get_item_info(id)["name"]).

@warning_ignore_start("unused_signal")


# ───────────────────────── 1. МИР: старт, зоны, золото, NPC ─────────────────────────

## Началась новая игра (не загрузка). Системы ставят стартовые значения; золото 35 ставит владелец main.gold.
signal new_game_started()

## Герой перешёл между зонами (портал или дверь). zone_id — из паспорта: village, forest, house_interior и т. д.
signal zone_changed(from_zone: String, to_zone: String)

## Часть 2, ворота (ZoneGateSystem): просьба перейти из from_zone в to_zone
## (портал/перевал). Исполняет main.request_zone_change.
signal zone_transition_requested(from_zone: String, to_zone: String)

## Переход разрешён воротами (проверка ZoneGateSystem пройдена).
signal zone_transition_approved(from_zone: String, to_zone: String)

## Переход заблокирован воротами: reason — &"rank" / &"quest" / &"item",
## hint — человекочитаемая подсказка игроку (что не хватает).
signal zone_transition_blocked(from_zone: String, to_zone: String, reason: StringName, hint: String)

## Герой начал взаимодействие с NPC. kind: &"talk", &"shop", &"craft", &"enchant", &"heal", &"guild"
## (по role= и station= карточки NPC).
signal npc_interaction_started(npc_id: String, kind: StringName)

## Взаимодействие закончено (окно закрыто).
signal npc_interaction_ended(npc_id: String, kind: StringName)

## Просьба изменить золото (delta < 0 — списать). Исполняет владелец main.gold.
signal gold_change_requested(delta: int, reason: StringName)

## Золото изменилось. total — текущее значение main.gold, delta — на сколько.
signal gold_changed(total: int, delta: int, reason: StringName)


# ───────────────────────── 2. БОЙ И МОНСТРЫ ─────────────────────────

## Монстр убит героем. monster_id — из паспорта: shadow_hound, ash_crawler, gloam_stalker,
## crystal_golem, dread_miner, abyss_reaver.
signal monster_killed(monster_id: String, zone_id: String, world_pos: Vector2)

## Здоровье героя изменилось (урон, лечение, новый уровень).
signal hero_hp_changed(hp: int, max_hp: int)

## Зеркало hero_hp_changed под именем из части 2 (player_hp_changed):
## то же значение HP/макс. HP; шлётся вместе с hero_hp_changed из main.
signal player_hp_changed(hp: int, max_hp: int)

## Герой погиб. Решение пользователя 2026-12-07 11:55: «смерть — конец игры» —
## КЛАССИЧЕСКИЙ GAME OVER: экран «ВЫ ПОГИБЛИ» с кнопками «Загрузить
## сохранение» / «В титульный экран». Сейв НЕ стирается, lock не создаётся,
## штрафа нет, пробуждения дома нет.
## killer_id — monster_id или "" если неизвестно.
signal hero_died(killer_id: String)

## Этап 1, боевая система (CombatDamage / CombatStatusData):
## герой получил урон (amount — уже после защиты и барьера).
signal hero_damaged(amount: int, damage_type: int, is_crit: bool)

## Монстр получил урон (amount — уже после сопротивления).
signal monster_damaged(monster_id: String, amount: int, damage_type: int, is_crit: bool)

## Статус наложен: target_id — "hero" или monster_id; status_id — из
## CombatStatusData.StatusEffect; duration — секунды.
signal status_applied(target_id: String, status_id: int, duration: float)

## Этап 2, босс Разлома (BossAbyssController): Жнец Бездны перешёл
## в фазу phase (2 — на 65% HP, 3 — на 30% HP). monster_id — "abyss_reaver".
signal boss_phase_changed(monster_id: String, phase: int)

## Выносливость героя изменилась (спринт, удар, регенерация).
signal stamina_changed(current: float, max_value: float)


# ───────────────────────── 3. ОПЫТ И УРОВНИ ГЕРОЯ ─────────────────────────

## Герой получил опыт. source: &"quest", &"story" и т. п.
signal xp_gained(amount: int, source: StringName)

## Новый уровень героя (1..20).
signal hero_leveled_up(new_level: int)


# ───────────────────────── 4. ДОБЫЧА ─────────────────────────

## Герой хочет добыть ресурс на узле. node_type — id узла из паспорта: wood_node, stone_node,
## ore_rock, crystal_node, gold_ore_node, herb_node, berry_node.
signal gather_requested(node_type: String, zone_id: String)

## Добыча не удалась (напр. нет нужного инструмента). Предметы при успехе идут через item_gain_requested.
signal gather_failed(node_type: String, reason: StringName)


# ───────────────────────── 5. ИНВЕНТАРЬ И ЭКИПИРОВКА ─────────────────────────

## Просьба выдать предмет в сумку. source: &"loot", &"gather", &"trade", &"quest", &"craft" и т. п.
signal item_gain_requested(item_id: String, count: int, source: StringName)

## Просьба забрать предмет из сумки (сдача задания, продажа, расход на крафт).
signal item_remove_requested(item_id: String, count: int, reason: StringName)

## Предмет добавлен в сумку.
signal item_added(item_id: String, count: int, source: StringName)

## Предмет убран из сумки. Экипировка событий item_added/item_removed не вызывает.
signal item_removed(item_id: String, count: int, reason: StringName)

## Просьба надеть предмет. Слоты: weapon, tool, helmet, chest, shield.
## Инструменты (kind=T) надеваются в слот tool (рука героя).
signal equip_requested(item_id: String)

## Просьба снять предмет из слота.
signal unequip_requested(slot: String)

## Предмет надет (ушёл из сумки в слот).
signal item_equipped(slot: String, item_id: String)

## Предмет снят (вернулся в сумку).
signal item_unequipped(slot: String, item_id: String)

## Игрок нажал «использовать» на расходнике (kind=resource: зелье, эликсир, еда).
signal item_use_requested(item_id: String)

## Расходник использован и списан.
signal item_used(item_id: String)


# ───────────────────────── 6. ТОРГОВЛЯ ─────────────────────────

## Окно торговли: просьба купить одну единицу. merchant_id — NPC из паспорта (marta и др.).
signal trade_buy_requested(merchant_id: String, item_id: String)

## Окно торговли или инвентаря: просьба продать одну единицу.
signal trade_sell_requested(merchant_id: String, item_id: String)

## Окно торговли: просьба продать всё, что торговец берёт.
signal trade_sell_all_requested(merchant_id: String)

## Покупка состоялась. price — итоговая цена за единицу.
signal item_bought(merchant_id: String, item_id: String, price: int)

## Продажа состоялась. price — итоговая цена за единицу.
signal item_sold(merchant_id: String, item_id: String, price: int)

## Сделка отклонена. reason: &"rank", &"gold", &"daily_limit", &"not_accepted" и т. п.
signal trade_rejected(merchant_id: String, item_id: String, reason: StringName)


# ───────────────────────── 7. ДОСКА ЗАДАНИЙ (GuildSystem, QuestBoard) ─────────────────────────

## Окно доски: просьба взять задание.
signal quest_take_requested(quest_id: String)

## Задание взято. У GuildSystem такого сигнала нет — это событие объявляет сцена после take_quest() == true.
signal quest_taken(quest_id: String)

## Окно доски: просьба сдать задание.
signal quest_turn_in_requested(quest_id: String)

## Прогресс задания изменился (зеркало GuildSystem.quest_progress_updated).
signal quest_progress_updated(quest_id: String, current: int, required: int)

## Задание сдано (зеркало GuildSystem.quest_completed — ДВА аргумента).
## reward — {gold, exp, guild_points, item}; каждый владелец берёт из него свою часть.
signal quest_completed(quest_id: String, reward: Dictionary)

## Повышен ранг гильдии. new_rank — индекс ранга: F=0, E=1, D=2, C=3, B=4, A=5, S=6.
signal guild_rank_up(new_rank: int)

## Просьба сделать взнос в фонд гильдии у Эдварда (gold:250 -> gp:50, до 2 раз на ранг).
signal guild_donate_requested()

## Взнос принят: списано gold золота, начислено guild_points очков гильдии.
signal guild_donated(gold: int, guild_points: int)


# ───────────────────────── 8. СЮЖЕТНЫЕ ЗАДАНИЯ (StoryQuests) ─────────────────────────

## Сюжетное задание началось (story_01 … story_10).
signal story_quest_started(quest_id: String)

## Шаг сюжетного задания выполнен. step_index — номер шага в steps= карточки, с 0.
signal story_step_completed(quest_id: String, step_index: int)

## Сюжетное задание завершено. reward — тот же словарь: {gold, exp, guild_points, item}.
signal story_quest_completed(quest_id: String, reward: Dictionary)

## Снимок состояния сюжетных заданий (часть 2, ворота): completed — Array[String]
## сданных story_01..story_10, active — id активного или "". Шлёт main после
## старта/сдачи/загрузки сюжета; потребители — ZoneGateSystem (проверка ворот)
## и меню. Зеркало StoryQuests, не источник правды.
signal story_quests_synced(completed: Array, active: String)


# ───────────────────────── 9. ДИАЛОГИ (DialogWindow2) ─────────────────────────

## Просьба показать диалог. lines — реплики для DialogWindow2.show_dialogue.
signal dialogue_requested(npc_id: String, lines: Array)

## Диалог дочитан до конца (сработал on_done).
signal dialogue_finished(npc_id: String)


# ───────────────────────── 10. КРАФТ НА СТАНЦИЯХ ─────────────────────────

## Просьба скрафтить. station — значение константы CraftingStations: WORKBENCH, ALCHEMY или FORGE.
signal craft_requested(recipe_id: String, station: StringName)

## Крафт удался. result — словарь, который вернул CraftingStations.craft (при ok == true).
signal craft_completed(recipe_id: String, station: StringName, result: Dictionary)

## Крафт не удался. reason — ключ reason из ответа CraftingStations (игроку показывать текстом, не ключом).
signal craft_failed(recipe_id: String, station: StringName, reason: String)


# ───────────────────────── 11. ЗАЧАРОВАНИЕ (кузнец Олег) ─────────────────────────

## Просьба улучшить надетый предмет по рецепту upgrade_*. slot: weapon, helmet, chest или shield.
signal enchant_requested(recipe_id: String, slot: String)

## Улучшение применено.
signal enchant_applied(recipe_id: String, slot: String)

## Улучшение не удалось (нет материалов, пустой слот и т. п.).
signal enchant_failed(recipe_id: String, reason: StringName)


# ───────────────────────── 12. ДОСТИЖЕНИЯ (Achievements) ─────────────────────────

## Достижение получено. Список достижений в паспорте не описан.
signal achievement_unlocked(achievement_id: String)


# ───────────────────────── 13. ВРЕМЯ И СОН (TimeSystem) ─────────────────────────

## Наступил новый день (06:00). Зеркало TimeSystem.new_day.
signal day_started(day: int)

## Сменился игровой час. Зеркало TimeSystem.hour_changed.
signal hour_changed(hour: int)

## Сменилась фаза суток: 0 DAWN, 1 DAY, 2 DUSK, 3 NIGHT. Зеркало TimeSystem.phase_changed.
signal phase_changed(phase: int)

## Герой лёг спать (кровать в house_interior).
signal sleep_requested()

## Герой проспал minutes игровых минут; wake_day — день пробуждения.
signal hero_slept(minutes: int, wake_day: int)


# ───────────────────────── 14. ЖИТЕЛИ (ResidentLife) ─────────────────────────

## Житель прошёл через дверь. door_event — словарь из ResidentLife.update (формат в паспорте не описан).
signal resident_door_event(npc_id: String, door_event: Dictionary)

## Доверие к жителю изменилось (SocialVillageLife.add_trust).
## value — новое значение 0..100.
signal trust_changed(npc_id: String, value: int)


# ───────────────────────── 15. СОХРАНЕНИЯ ─────────────────────────

## Нажато «Сохранить» (pause_menu.save_pressed).
signal save_requested()

## Сбор данных: каждая система кладёт свой save_data() в data под своим ключом.
signal save_collect(data: Dictionary)

## Сохранение записано (ok == false — запись не удалась).
signal game_saved(ok: bool)

## Просьба загрузить сохранение.
signal load_requested()

## Раздача данных: каждая система берёт свой ключ и вызывает свой load_data().
signal load_apply(data: Dictionary)

## Загрузка закончена: системы могут продолжать работу.
signal game_loaded()


# ─────────────────── 16. ВРЕМЯ (зеркало TimeSystem) ───────────────────

## Прошла игровая минута (TimeSystem._tick_minute зеркалит сюда).
signal time_minute_passed(minutes: int)


# ─────────────────── 17. ОСВЕЖЕВАНИЕ (Skinning) ───────────────────

## Просьба освежевать тушу (main — по взаимодействию с тушей).
signal skin_corpse_requested(corpse_id: String)

## Туша появилась на земле (main рисует узел туши).
signal corpse_spawned(corpse_id: String, monster_id: String, world_pos: Vector2, zone_id: String)

## Туша убрана: reason — "skinned" / "expired" / "day_changed".
signal corpse_removed(corpse_id: String, reason: String)

## Туша освежевана: loot — {item_id: count}.
signal corpse_skinned(corpse_id: String, monster_id: String, loot: Dictionary)

## Освежевать нельзя: в сумке нет охотничьего ножа (message — подсказка игроку).
signal skinning_knife_required(corpse_id: String, message: String)


# ─────────────────── 18. ЗАКЛИНАНИЯ (Spells) ───────────────────

## Просьба открыть заклинание (сюжет/ранг/уровень — через main и StoryQuests).
signal spell_unlock_requested(spell_id: String)

## Заклинание открыто.
signal spell_unlocked(spell_id: String, title: String)

## Просьба поставить заклинание в слот (spellbook_stand у Антонио дома).
signal spell_equip_requested(slot_index: int, spell_id: String)

## Слоты изменились: slots — Array[String] из 3 ("" — пустой слот).
signal spell_slots_changed(slots: Array)

## Просьба сотворить заклинание из слота (клавиши 1/2/3 в main).
signal spell_cast_requested(spell_id: String, aim_dir: Vector2)

## Каст начался: мана списана, кулдаун пошёл.
signal spell_cast_started(spell_id: String, mp_cost: int, current_mp: int)

## Каст отклонён: reason — not_unlocked / not_equipped / cooldown / not_enough_mp.
signal spell_cast_rejected(spell_id: String, reason: String)

## Эффект заклинания для мира: payload — по карточке заклинания (damage,
## barrier_hp, defense_bonus, light_radius_tiles, crit_bonus, duration_sec...).
signal spell_effect_triggered(spell_id: String, payload: Dictionary)

## Мана изменилась (HUD/сообщения).
signal mana_changed(current_mp: int, max_mp: int)

## Герой в бою / вышел из боя (main: попадания по монстрам и урон по герою).
signal combat_state_changed(in_combat: bool)


# ─────────────────── 19. ШАХТА И КОПАНИЕ (Mining) ───────────────────

## Удар по копаемому камню dig_stone (main — по взаимодействию).
signal dig_stone_hit_requested(zone_id: String, cell: Vector2i)

## Камень повреждён, но не разбит: осталось hits_left из hits_needed.
signal dig_stone_damaged(zone_id: String, cell: Vector2i, hits_left: int, hits_needed: int)

## Камень разбит: клетка освобождается (main), loot уже выдан в сумку.
signal dig_stone_broken(zone_id: String, cell: Vector2i, loot: Dictionary)

## Удар по рудному узлу (API Mining; живая добыча узлов идёт через ResourceNode).
signal deposit_hit_requested(zone_id: String, deposit_type: String, cell: Vector2i)

## Узел добыт системой Mining: loot — {item_id: count}.
signal deposit_harvested(zone_id: String, deposit_type: String, cell: Vector2i, loot: Dictionary)

## Узлы Mining восстановились (день day). Живой респавн узлов — ZoneState.
signal deposits_respawned(day: int)

## Монстры зоны восстановились (объявлен для полноты API; живой респавн — ZoneState).
signal monsters_respawned(zone_id: String, day: int)

## Свет в шахте обновился: темнота зоны, множитель радиуса, источник, остаток секунд.
signal mine_light_updated(zone_id: String, darkness: float, radius_mult: float, source_item: String, time_left_sec: float)

## Копание отклонено: reason — "need_better_pickaxe".
signal mining_rejected(reason: String)


# ─────────────────── 20. НАСТРОЙКИ (Settings) ───────────────────

## Просьба изменить настройку (value — без типа: float/bool по ключу).
signal setting_change_requested(key: String, value)

## Настройка изменена (или все сброшены: key == ""): settings — полный словарь.
signal settings_changed(key: String, value, settings: Dictionary)

## Настройки загружены из user://settings.cfg при старте.
signal settings_loaded(settings: Dictionary)

## Просьба сбросить настройки к стандартным.
signal settings_reset_requested()


# ─────────────────── 21. ДРЕВО НАВЫКОВ И МЕНЮ (SkillTree / RpgMenu) ───────────────────

## Просьба изучить навык древа (RpgMenu → SkillTree).
signal skill_learn_requested(skill_id: StringName)

## Просьба сбросить древо с возвратом SP (в живом UI не вызывается; API системы).
signal skill_tree_reset_requested()

## Просьба прислать снимок состояния древа (skill_tree_synced в ответ).
signal skill_tree_sync_requested()

## Навык изучен. branch — ветка навыка, skill_data — его карточка каталога.
signal skill_learned(skill_id: StringName, branch: StringName, skill_data: Dictionary)

## Изучение отклонено: reason — человекочитаемая причина для игрока.
signal skill_learn_rejected(skill_id: StringName, reason: String)

## Очки навыков изменились: свободно available_sp, потрачено total_spent.
signal skill_points_changed(available_sp: int, total_spent: int)

## Суммарные бонусы древа изменились: {ключ_эффекта: float} — потребители
## (бой, Spells, Merchants, Mining, Skinning, крафт, Progress) кэшируют словарь.
signal skill_bonuses_changed(bonuses: Dictionary)

## Снимок состояния древа: {available_sp, spent_sp, learned: Array, bonuses}.
signal skill_tree_synced(state: Dictionary)

## Просьба переключить меню (Esc / экранная кнопка).
signal menu_toggle_requested()

## Просьба открыть меню на разделе section.
signal menu_open_requested(section: StringName)

## Просьба закрыть меню.
signal menu_close_requested()

## Снимок героя для меню от main: name/level/hp/max_hp/mp/max_mp/xp/xp_next/
## base_dmg/gear_dmg/gear_def/gold/rank_index/day/time_str/zone_title.
## max_hp и max_mp — ПОЛНЫЕ (бонусы древа уже внутри: их держат Progress и Spells).
signal menu_hero_state_synced(state: Dictionary)

## Меню открыто (main ставит окно в стек GamePause).
signal menu_opened()

## Меню закрыто (main снимает окно из стека GamePause).
signal menu_closed()

## Снимок сумки для меню: {item_id: count} (Inventory.get_bag).
signal inventory_synced(bag: Dictionary)

## Снимок экипировки для меню: equipped — {slot: item_id}, catalog — {item_id: {name, type}}.
signal equipment_synced(equipped: Dictionary, catalog: Dictionary)

## Снимок активных заданий для меню: [{title, progress}].
signal quests_synced(active_quests: Array)

## Просьба выйти в титульный экран (команда меню «На титульный»; исполняет main).
signal return_to_title_requested()


# ─────────────────── 22. РУБКА ЛЕСА И РУКА (TreeChopping / hand) ───────────────────

## Рука героя сменилась: hand_mode — axe/pickaxe/knife/sickle/weapon/hand,
## item_id — предмет в руке ("" — пустая рука, тогда действует оружие).
## Объявляет main при каждой смене экипировки; потребители — TreeChopping, Mining.
signal active_hand_changed(hand_mode: StringName, item_id: StringName)

## Удар топором по живому дереву (main — по действию руки рядом с деревом).
## tree_type — tree_leafy_whole / tree_pine_whole / tree_gloam_whole.
signal tree_hit_requested(zone_id: String, cell: Vector2i, tree_type: StringName)

## Дерево повреждено, но не срублено: осталось hits_left из max_hits.
signal tree_damaged(zone_id: String, cell: Vector2i, hits_left: int, max_hits: int)

## Дерево срублено: wood_amount древесины уже выдано через inventory_add_requested.
signal tree_felled(zone_id: String, cell: Vector2i, wood_amount: int)

## Рубка отклонена: reason — человекочитаемая причина для игрока
## (нет топора в руке, деревня — защищённая зона).
signal tree_chop_rejected(reason: String)

## Срубленные деревья отросли (день day). Живой респавн — TreeChopping.
signal trees_regrown(day: int)

## Просьба выдать предмет в сумку (TreeChopping, Mining и др.).
## source — метка источника (&"tree_chop" и т. п.); исполняет main.
signal inventory_add_requested(item_id: StringName, count: int, source: StringName)


# ─────────────────── 23. ИИ ДЕВ (MaidenLLM) ───────────────────

## RpgMenu → ForestMaidensSystem: сохранить конфиг живого ИИ.
## api_key — значение из поля ввода (пустая строка = оставить старый ключ).
signal llm_config_save_requested(api_key: String, base_url: String, model: String, enabled: bool)

## RpgMenu → ForestMaidensSystem: прислать текущий конфиг для заполнения полей.
signal llm_config_requested()

## ForestMaidensSystem → RpgMenu: текущий конфиг БЕЗ значения ключа.
## config — {"enabled": bool, "base_url": String, "model": String, "has_key": bool}.
signal llm_config_loaded(config: Dictionary)

## ForestMaidensSystem → RpgMenu: конфиг сохранён (ok == false — не удалось записать файл).
signal llm_config_saved(ok: bool)

## ForestMaidensSystem → UI/слушатели: дева предложила совет-команду из белого списка.
signal maiden_suggestion_offered(maiden_id: String, kind: String, text: String)

## Окно чата → ForestMaidensSystem: игрок принял совет девы (без авто-управления героем).
signal maiden_suggestion_accepted(maiden_id: String, kind: String, text: String)

## Окно чата → ForestMaidensSystem: игрок отклонил совет девы.
signal maiden_suggestion_declined(maiden_id: String, kind: String)

## Player → ForestMaidensSystem: игрок взмахнул оружием по деве (урон не наносится, срабатывает обида).
signal maiden_hit_requested(maiden_id: String, from_pos: Vector2)
