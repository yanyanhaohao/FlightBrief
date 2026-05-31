"""Convert mwgg/Airports JSON (cached or downloaded) to mobile/assets/airports.json."""

from __future__ import annotations

import json
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "mobile" / "assets" / "airports.json"
CACHE = ROOT / "scripts" / "data" / "mwgg_airports.json"
URL = "https://raw.githubusercontent.com/mwgg/Airports/master/airports.json"

ZH_ALIASES: dict[str, list[str]] = {
    "RCTP": ["桃园", "台湾桃园", "桃园机场", "台湾桃园国际机场"],
    "RCSS": ["松山", "台北松山", "松山机场"],
    "RCKH": ["高雄", "高雄机场", "高雄国际机场"],
    "RCMQ": ["台中", "清泉岗", "台中国际机场"],
    "RCQC": ["澎湖", "马公", "澎湖机场"],
    "RCBS": ["金门", "金门机场"],
    "RCNN": ["台南", "台南机场"],
    "RCFN": ["台东", "台东机场"],
    "RCYU": ["花莲", "花莲机场"],
    "RCFG": ["马祖南竿", "南竿"],
    "RCMT": ["马祖北竿", "北竿"],
    "RCKU": ["嘉义", "嘉义机场"],
    "RCLY": ["兰屿"],
    "RCGI": ["绿岛"],
    "RCCM": ["七美"],
    "RCWA": ["望安"],
    "RCPO": ["新竹", "新竹机场"],
    "ZSPD": ["浦东", "上海浦东", "浦东机场"],
    "ZSSS": ["虹桥", "上海虹桥", "虹桥机场"],
    "ZBAA": ["首都", "北京首都", "首都机场"],
    "ZBAD": ["大兴", "北京大兴", "大兴机场"],
    "ZGGG": ["白云", "广州白云", "白云机场"],
    "ZUUU": ["双流", "成都双流"],
    "ZUTF": ["天府", "成都天府"],
    "VHHH": ["香港", "香港国际机场", "赤鱲角"],
    "RPLL": ["马尼拉", "马尼拉机场"],
    "WSSS": ["樟宜", "新加坡樟宜", "樟宜机场"],
    "RJAA": ["成田", "东京成田", "成田机场"],
    "RJTT": ["羽田", "东京羽田", "羽田机场"],
    "RKSI": ["仁川", "首尔仁川", "仁川机场"],
    "KLAX": ["洛杉矶", "洛杉矶机场"],
    "KJFK": ["肯尼迪", "纽约肯尼迪", "JFK"],
    "EGLL": ["希思罗", "伦敦希思罗"],
    "LFPG": ["戴高乐", "巴黎戴高乐"],
    "EDDF": ["法兰克福", "法兰克福机场"],
    "OMDB": ["迪拜", "迪拜机场"],
    "YSSY": ["悉尼", "悉尼机场"],
    "YBBN": ["布里斯班"],
    "VTBS": ["曼谷素万那普", "素万那普"],
    "VIDP": ["德里", "英迪拉甘地"],
    "LTFM": ["伊斯坦布尔"],
    "EHAM": ["阿姆斯特丹", "史基浦"],
    "LEMD": ["马德里", "巴拉哈斯"],
    "LIRF": ["罗马", "菲乌米奇诺"],
    "KORD": ["芝加哥", "奥黑尔"],
    "KATL": ["亚特兰大"],
    "KDFW": ["达拉斯"],
    "KSFO": ["旧金山"],
    "CYYZ": ["多伦多", "皮尔逊"],
    "CYVR": ["温哥华"],
}


def load_raw() -> dict:
    if CACHE.is_file():
        return json.loads(CACHE.read_text(encoding="utf-8"))
    print("Downloading", URL)
    data = urllib.request.urlopen(URL, timeout=180).read()
    CACHE.parent.mkdir(parents=True, exist_ok=True)
    CACHE.write_bytes(data)
    return json.loads(data.decode("utf-8"))


def main() -> None:
    raw = load_raw()
    rows: list[dict] = []
    for icao, info in raw.items():
        code = icao.upper()
        if len(code) != 4 or not code.isalnum():
            continue
        name = (info.get("name") or "").strip()
        if not name:
            continue
        rows.append(
            {
                "icao": code,
                "iata": (info.get("iata") or "").upper(),
                "name": name,
                "city": (info.get("city") or "").strip(),
                "country": (info.get("country") or "").strip(),
                "zh": ZH_ALIASES.get(code, []),
            }
        )
    rows.sort(key=lambda r: r["icao"])
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(rows, ensure_ascii=False), encoding="utf-8")
    print(f"Wrote {len(rows)} airports -> {OUT} ({OUT.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
