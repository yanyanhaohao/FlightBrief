"""Generate FlightBrief feature long poster (750px wide PNG)."""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

W = 750
M = 40
INNER = W - 2 * M
FONT_PATHS = [
    r"C:\Windows\Fonts\msyhbd.ttc",
    r"C:\Windows\Fonts\msyh.ttc",
    r"C:\Windows\Fonts\simhei.ttf",
]


def load_font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    paths = [FONT_PATHS[0], FONT_PATHS[2]] if bold else [FONT_PATHS[1], FONT_PATHS[2]]
    for p in paths:
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def wrap_text(text: str, font: ImageFont.FreeTypeFont, max_width: int) -> list[str]:
    lines: list[str] = []
    for para in text.split("\n"):
        if not para:
            lines.append("")
            continue
        buf = ""
        for ch in para:
            trial = buf + ch
            if font.getlength(trial) <= max_width:
                buf = trial
            else:
                if buf:
                    lines.append(buf)
                buf = ch
        if buf:
            lines.append(buf)
    return lines


def draw_block(
    draw: ImageDraw.ImageDraw,
    y: int,
    title: str,
    body: str,
    accent: str,
    bg: str,
    fonts: dict,
) -> int:
    pad = 22
    title_font = fonts["section"]
    body_font = fonts["body"]
    body_lines = wrap_text(body, body_font, INNER - 2 * pad)
    line_h = 34
    title_h = 44
    block_h = pad * 2 + title_h + 12 + max(1, len(body_lines)) * line_h

    draw.rounded_rectangle([M, y, W - M, y + block_h], radius=16, fill=bg, outline=accent, width=2)
    draw.rounded_rectangle([M + 2, y + 2, M + 10, y + block_h - 2], radius=4, fill=accent)
    tx = M + pad + 8
    draw.text((tx, y + pad), title, fill=accent, font=title_font)
    ty = y + pad + title_h + 8
    for line in body_lines:
        draw.text((tx, ty), line, fill="#37474F", font=body_font)
        ty += line_h
    return y + block_h + 18


