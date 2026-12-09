# ECONOMY.md — вся экономика Guild RPG (извлечено из живого кода, 2026-12-07)

Дата выгрузки: 2026-12-07. Версия BRIEF: **v7da185** (шапка `i55 m6 z26 r16 n7 q18 w6 p1`).

Источники: `claude/inventory_system_claude.gd` (база предметов, 55 шт.), `scripts/data.gd` (DEPOSITS, 137 узлов), `scripts/merchants.gd` (торговцы по типам, лимиты, цены с бонусами древа), `scripts/main.gd` (панель жителя и скупка BUYBACK, зачарование, донаты, обновление доски, лечение, legacy-магазин Марты, сейв экономики), `gemini/balance_system_gemini.gd` (sell_ratio, золото монстров), `gemini/monster_stats_gemini.gd` (лут), `gemini/guild_system_gemini.gd` (доска 8, ранги), `claude/story_quest_system_claude.gd` (сюжет 10), `claude/crafting_stations_claude.gd` + `claude/crafting_system_claude.gd` (крафт 16), `claude/gathering_rules_claude.gd` (добыча), `scripts/mining.gd` (dig_stone и рудные узлы), `scripts/skinning.gd` (освежевание), `scripts/skill_tree.gd` + `scripts/skill_tree_data.gd` (ценовые бонусы древа, SP).

Общие правила: базовая цена продажи в окно торговли = `floor(price × 0.5)` (BalanceSystem.SELL_PRICE_RATIO = 0.5, минимум 1); с бонусами древа — см. раздел 4. Стартовое золото героя = 35 (main.gd `var gold := 35`). Ранги гильдии по очкам (gp): F=0, E=100, D=300, C=700, B=1500, A=3000, **S=4500** (снижен аудитом экономики с 6000: максимум очков до story_10 — 4910, см. раздел 10). Индексы рангов: F=0 … S=6.

## 1. Все предметы (55)

Формат: i id | kind | статы | buy=цена покупки | sell=базовая цена продажи (окно торговли, без бонусов древа) | slot. Продажа через экран инвентаря (кнопка «Продать дубль» → `sell_one_item` в main.gd, только лишние копии надетого снаряжения) — всегда ровно базовая цена, без бонусов древа; в окне торговли цена выше за счёт sell_bonus_pct (раздел 4). `sell_all_resources()` в коде есть, но вызовов из игры не найдено.

### Ресурсы (kind=R, стакаются)

- i wood | kind=R | buy=2 | sell=1 — Древесина
- i stone | kind=R | buy=3 | sell=1 — Камень
- i ore | kind=R | buy=8 | sell=4 — Железная руда
- i herb | kind=R | buy=5 | sell=2 — Целебная трава
- i berry | kind=R | buy=2 | sell=1 — Ягоды (съесть нельзя)
- i crystal | kind=R | buy=25 | sell=12 — Кристалл
- i gold_ore | kind=R | buy=40 | sell=20 — Золотая руда
- i leather | kind=R | buy=10 | sell=5 — Кожа

### Расходники базового крафта (kind=R)

- i health_potion | kind=R | buy=30 | sell=15 | gives=heal 40 HP
- i greater_potion | kind=R | buy=80 | sell=40 | gives=heal 100 HP
- i battle_elixir | kind=R | buy=60 | sell=30 | gives=+5 урона на 60 с (бафф не стакается, повторный приём продлевает)

### Оружие (kind=W, slot=weapon, стат damage)

- i wooden_sword | kind=W | dmg=3 | buy=25 | sell=12 | slot=weapon
- i hunter_bow | kind=W | dmg=6 | buy=100 | sell=50 | slot=weapon (дальнего боя нет, бьёт как обычное оружие)
- i iron_sword | kind=W | dmg=7 | buy=120 | sell=60 | slot=weapon
- i steel_axe | kind=W | dmg=11 | buy=260 | sell=130 | slot=weapon (также топор tier=3 для добычи дерева, скорость 1.6)
- i mithril_sword | kind=W | dmg=16 | buy=1200 | sell=600 | slot=weapon
- i obsidian_blade | kind=W | dmg=22 | buy=2400 | sell=1200 | slot=weapon

### Броня (kind=A, стат defense)

- i leather_cap | kind=A | def=1 | buy=20 | sell=10 | slot=helmet
- i iron_helmet | kind=A | def=3 | buy=90 | sell=45 | slot=helmet
- i steel_helmet | kind=A | def=5 | buy=220 | sell=110 | slot=helmet
- i mithril_helmet | kind=A | def=8 | buy=800 | sell=400 | slot=helmet
- i leather_vest | kind=A | def=2 | buy=35 | sell=17 | slot=chest
- i chainmail | kind=A | def=5 | buy=150 | sell=75 | slot=chest
- i steel_plate | kind=A | def=9 | buy=400 | sell=200 | slot=chest
- i mithril_chainmail | kind=A | def=12 | buy=1100 | sell=550 | slot=chest
- i obsidian_plate | kind=A | def=16 | buy=2200 | sell=1100 | slot=chest
- i wooden_shield | kind=A | def=2 | buy=30 | sell=15 | slot=shield
- i iron_shield | kind=A | def=4 | buy=110 | sell=55 | slot=shield
- i tower_shield | kind=A | def=7 | buy=300 | sell=150 | slot=shield
- i obsidian_shield | kind=A | def=11 | buy=1600 | sell=800 | slot=shield

### Инструменты (kind=T; НЕ экипируются, засчитываются из сумки; steel_axe — из слота weapon)

- i tool_axe | kind=T | tool_tier=1 | buy=40 | sell=20 — топор для дерева, скорость добычи 1.0
- i pickaxe_wood | kind=T | tool_tier=1 | buy=30 | sell=15 — кирка, скорость 1.0
- i pickaxe_iron | kind=T | tool_tier=2 | buy=120 | sell=60 — кирка, скорость 1.35
- i pickaxe_steel | kind=T | tool_tier=3 | buy=300 | sell=150 — кирка, скорость 1.7
- i skinning_knife | kind=T | tool_tier=1 | buy=35 | sell=17 — охотничий нож для освежевания; продаётся у Тома с ранга F (см. раздел 4)
- i sickle | kind=T | yield_bonus=1 | buy=60 | sell=30 — +1 к выходу трав и ягод

