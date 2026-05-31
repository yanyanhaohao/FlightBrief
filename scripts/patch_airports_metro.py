"""Patch existing airports.json with metro + city_zh propagation (no network)."""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from build_airports_json import (  # noqa: E402
    COUNTRY_ZH,
    MANUAL_ZH,
    build_search_zh,
    normalize_metro,
    propagate_city_zh,
)

OUT = ROOT / "mobile" / "assets" / "airports.json"


def main() -> None:
    rows = json.loads(OUT.read_text(encoding="utf-8"))
    for row in rows:
        row["metro"] = normalize_metro(row.get("city") or "")
        if "country_zh" not in row:
            row["country_zh"] = COUNTRY_ZH.get(row.get("country", ""), [])

    propagate_city_zh(rows)

    for row in rows:
        row["zh"] = build_search_zh(
            city_zh=row.get("city_zh") or "",
            name_zh=row.get("name_zh") or "",
            geonames=[],
            manual=MANUAL_ZH.get(row["icao"], []),
            country_aliases=row.get("country_zh") or [],
        )

    OUT.write_text(json.dumps(rows, ensure_ascii=False), encoding="utf-8")
    chengdu = [r for r in rows if r["country"] == "CN" and r["metro"] == "chengdu" and r.get("iata")]
    print("Chengdu IATA airports:")
    for r in chengdu:
        print(f"  {r['icao']} {r['iata']} city_zh={r.get('city_zh')} zh={r.get('zh')[:4]}")


if __name__ == "__main__":
    main()
