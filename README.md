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
AROME coverage. Timezone: Europe/Vienna; metric units.

## Install / update

`python3 install.py`

Validates, backs up shell.json outside watched directories, installs to
`~/.config/omarchy/plugins/klaus.omweather`, and replaces the stock weather
widget in its existing bar position. Other widgets are preserved. Updates
restart the shell to invalidate compiled QML (RAM-only drafts can be lost).
No packaged files are edited. Runtime dependencies: Python 3 stdlib, Omarchy.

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

`OMARCHY_PATH=/usr/share/omarchy omarchy-shell shell summon klaus.omweather`

Check popup, day expansion, scroll to day 14, Escape and reopen; inspect user
journal for plugin errors. To revert, disable `klaus.omweather` and enable
`omarchy.weather` at the original section/index from the backup. Source lives
here, not in the installed copy. Never edit `/usr/share/omarchy`.

Precipitation probability: daily maximum in the summary; hourly probability at
the displayed time in expanded rows (not a computed two-hour event probability).
Missing/out-of-range probabilities display as —, not 0%.

The scrollable forecast starts with a temperature line chart, then the wind and rain
charts, followed by the expandable day list. The temperature chart plots the full-day maximum (accent) and minimum (foreground) for all
14 days, including today, with date and °C axes. Missing values leave gaps.
It uses existing forecast data and makes no additional network requests.
`OMARCHY_PATH=/usr/share/omarchy omarchy-shell klaus.omweather temperature`
opens the panel at the chart.

Temperature points show rounded °C labels directly above maxima and below
minima; hover shows only weekday and date. A second chart
below combines the original daily precipitation amount (bars, left mm axis)
with the daily maximum hourly precipitation probability (line, right % axis).
Labels and hover use the same daily source fields as the forecast rows.
The percentage is not a probability of any rain over the whole day; no amount
is multiplied by a probability. Missing fields leave gaps, genuine zeros remain.
`omarchy-shell klaus.omweather precipitation` opens at the rain chart.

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
`omarchy-shell klaus.omweather wind` opens at the wind chart.

## Display settings (development branch)

The gear offers system/English/German language, metric/imperial presets or
individually selected units, 12/24-hour time, refresh intervals and initial
chart expansion. Temperature, wind, precipitation and surface pressure
are converted at display time; forecast cache values remain metric.
The forecast requests the selected location's timezone automatically.
Author: Klaus Leopold (GitHub: @klausleopold).
