"""Probe external datasets for Chinese airport name coverage."""
from __future__ import annotations

import json
import re
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SQL = Path(__file__).resolve().parent / "data" / "memoryza_airport_code.sql"


def probe_memoryza() -> None:
    if not SQL.is_file():
        print("memoryza SQL missing", SQL)
        return
    text = SQL.read_text(encoding="utf-8")
    rows = re.findall(r"\(\d+,'([^']*)','([^']*)','([^']*)','([^']*)','([^']*)'\)", text)
    print("memoryza rows", len(rows))
    for iata, city_zh, name_zh, icao, _ in rows:
        if iata == "RUH" or icao == "OERK" or "利雅" in city_zh or "哈立德" in name_zh:
            print("  ", iata, icao, city_zh, name_zh)


def probe_openflights() -> None:
    url = "https://raw.githubusercontent.com/jpatokal/openflights/master/data/airports.dat"
    lines = urllib.request.urlopen(url, timeout=120).read().decode("utf-8").splitlines()
    hits = []
    for line in lines:
        if "Riyadh" in line or ",RUH," in line or ",OERK," in line:
            hits.append(line[:200])
    print("openflights riyadh hits", len(hits))
    for h in hits[:3]:
        print(" ", h)


if __name__ == "__main__":
    probe_memoryza()
    probe_openflights()