### Трофеи монстров (kind=R)

- i hound_meat | kind=R | buy=8 | sell=4 — Окорок гончей
- i hound_fang | kind=R | buy=14 | sell=7 — Клык гончей
- i crawler_gland | kind=R | buy=10 | sell=5 — Едкая железа ползуна
- i stalker_claw | kind=R | buy=20 | sell=10 — Коготь сталкера
- i golem_core | kind=R | buy=40 | sell=20 — Ядро голема
- i miner_lamp | kind=R | buy=28 | sell=14 — Лампа рудокопа
- i reaper_essence | kind=R | buy=180 | sell=90 — Эссенция Жнеца

### Результаты крафта на станциях (kind=R)

- i torch_resin | kind=R | buy=6 | sell=3 | gives=свет ×1.25 на 8 игровых минут
- i lantern_miner | kind=R | buy=45 | sell=22 | gives=свет ×2 на 20 игровых минут
- i upgrade_handle | kind=R | attack_speed_pct=8 | buy=60 | sell=30 | gives=+8% к скорости атаки навсегда (применить из сумки)
- i potion_hp_greater | kind=R | buy=55 | sell=27 | gives=heal 120 HP
- i stew_hunter | kind=R | buy=40 | sell=20 | gives=heal 40 HP, +30 к макс. HP на 10 игровых минут
- i jelly_crawler | kind=R | buy=30 | sell=15 | gives=+15% к скорости добычи на 10 игровых минут
- i elixir_deepsight | kind=R | buy=70 | sell=35 | gives=свет ×2 на 5 игровых минут
- i elixir_abyss | kind=R | buy=300 | sell=150 | gives=+40% урона и 10% вампиризма на 3 игровых минуты
- i lockpick_stalker | kind=R | buy=25 | sell=12 | gives=вскрывает сундук глубин (сундуков в игре пока нет — предмет-заглушка)
- i upgrade_blade_fang | kind=R | dmg=6 | buy=120 | sell=60 | gives=+6 к урону навсегда
- i upgrade_armor_golem | kind=R | def=8 | buy=150 | sell=75 | gives=+8 к защите навсегда
- i upgrade_blade_abyss | kind=R | dmg=15, lifesteal_pct=8 | buy=600 | sell=300 | gives=+15 к урону и 8% вампиризма навсегда

Примечание: трофеи и результаты крафта в окне торговли — только продажа (списки TROPHY_IDS и STATION_ITEM_IDS в main.gd), купить их нельзя. В окне торговли Марты их тоже нельзя купить — они есть только в списках выкупа.

## 2. Рецепты (16; результат ×count за один крафт)

Станции: workbench = верстак Тома (station=tom), alchemy = алхимия Анны (station=anna), forge = кузня Олега (station=oleg). Реестр — CraftingStations.RECIPES. Домашние станции Антонио (верстак, алхимия, книга заклинаний) используют тот же реестр, подмножествами по станциям. Бонус древа craft_save_chance (максимум 0.30, см. раздел 4): каждый ингредиент с этим шансом не тратится при крафте (потребители — main.gd `craft_at_station` и CraftingSystem).

### Верстак Тома (workbench)

- r torch_resin | station=tom | from=wood:2,crawler_gland:1 | gives=torch_resin:3; свет ×1.25 на 8 мин
- r lantern_miner | station=tom | from=wood:3,crystal:1,miner_lamp:1 | gives=lantern_miner:1; свет ×2 на 20 мин
- r upgrade_handle | station=tom | from=wood:2,leather:2,stalker_claw:1 | gives=upgrade_handle:1; +8% к скорости атаки навсегда
- r leather_vest | station=tom | from=leather:4 | gives=leather_vest:1 (броня def=2)

### Алхимия Анны (alchemy)

- r health_potion | station=anna | from=herb:2,berry:1 | gives=health_potion:1; heal 40 HP
- r greater_potion | station=anna | from=herb:3,crystal:1 | gives=greater_potion:1; heal 100 HP
- r battle_elixir | station=anna | from=berry:3,crystal:1 | gives=battle_elixir:1; +5 урона на 60 с
- r potion_hp_greater | station=anna | from=herb:3,berry:1,crawler_gland:1 | gives=potion_hp_greater:1; heal 120 HP
- r stew_hunter | station=anna | from=hound_meat:2,herb:1,berry:2 | gives=stew_hunter:1; heal 40 HP, +30 макс. HP на 10 мин
- r jelly_crawler | station=anna | from=berry:3,crawler_gland:1 | gives=jelly_crawler:2; +15% к скорости добычи на 10 мин
- r elixir_deepsight | station=anna | from=herb:2,crystal:1,miner_lamp:1 | gives=elixir_deepsight:1; свет ×2 на 5 мин
- r elixir_abyss | station=anna | from=herb:3,crystal:2,reaper_essence:1 | gives=elixir_abyss:1; +40% урона, 10% вампиризма на 3 мин

### Кузня Олега (forge)

- r lockpick_stalker | station=oleg | from=ore:1,stalker_claw:1 | gives=lockpick_stalker:2; одноразовая отмычка (сундуков пока нет)
- r upgrade_blade_fang | station=oleg | from=ore:3,stone:1,hound_fang:2 | gives=upgrade_blade_fang:1; +6 к урону навсегда
- r upgrade_armor_golem | station=oleg | from=ore:4,stone:3,golem_core:1 | gives=upgrade_armor_golem:1; +8 к защите навсегда
- r upgrade_blade_abyss | station=oleg | from=ore:4,gold_ore:2,crystal:2,reaper_essence:1 | gives=upgrade_blade_abyss:1; +15 к урону и 8% вампиризма навсегда

Эффекты расходников при применении (main.gd STATION_USE + описания предметов): зелья лечат мгновенно (40/100/120 HP); battle_elixir +5 урона на 60 реальных секунд; факел/фонарь/эликсир зрения — временный свет (STATION_USE: torch_resin свет ×1.25 на 8 игровых минут, lantern_miner ×2 на 20, elixir_deepsight ×2 на 5); рагу — лечение + временный бонус макс. HP; желе — +15% к скорости добычи; эликсир Бездны — +40% урона и 10% вампиризма на 3 игровые минуты. Длительности света/баффов станций — игровые минуты (1 игровая минута = 1 реальная секунда по TimeSystem). Бонус древа potion_save_chance (0.20, навык h_u6_panacea): при применении зелья с этим шансом зелье не тратится (потребитель — main.gd).

