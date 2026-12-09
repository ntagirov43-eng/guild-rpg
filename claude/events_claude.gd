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
signal monster_killed(monster_id: String, zone_id: String)

## Здоровье героя изменилось (урон, лечение, новый уровень).
signal hero_hp_changed(hp: int, max_hp: int)

## Герой погиб. Решение 2026-12-07 11:55: классический GAME OVER —
## экран «ВЫ ПОГИБЛИ» с кнопками «Загрузить сохранение» / «В титульный экран».
## killer_id — monster_id или "" если неизвестно.
signal hero_died(killer_id: String)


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

## Просьба надеть предмет. Слоты: weapon, helmet, chest, shield. Инструменты (kind=T) не надеваются.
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
