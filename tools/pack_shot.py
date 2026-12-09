#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""pack_shot.py — собирает ONE-SHOT бандл out/NEON_SHOT.txt для Gemini 4 Neon.

Состав бандла (правила пользователя 2026-12-09 17:29 и 17:45, файл RULES.md):
BRIEF_CORE.md + CONTRACTS.md + ROADMAP.md — ВСЕГДА ЦЕЛИКОМ, затем нужные
куски кода. ЖЁСТКИЙ ЛИМИТ 100 КБ (102 400 Б). Если документы + код не
влезают — урезается кодовая вырезка (сначала окна контекста, потом TOC
гигантов, якорные функции — в последнюю очередь), а не документы.

Запуск (из корня проекта):
  python3 tools/pack_shot.py --task "текст задачи" [--world] file1.gd file2.gd ...

Точеная вырезка (не полные файлы):
  - файлы до ~400 строк — целиком, с номерами строк;
  - гиганты (main.gd 5406 строк, map_layout_biomes_gemini.gd 2069 строк) —
    НЕ целиком: оглавление всех func с номерами строк + точные ПОЛНЫЕ
    функции/окна вокруг мест интеграции. Места интеграции — имена
    функций/сигналов из текста задачи.

Зависимости дотягиваются автоматически: если в задаче упомянуты вызовы
в main.gd / player.gd / hud.gd / events.gd / forest_maidens.gd / monster.gd
(имя файла, имя функции или ключевое слово), файл добавляется в бандл,
а в stdout печатается предупреждение AUTO-ADD — чтобы extraHigh никогда
не просил «пришли ещё 3 файла».

Только stdlib. Выход: out/NEON_SHOT.txt + сводка в stdout.
"""

import argparse
import re
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
OUT = ROOT / "out" / "NEON_SHOT.txt"

BUDGET_BYTES = 100 * 1024  # 102400 — жёсткий лимит пользователя (RULES.md)
SMALL_FILE_LINES = 400    # файлы до этого размера — целиком
CONTEXT_LINES = 12        # окно вокруг якорной строки вне функции

PROTOCOL = """### ПРИКАЗ ONE-SHOT — читать первым, выполнять буквально ###
ЭТОТ ФАЙЛ — ЕДИНСТВЕННЫЙ ВХОД: прикрепи его в AI Studio и нажми Run. Других файлов не нужно, не проси их.
РЕЖИМ ONE-SHOT: не трать ход на уточнения по дизайну — выбери лучший вариант для Android RPG, запиши выбор в ASSUMED и сразу выдай полный патч. Спрашивай только если физически не хватает файла для точного OLD-блока.
ЗАПРЕЩЕНО: выдумывать содержимое файлов, которых нет в этом бандле; сокращать код многоточием «...»; задавать вопросы по дизайну.
Формат ответа: строго один Python-скрипт между маркерами ### PATCH_START ### и ### PATCH_END ### (TARGET_COMMIT, OPS_COUNT, точные OLD→NEW замены с табами \\t для GDScript, новые файлы целиком без ... + код новой Godot-пробы) и 3 строки для обновления ROADMAP.md.
Формат скрипта патча (обязательно, иначе run_gate его не примет):
  TARGET_COMMIT = "<короткий HEAD из шапки этого бандла>"
  OPS_COUNT = <число операций, равно len(OPS)>
  OPS = [(отн_путь_файла, OLD_текст, NEW_текст), ...]  # OLD обязан встречаться в файле РОВНО 1 раз; новый файл: OLD == "" и файла ещё нет
  Скрипт НЕ должен ничего менять сам при запуске: только объявлять TARGET_COMMIT / OPS_COUNT / OPS. Применение — дело run_gate.py.
