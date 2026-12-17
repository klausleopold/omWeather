#!/usr/bin/env python3
"""Bounded read-only weather requests; location shared with Omarchy's weather UI."""
import datetime as dt
import json
import math
import fcntl
from contextlib import contextmanager
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import urllib.parse
import urllib.request
from zoneinfo import ZoneInfo

STATE = Path(os.environ.get("XDG_STATE_HOME", str(Path.home() / ".local/state")))
CACHE = STATE / "omweather/cache.json"
PREFS = STATE / "omweather/preferences.json"
LOCATION = STATE / "omarchy/settings/weather.json"
CACHE_SCHEMA = 7
MARINE_CACHE = STATE / "omweather/marine.json"
SECTION_IDS = ("temperature", "wind", "rain", "forecast", "waves")


@contextmanager
def state_lock(path):
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.with_suffix(".lock").open("a") as stream:
        fcntl.flock(stream, fcntl.LOCK_EX)
        yield


def read(path, fallback):
    try:
        return json.loads(path.read_text())
    except (OSError, ValueError):
        return fallback


def save(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent, delete=False) as stream:
        temp = Path(stream.name)
        try:
            json.dump(value, stream, ensure_ascii=False, allow_nan=False)
            stream.flush()
            temp.replace(path)
        finally:
            temp.unlink(missing_ok=True)


def request(host, path, params):
    url = "https://" + host + path + "?" + urllib.parse.urlencode(params)
    req = urllib.request.Request(url, headers={"User-Agent": "omWeather/1.0 (personal desktop weather)"})
    with urllib.request.urlopen(req, timeout=15) as response:
        raw = response.read(1_000_001)
    if len(raw) > 1_000_000:
        raise ValueError("response too large")
    return json.loads(raw)


def number(value):
    return value if isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(value) else None


def nonnegative(value):
    value = number(value)
    return value if value is not None and value >= 0 else None


def probability(value):
    value = number(value)
    return value if value is not None and 0 <= value <= 100 else None


def probability_at(series, index):
    return probability(series[index]) if isinstance(series, list) and index < len(series) else None


def normalize(data, location):
    daily, hourly = data["daily"], data["hourly"]
    timezone = data.get("timezone", "Europe/Vienna")
    zone = ZoneInfo(timezone)
    if len(daily["time"]) != 14 or not 300 <= len(hourly["time"]) <= 350:
        raise ValueError("incomplete forecast")
    dates = [dt.date.fromisoformat(x) for x in daily["time"]]
    if any(b-a != dt.timedelta(days=1) for a,b in zip(dates, dates[1:])):
        raise ValueError("nonconsecutive forecast days")
    days = []
    for i, date in enumerate(daily["time"]):
        dt.date.fromisoformat(date)
        day = {"date": date}
        for field, source in [("code", "weather_code"), ("min", "temperature_2m_min"), ("max", "temperature_2m_max"), ("rain", "precipitation_sum"), ("wind", "wind_speed_10m_max")]:
            day[field] = (nonnegative if field in ("rain","wind") else number)(daily[source][i])
        gusts = daily.get("wind_gusts_10m_max", [])
        gust = number(gusts[i]) if i < len(gusts) else None
        day["gusts"] = gust if gust is not None and gust >= 0 else None
        day["probability"] = probability_at(daily.get("precipitation_probability_max"), i)
        sunshine_values = daily.get("sunshine_duration", [])
        daylight_values = daily.get("daylight_duration", [])
        sunshine = number(sunshine_values[i]) if i < len(sunshine_values) else None
        daylight = number(daylight_values[i]) if i < len(daylight_values) else None
        sunshine = sunshine if sunshine is not None and sunshine >= 0 else None
        daylight = daylight if daylight is not None and daylight > 0 else None
        day["sunshineHours"] = sunshine / 3600 if sunshine is not None else None
        day["sunshineFraction"] = min(1, sunshine / daylight) if sunshine is not None and daylight is not None else None
        rows = []
        for j, time in enumerate(hourly["time"]):
            if time[:10] != date or int(time[11:13]) % 2:
                continue
            # Accumulations are end-of-interval values. The 02:00 bin covers
            # 00–02, summing 01:00 + 02:00; never borrow tomorrow's rain.
            indexes = [j - 1, j] if j > 0 else []
            amounts = [nonnegative(hourly["precipitation"][k]) for k in indexes]
            rows.append({"time": time[11:16], "temp": number(hourly["temperature_2m"][j]),
                         "code": number(hourly["weather_code"][j]), "wind": nonnegative(hourly["wind_speed_10m"][j]),
                         "probability": probability_at(hourly.get("precipitation_probability"), j),
                         "rain": round(sum(amounts), 2) if amounts and all(x is not None for x in amounts) else None})
        day["hours"] = rows
        days.append(day)
    current = {key: number(data["current"].get(key)) for key in ["temperature_2m", "apparent_temperature", "relative_humidity_2m", "weather_code", "is_day", "wind_speed_10m", "surface_pressure"]}
    current["relative_humidity_2m"] = probability(current["relative_humidity_2m"])
    current["wind_speed_10m"] = nonnegative(current["wind_speed_10m"])
    current["surface_pressure"] = nonnegative(current["surface_pressure"])
    current["time"] = str(data["current"]["time"])[:16]
    return {"location": str(location["name"])[:120], "current": current, "days": days,
            "updated": dt.datetime.now(zone).isoformat(timespec="minutes"), "timezone": timezone, "stale": False}


