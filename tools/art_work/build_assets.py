#!/usr/bin/env python3
"""Сборка финальных PNG в assets/sprites_new/ из извлечённых частей и кадров.

Статика ставится «холстовым» методом: размер файла и bbox контента старой
текстуры сохраняются, новый арт вписывается в старый bbox контента —
мировые размеры, масштабы, подписи и коллизии в игре не меняются.
"""
import json
import os

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.expanduser("~/workspace/guild-rpg")
PARTS = os.path.join(ROOT, "tools/art_work/parts")
CELLS = os.path.join(ROOT, "tools/art_work/cells")
OUT = os.path.join(ROOT, "assets/sprites_new")
for d in ["buildings", "chars", "monsters", "objects", "tiles", "icons", "portraits"]:
    os.makedirs(os.path.join(OUT, d), exist_ok=True)

LANCZOS = Image.LANCZOS


def part(sheet, idx):
    return Image.open(os.path.join(PARTS, f"{sheet}_{idx:02d}.png")).convert("RGBA")


def content_bbox(img):
    a = np.asarray(img)[:, :, 3]
    ys, xs = np.where(a > 8)
    if len(xs) == 0:
        return (0, 0, img.width, img.height)
    return (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)


def crop_content(img):
    b = content_bbox(img)
    return img.crop(b), b