## 3. Задания и награды

### Доска гильдии (8; reward = {gold, exp, guild_points, item})

Каждое задание доски — **одноразовое**: после сдачи повторный приём запрещён (`accept_quest` в main.gd проверяет `completed_quest_ids`); повтор возможен только через платное обновление доски у Эдварда (раздел 9), которое очищает `completed_quest_ids`.

- q f_supplies | rank=F | type=deliver | target=wood:8 | gives=gold:30, exp:25, gp:50
- q f_hunt | rank=F | type=kill | target=shadow_hound:3 | gives=gold:45, exp:35, gp:60
- q e_leather | rank=E | type=deliver | target=leather:3 | gives=gold:70, exp:50, gp:110, item:wooden_shield
- q e_herbs | rank=E | type=gather | target=herb:6 | gives=gold:55, exp:45, gp:100, item:iron_helmet
- q d_crystals | rank=D | type=gather | target=crystal:4 | gives=gold:120, exp:80, gp:200, item:steel_axe
- q d_gold | rank=D | type=deliver | target=gold_ore:2 | gives=gold:150, exp:95, gp:220
- q c_hunt | rank=C | type=kill | target=crystal_golem:2 | gives=gold:180, exp:120, gp:320, item:hunter_bow
- q c_leather | rank=C | type=deliver | target=leather:6 | gives=gold:200, exp:140, gp:400, item:chainmail

Суммарно по доске (один проход всех 8): gold **850**, exp **590**, gp **1460** (плюс 5 предметов выше).

### Сюжетные задания (10; reward = {gold, xp, guild_points, items}; сдаваемые предметы забираются, если не отмечено иное)

- q story_01 «Дом отца» | rank=F | giver=elder (Фёдор) | steps=иметь skinning_knife:1 (не забирается), сдать wood:6, berry:4; talk:elder | gives=gold:60, exp:40, gp:40, item:leather_cap
- q story_02 «Первая кровь» | rank=F | giver=edward | steps=kill shadow_hound:4, сдать leather:3, hound_meat:2 | gives=gold:95, exp:75, gp:60, item:leather_vest | открывает заклинание spark_bolt
- q story_03 «Путь в шахту» | rank=E | giver=marta | steps=kill ash_crawler:3, сдать stone:5, ore:4; talk:tom | gives=gold:160, exp:120, gp:90, item:iron_sword | открывает seal_light
- q story_04 «Клыки в сумерках» | rank=E | giver=edward | steps=kill gloam_stalker:5, сдать leather:5, stalker_claw:2, crystal:2 | gives=gold:230, exp:190, gp:110, item:iron_shield
- q story_05 «Глубина зовёт» | rank=D | giver=oleg | steps=kill crystal_golem:3, сдать crystal:4, ore:5 | gives=gold:380, exp:310, gp:180, item:chainmail
- q story_06 «Бригада Марко» | rank=D | giver=tom | steps=kill dread_miner:4, сдать miner_lamp:2, gold_ore:1; talk:edward | gives=gold:520, exp:440, gp:220, item:steel_axe | открывает flame_arc
- q story_07 «Перед глубиной» | rank=C | giver=anna | steps=kill dread_miner:5, сдать herb:6, crystal:4, gold_ore:2; talk:elder | gives=gold:900, exp:700, gp:450, item:steel_plate
- q story_08 «Золотое дно» | rank=B | giver=edward | steps=kill dread_miner:5, сдать gold_ore:4 | gives=gold:1400, exp:1000, gp:600, item:steel_helmet | открывает aegis_of_seal
- q story_09 «Стражи Разлома» | rank=A | giver=marta | steps=kill abyss_reaver:2, сдать gold_ore:6, crystal:8; talk:oleg | gives=gold:2200, exp:1600, gp:1000, item:tower_shield
- q story_10 «Якорь Печати» | rank=S | giver=edward | steps=kill abyss_reaver:1, сдать reaper_essence:1; talk:tom, talk:elder, talk:edward | gives=gold:4000, exp:2800, gp:1500, item:gold_ore:10

Суммарно по сюжету: gold **9945**, exp **7275**, gp **4250** (плюс предметы выше). Предложение из аудита part 2 (Фёдор дарит отцовский tool_axe в story_01) в коде **не реализовано**: story_01 требует только skinning_knife в сумке (купить у Тома за 35 з.), топор не выдаётся.

## 4. Продавцы и выкуп

Торговля идёт двумя живыми путями, не путать:

### 4.1. Окно торговли — торговцы по типам (scripts/merchants.gd, Autoload Merchants)

Шесть торговцев, у каждого своя категория и свой ассортимент; цены покупки = базовая цена предмета (раздел 1), с учётом скидки древа. Покупка гейтится по рангу (столбец rank в stock) и по дневному лимиту стока (daily_limit; 0 = без лимита). Фёдор (elder) не торгует вообще (`can_trade=false`, stock пуст).

- **Олег — «Кузнец — Оружие»** (village 47,17): stock F: wooden_sword:25; E: hunter_bow:100, iron_sword:120; D: steel_axe:260; B: mithril_sword:1200; A: obsidian_blade:2400. Лимит выкупа 8/день. Выкупает: всё своё оружие + ore, crystal, hound_fang, stalker_claw, upgrade_handle, upgrade_blade_fang, upgrade_blade_abyss.
- **Борис — «Сторож — Броня и щиты»** (village 43,40): stock F: leather_cap:20, wooden_shield:30, leather_vest:35; E: iron_helmet:90, iron_shield:110, chainmail:150; D: steel_helmet:220, tower_shield:300, steel_plate:400; B: mithril_helmet:800, mithril_chainmail:1100; A: obsidian_shield:1600, obsidian_plate:2200. Лимит выкупа 8/день. Выкупает: всю свою броню + leather, golem_core, upgrade_armor_golem.
- **Том — «Плотник — Инструменты»** (village 74,37): stock F: torch_resin:6, pickaxe_wood:30, skinning_knife:35, tool_axe:40; E: sickle:60, pickaxe_iron:120; D: lantern_miner:45, pickaxe_steel:300. Лимит выкупа 15/день. Выкупает: инструменты + wood, stone, torch_resin, lantern_miner, lockpick_stalker, miner_lamp, upgrade_handle.
- **Марта — «Торговка — Ресурсы»** (village 70,18): stock F: wood:2, berry:2, herb:5; E: stone:3, ore:8, leather:10; C: crystal:25 (лимит 3/день), gold_ore:40 (лимит 2/день). Лимит выкупа 40/день. Выкупает: все 8 ресурсов.
- **Анна — «Травница — Расходники»** (village 56,58): stock F: health_potion:30, stew_hunter:40; E: jelly_crawler:30, battle_elixir:60; D: greater_potion:80, elixir_deepsight:70; A: elixir_abyss:300. Лимит выкупа 25/день. Выкупает: все расходники + herb, berry, hound_meat, crawler_gland.
- **Эдвард — «Глава гильдии — Скупка добычи»** (guild_interior 10,3): stock пуст (ничего не продаёт). Лимит выкупа 6/день. Выкупает: gold_ore, hound_fang, stalker_claw, golem_core, miner_lamp, reaper_essence. Гейта по рангу у выкупа Эдварда в окне торговли **нет** (гейт «с ранга D» живёт только в панели жителя, см. 4.2).

