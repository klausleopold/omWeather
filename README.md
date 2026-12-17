# omWeather

**14 days of weather and waves, right from your [Omarchy](https://omarchy.org/) bar.**

Compare sunshine, rain and wind at a glance. Expand any day for a two-hour
breakdown, or check swell, wave direction and sea temperature near the coast.
Choose which charts to show and put your favorites first.

![omWeather in dark mode: 14-day temperature and sunshine, rainfall probability and amount, and waves and swell](preview.png)

## Features in v1.2.0

- Current modelled temperature, feels-like temperature, weather condition,
  humidity, surface pressure and wind.
- Fourteen full local-calendar days, with expandable two-hour forecast details.
- Independently collapsible temperature, wind/gust and precipitation charts,
  daily weather symbols, sunshine hours and explanatory hover tooltips.
- Optional 14-day ocean-wave chart, swell, wave period and direction, sea temperature, and marine values in two-hour rows near the coast.
- Reorder forecast sections using drag and drop or the keyboard; set visibility and initial expansion independently.
- Search for places, switch between saved locations and remove inactive ones.
  The active location is shared with Omarchy's built-in weather widget.
- System, English and German language; metric/US imperial presets and
  independent temperature, wind, precipitation and pressure units.
- Location-aware forecast timezone, 12/24-hour clock, automatic refresh
  toggle and interval, configurable initial chart expansion.
- Native theme styling, keyboard navigation and offline fallback to the last
  valid forecast for the same location.

## Requirements

- Omarchy with shell plugin support (locally tested on **4.6.0-1**).
- Python 3.9 or newer with the standard library, system timezone data, and the
  included Omarchy weather-location command.
- Git for installation and updates; internet access for fresh weather and search.

No additional Python packages, account, API key or root privileges are needed.

## Installation

See [GitHub Releases](https://github.com/klausleopold/omWeather/releases) for
versioned source snapshots. Install the current default branch using Omarchy's
official plugin manager:

```sh
omarchy plugin add https://github.com/klausleopold/omWeather.git --enable
```

Move the widget using the bar settings or the standard Omarchy commands.
The plugin does not disable the built-in weather widget. If you want only
omWeather, you can explicitly disable the stock widget:

```sh
omarchy plugin disable omarchy.weather
```

Update or remove omWeather:

```sh
omarchy plugin update klausleopold.omweather
omarchy plugin remove klausleopold.omweather
```

Review the source before enabling any third-party plugin. Omarchy runs plugins
as unsandboxed desktop-user code; updates follow the upstream Git repository.
Reloads may close open shell popups and discard RAM-only drafts.

Removal preserves saved locations and preferences for future reinstalls. To
restore stock weather, run `omarchy plugin enable omarchy.weather` and choose
its position. See [local development and migration](docs/development.md) for
the local Git installer and recovery instructions.

## Usage

| Action | How |
| --- | --- |
| Open / close | Click the weather widget; Escape or outside click closes |
| Refresh weather | Middle-click the bar widget, or Refresh in settings |
| Change location | Select a saved place in the header; use the gear to search |
| Remove a saved place | ⚙ → Saved locations → Remove → Confirm removal. Switch away from the active place first. Esc cancels confirmation. |
| Expand a day or chart | Click its header, or Tab to it and press Enter/Space |
| Read a weather symbol | Hover over it for the localized description |
| Navigate the forecast | Scroll, or use Page Up/Down and Home/End |
| Change settings | Use the gear: language, units, clock, refresh and sections |
| Reorder sections | Drag the grip to another row; or Tab to the grip and use Up/Down (Home/End to move to first/last) |
| Hide or show a section | Click its switch or focus it and press Space/Enter |
| Set the initial expansion | Select Open/Collapsed in the Start column |
| Reset sections | Restore defaults; other preferences remain unchanged |

Settings and up to 30 saved places persist across shell restarts. Changing the
selected place also updates the built-in Omarchy weather location. Units are
converted for display without fetching new data; the cache stays metric.

### Forecast views

![Wind speed and gusts chart](docs/screenshots/wind.png)

![Precipitation amount and probability chart](docs/screenshots/precipitation.png)

![Expanded two-hour forecast](docs/screenshots/daily-details.png)

![Coastal wave chart with direction, period and estimated wave power](docs/screenshots/waves.png)

![Customizable forecast section settings](docs/screenshots/sections.png)

![Saved locations with keyboard focus on the removal confirmation (German, sample places)](docs/screenshots/saved-locations.png)

The cover is a promotional collage, not a single popup. It pairs an original
sunset illustration with the plugin's temperature, precipitation and wave
charts rendered in Quickshell with a dark palette and sample data. The
screenshots below the cover show individual views and controls. Values are
illustrative, not a current forecast.

## How to interpret the data

| Display | Meaning |
| --- | --- |
| Temperature curve | Daily minimum and maximum for the full local day |
| Wind chart | Daily maximum wind speed and maximum gust speed at 10 m |
| Rain bars | Total daily precipitation |
| Rain probability line | Highest hourly probability that day, not the probability of any rain over the entire day |
| Sunshine strip | Modelled sunshine relative to daylight duration; full yellow means sunshine throughout daylight, not 24 hours |
| Two-hour rows | Temperature, condition and wind at the shown time; precipitation accumulated over the preceding two hours; probability at the shown hour |

The first available 00:00 row has no two-hour precipitation total when
the previous hour is absent. Missing values are shown as a dash or chart gap,
not zero; forecasts beyond a week are increasingly uncertain. Current
conditions are model data, not live station observations.

Marine data uses the [Open-Meteo Marine API](https://open-meteo.com/en/docs/marine-weather-api):
ECMWF WAM for 14-day significant wave heights, period and incoming direction;
Best Match for swell and sea temperature, which may be available over a shorter
horizon. The chart shows daily maximum wave and swell heights, with period and
direction and estimated deep-water wave power (kW/m) at the wave-height maximum.
Missing values are gaps. Wave direction
indicates where waves come **from**. The marine section is omitted if the
selected model cell is more than 20 km away or no wave forecast exists.
Disabling Waves also stops marine requests. This is modelled offshore data,
not a beach-specific surf forecast or a navigational aid.

## Weather sources, privacy and service limits

Forecasts use [Open-Meteo](https://open-meteo.com/) with the
[`geosphere_seamless` model](https://open-meteo.com/en/docs/geosphere-austria-api):
[GeoSphere Austria](https://www.geosphere.at/) AROME for approximately the first
60 hours where available, then [ECMWF](https://www.ecmwf.int/) IFS. Coverage
depends on the location. Weather data attribution: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
The source is also credited in the plugin.

Weather and optional marine forecast calls send the selected coordinates to Open-Meteo. Location search
sends the entered query to Open-Meteo's geocoding endpoint. There is no IP
geolocation, analytics, advertising or account tracking in omWeather.
The provider receives normal network request information, including IP address.
Only the free noncommercial API is currently supported. Its
[terms and limits](https://open-meteo.com/en/terms) apply regardless of the
plugin's software license; commercial API use requires an appropriate service
arrangement.

The default refresh is every 15 minutes while the shell runs; choose 30/60
minutes or disable automatic refresh under settings. A fresh same-location
cache is reused for 15 minutes. On a failed request the last compatible cache
for that place is marked stale; another place's forecast is never substituted.
Marine data has an independent 15-minute cache; unavailable or failed marine
requests do not prevent the terrestrial forecast from being displayed.
See the [privacy and data handling details](docs/privacy.md).

## Development and support

- [Development, validation and recovery](docs/development.md)
- [Changelog](CHANGELOG.md)
- [Contributing](CONTRIBUTING.md)
- [Security reporting](SECURITY.md)
- [Marketplace preparation](docs/marketplace.md)
- [Local quality review and limitations](docs/quality-review.md)

Use the [issue tracker](https://github.com/klausleopold/omWeather/issues) for
general bugs and feature ideas; report security problems privately.

## Author & credits

**Klaus Leopold** — author and developer, [@klausleopold](https://github.com/klausleopold).

Weather data: Open-Meteo, GeoSphere Austria and ECMWF.
Desktop integration: Omarchy, Quickshell, Qt/QML and the system-provided
weather glyphs/font. These projects and data providers are independent of
omWeather and retain their respective licenses.

## License

omWeather is licensed under the [MIT License](LICENSE).
Copyright (c) 2026 Klaus Leopold.
Weather data and third-party technologies retain their own terms.
