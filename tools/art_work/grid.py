#!/usr/bin/env python3
"""Сеточное извлечение кадров: листы ходьбы людей/монстров.

Фон снимается заливкой от краёв; два тона клетки оцениваются по границе
кадра (2-means), поэтому работает и тёмная клетка листа mon_b.
Кадры режутся проекциями альфы: 2 половины x 4 строки x 4 колонки.
Результат: cells/<char>_<row>_<col>.png (row: 0 down, 1 up, 2 side, 3 side)
и cells.json с размерами контента.
"""
import json
import os

import numpy as np
from PIL import Image
from scipy import ndimage

SRC = os.path.expanduser("~/workspace/guild-rpg/assets/incoming")
OUT = os.path.expanduser("~/workspace/guild-rpg/tools/art_work/cells")
os.makedirs(OUT, exist_ok=True)

GRID_SHEETS = {
    "walk_a": ("sheet8_walk_a.jpg", ["boris", "elder"]),
    "walk_b": ("sheet8_walk_b.jpg", ["anna", "oleg"]),
    "walk_c": ("sheet8_walk_c.jpg", ["marta", "tom"]),
    "walk_d": ("sheet8_walk_d.jpg", ["antonio", "edward"]),
    "mon_a": ("sheet9_walk_monsters_a.jpg", ["dread_miner", "abyss_reaver"]),
    "mon_b": ("sheet9_walk_monsters_b.jpg", ["gloam_stalker", "crystal_golem"]),
    "mon_c": ("sheet9_walk_monsters_c.jpg", ["shadow_hound", "ash_crawler"]),
}


def checker_centers(img: np.ndarray) -> np.ndarray:
    border = np.concatenate([
        img[:6, :, :].reshape(-1, 3), img[-6:, :, :].reshape(-1, 3),
        img[:, :6, :].reshape(-1, 3), img[:, -6:, :].reshape(-1, 3)])
    # 2-means по яркости
    lum = border.mean(axis=1)
    c = np.array([lum.min() + 5, lum.max() - 5])
    for _ in range(30):
        grp = np.abs(lum[:, None] - c[None, :]).argmin(axis=1)
        new = np.array([border[grp == k].mean(axis=0) if (grp == k).any() else border.mean(axis=0)
                        for k in range(2)])
        if np.allclose(new.mean(axis=1), c):
            c = new.mean(axis=1)
            break
        c = new.mean(axis=1)
    centers = np.array([border[grp == k].mean(axis=0) for k in range(2)])
    return centers