def valid_cached_report(cached, key):
    if cached.get("schema") != CACHE_SCHEMA or cached.get("key") != key:
        return None
    report = cached.get("report")
    if not isinstance(report, dict) or report.get("location") != key[2]:
        return None
    days = report.get("days")
    if not isinstance(report.get("current"), dict) or not isinstance(days, list) or len(days) != 14:
        return None
    if not isinstance(report.get("updated"), str) or not isinstance(report.get("timezone"), str):
        return None
    if any(not isinstance(day, dict) or not isinstance(day.get("date"), str)
           or not isinstance(day.get("hours"), list)
           or any(not isinstance(row, dict) or not isinstance(row.get("time"), str) for row in day["hours"])
           for day in days):
        return None
    return report


def fetch(force=False):
    with state_lock(CACHE):
        return fetch_locked(force)


def fetch_locked(force=False):
    location = read(LOCATION, {})
    location = location if isinstance(location, dict) else {}
    lat, lon = number(location.get("latitude")), number(location.get("longitude"))
    if lat is None or lon is None or not -90 <= lat <= 90 or not -180 <= lon <= 180:
        raise ValueError("location_required")
    key = [lat, lon, str(location.get("name", ""))[:120]]
    cached = read(CACHE, {})
    cached = cached if isinstance(cached, dict) else {}
    now = dt.datetime.now().timestamp()
    report = valid_cached_report(cached, key)
    timestamp = number(cached.get("timestamp"))
    if not force and report is not None and timestamp is not None and 0 <= now - timestamp < 900:
        return report
    try:
        data = request("api.open-meteo.com", "/v1/forecast", {
            "latitude": lat, "longitude": lon, "models": "geosphere_seamless",
            "current": "temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,is_day,wind_speed_10m,surface_pressure",
            "hourly": "temperature_2m,weather_code,precipitation,wind_speed_10m,precipitation_probability",
            "daily": "weather_code,temperature_2m_max,temperature_2m_min,precipitation_sum,wind_speed_10m_max,wind_gusts_10m_max,precipitation_probability_max,sunshine_duration,daylight_duration",
            "wind_speed_unit": "kmh", "forecast_days": 14, "timezone": "auto"})
        report = normalize(data, location)
        save(CACHE, {"schema": CACHE_SCHEMA, "key": key, "timestamp": now, "report": report})
        return report
    except Exception:
        if valid_cached_report(cached, key) is not None:
            return {**cached["report"], "stale": True}
        raise


def nearby_sea(data, lat, lon):
    """Reject distant water cells even when the API snaps a land coordinate."""
    a, b = number(data.get("latitude")), number(data.get("longitude"))
    if a is None or b is None or not -90 <= a <= 90 or not -180 <= b <= 180:
        return False
    dlat, dlon = math.radians(a-lat), math.radians(b-lon)
    h = math.sin(dlat/2)**2 + math.cos(math.radians(lat))*math.cos(math.radians(a))*math.sin(dlon/2)**2
    return 6371 * 2 * math.asin(math.sqrt(min(1, max(0, h)))) <= 20


def direction(value):
    v = number(value)
    return v % 360 if v is not None and 0 <= v <= 360 else None


def bounded(value, low, high):
    value = number(value)
    return value if value is not None and low <= value <= high else None


def marine_values(row):
    return {"height": bounded(row.get("wave_height"), 0, 40), "period": bounded(row.get("wave_period"), 0, 60),
            "direction": direction(row.get("wave_direction")), "swell": bounded(row.get("swell_wave_height"), 0, 40),
            "seaTemp": bounded(row.get("sea_surface_temperature"), -5, 50)}


def marine_hours(data):
    hourly = data.get("hourly", {})
    times = hourly.get("time", [])
    if not isinstance(times, list) or len(times) > 350:
        raise ValueError("invalid marine hours")
    hours = {}
    for i, time in enumerate(times):
        if not isinstance(time, str) or len(time) != 16:
            continue
        dt.datetime.fromisoformat(time)
        row = {key: values[i] for key, values in hourly.items()
               if key != "time" and isinstance(values, list) and len(values) > i}
        hours[time] = marine_values(row)
    return hours