В NEW запрещены заглушки "..." и любые сокращения кода. Табы, не пробелы. Один OLD-блок — одна замена.
В конце ответа: ASSUMED — что предположил сверх паспорта, и версия BRIEF, с которой работал.
### КОНЕЦ ПРИКАЗА ###
"""

# Ключевые слова задачи -> файлы, которые надо дотянуть автоматически.
# Ключ — слово из текста задачи (строчными), значение — файл.
AUTO_DEPS = {
    "main": "scripts/main.gd",
    "player": "scripts/player.gd",
    "игрок": "scripts/player.gd",
    "герой": "scripts/player.gd",
    "hud": "scripts/hud.gd",
    "events": "scripts/events.gd",
    "шина": "scripts/events.gd",
    "сигнал": "scripts/events.gd",
    "maiden": "scripts/forest_maidens.gd",
    "дева": "scripts/forest_maidens.gd",
    "monster": "scripts/monster.gd",
    "монстр": "scripts/monster.gd",
}

# Файлы, в которых ищем определения функций для авто-дотягивания по имени
# функции, упомянутой в задаче (main.gd — гигант, парсим только заголовки).
FUNC_INDEX_FILES = [
    "scripts/main.gd",
    "scripts/player.gd",
    "scripts/hud.gd",
    "scripts/events.gd",
    "scripts/forest_maidens.gd",
    "scripts/monster.gd",
]

FUNC_RE = re.compile(r"^(?:static\s+)?func\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(")
SIGNAL_RE = re.compile(r"^signal\s+([A-Za-z_][A-Za-z0-9_]*)")
# Любая строка верхнего уровня, завершающая тело функции.
TOP_LEVEL_RE = re.compile(
    r"^(?:static\s+)?func\s|^(?:signal|class|const|enum|var|@export|@onready|@tool)\b"
)
IDENT_RE = re.compile(r"[A-Za-z_][A-Za-z0-9_]{2,}")


def git(*args):
    try:
        r = subprocess.run(["git", *args], cwd=ROOT, capture_output=True,
                           text=True, timeout=30)
        return r.stdout.strip() if r.returncode == 0 else ""
    except Exception:
        return ""


def numbered(lines, start=1):
    """Строки с номерами: '  123| code'."""
    width = len(str(start + len(lines) - 1))
    return "\n".join("%*d| %s" % (width, start + i, ln.rstrip("\n"))
                     for i, ln in enumerate(lines))


def parse_funcs(lines):
    """Список (имя, номер_строки_1based) всех func верхнего уровня."""
    out = []
    for i, ln in enumerate(lines):
        m = FUNC_RE.match(ln)
        if m:
            out.append((m.group(1), i + 1))
    return out


def func_span(lines, start_idx):
    """Индексы [start, end) тела функции, начиная с 0-based start_idx."""
    end = len(lines)
    for j in range(start_idx + 1, len(lines)):
        if TOP_LEVEL_RE.match(lines[j]):
            end = j
            break
    return start_idx, end


def main():
    ap = argparse.ArgumentParser(description="ONE-SHOT бандл для Neon")
    ap.add_argument("--task", required=True, help="текст задачи")
    ap.add_argument("--world", action="store_true",
                    help="включить ПОЛНЫЙ BRIEF.md (ломает лимит 100 КБ — с явным предупреждением)")
    ap.add_argument("files", nargs="+", help="файлы кода для вырезки")
    args = ap.parse_args()

    task = args.task
    task_low = task.lower()

    # --- 1. Проверка файлов -------------------------------------------
    wanted = []
    missing = []
    for f in args.files:
        p = (ROOT / f) if not Path(f).is_absolute() else Path(f)
        if not p.is_file():
            missing.append(f)
        else:
            wanted.append(str(p.relative_to(ROOT)))
    if missing:
        print("ОШИБКА: файлы не найдены:", ", ".join(missing), file=sys.stderr)
        return 2

    # --- 2. Авто-дотягивание зависимостей ------------------------------
    auto_added = []
    have = set(wanted)
    idents = set(IDENT_RE.findall(task))
    # 2а. по ключевым словам
    for kw, path in AUTO_DEPS.items():
        if kw in task_low and path not in have and (ROOT / path).is_file():
            wanted.append(path)
            have.add(path)
            auto_added.append("%s (ключевое слово '%s')" % (path, kw))
    # 2б. по имени функции из задачи: ищем, в каком core-файле она определена
    func_index = {}
    for path in FUNC_INDEX_FILES:
        p = ROOT / path
        if not p.is_file():
            continue
        for name, _ln in parse_funcs(p.read_text(encoding="utf-8").splitlines()):
            func_index.setdefault(name, path)
    for name in sorted(idents):
        if name in func_index and func_index[name] not in have:
            wanted.append(func_index[name])
            have.add(func_index[name])
            auto_added.append("%s (функция %s)" % (func_index[name], name))

    # --- 3. Шапка: протокол + git + ROADMAP + CONTRACTS ----------------
    head = git("rev-parse", "--short", "HEAD") or "?"
    log3 = git("log", "--oneline", "-3") or "(нет коммитов)"
    brief_ver = ""
    core_path = ROOT / "BRIEF_CORE.md"
    if core_path.is_file():
        brief_ver = core_path.read_text(encoding="utf-8").splitlines()[0].strip()
    roadmap = (ROOT / "ROADMAP.md").read_text(encoding="utf-8") \
        if (ROOT / "ROADMAP.md").is_file() else "(ROADMAP.md отсутствует)"
    checked_line = next((ln for ln in roadmap.splitlines()
                         if ln.startswith("Проверено:")), "")
    contracts = (ROOT / "CONTRACTS.md").read_text(encoding="utf-8") \
        if (ROOT / "CONTRACTS.md").is_file() else "(CONTRACTS.md отсутствует)"

    review = ROOT / "out" / "review_diff.txt"
    if review.is_file():
        tail = "\n".join(review.read_text(encoding="utf-8",
                                          errors="replace").splitlines()[-15:])
        probe_status = "Последний прогон run_gate (out/review_diff.txt, хвост):\n" + tail
    else:
        probe_status = ("Свежего out/review_diff.txt нет. Последний известный статус — "
                        + (checked_line or "см. ROADMAP.md") + ".")

    header = (
        PROTOCOL
        + "\nBRIEF: %s — BRIEF_CORE.md ниже включён ЦЕЛИКОМ; полный BRIEF.md "
          "лежит в репозитории.\n" % brief_ver
        + "TARGET HEAD (git rev-parse --short HEAD): %s\n" % head
        + "Последние 3 коммита:\n%s\n" % log3
        + "Статус автопроб:\n%s\n" % probe_status
        + "\n=== ROADMAP.md ===\n" + roadmap
        + "\n=== CONTRACTS.md ===\n" + contracts
    )
    if args.world:
        brief = (ROOT / "BRIEF.md").read_text(encoding="utf-8") \
            if (ROOT / "BRIEF.md").is_file() else ""
        header += "\n=== BRIEF.md (ПОЛНЫЙ, флаг --world) ===\n" + brief

    # --- 4. BRIEF_CORE.md — ВСЕГДА ЦЕЛИКОМ (RULES.md) ------------------
    core_included = []
    core_whole = ""
    if core_path.is_file():
        core_whole = ("\n=== BRIEF_CORE.md (ЦЕЛИКОМ) ===\n"
                      + core_path.read_text(encoding="utf-8"))
        core_included.append("BRIEF_CORE.md целиком")

    # --- 5. Вырезка кода ------------------------------------------------
    code_parts = []   # (rel, text)
    code_report = []
    for rel in wanted:
        lines = (ROOT / rel).read_text(encoding="utf-8").splitlines()
        n = len(lines)
        anchors = set()
        for name in idents:
            if any(fn == name for fn, _ in parse_funcs(lines)):
                anchors.add(name)
            if any(SIGNAL_RE.match(ln) and SIGNAL_RE.match(ln).group(1) == name
                   for ln in lines):
                anchors.add(name)
        if n <= SMALL_FILE_LINES:
            body = numbered(lines)
            code_parts.append((rel, "=== FILE: %s (lines: %d, целиком) ===\n%s"
                               % (rel, n, body)))
            code_report.append("%s: %d строк целиком" % (rel, n))
            continue
        # Гигант: TOC + полные якорные функции + окна вокруг якорных строк.
        funcs = parse_funcs(lines)
        toc = "\n".join("  %5d  func %s" % (ln, name) for name, ln in funcs)
        chunks = ["=== FILE: %s (lines: %d, ТОЧЕЧНАЯ ВЫРЕЗКА) ===" % (rel, n),
                  "--- TOC: все func ---", toc]
        used = set()
        for name, ln in funcs:
            if name in anchors:
                s, e = func_span(lines, ln - 1)
                chunks.append("--- func %s (lines %d-%d, ПОЛНОСТЬЮ) ---"
                              % (name, ln, e))
                chunks.append(numbered(lines[s:e], start=ln))
                used.add(name)
                for j in range(s, e):
                    used.add(j + 1)
        # Сигналы-якоря и прочие упоминания вне функций: окно +-CONTEXT_LINES.
        for i, ln in enumerate(lines):
            if (i + 1) in used:
                continue
            if any(name in ln for name in anchors):
                s = max(0, i - CONTEXT_LINES)
                e = min(n, i + CONTEXT_LINES + 1)
                chunks.append("--- контекст вокруг строки %d ---" % (i + 1))
                chunks.append(numbered(lines[s:e], start=s + 1))
                for j in range(s, e):
                    used.add(j + 1)
        if not anchors:
            chunks.append("--- ВНИМАНИЕ: в задаче нет имён функций/сигналов "
                          "этого файла — включён только TOC. ---")
        code_parts.append((rel, "\n".join(chunks)))
        code_report.append("%s: %d строк, TOC %d func + якоря целиком: %s; "
                           "сигналы/контекст: %s"
                           % (rel, n, len(funcs),
                              ", ".join(sorted(a for a in anchors
                                              if any(fn == a for fn, _ in funcs)))
                              or "нет",
                              ", ".join(sorted(a for a in anchors
                                              if not any(fn == a for fn, _ in funcs)))
                              or "нет"))

    task_block = "\n=== ЗАДАЧА ===\n" + task + "\n"

    # --- 6. Сборка с соблюдением бюджета 100 КБ ------------------------
    def size_b(s):
        return len(s.encode("utf-8"))

    core_text = core_whole
    body = header + core_text + task_block + "\n".join(t for _, t in code_parts)

    # Урезание кода при переборе: сначала окна контекста, потом TOC.
    # (Якорные функции не трогаем — без них OLD-блоки не собрать.)
    if size_b(body) > BUDGET_BYTES and not args.world:
        trimmed = []
        for rel, text in code_parts:
            t = text
            # выкидываем блоки контекста
            t = re.sub(r"(?m)^--- контекст вокруг строки \d+ ---\n(?:.*\n)*?"
                       r"(?=^--- |\Z)", "", t)
            trimmed.append((rel, t))
        if size_b(header + core_text + task_block
                  + "\n".join(t for _, t in trimmed)) <= BUDGET_BYTES:
            code_parts = trimmed
            body = header + core_text + task_block + "\n".join(
                t for _, t in code_parts)
            code_report.append("УРЕЗАНО: блоки контекста удалены по лимиту")
        else:
            # крайняя мера: убираем TOC гигантов
            trimmed2 = []
            for rel, text in code_parts:
                t = re.sub(r"(?m)^--- TOC: все func ---\n(?:.*\n)*?"
                           r"(?=^--- )", "--- TOC: удалён по лимиту ---\n", t)
                trimmed2.append((rel, t))
            if size_b(header + core_text + task_block
                      + "\n".join(t for _, t in trimmed2)) <= BUDGET_BYTES:
                code_parts = trimmed2
                body = header + core_text + task_block + "\n".join(
                    t for _, t in code_parts)
                code_report.append("УРЕЗАНО: TOC гигантов удалён по лимиту")
    over = size_b(body) - BUDGET_BYTES
    if over > 0:
        if args.world:
            print("ПРЕДУПРЕЖДЕНИЕ: --world ломает лимит: бандл %d Б "
                  "(лимит %d Б, перебор %d Б). Записан по явному флагу."
                  % (size_b(body), BUDGET_BYTES, over))
        else:
            print("ОШИБКА: бандл не влезает в лимит 100 КБ даже после урезания "
                  "кода (перебор %d Б). Документы не трогал. Разбей задачу "
                  "на меньшие куски." % over, file=sys.stderr)
            return 3

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(body, encoding="utf-8")
    print("OK: %s" % OUT)
    print("Размер: %d Б / %d строк (лимит %d Б)"
          % (size_b(body), body.count("\n") + 1, BUDGET_BYTES))
    print("HEAD: %s" % head)
    for a in auto_added:
        print("AUTO-ADD: %s" % a)
    for r in code_report:
        print("  " + r)
    print("BRIEF_CORE: %s"
          % (core_included[0] if core_included else "ОТСУТСТВУЕТ"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
