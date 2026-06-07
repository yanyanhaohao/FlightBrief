# FlightBrief mobile app

Flutter Android client for **航报通 / FlightBrief**.

See the [repository README](../README.md) for features, architecture, and build instructions.

## Weather assistant

- Screens: `lib/screens/agent_chat_screen.dart`
- Open-Meteo client: `lib/services/open_meteo_client.dart`
- Windy-style UI: `lib/widgets/agent_windy_forecast_panel.dart`, `agent_windy_aqi_panel.dart`

## Secrets (never commit)

Copy `secrets/dart_defines.example.json` → `secrets/dart_defines.json` and fill your key locally.  
`dart_defines.json` is gitignored; only the example file is tracked.

```powershell
.\run_with_agent.ps1      # debug with LLM
.\build_release_apk.ps1   # release APK (optional embedded LLM)
```
