"""Merge Chinese airport metadata into mobile/assets/airports.json."""
from __future__ import annotations

import csv
import json
import re
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "mobile" / "assets" / "airports.json"
MEMORYZA = ROOT / "scripts" / "data" / "memoryza_airport_code.sql"
GEONAMES_ZH = ROOT / "scripts" / "data" / "geonames_airport_zh.json"
OURAIRPORTS_URL = "https://davidmegginson.github.io/ourairports-data/airports.csv"

# ISO 3166-1 alpha-2 -> 中文国名/地区名（用于「沙特」等国家词搜索）
COUNTRY_ZH: dict[str, list[str]] = {
    "CN": ["中国"],
    "TW": ["台湾", "中国台湾"],
    "HK": ["香港"],
    "MO": ["澳门"],
    "SA": ["沙特", "沙特阿拉伯"],
    "AE": ["阿联酋", "阿拉伯联合酋长国"],
    "US": ["美国"],
    "GB": ["英国"],
    "FR": ["法国"],
    "DE": ["德国"],
    "JP": ["日本"],
    "KR": ["韩国"],
    "SG": ["新加坡"],
    "TH": ["泰国"],
    "AU": ["澳大利亚"],
    "CA": ["加拿大"],
    "RU": ["俄罗斯"],
    "IN": ["印度"],
    "MY": ["马来西亚"],
    "ID": ["印度尼西亚"],
    "PH": ["菲律宾"],
    "VN": ["越南"],
    "TR": ["土耳其"],
    "EG": ["埃及"],
    "QA": ["卡塔尔"],
    "KW": ["科威特"],
    "BH": ["巴林"],
    "OM": ["阿曼"],
    "IL": ["以色列"],
    "IT": ["意大利"],
    "ES": ["西班牙"],
    "NL": ["荷兰"],
    "CH": ["瑞士"],
    "SE": ["瑞典"],
    "NO": ["挪威"],
    "DK": ["丹麦"],
    "FI": ["芬兰"],
    "PL": ["波兰"],
    "AT": ["奥地利"],
    "BE": ["比利时"],
    "PT": ["葡萄牙"],
    "GR": ["希腊"],
    "NZ": ["新西兰"],
    "MX": ["墨西哥"],
    "BR": ["巴西"],
    "AR": ["阿根廷"],
    "CL": ["智利"],
    "ZA": ["南非"],
    "KE": ["肯尼亚"],
    "NG": ["尼日利亚"],
    "PK": ["巴基斯坦"],
    "BD": ["孟加拉国"],
    "LK": ["斯里兰卡"],
    "NP": ["尼泊尔"],
    "KZ": ["哈萨克斯坦"],
    "UZ": ["乌兹别克斯坦"],
}

# 手工补充：数据源未覆盖的常见译名/别名（ICAO -> 额外搜索词）
MANUAL_ZH: dict[str, list[str]] = {
    "OERK": ["哈立德", "哈立德国王", "哈立德国王国际机场"],
    "RJAA": ["成田", "东京成田", "成田机场"],
    "RJTT": ["羽田", "东京羽田", "羽田机场"],
    "RKSI": ["仁川", "首尔仁川", "仁川机场"],
    "VHHH": ["香港", "香港国际机场", "赤鱲角"],
    "RCTP": ["桃园", "台湾桃园", "桃园机场"],
    "RCSS": ["松山", "台北松山", "松山机场"],
    "RCKH": ["高雄", "高雄机场", "高雄国际机场"],
    "RCMQ": ["台中", "清泉岗", "台中国际机场"],
    "RCQC": ["澎湖", "马公", "澎湖机场"],
    "RCBS": ["金门", "金门机场"],
    "RCNN": ["台南", "台南机场"],
    "RCFN": ["台东", "台东机场"],
    "RCYU": ["花莲", "花莲机场"],
    "RCFG": ["马祖南竿", "南竿", "马祖机场"],
    "RCMT": ["马祖北竿", "北竿"],
    "RCKU": ["嘉义", "嘉义机场"],
    "ZUUU": ["双流", "成都双流"],
    "ZUTF": ["天府", "成都天府", "天府机场"],
    "ZBAA": ["首都", "北京首都"],
    "ZBAD": ["大兴", "北京大兴", "大兴机场"],
    "ZSPD": ["浦东", "上海浦东"],
    "ZSSS": ["虹桥", "上海虹桥"],
    "EGKK": ["盖特威克", "伦敦盖特威克"],
    "EGLL": ["希思罗", "伦敦希思罗"],
    "KLGA": ["拉瓜迪亚", "纽约拉瓜迪亚"],
    "KJFK": ["肯尼迪", "纽约肯尼迪"],
}

STRIP_SUFFIXES = (
    "国际机场",
    "国际機场",
    "机场",
    "國際機場",
    "國際机场",
    "國内机场",
    "国内机场",
    "國際",
    "国际",
)


