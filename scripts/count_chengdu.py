import json
from pathlib import Path

d = json.loads(Path(__file__).resolve().parents[1].joinpath("mobile/assets/airports.json").read_text(encoding="utf-8"))

def norm(c: str) -> str:
    c = c.strip()
    return c.split("(")[0].strip().lower() if "(" in c else c.lower()

hits = [a for a in d if a["country"] == "CN" and norm(a["city"]) == "chengdu"]
print("chengdu metro", len(hits))
for a in hits:
    if a.get("iata"):
        print(" ", a["icao"], a["iata"], a["city"])
