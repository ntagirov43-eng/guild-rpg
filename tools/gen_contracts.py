#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Генератор CONTRACTS.md из живого кода + авто-линт архитектуры.

Запуск (из любого каталога):  python3 tools/gen_contracts.py
CONTRACTS.md руками НЕ править — пересобирается из кода. Только stdlib.
Пригоден для вызова из run_gate.py после каждого патча: запуск без
аргументов, код возврата 0 при успехе; предупреждения линта — в stdout,
генерацию не валят, но видны.

Что проверяет линт (всё — парсингом живого кода, без захардкоженных
списков известных проблем):
  (а) конфликт слоёв — один CanvasLayer.layer занят двумя и более
      НЕЗАВИСИМЫМИ окнами (Control внутри чужого слоя — не конфликт);
  (б) висячие сигналы шины Events и остальных сигналов проекта:
      эмиттер есть, подписчика нет — и наоборот (обработчик есть,
      эмиттера нет). Эмиттеры ищутся по шаблонам Events.X.emit(...),
      emit_signal(&"X", ...), _emit/_emit_event(&"X", ...); подписчики —
      по X.connect(...), connect/_safe_connect(&"X", ...).
      Динамические эмиты через переменную signal_name (merchants.gd
      _emit_event) разрешаются по местам вызова _emit_event(&"X", ...).
  (в) back_closes_top_window: дефолт false в game_pause.gd и никто
      в коде не ставит его в true — ветка window_close_requested мёртвая.
  (г) обход паузы: get_tree().paused присваивается вне game_pause.gd.
  Сигналы, переданные как Callable и эмитимые через переменную .emit(),
  линт относит к динамическим эмитентам (не предупреждение).