def fit_into(old_path, new_img, out_path):
    """Вписать new_img (контент) в холст/ббокс старой текстуры old_path."""
    old = Image.open(old_path).convert("RGBA")
    ob = content_bbox(old)
    src, _ = crop_content(new_img)
    tw, th = ob[2] - ob[0], ob[3] - ob[1]
    s = min(tw / src.width, th / src.height)
    nw, nh = max(1, round(src.width * s)), max(1, round(src.height * s))
    src = src.resize((nw, nh), LANCZOS)
    canvas = Image.new("RGBA", old.size, (0, 0, 0, 0))
    canvas.paste(src, (ob[0] + (tw - nw) // 2, ob[3] - nh), src)
    canvas.save(out_path)
    return canvas


def save_resized(img, size, out_path):
    src, _ = crop_content(img)
    src.resize(size, LANCZOS).save(out_path)


OLD = {
    "guild": "assets/objects/guild.png",
    "house": "assets/objects/house.png",
    "house_2": "assets/objects/house_red_roof.png",
    "house_3": "assets/objects/house_timber.png",
    "house_4": "assets/objects/house_log.png",
    "house_5": "assets/objects/house_cabin.png",
}


def oldp(rel):
    return os.path.join(ROOT, rel)


# ---------------------------------------------------------------- здания
def door_frac(new_img, old_rel):
    """Доля x двери в итоговом холсте: дверь ищем в новой картинке, затем
    пересчитываем через трансформацию fit_into."""
    old = Image.open(oldp(old_rel)).convert("RGBA")
    ob = content_bbox(old)
    src, sb = crop_content(new_img)
    arr = np.asarray(src).astype(int)
    h = arr.shape[0]
    bot = arr[int(h * 0.62):, :, :]
    r, g, b = bot[:, :, 0], bot[:, :, 1], bot[:, :, 2]
    door = (r >= 45) & (r <= 140) & (g >= 22) & (g <= 90) & (b <= 65) & (r > b + 18) \
        & (bot[:, :, 3] > 100)
    colsum = door.sum(axis=0)
    if colsum.max() < 8:
        return None
    xs = np.where(colsum >= colsum.max() * 0.55)[0]
    cx = (xs.min() + xs.max() + 1) / 2.0
    tw, th = ob[2] - ob[0], ob[3] - ob[1]
    s = min(tw / src.width, th / src.height)
    nw = src.width * s
    off = ob[0] + (tw - nw) / 2.0
    return round(float((off + cx * s) / old.width), 3)


buildings = [
    ("guild", 0, OLD["guild"], "guild.png"),
    ("house", 2, OLD["house"], "house.png"),
    ("house_hero", 1, OLD["house"], "house_hero.png"),
    ("house_2", 3, OLD["house_2"], "house_2.png"),
    ("house_3", 4, OLD["house_3"], "house_3.png"),
    ("house_4", 5, OLD["house_4"], "house_4.png"),
    ("house_5", 6, OLD["house_5"], "house_5.png"),
]
fracs = {}
for name, idx, old_rel, out_name in buildings:
    img = part("sheet1", idx)
    fit_into(oldp(old_rel), img, os.path.join(OUT, "buildings", out_name))
    if name.startswith("house_"):
        f = door_frac(img, old_rel)
        if f:
            fracs[name] = f
print("door fracs:", fracs)
json.dump(fracs, open(os.path.join(OUT, "buildings", "door_fracs.json"), "w"))

# ---------------------------------------------------------------- объекты
OBJ_OLD = "assets/objects/%s"


def obj_fit(old_name, img, out_name):
    fit_into(oldp(OBJ_OLD % old_name), img, os.path.join(OUT, "objects", out_name))


# прилавок: зашить «карман» клетки тёмным деревом
stall = part("sheet5", 0)
arr = np.asarray(stall).copy()
rgb = arr[:, :, :3].astype(int)
mx, mn = rgb.max(axis=2), rgb.min(axis=2)
cand = (mx - mn <= 18) & (mn >= 160) & (arr[:, :, 3] > 100)
lab, n = ndimage.label(cand)
filled = 0
for i in range(1, n + 1):
    ys, xs = np.where(lab == i)
    if len(xs) < 300:
        continue
    if xs.min() <= 1 or ys.min() <= 1 or xs.max() >= stall.width - 2 or ys.max() >= stall.height - 2:
        continue
    vals = rgb[lab == i]
    if (np.abs(vals[:, 0] - 199) < 25).mean() > 0.25 and (vals[:, 0] > 240).mean() > 0.25:
        arr[lab == i, :3] = (56, 38, 24)
        filled += 1
print("stall pockets filled:", filled)
stall = Image.fromarray(arr, "RGBA")
obj_fit("stall.png", stall, "stall.png")

# фонарь и знак — одна компонента листа 5 (idx 1): режем по провалу колонок
lamp_sign = part("sheet5", 1)
a = np.asarray(lamp_sign)[:, :, 3]
colsum = (a > 8).sum(axis=0)
mid = slice(lamp_sign.width // 3, 2 * lamp_sign.width // 3)
cut = int(np.argmin(colsum[mid])) + lamp_sign.width // 3
lamp_img = lamp_sign.crop((0, 0, cut, lamp_sign.height))
sign_img = lamp_sign.crop((cut, 0, lamp_sign.width, lamp_sign.height))
# у фонаря убрать белый ореол свечения
la = np.asarray(lamp_img).copy()
lrgb = la[:, :, :3].astype(int)
glow = (lrgb.min(axis=2) >= 222) & ((lrgb[:, :, 0] - lrgb[:, :, 2]) <= 48) & (la[:, :, 3] > 0)
la[glow, 3] = 0
lamp_img = Image.fromarray(la, "RGBA")
obj_fit("lantern.png", lamp_img, "lantern.png")
# знак: старый холст 24x24 слишком мал для столба — свой холст 32x64
save_resized(sign_img, (30, 62), os.path.join(OUT, "objects", "sign.png"))
sign_canvas = Image.new("RGBA", (32, 64), (0, 0, 0, 0))
s2, _ = crop_content(sign_img)
s2 = s2.resize((30, 62), LANCZOS)
sign_canvas.paste(s2, (1, 2), s2)
sign_canvas.save(os.path.join(OUT, "objects", "sign.png"))

obj_fit("well.png", part("sheet5", 4), "well.png")
# фонтан — свой холст 64x64 (в игре масштаб 1.5)
fc = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
fsrc, _ = crop_content(part("sheet5", 3))
fsrc = fsrc.resize((62, 62), LANCZOS)
fc.paste(fsrc, (1, 2), fsrc)
fc.save(os.path.join(OUT, "objects", "fountain.png"))
obj_fit("barrel.png", part("sheet5", 5), "barrel.png")
obj_fit("crate.png", part("sheet5", 6), "crate.png")
obj_fit("forge.png", part("sheet5", 2), "forge.png")
obj_fit("anvil.png", part("sheet5", 7), "anvil.png")
fit_into(oldp("assets/interior/board.png"), part("sheet5", 8), os.path.join(OUT, "objects", "board.png"))
obj_fit("armor_shelf.png", part("sheet5", 9), "armor_shelf.png")
obj_fit("workbench.png", part("sheet5", 10), "workbench.png")
# алхимический стол и подставка книги — свои холсты под масштаб 1.0 станций
for part_idx, out_name, size in [(11, "alchemy_table.png", (104, 92)), (12, "spellbook_stand.png", (64, 96))]:
    c = Image.new("RGBA", size, (0, 0, 0, 0))
    src, _ = crop_content(part("sheet5", part_idx))
    s = min((size[0] - 2) / src.width, (size[1] - 2) / src.height)
    src = src.resize((round(src.width * s), round(src.height * s)), LANCZOS)
    c.paste(src, ((size[0] - src.width) // 2, size[1] - src.height), src)
    c.save(os.path.join(OUT, "objects", out_name))
obj_fit("cauldron.png", part("sheet5", 13), "cauldron.png")
obj_fit("counter.png", part("sheet5", 14), "counter.png")
fit_into(oldp("assets/interior/bed.png"), part("sheet5", 15), os.path.join(OUT, "objects", "bed.png"))
fit_into(oldp("assets/interior/chair.png"), part("sheet5", 16), os.path.join(OUT, "objects", "chair.png"))
obj_fit("bookshelf.png", part("sheet5", 17), "bookshelf.png")
fit_into(oldp("assets/interior/shelf.png"), part("sheet5", 18), os.path.join(OUT, "objects", "shelf.png"))
fit_into(oldp("assets/interior/table.png"), part("sheet5", 19), os.path.join(OUT, "objects", "table.png"))
obj_fit("wall_swords.png", part("sheet5", 20), "wall_swords.png")
# настольная лампа: убрать ореол
lamp2 = part("sheet5", 21)
la = np.asarray(lamp2).copy()
lrgb = la[:, :, :3].astype(int)
glow = (lrgb.min(axis=2) >= 222) & ((lrgb[:, :, 0] - lrgb[:, :, 2]) <= 48) & (la[:, :, 3] > 0)
la[glow, 3] = 0
obj_fit("lamp.png", Image.fromarray(la, "RGBA"), "lamp.png")
obj_fit("potted_plant.png", part("sheet5", 22), "potted_plant.png")

# деревья, камни, узлы (лист 4)
obj_fit("tree_leafy.png", part("sheet4", 0), "tree_leafy.png")
obj_fit("tree_pine.png", part("sheet4", 1), "tree_pine.png")
obj_fit("tree_dead.png", part("sheet4", 2), "tree_dead.png")
obj_fit("tree_dead.png", part("sheet4", 2), "tree_dead.png")
obj_fit("tree_dead.png", part("sheet4", 3), "tree_gloam.png")
# столб и обелиск — высокие, свои холсты
for idx, out_name, size in [(4, "ruin_pillar.png", (48, 112)), (5, "abyss_obelisk.png", (56, 124))]:
    c = Image.new("RGBA", size, (0, 0, 0, 0))
    src, _ = crop_content(part("sheet4", idx))
    s = min((size[0] - 2) / src.width, (size[1] - 2) / src.height)
    src = src.resize((round(src.width * s), round(src.height * s)), LANCZOS)
    c.paste(src, ((size[0] - src.width) // 2, size[1] - src.height), src)
    c.save(os.path.join(OUT, "objects", out_name))
obj_fit("rock.png", part("sheet4", 6), "rock.png")
obj_fit("rock_tan.png", part("sheet4", 16), "rock_tan.png")
obj_fit("rock_tan.png", part("sheet4", 17), "gold_rock.png")
obj_fit("crystal.png", part("sheet4", 11), "crystal.png")
obj_fit("rock.png", part("sheet4", 15), "stone_pile.png")
obj_fit("plant.png", part("sheet4", 13), "plant.png")
obj_fit("plant.png", part("sheet4", 14), "berry_bush.png")
# пень с бревном — узел дерева: холст сосны без масштаба веток не подходит,
# берём холст 96x80 (в коде wood_node получит отдельную константу)
wc = Image.new("RGBA", (96, 80), (0, 0, 0, 0))
wsrc, _ = crop_content(part("sheet4", 12))
wsrc = wsrc.resize((94, 66), LANCZOS)
wc.paste(wsrc, (1, 13), wsrc)
wc.save(os.path.join(OUT, "objects", "wood_stump.png"))
# слои dig_stone
for i, idx in enumerate([7, 8, 9], start=1):
    c = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    src, _ = crop_content(part("sheet4", idx))
    src = src.resize((58, 58), LANCZOS)
    c.paste(src, (3, 4), src)
    c.save(os.path.join(OUT, "objects", f"dig_stone_{i}.png"))
# частокол: полоса 96x32 из листа 4
fence = part("sheet4", 10)
fsrc, _ = crop_content(fence)
fsrc = fsrc.resize((round(fsrc.width * 32 / fsrc.height), 32), LANCZOS)
fc2 = Image.new("RGBA", (96, 32), (0, 0, 0, 0))
fc2.paste(fsrc, ((96 - fsrc.width) // 2, 0), fsrc)
fc2.save(os.path.join(OUT, "objects", "fence.png"))
# туши для освежевания (лист 3)
for idx, name in [(6, "carcass_shadow_hound"), (7, "carcass_ash_crawler"), (8, "carcass_gloam_stalker")]:
    src, _ = crop_content(part("sheet3", idx))
    h = round(src.height * 100 / src.width)
    src.resize((100, h), LANCZOS).save(os.path.join(OUT, "objects", f"{name}.png"))

# ---------------------------------------------------------------- тайлы
TILE_MAP = [
    ("grass.png", 0, None), ("grass_b.png", 0, (14, 14)), ("grass_flower.png", 0, (6, 6)),
    ("dirt.png", 2, None), ("stone_floor.png", 10, None), ("cobble.png", 4, None),
    ("wood_floor.png", 15, None), ("path_c.png", 5, None),
]
for out_name, idx, off in TILE_MAP:
    t = part("sheet6", idx)
    src, _ = crop_content(t)
    if off:
        src = src.crop((off[0], off[1], src.width, src.height))
    # центральный кроп: у тайлов листа по краям запечена тёмная рамка сетки
    w, h = src.width, src.height
    src = src.crop((int(w * 0.07), int(h * 0.07), int(w * 0.93), int(h * 0.93)))
    src.resize((32, 32), LANCZOS).save(os.path.join(OUT, "tiles", out_name))
_wall_old = Image.open(oldp("assets/interior/wall.png")).convert("RGBA")
save_resized(part("sheet6", 17), _wall_old.size, os.path.join(OUT, "tiles", "wall.png"))
# плиточный пол интерьера (guild stone floor) — не подключён к старой системе,
# пропускаем: в игре интерьерный пол = wood_floor.

# ---------------------------------------------------------------- иконки
def icon(img, out_name, full=False):
    c = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    src, _ = crop_content(img)
    if full:
        src = src.resize((48, 48), LANCZOS)
        c.paste(src, (0, 0), src)
    else:
        s = min(44 / src.width, 44 / src.height)
        src = src.resize((max(1, round(src.width * s)), max(1, round(src.height * s))), LANCZOS)
        c.paste(src, ((48 - src.width) // 2, (48 - src.height) // 2), src)
    c.save(os.path.join(OUT, "icons", out_name))


for idx, name in [(0, "spell_spark_bolt"), (1, "spell_seal_light"), (2, "spell_stone_ward"),
                  (3, "spell_hunter_pulse"), (4, "spell_flame_arc"), (5, "spell_aegis_of_seal")]:
    icon(part("sheet7", idx), f"{name}.png", full=True)
# кристалл и золото — одна компонента (24): режем по провалу колонок
cg = part("sheet7", 24)
ca = np.asarray(cg)[:, :, 3]
cs = (ca > 8).sum(axis=0)
lo, hi = cg.width // 3, 2 * cg.width // 3
cut = int(np.argmin(cs[lo:hi])) + lo
icon(cg.crop((0, 0, cut, cg.height)), "crystal.png")
icon(cg.crop((cut, 0, cg.width, cg.height)), "gold_ore.png")
# фонарь шахтёра: центральная часть компоненты (по бокам белые блики)
lm = part("sheet7", 12)
lb = content_bbox(lm)
lw = lb[2] - lb[0]
lm = lm.crop((lb[0] + int(lw * 0.22), lb[1], lb[0] + int(lw * 0.78), lb[3]))
icon(lm, "lantern_miner.png")
ICON_MAP = [(6, "skinning_knife"), (7, "tool_axe"), (8, "pickaxe_wood"), (9, "pickaxe_iron"),
            (10, "sickle"), (11, "torch_resin"), (13, "iron_sword"), (14, "obsidian_blade"),
            (18, "elixir_abyss"), (19, "health_potion"), (20, "stew_hunter"), (21, "wood"),
            (22, "stone"), (23, "ore"), (25, "leather"), (26, "reaper_essence")]
for idx, name in ICON_MAP:
    icon(part("sheet7", idx), f"{name}.png")
icon(part("sheet7", 9), "pickaxe_steel.png")
# броня и щит из общей иконки 15
armor = part("sheet7", 15)
ab = content_bbox(armor)
aw, ah = ab[2] - ab[0], ab[3] - ab[1]
icon(armor.crop((ab[0], ab[1], ab[0] + int(aw * 0.62), ab[1] + int(ah * 0.78))), "steel_plate.png")
icon(armor.crop((ab[0] + int(aw * 0.42), ab[1] + int(ah * 0.32), ab[2], ab[3])), "iron_shield.png")

# ---------------------------------------------------------------- портреты
PORTRAIT_MAP = [(0, "hero"), (1, "edward"), (2, "marta"), (3, "tom"),
                (4, "anna"), (5, "oleg"), (6, "boris"), (7, "elder")]
for idx, name in PORTRAIT_MAP:
    src, b = crop_content(part("sheet2", idx))
    bust = src.crop((0, 0, src.width, int(src.height * 0.52)))
    bust = bust.resize((round(bust.width * 110 / bust.height), 110), LANCZOS)
    bust.save(os.path.join(OUT, "portraits", f"{name}.png"))

print("statics done")

# ------------------------------------------------------- персонажи (64x64)
cells_meta = json.load(open(os.path.join(CELLS, "cells.json")))

FACING = {  # куда смотрит профильный ряд на исходных листах
    "boris": "L", "elder": "R", "anna": "R", "oleg": "R", "marta": "R",
    "tom": "R", "antonio": "L", "edward": "L",
    "dread_miner": "L", "abyss_reaver": "L", "gloam_stalker": "L",
    "crystal_golem": "L", "shadow_hound": "L", "ash_crawler": "L",
}


def cell_img(char, r, c):
    p = os.path.join(CELLS, f"{char}_{r}_{c}.png")
    if not os.path.exists(p):
        return None
    return Image.open(p).convert("RGBA")


def pick_side_row(char):
    """Выбрать чистый профильный ряд из рядов 2/3: штраф за «битые» кадры
    (ширина почти во всю ячейку = остаток фона) и за выбросы ширины."""
    best = None
    for r in (2, 3):
        ws = []
        for c in range(4):
            m = cells_meta[char].get(f"{r}_{c}")
            ws.append(m[0] if m else 999)
        med = sorted(ws)[1]
        bad = sum(1 for w in ws if w >= 118)
        out = sum(1 for w in ws if abs(w - med) > 0.35 * med)
        score = (bad, out)
        if best is None or score < best[0]:
            best = (score, r, ws, med)
    _, r, ws, med = best
    frames = []
    prev = None
    for c in range(4):
        im = cell_img(char, r, c)
        w = ws[c]
        if im is None or w >= 118 or abs(w - med) > 0.35 * med:
            im = prev  # битый кадр заменяем предыдущим
        if im is None:
            im = cell_img(char, r, (c + 1) % 4)
        frames.append(im)
        if im is not None:
            prev = im
    return frames


def rows_for(char):
    down = [cell_img(char, 0, c) for c in range(4)]
    up = [cell_img(char, 1, c) for c in range(4)]
    if char == "crystal_golem":
        up = down  # у голема ряд «со спины» на листе на деле фронтальный
    side = pick_side_row(char)
    if FACING[char] == "L":
        left = side
        right = [im.transpose(Image.FLIP_LEFT_RIGHT) if im else None for im in side]
    else:
        right = side
        left = [im.transpose(Image.FLIP_LEFT_RIGHT) if im else None for im in side]
    return [down, up, left, right]


def compose_grid(char, cell, target_h, out_path):
    rows = rows_for(char)
    hs = [im.height for im in rows[0] if im]
    med_h = sorted(hs)[len(hs) // 2]
    s = target_h / med_h
    maxw = max(im.width * s for row in rows for im in row if im)
    maxh = max(im.height * s for row in rows for im in row if im)
    cw = max(cell, int(np.ceil(maxw)) + 2)
    ch = max(cell, int(np.ceil(maxh)) + 2)
    sheet = Image.new("RGBA", (cw * 4, ch * 4), (0, 0, 0, 0))
    for r, row in enumerate(rows):
        for c, im in enumerate(row):
            if im is None:
                continue
            nw, nh = max(1, round(im.width * s)), max(1, round(im.height * s))
            fr = im.resize((nw, nh), LANCZOS)
            sheet.paste(fr, (c * cw + (cw - nw) // 2, (r + 1) * ch - 2 - nh), fr)
    sheet.save(out_path)
    return cw, ch


CHAR_NAMES = ["antonio", "edward", "marta", "tom", "anna", "oleg", "boris", "elder"]
for name in CHAR_NAMES:
    cw, ch = compose_grid(name, 64, 56, os.path.join(OUT, "chars", f"{name}.png"))
    print("char", name, cw, ch)

MON_TARGETS = {"shadow_hound": 56, "ash_crawler": 34, "gloam_stalker": 78,
               "crystal_golem": 84, "dread_miner": 62, "abyss_reaver": 88}
mon_info = {}
for name, th in MON_TARGETS.items():
    cw, ch = compose_grid(name, 8, th, os.path.join(OUT, "monsters", f"{name}.png"))
    mon_info[name] = {"fw": cw, "fh": ch}
    print("monster", name, cw, ch)
json.dump(mon_info, open(os.path.join(OUT, "monsters", "monsters.json"), "w"))
print("grids done")

