import json
from pathlib import Path

d = json.loads(Path(__file__).resolve().parents[1].joinpath("mobile/assets/airports.json").read_text(encoding="utf-8"))

def norm(c: str) -> str:
    c = c.strip()
    return c.split("(")[0].strip().lower() if "(" in c else c.lower()

for city_en in ["beijing", "shanghai", "chengdu", "london", "new york"]:
    hits = [a for a in d if norm(a["city"]) == city_en and a.get("iata")]
    if len(hits) >= 2:
        print(city_en, len(hits), [(a["icao"], a["iata"], a.get("city_zh","")) for a in hits[:5]])
