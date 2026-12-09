# Глянцевые желейные кнопки JellyUI — Gemini, 2026-12-07

Источник: https://share.gemini.google/LTK0Sp2TnMZj (запрос пользователя:
«Кнопки вот такое» + 2 референса + main.gd). Это НЕ Этап 3.
Файл сохранён: `jelly_ui_gloss_gemini.gd` (полная замена
`scripts/jelly_ui.gd`).

## Что делает пак

- **Новый JellyUI на GPU-шейдере**: SDF-шейдер на ColorRect позади
  кнопки — полупрозрачный градиент, светящееся ядро, верхний
  глянцевый купол, белые капли-блики (левый верх + правый низ),
  искорки-пузырьки, сочная рамка, тень; hover/press/disabled —
  uniform'ами. Текст и иконки остаются чёткими (рисуются поверх).
- **Палитры**: blue, green, orange, red, purple + алиасы gold
  (= orange), indigo (= blue, радиус 14), emerald (= green),
  hud_pill (= blue, pill), hud_action (= orange, pill).
- **Физика как раньше**: squash & stretch, отскок при отпускании,
  «дыхание» idle_breathe; вибрация на мобильном (10 мс).
- **Авто-красный**: `attach_recursive` красит кнопки «Закрыть» /
  «Отмена» / «x» в red.
- **Новое**: `style_progress_bar(bar, preset)` — глянцевая капсула
  для HP/выносливости.
- **Хуки**: `guild_card_ui.gd` — заменить `make_gold_button` /
  `make_dark_button` (зелёный для «сделать»/«лечит»/«принят», красный
  для «закрыт»/«отмен», иначе оранжевый/синий); `hud.gd` в
  `_build_controls()` — `attach_button(_btn_hand, orange, true, true)`,
  `_btn_hand_switch` purple, `_btn_sprint` blue,
  `style_progress_bar(_hp_bar, green)`,
  `style_progress_bar(_stamina_bar, orange)`. Торговля Марты и экран
  смерти перекрашиваются сами через живые `attach_recursive` /
  `attach_button(..., "gold")` в main.gd.

## ПРОВЕРКА (Muse, 2026-12-07 15:22) — почти чистое

- Живые вызовы JellyUI (все с 2 аргументами): hud 329
  `attach_recursive(self, "hud_action")`; main 3493/3494
  `attach_button(load_btn/title_btn, "gold")`, 3720/3726
  `attach_recursive(_trade_window, "gold")`; rpg_menu 136/167
  `attach_recursive(_root_control, "indigo")`; guild_card_ui 97
  `attach_button(btn, "gold")`, 114 `attach_button(btn, "hud_pill")`.
  Все 5 живых пресетов (indigo/gold/emerald/hud_pill/hud_action) есть
  в новом PRESETS — совпало.
- Новая сигнатура `attach_button(btn, preset=&"blue", apply_style=true,
  idle_breathe=false)` обратно совместима с живыми 2-аргументными
  вызовами; `_resolve_preset` принимает String и StringName.
- `preset_for` и `detach_button`/`detach_recursive` из живого файла
  НИГДЕ не вызываются вне jelly_ui.gd — их отсутствие в новом файле
  не ломает ничего.
- Цели hud-хука есть живьём: `_btn_hand`, `_btn_hand_switch`,
  `_btn_sprint`, `_hp_bar`, `_stamina_bar` (hud 21–34).
- Godot 4.7.2 проверен headless: у Button ЕСТЬ сигнал `draw`
  (значит, `btn.draw.connect(sync_all)` работает), `resized` есть,
  `Input.vibrate_handheld` есть, шейдер компилируется.
- «trade_window» отдельным файлом не существует — торговля живёт в
  main.gd, вызовы `attach_recursive(_trade_window, ...)` там же.

### Флаги (3 шт.)
1. **Конфликт с GUI-паком.** GUI-агент ПРЯМО СЕЙЧАС правит hud.gd и
   уже создал guild_card_ui.gd (make_gold_button 132×46,
   make_dark_button 108×40). Глосс-пак правит ТЕ ЖЕ файлы
   (размеры кнопок у Gemini другие: 138×46 / 114×42). Внедрять
   ТОЛЬКО после сдачи GUI-пака, поверх его результата.
2. **3-й аргумент `attach_button(btn, preset, false)`.** В паке GUI
   от Gemini такой вызов был (флаг в gui_marta_mapfix_user.md). В
   НОВОМ файле 3-й аргумент = `apply_style`: `false` = физика без
   глянца. После внедрения глосса все 3-аргументные вызовы
   перепроверить — что там имелось в виду.
3. **Дефолтный пресет сменился** с "indigo" на "blue". Все живые
   вызовы пресет передают явно, но новый код без пресета станет
   синим, а не индиго. При внедрении либо вернуть дефолт "indigo",
   либо убедиться, что вызовов без пресета нет.

## ОЧЕРЕДЬ
Сразу после GUI-пака «как у Марты» (его часть 1), до расширения на
10 зон. Не внедрять параллельно с GUI-агентом.
