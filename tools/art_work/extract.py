#!/usr/bin/env python3
"""Снятие шахматного фона с листов Gemini и извлечение фигур.

Фон: два нейтральных серых тона (клетка). Метод:
 1) кандидат фона: нейтральный цвет (max-min <= 16) и яркость >= 160;
 2) заливка от краёв через кандидатов (фигуры закрыты тёмной обводкой);
 3) паттерн-проход: оценка периода клетки и чётности — пиксели, совпадающие
    с ожидаемым тоном клетки, тоже фон (карманы внутри фигур);
 4) очистка: удаление мелких островков, закрытие мелких дырок.
Результат: parts/<sheet>_<idx>.png + manifest.json + монтажные листы.
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

SRC = os.path.expanduser("~/workspace/guild-rpg/assets/incoming")
OUT = os.path.expanduser("~/workspace/guild-rpg/tools/art_work/parts")
os.makedirs(OUT, exist_ok=True)

SHEETS = {
    "sheet1": "sheet1_buildings_user.jpg",
    "sheet2": "sheet2_characters_user.jpg",
    "sheet3": "1796574921619_11_notn.jpg",   # монстры + туши
    "sheet4": "1796574919389_12_g25f.jpg",   # деревья/декор/узлы/dig/fence
    "sheet5": "1796574905418_8_on85.jpg",    # объекты/станции/мебель
    "sheet6": "1796574902289_9_kpks.jpg",    # тайлы
    "sheet7": "1796574899189_10_d79s.jpg",   # иконки
    "walk_a": "sheet8_walk_a.jpg",           # Борис + Фёдор
    "walk_b": "sheet8_walk_b.jpg",           # Анна + Олег
    "walk_c": "sheet8_walk_c.jpg",           # Марта + Том
    "walk_d": "sheet8_walk_d.jpg",           # Антонио + Эдвард
    "mon_a": "sheet9_walk_monsters_a.jpg",   # dread_miner + abyss_reaver
    "mon_b": "sheet9_walk_monsters_b.jpg",   # gloam_stalker + crystal_golem
    "mon_c": "sheet9_walk_monsters_c.jpg",   # shadow_hound + ash_crawler
}


def bg_mask(img: np.ndarray) -> np.ndarray:
    """True = фон."""
    r, g, b = img[:, :, 0], img[:, :, 1], img[:, :, 2]
    mx = img.max(axis=2)
    mn = img.min(axis=2)
    cand = (mx - mn <= 16) & (mx >= 160)
    # заливка от краёв через кандидатов
    lab, n = ndimage.label(cand)
    border = set(np.unique(np.concatenate([
        lab[0, :], lab[-1, :], lab[:, 0], lab[:, -1]]))) - {0}
    flood = np.isin(lab, list(border))
    # паттерн клетки: период по верхней полосе
    strip = cand[:60, :]
    colsum = strip.sum(axis=0)
    # ищем период автокорреляцией бинарной строки серых/белых
    row = img[8, :, 0].astype(float)
    row = (row > 225).astype(float)
    row = row - row.mean()
    ac = np.correlate(row, row, "full")[len(row) - 1:]
    period = 0
    for p in range(8, 60):
        if ac[p] > 0.55 * ac[0]:
            period = p
            break
    pat = np.zeros_like(flood)
    if period:
        yy, xx = np.mgrid[0:img.shape[0], 0:img.shape[1]]
        parity = ((xx // period) + (yy // period)) % 2
        grey_c = np.array([199.0, 199.0, 199.0])
        white_c = np.array([253.0, 253.0, 253.0])
        dist_grey = np.abs(img - grey_c).max(axis=2)
        dist_white = np.abs(img - white_c).max(axis=2)
        pat = ((parity == 0) & (dist_white <= 20)) | ((parity == 1) & (dist_grey <= 20))
        # фаза могла быть обратной — проверим обе, берём ту, что лучше совпала с flood
        pat2 = ((parity == 1) & (dist_white <= 20)) | ((parity == 0) & (dist_grey <= 20))
        if (pat2 & flood).sum() > (pat & flood).sum():
            pat = pat2
    bg = flood | (pat & cand)
    # мелкие opaque-островки в фон — шум
    alpha = ~bg
    lab, n = ndimage.label(alpha)
    if n:
        sizes = ndimage.sum(alpha, lab, range(1, n + 1))
        small = [i + 1 for i, s in enumerate(sizes) if s < 24]
        if small:
            alpha[np.isin(lab, small)] = False
    # мелкие дырки внутри фигур закрыть
    holes = ndimage.binary_fill_holes(alpha) & ~alpha
    lab, n = ndimage.label(holes)
    if n:
        sizes = ndimage.sum(holes, lab, range(1, n + 1))
        fill = [i + 1 for i, s in enumerate(sizes) if s < 60]
        if fill:
            alpha[np.isin(lab, fill)] = True
    return ~alpha


def components(alpha: np.ndarray):
    lab, n = ndimage.label(alpha)
    out = []
    for i in range(1, n + 1):
        ys, xs = np.where(lab == i)
        if len(xs) < 60:
            continue
        out.append((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1, lab == i))
    out.sort(key=lambda b: (b[1] // 40, b[0]))
    return out


def main():
    manifest = {}
    for name, fname in SHEETS.items():
        img = np.asarray(Image.open(os.path.join(SRC, fname)).convert("RGB")).astype(float)
        bg = bg_mask(img)
        alpha = ~bg
        rgba = np.dstack([img, np.where(alpha, 255, 0)]).astype(np.uint8)
        Image.fromarray(rgba, "RGBA").save(os.path.join(OUT, f"{name}_alpha.png"))
        comps = components(alpha)
        parts = []
        for idx, (x0, y0, x1, y1, mask) in enumerate(comps):
            crop = rgba[y0:y1, x0:x1].copy()
            crop[:, :, 3] = np.where(mask[y0:y1, x0:x1], 255, 0)
            Image.fromarray(crop, "RGBA").save(os.path.join(OUT, f"{name}_{idx:02d}.png"))
            parts.append({"idx": idx, "bbox": [x0, y0, x1, y1], "w": x1 - x0, "h": y1 - y0})
        manifest[name] = parts
        print(name, "parts:", len(parts))
        # монтаж
        if parts:
            cw = 190
            cols = 6
            rows = (len(parts) + cols - 1) // cols
            mont = Image.new("RGB", (cols * cw, rows * cw), (40, 40, 60))
            d = ImageDraw.Draw(mont)
            for k, p in enumerate(parts):
                im = Image.open(os.path.join(OUT, f"{name}_{p['idx']:02d}.png"))
                im.thumbnail((cw - 8, cw - 22))
                cx, cy = (k % cols) * cw, (k // cols) * cw
                mont.paste(im, (cx + 4, cy + 20), im)
                d.text((cx + 6, cy + 4), f"{p['idx']}: {p['w']}x{p['h']}", fill=(255, 255, 0))
            mont.save(os.path.join(OUT, f"{name}_montage.png"))
    with open(os.path.join(OUT, "manifest.json"), "w") as f:
        json.dump(manifest, f, indent=1)


if __name__ == "__main__":
    main()
