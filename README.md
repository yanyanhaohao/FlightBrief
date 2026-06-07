# FlightBrief · 航报通

> **Short description (≤350 characters)**  
> FlightBrief lets pilots query global METAR/TAF and route SIGMET/PIREP from AWC on Android. Search airports by ICAO, IATA, or Chinese/English name with live suggestions. Decoded reports, route maps, favorites, saved routes, and bilingual UI—no account required.

**航报通**是一款面向飞行员与航空爱好者的 Android 航空气象应用：机场 METAR/TAF、航路 SIGMET / PIREP 查询，数据直连 AWC，手机本地解码。

---

## Features

### Airport weather (METAR / TAF)

- Search by **ICAO**, **IATA**, English name, or **Chinese name**
- **Live type-ahead** suggestions from a built-in global airport catalog (~40k airports)
- Tap a suggestion to **query immediately**
- On-device decode of AWC JSON plus raw report text
- Flight category (VFR / MVFR / IFR / LIFR) with in-app help

### Route weather (SIGMET / PIREP)

- Build a route with **2–5 airport waypoints**
- Adjustable **route buffer** (corridor width in NM)
- Parallel fetch of **SIGMET** and **PIREP/AIREP** along the route
- Interactive **map** with hazard symbols; tap for decoded details
- Animated progress indicator during long remote queries
- Co-located PIREP markers are spread for readability

### Personalization

- **Favorite airports** and **saved routes** (stored locally on device)
- Optional **significant-weather notifications** for favorites (when app is open)
- Full **Chinese / English** UI toggle
- **Guest mode** — core weather features work without an account

### Weather assistant (optional LLM)

