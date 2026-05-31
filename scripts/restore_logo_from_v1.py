"""Restore launcher icons from app-release.v1.apk (pure geometry, no corner text)."""

from __future__ import annotations

import zipfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
APK = ROOT / "mobile" / "build" / "app" / "outputs" / "flutter-apk" / "app-release.v1.apk"
MASTER = ROOT / "mobile" / "assets" / "logo_master.png"


def _extract_v1_xxxhdpi() -> Image.Image:
    with zipfile.ZipFile(APK) as z:
        data = z.read("res/o-.png")
    return Image.open(__import__("io").BytesIO(data)).convert("RGBA")


def main() -> None:
    if not APK.is_file():
        raise SystemExit(f"Missing v1 APK: {APK}")

    base = _extract_v1_xxxhdpi()
    master = base.resize((512, 512), Image.LANCZOS)
    MASTER.parent.mkdir(parents=True, exist_ok=True)
    master.save(MASTER, format="PNG")
    print(f"Wrote master -> {MASTER}")

    from sync_launcher_icons import sync_launcher_icons

    sync_launcher_icons()


if __name__ == "__main__":
    main()
