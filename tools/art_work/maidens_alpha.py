#!/usr/bin/env python3
"""Листы лесных дев: снятие фона (та же методика, что в extract.py),
сохранение PNG с альфой в проект.

Вход — 4 JPG от пользователя (чат, 2026-12-07 15:05):
  _0 — карта спрайтов (3 ряда x 8, шахматный фон)
  _1 — портреты Луны (4x2, светло-серый фон)
  _2 — портреты Аурелии (3x2, белый фон)
  _3 — портреты Сильвии (3x2, белый фон)
Выход — assets/sprites_new/npcs/forest_maidens_map.png
       — assets/sprites_new/portraits/maidens/{sylvia,luna,aurelia}_sheet.png
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.expanduser("~/workspace/guild-rpg/tools/art_work"))
from extract import bg_mask

JOBS = {
    "forest_maidens_map": (
        "~/workspace/user/files/1796637885979_0_w58b.jpg",
        "~/workspace/guild-rpg/assets/sprites_new/npcs/forest_maidens_map.png",
        8, 3),
    "luna_sheet": (
        "~/workspace/user/files/1796637871217_1_rch4.jpg",
        "~/workspace/guild-rpg/assets/sprites_new/portraits/maidens/luna_sheet.png",
        4, 2),
    "aurelia_sheet": (
        "~/workspace/user/files/1796637868398_2_b5xq.jpg",
        "~/workspace/guild-rpg/assets/sprites_new/portraits/maidens/aurelia_sheet.png",
        3, 2),
    "sylvia_sheet": (
        "~/workspace/user/files/1796637899087_3_i364.jpg",
        "~/workspace/guild-rpg/assets/sprites_new/portraits/maidens/sylvia_sheet.png",
        3, 2),
}

for name, (src, dst, cols, rows) in JOBS.items():
    img = np.asarray(Image.open(os.path.expanduser(src)).convert("RGB")).astype(float)
    bg = bg_mask(img)
    alpha = ~bg
    rgba = np.dstack([img, np.where(alpha, 255, 0)]).astype(np.uint8)
    dst = os.path.expanduser(dst)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    Image.fromarray(rgba, "RGBA").save(dst)
    h, w = alpha.shape
    print(f"{name}: {w}x{h} opaque={alpha.mean() * 100:.1f}% -> {dst}")
    for r in range(rows):
        cells = []
        for c in range(cols):
            y0, y1 = int(r * h / rows), int((r + 1) * h / rows)
            x0, x1 = int(c * w / cols), int((c + 1) * w / cols)
            cells.append(f"{alpha[y0:y1, x0:x1].mean() * 100:.0f}%")
        print(f"  row{r}: {' '.join(cells)}")
