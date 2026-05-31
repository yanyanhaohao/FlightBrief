import re
from pathlib import Path

SQL = Path(__file__).resolve().parent / "data" / "memoryza_airport_code.sql"
rows = re.findall(
    r"\(\d+,'([^']*)','([^']*)','([^']*)','([^']*)','([^']*)'\)",
    SQL.read_text(encoding="utf-8"),
)
out = Path(__file__).resolve().parent / "data" / "memoryza_sample.txt"
lines = [f"{iata}\t{icao}\t{city}\t{name}" for iata, city, name, icao, _ in rows[:30]]
lines += [f"{iata}\t{icao}\t{city}\t{name}" for iata, city, name, icao, _ in rows if iata in ("RUH", "JFK", "DXB", "LHR")]
out.write_text("\n".join(lines), encoding="utf-8")
print("wrote", out)
