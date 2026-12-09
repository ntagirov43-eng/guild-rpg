# Выносливость v2 + Оборотень + волки — Gemini, 2026-12-07

Две ссылки от пользователя на ОДНУ тему (переделка выносливости, больше
волков, оборотень-преследователь с прыжками):
- v1: https://share.gemini.google/xPr4lzcR59YD (запрос «преследовать игрока
  по всей карте») — УСТАРЕЛА, не внедрять.
- v2: https://share.gemini.google/JeMSPDt8G0R4 (запрос «сразу при заходе в
  локацию находит игрока») — КАНДИДАТ на внедрение.
Это НЕ Этап 3 (дерево 4×25). Файлы v2 сохранены рядом:
`stamina_system_gemini.gd`, `werewolf_hunter_gemini.gd`,
`wolf_pack_spawner_gemini.gd`. Файлы v1 НЕ сохранены (только ссылка выше).

## Что делает пак (v2)

- **Новая выносливость** (`StaminaSystem`, RefCounted): обычные удары НЕ
  блокируются; при ≥10 ед. удар усиленный ×1.15 (−10 ед.); спринт 11/с,
  блокировка снимается при ≥8 ед.; рывок-уворот 26 ед., 0.22 с, 0.24 с
  неуязвимости, КД 0.55 с; реген 36/с стоя, 22/с на шагу, пауза 0.35 с;
  +25 ед. за убийство. Макс. 100 + 8/уровень (`sync_level`).
- **Оборотень** (`WerewolfHunter`, CharacterBody2D): 220 HP, урон 22,
  прыжок 30, скорость 138; при входе в зону берёт след по всей карте
  (Steering), прыжки 70–380 px (длина ≤230), замах 0.42 с, в воздухе
  0.38 с, дуга 48 px, круг приземления 46 px, передышка 0.45 с, КД
  прыжка 2.65 с; вой-предупреждение при входе; спрайт — gloam_stalker
  ×1.22 с багровой аурой (или свой werewolf.png, если положить).
  monster_id = "shadow_hound" (считается в волчью охоту).
  Награда сверх лута волка: stalker_claw ×1, hound_fang ×2, leather ×2,
  +45 золота, +120 XP (см. баг №1 ниже — XP считается дважды, чинить).
- **Волки**: +12 в hound_forest (итого 20), +8 в west_thicket (итого 16),
  стаями по 2–3 клетки; оборотень спавнится в самой дальней от входа
  точке из 3 кандидатов; всё через ZoneState (респавн 7 дней).

## ПРОВЕРКА (Muse, 2026-12-07 15:08) — v2 почти чистый, v1 битый

### v2: совпало с живым кодом
- `Steering`: class_name, статический AStar-грид — `Steering.new()` у
  оборотня РАБОТАЕТ на общей сетке; `world_to_cell` (92), `next_dir`
  (110), `report_motion` (171) — сигнатуры совпадают.
- `MonsterVisual`: `setup(frames, shadow_texture)` (212), `play_hurt`
  (293), `apply_move`, `play_attack`, `play_death`, `death_finished`,
  `stride_px`, `shadow_scale` — всё есть. Свой `_LeapIndicator`
  (Node2D + _draw) вместо выдуманных методов визуала — правильно.
- `GuildData.monster_frames_grid` (data 412), `shadow_texture` (305),
  `light_texture` (324) — есть; gloam_stalker.png 268×336 RGBA →
  кадры 67×84, та же схема, что monster.gd:133.
- `main.load_zone(zone_id, spawn_cell)` (1753), `_spawn_player` (2329),
  `_spawn_monster(cell, monster_id, spawn_id="")` (2349),
  `on_monster_killed(m: Node)` (3532), `cell_center` (1955),
  `clamp_actor` (1959), `note_attacker` (3409), `show_message` (4603),
  `get_player_damage` (1038), `roll_player_hit_damage` (1063),
  `get_player_defense` (1090), `absorb_spell_barrier` (1102),
  `get_move_speed_mult` (1130), `apply_lifesteal` (1136),
  `set_player_hp` (1160), `on_player_death` (3418),
  `play_attack_sound` (4599), `has_wall_between` (1735) — всё есть.
- `ZoneState.is_available` (zone_state 51); `Events.gold_change_requested`
  (events 48); `Progress.gain_xp(amount, source)` (progress 111);
  `Inventory.add_item` — тот же вызов, что у дев.
