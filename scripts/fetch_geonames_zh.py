"""Build geonames_airport_zh.json — Chinese alternate names for OurAirports geoname_ids.

Run once when refreshing airport data (requires network, ~2–5 min):

    python scripts/fetch_geonames_zh.py

Output: scripts/data/geonames_airport_zh.json
"""
from __future__ import annotations

import csv
import json
import urllib.request
import zipfile
from io import BytesIO
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "scripts" / "data" / "geonames_airport_zh.json"
OURAIRPORTS_URL = "https://davidmegginson.github.io/ourairports-data/airports.csv"
ALT_ZIP = "https://download.geonames.org/export/dump/alternateNamesV2.zip"


def load_airport_geoname_ids() -> set[str]:
    ids: set[str] = set()
    with urllib.request.urlopen(OURAIRPORTS_URL, timeout=180) as resp:
        reader = csv.DictReader(line.decode("utf-8") for line in resp)
        for row in reader:
            gid = (row.get("geoname_id") or "").strip()
            if gid.isdigit():
                ids.add(gid)
    print("airport geoname ids:", len(ids))
    return ids


def main() -> None:
    ids = load_airport_geoname_ids()
    print("Downloading", ALT_ZIP)
    raw = urllib.request.urlopen(ALT_ZIP, timeout=600).read()
    print("Parsing alternate names…")
    out: dict[str, list[str]] = {}
    zh_langs = {"zh", "zh-CN", "zh-TW", "zh-Hans", "zh-Hant"}
    with zipfile.ZipFile(BytesIO(raw)) as zf:
        name = next(n for n in zf.namelist() if n.endswith(".txt"))
        with zf.open(name) as f:
            for line in f:
                parts = line.decode("utf-8").rstrip("\n").split("\t")
                if len(parts) < 4:
                    continue
                gid, alt, lang = parts[1], parts[3], parts[2]
                if gid not in ids or lang not in zh_langs:
                    continue
                if not alt or not any("\u4e00" <= c <= "\u9fff" for c in alt):
                    continue
                bucket = out.setdefault(gid, [])
                if alt not in bucket:
                    bucket.append(alt)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(out, ensure_ascii=False), encoding="utf-8")
    print(f"Wrote {len(out)} geoname ids -> {OUT}")


if __name__ == "__main__":
    main()
