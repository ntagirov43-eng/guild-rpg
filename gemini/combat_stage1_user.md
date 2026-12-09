# Gemini «Этап 1» — Система урона (2026-12-07 12:17, ссылка oxegaczCMUTc)

Полный текст — в handoff браузера 2026-12-07 12:18 (чат main). Файлы Gemini сохранены:
gemini/combat_status_data_gemini.gd, gemini/combat_damage_gemini.gd.

Содержание: 2 новых файла (CombatStatusData: 7 типов урона, 4 статуса, выносливость,
i-frames, отбрасывание, профили монстров; CombatDamage: формула атака×100/(100+защита),
крит, сопротивления, DoT/стан тик 0.5 с, i-frames, knockback, цифры урона) + правки
«Было/Стало» в 6 файлах: events.gd (4 сигнала), balance_system_gemini.gd (damage_taken),
main.gd (get_player_stamina_max, get_player_damage_type, _on_spell_effect FIRE+burn+stun,
_rest_at_bed reset), player.gd (выносливость, статусы, i-frames, knockback, take_damage),
monster.gd (apply_combat_hit, apply_status_effect, apply_stun, take_damage),
hud.gd (полоса выносливости + строка статусов). SAVE_VERSION остаётся 6, миграция не нужна.
Для Этапа 2 Gemini просит gemini/monster_stats_gemini.gd — файл СУЩЕСТВУЕТ в проекте.

**ФЛАГИ ПРОВЕРКИ (найдены Muse 2026-12-07 12:19, до внедрения):**
1. MONSTER_PROFILES содержит НЕСУЩЕСТВУЮЩИХ wisp и bone_warrior; НЕТ профилей
   gloam_stalker и abyss_reaver. Убрать фантомов, добавить живых.
2. DamageType — 7 типов (PHYSICAL, FIRE, ICE, LIGHTNING, POISON, DARK, HOLY),
   а чистый Этап 0 требует ровно 4 (физический, огонь, яд, тьма). Ограничить до 4.
3. «Было» для balance damage_taken НЕ совпадает с живым кодом: живой —
   damage_taken(raw_damage: int, defense: int) с линейным вычетом и полом 25%
   (MIN_DAMAGE_FRACTION), без is_critical. Адаптировать, не копировать блок.
4. Крит в новом модуле ×2.0, а живой BalanceSystem — CRIT_MULTIPLIER (проверить,
   по аудиту ×1.5). Привести к одному значению.
5. Защита монстров: в аудите сказано «у монстров нет def stat» (поэтому
   armor_pen_pct инертен) — проверить, откуда берутся defense 8/6/45/18 в профилях
   и стыкуются ли они с gemini/monster_stats_gemini.gd.
6. obsidian_blade СУЩЕСТВУЕТ в живых предметах (data.gd) — привязка к DARK корректна.
