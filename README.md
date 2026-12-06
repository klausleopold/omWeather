# omWeather

Native Omarchy/Quickshell bar plugin. Current modelled weather, 14 daily
summaries starting today, independently expandable two-hour forecasts.
Temperature and condition are instantaneous at the displayed hour; precipitation
is the preceding two-hour accumulation (the first 00:00 entry shows no rain
value because the preceding hour is unavailable). Daily min/max and rain use the full local calendar day, not sampled
two-hour values. Forecasts beyond a week are substantially less certain.

## Sources and attribution

[GeoSphere Austria](https://www.geosphere.at/de) AROME via
[Open-Meteo](https://open-meteo.com/en/docs/geosphere-austria-api), model
`geosphere_seamless`: AROME first ~60h, ECMWF IFS afterwards. Data: CC BY 4.0.
The current conditions are model data, not live station observations.
No account, key, paid service or IP geolocation required. Open-Meteo's free
noncommercial endpoint and terms apply. Outside the AROME domain, do not assume
AROME coverage. The selected location determines the forecast timezone; metric units are the default.

## Install / update / remove

Requires Omarchy with shell plugin support (tested on Omarchy 4.6.0) and Python 3
with the standard library and system timezone data. No additional Python packages.
Review the source before enabling any third-party plugin.

Once the repository is published, the standard Omarchy commands are:

```sh
omarchy plugin add <public-repository-git-url> --enable
omarchy plugin update klausleopold.omweather
omarchy plugin remove klausleopold.omweather
```

The public URL is not available yet. From a committed local developer checkout,
the same Git-managed installation is available via `python3 install.py`.
This helper uses the official add/update commands with a local Git URL,
only deploys committed source, and refuses to overwrite local changes in the
installed checkout or to change its origin. It installs into
`~/.config/omarchy/plugins/klausleopold.omweather`.

For an existing development installation under the old ID `klaus.omweather`,
run the local helper once. It backs up shell.json, changes only the old ID
references (including the exact bar slot and its settings), and archives the
old installation outside the watched plugin directory. Forecast preferences,
saved places, shared location and cache are unchanged. If both IDs are already
configured it refuses to guess which one to keep.
Fresh installs do not disable the built-in weather widget; you can optionally
remove it from the bar with `omarchy plugin disable omarchy.weather`.
Plugin reloads or restarts may close open popups and lose RAM-only drafts.

Removal leaves the forecast cache and preferences in the user state directory
so reinstalling retains your settings. If you want to restore stock weather,
use `omarchy plugin enable omarchy.weather` with your preferred placement.
The location is shared with Omarchy; do not delete it when removing omWeather.

Click bar weather to open; click a day to expand; Tab + Enter/Space also works;
Escape/outside click closes. Middle click refreshes. Gear: location search,
manual refresh, automatic-refresh toggle. Location is shared with the stock
Omarchy weather setting. Requests are fixed HTTPS, bounded to 1 MB / 15s.
Automatic refresh every 15 minutes (disable via gear); last successful data
is cached and marked stale if refresh fails. No IP location lookup is used.

State: `~/.local/state/omweather/`; shared location:
`~/.local/state/omarchy/settings/weather.json`. Backend errors do not erase data.

The header dropdown switches between saved places. Add a place using the gear's
city search and select a result; the previous place stays in the list. Places
and the selected location survive shell restarts. Up to 30 places are retained,
deduplicated by coordinates; the automatic-refresh toggle preserves the list.
Switching also updates the shared Omarchy weather location. If loading a newly
selected place fails, the old place's weather is cleared rather than relabelled.

## Verification / recovery

`python3 -B -m unittest discover -s tests -v`

`omarchy plugin validate .`

`OMARCHY_PATH=/usr/share/omarchy omarchy-shell shell summon klausleopold.omweather`

Check popup, day expansion, scroll to day 14, Escape and reopen; inspect user
journal for plugin errors. The local helper saves timestamped backups under
`$XDG_STATE_HOME/omweather/backups` (default `~/.local/state/omweather/backups`).
To revert a migration, restore the archived legacy plugin and reverse only its
ID change in the bar entry using the backup as a reference. Source lives
here, not in the installed copy. Never edit `/usr/share/omarchy`.

Precipitation probability: daily maximum in the summary; hourly probability at
the displayed time in expanded rows (not a computed two-hour event probability).
Missing/out-of-range probabilities display as —, not 0%.

The scrollable forecast starts with a temperature line chart, then the wind and rain
charts, followed by the expandable day list. The temperature chart plots the full-day maximum (accent) and minimum (foreground) for all
14 days, including today, with date and °C axes. Missing values leave gaps.
It uses existing forecast data and makes no additional network requests.
`OMARCHY_PATH=/usr/share/omarchy omarchy-shell klausleopold.omweather temperature`
opens the panel at the chart.

Temperature points show rounded °C labels directly above maxima and below
minima; hover shows only weekday and date. A second chart
below combines the original daily precipitation amount (bars, left mm axis)
with the daily maximum hourly precipitation probability (line, right % axis).
Labels and hover use the same daily source fields as the forecast rows.
The percentage is not a probability of any rain over the whole day; no amount
is multiplied by a probability. Missing fields leave gaps, genuine zeros remain.
`omarchy-shell klausleopold.omweather precipitation` opens at the rain chart.

Hover over a weather symbol in the bar, current conditions, charts or daily/hourly
forecast to see its description in the selected language. Below the
date axis, a grey-to-yellow strip shows `sunshine_duration / daylight_duration`
(clamped to 0–1), with sunshine hours beneath each day. Full yellow means
sunshine throughout daylight, not 24 hours. Missing data has an unfilled swatch
and no hours value; zero sunshine is a genuine grey swatch with 0.0 h. Sunshine
hours are modelled, like the temperature forecasts.

All three charts expand/collapse via their heading (mouse or Tab + Enter/Space).
They start expanded and retain their state when closing/reopening the popup.
The wind chart uses full-day `wind_speed_10m_max` and `wind_gusts_10m_max`
from the same GeoSphere seamless response, in km/h; missing gusts leave gaps.
Böen/gusts are accent-colored, wind speed uses the foreground color.
`omarchy-shell klausleopold.omweather wind` opens at the wind chart.

## Display settings (development branch)

The gear offers system/English/German language, metric/imperial presets or
individually selected units, 12/24-hour time, refresh intervals and initial
chart expansion. Temperature, wind, precipitation and surface pressure
are converted at display time; forecast cache values remain metric.
The forecast requests the selected location's timezone automatically.
Author: Klaus Leopold (GitHub: @klausleopold).