- `player.gd`: `SPRINT_MULT` 1.6 (51), `sprint_held` (52), `_visual`
  (65), `_dir` (67), `_cur_anim` (75), `_action_cooldown` (77),
  `_attack_anim_left` (78), `_flash_left` (79), `_update_blink` (384),
  `_update_facing` (403), `_play_anim` (422), `try_action` (449),
  `try_attack() -> bool` (483), `take_damage` (544), `is_dead` — var.
- Группы: `player` (player 91), `game` (main 584), `joystick`
  (joystick 17) — все есть; `_ready` оборотня находит игру через
  группу "game", порядок setup/add_child не ломает анонс.
- `on_monster_killed` читает `m.get("spawn_id"/"monster_id"/"xp_reward"/
  "monster_name"/"is_elite"/"is_boss")` — у оборотня ВСЕ эти поля есть;
  ZoneState.mark_dead сработает (респавн 7 дней); в конце сам шлёт
  `Events.monster_killed` — значит, возврат выносливости за убийство
  сработает и на оборотне, и задания/ачивки засчитают его как волка.

### v2: ЧИНИТЬ при внедрении (6 шт.)
1. **XP дважды.** `_die` делает `Progress.gain_xp(120)` напрямую, а
   потом вызывает `on_monster_killed`, который сам даёт
   `xp_reward − MONSTER_XP[shadow_hound]` (155−35=120) + ещё 35 базовых
   через событие. Итого 275 вместо 155. УБРАТЬ прямой `gain_xp(120)`
   из `_die` (оставить xp_reward=155). Золото и предметы «сверх лута
   волка» — задумано, не трогать (золото волка 5–9 + 45).
2. **`update_stamina` — 3 аргумента против 2 живых.**
   Живой `hud.update_stamina(current, max_value)` (hud 723).
   `_push_stamina_hud` зовёт её с 3-мя (`is_low`). Убрать 3-й аргумент
   (или расширить живую сигнатуру — решить при внедрении).
3. **`take_damage` игрока НЕЛЬЗЯ заменять целиком.** Живая сигнатура
   `take_damage(amount, from_pos=..., ...)` (player 544) — у Gemini
   версия с 1 аргументом; вызовы с 2+ аргументами (монстры) упадут.
   Вживлять только проверку `_stamina.is_invulnerable()` внутрь живой
   функции, остальное не трогать.
4. **`_physics_process` игрока — полная замена.** Сниппет Gemini — это
   весь метод заново; вживлять только дельту (тик стамины, рывок,
   усиленный удар), сверив построчно с живым методом, а не вставлять
   целиком.
5. **Подписка на убийство не показана.** В тексте сказано «в _ready()
   подпишись на Events.monster_killed → on_monster_killed», но кода
   _ready в сниппете нет. Добавить connect при внедрении, иначе +25
   за убийство не сработает.
6. **Кнопка «Рывок» — после GUI-пака.** Сниппет зовёт
   `GuildCardUI.make_dark_button` (появится только с GUI «как у
   Марты») и лепит кнопку абсолютными offset'ами. Вживлять после сдачи
   GUI, адаптировать под живой `_build_controls`.
- Мелочи: `STAMINA_PER_LEVEL` 8 против живых +5/уровень Этапа 1
  (на 20 ур.: 252 против 195) — решить при внедрении, по умолчанию
  оставить живые +5; `level: int = 3` и табличка «ур. 3» — уровни
  монстров ОТМЕНЕНЫ пользователем, табличку лучше без «ур.»;
  клетки волков/оборотня Gemini «проверила», но (18,12) от Луны (14,24)
  — ~12.6 тайла, а не ≥14, как заявлено; при внедрении сверить ВСЕ
  клетки с живой картой (пол/дорога/портал/дерево).
- `take_damage` оборотня: `hp -= amount` напрямую — мимо формулы
  Этапа 1 (защита/статусы). У оборотня защиты нет (0), но статусы
  (ожог/яд/кровотечение) на него не лягут — проверить при внедрении,
  `apply_stun` у него свой есть.

### v1: НЕ БРАТЬ (зафиксировано для истории)
- `_hit_player(p, damage)` — `damage` не определена (должно быть
  MELEE_DAMAGE). Жёсткий баг, проект не запустится.
- `MonsterVisual.new()` + `setup(tex, scale)`, `set_aura`,
  `set_crouch`, `set_leap_height`, `show_landing_circle`,
  `hide_landing_circle`, `play_land`, `flash_hit` — ничего этого нет
  (живой setup — `setup(frames, shadow_texture)`).
- `Events.monster_killed.emit(self, "", pos)` — первый аргумент должен
  быть String id, а не нода; `Events.death_finished` вообще нет
  (сигнал висит на MonsterVisual).
