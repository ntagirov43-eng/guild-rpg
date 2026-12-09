#!/usr/bin/env python3
"""Нарезка спрайт-листов (4x4 иконки/пропсы, 3x2 портреты) в отдельные PNG.
REFERENCE — утилита Gemini, часть 3 (ссылка l7O86HLfm0CY), 2026-12-08.
ВНИМАНИЕ: белый фон НЕ убирает — листы надо сначала почистить (flood-fill
от краёв, как делалось для иконок/декора/портретов), иначе белые углы останутся.
Пример: python3 tools/slice_sheets.py pickaxes_4x4.png assets/icons/pickaxes --cols 4 --rows 4 --size 32 --prefix pick
"""
import argparse
from pathlib import Path
from PIL import Image

def slice_sheet(src: Path, out_dir: Path, cols: int, rows: int, size: int, prefix: str, trim: bool) -> None:
    img = Image.open(src).convert("RGBA")
    cw = img.width / cols
    ch = img.height / rows
    out_dir.mkdir(parents=True, exist_ok=True)

    for r in range(rows):
        for c in range(cols):
            box = (round(c * cw), round(r * ch), round((c + 1) * cw), round((r + 1) * ch))
            cell = img.crop(box)
            if trim:
                bbox = cell.getbbox()
                if bbox:
                    cell = cell.crop(bbox)
            if size > 0:
                cell.thumbnail((size, size), Image.Resampling.NEAREST)
                canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
                ox = (size - cell.width) // 2
                oy = (size - cell.height) // 2
                canvas.paste(cell, (ox, oy), cell)
                cell = canvas
            name = f"{prefix}_r{r+1}_c{c+1}.png"
            cell.save(out_dir / name)
            print("Saved:", out_dir / name)

if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("src", type=Path, help="Путь к PNG-листу")
    p.add_argument("out", type=Path, help="Папка вывода")
    p.add_argument("--cols", type=int, default=4)
    p.add_argument("--rows", type=int, default=4)
    p.add_argument("--size", type=int, default=32, help="0 = без ресайза")
    p.add_argument("--prefix", type=str, default="icon")
    p.add_argument("--no-trim", action="store_true")
    a = p.parse_args()
    slice_sheet(a.src, a.out, a.cols, a.rows, a.size, a.prefix, not a.no_trim)
