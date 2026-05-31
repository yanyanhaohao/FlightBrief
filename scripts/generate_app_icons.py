"""Generate launcher icons: Flutter-style blue geometry (no corner text)."""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
RES = ROOT / "mobile" / "android" / "app" / "src" / "main" / "res"
MASTER = ROOT / "mobile" / "assets" / "logo_master.png"

LIGHT = (0x54, 0xC5, 0xF8)
MEDIUM = (0x29, 0xB6, 0xF6)
DARK = (0x01, 0x57, 0x9B)
WHITE = (0xFF, 0xFF, 0xFF)

SIZES = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}


def _xform(points: list[tuple[float, float]], scale: float, ox: float, oy: float) -> list[tuple[float, float]]:
    return [(ox + x * scale, oy + y * scale) for x, y in points]


def _draw_flutter_mark(draw: ImageDraw.ImageDraw, box: tuple[float, float, float, float]) -> None:
    """Paint Flutter logo mark (202x202 coord space) into box."""
    x0, y0, x1, y1 = box
    size = min(x1 - x0, y1 - y0)
    scale = size / 202.0
    ox = x0 + (x1 - x0 - 166.0 * scale) / 2.0
    oy = y0 + (y1 - y0 - 202.0 * scale) / 2.0

    def poly(pts: list[tuple[float, float]], color: tuple[int, int, int]) -> None:
        draw.polygon(_xform(pts, scale, ox, oy), fill=color)

    poly([(37.7, 128.9), (9.8, 101.0), (100.4, 10.4), (156.2, 10.4)], LIGHT)
    poly([(156.2, 94.0), (100.4, 94.0), (78.5, 115.9), (106.4, 143.8)], LIGHT)
    poly([(79.5, 170.7), (100.4, 191.6), (156.2, 191.6), (107.4, 142.8)], DARK)
    poly([(79.5, 170.7), (120.9, 156.4), (107.4, 142.8)], (0x66, 0x1A, 0x23, 0x7E)[:3])
    # overlap slab (approximate rotated rect as polygon)
    poly([(59.8, 123.1), (99.2, 123.1), (99.2, 162.5), (59.8, 162.5)], MEDIUM)


def render_icon(px: int) -> Image.Image:
    img = Image.new("RGBA", (px, px), WHITE + (255,))
    draw = ImageDraw.Draw(img)
    radius = int(px * 0.18)
    draw.rounded_rectangle((0, 0, px - 1, px - 1), radius=radius, fill=WHITE + (255,))

    pad = px * 0.12
    _draw_flutter_mark(draw, (pad, pad, px - pad, px - pad))

    return img


def main() -> None:
    master = render_icon(512)
    MASTER.parent.mkdir(parents=True, exist_ok=True)
    master.save(MASTER, format="PNG")
    print(f"Wrote master -> {MASTER}")

    from sync_launcher_icons import sync_launcher_icons

    sync_launcher_icons()


if __name__ == "__main__":
    main()