Цена выкупа в окне торговли — единая для всех торговцев: `sell = floor(base × 0.5 × (1 + sell_bonus))`, минимум 1, где sell_bonus — суммарный бонус древа (см. ниже). Лимиты выкупа сбрасываются по `day_started`; состояние лимитов сохраняется в ключе `merchants` сейва (`daily_buyback_used`, `daily_stock_bought`).

### 4.2. Панель жителя — быстрая скупка по фиксированным ценам (main.gd BUYBACK + sell_to_resident)

Кнопки «Продать: … ×N за … з.» в панели разговора с жителем. Цены — номинальные из BUYBACK, но `get_buyback_price` клампит их к цене покупки этого предмета у Марты − 1 (часть 1); **эффективные цены ниже номинальных там, где номинал ≥ цены Марты**: wood 2→**1**, stone 3→**2**, berry 2→**1** (остальные — как в таблице). Цены не зависят от бонусов древа, кроме клампа (скидка древа снижает цену покупки у Марты — и кламп вместе с ней); у каждого товара свой дневной лимит (в штуках); сброс — в 06:00 нового дня (счётчики `buyback_used` в ключе `economy` сейва).

- n tom | wood:**1**/15 (номинал 2), stone:**2**/10 (номинал 3) (окно торговли дало бы wood 1, stone 1)
- n anna | herb:4/10, berry:**1**/15 (номинал 2) (окно торговли: herb 2, berry 1)
- n oleg | ore:6/8, crystal:18/3 (окно торговли: ore 4, crystal 12)
- n boris | leather:8/6 (окно торговли: 5)
- n edward | gold_ore:30/3 (окно торговли: 20) | условие: только с ранга D (`guild_rank_index >= 2`; кнопка заблокирована и подписана «с ранга D»)

### 4.3. Ценовые бонусы древа навыков (skill_tree_data.gd → merchants.gd)

Бонусы суммируются по всем изученным навыкам (SkillTree._recalculate_bonuses), кэш обновляется по сигналу `skill_bonuses_changed`.

| Бонус | Навыки | Сумма максимума | Потолок в коде | Формула |
|---|---|---|---|---|
| buy_discount_pct | 5 (h_u4_pilgrim_pace 0.05, h_u6_hero_oskolye 0.10, i_u2_haggle_buy 0.06, i_u4_merchant_trust 0.06, i_u6_tycoon 0.10) | **0.37** | **0.25** (merchants.gd `get_buy_price`) | buy = round(base × (1 − min(дисконт, 0.25))), минимум 1 |
| sell_bonus_pct | 5 (h_u5_guild_pillar 0.08, i_u1_haggle_sell 0.06, i_u4_merchant_trust 0.08, i_u5_guild_broker 0.10, i_u6_tycoon 0.15) | **0.47** | **0.40** (merchants.gd `get_sell_price`) | sell = floor(base × 0.5 × (1 + min(бонус, 0.40))), минимум 1 |
| buyback_limit_add | 3 (i_u3_trade_quota +4, i_u5_guild_broker +6, i_u6_tycoon +10) | **+20** | нет (лимит = базовый + бонус) | лимит выкупа торговца +20 шт/день максимум |
| craft_save_chance | 2 (i_u3_home_economy 0.12, i_u5_master_craft 0.18) | **0.30** | нет | каждый ингредиент при крафте с этим шансом не тратится |
| potion_save_chance | 1 (h_u6_panacea 0.20) | **0.20** | нет | при применении зелья с этим шансом зелье не тратится |

Анти-эксплойт (аудит part 2, уже в коде): без потолков связка «скидка 37% + выкуп 47%» печатала золото (мифрил: купить 756 → продать 882). С потолками и инвариантом `sell ≤ buy − 1` (при buy > 1) покупка-и-продажа тому же торговцу всегда убыточна. Пример на максимумах: mithril_sword base 1200 → купить 900 (скидка 25%), продать 840 (бонус 40%).

SP-экономика древа (живые значения до части 1, откат 2026-12-07; решение пользователя 12:59 — SP-правило части 1 не внедрять; замена дерева 3×36 на 4×25 — работа Этапа 3, не здесь): старт **2 SP**, **+3 SP за каждый уровень** героя, **+2 SP за каждый ранг** гильдии (F=0 … S=6); максимум за забег **71 SP** (ур. 20 + ранг S: 2 + 19×3 + 6×2). Цены навыков по ярусам **1/1/1/1/2/2** (ярусы 5–6 по 2 SP), полное дерево 3×36 = **144 SP** — купить всё нельзя даже на максимуме. Доступное SP = заработанное − потраченное (2+(lv−1)×3+rank×2−spent); старые сейвы при загрузке пересчитываются по той же формуле. Сброс дерева (skill_tree_reset_requested) возвращает все потраченные SP.

### 4.4. Legacy-магазин Марты (main.gd SHOP_GEAR_RANKS / SHOP_RES_RANKS / buy_item / get_shop_gear)