Baseline: --save-baseline сохраняет текущие предупреждения в
tools/contracts_baseline.json (нормализованные — без номеров строк, чтобы
сдвиг строк при патче не давал ложных «новых»); --check-baseline падает
(код 1), если появилось хоть одно НОВОЕ предупреждение против baseline.
Снятые предупреждения (патч починил) — не провал, только информация.
"""
import argparse
import json
import re
import sys
from collections import defaultdict
from datetime import date
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import gen_brief  # noqa: E402  (парсеры слоёв/паузы/сейвов — один источник)


def read(rel):
    return (ROOT / rel).read_text(encoding="utf-8")


def live_files():
    """Живые .gd: scripts/ + claude/ + gemini/, без архивных копий.
    Общее правило, не список имён: исключается файл, если
    (а) это дубль-копия — <x>_claude.gd / <x>_gemini.gd, а <x>.gd есть
        в scripts/ или claude/ (живой файл — тот, что без суффикса);
    (б) имя содержит _snippet_ / _example_ / _fixes_ — архивный сниппет;
    (в) имя содержит _part<N>_ — фрагмент-исходник, а не система."""
    out = []
    for base in ("scripts", "claude", "gemini"):
        for p in sorted((ROOT / base).rglob("*.gd")):
            out.append(str(p.relative_to(ROOT)))
    have = set(out)
    res = []
    for rel in out:
        stem = Path(rel).stem
        if "_snippet_" in stem or "_example_" in stem or "_fixes_" in stem:
            continue
        if re.search(r"_part\d+_", stem):
            continue
        base_stem = stem
        for suf in ("_claude", "_gemini"):
            if base_stem.endswith(suf):
                base_stem = base_stem[:-len(suf)]
                break
        if base_stem != stem:
            if ("scripts/" + base_stem + ".gd" in have
                    or "claude/" + base_stem + ".gd" in have):
                continue
        res.append(rel)
    return res


# ------------------------------------------------------------------ слои
LAYER_FILES = gen_brief.WINDOW_LAYER_FILES


def scan_layers(main_src):
    """[(окно, слой, файл, строка, независимый)] — как в gen_brief, но со
    строками для ссылок файл:строка."""
    out = []
    for label, rel in LAYER_FILES:
        src = read(rel)
        layer = line = None
        for pat in (r"const\s+MENU_LAYER\s*(?::[^=]*)?:?=\s*(\d+)",
                    r"const\s+LAYER\s*(?::[^=]*)?:?=\s*(\d+)"):
            m = re.search(pat, src)
            if m and (label == "pause_menu" or "MENU" not in pat):
                layer = int(m.group(1))
                line = src[:m.start()].count("\n") + 1
                break
        if layer is None:
            m = re.search(r"(?m)^\tlayer\s*=\s*(-?\d+)\s*$", src)
            if m:
                layer, line = int(m.group(1)), src[:m.start()].count("\n") + 1
        if layer is None:
            m = re.search(r"(?m)^\s*(?:self\.)?layer\.layer\s*=\s*(-?\d+)",
                          src)
            if m:
                layer, line = int(m.group(1)), src[:m.start()].count("\n") + 1
        if layer is None and re.search(r"(?m)^extends\s+CanvasLayer", src):
            layer, line = 1, 1  # дефолт CanvasLayer
        if layer is None:
            continue
        out.append((label, layer, rel, line, True))
    for var, label in gen_brief.MAIN_LAYERS.items():
        m = re.search(re.escape(var) + r"\.layer\s*=\s*(-?\d+)", main_src)
        if m:
            out.append((label, int(m.group(1)), "scripts/main.gd",
                        main_src[:m.start()].count("\n") + 1, True))
    m = re.search(r"dlg_layer\.layer\s*=\s*(-?\d+)", read("scripts/hud.gd"))
    if m:
        hud_src = read("scripts/hud.gd")
        out.append(("hud.dlg_layer", int(m.group(1)), "scripts/hud.gd",
                    hud_src[:m.start()].count("\n") + 1, True))
        out.append(("dialog_window", int(m.group(1)),
                    "claude/dialog_window_claude.gd", None, False))
    out.append(("quest_board", 55, "claude/quest_board_claude.gd", None,
                False))
    out.append(("inventory_screen", 60, "scripts/inventory_screen.gd", None,
                False))
    return out


# ------------------------------------------------------------------ пауза
def scan_push():
    """[(файл, строка, имя окна, push?)] — push/pop GamePause по живому коду."""
    out = []
    for rel in gen_brief.PUSH_SCAN_FILES:
        try:
            src = read(rel)
        except FileNotFoundError:
            continue
        consts = dict(re.findall(
            r"const\s+(WINDOW_NAME|WINDOW_ID|MENU_WINDOW)\b[^=]*=\s*&\"([^\"]+)\"",
            src))
        label = rel.split("/")[-1].replace(".gd", "")
        for i, ln in enumerate(src.splitlines(), 1):
            if ln.strip().startswith("#"):
                continue
            if re.match(r"\s*func (push_window|pop_window)\(", ln):
                continue
            for m in re.finditer(
                    r"(push_window|pop_window)\(\s*([^,\)]+)", ln):
                arg = m.group(2).strip()
                if arg.startswith('&"'):
                    name = arg[2:-1]
                elif arg in consts:
                    name = consts[arg]
                elif arg.startswith("StringName("):
                    name = "StringName(mode)"
                else:
                    name = arg
                out.append((rel, i, name, m.group(1) == "push_window"))
    return out


# ------------------------------------------------------------------ сигналы
EMIT_RES = [
    re.compile(r"\.(\w+)\.emit\s*\("),
    # bare-эмит внутри класса, где сигнал объявлен: `prayer_completed.emit(`
    re.compile(r"(?<![\w.])(\w+)\.emit\s*\("),
    re.compile(r"emit_signal\(\s*&?\"(\w+)\""),
    re.compile(r"(?:_emit|_emit_event)\(\s*&?\"(\w+)\""),
]
CONNECT_RES = [
    re.compile(r"\.(\w+)\.connect\s*\("),
    re.compile(r"(?:connect|_safe_connect)\(\s*&?\"(\w+)\""),
    re.compile(r"_safe_connect\(\s*\w+\s*,\s*&?\"(\w+)\""),
]
# Сигнал, переданный как Callable-аргумент (pause_menu: _add_button(...,
# resume_pressed)) и вызванный где-то в файле через переменную action.emit():
# статический эмит по имени не находится — это динамический эмит.
DYN_EMIT_RE = re.compile(r"(?<![\w.])[A-Za-z_]\w*\.emit\s*\(")


def scan_signals(files):
    """{сигнал: {"decl": [...], "emit": [...], "conn": [...], "dyn": [...]}}.
    Декларации — все `signal X` в живых файлах; emit/conn — один проход
    по файлу общими шаблонами; dyn — сигнал передан как Callable и
    эмитится через переменную (механизм, не список имён)."""
    texts = {}
    decl = defaultdict(list)
    for rel in files:
        src = gen_brief.strip_gd_comments(read(rel))
        texts[rel] = src
        for m in re.finditer(r"(?m)^signal\s+(\w+)", src):
            decl[m.group(1)].append(
                (rel, src[:m.start()].count("\n") + 1))
    emits = defaultdict(set)
    conns = defaultdict(set)
    for rel, src in texts.items():
        for pat in EMIT_RES:
            for m in pat.finditer(src):
                emits[m.group(1)].add((rel, src[:m.start()].count("\n") + 1))
        for pat in CONNECT_RES:
            for m in pat.finditer(src):
                conns[m.group(1)].add((rel, src[:m.start()].count("\n") + 1))
    out = {}
    for name, dsites in decl.items():
        dyn = []
        if not emits.get(name):
            for rel, src in texts.items():
                if not DYN_EMIT_RE.search(src):
                    continue
                for m in re.finditer(
                        r"(?<![\w.\"&])" + re.escape(name) + r"(?=\s*[,)])",
                        src):
                    dyn.append((rel, src[:m.start()].count("\n") + 1))
        out[name] = {"decl": dsites, "emit": sorted(emits.get(name, ())),
                     "conn": sorted(conns.get(name, ())),
                     "dyn": sorted(set(dyn))}
    return out


def ref(sites, limit=4):
    txt = ", ".join("%s:%d" % (r, ln) for r, ln in sites[:limit])
    if len(sites) > limit:
        txt += " (+%d)" % (len(sites) - limit)
    return txt or "—"


# ------------------------------------------------------------------ baseline
BASELINE_PATH = HERE / "contracts_baseline.json"
WARN_LINE_RE = re.compile(r":\d+")


def normalize_warning(w):
    """Нормализованный текст предупреждения для сравнения с baseline:
    номера строк убираются (сдвиг строк при патче — не новое
    предупреждение), путь файла и имя сигнала остаются."""
    return re.sub(r"\s+", " ", WARN_LINE_RE.sub("", w)).strip()


def save_baseline(warnings):
    """Baseline — мультисеты нормализованных предупреждений: текст
    без номеров строк -> сколько раз встречается. Сдвиг строк при патче
    счётчики не меняет; 4-й обход паузы в том же файле — уже НОВОЕ
    (счётчик вырос), а починенное предупреждение — просто снято."""
    from collections import Counter
    counts = Counter(normalize_warning(w) for w in warnings)
    data = {
        "generated": date.today().isoformat(),
        "count": sum(counts.values()),
        "warnings": dict(sorted(counts.items())),
        "raw": sorted(set(warnings)),
    }
    BASELINE_PATH.write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8")
    return data


def check_baseline(warnings):
    """(новые, снятые) против baseline — по мультисетам.
    FileNotFoundError — baseline нет; ValueError/KeyError — повреждён."""
    from collections import Counter
    data = json.loads(BASELINE_PATH.read_text(encoding="utf-8"))
    base = Counter(data["warnings"])
    cur = Counter(normalize_warning(w) for w in warnings)
    new = []
    for text, n in sorted((cur - base).items()):
        new.extend([text] * n)
    resolved = []
    for text, n in sorted((base - cur).items()):
        resolved.extend([text] * n)
    return new, resolved


def parse_args():
    ap = argparse.ArgumentParser(description="Генератор CONTRACTS.md + линт")
    ap.add_argument("--save-baseline", action="store_true",
                    help="сохранить текущие предупреждения в "
                         "tools/contracts_baseline.json")
    ap.add_argument("--check-baseline", action="store_true",
                    help="упасть (код 1), если есть НОВЫЕ предупреждения "
                         "против baseline")
    return ap.parse_args()


def main():
    texts = {rel: read(rel) for rel in gen_brief.SOURCES}
    main_src = texts[gen_brief.F_MAIN]
    version = gen_brief.compute_version(texts)
    today = date.today().isoformat()
    files = live_files()

    layers = scan_layers(main_src)
    pushes = scan_push()
    save_reg = gen_brief.parse_save_registry(texts)
    sigs = scan_signals(files)

    warnings = []

    # (а) конфликты слоёв — только независимые окна
    by_layer = defaultdict(list)
    for label, layer, _rel, _ln, indep in layers:
        if indep:
            by_layer[layer].append(label)
    layer_conflicts = {k: sorted(v) for k, v in by_layer.items()
                       if len(v) > 1}
    for layer in sorted(layer_conflicts):
        warnings.append(
            "КОНФЛИКТ СЛОЁВ: layer %d занят окнами: %s" % (
                layer, ", ".join(layer_conflicts[layer])))

    # (б) висячие сигналы
    dangling_emit, dangling_conn, dyn_emits, unused = [], [], [], []
    for name in sorted(sigs):
        d = sigs[name]
        if d["emit"] and not d["conn"]:
            dangling_emit.append(name)
            warnings.append(
                "СИГНАЛ БЕЗ ПОДПИСЧИКА: %s — эмитится (%s), подписчика нет"
                % (name, ref(d["emit"], 2)))
        elif d["conn"] and not d["emit"]:
            if d["dyn"]:
                # сигнал передан как Callable и эмитится через переменную
                # (pause_menu: action.emit()) — эмит есть, но динамический
                dyn_emits.append(name)
            else:
                dangling_conn.append(name)
                warnings.append(
                    "СИГНАЛ БЕЗ ЭМИТТЕРА: %s — обработчик есть (%s), "
                    "эмиттера нет" % (name, ref(d["conn"], 2)))
        elif not d["emit"] and not d["conn"]:
            unused.append(name)

    # (в) back_closes_top_window
    gp_src = read("claude/game_pause.gd")
    dm = re.search(r"var back_closes_top_window\s*:?=\s*(true|false)",
                   gp_src)
    default = dm.group(1) if dm else "?"
    setters = []
    for rel in files:
        src = gen_brief.strip_gd_comments(read(rel))
        for m in re.finditer(
                r"back_closes_top_window\s*:?=\s*true", src):
            if "var back_closes_top_window" in src[
                    max(0, m.start() - 40):m.start()]:
                continue
            setters.append((rel, src[:m.start()].count("\n") + 1))
    if default == "false" and not setters:
        warnings.append(
            "BACK_CLOSES МЁРТВ: back_closes_top_window=false "
            "(claude/game_pause.gd) и никто в коде не ставит его в true — "
            "сигнал window_close_requested («назад» Android) не шлётся")

    # (г) обход паузы: прямое присваивание get_tree().paused вне GamePause
    pause_bypass = []
    for rel in files:
        if rel == "claude/game_pause.gd":
            continue
        src = gen_brief.strip_gd_comments(read(rel))
        for m in re.finditer(r"get_tree\(\)\.paused\s*=", src):
            pause_bypass.append((rel, src[:m.start()].count("\n") + 1))
    for rel, ln in pause_bypass:
        warnings.append(
            "ПАУЗА В ОБХОД: %s:%d трогает get_tree().paused напрямую, "
            "мимо GamePause" % (rel, ln))

    # ------------------------------------------------------------- документ
    L = []
    L.append("# CONTRACTS.md — «Гильдия авантюристов» (Godot 4.7.2)")
    L.append("# Единый реестр контрактов архитектуры. Только живой код; "
             "источник — файл:строка.")
    L.append("# Сгенерировано автоматически: python3 tools/gen_contracts.py. "
             "Руками не править.")
    L.append("# BRIEF v%s (%s); детали — BRIEF.md; живой код главнее паспорта."
             % (version, today))
    L.append("")
    L.append("## 1. CanvasLayer: кто на каком слое (больше число — выше)")
    for label, layer, rel, ln, indep in sorted(
            layers, key=lambda t: (t[1], t[0])):
        where = "%s:%d" % (rel, ln) if ln else rel
        note = "" if indep else " — Control, слой родителя"
        L.append("# %4d  %s (%s)%s" % (layer, label, where, note))
    if layer_conflicts:
        L.append("# ВНИМАНИЕ: слои заняты дважды — " + "; ".join(
            "%d: %s" % (k, ", ".join(v))
            for k, v in sorted(layer_conflicts.items())) +
            "; порядок внутри одного слоя решает дерево сцены.")
    L.append("")
    L.append("## 2. Пауза: GamePause (claude/game_pause.gd) — координатор "
             "паузы (get_tree().paused); прямой доступ вне него — см. линте §5")
    L.append("# push_window(name, node=null): дедупликация (повторный push "
             "поднимает окно наверх);")
    L.append("#   пауза-меню (&\"pause_menu\") всегда выше окон. С node — "
             "авто-pop при tree_exiting (_watch).")
    L.append("# pop_window(name): повторный/лишний вызов безопасен. "
             "is_blocked() — есть ли окна в стеке.")
    L.append("# open_menu()/close_menu()/toggle_menu()/is_menu_open(); "
             "сигнал window_close_requested(name).")
    by_name = defaultdict(list)
    popped = set()
    for rel, ln, name, is_push in pushes:
        if name == "StringName(mode)":
            for mode in ("profile", "npc", "enchant"):
                if is_push:
                    by_name[mode].append("%s:%d (StringName(mode))" % (rel, ln))
                else:
                    popped.add(mode)
            continue
        if is_push:
            by_name[name].append("%s:%d" % (rel, ln))
        else:
            popped.add(name)
    L.append("# КТО PUSHИТ (имя окна): " + "; ".join(
        "%s (%s; pop: %s)" % (n, ", ".join(sorted(fs)),
                              "да" if n in popped else "НЕТ")
        for n, fs in sorted(by_name.items())))
    L.append("# back_closes_top_window=%s (дефолт); ставит в true: %s" % (
        default, ref(setters) if setters else "никто"))
    subs = sigs.get("window_close_requested", {})
    L.append("# На window_close_requested подписаны: %s" % (
        ref(subs.get("conn", [])) if subs else "—"))
    L.append("")
    L.append("## 3. Сейвы user://")
    L.append("# guild_rpg_save.json, v6 (scripts/main.gd). Ключи "
             "get_save_data и save_data() по системам; живой путь записи — "
             "только через Events.save_collect (координатор Saves, tmp+rename).")
    for label, rel, keys in save_reg:
        if label == "BUCKETS save_collect":
            L.append("# bucket save_collect: %s" % ", ".join(keys))
        elif keys:
            L.append("# %s (%s): %s" % (label, rel, ", ".join(keys)))
        else:
            L.append("# %s (%s): save_data() нет" % (label, rel))
    L.append("# Crafting (claude/crafting_system_claude.gd): save_data() нет — "
             "крафт/баффы не персистятся.")
    L.append("# ai_memory.json (scripts/maidens_ai/maiden_memory.gd) — см. "
             "MaidenMemory выше; ai_llm_config.json "
             "(scripts/maidens_ai/maiden_llm.gd) — save_config: enabled, "
             "api_key, base_url, model.")
    L.append("")
    L.append("## 4. Сигналы (scripts/events.gd — шина; кто объявляет → "
             "кто реагирует)")
    bus = gen_brief.event_signals(texts[gen_brief.F_EVENTS])
    L.append("# Всего сигналов шины: %d. Детально — сигналы LLM/дев:" % len(bus))
    for name in ("llm_config_save_requested", "llm_config_requested",
                 "llm_config_loaded", "llm_config_saved",
                 "maiden_suggestion_offered", "maiden_suggestion_accepted",
                 "maiden_suggestion_declined", "maiden_hit_requested"):
        d = sigs.get(name, {"emit": [], "conn": []})
        L.append("# %s: эмитит %s → подписаны %s" % (
            name, ref(d["emit"]), ref(d["conn"])))
    L.append("# Все сигналы шины: " + ", ".join(s[0] for s in bus))
    L.append("")
    L.append("## 5. ЛИНТ — предупреждения (проверяется при каждой генерации)")
    if warnings:
        for w in warnings:
            L.append("# ! " + w)
    else:
        L.append("# чисто: конфликтов слоёв и висячих сигналов нет")
    if dyn_emits:
        L.append("# (инфо) динамический эмит (сигнал передан как Callable, "
                 "эмитится через переменную .emit()): %s"
                 % ", ".join("%s (%s)" % (n, ref(sigs[n]["dyn"], 1))
                             for n in dyn_emits))
    if unused:
        L.append("# (инфо) объявлены, но ни разу не эмитятся и не "
                 "подписываются: %s" % ", ".join(unused))
    L.append("")
    L.append("## 6. Формат данных КЛЮЧ и BRIEF (одна строка)")
    L.append("# тип id | поле=значение | …; i предмет, m монстр, n NPC, "
             "z зона, s спавн, e выход, o узел, r рецепт,")
    L.append("# q квест, w окно, p игрок; шанс — доля 0..1; незнакомая "
             "буква/поле — спроси, не гадай.")
    L.append("# BRIEF v%s (%s); детали — BRIEF.md; живой код главнее паспорта."
             % (version, today))

    out = "\n".join(L) + "\n"
    (ROOT / "CONTRACTS.md").write_text(out, encoding="utf-8")
    print("CONTRACTS.md: %d строк, версия v%s" % (len(L), version))
    print("Линт: предупреждений %d (конфликты слоёв: %d, сигналов без "
          "подписчика: %d, сигналов без эмиттера: %d, back_closes: %d, "
          "обход паузы: %d)"
          % (len(warnings), len(layer_conflicts), len(dangling_emit),
             len(dangling_conn), 1 if (default == "false" and not setters)
             else 0, len(pause_bypass)))
    for w in warnings:
        print("  ! " + w)
    if dyn_emits:
        print("  (инфо) динамический эмит (Callable): %s"
              % ", ".join(dyn_emits))
    if unused:
        print("  (инфо) неиспользуемых сигналов: %d: %s"
              % (len(unused), ", ".join(unused)))

    args = parse_args()
    if args.save_baseline:
        data = save_baseline(warnings)
        print("Baseline сохранён: %s (%d предупреждений)"
              % (BASELINE_PATH, data["count"]))
    if args.check_baseline:
        try:
            new, resolved = check_baseline(warnings)
        except FileNotFoundError:
            print("ОШИБКА: baseline отсутствует: %s — сначала "
                  "python3 tools/gen_contracts.py --save-baseline"
                  % BASELINE_PATH, file=sys.stderr)
            return 2
        except (ValueError, KeyError) as e:
            print("ОШИБКА: baseline повреждён: %s" % e, file=sys.stderr)
            return 2
        if new:
            print("НОВЫХ ПРЕДУПРЕЖДЕНИЙ ПРОТИВ BASELINE: %d" % len(new))
            for w in new:
                print("  + " + w)
            return 1
        print("Baseline: новых предупреждений нет (снято: %d)"
              % len(resolved))
    return 0


if __name__ == "__main__":
    sys.exit(main())