- `_game.add_gold` / `_game.add_item` не существуют; золото живёт через
  событие, предметы — через Inventory.
- Спавнер возвращает `{"id", "pos"}` — живой формат ZoneState
  `{"id": "type:x:y", "kind": "monster"}`; оборотень добавлялся
  напрямую через add_child мимо ZoneState (респавн каждый вход).
- `p.is_dead()` — это var, не метод; двойной `_build_visual` (в setup
  и в _ready). Стамина v1: плоский макс. 100 без роста за уровень.

## Хуки v2 (вставить при внедрении)

В `player.gd`: поле `var _stamina: StaminaSystem = StaminaSystem.new()`,
в `_ready()` подписка на `Events.monster_killed` (см. п.5 выше);
`try_dodge()` (см. код ниже), тик стамины в `_physics_process`,
`consume_attack_boost()` в `try_attack`, `restore_stamina_full()`,
`_push_stamina_hud()` → `hud.update_stamina(stamina, max_stamina)`
(2 аргумента — см. п.2).

```gdscript
func try_dodge() -> bool:
	if is_dead or (_game and bool(_game.get("ui_open"))):
		return false
	var iv := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var joy := get_tree().get_first_node_in_group("joystick")
	if joy and "output" in joy:
		iv += joy.output
	var face_vec := Vector2.DOWN
	match _dir:
		"up": face_vec = Vector2.UP
		"left": face_vec = Vector2.LEFT
		"right": face_vec = Vector2.RIGHT
	if _stamina.try_dodge(iv, face_vec):
		_push_stamina_hud()
		if _visual:
			_visual.modulate = Color(1.15, 1.25, 1.45, 0.82)
			var tw := create_tween()
			tw.tween_property(_visual, "modulate", Color.WHITE, StaminaSystem.DODGE_DURATION)
		return true
	return false
```

В `_physics_process` игрока (дельта, не замена целиком):
`sprint` — `(Input.is_action_pressed("sprint") or Input.is_key_pressed(KEY_SHIFT) or sprint_held) and moving`;
`_sprinting = want_sprint and _stamina.can_sprint()`;
`st_res = _stamina.tick(delta, moving, _sprinting)`;
если `st_res["changed"]` — `_push_stamina_hud()`;
если `st_res["dodging"]` — `velocity = st_res["dodge_vel"]`, иначе
обычное движение с `get_move_speed_mult()` и `SPRINT_MULT`;
`Input.is_key_pressed(KEY_SPACE)` → `try_dodge()`.

В `try_attack` игрока (дельта): после расчёта `dmg` —
`var power_mult: float = _stamina.consume_attack_boost()` и
`dmg = maxi(1, roundi(float(dmg) * power_mult))`, затем
`_push_stamina_hud()`.

В `set_hp_from_state(p_hp, p_max_hp)`: `max_hp = p_max_hp`,
`hp = clampi(p_hp, 0, p_max_hp)`,
`_stamina.sync_level(int(_game.get("player_level")), false)`,
`_push_stamina_hud()`.

В `hud.gd`, `_build_controls()` (после GUI-пака):
```gdscript
var btn_dodge := GuildCardUI.make_dark_button("Рывок", Vector2(96, 44), 16)
btn_dodge.anchor_left = 1.0
btn_dodge.anchor_top = 1.0
btn_dodge.anchor_right = 1.0
btn_dodge.anchor_bottom = 1.0
btn_dodge.offset_left = -110
btn_dodge.offset_top = -194
btn_dodge.offset_right = -14
btn_dodge.offset_bottom = -150
btn_dodge.button_down.connect(func() -> void:
	var p := get_tree().get_first_node_in_group("player")
	if p and p.has_method("try_dodge"):
		p.try_dodge())
add_child(btn_dodge)
```

В `main.gd`:
```gdscript
# В _register_zone_spawns(zone_id) перед ZoneState.register_zone(zone_id, spawns):
	spawns.append_array(WolfPackSpawner.get_extra_spawn_records(zone_id))
# В load_zone(zone_id, spawn_cell) сразу после _spawn_player(spawn_cell):
	WolfPackSpawner.spawn_for_zone(self, zone_id, spawn_cell)
```

## ОЧЕРЕДЬ
После GUI-пака и расширения на 10 зон (west_thicket нужен спавнеру —
до расширения его ветка мертва). РЕШЕНО пользователем 2026-12-07 15:20:
оборотень ПЕРВЫМ после расширения, девы ПОСЛЕ оборотня.
Не внедрять параллельно с GUI: трогает те же player.gd / hud.gd / main.gd.
