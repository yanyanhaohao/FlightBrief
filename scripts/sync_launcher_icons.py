"""Sync Android launcher icons from mobile/assets/logo_master.png (single source of truth)."""

from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
MASTER = ROOT / "mobile" / "assets" / "logo_master.png"
RES = ROOT / "mobile" / "android" / "app" / "src" / "main" / "res"

SIZES = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}


def sync_launcher_icons() -> None:
    if not MASTER.is_file():
        raise SystemExit(f"Missing master logo: {MASTER}")

    master = Image.open(MASTER).convert("RGBA")
    for folder, size in SIZES.items():
        out_dir = RES / folder
        out_dir.mkdir(parents=True, exist_ok=True)
        icon = master.resize((size, size), Image.LANCZOS)
        for name in ("ic_launcher.png", "ic_launcher_round.png"):
            out = out_dir / name
            icon.save(out, format="PNG")
            print(f"Wrote {out} ({size}px)")


if __name__ == "__main__":
    sync_launcher_icons()