def main() -> None:
    fonts = {
        "hero": load_font(34, bold=True),
        "subhero": load_font(22, bold=True),
        "tag": load_font(16),
        "section": load_font(24, bold=True),
        "body": load_font(20),
        "small": load_font(17),
        "footer": load_font(20, bold=True),
    }

    sections = [
        (
            "① 机场 METAR / TAF · 专业报文",
            "支持 ICAO、IATA、中英文机场名搜索，输入即提示、点选即查。\n"
            "报文 JSON 与原文同屏，本地自动解码云高、能见度、风、温度及 VFR/MVFR/IFR/LIFR 等级。\n"
            "数据直连 AviationWeather.gov (AWC)，无需账号即可查询。",
            "#0D47A1",
            "#E3F2FD",
        ),
        (
            "② 全球机场智能搜索",
            "内置约 4 万条全球机场数据，支持中文别名。\n"
            "输入「首都」「浦东」「ZGGG」均可快速定位，适合学员与通航用户。",
            "#37474F",
            "#F5F5F5",
        ),
        (
            "③ 航路 SIGMET / PIREP · 地图可视化",
            "2～5 个航路点（可扩展自定义航路），可调走廊宽度。\n"
            "并行拉取 SIGMET 与 PIREP，地图标注危险天气与报告位置，点击查看解码详情。",
            "#E65100",
            "#FFF8E1",
        ),
        (
            "④ 收藏机场 · 保存航路 · 天气提醒",
            "常查机场一键收藏；常用航路本地保存，支持导入自定义航路配置。\n"
            "App 在前台时对收藏机场做重要天气变化检查。数据仅存本机。",
            "#33691E",
            "#F1F8E9",
        ),
        (
            "⑤ 智能天气助手 · 开口就问",
            "「北京天气怎么样」「上海明天空气质量怎么样」—— 自然语言提问。\n"
            "不配置 API Key 也能用本地规则查询；可选大模型 1～2 句补充解读。\n"
            "最近 10 条提问保存在输入框上方，点一下即可重问。",
            "#4A148C",
            "#EDE7F6",
        ),
        (
            "⑥ Windy 风格趋势卡片",
            "上方逐日条概览，下方逐时表格：温度、降水、湿度、风速、阵风、风向。\n"
            "左右滑动看细节，点击日期跳转，支持全屏—— 城市预报一目了然。",
            "#C2185B",
            "#FCE4EC",
        ),
        (
            "⑦ 空气质量预报 · AQI 独立卡片",
            "Open-Meteo CAMS 模式：US AQI、PM2.5、PM10、臭氧 O₃。\n"
            "逐日卡片带颜色与等级；AQI 逐时曲线渐变阴影。问今天看今天，问明天聚焦明天。",
            "#2E7D32",
            "#E8F5E9",
        ),
        (
            "⑧ 中英双语 · 访客模式",
            "首页一键切换中文 / EN。核心报文支持访客模式，无需注册即可查 METAR/TAF 与航路天气。",
            "#455A64",
            "#ECEFF1",
        ),
    ]

    # Estimate height
    est = 320 + 200 + len(sections) * 220 + 420
    img = Image.new("RGB", (W, est), "#FFFFFF")
    draw = ImageDraw.Draw(img)
    y = 0

    # Header gradient bands
    for i in range(160):
        t = i / 160
        c = int(227 + (255 - 227) * t)
        draw.line([(0, i), (W, i)], fill=(c, min(255, c + 15), 255))

    y = 36
    draw.text((W // 2, y), "FLIGHTBRIEF · 航报通", fill="#1565C0", font=fonts["tag"], anchor="mt")
    y += 42
    hero_lines = ["飞行员的手机场报助手", "现在也能「开口问」城市天气"]
    for line in hero_lines:
        draw.text((W // 2, y), line, fill="#0D47A1", font=fonts["hero"], anchor="mt")
        y += 48
    y += 8
    intro = (
        "全球 METAR/TAF  ·  航路 SIGMET/PIREP  ·  智能城市预报与空气质量\n"
        "Android 本地解码  ·  中英双语  ·  访客模式免登录查报文"
    )
    for line in wrap_text(intro, fonts["small"], INNER):
        draw.text((W // 2, y), line, fill="#546E7A", font=fonts["small"], anchor="mt")
        y += 28
    y += 24

    draw.line([(M, y), (W - M, y)], fill="#E0E0E0", width=2)
    y += 28
    draw.text((W // 2, y), "—  核心功能  —", fill="#1565C0", font=fonts["subhero"], anchor="mt")
    y += 52

    for title, body, accent, bg in sections:
        y = draw_block(draw, y, title, body, accent, bg, fonts)

    y += 8
    draw.rounded_rectangle([M, y, W - M, y + 150], radius=12, fill="#ECEFF1")
    draw.text((M + 20, y + 18), "📌  数据来源", fill="#546E7A", font=fonts["section"])
    note = (
        "机场报文 / SIGMET / PIREP：AWC (AviationWeather.gov)\n"
        "城市天气：Open-Meteo ECMWF 模式预报（非地面观测）\n"
        "空气质量：Open-Meteo CAMS 模式  ·  与 FAA/NWS 无隶属关系"
    )
    ty = y + 58
    for line in wrap_text(note, fonts["small"], INNER - 40):
        draw.text((M + 20, ty), line, fill="#607D8B", font=fonts["small"])
        ty += 26
    y += 168

    for i in range(100):
        t = i / 100
        c = int(255 - (255 - 227) * t)
        draw.line([(0, y + i), (W, y + i)], fill=(c, min(255, c + 15), 255))
    y += 28
    draw.text((W // 2, y), "机场报文不变", fill="#0D47A1", font=fonts["footer"], anchor="mt")
    y += 38
    draw.text((W // 2, y), "城市天气开口就问", fill="#1565C0", font=fonts["footer"], anchor="mt")
    y += 44
    draw.text((W // 2, y), "FlightBrief · 航报通  |  Android", fill="#78909C", font=fonts["small"], anchor="mt")
    y += 50

    img = img.crop((0, 0, W, y))
    out = Path(__file__).resolve().parent / "flightbrief-feature-long.png"
    img.save(out, "PNG", optimize=True)
    print(f"Saved: {out}")
    print(f"Size: {out.stat().st_size // 1024} KB, {img.width}x{img.height}px")


if __name__ == "__main__":
    main()