Остался в коде: ассортимент Марты по рангам (снаряжение F–A, ресурсы F/C с лимитами crystal 3/день, gold_ore 2/день) и функции `buy_item()` / `buy_resource()` / `get_shop_gear()` / `get_shop_resources()`. Вызовов из UI не найдено — живая торговля идёт через merchants.gd (раздел 4.1); `buy_item()` вызывается только из тестового скрипта `tools/take_screenshots.gd`, остальное — только автотестами. Живым из legacy-блока остался только `sell_one_item()` — он подключён к кнопке «Продать дубль» экрана инвентаря (только лишние копии надетого снаряжения, цена ровно базовая, без бонусов древа). В BRIEF v5e1e09 раздел «shop marta» описывает именно эту legacy-таблицу: предметы, цены и ранговые гейты совпадают с merchants.gd, но распределение по торговцам в паспорте не отражено (всё приписано Марте).

## 5. Монстры и дроп (Этап 2, 2026-12-07)

Золото — `MonsterHardcoreData.roll_gold` (диапазон из MONSTER_STATS; элитка ×2, босс 180–240, рудокоп ×1.10/1.20/1.30 по ярусам 3–5). Лут — единый ролл `MonsterHardcoreData.roll_loot` (ресурсы + трофеи вида + бонус элитки / лут босса); отдельный ролл TROPHY_LOOT убран, чтобы трофей не дублировался. Шкуры/мясо/железы/когти — только через освежевание туши (Skinning, см. ниже). Респавн монстров — через **7 игровых дней** (ZoneState.MONSTER_RESPAWN_DAYS; раньше в этом документе стояло «2 дня» — неверно).

Элитки: шанс **0.20** (детерминированно по `zone|spawn|day`), HP ×1.65, урон ×1.35, защита +20, скорость ×1.08, золото/опыт ×2, кулдаун спец-атаки ×0.85, гарантированный трофей вида, золотая аура + тинт. Босс — «Владыка Разлома — Жнец Бездны» (BOSS_ARENA 56,24; спавн 68,36): 1200 HP / 64 урона / 65 защиты / 950 опыта / 180–240 золота; 3 фазы (100/65/30%: кольцо, вспышка, тройной рывок + передышка 1.4 с, катаклизм); лут босса всегда: reaper_essence 1+, crystal 4+, gold_ore 3+.

| Монстр | HP / урон / защита / XP | Золото | Лут (ресурсы + трофеи, единый ролл) | Спавн (зона ×кол-во) |
|---|---|---|---|---|
| m shadow_hound «Теневая гончая» | 75 / 15 / 12 / 35 | 5–9 | crystal 1 (0.12), health_potion 1 (0.08), hound_fang 1 (0.28) | hound_forest ×8 |
| m ash_crawler «Пепельный ползун» | 95 / 18 / 28 / 42 | 7–12 | ore 1 (0.45), gold_ore 1 (0.30), torch_resin 1 (0.15) | ash_wastes ×9 |
| m gloam_stalker «Сумеречный сталкер» | 150 / 26 / 22 / 75 | 12–20 | crystal 1 (0.42), health_potion 1 (0.12) | gloam_grove ×9 |
| m crystal_golem «Кристальный голем» | 260 / 36 / 55 / 125 | 20–32 | crystal 1–3 (0.85), stone 2–3 (0.60), gold_ore 1–2 (0.45), golem_core 1 (0.25) | mine ×8 |
| m dread_miner «Проклятый рудокоп» | 340 / 44 / 42 / 185 | 30–46 | gold_ore 1–3 (0.85), ore 1–2 (0.50), crystal 1 (0.35), leather 1–2 (0.50), miner_lamp 1 (0.35) | mine_depths ×9, mine_depth_3 ×9, mine_depth_4 ×9, mine_depth_5 ×9 (всего 36) |
| m abyss_reaver «Жнец Бездны» | 460 / 56 / 58 / 290 | 50–75 | crystal 2–4 (0.90), gold_ore 2–3 (0.75), leather 2 (0.60), reaper_essence 1 (1.00, гарантированно) | abyss_rift ×6 + босс ×1 (68,36) |

### Зачистка зон: золото и опыт до/после Этапа 2 (матожидание)

Середина диапазона золота, элитки учтены средним множителем ×1.2 (20% ×2). Цены не менялись: iron_sword 120, steel_axe 260, mithril_sword 1200, obsidian_blade 2400.

| Зона | Золото до → после | Опыт до → после |
|---|---|---|
| hound_forest ×8 | 36 → 67 | 200 → 336 |
| ash_wastes ×9 | 54 → 103 | 270 → 454 |
| gloam_grove ×9 | 99 → 173 | 495 → 810 |
| mine ×8 | 156 → 250 | 760 → 1200 |
| mine_depths ×9 | 270 → 410 | 1305 → 1998 |
| mine_depth_3 ×9 | 270 → 451 | 1305 → 1998 |
| mine_depth_4 ×9 | 270 → 492 | 1305 → 1998 |
| mine_depth_5 ×9 | 270 → 534 | 1305 → 1998 |
| abyss_rift 6 + босс | 300 → 660 | 1380 → 3038 |
| **Итого полная зачистка** | **1725 → 3140 (×1.82)** | **8325 → 13830 (×1.66)** |

Вывод: доход вырос почти вдвое, но и монстры стали в ~1.7 раза живучее (гончая 45→75 HP, жнец 290→460) при том же уроне героя — время убийства и расход зелий растут пропорционально, поэтому ранняя экипировка приходит вовремя, а не раньше: iron_sword (120) — ~2 зачистки леса вместо ~4; steel_axe (260) — одна зачистка шахты; mithril (1200) — ~3 зачистки ярусов; obsidian (2400) — одна полная зачистка всех зон. Ранги (GP) от монстров не зависят: задания и сюжет не менялись, S=4500, честный максимум 4810 — достижимость рангов не изменилась. Ресурсный лут для крафта не просел: шансы crystal/gold_ore/leather сохранены (±0.05), плюс новые health_potion 0.08/0.12 и torch_resin 0.15.

### Освежевание (scripts/skinning.gd)

После убийства животного монстра (hound, crawler, stalker) остаётся туша (живёт 120 игровых минут или до смены дня). Для освежевания нужен skinning_knife в сумке (35 з. у Тома, ранг F). Голем, рудокоп и жнец не свежеются.