def normalize_marine(waves, extra, lat, lon, dates):
    if not nearby_sea(waves, lat, lon):
        return None
    hours = marine_hours(waves)
    if not any(row["height"] is not None and time[:10] in dates for time, row in hours.items()):
        return None
    current = marine_values(waves.get("current", {}))
    if extra and nearby_sea(extra, lat, lon):
        supplements = marine_hours(extra)
        for time, row in hours.items():
            for field in ("swell", "seaTemp"):
                row[field] = supplements.get(time, {}).get(field)
        for field in ("swell", "seaTemp"):
            current[field] = marine_values(extra.get("current", {}))[field]
    days = []
    for date in dates:
        rows = [row for time, row in hours.items() if time[:10] == date]
        peak = max((row for row in rows if row["height"] is not None),
                   key=lambda row: row["height"], default={})
        days.append({"date": date, "height": peak.get("height"), "period": peak.get("period"),
                     "direction": peak.get("direction"),
                     "swell": max((row["swell"] for row in rows if row["swell"] is not None), default=None)})
    return {"current": current, "days": days, "hours": hours}


def attach_marine(report, prefs, force=False):
    # Independent cache and error handling: a marine outage must not invalidate weather.
    if not prefs.get("wavesVisible", True):
        return report
    try:
        return attach_marine_enabled(report, force)
    except Exception:
        return report


def attach_marine_enabled(report, force):
    loc = clean_location(read(LOCATION, {}))
    if not loc or report.get("location") != loc["name"] or not report.get("days"):
        return report
    lat, lon = loc["latitude"], loc["longitude"]
    dates = [day["date"] for day in report["days"]]
    key = [lat, lon, report["timezone"], dates[0]]
    with state_lock(MARINE_CACHE):
        cached = read(MARINE_CACHE, {})
        now = dt.datetime.now().timestamp()
        timestamp = number(cached.get("timestamp")) if isinstance(cached, dict) else None
        if not force and timestamp is not None and cached.get("key") == key and 0 <= now-timestamp < 900:
            marine = cached.get("marine")
        else:
            params = {"latitude": lat, "longitude": lon, "timezone": report["timezone"],
                      "cell_selection": "sea", "forecast_days": 14,
                      "hourly": "wave_height,wave_period,wave_direction",
                      "current": "wave_height,wave_period,wave_direction", "models": "ecmwf_wam"}
            try:
                waves = request("marine-api.open-meteo.com", "/v1/marine", params)
                marine = normalize_marine(waves, None, lat, lon, dates)
                if marine:
                    try:
                        extra = request("marine-api.open-meteo.com", "/v1/marine",
                                        {**params, "models": "best_match",
                                         "hourly": "swell_wave_height,sea_surface_temperature",
                                         "current": "swell_wave_height,sea_surface_temperature"})
                        marine = normalize_marine(waves, extra, lat, lon, dates)
                    except Exception:
                        pass
                save(MARINE_CACHE, {"key": key, "timestamp": now, "marine": marine})
            except Exception:
                return report
    if not isinstance(marine, dict) or not isinstance(marine.get("current"), dict) or not isinstance(marine.get("days"), list) or not isinstance(marine.get("hours"), dict):
        return report
    # Keep payload bounded: only attach the marine values for existing two-hour rows.
    return {**report, "marine": {"current": marine["current"], "days": marine["days"]},
            "days": [{**day, "hours": [{**row, "marine": marine["hours"].get(day["date"]+"T"+row["time"])}
                         for row in day["hours"]]} for day in report["days"]]}


def clean_location(value):
    if not isinstance(value, dict):
        return None
    lat, lon = number(value.get("latitude")), number(value.get("longitude"))
    name = str(value.get("name", "")).strip().replace("\n", " ")[:100]
    if not name or lat is None or lon is None or not -90 <= lat <= 90 or not -180 <= lon <= 180:
        return None
    return {"name": name, "latitude": lat, "longitude": lon, "value": f"{lat:.6f},{lon:.6f}"}


CHOICES = {
    "language": ("system", "en", "de"),
    "temperatureUnit": ("C", "F"),
    "windUnit": ("km/h", "m/s", "mph", "kn"),
    "rainUnit": ("mm", "in"),
    "pressureUnit": ("hPa", "inHg", "mmHg"),
    "clockFormat": ("system", "12", "24"),
    "refreshMinutes": (15, 30, 60),
    "temperatureExpanded": (True, False),
    "windExpanded": (True, False),
    "rainExpanded": (True, False),
    "forecastExpanded": (True, False),
    "wavesExpanded": (True, False),
    **{section + "Visible": (True, False) for section in SECTION_IDS},
}