def alpha_of(img: np.ndarray, sheet: str) -> np.ndarray:
    if sheet != "mon_b":
        # готовая альфа из extract.py (для walk_* и mon_a/mon_c покрытие полное)
        p = os.path.expanduser(
            f"~/workspace/guild-rpg/tools/art_work/parts/{sheet}_alpha.png")
        return np.asarray(Image.open(p))[:, :, 3] > 0
    # mon_b: тёмная клетка — центры тонов сэмплируем из углов ячеек сетки
    H, W = img.shape[:2]
    samples = []
    for gy in range(5):
        for gx in range(9):
            y = min(H - 9, max(0, int(gy * H / 4) - 4))
            x = min(W - 9, max(0, int(gx * W / 8) - 4))
            samples.append(img[y:y + 8, x:x + 8].reshape(-1, 3))
    samples = np.concatenate(samples)
    lum = samples.mean(axis=1)
    lo, hi = np.percentile(lum, 25), np.percentile(lum, 75)
    centers = np.array([samples[lum <= lo].mean(axis=0), samples[lum >= hi].mean(axis=0)])
    print("mon_b centers:", centers)
    dist = np.abs(img[:, :, None, :] - centers[None, None, :, :]).max(axis=3).min(axis=2)
    # период клетки — автокорреляция верхней фоновой полосы
    strip = img[2:6, :, :].mean(axis=(0, 2))
    s = strip - strip.mean()
    ac = np.correlate(s, s, "full")[len(s) - 1:]
    period = int(np.argmax(ac[10:80]) + 10)
    step = max(6, period // 2)
    # фаза: сдвиг, при котором чётность лучше объясняет полосу
    best = None
    for ph in range(step):
        par = ((np.arange(img.shape[1]) + ph) // step) % 2
        pred = np.where(par == 0, centers[0, 0], centers[1, 0])
        err = np.abs(strip - pred).mean()
        if best is None or err < best[0]:
            best = (err, ph)
    phx = best[1]
    yy, xx = np.mgrid[0:img.shape[0], 0:img.shape[1]]
    parity = ((xx + phx) // step + (yy + phx) // step) % 2
    expected = np.where(parity[..., None] == 0, centers[0], centers[1])
    cand = np.abs(img - expected).max(axis=2) <= 26
    # тень фигуры на клетке: нейтральные пиксели заметно темнее ожидаемого тона
    val = img.mean(axis=2)
    neutral = (img.max(axis=2) - img.min(axis=2)) <= 14
    exp_val = expected.mean(axis=2)
    shadow = neutral & (exp_val - val >= 18) & (exp_val - val <= 85)
    cand = cand | shadow
    print("mon_b period:", period, "step:", step, "phase:", phx, "cand:", cand.mean())
    alpha = ~cand
    # швы между квадратами дают тонкую «паутину» — снимается открытием
    alpha = ndimage.binary_opening(alpha, np.ones((3, 3)), iterations=2)
    alpha = ndimage.binary_closing(alpha, np.ones((3, 3)))
    lab, n = ndimage.label(alpha)
    if n:
        sizes = ndimage.sum(alpha, lab, range(1, n + 1))
        small = [i + 1 for i, sz in enumerate(sizes) if sz < 60]
        if small:
            alpha[np.isin(lab, small)] = False
    return alpha
    cand = ndimage.binary_erosion(cand, np.ones((3, 3)), border_value=0)
    lab, n = ndimage.label(cand)
    border = set(np.unique(np.concatenate([
        lab[0, :], lab[-1, :], lab[:, 0], lab[:, -1]]))) - {0}
    flood = np.isin(lab, list(border))
    flood = ndimage.binary_dilation(flood, np.ones((3, 3)), border_value=0)
    alpha = ~flood
    alpha = ndimage.binary_closing(alpha, np.ones((3, 3)))
    lab, n = ndimage.label(alpha)
    if n:
        sizes = ndimage.sum(alpha, lab, range(1, n + 1))
        small = [i + 1 for i, s in enumerate(sizes) if s < 40]
        if small:
            alpha[np.isin(lab, small)] = False
    return alpha


def bands(profile: np.ndarray, count: int, min_len: int = 20):
    on = profile > 2
    out = []
    i = 0
    while i < len(on):
        if on[i]:
            j = i
            while j < len(on) and on[j]:
                j += 1
            if j - i >= min_len:
                out.append((i, j))
            i = j
        else:
            i += 1
    if len(out) != count:
        # fallback: равная нарезка
        step = len(profile) / count
        out = [(int(k * step), int((k + 1) * step)) for k in range(count)]
    return out


def main():
    meta = {}
    for sheet, (fname, chars) in GRID_SHEETS.items():
        img = np.asarray(Image.open(os.path.join(SRC, fname)).convert("RGB")).astype(float)
        alpha = alpha_of(img, sheet)
        rgba = np.dstack([img, np.where(alpha, 255, 0)]).astype(np.uint8)
        Image.fromarray(rgba, "RGBA").save(os.path.join(OUT, f"{sheet}_alpha.png"))
        rows = bands(alpha.sum(axis=1), 4)
        H, W = alpha.shape
        for ci, char in enumerate(chars):
            x_lo, x_hi = (0, W // 2) if ci == 0 else (W // 2, W)
            sub = alpha[:, x_lo:x_hi]
            cols = bands(sub.sum(axis=0), 4)
            meta[char] = {}
            for r, (y0, y1) in enumerate(rows):
                for c, (cx0, cx1) in enumerate(cols):
                    cell_a = alpha[y0:y1, x_lo + cx0:x_lo + cx1]
                    cell_a = ndimage.binary_fill_holes(cell_a)
                    if char in ("gloam_stalker", "crystal_golem"):
                        # срезать 1px-мостики остатков клетки mon_b
                        cell_a = ndimage.binary_erosion(cell_a, np.ones((3, 3)))
                    # оставить только значимые компоненты (отрезать острова фона)
                    lab, n = ndimage.label(cell_a)
                    if n > 1:
                        sizes = ndimage.sum(cell_a, lab, range(1, n + 1))
                        keep = [i + 1 for i, s in enumerate(sizes)
                                if s >= max(50, 0.12 * sizes.max())]
                        cell_a = np.isin(lab, keep)
                    ys, xs = np.where(cell_a)
                    if len(xs) < 40:
                        meta[char][f"{r}_{c}"] = None
                        continue
                    bx0, bx1, by0, by1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
                    crop = rgba[y0 + by0:y0 + by1, x_lo + cx0 + bx0:x_lo + cx0 + bx1].copy()
                    crop[:, :, 3] = np.where(cell_a[by0:by1, bx0:bx1], 255, 0)
                    Image.fromarray(crop, "RGBA").save(
                        os.path.join(OUT, f"{char}_{r}_{c}.png"))
                    meta[char][f"{r}_{c}"] = [int(bx1 - bx0), int(by1 - by0)]
            print(char, {k: v for k, v in meta[char].items()})
    with open(os.path.join(OUT, "cells.json"), "w") as f:
        json.dump(meta, f, indent=1)


if __name__ == "__main__":
    main()
