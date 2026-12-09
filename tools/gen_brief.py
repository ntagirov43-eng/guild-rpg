#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Генератор паспорта игры: пишет BRIEF.md из реальных реестров проекта.

Запуск (из любого каталога):  python3 tools/gen_brief.py [--core]
--core: компактный BRIEF_CORE.md без тяжёлых координат (floor/roads/
BRIEF.md руками НЕ править — паспорт всегда равен коду, правки вносятся
в реестры игры или в этот скрипт. Только стандартная библиотека Python.

Правила чтения (КЛЮЧ) переживают обновления игры: легенда букв типов и
таблица полей — константы этого скрипта, а списки каждый раз собираются
из кода. Поле вне таблицы полей не выбрасывается: карточка целиком
уходит в раздел «БЕЗ ЛЕГЕНДЫ». Раздел «НОВОЕ» строится diff'ом карточек
со снимком прошлой выгрузки (tools/brief_prev.md).
"""
import hashlib
import re
import struct
import sys
from collections import Counter, defaultdict
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PREV_SNAPSHOT = Path(__file__).resolve().parent / "brief_prev.md"

F_INVENTORY = "claude/inventory_system_claude.gd"
F_GUILD = "gemini/guild_system_gemini.gd"
F_MONSTERS = "gemini/monster_stats_gemini.gd"
F_BALANCE = "gemini/balance_system_gemini.gd"
F_PAUSE = "claude/game_pause.gd"
F_TIME = "claude/time_system_claude.gd"
F_AI = "claude/monster_ai_claude.gd"
F_LIFE = "claude/resident_life_claude.gd"
F_CRAFT = "claude/crafting_stations_claude.gd"
F_LAYOUT = "gemini/map_layout_biomes_gemini.gd"
F_DATA = "scripts/data.gd"
F_MAIN = "scripts/main.gd"
F_STORY = "claude/story_quest_system_claude.gd"
F_TRADE = "claude/trade_window_claude.gd"
F_DIALOG2 = "claude/dialog_window2_claude.gd"
F_QUEST_BOARD = "claude/quest_board_claude.gd"
F_INV_SCREEN = "scripts/inventory_screen.gd"
F_PAUSE_MENU = "claude/pause_menu.gd"
F_GUILD_UI = "claude/guild_ui_claude.gd"
F_PLAYER = "scripts/player.gd"
F_HUD = "scripts/hud.gd"
F_RPG_MENU = "scripts/rpg_menu.gd"
F_SPELLS = "scripts/spells.gd"
F_PRAYER = "scripts/prayer.gd"
F_MAIDENS = "scripts/forest_maidens.gd"
F_MAIDEN_AI = "scripts/maidens_ai/maiden_ai.gd"
F_MAIDEN_LLM = "scripts/maidens_ai/maiden_llm.gd"
F_MAIDEN_MEM = "scripts/maidens_ai/maiden_memory.gd"
F_MAIDEN_CHAT = "scripts/maidens_ai/maiden_chat_window.gd"
F_CRAFT_SYS = "claude/crafting_system_claude.gd"
F_ACH = "claude/achievement_system_claude.gd"
F_ZONE_STATE = "claude/zone_state_claude.gd"
F_EVENTS = "scripts/events.gd"
F_SKINNING = "scripts/skinning.gd"
F_MINING = "scripts/mining.gd"
F_TREE = "scripts/tree_chopping.gd"
F_SOCIAL = "scripts/social_village_life.gd"
F_GIFTS = "scripts/maidens_gift_system.gd"
F_MERCHANTS = "scripts/merchants.gd"
F_SKILL_TREE = "scripts/skill_tree.gd"
F_OIL = "scripts/weapon_oil_magic_system.gd"
F_MINE_OVER = "scripts/mine_overhaul_system.gd"
F_CATALOG_SRC = "scripts/catalog_world_sources.gd"

SOURCES = [F_INVENTORY, F_GUILD, F_MONSTERS, F_BALANCE, F_PAUSE, F_TIME,
           F_AI, F_LIFE, F_CRAFT, F_LAYOUT, F_DATA, F_MAIN, F_STORY,
           F_TRADE, F_DIALOG2, F_QUEST_BOARD, F_INV_SCREEN, F_PAUSE_MENU,
           F_GUILD_UI, F_PLAYER, F_HUD, F_RPG_MENU, F_SPELLS, F_PRAYER,
           F_MAIDENS, F_MAIDEN_AI, F_MAIDEN_LLM, F_MAIDEN_MEM, F_MAIDEN_CHAT,
           F_CRAFT_SYS, F_ACH, F_ZONE_STATE, F_EVENTS, F_SKINNING, F_MINING,
           F_TREE, F_SOCIAL, F_GIFTS, F_MERCHANTS, F_SKILL_TREE, F_OIL,
           F_MINE_OVER, F_CATALOG_SRC, "project.godot"]

# --core: компактное ядро без тяжёлых координат (см. main()).
CORE = "--core" in sys.argv


def read(rel):
    return (ROOT / rel).read_text(encoding="utf-8")


def balanced(text, start, open_ch="{", close_ch="}"):
    """text[start] — открывающий символ; вернуть (содержимое, индекс после закрытия)."""
    depth = 0
    i = start
    in_str = False
    while i < len(text):
        ch = text[i]
        if in_str:
            if ch == '"':
                in_str = False
        elif ch == '"':
            in_str = True
        elif ch == open_ch:
            depth += 1
        elif ch == close_ch:
            depth -= 1
            if depth == 0:
                return text[start + 1:i], i + 1
        i += 1
    raise ValueError("unbalanced block")


def const_block(src, name):
    """Тело const-словаря/массива по имени константы."""
    m = re.search(r"const\s+" + re.escape(name) + r"\b[^={]*=\s*\{", src)
    if not m:
        return ""
    body, _ = balanced(src, m.end() - 1)
    return body


def split_top(s, sep=","):
    parts, depth, cur, in_str = [], 0, "", False
    for ch in s:
        if in_str:
            cur += ch
            if ch == '"':
                in_str = False
            continue
        if ch == '"':
            in_str = True
            cur += ch
        elif ch in "{[(":
            depth += 1
            cur += ch
        elif ch in "}])":
            depth -= 1
            cur += ch
        elif ch == sep and depth == 0:
            parts.append(cur.strip())
            cur = ""
        else:
            cur += ch
    if cur.strip():
        parts.append(cur.strip())
    return parts


def unq(s):
    s = s.strip()
    return s[1:-1] if len(s) >= 2 and s[0] == '"' and s[-1] == '"' else s


def func_signature(src, name):
    """Компактная сигнатура функции без тела: name(p, q: Dictionary, r=1) -> Ret.

    Типы опускаются, кроме Dictionary (исторически пропускаемый), значения
    по умолчанию и возвращаемый тип (если не void) сохраняются.
    """
    m = re.search(r"(?:static\s+)?func\s+" + re.escape(name) + r"\s*\(", src)
    if not m:
        return None
    args_src, after = balanced(src, m.end() - 1, "(", ")")
    tail = src[after:after + 40]
    ret = ""
    rm = re.match(r"\s*->\s*([A-Za-z_][A-Za-z0-9_]*)", tail)
    if rm and rm.group(1) != "void":
        ret = " -> " + rm.group(1)
    params = []
    for p in split_top(args_src):
        if not p:
            continue
        default = ""
        if "=" in p:
            p, default = p.split("=", 1)
            default = "=" + default.strip()
        pname = p.split(":")[0].strip()
        ptype = ""
        if ": Dictionary" in p:
            ptype = ": Dictionary"
        elif ": StringName" in p:
            ptype = ": StringName"
        params.append(pname + ptype + default)
    return "%s(%s)%s" % (name, ", ".join(params), ret)


def signals_of(src):
    return re.findall(r"^signal\s+(\w+)(?:\(([^)]*)\))?", src, re.M)


def enum_members(src, enum_name):
    m = re.search(r"enum\s+" + re.escape(enum_name) + r"\s*\{", src)
    if not m:
        return []
    body, _ = balanced(src, m.end() - 1)
    return [x.strip() for x in body.split(",") if x.strip()]


# ------------------------------------------------------------------ предметы
def parse_items(src):
    items = []
    for m in re.finditer(r"(?<!\w)_def\(", src):
        args_src, _ = balanced(src, m.end() - 1, "(", ")")
        args = split_top(args_src)
        if len(args) < 6 or not args[0].startswith('"'):
            continue  # это само определение func _def(...) или пример в комментарии
        kind_raw = args[2]
        km = re.search(r"TYPE_(\w+)", kind_raw)
        kind = km.group(1).lower() if km else unq(kind_raw)
        stats_keys = re.findall(r'"(\w+)":', args[3])
        stats_text = "{}"
        pairs_kv = []
        stats_src = args[3].strip()
        if stats_src.startswith("{") and stats_src != "{}":
            stat_body, _ = balanced(stats_src, 0)
            pairs = []
            for part in split_top(stat_body):
                sm = re.match(r'"(\w+)":\s*(.+)$', part)
                if sm:
                    pairs.append("%s=%s" % (sm.group(1), sm.group(2).strip()))
                    pairs_kv.append((sm.group(1), sm.group(2).strip()))
            if pairs:
                stats_text = "{" + ", ".join(pairs) + "}"
        slot = ""
        if len(args) >= 7:
            sm = re.search(r"SLOT_(\w+)", args[6])
            slot = sm.group(1).lower() if sm else unq(args[6])
        items.append({
            "id": unq(args[0]), "name": unq(args[1]), "kind": kind,
            "stats": stats_keys, "stats_text": stats_text, "pairs": pairs_kv,
            "price": int(re.search(r"-?\d+", args[4]).group()),
            "slot": slot,
        })
    return items


# ------------------------------------------------------------------ монстры
def parse_monsters(src):
    out = []
    pat = re.compile(
        r'"([a-z_]+)": \{\s*"name": "([^"]+)",\s*"base_level": (\d+),'
        r'\s*"hp": (\d+),\s*"damage": (\d+),\s*"speed": ([\d.]+),\s*"exp": (\d+)')
    for m in pat.finditer(src):
        out.append({"id": m.group(1), "name": m.group(2),
                    "level": int(m.group(3)), "hp": int(m.group(4)),
                    "damage": int(m.group(5)), "exp": int(m.group(7))})
    return out


def parse_monster_loot(src):
    """Базовый лут из monsters_db MonsterStats: item/chance/min/max."""
    out = {}
    ids = [m.start() for m in re.finditer(r'"([a-z_]+)": \{\s*"name":', src)]
    bounds = ids + [len(src)]
    for idx, start in enumerate(ids):
        mid = re.match(r'"([a-z_]+)"', src[start:]).group(1)
        seg = src[start:bounds[idx + 1]]
        lm = re.search(r'"loot": \[', seg)
        if not lm:
            out[mid] = []
            continue
        body, _ = balanced(seg, lm.end() - 1, "[", "]")
        out[mid] = [(i, float(c), int(a), int(b)) for i, c, a, b in re.findall(
            r'\{\s*"item": "(\w+)", "chance": ([\d.]+), "min": (\d+), "max": (\d+)\s*\}', body)]
    return out


def parse_trophy_loot(src):
    block = const_block(src, "TROPHY_LOOT")
    out = {}
    for m in re.finditer(r'"(\w+)": \[', block):
        body, _ = balanced(block, m.end() - 1, "[", "]")
        out[m.group(1)] = [(i, float(c), int(a), int(b)) for i, c, a, b in re.findall(
            r'\{"id": "(\w+)", "chance": ([\d.]+), "min": (\d+), "max": (\d+)\}', body)]
    return out


def parse_monster_gold(src):
    block = const_block(src, "MONSTER_GOLD_DATA")
    return {mid: (int(a), int(b)) for mid, a, b in re.findall(
        r'"(\w+)":\s*\{\s*"base_level": \d+, "min": (\d+),\s*"max": (\d+)\s*\}', block)}


# ------------------------------------------------------- нотация «КЛЮЧ» (слова)
# Корень формата не меняется никогда и не содержит названий из игры:
# буква = тип записи, дальше пары поле=значение в свободном порядке.
# Таблица полей — LEGEND_FIELDS; поле вне неё карточку не ломает и не
# выбрасывается, а уводит карточку целиком в раздел «БЕЗ ЛЕГЕНДЫ».
KIND_LETTER = {"resource": "R", "weapon": "W", "armor": "A", "tool": "T"}
STAT_FIELD = {"damage": "dmg", "defense": "def", "hp": "hp"}
LEGEND_FIELDS = {
    # поля из правил чтения (задача формата)
    "price", "kind", "lv", "hp", "dmg", "def", "at", "from", "gives",
    "chance", "rank", "station", "slot",
    # структурные поля карточек, заведённые экспортёром вместе с форматом
    "loot", "gold", "type", "target", "steps", "giver", "role", "buyback",
    "house", "size", "title", "to", "back", "respawn", "count", "packs",
    "arena", "class", "extends", "file", "signals", "funcs", "controls",
    "groups", "tool", "min_tier", "donate", "speed", "bag", "slots",
    "objects", "sleep", "work", "seat", "spawn", "exit",
    # статы предметов, заведённые каталогом (были в «БЕЗ ЛЕГЕНДЫ» до v2):
    "tool_tier", "yield_bonus", "attack_speed_pct", "lifesteal_pct",
}

KEY_LINES = [
    "## 0. КЛЮЧ (правила чтения карточек; легенда главнее чата)",
    "тип: i предмет, m монстр, n NPC, z зона, s спавн, e выход/портал, "
    "o узел добычи, r рецепт, q квест, w окно, p игрок",
    "формат: тип id | поле=значение | поле=значение; порядок полей любой; "
    "id — целиком, без сокращений",
    "поля: price= цена; kind= вид предмета (R ресурс, W оружие, A броня, "
    "T инструмент); lv= уровень; hp= здоровье; dmg= урон (stats damage); "
    "def= защита (stats defense); at= где (зона или зона x,y); "
    "from= ингредиенты id:n,id:n; gives= эффект или награда; "
    "chance= шанс долей 0..1 (не %); rank= ранг; station= станция; "
    "slot= слот экипировки; loot= дроп item:n-m chance=доля; gold= золото min-max; "
    "groups= стаи монстра по зонам: зона:размер@cx,cy,...; "
    "tool= чем добывается узел (тип инструмента или hand/тип); "
    "min_tier= минимальный tier инструмента для узла; "
    "buyback= скупка у NPC: item:цена/дневной лимит; "
    "donate= взнос в фонд гильдии: gold->gp, лимит взносов на ранг; "
    "tool_tier= tier инструмента (1..6); yield_bonus= бонус добычи/урожая, +N; "
    "attack_speed_pct= скорость атаки, %; lifesteal_pct= вампиризм, % от урона; "
    "objects= объекты зоны: тип:количество,...; spawn= клетка появления "
    "героя в зоне; exit= выход зоны: объект at=x,y back=зона x,y; "
    "sleep= точка сна NPC (дом@x,y в интерьере); work= рабочее место NPC; "
    "seat= точка сидения/еды NPC",
    "кластер узлов добычи: at=зона:N@cx,cy — N узлов в кластере, cx,cy — "
    "центр кластера в тайлах; правила раскладки кластеров — в разделе 4",
    "незнакомая буква типа или поле — спроси, не гадай; поля вне таблицы "
    "не выдумываются — они лежат в разделе «БЕЗ ЛЕГЕНДЫ»",
]


def chance_fmt(chance):
    """Доля 0..1 -> текст для chance=: 0.85, 0.8, 0.15, 1."""
    return "%g" % chance


def loot_word(entries):
    parts = []
    for item, chance, mn, mx in entries:
        qty = str(mn) if mn == mx else "%d-%d" % (mn, mx)
        parts.append("%s:%s chance=%s" % (item, qty, chance_fmt(chance)))
    return ", ".join(parts)


def item_card(it):
    """Карточка предмета + список полей вне легенды (пуст = всё в легенде)."""
    unknown = []
    fields = [("kind", KIND_LETTER.get(it["kind"], it["kind"]))]
    if it["kind"] not in KIND_LETTER:
        unknown.append("kind=" + it["kind"])
    for k, v in it["pairs"]:
        fname = STAT_FIELD.get(k, k)
        fields.append((fname, v))
        if fname not in LEGEND_FIELDS:
            unknown.append(fname)
    fields.append(("price", str(it["price"])))
    # У инструментов в базе ключа slot нет — слот tool выводится из kind
    # (Inventory.equip): slot= для kind=T не выводим, иначе карточка
    # противоречит базе.
    if it["slot"] and it["kind"] != "tool":
        fields.append(("slot", it["slot"]))
    card = "i %s | %s" % (it["id"], " | ".join(
        "%s=%s" % f for f in fields))
    return card, unknown


def card_key(card):
    parts = card.split(" | ")
    key = parts[0].strip()
    if key.startswith("shop") and len(parts) > 1:
        # у всех карточек магазина первый сегмент один («shop marta») —
        # ключом служит пара «тип + ассортимент» (gear:F / res), иначе
        # карточки схлопнутся в одну при diff'е раздела НОВОЕ
        key = key + " | " + parts[1].strip()
    return key


def load_prev_cards():
    """Снимок прошлой выгрузки: {ключ карточки: карточка} или None."""
    if not PREV_SNAPSHOT.exists():
        return None
    out = {}
    for line in PREV_SNAPSHOT.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if line and not line.startswith("#"):
            out[card_key(line)] = line
    return out


def save_snapshot(cards):
    lines = ["# Снимок карточек прошлой выгрузки BRIEF.md. "
             "Пишется tools/gen_brief.py, руками не править."]
    lines += cards
    PREV_SNAPSHOT.write_text("\n".join(lines) + "\n", encoding="utf-8")


def new_section_lines(prev, cur_cards):
    """Строки раздела НОВОЕ: diff карточек со снимком прошлой выгрузки."""
    if prev is None:
        return ["- первая выгрузка (снимка прошлой выгрузки не было)"]
    cur = {card_key(c): c for c in cur_cards}
    added = [c for k, c in cur.items() if k not in prev]
    changed = [c for k, c in cur.items() if k in prev and prev[k] != c]
    removed = [k for k in prev if k not in cur]
    if not added and not changed and not removed:
        return ["- без изменений с прошлой выгрузки"]

    def trunc(c):
        return c if len(c) <= 150 else c[:150] + "…"

    lines = ["- + " + trunc(c) for c in added]
    lines += ["- ~ " + trunc(c) for c in changed]
    lines += ["- − удалена: " + k for k in removed]
    if len(lines) > 15:
        total = len(lines)
        lines = lines[:14] + ["- … и ещё %d изменений" % (total - 14)]
    return lines


def project_version():
    """application/config/version из project.godot; None, если её там нет."""
    m = re.search(r'config/version\s*=\s*"([^"]+)"', read("project.godot"))
    return m.group(1) if m else None


def compute_version(texts=None):
    """Версия паспорта: config/version из project.godot, иначе хэш реестров.

    Тот же расчёт, что в main(); gen_map.py берёт версию отсюда, чтобы
    шапка карты не расходилась с шапкой BRIEF.md.
    """
    if texts is None:
        texts = {rel: read(rel) for rel in SOURCES}
    digest = hashlib.md5(
        "".join(texts[r] for r in SOURCES).encode("utf-8")).hexdigest()[:6]
    return project_version() or digest


# ------------------------------------------------------------------ квесты
def parse_board_quests(src):
    """_make_quest(id, title, desc, QuestType.X, target, amount, Rank.Y,
    gold, exp, gp, item) — позиционные вызовы в GuildSystem."""
    out = []
    for m in re.finditer(r"(?<!\w)_make_quest\(", src):
        args_src, _ = balanced(src, m.end() - 1, "(", ")")
        args = split_top(args_src)
        if len(args) < 11 or not args[0].startswith('"'):
            continue  # само определение func _make_quest(...)
        out.append({
            "id": unq(args[0]),
            "type": re.search(r"QuestType\.(\w+)", args[3]).group(1).lower(),
            "target": unq(args[4]), "amount": int(args[5]),
            "rank": re.search(r"Rank\.(\w+)", args[6]).group(1),
            "gold": int(args[7]), "exp": int(args[8]), "gp": int(args[9]),
            "item": unq(args[10]),
        })
    return out


def parse_story_quests(src):
    """_mk_quest(id, title, rank, giver, desc, [steps], _mk_reward(...))."""
    out = []
    for m in re.finditer(r"(?<!\w)_mk_quest\(", src):
        args_src, _ = balanced(src, m.end() - 1, "(", ")")
        args = split_top(args_src)
        if len(args) < 7 or not args[0].startswith('"'):
            continue
        steps = []
        for km in re.finditer(r"_mk_kill\(\"(\w+)\", (\d+)\)", args[5]):
            steps.append("kill:%s:%s" % (km.group(1), km.group(2)))
        for im in re.finditer(r"_mk_item\(\"(\w+)\", (\d+)", args[5]):
            steps.append("%s:%s" % (im.group(1), im.group(2)))
        for tm in re.finditer(r"_mk_talk\(\"(\w+)\"\)", args[5]):
            steps.append("talk:%s" % tm.group(1))
        rm = re.search(r"_mk_reward\((\d+), (\d+), (\d+)(?:, \{([^}]*)\})?\)",
                       args[6])
        reward_items = re.findall(r'"(\w+)": (\d+)', rm.group(4) or "")
        out.append({
            "id": unq(args[0]), "rank": unq(args[2]), "giver": unq(args[3]),
            "steps": steps, "gold": int(rm.group(1)), "exp": int(rm.group(2)),
            "gp": int(rm.group(3)), "items": reward_items,
        })
    return out


# ------------------------------------------------------------------ окна
WINDOW_FILES = [
    ("trade_window", F_TRADE),
    ("dialog_window2", F_DIALOG2),
    ("quest_board", F_QUEST_BOARD),
    ("inventory_screen", F_INV_SCREEN),
    ("pause_menu", F_PAUSE_MENU),
    ("guild_ui", F_GUILD_UI),
]
CONTROL_TYPES = {
    "Control", "ColorRect", "PanelContainer", "MarginContainer", "CenterContainer",
    "VBoxContainer", "HBoxContainer", "HFlowContainer", "GridContainer",
    "ScrollContainer", "Label", "RichTextLabel", "Button", "TextureRect",
    "ProgressBar", "Panel", "GoldPanel", "_CoinIcon", "_LockIcon", "_Triangle",
    "InnerFrame", "LockIcon",
}


def all_func_signatures(src):
    names = []
    for m in re.finditer(r"(?:static\s+)?func\s+(\w+)\s*\(", src):
        if m.group(1) not in names:
            names.append(m.group(1))
    out = []
    for name in names:
        if name.startswith("_"):
            continue
        sig = func_signature(src, name)
        if sig:
            prefix = ""
            dm = re.search(r"(static\s+)?func\s+" + re.escape(name) + r"\s*\(", src)
            if dm and dm.group(1):
                prefix = "static "
            out.append(prefix + sig)
    return out


def window_controls(src):
    found = []
    for name in re.findall(r"(\w+)\.new\(\)", src):
        if name in CONTROL_TYPES and name not in found:
            found.append(name)
    for name, base in re.findall(r"class\s+(\w+)\s+extends\s+(Control|PanelContainer)", src):
        label = name if base == "Control" else "%s(%s)" % (name, base)
        if label not in found:
            found.append(label)
    return found


def parse_windows(texts):
    out = []
    for label, rel in WINDOW_FILES:
        src = texts[rel]
        cm = re.search(r"class_name\s+(\w+)", src)
        em = re.search(r"^extends\s+(\w+)", src, re.M)
        cls = cm.group(1) if cm else "(без class_name)"
        base = em.group(1) if em else "?"
        sigs = signals_of(src)
        sig_text = ", ".join(
            s[0] + ("(" + s[1] + ")" if s[1] else "") for s in sigs) or "нет"
        out.append({
            "label": label, "file": rel, "class": cls, "base": base,
            "signals": sig_text, "funcs": all_func_signatures(src),
            "controls": window_controls(src),
        })
    return out


# ------------------------------------------------- автосбор: автозагрузки
def parse_autoloads():
    """[autoload] project.godot: имя -> res://путь (порядок — как в файле)."""
    src = read("project.godot")
    m = re.search(r"\[autoload\](.*?)(?=\n\[|\Z)", src, re.S)
    if not m:
        return []
    return [(n, p) for n, p in re.findall(
        r'^(\w+)="\*?res://([^"]+)"', m.group(1), re.M)]


# ------------------------------------------------- автосбор: окна и слои
# Окно -> файл, где задан его CanvasLayer.layer (явно или по умолчанию 1).
WINDOW_LAYER_FILES = [
    ("interior_backdrop", "scripts/interior_backdrop.gd"),
    ("hud", "scripts/hud.gd"),
    ("prayer", "scripts/prayer.gd"),
    ("station_window", "scripts/station_window.gd"),
    ("glossy_hud_theme", "scripts/glossy_hud_theme.gd"),
    ("rpg_menu", "scripts/rpg_menu.gd"),
    ("trade_window", "claude/trade_window_claude.gd"),
    ("dialog_window2", "claude/dialog_window2_claude.gd"),
    ("maiden_chat_window", "scripts/maidens_ai/maiden_chat_window.gd"),
    ("sleep_cutscene", "scripts/sleep_cutscene.gd"),
    ("pause_menu", "claude/game_pause.gd"),
]
# Слои, которые main.gd создаёт сам (имя переменной -> окно).
MAIN_LAYERS = {"title_layer": "title_layer", "_inv_layer": "inv_layer",
               "_board_layer": "board_layer", "_game_over_layer": "game_over_layer"}


def parse_window_layers(main_src):
    """[(окно, слой int, независимый CanvasLayer?, источник)].
    Независимый = своё CanvasLayer с явным layer (или дефолт 1); Control
    без своего слоя наследует слой родителя (независимый=False)."""
    out = []
    for label, rel in WINDOW_LAYER_FILES:
        src = read(rel)
        layer = None
        m = re.search(r"const\s+MENU_LAYER\s*(?::[^=]*)?:?=\s*(\d+)", src)
        if m and label == "pause_menu":
            layer = int(m.group(1))
        if layer is None:
            m = re.search(r"const\s+LAYER\s*(?::[^=]*)?:?=\s*(\d+)", src)
            if m:
                layer = int(m.group(1))
        if layer is None:
            m = re.search(r"(?m)^\tlayer\s*=\s*(-?\d+)\s*$", src)
            if m:
                layer = int(m.group(1))
        if layer is None:
            # свой слой через локальную переменную: layer.layer = N
            # (не dlg_layer / *_layer — это чужие слои)
            m = re.search(r"(?m)^\s*(?:self\.)?layer\.layer\s*=\s*(-?\d+)", src)
            if m:
                layer = int(m.group(1))
        if layer is None and re.search(r"(?m)^extends\s+CanvasLayer", src):
            layer = 1  # дефолт CanvasLayer
        if layer is None:
            continue  # Control без своего слоя — ниже, как родительский
        out.append((label, layer, True, rel))
    # слои из main.gd: <var>.layer = N
    for var, label in MAIN_LAYERS.items():
        m = re.search(re.escape(var) + r"\.layer\s*=\s*(-?\d+)", main_src)
        if m:
            out.append((label, int(m.group(1)), True, "scripts/main.gd"))
    # dlg_layer внутри HUD и Control-окна без своего слоя
    m = re.search(r"dlg_layer\.layer\s*=\s*(-?\d+)", read("scripts/hud.gd"))
    dlg = int(m.group(1)) if m else None
    if dlg is not None:
        out.append(("hud.dlg_layer", dlg, True, "scripts/hud.gd"))
        out.append(("dialog_window", dlg, False,
                    "claude/dialog_window_claude.gd"))
    out.append(("quest_board", 55, False, "claude/quest_board_claude.gd"))
    out.append(("inventory_screen", 60, False, "scripts/inventory_screen.gd"))
    return out


# ------------------------------------------------- автосбор: пауза (push/pop)
PUSH_SCAN_FILES = [
    "scripts/main.gd", "scripts/hud.gd", "scripts/inventory_screen.gd",
    "scripts/station_window.gd", "scripts/sleep_cutscene.gd",
    "scripts/maidens_ai/maiden_chat_window.gd",
    "claude/dialog_window_claude.gd", "claude/dialog_window2_claude.gd",
    "claude/quest_board_claude.gd", "claude/trade_window_claude.gd",
    "claude/game_pause.gd",
]


def parse_push_registry():
    """[(файл, имя окна, push?, pop?)] — имя резолвится из констант файла."""
    out = []
    for rel in PUSH_SCAN_FILES:
        try:
            src = read(rel)
        except FileNotFoundError:
            continue
        consts = dict(re.findall(
            r"const\s+(WINDOW_NAME|WINDOW_ID|MENU_WINDOW)\b[^=]*=\s*&\"([^\"]+)\"",
            src))
        label = rel.split("/")[-1].replace(".gd", "")
        # комментарии (## ...) и определение func push_window/pop_window —
        # не вызовы
        code_lines = [ln for ln in src.splitlines()
                      if not ln.strip().startswith("#")
                      and not re.match(r"\s*func (push_window|pop_window)\(",
                                       ln)]
        src = "\n".join(code_lines)
        for m in re.finditer(
                r"(push_window|pop_window)\(\s*([^,\)]+)", src):
            kind, arg = m.group(1), m.group(2).strip()
            if arg.startswith('&"'):
                name = arg[2:-1]
            elif arg in consts:
                name = consts[arg]
            elif arg.startswith("StringName("):
                name = "StringName(mode) — режимы hud: profile/npc/enchant"
            else:
                name = arg
            out.append((label, name, kind == "push_window"))
    return out


# ------------------------------------------------- автосбор: ключи сейвов
def strip_gd_comments(text):
    """Убрать # -комментарии построчно (кавычки учитываются)."""
    out_lines = []
    for line in text.splitlines():
        res, in_str = [], False
        for ch in line:
            if ch == '"':
                in_str = not in_str
                res.append(ch)
            elif ch == "#" and not in_str:
                break
            else:
                res.append(ch)
        out_lines.append("".join(res))
    return "\n".join(out_lines)

def save_data_keys(src, func="save_data"):
    """Ключи верхнего уровня return {...} из func save_data() (или
    get_save_data, func=...); вложенный словарь — как key{sub1,sub2}.
    Пусто, если такой функции нет."""
    m = re.search(r"func " + re.escape(func) + r"\(\)[^:]*:", src)
    if not m:
        return []
    rm = re.search(r"return\s*\{", src[m.end():])
    if not rm:
        return []
    body, _ = balanced(src[m.end() + rm.end() - 1:], 0)
    body = strip_gd_comments(body)
    keys = []
    for part in split_top(body):
        km = re.match(r'"(\w+)":\s*(.*)$', part, re.S)
        if not km:
            continue
        val = km.group(2).strip()
        if val.startswith("{"):
            try:
                sub, _ = balanced(val, 0)
                subs = re.findall(r'"(\w+)":', sub)
                keys.append("%s{%s}" % (km.group(1), ",".join(subs)))
            except ValueError:
                keys.append(km.group(1))
        else:
            keys.append(km.group(1))
    return keys


def save_config_keys(src):
    """Ключи JSON.stringify({...}) в save_config() (maiden_llm)."""
    m = re.search(r"func save_config\(", src)
    if not m:
        return []
    jm = re.search(r"JSON\.stringify\(\{", src[m.end():])
    if not jm:
        return []
    body, _ = balanced(src[m.end() + jm.end() - 1:], 0)
    return re.findall(r'"(\w+)":', body)


def memory_default_keys(src):
    """Ключи _make_default() maiden_memory: player{...}, maidens{id:{...}}."""
    m = re.search(r"func _make_default\(\)[^:]*:", src)
    if not m:
        return []
    seg = src[m.end():m.end() + 1200]
    pm = re.search(r'"player":\s*\{', seg)
    keys = []
    if pm:
        body, _ = balanced(seg[pm.end() - 1:], 0)
        keys.append("player{%s}" % ",".join(re.findall(r'"(\w+)":', body)))
    em = re.search(r"func _make_maiden_entry\(\)[^:]*:", src)
    if em:
        eb = re.search(r"return\s*\{", src[em.end():])
        if eb:
            body, _ = balanced(src[em.end() + eb.end() - 1:], 0)
            keys.append("maidens{id:{%s}}" % ",".join(
                re.findall(r'"(\w+)":', body)))
    return keys


def _bucket_keys(src):
    """Ключи, которые система кладёт в общий сейв: data[...] = внутри
    func _on_save_collect* или в лямбде рядом со строкой save_collect.
    \b перед именем переменной — чтобы payload["x"] не ловилось как d["x"]."""
    lines = src.splitlines()
    save_lines = [i for i, ln in enumerate(lines) if "save_collect" in ln]
    spans = []
    for m in re.finditer(r"func _on_save_collect\w*\(", src):
        start = src[:m.start()].count("\n")
        nxt = re.search(r"\nfunc ", src[m.end():])
        end = (src[:m.end() + nxt.start()].count("\n")
               if nxt else len(lines))
        spans.append((start, end))
    keys = []
    for m in re.finditer(
            r"\b(?:bucket|data|d)\[\"([\w_]+)\"\] *= *[^=]", src):
        ln = src[:m.start()].count("\n")
        if (any(a <= ln <= b for a, b in spans)
                or any(abs(ln - sl) <= 2 for sl in save_lines)):
            if m.group(1) not in keys:
                keys.append(m.group(1))
    return keys

def parse_save_registry(texts):
    """[(система, файл, ключи)] — save_data() по системам + bucket-ключи
    save_collect (data[...] = / bucket[...] =) + конфиги вне сейва."""
    direct = [
        ("main.get_save_data", F_MAIN, "get_save_data"),
        ("Inventory", F_INVENTORY, "save_data"),
        ("GuildSystem", F_GUILD, "save_data"),
        ("StoryQuests", F_STORY, "save_data"),
        ("Achievements", F_ACH, "save_data"),
        ("ZoneState", F_ZONE_STATE, "save_data"),
        ("TimeSystem", F_TIME, "save_data"),
        ("Spells", F_SPELLS, "save_data"),
        ("SkillTree", F_SKILL_TREE, "save_data"),
        ("Skinning", F_SKINNING, "save_data"),
        ("Mining", F_MINING, "save_data"),
        ("TreeChopping", F_TREE, "save_data"),
        ("SocialVillageLife", F_SOCIAL, "save_data"),
        ("MaidensGiftSystem", F_GIFTS, "save_data"),
        ("Merchants", F_MERCHANTS, "save_data"),
        ("ForestMaidens", F_MAIDENS, "save_data"),
        ("WeaponOilMagic", F_OIL, "save_data"),
        ("MineOverhaul", F_MINE_OVER, "save_data"),
        ("Progress", "scripts/progress.gd", "save_data"),
    ]
    out = []
    for label, rel, func in direct:
        src = texts.get(rel) or read(rel)
        keys = save_data_keys(src, func)
        out.append((label, rel, keys))
    # bucket-ключи save_collect: система -> ключ в общем сейве
    bucket_files = [F_SKINNING, F_SPELLS, F_MINING, F_SKILL_TREE, F_TREE,
                    F_SOCIAL, F_CATALOG_SRC, F_GIFTS, F_MINE_OVER, F_OIL,
                    F_MAIDENS, F_INVENTORY, F_STORY, F_ACH, F_ZONE_STATE,
                    F_TIME, F_MAIN]
    buckets = {}
    for rel in bucket_files:
        src = texts.get(rel) or read(rel)
        for k in _bucket_keys(src):
            buckets.setdefault(k, rel)
    out.append(("BUCKETS save_collect", "Events.save_collect",
                sorted(buckets)))
    out.append(("MaidenLLM.save_config", F_MAIDEN_LLM,
                save_config_keys(texts.get(F_MAIDEN_LLM) or read(F_MAIDEN_LLM))))
    out.append(("MaidenMemory ai_memory.json", F_MAIDEN_MEM,
                memory_default_keys(texts.get(F_MAIDEN_MEM)
                                    or read(F_MAIDEN_MEM))))
    return out


def event_signals(src):
    """Сигналы events.gd: [(имя, аргументы)]."""
    return [(s[0], s[1] or "") for s in signals_of(src)]


# ------------------------------------------------------------------ рецепты
def parse_recipes(src):
    block = const_block(src, "RECIPES")
    recipes = []
    for m in re.finditer(r'"([a-z_]+)": \{', block):
        body, _ = balanced(block, m.end() - 1)
        sm = re.search(r'"station": (\w+)', body)
        if not sm:
            continue  # вложенный словарь (ingredients), не рецепт
        station = sm.group(1)
        ing_block = re.search(r'"ingredients": \{', body)
        ing_body, _ = balanced(body, ing_block.end() - 1)
        ingredients = {k: int(v) for k, v in
                       re.findall(r'"(\w+)": (\d+)', ing_body)}
        em = re.search(r'"effect": "([^"]*)"', body)
        recipes.append({
            "id": m.group(1), "station": station,
            "ingredients": ingredients,
            "result": re.search(r'"result": "(\w+)"', body).group(1),
            "count": int(re.search(r'"count": (\d+)', body).group(1)),
            "effect": em.group(1) if em else "",
        })
    stations = {}
    for m in re.finditer(r'const\s+(\w+)\s*:=\s*"(\w+)"', src):
        stations[m.group(1)] = m.group(2)
    return recipes, stations


# ------------------------------------------------------------------ карта
def parse_zone_sizes(src):
    block = const_block(src, "ZONE_SIZES")
    return {k: (int(a), int(b)) for k, a, b in
            re.findall(r'"(\w+)": Vector2i\((\d+), (\d+)\)', block)}


def parse_str_dict(src, name):
    block = const_block(src, name)
    return {k: v for k, v in re.findall(r'"(\w+)": "([^"]+)"', block)}


def parse_layout_objects(src):
    block = const_block(src, "OBJECTS")
    zones = {}
    # зоны — ключи верхнего уровня: "\n\t\"zone\": ["
    parts = re.split(r'\n\t"(\w+)": \[', block)
    for i in range(1, len(parts), 2):
        zname, zbody = parts[i], parts[i + 1]
        zones[zname] = [(t, int(x), int(y)) for t, x, y in re.findall(
            r'\{"type": "([^"]+)", "x": (\d+), "y": (\d+)\}', zbody)]
    return zones


def parse_portal_links(src):
    block = const_block(src, "PORTAL_LINKS")
    links = []
    for m in re.finditer(
            r'"(\w+):(\w+)": \["(\w+)", Vector2i\((\d+), (\d+)\)\]', block):
        links.append({"from_zone": m.group(1), "obj": m.group(2),
                      "to_zone": m.group(3),
                      "spawn": (int(m.group(4)), int(m.group(5)))})
    return links


def parse_deposits(src):
    block = const_block(src, "DEPOSITS")
    zones = {}
    parts = re.split(r'\n\t"(\w+)": \[', block)
    for i in range(1, len(parts), 2):
        zname, zbody = parts[i], parts[i + 1]
        zones[zname] = [(t, int(x), int(y)) for t, x, y in re.findall(
            r'\{"type": "([^"]+)", "x": (\d+), "y": (\d+)\}', zbody)]
    return zones


def parse_road_rects(src):
    """ROAD_RECTS карты: {layout_zone: [(tile, x1, y1, x2, y2), ...]}."""
    block = const_block(src, "ROAD_RECTS")
    zones = {}
    parts = re.split(r'\n\t"(\w+)": \[', block)
    for i in range(1, len(parts), 2):
        zname, zbody = parts[i], parts[i + 1]
        zones[zname] = [(t, int(a), int(b), int(c), int(d))
                        for t, a, b, c, d in re.findall(
                            r'\{"tile": "([^"]+)", "x1": (\d+), "y1": (\d+), '
                            r'"x2": (\d+), "y2": (\d+)\}', zbody)]
    return zones


def png_size(rel):
    """Размер PNG в пикселях из заголовка IHDR (только stdlib)."""
    with open(ROOT / rel, "rb") as f:
        head = f.read(24)
    if len(head) < 24 or head[:8] != b"\x89PNG\r\n\x1a\n":
        return (0, 0)
    return struct.unpack(">II", head[16:24])


def parse_tex_consts(src):
    """TEX_* константы main.gd: имя константы -> путь текстуры."""
    return {m.group(1): m.group(2) for m in re.finditer(
        r'const\s+(TEX_\w+)\s*:=\s*preload\("([^"]+)"\)', src)}


# Типы объектов, относящиеся к домам и мебели (порядок — как в манифесте).
MANIFEST_TYPES = [
    "guild_house", "hero_house", "villager_house",
    "villager_house_2", "villager_house_3", "villager_house_4",
    "villager_house_5", "stall",
    "bed", "bed_decor", "table", "chair", "quest_board", "shelf",
    "plant_decor", "potted_plant", "barrel", "crate", "lantern", "lamp",
    "sign", "well",
    "fountain", "fence_h", "fence_v", "fence_post",
    "forge", "anvil", "workbench", "cauldron", "bookshelf",
    "counter", "wall_swords", "armor_shelf",
]


def parse_object_manifest(main_src, tex_paths):
    """Размещаемые типы объектов из match в _build_zone_objects (main.gd).

    Возвращает {type: {"tex": путь, "size": (w, h) в тайлах, "col": bool}}.
    Размер — след спрайта на карте: пиксели текстуры × масштаб / 32.
    """
    start = main_src.index("func _build_zone_objects")
    body = main_src[start:]
    nxt = body.find("\nfunc ", 10)
    if nxt > 0:
        body = body[:nxt]
    out = {}
    current = []
    for line in body.splitlines():
        arm = re.match(r'^\s*((?:"[a-z_0-9]+",?\s*)+):\s*$', line)
        if arm:
            current = re.findall(r'"([a-z_0-9]+)"', arm.group(1))
            continue
        if not current:
            continue
        tex = scale = None
        col = False
        fit = False
        m = re.search(r"_place_building_fit\((TEX_\w+), cell, [\d.]+, [\d.]+\)",
                      line)
        if m:
            tex, scale, col, fit = m.group(1), 1.0, True, True
        m = re.search(r"_place_building\((TEX_\w+), cell, [\d.]+\)", line)
        if m:
            tex, scale, col = m.group(1), 1.0, True
        m = re.search(r"_add_static_cell\((TEX_\w+), cell, ([\d.]+), "
                      r"Vector2\(([\d.]+), ([\d.]+)\)", line)
        if m:
            tex, scale = m.group(1), float(m.group(2))
            col = float(m.group(3)) > 0.1 or float(m.group(4)) > 0.1
        m = re.search(r"_add_interactable\(\"[^\"]*\", \"[^\"]*\", "
                      r"(TEX_\w+), cell, ([\d.]+), Vector2\(", line)
        if m:
            tex, scale, col = m.group(1), float(m.group(2)), True
        if "_place_fence_cell(t, cell)" in line:
            tex, scale, col = "TEX_FENCE", 1.0, True
        m = re.search(r"_add_static_sprite\((TEX_\w+), cell_center\(cell\)"
                      r"(?: \+ Vector2\([^)]*\))?, ([\d.]+), Vector2\.ZERO",
                      line)
        if m:
            tex, scale, col = m.group(1), float(m.group(2)), False
        if tex is None:
            continue
        path = tex_paths.get(tex, "")
        if tex == "TEX_FENCE":
            px = (32, 32)  # регион атласа 32×32, см. _place_fence_cell
        elif path:
            px = png_size(path.replace("res://", ""))
        else:
            px = (0, 0)
        size = (max(1, round(px[0] * scale / 32.0)),
                max(1, round(px[1] * scale / 32.0)))
        if fit:
            # _place_building_fit: след дома всегда 5×5, спрайт масштабируется
            # под него в main.gd (дверь — над дверной клеткой).
            size = (5, 5)
        for t in current:
            out[t] = {"tex": path, "size": size, "col": col}
        current = []
    return out


def parse_resident_points(src):
    """Точки ResidentLife из констант main.gd: кровать/стол/дверь/работа."""
    def vec(name):
        m = re.search(name + r"\s*:=\s*Vector2i\((\d+), (\d+)\)", src)
        return (int(m.group(1)), int(m.group(2))) if m else None

    def vec_dict(name):
        block = const_block(src, name)
        return {k: (int(a), int(b)) for k, a, b in re.findall(
            r'"(\w+)": Vector2i\((\d+), (\d+)\)', block)}

    residents = re.findall(r'"(\w+)"', re.search(
        r"const RESIDENTS[^=]*=\s*\[([^\]]+)\]", src).group(1))
    return {
        "residents": residents,
        "bed": vec("RESIDENT_BED_CELL"),
        "table": vec("RESIDENT_TABLE_CELL"),
        "door_in": vec("RESIDENT_DOOR_IN_CELL"),
        "work": vec_dict("RESIDENT_WORK_CELLS"),
        "doors": vec_dict("RESIDENT_DOORS"),
    }


def side_of(cell, size):
    x, y = cell
    w, h = size
    if x <= 1:
        return "W"
    if x >= w - 2:
        return "E"
    if y <= 1:
        return "N"
    if y >= h - 2:
        return "S"
    return ""


def centroid(points):
    n = len(points)
    return (round(sum(p[0] for p in points) / n),
            round(sum(p[1] for p in points) / n))


def packs(points):
    """Группировка спавнов в стаи: соседство по Чебышеву <= 3 тайлов."""
    pts = list(points)
    used = [False] * len(pts)
    groups = []
    for i, p in enumerate(pts):
        if used[i]:
            continue
        group = [p]
        used[i] = True
        frontier = [p]
        while frontier:
            cur = frontier.pop()
            for j, q in enumerate(pts):
                if not used[j] and abs(q[0] - cur[0]) <= 3 and abs(q[1] - cur[1]) <= 3:
                    used[j] = True
                    group.append(q)
                    frontier.append(q)
        groups.append(group)
    return groups


# ------------------------------------------------------------------ сборка
def sig_lines(src, names):
    out = []
    for n in names:
        s = func_signature(src, n)
        if s:
            out.append(s)
    return out


def emit_sigs(L, sigs, per=6):
    """Сигнатуры по `per` штук в строке — паспорт должен оставаться компактным."""
    for i in range(0, len(sigs), per):
        L.append("- " + "; ".join(sigs[i:i + per]))


def main():
    texts = {rel: read(rel) for rel in SOURCES}
    inv = texts[F_INVENTORY]
    guild = texts[F_GUILD]
    main_src = texts[F_MAIN]
    layout = texts[F_LAYOUT]

    items = parse_items(inv)
    monsters = parse_monsters(texts[F_MONSTERS])
    monster_loot = parse_monster_loot(texts[F_MONSTERS])
    trophy_loot = parse_trophy_loot(main_src)
    monster_gold = parse_monster_gold(texts[F_BALANCE])
    windows = parse_windows(texts)
    autoloads = parse_autoloads()
    win_layers = parse_window_layers(main_src)
    push_reg = parse_push_registry()
    save_reg = parse_save_registry(texts)
    bus_signals = event_signals(texts[F_EVENTS])
    recipes, station_consts = parse_recipes(texts[F_CRAFT])
    game_sizes = parse_zone_sizes(main_src)
    layout_sizes = parse_zone_sizes(layout)
    layout_keys = parse_str_dict(main_src, "LAYOUT_KEYS")
    titles = parse_str_dict(main_src, "ZONE_TITLES")
    objects = parse_layout_objects(layout)
    links = parse_portal_links(main_src)
    deposits = parse_deposits(texts[F_DATA])
    road_rects = parse_road_rects(layout)
    resource_order = re.findall(
        r'"(\w+)"', const_block(texts[F_DATA], "RESOURCE_ORDER")
        if "RESOURCE_ORDER" in texts[F_DATA] else "")
    if not resource_order:
        m = re.search(r"RESOURCE_ORDER[^=]*=\s*\[([^\]]+)\]", texts[F_DATA])
        resource_order = re.findall(r'"(\w+)"', m.group(1)) if m else []

    # правила добычи из GatheringRules (файл читается напрямую, не через
    # SOURCES, чтобы не менять хэш-версии паспорта):
    # node_id -> (ресурс, тип инструмента, можно руками)
    gather_src = (ROOT / "claude/gathering_rules_claude.gd").read_text(
        encoding="utf-8")
    node_rules = {}
    for nid, item, tool, tier, hand in re.findall(
            r'"(\w+)": \{"item": "(\w+)", "tool": "(\w+)", "tier": (\d+), '
            r'"hand": (true|false)', gather_src):
        node_rules[nid] = (item, tool, int(tier), hand == "true")

    # ранги
    rank_names = re.findall(r'"(\w)"', re.search(
        r"RANK_NAMES[^=]*=\s*\[([^\]]+)\]", guild).group(1))
    thr_block = const_block(guild, "RANK_THRESHOLDS")
    thresholds = {k: int(v) for k, v in
                  re.findall(r"Rank\.(\w): (\d+)", thr_block)}
    quest_types = enum_members(guild, "QuestType")

    # NPC: имена из словаря подписей в main, посты из NPC_ROUTES карты
    nm = re.search(r'\{\s*"marta": "Торговка Марта"[^}]*\}', main_src, re.S)
    npc_names = dict(re.findall(r'"(\w+)": "([^"]+)"', nm.group(0))) if nm else {}
    routes_block = const_block(layout, "NPC_ROUTES")
    npc_posts = {}
    for zm in re.finditer(r'"(\w+)": \{\s*\n(.*?)\n\t\},', routes_block, re.S):
        for nm2 in re.finditer(
                r'"(\w+)": \{\s*"post": Vector2i\((\d+), (\d+)\)', zm.group(2)):
            npc_posts[nm2.group(1)] = (zm.group(1), int(nm2.group(2)),
                                       int(nm2.group(3)))
    houses = parse_str_dict(main_src, "RESIDENT_HOUSES")
    resident_pts = parse_resident_points(main_src)
    tex_paths = parse_tex_consts(main_src)
    obj_manifest = parse_object_manifest(main_src, tex_paths)
    biome = parse_str_dict(layout, "BIOME_MONSTERS")
    biome_of = {v: k for k, v in biome.items() if v}

    board_quests_list = parse_board_quests(guild)
    board_quests = len(board_quests_list)
    story_quests = parse_story_quests(texts[F_STORY])
    story_ids = [q["id"] for q in story_quests]
    # зоны обитания монстров — по настоящим спавнам в объектах карты
    monster_ids = {mn["id"] for mn in monsters}
    monster_zones = defaultdict(list)
    monster_spawns = defaultdict(lambda: defaultdict(list))
    for gz, lkey in layout_keys.items():
        for t, x, y in objects.get(lkey, []):
            if t.startswith("spawn_") and t[6:] in monster_ids:
                monster_spawns[t[6:]][gz].append((x, y))
                if gz not in monster_zones[t[6:]]:
                    monster_zones[t[6:]].append(gz)
    # владельцы станций: match npc_id -> CraftingStations.X в main
    station_owner = {}
    for nm3, sc in re.findall(
            r'"(\w+)":\s*\n\s*station = CraftingStations\.(\w+)', main_src):
        station_owner[station_consts.get(sc, sc)] = nm3
    # роли NPC по коду main: торговля/лечение/заточка/гильдия + скупка BUYBACK
    npc_roles = defaultdict(list)
    npc_roles["marta"].append("shop")
    for station, npc_id in station_owner.items():
        npc_roles[npc_id].append(station)
    npc_roles["anna"].append("heal")
    npc_roles["oleg"].append("enchant")
    npc_roles["edward"].append("guild: donate+board")
    buyback = {}
    bb_block = const_block(main_src, "BUYBACK")
    for bm in re.finditer(r'"(\w+)": \{', bb_block):
        bbody, _ = balanced(bb_block, bm.end() - 1)
        buyback[bm.group(1)] = re.findall(
            r'"(\w+)": \{"price": (\d+), "limit": (\d+)\}', bbody)
    for nid, its in buyback.items():
        npc_roles[nid].append("buyback=" + ",".join(
            "%s:%s/%s" % t for t in its))
    # пожертвования в фонд гильдии у Эдварда: цифры — из тела donate_to_fund
    donate_seg = ""
    di = main_src.find("func donate_to_fund")
    if di >= 0:
        dbody = main_src[di:di + 1200]
        dcost = re.search(r"gold -= (\d+)", dbody)
        dpts = re.search(r"add_guild_points\((\d+)\)", dbody)
        dlim = re.search(r">=\s*(\d+)", dbody)
        if dcost and dpts and dlim:
            donate_seg = "donate=gold:%s->gp:%s max=%s/rank" % (
                dcost.group(1), dpts.group(1), dlim.group(1))

    version = compute_version(texts)
    today = date.today().isoformat()
    open_zones = [z for z, s in game_sizes.items() if s == (96, 72)]
    interiors = [z for z in game_sizes if z not in open_zones]

    # ------------------------------------------------ карточки (формат КЛЮЧ)
    item_entries = [item_card(it) for it in items]
    legend_items = [c for c, u in item_entries if not u]
    nolegend_items = [(c, u) for c, u in item_entries if u]

    monster_cards = []
    for mn in monsters:
        all_loot = monster_loot.get(mn["id"], []) + trophy_loot.get(mn["id"], [])
        zones = monster_zones.get(mn["id"]) or [biome_of.get(mn["id"], "?")]
        segs = ["m " + mn["id"], "lv=%d" % mn["level"], "hp=%d" % mn["hp"],
                "xp=%d" % mn["exp"],
                "at=" + ",".join(zones), "loot=" + loot_word(all_loot)]
        gold = monster_gold.get(mn["id"])
        if gold:
            segs.append("gold=%d-%d" % gold)
        grp = []
        for z in zones:
            pts = monster_spawns.get(mn["id"], {}).get(z, [])
            if pts:
                grp.append(z + ":" + ",".join(
                    "%d@%d,%d" % (len(p), centroid(p)[0], centroid(p)[1])
                    for p in packs(pts)))
        if grp:
            segs.append("groups=" + ";".join(grp))
        monster_cards.append(" | ".join(segs))

    # карточки узлов добычи: количество по зонам — из DEPOSITS,
    # ресурс и инструмент — из GatheringRules. wood_node в DEPOSITS
    # нет (часть 1: wood_node убраны, дерево — только рубка живых
    # деревьев из объектов карты), поэтому at= у него — trees.
    node_cards = []
    for nid, (item, tool, tier, hand) in node_rules.items():
        ats = []
        for z in game_sizes:
            cnt = sum(1 for t, x, y in deposits.get(z, []) if t == nid)
            if cnt:
                ats.append("%s:%d" % (z, cnt))
        at_str = ",".join(ats)
        if not at_str:
            at_str = "trees (рубка живых деревьев)" if nid == "wood_node" else "—"
        node_cards.append("o %s | at=%s | gives=%s | tool=%s | min_tier=%d" % (
            nid, at_str, item, "hand/" + tool if hand else tool, tier))

    recipe_cards = []
    for r in recipes:
        station = station_consts.get(r["station"], r["station"])
        owner = station_owner.get(station, station)
        ings = ",".join("%s:%d" % (k, v) for k, v in r["ingredients"].items())
        effect = r["effect"]
        hm = re.match(r"(?:Восстанавливает|Лечит) (\d+) HP", effect)
        if hm:
            effect = "heal=" + hm.group(1) + effect[hm.end():]
        give = effect
        if r["result"] != r["id"] or r["count"] != 1:
            give = ("%s:%d" % (r["result"], r["count"])) + \
                (("; " + effect) if effect else "")
        recipe_cards.append("r %s | from=%s | gives=%s | station=%s"
                            % (r["id"], ings, give, owner))

    window_cards = []
    for w in windows:
        window_cards.append(
            "w %s | class=%s | extends=%s | file=%s | signals=%s | "
            "funcs=%s | controls=%s" % (
                w["label"], w["class"], w["base"], w["file"], w["signals"],
                "; ".join(w["funcs"]), ", ".join(w["controls"])))

    npc_cards = []
    rev_layout = {v: k for k, v in layout_keys.items()}
    station_values = set(station_consts.values())
    for nid, nname in npc_names.items():
        post = npc_posts.get(nid)
        if post:
            post_s = "at=%s %d,%d" % (rev_layout.get(post[0], post[0]),
                                      post[1], post[2])
        else:
            post_s = "at=?"
        segs = ["n " + nid, post_s]
        for role in npc_roles.get(nid, []):
            if role in station_values:
                segs.append("station=" + role)
            elif role.startswith("buyback="):
                segs.append(role)
            elif role == "guild: donate+board":
                segs.append("role=guild")
            else:
                segs.append("role=" + role)
        if nid == "edward" and donate_seg:
            segs.append(donate_seg)
        home = houses.get(nid)
        if home:
            segs.append("house=" + home)
        if nid in resident_pts["work"]:
            # точки ResidentLife внутри дома жителя (клетки интерьера):
            # сон — у кровати, работа — RESIDENT_WORK_CELLS, сидение/еда —
            # общий RESIDENT_TABLE_CELL; дверь внутрь — RESIDENT_DOOR_IN_CELL
            segs.append("sleep=%s@%d,%d" % ((home,) + resident_pts["bed"]))
            segs.append("work=%s@%d,%d" % (
                (home,) + resident_pts["work"][nid]))
            segs.append("seat=%s@%d,%d" % ((home,) + resident_pts["table"]))
        npc_cards.append(" | ".join(segs))

    # магазин Марты: ассортимент и ранговые пороги — из main (SHOP_GEAR_RANKS,
    # SHOP_GEAR_ORDER, SHOP_RES_RANKS, SHOP_RES_LIMITS), цены — из базы предметов
    price_by_id = {it["id"]: it["price"] for it in items}
    gear_ranks = {k: int(v) for k, v in re.findall(
        r'"(\w+)": (\d+)', const_block(main_src, "SHOP_GEAR_RANKS"))}
    om = re.search(r"const SHOP_GEAR_ORDER[^=]*=\s*\[([^\]]+)\]", main_src)
    gear_order = re.findall(r'"(\w+)"', om.group(1)) if om else list(gear_ranks)
    res_ranks = {k: int(v) for k, v in re.findall(
        r'"(\w+)": (\d+)', const_block(main_src, "SHOP_RES_RANKS"))}
    res_limits = {k: int(v) for k, v in re.findall(
        r'"(\w+)": (\d+)', const_block(main_src, "SHOP_RES_LIMITS"))}
    shop_cards = []
    by_rank = defaultdict(list)
    for iid in gear_order:
        if iid in gear_ranks:
            by_rank[gear_ranks[iid]].append(
                "%s:%d" % (iid, price_by_id.get(iid, 0)))
    for ridx in sorted(by_rank):
        shop_cards.append("shop marta | gear:%s | %s" % (
            rank_names[ridx], ",".join(by_rank[ridx])))
    res_parts = []
    for iid, ridx in res_ranks.items():
        part = "%s:%d rank=%s" % (iid, price_by_id.get(iid, 0),
                                  rank_names[ridx])
        if iid in res_limits:
            part += " limit=%d/day" % res_limits[iid]
        res_parts.append(part)
    if res_parts:
        shop_cards.append("shop marta | res | " + ", ".join(res_parts))

    # карточка игрока: статы — из player.gd и BalanceSystem, золото — main.gold
    player_src = (ROOT / "scripts/player.gd").read_text(encoding="utf-8")
    p_hp = int(re.search(r"var max_hp := (\d+)", player_src).group(1))
    p_speed = int(float(re.search(
        r"var speed := ([\d.]+)", player_src).group(1)))
    p_dmg = int(re.search(r"const HERO_BASE_DAMAGE: int = (\d+)",
                          texts[F_BALANCE]).group(1))
    p_gold = int(re.search(r"var gold := (\d+)", main_src).group(1))
    slot_list_p = re.search(r"const SLOTS[^=]*=\s*\[([^\]]+)\]", inv).group(1)
    equip_slots = [s.lower() for s in re.findall(r"SLOT_(\w+)", slot_list_p)]
    player_card = ("p hero | hp=%d | dmg=%d | speed=%d | bag=unlimited | "
                   "slots=%s | gold=main.gold start=%d" % (
                       p_hp, p_dmg, p_speed, ",".join(equip_slots), p_gold))

    board_cards = []
    for q in board_quests_list:
        gives = "gold:%d, exp:%d, gp:%d" % (q["gold"], q["exp"], q["gp"])
        if q["item"]:
            gives += ", item:" + q["item"]
        board_cards.append("q %s | rank=%s | type=%s | target=%s:%d | gives=%s"
                           % (q["id"], q["rank"], q["type"], q["target"],
                              q["amount"], gives))

    story_cards = []
    for q in story_quests:
        gives = "gold:%d, exp:%d, gp:%d" % (q["gold"], q["exp"], q["gp"])
        for iid, cnt in q["items"]:
            gives += ", item:%s" % iid + ((":" + cnt) if cnt != "1" else "")
        story_cards.append("q %s | rank=%s | giver=%s | steps=%s | gives=%s"
                           % (q["id"], q["rank"], q["giver"],
                              ", ".join(q["steps"]), gives))

    # карта-граф: рёбра, двери, карточки зон
    obj_cell = {}
    for lz, objs in objects.items():
        for t, x, y in objs:
            obj_cell.setdefault((lz, t), (x, y))
    edges = []
    door_links = []
    for lk in links:
        lkey = layout_keys.get(lk["from_zone"], lk["from_zone"])
        cell = obj_cell.get((lkey, lk["obj"]))
        side = side_of(cell, game_sizes[lk["from_zone"]]) if cell else ""
        rec = (lk["from_zone"], side, lk["to_zone"], lk["obj"], cell, lk["spawn"])
        if lk["obj"].startswith("portal_"):
            edges.append(rec)
        else:
            door_links.append(rec)

    def chain(start, want_side):
        seq = [start]
        cur = start
        seen = {start}
        while True:
            nxt = [e for e in edges if e[0] == cur and e[1] == want_side
                   and e[2] not in seen]
            if not nxt:
                return seq
            seq.append(nxt[0][2])
            seen.add(nxt[0][2])
            cur = nxt[0][2]

    chain_lines = []
    for want in ("E", "N"):
        seq = chain("village", want)
        if len(seq) > 1:
            chain_lines.append("- цепочка %s: %s" % (want, " → ".join(seq)))
    back_spawn = {}
    for a, s2, b, o, c, sp in door_links:
        if b == "village":
            back_spawn[a] = sp
    door_cards = []
    for a, side, b, obj, cell, spawn in door_links:
        if a != "village":
            continue
        e = "e %s | at=village %s | to=%s %d,%d" % (
            obj, ("%d,%d" % cell) if cell else "?", b, spawn[0], spawn[1])
        if b in back_spawn:
            e += " | back=%d,%d" % back_spawn[b]
        door_cards.append(e)
    portal_target = {}
    for a, side, b, obj, cell, spawn in edges:
        portal_target[(a, obj)] = b
    zone_cards = []
    for z in open_zones:
        lkey = layout_keys.get(z, z)
        objs = objects.get(lkey, [])
        parts = ["z %s | title=%s | size=%dx%d" % (
            z, titles.get(z, z), game_sizes[z][0], game_sizes[z][1])]
        spawns = defaultdict(list)
        for t, x, y in objs:
            if t.startswith("spawn_") and t[6:] in biome.values():
                spawns[t[6:]].append((x, y))
            elif t.startswith("spawn_hero"):
                parts.append("s %s at=%d,%d" % (t, x, y))
        for mid, pts in spawns.items():
            pk = packs(pts)
            parts.append("s %s count=%d packs=%s" % (
                mid, len(pts), ";".join(
                    "%d:%d,%d" % (len(g), centroid(g)[0], centroid(g)[1])
                    for g in pk)))
        deps = deposits.get(z, [])
        dep_agg = defaultdict(list)
        for t, x, y in deps:
            dep_agg[t].append((x, y))
        if dep_agg:
            parts.append("o " + ", ".join(
                "%s:%d at=%d,%d" % (t, len(pts), centroid(pts)[0],
                                    centroid(pts)[1])
                for t, pts in dep_agg.items()))
        es = []
        for t, x, y in objs:
            if t.startswith("portal_"):
                tgt = portal_target.get((z, t), "?")
                es.append("%s at=%d,%d to=%s side=%s" % (
                    t, x, y, tgt, side_of((x, y), game_sizes[z])))
        if es:
            parts.append("e " + ", ".join(es))
        if z == "village":
            parts.append("respawn=26,50")
        if z == "abyss_rift":
            parts.append("arena=56,24 25x25 boss=abyss_reaver at=68,36")
        zone_cards.append(" | ".join(parts))

    # данные и правила раскладки узлов: количества — из текущих DEPOSITS
    # (генератор считает сам), прямоугольники — из ROAD_RECTS карты
    counts_cards = []
    for z, lst in deposits.items():
        cnt = Counter(t for t, x, y in lst)
        counts_cards.append("counts %s | %s | всего=%d" % (
            z, ", ".join("%s=%d" % kv for kv in cnt.items()),
            sum(cnt.values())))
    dep_total = sum(len(v) for v in deposits.values())

    def rects_text(game_zone):
        lkey = layout_keys.get(game_zone, game_zone)
        return "; ".join("%d,%d-%d,%d" % (a, b, c, d)
                         for t, a, b, c, d in road_rects.get(lkey, []))

    floor_cards = ["floor %s: %s" % (z, rects_text(z))
                   for z in ("mine", "mine_depths", "abyss_rift")]
    roads_cards = ["roads %s: %s" % (z, rects_text(z))
                   for z in ("village", "forest", "ash_wastes", "gloam_grove")]

    # объекты карты: схема OBJECTS, манифест типов домов/мебели, экстерьеры
    # домов деревни и карточки интерьеров (objects= — что стоит внутри)
    obj_schema_lines = [
        "- Схема объектов карты: MapLayout.OBJECTS[зона_карты] — массив "
        "записей {\"type\": id, \"x\": int, \"y\": int} в тайлах; спрайт, "
        "масштаб и коллизию типа задаёт main.gd (_build_zone_objects) — "
        "см. манифест obj ниже; MapLayout.get_zone_objects(зона) добавляет "
        "ключи zone, type, object, x, y.",
    ]
    ex_ext = next((o for o in objects.get("village", [])
                   if o[0] == "villager_house"), None)
    ex_int = next((o for lz in objects for o in objects[lz]
                   if o[0] == "bed_decor"), None)
    if not CORE and ex_ext and ex_int:
        ex_lz = next(lz for lz in objects if ex_int in objects[lz])
        obj_schema_lines.append(
            "- Живые примеры OBJECTS: экстерьер — {\"type\": \"%s\", "
            "\"x\": %d, \"y\": %d} (village); интерьер — {\"type\": \"%s\", "
            "\"x\": %d, \"y\": %d} (%s)." % (
                ex_ext[0], ex_ext[1], ex_ext[2],
                ex_int[0], ex_int[1], ex_int[2], ex_lz))
    obj_cards = []
    for t in MANIFEST_TYPES:
        info = obj_manifest.get(t)
        if info:
            obj_cards.append("obj %s | tex=%s | size=%dx%d | col=%s" % (
                t, info["tex"], info["size"][0], info["size"][1],
                "да" if info["col"] else "нет"))
    village_objs = objects.get("village", [])
    house_segs = []
    for ht in ("guild_house", "hero_house", "villager_house",
               "villager_house_2", "villager_house_3", "villager_house_4",
               "villager_house_5"):
        cells = [(x, y) for t, x, y in village_objs if t == ht]
        if not cells:
            continue
        sz = obj_manifest.get(ht, {}).get("size", (0, 0))
        if ht.startswith("villager_house") and len(cells) > 1:
            house_segs.append("%s %dx%d at=%s" % (
                ht, sz[0], sz[1],
                ";".join("%d,%d" % c for c in cells)))
        else:
            for c in cells:
                house_segs.append("%s %dx%d at=%d,%d" % (ht, sz[0], sz[1],
                                                         c[0], c[1]))
    houses_card = "houses village | " + " | ".join(house_segs)
    interior_cards = []
    for z in interiors:
        lkey = layout_keys.get(z, z)
        objs = objects.get(lkey, [])
        cnt = Counter(t for t, x, y in objs
                      if t != "door_exit" and not t.startswith("npc_post_")
                      and not t.startswith("spawn_"))
        spawn = next((lk["spawn"] for lk in links if lk["to_zone"] == z),
                     None)
        back = next((lk for lk in links
                     if lk["from_zone"] == z and lk["obj"] == "door_exit"),
                    None)
        exit_cell = next(((x, y) for t, x, y in objs if t == "door_exit"),
                         None)
        segs = ["z " + z, "title=" + titles.get(z, z),
                "size=%dx%d" % game_sizes[z]]
        if spawn:
            segs.append("spawn=%d,%d" % spawn)
        if exit_cell and back:
            segs.append("exit=door_exit at=%d,%d back=%s %d,%d" % (
                exit_cell + (back["to_zone"],) + back["spawn"]))
        if cnt:
            segs.append("objects=" + ",".join(
                "%s:%d" % kv for kv in cnt.items()))
        interior_cards.append(" | ".join(segs))
    all_obj_types = {t for objs in objects.values() for t, x, y in objs}
    absent_labels = []
    known_types = all_obj_types | set(obj_manifest)
    for kw, label in (("roof", "крыш"), ("window", "окон"),
                      ("cauldron", "котла"), ("forge", "горна"),
                      ("anvil", "наковальни"), ("workbench", "верстака"),
                      ("armor", "стойки оружия"), ("book", "книг")):
        if not any(kw in t for t in known_types):
            absent_labels.append(label)
    obj_note_lines = []
    if absent_labels:
        note = ("- Отдельных типов объектов нет: " + ", ".join(absent_labels)
                + " — дома ставятся цельными спрайтами (guild_house / "
                  "hero_house / villager_house и варианты villager_house_2..5), "
                  "крыши и окна отдельно не размещаются.")
        if "TEX_SHELF" in tex_paths and "shelf" not in obj_manifest:
            note += (" Полка: текстура %s есть и прелоадится (TEX_SHELF), "
                     "но типа объекта shelf нет — не размещается."
                     % tex_paths["TEX_SHELF"])
        obj_note_lines.append(note)
    obj_note_lines.append(
        "- Каркас интерьеров: стены строит код (_build_interior_walls в "
        "main.gd) — ряды y=0..1 непроходимы (спрайты TEX_WALL сегментами "
        "по 3 тайла), остальное поле проходимо; спавн героя и выход — в "
        "карточках z интерьеров выше.")

    all_cards = ([c for c, u in item_entries] + monster_cards + node_cards
                 + recipe_cards
                 + window_cards + npc_cards + [player_card] + shop_cards
                 + board_cards + story_cards
                 + zone_cards + door_cards
                 + counts_cards + floor_cards + roads_cards
                 + obj_cards + [houses_card] + interior_cards)
    prev_cards = load_prev_cards()
    new_lines = new_section_lines(prev_cards, all_cards)

    # ------------------------------------------------------------- документ
    L = []
    L.append("BRIEF v%s | %s | i%d m%d z%d r%d n%d q%d w%d p1%s" % (
        version, today, len(items), len(monsters), len(game_sizes),
        len(recipes), len(npc_names),
        len(board_quests_list) + len(story_quests), len(windows),
        " | CORE (без координат)" if CORE else ""))
    L.append("# ПАСПОРТ ИГРЫ — «Гильдия авантюристов» (Guild RPG), Godot 4.7.2. "
             "Сгенерировано автоматически: `python3 tools/gen_brief.py`. "
             "Руками не править.")
    L.append("ЗАКОН: чего здесь нет, того не существует. Не хватает данных — "
             "спроси списком, код не пиши. В конце каждого ответа: ASSUMED — "
             "что предположил сверх паспорта, и версия BRIEF, с которой работал.")
    L.extend(KEY_LINES)
    L.append("## НОВОЕ (изменения карточек с прошлой выгрузки)")
    L.extend(new_lines)
    L.append("## 1. Масштаб")
    L.append("- Жанр: гильдейская RPG, вид top-down 3/4, тайл 32 px, тач-управление (Android).")
    L.append("- Цикл: гильдия → задания доски и сюжета → зоны/биомы → добыча и охота "
             "→ продажа/крафт по станциям → снаряжение и ранги F–S.")
    L.append("- Счётчики: зон %d (открытых %d по 96×72 + интерьеров %d), монстров %d, "
             "предметов %d, рецептов крафта %d, NPC %d, заданий доски %d, сюжетных %d. "
             "Время: 1 реальная секунда = 1 игровая минута; день с 06:00; "
             "фазы dawn 5 / day 8 / dusk 18 / night 21. Смерть героя = конец "
             "игры (game over), продолжить можно только загрузкой сохранения."
             % (len(game_sizes), len(open_zones), len(interiors), len(monsters),
                len(items), len(recipes), len(npc_names), board_quests,
                len(story_ids)))
    L.append("## 2. Контракты (сигнатуры без тел; типы опущены, кроме Dictionary)")
    L.append("### Inventory — autoload, claude/inventory_system_claude.gd")
    L.append("- Сигналы: " + ", ".join(
        s[0] + ("(" + s[1] + ")" if s[1] else "") for s in signals_of(inv)))
    inv_sigs = sig_lines(inv, ["_def", "add_item", "remove_item", "get_count",
                               "equip", "unequip", "get_equipped",
                               "total_damage_bonus", "total_defense",
                               "get_item_info", "get_bag", "save_data", "load_data"])
    L.append("- " + inv_sigs[0])  # _def — отдельной строкой, это главный контракт
    emit_sigs(L, inv_sigs[1:])
    info_keys = re.findall(r'"(\w+)":', re.search(
        r"var info := \{(.*?)\}", inv, re.S).group(1))
    L[-1] += " — get_item_info(id) -> ключи: " + ", ".join(info_keys) + \
        " (+ slot только у экипировки; имя — name, вид — type)."
    L.append("### GuildSystem — экземпляр main.guild_system (НЕ autoload), gemini/guild_system_gemini.gd")
    L.append("- Сигналы: " + ", ".join(
        s[0] + ("(" + s[1] + ")" if s[1] else "") for s in signals_of(guild)))
    emit_sigs(L, sig_lines(guild, ["can_take_quest", "take_quest", "add_progress",
                                   "is_quest_ready", "complete_quest",
                                   "get_rank_name", "get_available_quests",
                                   "save_data", "load_data"]))
    qbody = re.search(r"func _make_quest\(.*?return \{(.*?)\n\t\}", guild, re.S)
    qkeys = []
    if qbody:
        head = qbody.group(1).split('"reward"')[0]
        qkeys = re.findall(r'"(\w+)":', head) + ["reward"]
    L[-1] += " Словарь задания: ключи " + ", ".join(qkeys) + \
        "; reward = {gold, exp, guild_points, item}; active_quests = {id: прогресс}."
    L.append("### GamePause — autoload, claude/game_pause.gd")
    emit_sigs(L, sig_lines(texts[F_PAUSE], ["push_window", "pop_window",
                                            "is_blocked", "top_window",
                                            "open_windows", "reset",
                                            "open_menu", "close_menu"]))
    L[-1] += " Сигнал: window_close_requested(window_name) — «назад» при " \
        "back_closes_top_window=true."
    L.append("### TimeSystem — autoload, claude/time_system_claude.gd")
    L.append("- Сигналы: new_day(day), hour_changed(hour), phase_changed(phase). "
             "get_phase() -> enum int (DAWN=0..NIGHT=3); имя фазы — get_phase_name().")
    emit_sigs(L, sig_lines(texts[F_TIME], ["now", "get_day", "format_time",
                                           "advance", "time_to", "get_phase_name",
                                           "get_ambient_color", "save_data",
                                           "load_data"]))
    L.append("### MonsterAI — RefCounted, экземпляр на монстра, claude/monster_ai_claude.gd")
    states = enum_members(texts[F_AI], "State")
    L.append("- State (int enum): " + ", ".join(
        "%s=%d" % (s, i) for i, s in enumerate(states)))
    emit_sigs(L, sig_lines(texts[F_AI], ["setup", "set_param", "apply_stun",
                                         "get_state", "reset", "update"]))
    L[-1] += " update() -> {state, move_dir, want_attack, speed_mult, healed}; " \
        "поля can_see НЕТ — видимость гейтится через target_alive."
    L.append("### MonsterStats — gemini/monster_stats_gemini.gd")
    emit_sigs(L, sig_lines(texts[F_MONSTERS], ["get_stats", "roll_loot",
                                               "has_monster"]))
    L.append("### BalanceSystem — статические функции, gemini/balance_system_gemini.gd")
    emit_sigs(L, sig_lines(texts[F_BALANCE], ["xp_to_next", "total_xp_for_level",
                                              "hp_for_level", "base_damage_for_level",
                                              "player_hit_damage", "damage_taken",
                                              "monster_gold", "sell_price"]))
    L[-1] += " sell_ratio = 0.5; уровни героя 1–20."
    L.append("### CraftingStations — статические функции, claude/crafting_stations_claude.gd")
    emit_sigs(L, sig_lines(texts[F_CRAFT], ["recipes_for_station", "item_name",
                                            "can_craft", "craft"]))
    L[-1] += " Станции: " + ", ".join(
        "%s (константа %s)" % (v, k) for k, v in station_consts.items()
        if k in ("WORKBENCH", "ALCHEMY", "FORGE")) + \
        ". can_craft/craft -> {ok, reason, ...}; крафт атомарный."
    L.append("### ResidentLife — RefCounted, экземпляр на жителя, claude/resident_life_claude.gd")
    emit_sigs(L, sig_lines(texts[F_LIFE], ["setup", "set_route", "interrupt",
                                           "resume", "snap", "update"]))
    L[-1] += " update(time, npc_pos) -> {target, activity, anim, show_zzz, " \
        "label, inside, arrived, door_event[, teleport]}; " \
        "anim in walk/work/sit/sleep/idle."
    L.append("### Автозагрузки (project.godot [autoload]: имя = путь)")
    for i in range(0, len(autoloads), 6):
        L.append("- " + "; ".join("%s=res://%s" % (n, p)
                                  for n, p in autoloads[i:i + 6]))
    L.append("### Main — Node2D, scripts/main.gd (координатор: зоны, золото, "
             "сейвы, торговля, крафт, диалоги)")
    emit_sigs(L, sig_lines(texts[F_MAIN], [
        "start_new_game", "start_continue_game", "get_save_data",
        "apply_save_data", "save_game", "load_game", "add_xp",
        "add_guild_points", "get_player_damage", "roll_player_hit_damage",
        "get_player_stamina_max", "get_attack_speed_mult",
        "get_move_speed_mult", "apply_lifesteal", "set_player_hp",
        "set_ui_open", "talk_to_npc", "add_resource", "get_resource_count",
        "toggle_equip", "buy_item", "sell_to_resident", "donate_to_fund",
        "heal_at_anna", "craft_at_station", "cast_spell_slot",
        "try_gather_node", "try_chop_nearest_tree", "request_zone_change",
        "load_zone", "get_buyback_price", "open_inventory_screen",
        "open_trade_window", "open_quest_board", "get_enchant_level",
        "enchant_item", "on_player_death", "on_monster_killed", "play_sfx",
        "show_message"]))
    L.append("### Player — CharacterBody2D, scripts/player.gd")
    emit_sigs(L, sig_lines(texts[F_PLAYER], [
        "refresh_equipment", "is_sprinting", "get_facing_vec", "try_action",
        "try_attack", "try_dodge", "take_damage", "get_stamina",
        "get_stamina_max", "set_stamina", "restore_stamina_full",
        "get_active_status_labels", "has_status", "is_stunned",
        "apply_status", "reset_combat_state", "set_hp_from_state"]))
    L.append("### HUD — CanvasLayer, scripts/hud.gd (панели profile/npc/enchant "
             "— push_window(StringName(mode)); open_inventory/open_board/"
             "open_trade делегируют в main)")
    emit_sigs(L, sig_lines(texts[F_HUD], [
        "bind_game", "show_zone_banner", "show_achievement_toast",
        "close_panels", "is_panel_open", "refresh", "show_message",
        "show_dialog", "open_profile", "open_inventory", "open_board",
        "open_trade", "open_npc_panel", "open_enchant"]))
    L.append("### RpgMenu — class RpgMenu, CanvasLayer, layer=50, "
             "scripts/rpg_menu.gd")
    emit_sigs(L, sig_lines(texts[F_RPG_MENU], [
        "open_menu", "close_menu", "is_menu_open", "show_toast"]))
    L.append("### Spells — autoload, Node, scripts/spells.gd (MP и слоты "
             "заклинаний; сейв — bucket spells)")
    emit_sigs(L, sig_lines(texts[F_SPELLS], [
        "get_current_mp", "get_max_mp", "restore_mp", "unlocked_spells",
        "active_slots", "save_data", "load_data"]))
    L.append("### Prayer — class Prayer, Node, scripts/prayer.gd "
             "(молитва: +HP, вещь, телепорт; откат 60 с; слой 1)")
    L.append("- Сигналы: " + ", ".join(
        s[0] for s in signals_of(texts[F_PRAYER])))
    emit_sigs(L, sig_lines(texts[F_PRAYER], [
        "start_prayer", "cancel_prayer", "reset_cooldown",
        "get_cooldown_left", "set_cooldown_left"]))
    L.append("### ForestMaidens — class ForestMaidensSystem, Node, "
             "scripts/forest_maidens.gd (лесные девы: доверие, подарки, "
             "благословения, чат; сейв — bucket forest_maidens)")
    emit_sigs(L, sig_lines(texts[F_MAIDENS], [
        "get_trust", "get_active_zone_for_maiden", "spawn_for_zone",
        "clear_spawned", "try_interact_near", "interact", "play_dialogue",
        "save_data", "load_data", "on_prayer_completed", "get_llm_status"]))
    L.append("### MaidenAI — class MaidenAI, RefCounted, "
             "scripts/maidens_ai/maiden_ai.gd (офлайн-мозг дев, Этап А)")
    emit_sigs(L, sig_lines(texts[F_MAIDEN_AI], [
        "clear", "register_actor", "retreat_home", "get_waypoint_count",
        "get_actor_pos", "get_nearby_summary", "tick", "execute_action",
        "build_dialogue_lines"]))
    L.append("### MaidenLLM — class MaidenLLM, Node, "
             "scripts/maidens_ai/maiden_llm.gd (живой ИИ дев, Этап Б; конфиг "
             "user://ai_llm_config.json: enabled, api_key, base_url, model)")
    emit_sigs(L, sig_lines(texts[F_MAIDEN_LLM], [
        "load_config", "save_config", "is_available",
        "get_unavailable_reason", "format_error", "request_reply"]))
    L.append("### MaidenMemory — class MaidenMemory, RefCounted, "
             "scripts/maidens_ai/maiden_memory.gd (память дев, "
             "user://ai_memory.json)")
    emit_sigs(L, sig_lines(texts[F_MAIDEN_MEM], [
        "load_memory", "save_memory", "reset", "get_player_profile",
        "update_player_profile", "record_boss_kill", "sync_maiden_state",
        "record_fact", "get_facts", "record_chat", "get_chat",
        "get_pending_suggestion", "set_pending_suggestion",
        "record_gift_received", "get_gifts_received"]))
    L.append("### MaidenChatWindow — class MaidenChatWindow, CanvasLayer "
             "LAYER=62, scripts/maidens_ai/maiden_chat_window.gd")
    emit_sigs(L, sig_lines(texts[F_MAIDEN_CHAT], [
        "open", "close", "is_chat_open", "set_portrait_mood",
        "append_message", "show_error", "finish_waiting", "show_suggestion"]))
    L.append("### StoryQuests — class StoryQuestSystem, autoload, "
             "claude/story_quest_system_claude.gd")
    L.append("- Сигналы: " + ", ".join(
        s[0] for s in signals_of(texts[F_STORY])))
    emit_sigs(L, sig_lines(texts[F_STORY], [
        "set_guild_rank", "get_available_quests", "start_quest",
        "notify_monster_killed", "notify_talked_to", "can_turn_in",
        "try_turn_in", "get_progress_text", "get_dialogue", "get_quest",
        "get_active_quest_id", "is_completed", "save_data", "load_data",
        "reset"]))
    L.append("### Crafting — class CraftingSystem, autoload, "
             "claude/crafting_system_claude.gd; save_data() НЕТ — крафт и "
             "баффы не персистятся (только сессия)")
    L.append("- Сигналы: " + ", ".join(
        s[0] for s in signals_of(texts[F_CRAFT_SYS])))
    emit_sigs(L, sig_lines(texts[F_CRAFT_SYS], [
        "get_recipes", "can_craft", "craft", "use_item", "get_use_effect",
        "get_damage_buff", "reset_buff"]))
    L.append("### Achievements — class AchievementSystem, autoload, "
             "claude/achievement_system_claude.gd (при новой игре НЕ "
             "сбрасываются)")
    L.append("- Сигналы: " + ", ".join(
        s[0] for s in signals_of(texts[F_ACH])))
    emit_sigs(L, sig_lines(texts[F_ACH], [
        "notify_monster_killed", "notify_gathered",
        "notify_board_quest_completed", "notify_story_quest_completed",
        "notify_rank_changed", "notify_level_changed", "notify_gold_earned",
        "notify_zone_visited", "notify_death", "get_all",
        "get_unlocked_count", "is_unlocked", "save_data", "load_data"]))
    L.append("### ZoneState — autoload, Node, claude/zone_state_claude.gd "
             "(состояние зон: мёртвые монстры, собранные узлы)")
    emit_sigs(L, sig_lines(texts[F_ZONE_STATE], [
        "register_zone", "is_available", "mark_dead", "mark_gathered",
        "on_new_day", "save_data", "load_data"]))
    L.append("### Events — autoload, Node, scripts/events.gd (шина: %d "
             "сигналов; системы не зовут друг друга напрямую)" % len(bus_signals))
    for i in range(0, len(bus_signals), 8):
        L.append("- " + ", ".join(s[0] for s in bus_signals[i:i + 8]))
    L.append("### Окна и слои CanvasLayer (больше число — выше; слой из "
             "живого кода)")
    by_layer = defaultdict(list)
    for label, layer, indep, _rel in win_layers:
        by_layer[layer].append(label + ("" if indep else " (в родителе)"))
    for layer in sorted(by_layer):
        L.append("- слой %d: %s" % (layer, ", ".join(by_layer[layer])))
    shared = {}
    for layer in sorted(by_layer):
        indep = [label for label, l2, i2, _r in win_layers
                 if l2 == layer and i2]
        if len(indep) > 1:
            shared[layer] = indep
    if shared:
        L.append("- КОНФЛИКТЫ слоёв (один слой — два независимых окна): " +
                 "; ".join("%d: %s" % (k, ", ".join(v))
                           for k, v in shared.items()))
    L.append("### Пауза: кто push_window (имя окна в GamePause)")
    by_name = defaultdict(list)
    popped = set()
    for label, name, is_push in push_reg:
        if name.startswith("StringName(mode)"):
            # hud: push StringName(mode) и pop StringName(_mode) — режимы
            # profile/npc/enchant; pop покрывает те же имена
            for mode in ("profile", "npc", "enchant"):
                if is_push:
                    by_name[mode].append(label + " (StringName(mode))")
                else:
                    popped.add(mode)
            continue
        if is_push:
            by_name[name].append(label)
        else:
            popped.add(name)
    for i in range(0, len(by_name), 3):
        chunk = list(by_name.items())[i:i + 3]
        L.append("- " + "; ".join(
            "%s <- %s (pop: %s)" % (n, ", ".join(fs),
                                    "да" if n in popped else "нет")
            for n, fs in chunk))
    L.append("### Сейвы (ключи; файл guild_rpg_save.json v6, координатор "
             "Saves через Events.save_collect; main.get_save_data() живых "
             "вызовов не имеет — живой путь только через save_collect)")
    for label, rel, keys in save_reg:
        if label == "BUCKETS save_collect":
            L.append("- %s: %s" % (label, ", ".join(keys)))
        elif keys:
            L.append("- %s (%s): %s" % (label, rel, ", ".join(keys)))
        else:
            L.append("- %s (%s): save_data() нет" % (label, rel))
    L.append("- Crafting (claude/crafting_system_claude.gd): save_data() нет")
    L.append("- Progress: save_data есть, но в сейв напрямую не пишется — "
             "зеркала player_level/player_xp/player_hp в main")
    L.append("## 3. Реестры и карточки (закрытые списки; одна строка = одна запись)")
    kinds = []
    for it in items:
        if it["kind"] not in kinds:
            kinds.append(it["kind"])
    slot_list = re.search(r"const SLOTS[^=]*=\s*\[([^\]]+)\]", inv).group(1)
    slots = re.findall(r"SLOT_(\w+)", slot_list)
    stat_keys = sorted({k for it in items for k in it["stats"]})
    other_stats = [k for k in stat_keys
                   if STAT_FIELD.get(k, k) not in LEGEND_FIELDS]
    other_stats_s = ("; прочие ключи stats (" + ", ".join(other_stats) +
                     ") — карточки в разделе «БЕЗ ЛЕГЕНДЫ»") if other_stats \
        else "; прочих ключей stats вне легенды нет"
    L.append("- kind: " + " | ".join(kinds) + " — других нет; ресурсы: " +
             ", ".join(resource_order) + ". Слоты экипировки: " +
             ", ".join(s.lower() for s in slots) +
             " (tool — рука героя, слот для инструментов); статы предметов: damage→dmg=, defense→def=, "
             "hp→hp=" + other_stats_s + ".")
    L.append("### Предметы (%d; ещё %d — в «БЕЗ ЛЕГЕНДЫ»)"
             % (len(legend_items), len(nolegend_items)))
    for i in range(0, len(legend_items), 3):
        L.append("- " + " || ".join(legend_items[i:i + 3]))
    L.append("### Монстры (%d)" % len(monsters))
    for c in monster_cards:
        if CORE:
            # ядро: без packs-координат (groups= — только в полном BRIEF.md)
            c = re.sub(r" \| groups=[^|]*", "", c)
        L.append("- " + c)
    L.append("### Узлы добычи (%d)" % len(node_cards))
    for c in node_cards:
        L.append("- " + c)
    L.append("### Рецепты (%d)" % len(recipes))
    for i in range(0, len(recipe_cards), 2):
        L.append("- " + " || ".join(recipe_cards[i:i + 2]))
    L.append("### Окна (%d)" % len(windows))
    for c in window_cards:
        L.append("- " + c)
    L.append("### NPC (%d)" % len(npc_names))
    for c in npc_cards:
        L.append("- " + c)
    L.append("### Игрок")
    L.append("- " + player_card)
    L.append("### Магазин Марты (ассортимент по рангам; цена — за единицу)")
    for i in range(0, len(shop_cards), 2):
        L.append("- " + " || ".join(shop_cards[i:i + 2]))
    L.append("### Квесты доски (%d)" % len(board_quests_list))
    for i in range(0, len(board_cards), 3):
        L.append("- " + " || ".join(board_cards[i:i + 3]))
    L.append("### Квесты сюжета (%d)" % len(story_quests))
    for i in range(0, len(story_cards), 3):
        L.append("- " + " || ".join(story_cards[i:i + 3]))
    L.append("- Ранги (очки гильдии): " + ", ".join(
        "%s=%d" % (r, thresholds.get(r, -1)) for r in rank_names) +
        "; QuestType: " + ", ".join(
            "%s=%d" % (t, i) for i, t in enumerate(quest_types)) + ".")
    L.append("## 4. Карта-граф (клетки — тайлы; спавн = куда прибывает герой)")
    L.extend(chain_lines)
    if CORE:
        # ядро: только список зон (название, размер), по 4 зоны в строке;
        # двери, спавны, packs, DEPOSITS, floor/roads и объекты интерьеров —
        # в полном BRIEF.md
        compact_zones = []
        for z in open_zones:
            compact_zones.append("z %s %dx%d «%s»" % (
                z, game_sizes[z][0], game_sizes[z][1], titles.get(z, z)))
        for z in interiors:
            compact_zones.append("z %s %dx%d «%s» (интерьер)" % (
                z, game_sizes[z][0], game_sizes[z][1], titles.get(z, z)))
        for i in range(0, len(compact_zones), 4):
            L.append("- " + " || ".join(compact_zones[i:i + 4]))
    else:
        for i in range(0, len(door_cards), 3):
            L.append("- " + "; ".join(door_cards[i:i + 3]))
        for c in zone_cards:
            L.append("- " + c)
    L.append("### Объекты карты, дома и интерьеры")
    L.extend(obj_schema_lines)
    for i in range(0, len(obj_cards), 3):
        L.append("- " + " || ".join(obj_cards[i:i + 3]))
    if CORE:
        for c in interior_cards:
            # ядро: интерьер без списка объектов (только spawn/exit)
            c = re.sub(r" \| objects=[^|]*", "", c)
            L.append("- " + c)
    else:
        L.append("- " + houses_card)
        for c in interior_cards:
            L.append("- " + c)
    L.extend(obj_note_lines)
    L.append("### Данные и правила раскладки узлов (DEPOSITS)")
    L.append("- Схема: DEPOSITS = {zone: [{type, x, y}]} (scripts/data.gd); "
             "координаты — тайлы, (0,0) — левый верхний угол зоны 96×72; "
             "узлы в игре строятся из DEPOSITS, а не из объектов карты.")
    if CORE:
        L.append("- Итого узлов: %d. Состав типов зоны, количества и "
                 "раскладка клеток — в полном BRIEF.md." % dep_total)
    else:
        for i in range(0, len(counts_cards), 2):
            L.append("- " + " || ".join(counts_cards[i:i + 2]))
        L.append("- Итого узлов: %d. Состав типов зоны и количества выше "
                 "зафиксированы: менять нельзя — меняется только раскладка "
                 "клеток." % dep_total)
    L.append("- Раскладка: тип в зоне делится не более чем на 2 кластера; "
             "узел — не дальше 2 тайлов от центра кластера по каждой оси; "
             "центры кластеров разных типов ≥20 тайлов друг от друга, "
             "одного типа ≥12; до порталов ≥8; на клетки дорог (roads ниже) "
             "узлы не ставить.")
    L.append("- Пещеры (mine, mine_depths, abyss_rift): ходить можно только "
             "по полу; узел — только на клетке, у которой есть ортогонально "
             "соседняя клетка пола (floor ниже).")
    L.append("- Арена abyss_rift: (56,24) — левый верхний угол, размер "
             "25×25, центр (68,36); узлы внутри арены запрещены.")
    if not CORE:
        for c in floor_cards:
            L.append("- " + c)
        for c in roads_cards:
            L.append("- " + c)
    L.append("## 5. Грабли (правила из истории багов)")
    for i in range(0, len(GRABLES), 3):
        L.append("- " + " • ".join(GRABLES[i:i + 3]))
    L.append("## 6. БЕЗ ЛЕГЕНДЫ (карточки с полями вне таблицы полей раздела 0; "
             "данные не выброшены — поле ждёт места в легенде)")
    if nolegend_items:
        for c, unknown in nolegend_items:
            L.append("- " + c + " | вне легенды: " + ", ".join(unknown))
    else:
        L.append("- пусто")

    out = "\n".join(L) + "\n"
    out_name = "BRIEF_CORE.md" if CORE else "BRIEF.md"
    (ROOT / out_name).write_text(out, encoding="utf-8")
    save_snapshot(all_cards)
    print("%s: %d строк, версия v%s (%s)"
          % (out_name, len(L), version,
             "project.godot" if project_version() else "fallback: хэш реестров"))


GRABLES = [
    "kind вне списка resource|weapon|armor|tool не стакается и сохраняется в сейв поштучно как gear.",
    "Игроку никогда не показывать сырые id и ключи (item_name бери из Inventory.get_item_info(id)[\"name\"]).",
    "GamePause.pop_window(window_name) — ОДИН аргумент; push_window(window_name, node).",
    "Сигнал quest_completed(quest_id, reward) — ДВА аргумента; сигнала quest_taken не существует.",
    "get_available_quests() возвращает только доступные задания (без активных и закрытых по рангу); все задания — в quests_db.",
    "Золото — main.gold (int), это НЕ предмет инвентаря.",
    "Инструменты (kind=tool) экипируются в слот tool (рука героя): equip() выводит слот из kind; слоты weapon/tool/helmet/chest/shield.",
    "Шансы лута и трофеев — доли 0..1, не проценты.",
    "GuildSystem — экземпляр main.guild_system, не синглтон и не autoload; StoryQuests/Crafting/Achievements/Inventory/TimeSystem/GamePause/ZoneState — autoload.",
    "Экипировка при equip() УХОДИТ из сумки: get_count считает только сумку.",
    "Расходники (зелья, эликсиры, еда) имеют kind=resource, отдельного типа potion/food нет.",
    "get_phase() возвращает enum int, не строку; имя фазы — get_phase_name().",
    "Таймеры игровой логики при паузе: create_timer(t, false) — иначе тикают сквозь паузу.",
    "Смерть = game over: BalanceSystem.death_gold_penalty и штраф +4 часа НЕ применять, сейв при смерти не перезаписывать.",
    "Цены скупки BUYBACK в карточках NPC — номинальные: main.get_buyback_price клампит их к цене покупки у Марты − 1 (wood 2→1, stone 3→2, berry 2→1; со скидкой древа кламп ещё ниже).",
    "Узлы добычи в игре строятся из GuildData.DEPOSITS (scripts/data.gd), а не из объектов карты; добыча требует инструмент по GatheringRules (кирка/топор).",
    "Монстры живут по одному виду на биом (BIOME_MONSTERS карты); уровней у монстров в игре нет — get_stats зовётся на базовом уровне.",
    "ИСКЛЮЧЕНИЯ ИМЁН: ore_rock — id узла добычи, хотя без суффикса _node; не выдумывать iron_ore_node. house_interior — дом ГЕРОЯ; остальные дома жителей — <owner>_house (marta_house и т.д.); id hero_house_interior не существует. Id не образуются по шаблону: бери только из паспорта.",
    "У инструментов в базе ключа slot нет — слот tool выводится из kind=tool (Inventory.SLOTS = weapon/tool/helmet/chest/shield); поэтому в карточках предметов slot= у kind=T не выводится.",
]

if __name__ == "__main__":
    sys.exit(main())