def display_preferences(raw):
    result = {key: raw[key] if key in raw and type(raw[key]) is type(values[0])
              and raw[key] in values else values[0] for key, values in CHOICES.items()}
    order = raw.get("sectionOrder", [])
    clean = []
    if isinstance(order, list):
        for section in order[:30]:
            if section in SECTION_IDS and section not in clean:
                clean.append(section)
    result["sectionOrder"] = clean + [section for section in SECTION_IDS if section not in clean]
    return result


def preferences():
    raw = read(PREFS, {})
    if not isinstance(raw, dict):
        raw = {}
    current = clean_location(read(LOCATION, {}))
    locations = []
    saved = raw.get("locations", [])
    for item in ([current] if current else []) + (saved[:30] if isinstance(saved, list) else []):
        location = clean_location(item)
        if location and not any(x["value"] == location["value"] for x in locations):
            locations.append(location)
    # Keep saved ordering stable; the current place is appended only if new.
    locations.sort(key=lambda x: next((i for i, old in enumerate(saved[:30]) if isinstance(old, dict) and old.get("value") == x["value"]), 30) if isinstance(saved, list) else 30)
    return {**display_preferences(raw), "autoRefresh": raw.get("autoRefresh", True) is not False,
            "locations": locations[:30], "selectedLocation": current["value"] if current else ""}


def main(req):
    if req.get("action") in ("location", "removeLocation", "preferences"):
        with state_lock(PREFS):
            return dispatch(req)
    return dispatch(req)


def dispatch(req):
    action = req.get("action", "fetch")
    if action == "search":
        query = str(req.get("query", "")).strip()[:100]
        if len(query) < 2:
            return {"results": []}
        data = request("geocoding-api.open-meteo.com", "/v1/search", {"name": query, "count": 5, "language": req.get("language") if req.get("language") in ("en", "de") else "en", "format": "json"})
        return {"results": [{"name": str(x["name"])[:100], "region": str(x.get("admin1", x.get("country", "")))[:100],
                             "latitude": x["latitude"], "longitude": x["longitude"]} for x in data.get("results", [])[:5]]}
    if action == "removeLocation":
        prefs = preferences()
        value = req.get("value")
        remaining = [place for place in prefs["locations"] if place["value"] != value]
        if value == prefs["selectedLocation"] or len(remaining) == len(prefs["locations"]):
            return {"preferences": prefs, "error": "remove_failed"}
        try:
            save(PREFS, {**prefs, "locations": remaining})
        except OSError:
            return {"preferences": prefs, "error": "remove_failed"}
        return {"preferences": preferences()}
    if action == "location":
        lat, lon = number(req.get("latitude")), number(req.get("longitude"))
        if lat is None or lon is None or not -90 <= lat <= 90 or not -180 <= lon <= 180:
            raise ValueError("location_required")
        name = str(req.get("name", ""))[:100].replace("\n", " ")
        location = clean_location({"name": name, "latitude": lat, "longitude": lon})
        if not location:
            raise ValueError("location_required")
        prefs = preferences()
        locations = [x for x in prefs["locations"] if x["value"] != location["value"]]
        locations.append(location)
        # argv, never shell; use the stock command to keep the location shared.
        subprocess.run(["omarchy-weather-location", "--set", name, f"{lat},{lon}"], check=True, timeout=5, stdout=subprocess.DEVNULL)
        prefs.update(locations=locations[-30:], selectedLocation=location["value"])
        save(PREFS, prefs)
        try:
            return {"report": attach_marine(fetch(), prefs), "preferences": prefs}
        except Exception:
            return {"report": None, "preferences": prefs, "error": "network_error"}
    if action == "preferences":
        prefs = preferences()
        if isinstance(req.get("autoRefresh"), bool):
            prefs["autoRefresh"] = req["autoRefresh"]
        changes = req.get("display", {})
        if isinstance(changes, dict):
            prefs.update(display_preferences({**prefs, **changes}))
        save(PREFS, prefs)
        return {"preferences": prefs}
    prefs = preferences()
    try:
        return {"report": attach_marine(fetch(req.get("force") is True), prefs, req.get("force") is True), "preferences": prefs}
    except Exception as exc:
        return {"report": None, "preferences": prefs, "error": "location_required" if str(exc) == "location_required" else "network_error"}


if __name__ == "__main__":
    try:
        line = sys.stdin.readline(4097)
        if len(line) > 4096:
            raise ValueError("request too large")
        result = main(json.loads(line))
        print(json.dumps({"ok": True, **result}, ensure_ascii=False, allow_nan=False))
    except Exception as exc:
        print(json.dumps({"ok": False, "error": "location_required" if str(exc) == "location_required" else "network_error"}))