- shadow_hound: leather 1–2 (0.85), hound_meat 1–2 (0.75)
- ash_crawler: leather 1–2 (0.75), crawler_gland 1–2 (0.65)
- gloam_stalker: leather 1–2 (0.90), stalker_claw 1 (0.45)
- Если все броски провалились — гарантированно 1 leather.
- Бонусы древа: skinning_bonus_pct — каждая единица выхода с этим шансом даёт +1 (суммарный максимум — не подсчитан здесь, см. skill_tree_data.gd); trophy_bonus_chance — прибавляется к шансу трофейных позиций (crawler_gland, stalker_claw; hound_fang в освежевании не выпадает), шанс ограничен 1.0 сверху.

## 6. Узлы добычи

### 6.1. Узлы на карте (GuildData.DEPOSITS, scripts/data.gd) — всего 137

Инструмент ищется в сумке; steel_axe засчитывается и из слота weapon. Скорость инструментов: tool_axe 1.0, steel_axe 1.6 (tier=3), pickaxe_wood 1.0, pickaxe_iron 1.35, pickaxe_steel 1.7, sickle 1.0. Время узла делится на скорость инструмента. Серп даёт +1 к выходу только на herb_node и berry_node (yield_bonus). Узлы восстанавливаются через 1 игровой день (ZoneState).

| Узел | Ресурс (цена) | Инструмент | min_tier | Руками | Выход | Время базы, с | Где и сколько |
|---|---|---|---|---|---|---|---|
| o wood_node | wood (2) | axe | 1 | нет | 1–3 | 2.4 | **нет в DEPOSITS (0)** — часть 1: wood_node убраны, дерево только рубкой живых деревьев (tree_chopping.gd) |
| o stone_node | stone (3) | pickaxe | 1 | нет | 1–3 | 2.8 | ash_wastes:6, mine:6 (12) |
| o ore_rock | ore (8) | pickaxe | 1 | нет | 1–2 | 3.2 | ash_wastes:2, mine:3, mine_depths:3, mine_depth_3:3, mine_depth_4:2 (13) |
| o crystal_node | crystal (25) | pickaxe | 1 | нет | 1–2 | 3.6 | gloam_grove:2, abyss_rift:3, mine:1, mine_depths:2, mine_depth_3:2, mine_depth_4:3, mine_depth_5:2 (15) |
| o gold_ore_node | gold_ore (40) | pickaxe | 2 | нет | 1–2 | 4.0 | abyss_rift:2, mine_depth_3:3, mine_depth_4:2, mine_depth_5:3 (10) |
| o herb_node | herb (5) | sickle или руки | 1 | да | 1–2 (+1 с серпом) | 1.2 | forest:6, forest_2:6, forest_3:6, north_forest_1:6, north_forest_2:6, hound_forest:6, ash_wastes:5, gloam_grove:5 (46) |
| o berry_node | berry (2) | sickle или руки | 1 | да | 1–3 (+1 с серпом) | 1.0 | forest:6, forest_2:6, forest_3:6, north_forest_1:6, north_forest_2:6, hound_forest:6, gloam_grove:5 (41) |

Итого по типам: wood_node 0 (только рубка деревьев), herb_node 46, berry_node 41, stone_node 12, ore_rock 13, crystal_node 15, gold_ore_node 10. Всего 137. Рудных узлов (ore+crystal+gold_ore) — 38. Зон с узлами — 14 (в village узлов нет).

### 6.2. Копание камня и рудные узлы в шахте (scripts/mining.gd)

dig_stone (84 клетки в узких местах шахты): удары по слою — слой 1: 3 удара (нужна кирка tier 1), слой 2: 5 ударов (tier 2), слой 3: 7 ударов (tier 3). Бонус древа dig_hits_reduce уменьшает число ударов. Сломанный dig_stone даёт камень (слой 1: 1–2, слой 2: 2–3, слой 3: 3–4) плюс бонусный шанс руды по зоне:

- слой 1: mine ore 0.20; mine_depths ore 0.30
- слой 2: mine_depths ore 0.35, crystal 0.12; mine_depth_3 ore 0.40, crystal 0.20, gold_ore 0.08; mine_depth_4 ore 0.30, crystal 0.30, gold_ore 0.15
- слой 3: mine_depth_4 crystal 0.35, gold_ore 0.25; mine_depth_5 crystal 0.40, gold_ore 0.35

Бонусы древа прибавляются к этим шансам: ore_chance_add, crystal_bonus_chance, gold_ore_bonus_chance (суммарные максимумы — см. skill_tree_data.gd; клампов в mining.gd не найдено — шанс может превысить 1.0, что трактуется как гарантия + избыток не используется).

Рудные узлы шахты (Mining.DEPOSITS): stone_node — кирка tier 1, 3 удара, loot stone 2–3; ore_rock — tier 1, 4 удара, ore 1–2; crystal_node — tier 1, 5 ударов, crystal 1–2; gold_ore_node — tier 2, 6 ударов, gold_ore 1–2. Респавн узлов — 1 игровой день. Темнота шахты: mine 0.35, mine_depths 0.55, mine_depth_3 0.72, mine_depth_4 0.85, mine_depth_5 0.92. Свет: torch_resin 480 с ×1.25, lantern_miner 1200 с ×2.0, elixir_deepsight 300 с ×1.0 (длительности умножаются на 1 + torch_duration_pct древа).

## 7. Заточка (зачарование у Олега, ENCHANT_* в main.gd)

Улучшается надетый предмет (оружие или броня), уровни +0..+5 (ENCHANT_MAX=5). Бонус: +1 к главному стату предмета за уровень (damage у оружия, defense у брони). Без случайности и поломок. Цена перехода с текущего уровня на следующий:

| Шаг | Золото | Ресурсы |
|---|---|---|
| +0 → +1 | 200 | ore:2 |
| +1 → +2 | 400 | ore:3, crystal:1 |
| +2 → +3 | 700 | crystal:2, gold_ore:1 |
| +3 → +4 | 1100 | crystal:3, gold_ore:2 |
| +4 → +5 | 1500 | gold_ore:4 |

Итого полный путь +0→+5: **3900 золота, ore:5, crystal:6, gold_ore:7**. Уровни заточки хранятся в ключе `enchant` сейва.

## 8. Лечение у Анны (heal_at_anna / heal_cost в main.gd)