- **Natural-language queries** for city weather and **air quality** (e.g. “北京明天空气质量怎么样？”)
- Data from **Open-Meteo** (ECMWF weather forecast + CAMS air quality model) — not AWC surface obs
- **Windy-style cards**: daily strip + scrollable hourly grid for weather trends and AQI (US AQI, PM2.5, PM10, O₃)
- Works **without an API key** via local intent parsing; optional **DeepSeek-compatible LLM** for richer answers
- **Recent questions** chips above the input (last 10, stored on device)
- LLM keys are **never committed to git** — see [Release build](#release-apk) below

### Optional auth backend

- Register / log in via a small **FastAPI** server (JWT)
- Used for account management only; weather still goes **phone → AWC**

---

## Architecture

```
┌─────────────────┐     JWT (optional)   ┌──────────────────┐
│  Flutter App    │ ───────────────────► │  FastAPI backend │
│  FlightBrief    │                      │  auth only       │
└────────┬────────┘                      └──────────────────┘
         │
         │ HTTPS (METAR / TAF / SIGMET / PIREP)
         ▼
┌─────────────────┐     HTTPS (optional)    ┌──────────────────┐
│ AviationWeather │                         │ Open-Meteo APIs  │
│ .gov (AWC)      │                         │ ECMWF + CAMS AQI │
└─────────────────┘                         └──────────────────┘
         ▲                                           ▲
         │                                           │
         └────────────── Flutter app ────────────────┘
                    (weather assistant)
```

| Component | Choice |
|-----------|--------|
| Mobile client | **Flutter** (Android) |
| Weather API | **AWC** — direct from device |
| City weather / AQI assistant | **Open-Meteo** (forecast + air quality) |
| Optional LLM | **DeepSeek-compatible** API via `--dart-define` (local file, gitignored) |
| Decode | **On-device Dart** (AWC JSON + lightweight parsing) |
| Airport catalog | **OurAirports** + merged Chinese aliases (`airports.json`) |
| Maps | **flutter_map** + cached OpenStreetMap tiles |
| Auth (optional) | **FastAPI** + SQLite |

---

## Project layout

```
taf-metar-mobile/
├── mobile/                 Flutter app (FlightBrief)
│   ├── lib/
│   │   ├── l10n/           Chinese / English strings
│   │   ├── screens/        Home, results, favorites, routes, weather assistant
│   │   ├── services/       AWC clients, decoders, Open-Meteo, weather agent
│   │   └── widgets/        Map layers, autocomplete, Windy-style forecast cards
│   ├── secrets/            LLM keys (gitignored — see example file only in repo)
│   └── assets/
│       └── airports.json   Global airport dictionary
├── backend/                Optional FastAPI auth server
└── scripts/
    └── build_airports_json.py
```

---

## Requirements

- [Flutter SDK](https://flutter.dev) 3.3+ (stable)
- Android SDK (for APK / emulator)
- Python 3.10+ (only if you run the auth backend)

---

## Quick start (Flutter app)

```bash
cd mobile
flutter pub get
flutter run
```

The weather assistant works without LLM configuration (local rule parsing). To enable DeepSeek-compatible replies during development:

```powershell
cd mobile
copy secrets\dart_defines.example.json secrets\dart_defines.json
# Edit secrets\dart_defines.json — do NOT commit this file
.\run_with_agent.ps1
```

## Release APK

**Do not commit `mobile/secrets/dart_defines.json`** — it is listed in `.gitignore`. Only `dart_defines.example.json` belongs in the repo.

```powershell
cd mobile
copy secrets\dart_defines.example.json secrets\dart_defines.json
# Fill AGENT_API_KEY locally if you want LLM baked into the release build
.\build_release_apk.ps1
```

Outputs:

- `mobile/build/app/outputs/flutter-apk/app-release.apk`
- `../taf-metar-mobile-release.apk` (also gitignored)

Plain release without embedded LLM keys:

```bash
cd mobile
flutter build apk --release
```

---

## Auth backend (optional)

Only needed for register / login flows—not for guest weather queries.

```bat
cd backend
copy .env.example .env
REM Edit JWT_SECRET and admin credentials in .env
run.bat
```

- API: `http://localhost:5984`
- Docs: `http://localhost:5984/docs`
- Admin: `http://localhost:5984/admin`

**Device / emulator base URL** — edit `mobile/lib/services/auth_api.dart`:

| Environment | URL |
|-------------|-----|
| Android emulator | `http://10.0.2.2:5984` |
| Physical phone (same Wi‑Fi) | `http://<your-PC-LAN-IP>:5984` |
| Production | `https://your-api.example.com` |

---

## Rebuild airport catalog

Run when updating OurAirports source data:

```bat
backend\.venv\Scripts\python.exe scripts\build_airports_json.py
```

Writes `mobile/assets/airports.json`.

---

## App icon

Launcher icons are generated from `mobile/assets/logo4.png`:

```bash
cd mobile
dart run flutter_launcher_icons
```

---

## Data & privacy

- **AWC** provides public aviation weather; an internet connection is required for METAR, TAF, SIGMET, and PIREP.
- **Open-Meteo** provides city forecast and CAMS air-quality model data for the optional weather assistant.
- PIREP coverage is dense over the US and North Atlantic; sparse in some regions (e.g. Asia).
- Favorites, saved routes, language preference, and recent assistant questions are stored **on device only**.
- LLM API keys live in **`mobile/secrets/dart_defines.json`** (gitignored) or app settings override — never push real keys to GitHub.
- If you enable notifications, the app checks favorite airports while in the foreground (~every 5 minutes).

AWC is a US government service. FlightBrief is not affiliated with the FAA or NWS.

---

## Localization

| UI language | App name shown |
|-------------|------------------|
| Chinese | 航报通 |
| English | FlightBrief |

Toggle via **中文 / EN** on the home screen.

---

## Related work

Inspired by the same design goals as desktop **[TAF-Portable](../TAF-Portable)**: direct AWC access and local decode, without bundling a Python runtime on mobile.

---

## License

TBD. Add your license file before public release.
