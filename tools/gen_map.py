#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Аннотированная схема мира из настоящих данных MapLayout/PORTAL_LINKS/DEPOSITS.

Запуск (из любого каталога):  python3 tools/gen_map.py
Пишет screenshots/world_map_legend.png. Все цвета — в ОДНОЙ таблице COLORS
ниже: и точки на карте, и легенда в правом нижнем углу красятся из неё,
поэтому легенда не может разойтись с картой. Схема для задач по карте,
не игровой ассет.
"""
import math
import re
import sys
from collections import defaultdict
from datetime import date
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gen_brief as g
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "screenshots/world_map_legend.png"

# ------------------------------------------------------------------ ЦВЕТА
# Единственная таблица цветов: рисование и легенда берут значения только отсюда.
COLORS = {
    "bg": "#f4f1e8",          # фон листа и обводка подписей
    "paper": "#ffffff",       # фон блоков и обводки точек
    "ink": "#4a4238",         # рамки зон, стрелки графа
    "text": "#22201c",        # основной текст
    "muted": "#55504a",       # второстепенный текст
    "portal": "#1565c0",      # точка портала
    "portal_text": "#0d47a1",  # подпись портала
    "door": "#6a1b9a",        # квадрат двери дома/гильдии
    "door_text": "#4a148c",   # подписи дверей
    "star": "#d9a400",        # звезда спавна героя / точки гильдии
    "star_outline": "#7a5b00",
    "arena": "#c0392b",       # рамка арены босса
    "npc": "#37474f",         # маркер поста NPC
    "npc_text": "#263238",    # подпись NPC
    "unknown": "#333333",     # узел без цвета в таблице
    "zones": {
        "village": "#f7e6bd", "forest": "#dff0d2", "forest_2": "#d2ecc4",
        "forest_3": "#c6e3b8", "hound_forest": "#eef0c8",
        "ash_wastes": "#f3d9c8", "ash_approach": "#eeddc9",
        "gloam_grove": "#ddd6f3", "gloam_approach": "#e2dbf5",
        "abyss_rift": "#f6cdd2", "abyss_approach": "#f2ccd6", "mine": "#e9dfca",
        "mine_depths": "#d9d2c2", "north_forest_1": "#e4f1dc",
        "north_forest_2": "#daeed6", "mine_depth_3": "#cfc8b8",
        "mine_depth_4": "#c4bda9", "mine_depth_5": "#b7b09a",
    },
    "monsters": {
        "shadow_hound": "#8e44ad", "ash_crawler": "#e67e22",
        "gloam_stalker": "#0f8a70", "crystal_golem": "#2471a3",
        "dread_miner": "#935116", "abyss_reaver": "#c0392b",
    },
    "nodes": {
        "wood_node": "#2e7d32", "herb_node": "#66a03c",
        "berry_node": "#ad1457", "stone_node": "#616161",
        "ore_rock": "#ef7d00", "crystal_node": "#0097a7",
        "gold_ore_node": "#b8860b",
    },
}

F = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
FB = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def font(sz, bold=False):
    return ImageFont.truetype(FB if bold else F, sz)


texts = {rel: g.read(rel) for rel in g.SOURCES}
main_src = texts[g.F_MAIN]
layout_src = texts[g.F_LAYOUT]
sizes = g.parse_zone_sizes(main_src)
layout_keys = g.parse_str_dict(main_src, "LAYOUT_KEYS")
titles = g.parse_str_dict(main_src, "ZONE_TITLES")
objects = g.parse_layout_objects(layout_src)
links = g.parse_portal_links(main_src)
deposits = g.parse_deposits(texts[g.F_DATA])

# версия и дата — те же, что в шапке BRIEF.md (общий расчёт в gen_brief)
MAP_VERSION = g.compute_version(texts)
MAP_DATE = date.today().isoformat()

# уровни монстров из MonsterStats
MONSTER_LV = {m["id"]: m["level"]
              for m in g.parse_monsters(texts[g.F_MONSTERS])}

# узлы добычи: что даёт и чем добывается — из GatheringRules (NODES/TOOLS)
GATHER_SRC = (ROOT / "claude/gathering_rules_claude.gd").read_text(encoding="utf-8")
GT_TOOLS = {tid: (ttype, int(tier)) for tid, ttype, tier in re.findall(
    r'"(\w+)": \{"type": "(\w+)", "tier": (\d+)', GATHER_SRC)}
NODE_RULES = {}
for nid, item, tool, tier, hand in re.findall(
        r'"(\w+)": \{"item": "(\w+)", "tool": "(\w+)", "tier": (\d+), '
        r'"hand": (true|false)', GATHER_SRC):
    cands = sorted((t, tid) for tid, (tt, t) in GT_TOOLS.items()
                   if tt == tool and t >= int(tier))
    best = cands[0][1] if cands else tool
    NODE_RULES[nid] = (item, "руки / " + best if hand == "true" else best)

# посты NPC из NPC_ROUTES карты: npc_id -> (ключ зоны в layout, x, y)
NPC_LABEL = {"marta": "Марта", "tom": "Том", "anna": "Анна",
             "oleg": "Олег", "boris": "Борис", "edward": "Эдвард",
             "elder": "Фёдор"}
NPC_LABEL_LEFT = {"tom"}  # подписи этих NPC — слева от точки (справа портал)
routes_block = g.const_block(layout_src, "NPC_ROUTES")
npc_posts = {}
for zm in re.finditer(r'"(\w+)": \{\s*\n(.*?)\n\t\},', routes_block, re.S):
    for nm2 in re.finditer(
            r'"(\w+)": \{\s*"post": Vector2i\((\d+), (\d+)\)', zm.group(2)):
        npc_posts[nm2.group(1)] = (zm.group(1), int(nm2.group(2)),
                                   int(nm2.group(3)))

W, H = 5650, 3340
img = Image.new("RGB", (W, H), COLORS["bg"])
d = ImageDraw.Draw(img, "RGBA")

# позиции прямоугольников по графу: северная ветка над деревней, восточная — строкой
RECTS = {
    "mine_depth_5": (40, 100, 470, 240),
    "mine_depth_4": (40, 375, 470, 240),
    "mine_depth_3": (40, 650, 470, 240),
    "mine_depths": (40, 925, 470, 240),
    "mine": (40, 1200, 470, 240),
    "north_forest_2": (40, 1475, 470, 240),
    "north_forest_1": (40, 1750, 470, 240),
    "village": (40, 2025, 470, 300),
    "forest": (550, 2025, 470, 300),
    "forest_2": (1060, 2025, 470, 300),
    "forest_3": (1570, 2025, 470, 300),
    "hound_forest": (2080, 2025, 470, 300),
    "ash_approach": (2590, 2025, 470, 300),
    "ash_wastes": (3100, 2025, 470, 300),
    "gloam_approach": (3610, 2025, 470, 300),
    "gloam_grove": (4120, 2025, 470, 300),
    "abyss_approach": (4630, 2025, 470, 300),
    "abyss_rift": (5140, 2025, 470, 300),
}


def xy(zone, cell):
    x, y, w, h = RECTS[zone]
    zw, zh = sizes[zone]
    px = x + 14 + (cell[0] + 0.5) / zw * (w - 28)
    py = y + 54 + (cell[1] + 0.5) / zh * (h - 68)
    return (px, py)


def text(pos, s, fnt, fill=None, anchor="la", stroke=0):
    d.text(pos, s, font=fnt, fill=fill or COLORS["text"], anchor=anchor,
           stroke_width=stroke, stroke_fill=COLORS["bg"])


def star(cx, cy, r, fill=None):
    fill = fill or COLORS["star"]
    pts = []
    for i in range(10):
        ang = -math.pi / 2 + i * math.pi / 5
        rr = r if i % 2 == 0 else r * 0.45
        pts.append((cx + rr * math.cos(ang), cy + rr * math.sin(ang)))
    d.polygon(pts, fill=fill, outline=COLORS["star_outline"])


def diamond(cx, cy, r, fill):
    d.polygon([(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)],
              fill=fill, outline=COLORS["paper"])


def arrow(p1, p2, label):
    d.line([p1, p2], fill=COLORS["ink"], width=5)
    ang = math.atan2(p2[1] - p1[1], p2[0] - p1[0])
    for da in (2.6, -2.6):
        d.line([p2, (p2[0] + 18 * math.cos(ang + da),
                     p2[1] + 18 * math.sin(ang + da))],
               fill=COLORS["ink"], width=5)
    text(((p1[0] + p2[0]) / 2, (p1[1] + p2[1]) / 2 - 12), label,
         font(20, True), anchor="ma")


# заголовок
text((40, 22), "СХЕМА МИРА — «Гильдия авантюристов»", font(46, True))
text((40, 74), "Данные: MapLayout + PORTAL_LINKS + GuildData.DEPOSITS. Координаты — тайлы; точки внутри зон стоят по настоящим клеткам, масштаб прямоугольников условный. BRIEF v%s · %s" % (MAP_VERSION, MAP_DATE), font(24))

# стрелки графа (под прямоугольниками)
for a, b in [("village", "forest"), ("forest", "forest_2"),
             ("forest_2", "forest_3"), ("forest_3", "hound_forest"),
             ("hound_forest", "ash_approach"), ("ash_approach", "ash_wastes"),
             ("ash_wastes", "gloam_approach"), ("gloam_approach", "gloam_grove"),
             ("gloam_grove", "abyss_approach"), ("abyss_approach", "abyss_rift")]:
    x1, y1, w1, h1 = RECTS[a]
    x2, y2, w2, h2 = RECTS[b]
    arrow((x1 + w1, y1 + h1 / 2), (x2, y2 + h2 / 2), "E")
for a, b in [("village", "north_forest_1"), ("north_forest_1", "north_forest_2"),
             ("north_forest_2", "mine"), ("mine", "mine_depths"),
             ("mine_depths", "mine_depth_3"), ("mine_depth_3", "mine_depth_4"),
             ("mine_depth_4", "mine_depth_5")]:
    x1, y1, w1, h1 = RECTS[a]
    x2, y2, w2, h2 = RECTS[b]
    arrow((x1 + w1 / 2, y1), (x2 + w2 / 2, y2 + h2), "N")

obj_map = {}
for lz, objs in objects.items():
    for t, x, y in objs:
        obj_map.setdefault((lz, t), []).append((x, y))

for zone, (x, y, w, h) in RECTS.items():
    d.rounded_rectangle([x, y, x + w, y + h], radius=14,
                        fill=COLORS["zones"][zone],
                        outline=COLORS["ink"], width=3)
    zw, zh = sizes[zone]
    text((x + 14, y + 8), zone, font(30, True))
    text((x + 14, y + 40), "%s • %d×%d тайлов" % (titles.get(zone, ""), zw, zh), font(21))
    lkey = layout_keys.get(zone, zone)
    objs = objects.get(lkey, [])
    # арена босса
    if zone == "abyss_rift":
        ax, ay = xy(zone, (56, 24))
        bx, by = xy(zone, (80, 48))
        seg = 14
        for sx in range(int(ax), int(bx), seg * 2):
            d.line([(sx, ay), (min(sx + seg, bx), ay)], fill=COLORS["arena"], width=3)
            d.line([(sx, by), (min(sx + seg, bx), by)], fill=COLORS["arena"], width=3)
        for sy in range(int(ay), int(by), seg * 2):
            d.line([(ax, sy), (ax, min(sy + seg, by))], fill=COLORS["arena"], width=3)
            d.line([(bx, sy), (bx, min(sy + seg, by))], fill=COLORS["arena"], width=3)
        text(((ax + bx) / 2, by + 4), "BOSS_ARENA (56,24) 25×25", font(17, True), COLORS["arena"], anchor="ma")
    # кластеры ресурсов
    dep_by = defaultdict(list)
    for t, cx, cy in deposits.get(zone, []):
        dep_by[t].append((cx, cy))
    for t, pts in dep_by.items():
        col = COLORS["nodes"].get(t, COLORS["unknown"])
        for p in pts:
            px, py = xy(zone, p)
            diamond(px, py, 7, col)
        cen = (sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts))
        ci = g.centroid(pts)
        px, py = xy(zone, cen)
        label = "%s ×%d at=%d,%d" % (t, len(pts), ci[0], ci[1])
        # верхние кластеры подписываем сверху (кроме центра карты, где подпись
        # уехала бы в подписи соседних кластеров), остальные — снизу
        if cen[1] <= 14 and not (35 <= cen[0] <= 60):
            text((px, py - 30), label, font(20, True), col, anchor="ma", stroke=2)
        else:
            text((px, py + 12), label, font(20, True), col, anchor="ma", stroke=2)
    # кластеры монстров
    mon_by = defaultdict(list)
    for t, cx, cy in objs:
        if t.startswith("spawn_") and t[6:] in COLORS["monsters"]:
            mon_by[t[6:]].append((cx, cy))
    for mid, pts in mon_by.items():
        col = COLORS["monsters"][mid]
        for p in pts:
            px, py = xy(zone, p)
            d.ellipse([px - 5, py - 5, px + 5, py + 5], fill=col, outline=COLORS["paper"], width=1)
        # подпись — у каждой стаи отдельно, не по общему центроиду вида;
        # размещение выбирается так, чтобы не ложиться на подписи порталов/узлов
        for pack in g.packs(pts):
            cen = (sum(p[0] for p in pack) / len(pack), sum(p[1] for p in pack) / len(pack))
            ci = g.centroid(pack)
            label = "%s ×%d at=%d,%d" % (
                mid, len(pack), ci[0], ci[1])
            px, py = xy(zone, cen)
            if cen[1] <= 14 and zone != "mine_depths":
                # верхняя стая: подпись снизу, сверху её давят подписи узлов
                text((px, py + 14), label, font(20, True), col, anchor="ma", stroke=2)
            elif 30 <= cen[1] <= 40 and 40 <= cen[0] <= 55:
                # стая на портальной строке в центре зоны — подпись вниз-вправо
                text((px + 20, py + 18), label, font(20, True), col, anchor="la", stroke=2)
            elif cen[1] <= 40 or cen[1] > 58:
                text((px, py - 28), label, font(20, True), col, anchor="ma", stroke=2)
            else:
                text((px, py + 14), label, font(20, True), col, anchor="ma", stroke=2)
    # порталы зоны
    for lk in links:
        if lk["from_zone"] != zone or not lk["obj"].startswith("portal_"):
            continue
        cell = obj_map.get((lkey, lk["obj"]), [(0, 0)])[0]
        px, py = xy(zone, cell)
        d.ellipse([px - 9, py - 9, px + 9, py + 9], fill=COLORS["portal"], outline=COLORS["paper"], width=2)
        label = "%s@%d,%d →\n%s@%d,%d" % (zone, cell[0], cell[1], lk["to_zone"], lk["spawn"][0], lk["spawn"][1])
        if cell[0] >= sizes[zone][0] - 2:
            text((px - 14, py - 20), label, font(17), COLORS["portal_text"], anchor="ra")
        elif cell[0] <= 1:
            text((px + 14, py - 20), label, font(17), COLORS["portal_text"], anchor="la")
        elif cell[1] <= 1:
            text((px, py + 14), label, font(17), COLORS["portal_text"], anchor="ma")
        elif cell[1] >= sizes[zone][1] - 2:
            text((px, py - 48), label, font(17), COLORS["portal_text"], anchor="ma")
        else:
            text((px, py - 42), label, font(17), COLORS["portal_text"], anchor="ma")
    # двери деревни — только квадраты (адреса вынесены в таблицу под картой:
    # внутри деревни подписи физически перекрываются)
    if zone == "village":
        for lk in links:
            if lk["from_zone"] != "village" or lk["obj"].startswith("portal_"):
                continue
            cell = obj_map.get((lkey, lk["obj"]), [(0, 0)])[0]
            px, py = xy(zone, cell)
            d.rectangle([px - 7, py - 7, px + 7, py + 7], fill=COLORS["door"], outline=COLORS["paper"], width=2)
        hero = obj_map.get((lkey, "spawn_hero"), [(18, 56)])[0]
        px, py = xy(zone, hero)
        star(px, py, 15)
        text((px + 18, py + 12), "spawn_hero@%d,%d" % hero, font(19, True), COLORS["star_outline"])
        gx, gy = xy(zone, (21, 21))
        star(gx + 12, gy + 10, 12)
        text((gx + 28, gy + 18), "у гильдии village@21,21", font(17, True), COLORS["star_outline"])
        # посты жителей — настоящие клетки из NPC_ROUTES (Эдвард стоит не
        # здесь, а в гильдии: его пост — в блоке guild_interior ниже)
        for nid, label in NPC_LABEL.items():
            post = npc_posts.get(nid)
            if not post or post[0] != layout_keys.get("village", "village"):
                continue
            px, py = xy(zone, (post[1], post[2]))
            d.ellipse([px - 8, py - 8, px + 8, py + 8], fill=COLORS["paper"],
                      outline=COLORS["npc"], width=3)
            d.ellipse([px - 3, py - 3, px + 3, py + 3], fill=COLORS["npc"])
            if nid in NPC_LABEL_LEFT:
                text((px - 14, py - 11), label, font(19, True),
                     COLORS["npc_text"], anchor="ra", stroke=2)
            else:
                text((px + 14, py - 11), label, font(19, True),
                     COLORS["npc_text"], stroke=2)

# адреса дверей деревни — таблицей под картой
text((40, 2400), "ДВЕРИ ДЕРЕВНИ (фиолетовые квадраты на карте):", font(25, True), COLORS["door_text"])
door_links = []
for lk in links:
    if lk["from_zone"] == "village" and not lk["obj"].startswith("portal_"):
        cell = obj_map.get((layout_keys.get("village", "village"), lk["obj"]), [(0, 0)])[0]
        door_links.append((lk, cell))
for i, (lk, cell) in enumerate(door_links):
    cx = 40 + (i // 4) * 720
    cy = 2440 + (i % 4) * 30
    d.rectangle([cx, cy + 4, cx + 14, cy + 18], fill=COLORS["door"], outline=COLORS["paper"], width=1)
    text((cx + 22, cy), "%s@%d,%d → %s@%d,%d" % (
        lk["obj"], cell[0], cell[1], lk["to_zone"], lk["spawn"][0], lk["spawn"][1]),
        font(20), COLORS["door_text"])

# таблица узлов добычи: что даёт и чем добывается (GatheringRules) —
# свободное место справа от таблицы дверей
text((2200, 2400), "УЗЛЫ ДОБЫЧИ: что даёт · чем добывать", font(25, True))
for i, nid in enumerate(COLORS["nodes"]):
    cx = 2200 + (i // 4) * 500
    cy = 2440 + (i % 4) * 30
    diamond(cx + 8, cy + 11, 8, COLORS["nodes"][nid])
    item, tool = NODE_RULES.get(nid, ("?", "?"))
    text((cx + 26, cy), "%s → %s · %s" % (nid, item, tool), font(20))

# интерьеры отдельным блоком
text((40, 2620), "ИНТЕРЬЕРЫ (двери — из деревни, см. фиолетовые квадраты)", font(30, True))
interiors = ["guild_interior", "house_interior", "marta_house", "tom_house",
             "anna_house", "oleg_house", "boris_house", "elder_house"]
bw, bh, gap, bx0, by0 = 252, 245, 14, 40, 2660
for i, zone in enumerate(interiors):
    x = bx0 + i * (bw + gap)
    d.rounded_rectangle([x, by0, x + bw, by0 + bh], radius=10, fill=COLORS["paper"],
                        outline=COLORS["ink"], width=2)
    zw, zh = sizes.get(zone, (0, 0))
    text((x + 10, by0 + 8), zone, font(23, True))
    text((x + 10, by0 + 40), titles.get(zone, ""), font(16))
    text((x + 10, by0 + 64), "размер: %d×%d тайлов" % (zw, zh), font(16), COLORS["muted"])
    inc = [lk for lk in links if lk["to_zone"] == zone and lk["from_zone"] == "village"]
    out = [lk for lk in links if lk["from_zone"] == zone]
    yy = by0 + 96
    if inc:
        lk = inc[0]
        cell = obj_map.get((layout_keys.get("village", "village"), lk["obj"]), [(0, 0)])[0]
        for s in ["вход: village@%d,%d" % cell, "спавн: %s@%d,%d" % (zone, lk["spawn"][0], lk["spawn"][1])]:
            text((x + 10, yy), s, font(17)); yy += 26
    if out:
        lk = out[0]
        text((x + 10, yy), "выход → village@%d,%d" % lk["spawn"], font(17)); yy += 26
    text((x + 10, yy), "дверь: %s" % (inc[0]["obj"] if inc else "?"), font(16), COLORS["door_text"])
    yy += 26
    for nid, post in npc_posts.items():
        if post[0] == layout_keys.get(zone, zone):
            text((x + 10, yy), "пост NPC: %s@%d,%d" % (nid, post[1], post[2]),
                 font(16), COLORS["npc_text"])
            yy += 24

# легенда — правый нижний угол; все образцы берутся из той же таблицы COLORS
lx, ly, lw, lh = 3380, 2620, 700, 665
d.rounded_rectangle([lx, ly, lx + lw, ly + lh], radius=12, fill=COLORS["paper"], outline=COLORS["ink"], width=3)
text((lx + 20, ly + 12), "ЛЕГЕНДА", font(32, True))
yy = ly + 64


def leg_circle(cx, cy, col):
    d.ellipse([cx - 9, cy - 9, cx + 9, cy + 9], fill=col, outline=COLORS["paper"], width=2)


leg_circle(lx + 30, yy + 12, COLORS["portal"])
text((lx + 52, yy), "портал: подпись откуда@x,y → куда@x,y", font(21)); yy += 36
d.rectangle([lx + 22, yy + 4, lx + 38, yy + 20], fill=COLORS["door"], outline=COLORS["paper"], width=1)
text((lx + 52, yy), "дверь дома / гильдии (точка в деревне)", font(21)); yy += 36
star(lx + 30, yy + 12, 13)
text((lx + 52, yy), "спавн героя и точка у гильдии", font(21)); yy += 36
d.ellipse([lx + 20, yy + 2, lx + 40, yy + 22], fill=COLORS["paper"], outline=COLORS["npc"], width=3)
d.ellipse([lx + 27, yy + 9, lx + 33, yy + 15], fill=COLORS["npc"])
text((lx + 52, yy), "NPC: пост жителя (Эдвард — в гильдии)", font(21)); yy += 36
d.rectangle([lx + 18, yy + 4, lx + 42, yy + 20], outline=COLORS["arena"], width=3)
text((lx + 52, yy), "арена босса в abyss_rift", font(21)); yy += 46
text((lx + 20, yy), "Монстры: цвет точки = вид", font(23, True)); yy += 34
mids = list(COLORS["monsters"].items())
for j in range(0, len(mids), 2):
    for k, (mid, col) in enumerate(mids[j:j + 2]):
        cx = lx + 30 + k * 330
        d.ellipse([cx - 8, yy + 4, cx + 8, yy + 20], fill=col, outline=COLORS["paper"], width=1)
        text((cx + 15, yy), mid, font(19))
    yy += 32
yy += 10
text((lx + 20, yy), "Узлы ресурсов: цвет ромба = тип узла", font(23, True)); yy += 34
nids = list(COLORS["nodes"].items())
for j in range(0, len(nids), 2):
    for k, (nid, col) in enumerate(nids[j:j + 2]):
        cx = lx + 30 + k * 330
        diamond(cx, yy + 12, 9, col)
        text((cx + 15, yy), nid, font(19))
    yy += 32
yy += 10
for s in ["Стрелки E/N между прямоугольниками — стороны", "выходов по PORTAL_LINKS. Стаи монстров и кластеры", "узлов подписаны id вида и типа у своих центроидов."]:
    text((lx + 20, yy), s, font(18), COLORS["muted"]); yy += 27

text((40, 3295), "Схема для задач по карте (не игровой ассет). Источники: gemini/map_layout_biomes_gemini.gd, scripts/main.gd (PORTAL_LINKS), scripts/data.gd (DEPOSITS).", font(20), COLORS["muted"])
img = img.resize((int(W * 1.6), int(H * 1.6)), Image.LANCZOS)
img.save(OUT)
print("saved", OUT, img.size)