Полное восстановление HP на месте, без сохранения игры. Цена по рангу гильдии: **F–E 25, D–C 50, B–S 100 золота**. Кнопка заблокирована, если HP полное или не хватает золота. Лечение — в панели жителя Анны (отдельного окна нет).

## 9. Обновление доски (refresh_board_paid у Эдварда, main.gd)

Доступно с ранга C. Цена: **200 золота на ранге C, 350 на рангах B и выше**. Эффект: очищает `completed_quest_ids` — выполненные контракты доски снова можно брать и сдавать (единственный способ повторить задание доски). Цена поднята аудитом экономики: при 100/250 самый прибыльный повтор (c_leather: кожа 60 з. → награда 200 з.) давал +40 з. и +400 очков за цикл без дневного лимита; при 200/350 каждый повтор убыточен по золоту (сток, а не источник). Примечание: комментарий в коде над функцией до сих пор гласит «100 з. (ранг C) / 250 з. (B и выше)» — текст устарел, живые цены 200/350.

## 10. Сводка потоков золота

### Источники золота

- Стартовое золото: 35.
- Награды заданий: доска 850 з. (один проход), сюжет 9945 з. (подробно — раздел 3).
- Золото с монстров: 3–60 за убийство по виду (раздел 5).
- Продажа: окно торговли (с бонусами древа), экран инвентаря (ровно 50%), панель жителя (фиксированные цены, раздел 4).
- Добыча и крафт на продажу: ресурсы и результаты крафта продаются по ценам раздела 1.
- Других регулярных источников золота в коде не найдено: аренда, налоги, ежедневные выплаты, пассивный доход отсутствуют (предложения о саде/конденсаторе/инвестициях — только в документе part 3, в коде их нет).

### Стоки золота

- Покупки у торговцев: снаряжение до 2400 з. за предмет, расходники, инструменты; редкие ресурсы у Марты с дневными лимитами.
- Заточка: 3900 з. за полный путь +0→+5 одного предмета (раздел 7).
- Взнос в фонд гильдии у Эдварда: 250 з. → +50 gp, максимум 2 взноса на каждый ранг (счётчик `donations_by_rank` в сейве).
- Обновление доски: 200/350 з. за сброс (раздел 9).
- Лечение у Анны: 25/50/100 з. по рангу (раздел 8).

### Математика очков гильдии (достижимость ранга S)

Пороги: F=0, E=100, D=300, C=700, B=1500, A=3000, S=4500.

- Сюжет 01–09: 2750 gp; сюжет 10: 1500 gp (требует ранг S).
- Доска (один проход всех 8): 1460 gp.
- Взносы: максимум 2 × 7 рангов × 50 = 700 gp.
- **Максимум до story_10: 2750 + 1460 + 700 = 4910 gp** — ранг S (4500) достижим честной игрой с запасом 410 gp. Общий максимум с story_10: 6410 gp.
- Проверка циклов (тест `tests/econ_audit_probe.gd`): первый цикл f_supplies даёт +14 з. (купить 8 wood за 16 → награда 30) и +50 gp; повтор без платного обновления запрещён.

### Смерть и сохранения экономики

- Смерть = **перманентная смерть** (permadeath): при смерти Saves пишет `user://permadeath.lock`, удаляет сейв и .tmp; запись и загрузка при локе запрещены навсегда; при загрузке с локом игра не стартует — только фото жнеца. Старое правило «смерть = game over, продолжить загрузкой» отменено. В BalanceSystem остался неиспользуемый расчёт death_gold_penalty (10% золота, максимум 250) — игрой не применяется.
- В сейве экономика живёт в двух ключах: `economy` (main.gd: `buyback_used` — панель жителя, `shop_bought` — legacy-лимиты Марты, `donations` — взносы по рангам) и `merchants` (Merchants.save_data: `daily_buyback_used`, `daily_stock_bought` — лимиты окна торговли). Оба сбрасываются по `day_started` (новый день в 06:00 / сон).

## Приложение А. Сверка с BRIEF.md (v5e1e09)

Что в паспорте есть и СОВПАДАЕТ с кодом (проверено построчно):

- Все 55 предметов: id, kind, статы (dmg/def), цены — совпадают (47 карточек в разделе 3 + 8 в разделе «БЕЗ ЛЕГЕНДЫ»: инструменты с tool_tier/yield_bonus, upgrade_handle, upgrade_blade_abyss, skinning_knife).
- Монстры: hp, xp, золото (диапазоны), весь лут и трофеи с шансами — совпадают.
- Узлы добычи: типы, инструменты, min_tier — совпадают; counts по зонам в паспорте не выведены отдельно (DEPOSITS — 178 узлов, см. раздел 6).
- Рецепты: все 16, ингредиенты и станции — совпадают.
- Магазин Марты (legacy-таблица SHOP_*): ассортимент снаряжения и ресурсов по рангам, все цены, лимиты crystal 3/день и gold_ore 2/день с ранга C — совпадают с main.gd.
- Выкуп жителями (панель, BUYBACK): все цены и дневные лимиты по 5 NPC — в паспорте не выведены (пробел, см. ниже).
- Донат Эдварду 250→50 gp, максимум 2 на ранг — совпадает (в паспорте — в карточке NPC? не выведено отдельно, см. ниже).
- Задания доски (8) и сюжета (10): цели, дающие, шаги и все награды gold/exp/gp/item — совпадают.
- Пороги рангов F=0, E=100, D=300, C=700, B=1500, A=3000, S=4500 — совпадают.
- Стартовое золото 35 — совпадает.

Чего в паспорте НЕТ (пробелы, не противоречия) — те же 7, что в прошлой выгрузке, плюс новые:

