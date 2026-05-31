import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
data = json.loads((ROOT / "mobile/assets/airports.json").read_text(encoding="utf-8"))
oerk = next(a for a in data if a["icao"] == "OERK")
print("OERK", json.dumps(oerk, ensure_ascii=False, indent=2))

queries = ["利雅得", "哈立德", "沙特利雅得", "Riyadh", "RUH"]
for q in queries:
    hits = []
    for a in data:
        zh = a.get("zh") or []
        cz = a.get("city_zh") or ""
        nz = a.get("name_zh") or ""
        ok = any(q.replace(" ", "") in (z.replace(" ", "")) or z.replace(" ", "") in q.replace(" ", "") for z in zh)
        if not ok and cz and q.replace(" ", "") in cz.replace(" ", ""):
            ok = True
        if not ok and nz and q.replace(" ", "") in nz.replace(" ", ""):
            ok = True
        if ok:
            hits.append(a["icao"])
    print(q, len(hits), hits[:5])
