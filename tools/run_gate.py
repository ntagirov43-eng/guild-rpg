#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""run_gate.py — ворота для патчей Gemini 4 Neon (apply_patch.py-формат).

Запуск (из корня проекта):
  python3 tools/run_gate.py tools/last_patch.py [--dry-run]
  python3 tools/run_gate.py tools/last_patch.py --all  # + карантинные пробы (не блокируют)
  python3 tools/run_gate.py --check-baseline   # только baseline линтера

ПРАВИЛО ПОЛЬЗОВАТЕЛЯ (2026-12-09 17:29, п.3): патчи Неона руками НЕ
вклеивать — только запускать скрипт; при несовпадении блока НЕ додумывать,
сразу показать ошибку. Этот скрипт именно так и работает: он НЕ правит
код руками, а только проверяет и применяет объявленные в патче замены.

Формат патча (строгий; объявляется между маркерами, сырой ответ целиком
тоже принимается — код извлекается между маркерами):
  ### PATCH_START ###
  TARGET_COMMIT = "<короткий HEAD, см. шапку бандла>"
  OPS_COUNT = <число операций>
  OPS = [(отн_путь, OLD, NEW), ...]   # OLD — точный текст, РОВНО 1 раз
  ### PATCH_END ###
Скрипт патча при запуске НЕ должен ничего менять сам: только объявлять
TARGET_COMMIT / OPS_COUNT / OPS. OPS парсится через ast (без exec).
Новый файл: OLD == "" и файла ещё нет, NEW — полное содержимое.
В NEW запрещены заглушки "..." (строка, состоящая только из "...").