1. Зачарование: в BRIEF у Олега только `role=enchant` — таблицы цен (200/400/700/1100/1500 золота и ресурсы по шагам) и правила бонуса (+1 к стату за уровень, максимум +5) в паспорте нет.
2. Платное обновление доски у Эдварда (с ранга C: 200, на B+ 350 золота) в паспорте не упомянуто.
3. Лечение у Анны за золото (25/50/100 по рангу) — в паспорте только `role=heal`, цен нет.
4. sell_ratio 0.5: в карточках предметов паспорта только цена покупки; цены продажи и формула sell_price (max(1, floor(price×0.5))) в BRIEF не выведены.
5. Добыча: выходы узлов (min-max), базовые времена и скорости инструментов в паспорте отсутствуют — есть только tool, min_tier и counts.
6. Гейт выкупа Эдварда: скупка gold_ore только с ранга D (панель жителя) — в карточке NPC паспорта не отражён.
7. Длительности и точные эффекты расходников станций в паспорте даны только текстом в gives= рецептов; числовые параметры STATION_USE (минуты света, +30 макс. HP рагу и т.п.) не выведены отдельными полями.
8. НОВОЕ: торговцы по типам (merchants.gd) — в паспорте вся торговля приписана Марте (legacy-таблица SHOP_*); распределение ассортимента по Олегу/Борису/Тому/Марте/Анне/Эдварду, лимиты выкупа окна торговли (8/8/15/40/25/6) и ценовые бонусы древа с клампами (0.25/0.40) в паспорте отсутствуют.
9. НОВОЕ: освежевание (skinning_knife, таблицы SKINNABLE, TTL туш 120 минут) и копание dig_stone (слои, удары, бонусные шансы руды) в паспорте отсутствуют.
10. НОВОЕ: одноразовость заданий доски и её связь с платным обновлением в паспорте не отражены.

Противоречий паспорта с кодом по экономике не найдено: ни одной цены, награды, шанса или лимита, где BRIEF расходился бы с живым кодом.

## Приложение Б. Что изменилось с прошлой выгрузки (2026-12-06 → 2026-12-07)

- **Торговцы по типам**: вместо одной Марты на всё — 6 торговцев (Олег — оружие, Борис — броня, Том — инструменты, Марта — ресурсы, Анна — расходники, Эдвард — только скупка добычи) плюс староста Фёдор без торговли. Ассортимент и цены те же, что были у Марты, но распределены по категориям; у Тома в продаже skinning_knife (35 з., ранг F) и свет (torch_resin, lantern_miner); у Анны — все зелья.
- **Два пути выкупа**: к фиксированным ценам панели жителя (BUYBACK, main.gd — без изменений) добавилось окно торговли с единой ценой 50% и бонусами древа; лимиты выкупа окна торговли — счётчики штук в день (8/8/15/40/25/6), а не лимиты по товарам.
- **Ценовые бонусы древа**: buy_discount_pct (максимум 0.37, кламп 0.25), sell_bonus_pct (максимум 0.47, кламп 0.40), buyback_limit_add (максимум +20, без клампа), craft_save_chance (0.30), potion_save_chance (0.20) — все с живыми потребителями; инвариант sell ≤ buy − 1 закрывает эксплойт «купил–продал дороже».
- **Ранг S снижен с 6000 до 4500** (фикс аудита экономики: при пороге 6000 ранг S был недостижим; максимум очков до story_10 по живому коду — 4910 = 2750 сюжет + 1460 доска + 700 взносы, включая 2 взноса на ранге S; аудит part 2 считал 4810, не учтя взносы на ранге S). Запас до порога 4500 — 410 gp.
- **Новая цепочка сюжета**: дающие и шаги изменились (story_05 — Олег, story_07 — Анна; шаги story_03/05/06/07/08 переписаны под освежевание и dig_stone); story_01 требует skinning_knife в сумке; награда story_10 — gold_ore:10 (было 20). Суммы сюжета: gold 9945, exp 7275, gp 4250 (в прошлой выгрузке суммы были посчитаны неверно: 11865/8410/4025).
- **Задания доски — одноразовые**: повторный приём после сдачи запрещён; повтор только через платное обновление доски (200 з. на ранге C, 350 на B+ — цена поднята аудитом с 100/250).
- **skinning_knife**: новый предмет (tool, tier 1, 35 з.), система освежевания с таблицами SKINNABLE и TTL туш 120 минут.
- **Карта и узлы**: 26 зон (18 открытых 96×72 + 8 интерьеров, +3 перевала ash/gloam/abyss_approach из части 2); DEPOSITS — 137 узлов (было 178 с wood_node: wood_node убраны частью 1, дерево — только рубка живых деревьев); рудные узлы перераспределены вглубь (ore_rock 13, crystal_node 15, gold_ore_node 10 — всего рудных 38); dig_stone — 84 клетки, 3 слоя (3/5/7 ударов).
- **Монстры**: спавны переехали — гончие в hound_forest ×8, рудокопы ×9 на каждом из 4 уровней шахты (всего 36); статы, золото, лут и трофеи не изменились.
- **Смерть**: классический GAME OVER (решение пользователя 2026-12-07 11:55: экран «ВЫ ПОГИБЛИ», кнопки «Загрузить сохранение» / «В титульный экран», сейв цел, штрафа нет). Пермасмерть (permadeath.lock, удаление сейва, экран жнеца) и мягкое восстановление (recovery) — отменены, в живом коде их нет.
- **Исправлены расхождения описаний навыков с эффектами** (аудит part 2): h_u6_panacea — potion_save_chance 0.20; h_c1_shield_hand — shield_def 2.0 (только со щитом); m_c4_flame_wide — flame_arc_range_add 0.5; h_c5_purity_leech — abyss_dmg_pct 0.20; m_c5_aegis_thorns — описание приведено к эффекту (только +25% к прочности барьеров, thorns_dmg_pct в каталоге нет).
- **В паспорте по-прежнему нет экономики** (приложение А, пункты 1–10). Генератор паспорта обновлён 2026-12-07 (слот tool, NPC, wood_node→trees, кламп скупки), но экономика в BRIEF не выгружается.

## Приложение В. Числа, не найденные в коде

- Суммарные максимумы бонусов древа skinning_bonus_pct, ore_chance_add, crystal_bonus_chance, gold_ore_bonus_chance, trophy_bonus_chance, dig_hits_reduce, torch_duration_pct — в skill_tree_data.gd они есть как eff отдельных навыков, но сводные максимумы по всему каталогу для этого документа не подсчитывались (подсчитаны только ценовые: buy_discount 0.37, sell_bonus 0.47, buyback_limit_add +20, craft_save 0.30, potion_save 0.20).
- Точное число навыков, дающих каждый из перечисленных в предыдущем пункте бонусов, — не подсчитано.
- Клампы шансов в mining.gd для ore_chance_add / crystal_bonus_chance / gold_ore_bonus_chance — не найдены в коде (шанс может превышать 1.0).
