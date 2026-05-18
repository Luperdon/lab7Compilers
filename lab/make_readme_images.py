#!/usr/bin/env python3
"""Generate PNG illustrations for README (AST / IR fragments)."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).resolve().parent / "output"


def render(lines: list[str], width: int, path: Path) -> None:
    font = ImageFont.truetype("consola.ttf", 13) if Path("consola.ttf").exists() else ImageFont.load_default()
    try:
        font = ImageFont.truetype("C:/Windows/Fonts/consola.ttf", 13)
    except OSError:
        font = ImageFont.load_default()
    h = 18 * len(lines) + 24
    img = Image.new("RGB", (width, h), "white")
    draw = ImageDraw.Draw(img)
    for i, line in enumerate(lines):
        draw.text((12, 12 + i * 18), line, fill="black", font=font)
    img.save(path)
    print(path)


def main() -> None:
    ir_lines = [
        "; === IR -O0 (parse_const) ===",
        "%1 = call double @strtod(ptr @str_1.23e-4, ptr null)",
        "ret double %1",
        "",
        "; === IR -O2 (literal_scientific) ===",
        "ret double 1.230000e-04",
        "",
        "; === IR -O2 (main, inlined) ===",
        "%10 = tail call double @strtod(ptr @str_1.23e-4, ptr null)",
        "%12 = call i32 @printf(..., double 1.230000e-04)",
    ]
    render(ir_lines, 920, OUT / "ir_comparison.png")


if __name__ == "__main__":
    main()