Порядок работы (полный режим):
  0. Извлечь код между маркерами, распарсить TARGET_COMMIT/OPS_COUNT/OPS.
  1. TARGET_COMMIT обязан совпадать с текущим HEAD — иначе стоп.
  2. OPS_COUNT обязан равняться len(OPS) — иначе стоп.
  3. Dry-run: каждый OLD — ровно 1 раз в файле; NEW без "...".
     При провале — НИЧЕГО не меняется: точная ошибка + 20 реальных строк
     вокруг проблемного места.
  4. Проверка чистоты дерева (незакоммиченные изменения — стоп, чтобы
     ничего не затереть). Если git нет — zip-бэкап вместо коммита.
  5. Чекпоинт-коммит: git commit --allow-empty -m "checkpoint: pre-patch-<ts>".
  6. Применение: .bak-бэкап каждого меняемого файла, замена OLD->NEW.
  7. Во всех изменённых .gd — нет смешанных табов/пробелов.
  8. Godot 4.7.2 headless: --import (0 SCRIPT ERROR, 0 Parse Error),
     run_tests (tests/test_scene.tscn) + все tests/*_probe.tscn,
     кроме карантина (QUARANTINE_PROBES — только с флагом --all,
     не блокируют патч; рендерные — только под xvfb-run).
  9. Всё зелёное: пересборка BRIEF.md + BRIEF_CORE.md (gen_brief.py)
     и CONTRACTS.md (gen_contracts.py); затем проверка baseline линтера
     (gen_contracts.py --check-baseline): хоть одно НОВОЕ предупреждение
     (конфликт слоёв, мёртвый сигнал, смешанные табы) — провал, как
     упавший тест. out/review_diff.txt (git diff + краткий итог проб).
 10. Зелёный гейт: автообновление ROADMAP.md (новые числа проб из прогона,
     версия BRIEF) → git commit патча → хэш коммита в ROADMAP.md →
     git commit ROADMAP.md. Пустой патч (OPS_COUNT=0) не коммитится.
 11. Тесты упали: НЕ править руками — лог + diff в out/fail_report.txt
     и предложение отката: git reset --hard <чекпоинт>.

Флаг --dry-run: только шаги 0–3, ничего не меняет в дереве
(без чекпоинт-коммита, без применения, без Godot). Код возврата 0 —
валидация прошла, иначе — номер ошибки.

Только stdlib.
"""

import argparse
import ast
import re
import shutil
import subprocess
import sys
from datetime import date, datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
GODOT = Path.home() / "workspace" / "tools" / "Godot_v4.7.2-stable_linux.x86_64"
OUT = ROOT / "out"

PATCH_START = "### PATCH_START ###"
PATCH_END = "### PATCH_END ###"
CONTEXT = 20  # строк вокруг проблемного места в сообщении об ошибке


def log(msg):
    print(msg, flush=True)


def fail(msg, code=1):
    print("ОШИБКА: " + msg, file=sys.stderr, flush=True)
    return code


def run(cmd, cwd=ROOT, timeout=600, env=None):
    return subprocess.run(cmd, cwd=cwd, capture_output=True, text=True,
                          timeout=timeout, env=env)


def git(*args, timeout=60):
    try:
        r = run(["git", *args], timeout=timeout)
        return r.stdout.strip() if r.returncode == 0 else ""
    except Exception:
        return ""


def git_ok():
    return shutil.which("git") is not None and (ROOT / ".git").exists()


# --- 0. Извлечение и парсинг патча --------------------------------------
def extract_patch(text, src_name):
    if PATCH_START not in text or PATCH_END not in text:
        raise ValueError(
            "в %s нет маркеров %s / %s — передайте файл с патчем "
            "или сырой ответ Неона целиком" % (src_name, PATCH_START, PATCH_END))
    body = text.split(PATCH_START, 1)[1].split(PATCH_END, 1)[0]
    return body.strip("\n")


def parse_patch(body):
    """TARGET_COMMIT / OPS_COUNT / OPS через ast, без exec."""
    try:
        tree = ast.parse(body)
    except SyntaxError as e:
        raise ValueError("патч — невалидный Python: %s (строка %s)"
                         % (e.msg, e.lineno))
    vals = {}
    for node in tree.body:
        if isinstance(node, ast.Assign) and len(node.targets) == 1 \
                and isinstance(node.targets[0], ast.Name):
            name = node.targets[0].id
            if name in ("TARGET_COMMIT", "OPS_COUNT", "OPS"):
                try:
                    vals[name] = ast.literal_eval(node.value)
                except Exception:
                    raise ValueError(
                        "%s должен быть литералом (строка / число / список "
                        "кортежей), а не вычисляемым выражением" % name)
    for k in ("TARGET_COMMIT", "OPS_COUNT", "OPS"):
        if k not in vals:
            raise ValueError("в патче нет %s — требуемый формат: "
                             "TARGET_COMMIT, OPS_COUNT, OPS = [(путь, OLD, NEW), ...]"
                             % k)
    if not isinstance(vals["TARGET_COMMIT"], str):
        raise ValueError("TARGET_COMMIT должен быть строкой")
    if not isinstance(vals["OPS_COUNT"], int):
        raise ValueError("OPS_COUNT должен быть целым числом")
    if not isinstance(vals["OPS"], list):
        raise ValueError("OPS должен быть списком кортежей (путь, OLD, NEW)")
    for i, op in enumerate(vals["OPS"]):
        if not (isinstance(op, (list, tuple)) and len(op) == 3
                and all(isinstance(x, str) for x in op)):
            raise ValueError("OPS[%d] — не кортеж (путь, OLD, NEW) из строк" % i)
    return vals["TARGET_COMMIT"], vals["OPS_COUNT"], \
        [(p, o, n) for p, o, n in vals["OPS"]]


# --- 3. Dry-run ----------------------------------------------------------
def context_lines(path, around_line, n=CONTEXT):
    """20 реальных строк файла вокруг номера строки (1-based)."""
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    if not lines:
        return "(файл пуст)"
    s = max(0, around_line - n // 2 - 1)
    e = min(len(lines), s + n)
    return "\n".join("%5d| %s" % (s + i + 1, ln) for i, ln in
                     enumerate(lines[s:e]))


def find_anchor_line(lines, old):
    """Номер строки (1-based) самой длинной непустой строки OLD,
    найденной в файле; 0 если ни одной строки нет."""
    best = (0, 0)
    for ln in old.splitlines():
        s = ln.strip()
        if len(s) < 3:
            continue
        for i, fl in enumerate(lines):
            if s in fl and len(s) > best[0]:
                best = (len(s), i + 1)
    return best[1]


def validate_ops(ops):
    """Dry-run всех операций. Возвращает (ok, changed_files)."""
    changed = []
    for idx, (rel, old, new) in enumerate(ops, 1):
        tag = "OPS[%d] %s" % (idx, rel)
        if rel.startswith("/") or ".." in Path(rel).parts:
            return False, "%s: путь вне репозитория" % tag
        path = ROOT / rel
        # Заглушки в NEW — запрещены всегда.
        for j, ln in enumerate(new.splitlines(), 1):
            if ln.strip() in ("...", "…"):
                return False, ("%s: в NEW запрещена заглушка '...' "
                               "(строка %d NEW-блока)" % (tag, j))
        if old == "":
            if path.exists():
                return False, ("%s: OLD пуст, а файл уже существует — "
                               "новый файл так не создать; укажите точный "
                               "OLD-блок" % tag)
            if not new.strip():
                return False, "%s: новый файл с пустым NEW" % tag
            changed.append(rel)
            continue
        if not path.is_file():
            return False, "%s: файла нет в репозитории" % tag
        text = path.read_text(encoding="utf-8")
        count = text.count(old)
        if count == 0:
            lines = text.splitlines()
            anchor = find_anchor_line(lines, old)
            ctx = context_lines(path, anchor if anchor else 1)
            return False, ("%s: OLD-блок НЕ НАЙДЕН в файле (0 совпадений). "
                           "Ближайшее место по самой длинной строке OLD "
                           "(строка %d):\n%s"
                           % (tag, anchor if anchor else 1, ctx))
        if count > 1:
            first = text.find(old)
            ln_no = text[:first].count("\n") + 1
            return False, ("%s: OLD-блок встречается %d раз (первый — "
                           "строка %d). Требуется РОВНО 1 раз — уточните "
                           "OLD, добавив соседние строки." % (tag, count, ln_no))
        changed.append(rel)
    return True, changed


# --- 7. Табы/пробелы ------------------------------------------------------
def check_indents(files):
    problems = []
    for rel in files:
        if not rel.endswith(".gd"):
            continue
        lines = (ROOT / rel).read_text(encoding="utf-8").splitlines()
        tabs = sum(1 for ln in lines if ln.startswith("\t"))
        spaces = sum(1 for ln in lines
                     if re.match(r"^ +[^ \t]", ln))
        if tabs and spaces:
            problems.append("%s: смешанные отступы — строк с табом %d, "
                            "с пробелами %d" % (rel, tabs, spaces))
    return problems


# --- Карантин проб -------------------------------------------------------
# REQUIRED_PROBES — стандартный зелёный набор: блокирует патч.
# Любая проба, которой нет в QUARANTINE_PROBES (включая все будущие
# новые пробы), тоже обязательна. QUARANTINE_PROBES — ровно 5 старых
# красных проб: НЕ чинить, НЕ блокируют патч, гоняются только с флагом
# --all (отдельный выстрел позже, см. ROADMAP.md).
REQUIRED_PROBES = frozenset({
    "validate_data", "run_tests",
    "catalog_probe", "social_probe", "combat_probe", "prop_probe",
    "gates_probe", "glossy_probe", "maidens_probe", "monster_probe",
    "llm_settings_probe", "maidens_chat_probe", "maidens_homes_hit_probe",
    "maidens_llm_race_probe", "achievements_new_game_probe",
})
QUARANTINE_PROBES = frozenset({
    "gui_probe", "jelly_probe", "village_probe",
    "scenario_social_probe", "levitation_probe",
})


def is_quarantine(stem):
    """True, если проба в карантине (по имени сцены без .tscn)."""
    return stem in QUARANTINE_PROBES


# --- 8. Godot ------------------------------------------------------------
def godot_check(include_quarantine=False):
    """--import + run_tests + все обязательные пробы. Возвращает
    (ok, summary_lines, results, quarantine_results), где results —
    {имя_сцены: (passed, failed, script_errors)} для ROADMAP (только
    обязательные пробы), а quarantine_results — то же для карантина
    (пусто без --all; карантин никогда не влияет на ok)."""
    summary = []
    results = {}
    if not GODOT.is_file():
        return False, ["бинарь Godot не найден: %s" % GODOT], results, {}
    godot = str(GODOT)

    # (а) Синтаксис всего проекта: --import ловит Parse Error / SCRIPT ERROR.
    log("Godot: --headless --import (синтаксис всех .gd)...")
    try:
        r = run([godot, "--headless", "--path", ".", "--import"],
                timeout=900)
        out = r.stdout + r.stderr
    except subprocess.TimeoutExpired:
        return False, ["--import: таймаут 900 с"], results, {}
    errs = [ln for ln in out.splitlines()
            if "SCRIPT ERROR" in ln or "Parse Error" in ln]
    summary.append("--import: SCRIPT ERROR %d, Parse Error %d"
                   % (sum("SCRIPT ERROR" in ln for ln in errs),
                      sum("Parse Error" in ln for ln in errs)))
    if errs:
        summary += errs[:20]
        return False, summary, results, {}
    log("Godot --import: чисто.")

    # (б) Валидатор + автотесты + пробы (сцены). Рендерные — под xvfb-run.
    # Карантинные пробы без --all не гоняются вообще (не чинить, не блокировать).
    scenes = [("run_tests", "res://tests/test_scene.tscn", False)]
    val = ROOT / "tests" / "validate_data.tscn"
    if val.is_file():
        scenes.append(("validate_data", "res://tests/validate_data.tscn", False))
    skipped_quarantine = []
    for tscn in sorted((ROOT / "tests").glob("*_probe.tscn")):
        if is_quarantine(tscn.stem):
            if include_quarantine:
                scenes.append((tscn.stem, "res://tests/" + tscn.name, True))
            else:
                skipped_quarantine.append(tscn.stem)
        else:
            scenes.append((tscn.stem, "res://tests/" + tscn.name, False))
    soak = ROOT / "tests" / "main_soak.tscn"
    if soak.is_file():
        scenes.append(("main_soak", "res://tests/main_soak.tscn", False))
    if skipped_quarantine:
        summary.append("Карантин пропущен (только --all, не блокирует): "
                       + ", ".join(skipped_quarantine))
    xvfb = shutil.which("xvfb-run")
    all_ok = True
    quarantine_results = {}
    for name, scene, is_q in scenes:
        cmd = (["xvfb-run", "-a"] if xvfb else []) + \
              [godot, "--headless", "--path", ".", scene]
        log("Проба %s%s ..." % (name, " [КАРАНТИН]" if is_q else ""))
        try:
            r = run(cmd, timeout=300)
        except subprocess.TimeoutExpired:
            summary.append("%s%s: ТАЙМАУТ 300 с"
                           % (name, " [КАРАНТИН]" if is_q else ""))
            if not is_q:
                all_ok = False
            continue
        out = r.stdout + r.stderr
        m = re.search(r"RESULT: (\d+) passed, (\d+) failed", out)
        serr = sum(1 for ln in out.splitlines() if "SCRIPT ERROR" in ln)
        tag = " [КАРАНТИН]" if is_q else ""
        dest = quarantine_results if is_q else results
        if m:
            p, f = int(m.group(1)), int(m.group(2))
            dest[name] = (p, f, serr)
            summary.append("%s%s: %s passed, %s failed, SCRIPT ERROR %d"
                           % (name, tag, m.group(1), m.group(2), serr))
            if (m.group(2) != "0" or serr) and not is_q:
                all_ok = False
        elif "ALL TESTS PASSED" in out:
            dest[name] = (-1, 0, serr)
            summary.append("%s%s: ALL TESTS PASSED, SCRIPT ERROR %d"
                           % (name, tag, serr))
            if serr and not is_q:
                all_ok = False
        else:
            summary.append("%s%s: нет строки RESULT (rc=%d, SCRIPT ERROR %d) — "
                           "см. лог" % (name, tag, r.returncode, serr))
            if not is_q:
                all_ok = False
        if r.returncode not in (0,):
            # Пробы завершаются quit(0) при успехе; ненулевой код — провал.
            if m and m.group(2) == "0" and serr == 0:
                pass
            elif not is_q:
                all_ok = False
    return all_ok, summary, results, quarantine_results


# --- 4-5. Чекпоинт / бэкап -------------------------------------------------
def make_checkpoint():
    """Коммит-чекпоинт (или zip-бэкап без git). Возвращает (kind, id)."""
    ts = datetime.now().strftime("%Y%m%d-%H%M%S")
    if git_ok():
        r = run(["git", "commit", "--allow-empty", "-m",
                 "checkpoint: pre-patch-" + ts])
        if r.returncode != 0:
            raise RuntimeError("чекпоинт-коммит не удался: " + r.stderr.strip())
        return "git", git("rev-parse", "--short", "HEAD")
    OUT.mkdir(parents=True, exist_ok=True)
    z = OUT / ("backup-pre-patch-" + ts)
    shutil.make_archive(str(z), "zip", ROOT,
                        ignore=shutil.ignore_patterns(".git", "out", "build"))
    return "zip", str(z) + ".zip"


def rollback_hint(kind, cid):
    if kind == "git":
        return "git reset --hard %s  # откат к чекпоинту" % cid
    return "распаковать %s поверх дерева (zip-бэкап)" % cid


# --- ROADMAP ---------------------------------------------------------------
def parse_brief_version():
    try:
        first = (ROOT / "BRIEF.md").read_text(encoding="utf-8").splitlines()[0]
        m = re.search(r"BRIEF\s+(v[0-9a-f]+)", first)
        return m.group(1) if m else "?"
    except Exception:
        return "?"


def update_roadmap(results, brief_version):
    """Обновить ROADMAP.md: версия BRIEF + числа проб из прогона гейта.
    results: {имя_сцены: (passed, failed, script_errors)} из godot_check.
    Возвращает список изменённых строк."""
    path = ROOT / "ROADMAP.md"
    if not path.is_file():
        return []
    today = date.today().isoformat()
    lines = path.read_text(encoding="utf-8").splitlines()
    changed = []

    def compose_checked():
        parts = []
        val = results.get("validate_data")
        if val and val[0] >= 0:
            parts.append("валидатор %d/%d" % (val[0], val[1]))
        tst = results.get("run_tests")
        if tst and tst[0] >= 0:
            parts.append("автотесты %d/%d" % (tst[0], tst[1]))
        probes = {k: v for k, v in results.items() if k.endswith("_probe")}
        if probes:
            all0 = all(v[1] == 0 for v in probes.values())
            inner = ", ".join("%s %d/%d" % (k, v[0], v[1])
                              for k, v in sorted(probes.items()))
            parts.append("все пробы %s (%s)" % ("0" if all0 else "НЕ 0", inner))
        soak = results.get("main_soak")
        if soak and soak[0] >= 0:
            parts.append("main_soak %d/%d" % (soak[0], soak[1]))
        return ("Проверено: " + ", ".join(parts) + ".") if parts else ""

    for i, ln in enumerate(lines):
        if ln.startswith("Версия: BRIEF "):
            new = re.sub(r"^Версия: BRIEF v[0-9a-f]+ \(\d{4}-\d{2}-\d{2}\)",
                         "Версия: BRIEF %s (%s)" % (brief_version, today), ln)
            if new != ln:
                lines[i] = new
                changed.append(new)
        elif ln.startswith("Проверено: "):
            new = compose_checked()
            if new and new != ln:
                lines[i] = new
                changed.append(new)
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")
    return changed


def update_roadmap_checkpoint(commit_hash):
    """Вписать хэш коммита патча в строку Git-чекпоинт ROADMAP.md."""
    path = ROOT / "ROADMAP.md"
    if not path.is_file():
        return ""
    today = date.today().isoformat()
    new_line = ("Git-чекпоинт: %s «patch: gate green» (%s)."
                % (commit_hash, today))
    lines = path.read_text(encoding="utf-8").splitlines()
    for i, ln in enumerate(lines):
        if ln.startswith("Git-чекпоинт:"):
            lines[i] = new_line
            break
    else:
        lines.append(new_line)
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")
    return new_line


# --- main -----------------------------------------------------------------
def main():
    ap = argparse.ArgumentParser(description="Ворота для патчей Neon")
    ap.add_argument("patch", nargs="?",
                    help="файл с патчем или сырым ответом Неона")
    ap.add_argument("--dry-run", action="store_true",
                    help="только проверка (шаги 0–3), ничего не менять")
    ap.add_argument("--check-baseline", action="store_true",
                    help="только проверка baseline линтера на текущем дереве")
    ap.add_argument("--all", action="store_true",
                    help="гонять и карантинные пробы (QUARANTINE_PROBES); "
                    "они НЕ блокируют патч, только отчитываются")
    args = ap.parse_args()

    if args.check_baseline:
        rb = run([sys.executable, "tools/gen_contracts.py",
                  "--check-baseline"], timeout=300)
        print(rb.stdout, end="")
        print(rb.stderr, end="", file=sys.stderr)
        return rb.returncode

    if not args.patch:
        return fail("нужен файл с патчем (или --check-baseline)")

    src = Path(args.patch)
    if not src.is_file():
        return fail("файл не найден: %s" % src)
    try:
        body = extract_patch(src.read_text(encoding="utf-8"), str(src))
        target, ops_count, ops = parse_patch(body)
    except ValueError as e:
        return fail(str(e))

    head = git("rev-parse", "--short", "HEAD") if git_ok() else ""
    if git_ok() and target != head:
        return fail("TARGET_COMMIT %s != текущий HEAD %s. Патч собран "
                    "для другого коммита — пересоберите бандл "
                    "(python3 tools/pack_shot.py ...) и попросите Неона "
                    "патч заново." % (target, head))
    if ops_count != len(ops):
        return fail("OPS_COUNT=%d, а операций в OPS — %d. Несовпадение — "
                    "патч не применять." % (ops_count, len(ops)))

    ok, changed_or_err = validate_ops(ops)
    if not ok:
        return fail("dry-run провален:\n" + changed_or_err)
    changed = changed_or_err
    log("DRY-RUN OK: %d операций, каждый OLD — ровно 1 раз, "
        "заглушек '...' нет." % len(ops))
    if args.dry_run:
        log("Файлов к изменению: %s" % (", ".join(changed) or "нет (пустой патч)"))
        log("Дерево не тронуто (--dry-run).")
        return 0

    # --- полный режим ---
    status = git("status", "--porcelain") if git_ok() else ""
    if status:
        return fail("дерево НЕ чистое — есть незакоммиченные изменения:\n"
                    "%s\nСначала закоммитьте/откатите их, иначе чекпоинт "
                    "их не защитит." % status)
    try:
        kind, cid = make_checkpoint()
    except RuntimeError as e:
        return fail(str(e))
    log("Чекпоинт: %s %s" % (kind, cid))

    # Применение.
    applied = []
    try:
        for rel, old, new in ops:
            path = ROOT / rel
            if old == "":
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(new, encoding="utf-8")
            else:
                bak = path.with_suffix(path.suffix + ".bak")
                shutil.copy2(path, bak)
                text = path.read_text(encoding="utf-8")
                path.write_text(text.replace(old, new, 1), encoding="utf-8")
            applied.append(rel)
    except Exception as e:
        return fail("применение прервано на %s: %s\nОткат: %s"
                    % (applied, e, rollback_hint(kind, cid)))
    log("Применено операций: %d" % len(applied))

    problems = check_indents(applied)
    godot_ok, summary, results = (True, ["Godot-проверки пропущены: пустой патч"], {})
    if applied:
        if problems:
            godot_ok, summary = False, problems
        else:
            godot_ok, summary, results, _qres = godot_check(args.all)

    OUT.mkdir(parents=True, exist_ok=True)
    diff = git("diff") if git_ok() else ""
    if godot_ok:
        try:
            r = run([sys.executable, "tools/gen_brief.py"], timeout=300)
            log("gen_brief.py: rc=%d" % r.returncode)
            r2 = run([sys.executable, "tools/gen_contracts.py"], timeout=300)
            log("gen_contracts.py: rc=%d" % r2.returncode)
            if r.returncode != 0 or r2.returncode != 0:
                godot_ok = False
                summary.append("пересборка BRIEF/CONTRACTS упала")
        except Exception as e:
            godot_ok = False
            summary.append("пересборка BRIEF/CONTRACTS: %s" % e)
    if godot_ok:
        # Baseline линтера (RULES.md): новые предупреждения — провал,
        # тем же механизмом, что упавшие тесты (тот же fail_report).
        rb = run([sys.executable, "tools/gen_contracts.py",
                  "--check-baseline"], timeout=300)
        log("gen_contracts.py --check-baseline: rc=%d" % rb.returncode)
        if rb.returncode != 0:
            godot_ok = False
            summary.append("ЛИНТ: новые предупреждения против baseline:")
            out_lines = [ln for ln in (rb.stdout + rb.stderr).splitlines()
                         if ln.strip()]
            # Точная ошибка — в первую очередь: счётчик и сами новые
            # предупреждения, а не шапка перегенерации CONTRACTS.md.
            key = [ln for ln in out_lines
                   if "НОВЫХ" in ln or ln.startswith("  + ")
                   or ln.startswith("Линт: предупреждений")
                   or ln.startswith("ОШИБКА")]
            summary += (key or out_lines)[:20]
    if godot_ok:
        diff = git("diff") if git_ok() else ""
        review_path = OUT / "review_diff.txt"
        review_path.write_text(
            "Чекпоинт: %s %s\nHEAD: %s\n\n=== ИТОГ ПРОБ ===\n%s\n\n"
            "=== GIT DIFF ===\n%s"
            % (kind, cid, head, "\n".join(summary), diff),
            encoding="utf-8")
        log("ЗЕЛЁНО. out/review_diff.txt сохранён. BRIEF/CONTRACTS пересобраны.")
        if applied:
            # Автообновление ROADMAP + коммиты (RULES.md). Пустой патч
            # не коммитится — применять было нечего.
            try:
                brief_ver = parse_brief_version()
                upd = update_roadmap(results, brief_ver)
                for ln in upd:
                    log("ROADMAP: " + ln)
                rc = run(["git", "add", "-A"])
                rc = run(["git", "commit", "-m",
                          "patch: %s applied, gate green" % head])
                if rc.returncode != 0:
                    raise RuntimeError("commit патча не удался: "
                                       + rc.stderr.strip())
                patch_hash = git("rev-parse", "--short", "HEAD")
                update_roadmap_checkpoint(patch_hash)
                run(["git", "add", "ROADMAP.md"])
                rc = run(["git", "commit", "-m",
                          "docs: ROADMAP — gate green, HEAD %s" % patch_hash])
                if rc.returncode != 0:
                    raise RuntimeError("commit ROADMAP не удался: "
                                       + rc.stderr.strip())
                docs_hash = git("rev-parse", "--short", "HEAD")
                log("Коммиты: патч %s, ROADMAP %s" % (patch_hash, docs_hash))
                with review_path.open("a", encoding="utf-8") as fh:
                    fh.write("\nКоммиты: патч %s, ROADMAP %s\n"
                             % (patch_hash, docs_hash))
            except Exception as e:
                log("ПРЕДУПРЕЖДЕНИЕ: автообновление ROADMAP/коммит не удалось: "
                    "%s. Патч применён и зелёный, но НЕ закоммичен — "
                    "закоммитьте вручную." % e)
        return 0

    (OUT / "fail_report.txt").write_text(
        "Чекпоинт: %s %s\nHEAD: %s\n\n=== ПРОВАЛ ===\n%s\n\n"
        "=== GIT DIFF (что успел применить патч) ===\n%s\n\n"
        "Откат (без ручных правок):\n%s\n"
        % (kind, cid, head, "\n".join(summary), diff, rollback_hint(kind, cid)),
        encoding="utf-8")
    log("КРАСНО. Ничего руками не правим. Лог + diff: out/fail_report.txt")
    log("Откат: " + rollback_hint(kind, cid))
    return 4


if __name__ == "__main__":
    sys.exit(main())
