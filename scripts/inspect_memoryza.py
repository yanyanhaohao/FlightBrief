import re
from pathlib import Path

SQL = Path(__file__).resolve().parent / "data" / "memoryza_airport_code.sql"
text = SQL.read_text(encoding="utf-8")
rows = re.findall(r"\(\d+,'([^']*)','([^']*)','([^']*)','([^']*)','([^']*)'\)", text)
print("rows", len(rows))
for r in rows:
    if r[0] in ("RUH", "JFK", "CTU", "PEK"):
        print(r)
icao_ok = sum(1 for r in rows if r[3] not in ("", "None") and len(r[3]) == 4)
print("with icao", icao_ok)