def load_memoryza() -> dict[str, dict[str, str]]:
    """IATA -> {city_zh, name_zh, icao?}."""
    if not MEMORYZA.is_file():
        print("WARN: memoryza SQL missing:", MEMORYZA)
        return {}
    text = MEMORYZA.read_text(encoding="utf-8")
    rows = re.findall(r"\(\d+,'([^']*)','([^']*)','([^']*)','([^']*)','([^']*)'\)", text)
    by_iata: dict[str, dict[str, str]] = {}
    for iata, city_zh, name_zh, icao, _ in rows:
        iata = iata.strip().upper()
        if len(iata) != 3:
            continue
        icao_code = icao.strip().upper()
        if icao_code in ("", "NONE", "NULL"):
            icao_code = ""
        rec = {
            "city_zh": city_zh.strip(),
            "name_zh": name_zh.strip(),
            "icao": icao_code,
        }
        by_iata[iata] = rec
    print(f"memoryza IATA entries: {len(by_iata)}")
    return by_iata


def load_geonames_zh() -> dict[str, list[str]]:
    if not GEONAMES_ZH.is_file():
        print("WARN: geonames zh supplement missing:", GEONAMES_ZH)
        return {}
    data = json.loads(GEONAMES_ZH.read_text(encoding="utf-8"))
    print(f"geonames zh ids: {len(data)}")
    return {str(k): list(v) for k, v in data.items()}


def _dedupe(items: list[str]) -> list[str]:
    seen: set[str] = set()
    out: list[str] = []
    for s in items:
        s = s.strip()
        if not s or s in seen:
            continue
        seen.add(s)
        out.append(s)
    return out


def build_search_zh(
    *,
    city_zh: str,
    name_zh: str,
    geonames: list[str],
    manual: list[str],
    country_aliases: list[str],
) -> list[str]:
    tokens: list[str] = []
    for src in (city_zh, name_zh, *geonames, *manual):
        if src:
            tokens.append(src)
    for s in list(tokens):
        for suf in STRIP_SUFFIXES:
            if s.endswith(suf) and len(s) > len(suf) + 1:
                tokens.append(s[: -len(suf)])
    # 国家 + 城市 组合，便于「沙特利雅得」
    for c in country_aliases:
        if city_zh:
            tokens.append(f"{c}{city_zh}")
    return _dedupe(tokens)


def normalize_metro(city: str) -> str:
    """Chengdu (Shuangliu) -> chengdu — group multi-airport cities."""
    c = city.strip()
    if "(" in c:
        c = c.split("(")[0].strip()
    return c.lower()


def propagate_city_zh(rows: list[dict]) -> None:
    """Share city_zh across airports in the same metro (e.g. 成都 -> CTU + TFU)."""
    metro_zh: dict[tuple[str, str], str] = {}
    for row in rows:
        cz = row.get("city_zh") or ""
        if not cz:
            continue
        key = (row["country"], row["metro"])
        prev = metro_zh.get(key)
        if not prev or len(cz) < len(prev):
            metro_zh[key] = cz

    for row in rows:
        key = (row["country"], row["metro"])
        if not row.get("city_zh") and key in metro_zh:
            row["city_zh"] = metro_zh[key]


def finalize_row(row: dict, geonames: list[str]) -> None:
    manual = MANUAL_ZH.get(row["icao"], [])
    country_aliases = COUNTRY_ZH.get(row["country"], [])
    row["zh"] = build_search_zh(
        city_zh=row.get("city_zh") or "",
        name_zh=row.get("name_zh") or "",
        geonames=geonames,
        manual=manual,
        country_aliases=country_aliases,
    )


def main() -> None:
    memoryza = load_memoryza()
    geonames = load_geonames_zh()

    print("Streaming", OURAIRPORTS_URL)
    rows: list[dict] = []
    with urllib.request.urlopen(OURAIRPORTS_URL, timeout=180) as resp:
        reader = csv.DictReader(line.decode("utf-8") for line in resp)
        for row in reader:
            ident = (row.get("ident") or "").strip().upper()
            if len(ident) != 4 or not ident.isalnum():
                continue
            name = (row.get("name") or "").strip()
            if not name:
                continue
            iata = (row.get("iata_code") or "").strip().upper()
            country = (row.get("iso_country") or "").strip().upper()
            geoid = (row.get("geoname_id") or "").strip()

            mz = memoryza.get(iata, {}) if iata else {}
            city = (row.get("municipality") or "").strip()
            city_zh = mz.get("city_zh", "")
            name_zh = mz.get("name_zh", "")
            geo_names = geonames.get(geoid, []) if geoid else []

            lat_s = (row.get("latitude_deg") or "").strip()
            lon_s = (row.get("longitude_deg") or "").strip()
            lat = float(lat_s) if lat_s else None
            lon = float(lon_s) if lon_s else None

            rec: dict = {
                "icao": ident,
                "iata": iata,
                "name": name,
                "city": city,
                "country": country,
                "metro": normalize_metro(city),
                "city_zh": city_zh,
                "name_zh": name_zh,
                "country_zh": COUNTRY_ZH.get(country, []),
                "zh": [],
                "_geonames": geo_names,
            }
            if lat is not None and lon is not None:
                rec["lat"] = lat
                rec["lon"] = lon
            rows.append(rec)

    propagate_city_zh(rows)
    for row in rows:
        finalize_row(row, row.pop("_geonames", []))

    rows.sort(key=lambda r: r["icao"])
    with_zh = sum(1 for r in rows if r["zh"])
    with_city = sum(1 for r in rows if r["city_zh"])
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(rows, ensure_ascii=False), encoding="utf-8")
    print(f"Wrote {len(rows)} airports -> {OUT} ({OUT.stat().st_size // 1024} KB)")
    print(f"with zh tokens: {with_zh}, with city_zh: {with_city}")


if __name__ == "__main__":
    main()
