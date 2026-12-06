# Privacy and data handling

omWeather runs locally as an Omarchy shell plugin. It does not have its own
server, telemetry, advertising, user accounts, API keys or IP-based location
lookup.

## Network

| Destination | Purpose | User data |
| --- | --- | --- |
| `https://api.open-meteo.com/v1/forecast` | Current weather and 14-day forecast | Selected latitude/longitude, model, requested fields, forecast range and timezone mode |
| `https://marine-api.open-meteo.com/v1/marine` | Optional wave forecasts, swell and sea temperature | Selected latitude/longitude, model, requested fields, forecast range and timezone |
| `https://geocoding-api.open-meteo.com/v1/search` | Explicit city search | Entered search text, result count and language |

All are fixed HTTPS endpoints. The provider receives normal HTTP metadata
and your network IP address. Read [Open-Meteo's terms and privacy
information](https://open-meteo.com/en/terms). Free API access is for
noncommercial use, currently limited to 600 calls/minute, 5,000/hour and
10,000/day. These provider limits may change and are not a guaranteed service
level; other applications sharing the same network may count toward them.

Requests use Python's standard HTTPS client with a 15-second socket timeout
and a 1 MB response limit. Location search is explicit (up to five results).
The plugin refreshes on initialization, user request, location change and the
configured automatic interval (15/30/60 minutes); the toggle disables the
periodic timer, not explicitly requested or initialization requests. A fresh
same-place cache avoids repeated regular forecast downloads. Marine requests
are disabled when the Waves section is hidden; a separate 15-minute cache
also records unavailable marine forecasts. Cache and
preference writes use local file locks and atomic replacement.

## Local files

State root follows `XDG_STATE_HOME`, defaulting to `~/.local/state`.

| Path under state root | Contents |
| --- | --- |
| `omweather/cache.json` | One last compatible normalized forecast, location name and coordinates, update timestamp |
| `omweather/marine.json` | Latest nearby marine forecast or unavailable result, coordinates, timezone, first forecast date and timestamp |
| `omweather/preferences.json` | Up to 30 saved locations and display/refresh preferences |
| `omweather/cache.lock`, `omweather/preferences.lock`, `omweather/marine.lock` | Local serialization locks |
| `omweather/backups/` | Local developer installer read-only configuration backups (and historical legacy backups) |
| `omarchy/settings/weather.json` | Current shared weather location used by Omarchy |

Location changes invoke Omarchy's stock weather-location command with an
argument vector only. The normal widget does not modify unrelated configuration.
The optional developer installer uses native Omarchy commands for placement and
never rewrites shell.json. Legacy-ID migration is manual since v1.0.1.

Uninstall leaves these files intact. After stopping/removing the plugin, you
may delete its own `omweather/` state directory if you want to forget data
and settings; this also removes its local backups. Do not delete the shared
Omarchy location file unless you separately intend to reset stock weather.

Treat state files and backups as private: stored locations and shell settings
may reveal personal information. Never attach real state or full desktop
screenshots to public issues. This is a description of the current
implementation, not a warranty about the provider or the Omarchy platform.
