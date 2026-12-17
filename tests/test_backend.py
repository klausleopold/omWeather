import copy
from concurrent.futures import ThreadPoolExecutor
import time
import datetime as dt
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location("backend", Path(__file__).resolve().parents[1] / "backend.py")
b = importlib.util.module_from_spec(spec)
spec.loader.exec_module(b)


def fixture():
    start = dt.datetime(2026, 11, 2)
    days = [(start + dt.timedelta(days=i)).date().isoformat() for i in range(14)]
    hours = [(start + dt.timedelta(hours=i)).isoformat(timespec="minutes") for i in range(336)]
    return {"daily": {"time": days, "weather_code": [3]*14, "temperature_2m_min": [1]*14,
                      "temperature_2m_max": [9]*14, "precipitation_sum": [24]*14, "wind_speed_10m_max": [20]*14},
            "hourly": {"time": hours, "temperature_2m": [5]*336, "weather_code": [3]*336,
                       "precipitation": [1]*336, "wind_speed_10m": [10]*336},
            "current": {"time": "2026-11-02T06:00", "temperature_2m": 5}}


class WeatherTests(unittest.TestCase):
    def test_display_preferences_are_validated_and_persisted(self):
        with tempfile.TemporaryDirectory() as tmp:
            loc, prefs = Path(tmp)/"location.json", Path(tmp)/"prefs.json"
            with patch.object(b, "LOCATION", loc), patch.object(b, "PREFS", prefs):
                b.main({"action":"preferences", "display":{"language":"en","temperatureUnit":"F","refreshMinutes":30}})
                result = b.main({"action":"preferences", "display":{"windUnit":"kn","rainUnit":"invalid","rainExpanded":False}})
                settings = result["preferences"]
                self.assertEqual(settings["language"], "en")
                self.assertEqual(settings["temperatureUnit"], "F")
                self.assertEqual(settings["rainUnit"], "mm")
                self.assertEqual(settings["refreshMinutes"], 30)
                self.assertFalse(settings["rainExpanded"])
                self.assertEqual(b.preferences()["windUnit"], "kn")

    def test_section_preferences_migrate_and_validate(self):
        prefs = b.display_preferences({"sectionOrder": ["waves", "rain", "waves", {}, "unknown"], "rainExpanded": False, "windVisible": False})
        self.assertEqual(prefs["sectionOrder"], ["waves", "rain", "temperature", "wind", "forecast"])
        self.assertFalse(prefs["rainExpanded"])
        self.assertFalse(prefs["windVisible"])
        self.assertTrue(prefs["wavesVisible"])

    def test_section_order_and_visibility_persist(self):
        with tempfile.TemporaryDirectory() as tmp:
            with patch.object(b, "PREFS", Path(tmp)/"prefs"), patch.object(b, "LOCATION", Path(tmp)/"location"):
                b.main({"action":"preferences","display":{"sectionOrder":["waves","forecast","rain","wind","temperature"],"wavesVisible":False,"forecastExpanded":False}})
                b.main({"action":"preferences","display":{"temperatureUnit":"F"}})
                prefs = b.preferences()
                self.assertEqual(prefs["sectionOrder"][0], "waves")
                self.assertFalse(prefs["wavesVisible"])
                self.assertFalse(prefs["forecastExpanded"])
                with patch.object(b, "request") as request:
                    report = b.normalize(fixture(), {"name":"Wien"})
                    self.assertIs(b.attach_marine(report, prefs), report)
                    request.assert_not_called()

    def test_marine_matches_nearby_grid_and_peak_hour(self):
        wave = {"latitude":45.1, "longitude":13.6, "current":{"wave_height":0},
                "hourly":{"time":["2026-11-02T00:00","2026-11-02T02:00"],
                          "wave_height":[0,1.2],"wave_period":[3,7],"wave_direction":[10,270]}}
        extra = {"latitude":45.1, "longitude":13.6, "current":{"sea_surface_temperature":16},
                 "hourly":{"time":["2026-11-02T00:00","2026-11-02T02:00"], "swell_wave_height":[None,0.4]}}
        self.assertIsNone(b.normalize_marine(wave, extra, 48.2, 16.3, ["2026-11-02"]))
        report = b.normalize_marine(wave, extra, 45.08, 13.64, ["2026-11-02","2026-11-03"])
        self.assertEqual(report["current"]["height"], 0)
        self.assertEqual(report["current"]["seaTemp"], 16)
        self.assertEqual(report["days"][0], {"date":"2026-11-02","height":1.2,"period":7,"direction":270,"swell":0.4})
        self.assertIsNone(report["days"][1]["height"])
        self.assertIsNone(report["hours"]["2026-11-02T00:00"]["swell"])
        wave["hourly"]["wave_height"] = [None,None]
        self.assertIsNone(b.normalize_marine(wave, extra, 45.08, 13.64, ["2026-11-02"]))

    def test_location_timezone(self):
        data = fixture()
        data["timezone"] = "America/New_York"
        result = b.normalize(data, {"name":"New York"})
        self.assertEqual(result["timezone"], "America/New_York")
        self.assertIn(dt.datetime.fromisoformat(result["updated"]).utcoffset(), (dt.timedelta(hours=-4), dt.timedelta(hours=-5)))

    def test_days_and_bins(self):
        r = b.normalize(fixture(), {"name": "<img src=https://example.invalid/x>"})
        self.assertEqual(len(r["days"]), 14)
        self.assertEqual(len(r["days"][0]["hours"]), 12)
        self.assertEqual(r["days"][0]["hours"][1]["time"], "02:00")
        self.assertEqual(r["days"][0]["hours"][1]["rain"], 2)
        self.assertIsNone(r["days"][0]["hours"][0]["rain"])
        self.assertEqual(r["days"][1]["hours"][0]["rain"], 2)
        self.assertEqual(r["days"][0]["rain"], 24)
        self.assertIsNone(r["current"]["weather_code"])
        self.assertTrue(r["location"].startswith("<img"))  # QML must render this literally.

    def test_null_is_not_zero(self):
        d = fixture()
        d["hourly"]["precipitation"][1] = None
        d["daily"]["temperature_2m_max"][0] = None
        r = b.normalize(d, {"name": "Wien"})
        self.assertIsNone(r["days"][0]["hours"][1]["rain"])
        self.assertIsNone(r["days"][0]["max"])

    def test_probabilities_are_not_summed(self):
        d = fixture()
        d["daily"]["precipitation_probability_max"] = [75] * 14
        d["hourly"]["precipitation_probability"] = [30] * 336
        d["hourly"]["precipitation_probability"][2] = 60
        r = b.normalize(d, {"name": "Wien"})
        self.assertEqual(r["days"][0]["probability"], 75)
        self.assertEqual(r["days"][0]["hours"][1]["probability"], 60)
        d["hourly"]["precipitation_probability"][2] = 101
        self.assertIsNone(b.normalize(d, {"name": "Wien"})["days"][0]["hours"][1]["probability"])
        self.assertIsNone(b.normalize(fixture(), {"name": "Wien"})["days"][0]["probability"])

    def test_daily_gusts_preserve_zero_and_missing(self):
        d = fixture()
        d["daily"]["wind_gusts_10m_max"] = [42, 0, None, -1, float("nan")]
        result = b.normalize(d, {"name": "Wien"})
        self.assertEqual(result["days"][0]["gusts"], 42)
        self.assertEqual(result["days"][0]["wind"], 20)
        self.assertEqual(result["days"][1]["gusts"], 0)
        for index in (2, 3, 4, 5):
            self.assertIsNone(result["days"][index]["gusts"])
        self.assertIsNone(b.normalize(fixture(), {"name": "Wien"})["days"][0]["gusts"])

    def test_partial_response_rejected(self):
        d = fixture()
        d["daily"]["time"] = d["daily"]["time"][:3]
        with self.assertRaises(ValueError):
            b.normalize(d, {"name": "Wien"})

    def test_sunshine_fraction_uses_daylight_not_24_hours(self):
        d = fixture()
        d["daily"]["sunshine_duration"] = [5 * 3600, 0, 10 * 3600, None, -1] + [3600] * 9
        d["daily"]["daylight_duration"] = [10 * 3600] * 14
        r = b.normalize(d, {"name": "Wien"})
        self.assertEqual(r["days"][0]["sunshineHours"], 5)
        self.assertEqual(r["days"][0]["sunshineFraction"], 0.5)
        self.assertEqual(r["days"][1]["sunshineFraction"], 0)
        self.assertEqual(r["days"][2]["sunshineFraction"], 1)
        self.assertIsNone(r["days"][3]["sunshineFraction"])
        self.assertIsNone(r["days"][4]["sunshineHours"])
        d["daily"]["daylight_duration"][0] = 0
        self.assertIsNone(b.normalize(d, {"name": "Wien"})["days"][0]["sunshineFraction"])
        self.assertIsNone(b.normalize(fixture(), {"name": "Wien"})["days"][0]["sunshineHours"])

    def test_failure_keeps_matching_cache_only(self):
        with tempfile.TemporaryDirectory() as tmp:
            loc, cache = Path(tmp)/"location.json", Path(tmp)/"cache.json"
            b.save(loc, {"name": "Wien", "latitude": 48, "longitude": 16})
            b.save(cache, {"schema": b.CACHE_SCHEMA, "key": [48,16,"Wien"], "timestamp": 0, "report": b.normalize(fixture(), {"name":"Wien"})})
            with patch.object(b, "LOCATION", loc), patch.object(b, "CACHE", cache), patch.object(b, "request", side_effect=OSError):
                self.assertTrue(b.fetch()["stale"])
                b.save(loc, {"name": "Graz", "latitude": 47, "longitude": 15})
                with self.assertRaises(OSError):
                    b.fetch()

    def test_invalid_cache_recovers(self):
        with tempfile.TemporaryDirectory() as tmp:
            loc, cache = Path(tmp)/"location", Path(tmp)/"cache"
            b.save(loc, {"name":"Wien","latitude":48,"longitude":16})
            with patch.object(b,"LOCATION",loc), patch.object(b,"CACHE",cache), patch.object(b,"request",return_value=fixture()) as remote:
                for timestamp in ("bad", 99999999999, 0):
                    b.save(cache, {"schema":7,"key":[48,16,"Wien"],"timestamp":timestamp,"report":None})
                    self.assertEqual(len(b.fetch()["days"]),14)
                self.assertEqual(remote.call_count,3)
                b.fetch()
                self.assertEqual(remote.call_count,3)

    def test_invalid_cache_not_used_offline(self):
        with tempfile.TemporaryDirectory() as tmp:
            loc, cache = Path(tmp)/"location", Path(tmp)/"cache"
            b.save(loc, {"name":"Wien","latitude":48,"longitude":16})
            b.save(cache, {"schema":6,"key":[48,16,"Wien"],"timestamp":0,"report":{}})
            with patch.object(b,"LOCATION",loc), patch.object(b,"CACHE",cache), patch.object(b,"request",side_effect=OSError):
                with self.assertRaises(OSError):
                    b.fetch()

    def test_invalid_numeric_weather_values(self):
        d = fixture()
        d["daily"]["precipitation_sum"][0] = -1
        d["hourly"]["wind_speed_10m"][0] = -1
        d["current"]["relative_humidity_2m"] = 101
        report = b.normalize(d, {"name":"Wien"})
        self.assertIsNone(report["days"][0]["rain"])
        self.assertIsNone(report["days"][0]["hours"][0]["wind"])
        self.assertIsNone(report["current"]["relative_humidity_2m"])

    def test_duplicate_date_rejected(self):
        d = fixture()
        d["daily"]["time"][1] = d["daily"]["time"][0]
        with self.assertRaises(ValueError):
            b.normalize(d, {"name":"Wien"})

    def test_parallel_refreshes_share_one_fresh_cache(self):
        with tempfile.TemporaryDirectory() as tmp:
            loc, cache = Path(tmp)/"location", Path(tmp)/"cache"
            b.save(loc, {"name":"Test City","latitude":48,"longitude":16})
            def remote(*args, **kwargs):
                time.sleep(0.02)
                return fixture()
            with patch.object(b,"LOCATION",loc), patch.object(b,"CACHE",cache), patch.object(b,"request",side_effect=remote) as request:
                with ThreadPoolExecutor(max_workers=6) as pool:
                    reports = list(pool.map(lambda _: b.fetch(), range(6)))
                self.assertEqual(request.call_count, 1)
                self.assertTrue(all(report == reports[0] for report in reports))

    def test_parallel_preference_updates_preserve_independent_fields(self):
        with tempfile.TemporaryDirectory() as tmp:
            loc, prefs = Path(tmp)/"location", Path(tmp)/"prefs"
            changes = {"language":"de","temperatureUnit":"F","windUnit":"kn",
                       "rainUnit":"in","pressureUnit":"inHg","refreshMinutes":60}
            with patch.object(b,"LOCATION",loc), patch.object(b,"PREFS",prefs):
                with ThreadPoolExecutor(max_workers=6) as pool:
                    list(pool.map(lambda pair: b.main({"action":"preferences","display":dict([pair])}), changes.items()))
                result = b.preferences()
                for key,value in changes.items():
                    self.assertEqual(result[key], value)

    def test_plain_text_components(self):
        root = Path(__file__).resolve().parents[1]
        self.assertIn("textFormat: Text.PlainText", (root/"Label.qml").read_text())
        self.assertNotIn("tooltipText: modelData", (root/"BarWidget.qml").read_text())

    def test_remove_saved_location_is_local_and_persistent(self):
        with tempfile.TemporaryDirectory() as tmp:
            loc, prefs = Path(tmp)/"location", Path(tmp)/"prefs"
            places = [b.clean_location({"name": "Same", "latitude": i, "longitude": 15})
                      for i in range(3)]
            b.save(loc, places[0])
            b.save(prefs, {"locations": places, "autoRefresh": False, "language": "de"})
            with patch.object(b, "LOCATION", loc), patch.object(b, "PREFS", prefs), \
                    patch.object(b.subprocess, "run") as switch, patch.object(b, "fetch") as fetch:
                result = b.main({"action": "removeLocation", "value": places[1]["value"]})
                fetch.assert_not_called()
                switch.assert_not_called()
                self.assertEqual(result["preferences"], b.preferences())
                self.assertEqual(b.preferences()["locations"], [places[0], places[2]])
                self.assertEqual(b.preferences()["selectedLocation"], places[0]["value"])
                self.assertEqual(b.read(loc, {}), places[0])
                self.assertFalse(b.preferences()["autoRefresh"])
                self.assertEqual(b.preferences()["language"], "de")

    def test_remove_rechecks_current_location_and_rejects_stale_requests(self):
        with tempfile.TemporaryDirectory() as tmp:
            loc, prefs = Path(tmp)/"location", Path(tmp)/"prefs"
            current = b.clean_location({"name": "City", "latitude": 48, "longitude": 16})
            b.save(loc, current)
            b.save(prefs, {"locations": [current], "selectedLocation": "old"})
            with patch.object(b, "LOCATION", loc), patch.object(b, "PREFS", prefs), \
                    patch.object(b, "save") as save, patch.object(b, "fetch") as fetch:
                for value in [current["value"], "old", None]:
                    reply = b.main({"action": "removeLocation", "value": value})
                    self.assertEqual(reply["error"], "remove_failed")
                    self.assertEqual(reply["preferences"]["locations"], [current])
                save.assert_not_called()
                fetch.assert_not_called()

    def test_saved_places_survive_switch_and_preferences(self):
        with tempfile.TemporaryDirectory() as tmp:
            loc, prefs = Path(tmp)/"location.json", Path(tmp)/"prefs.json"
            b.save(loc, {"name": "Wien", "latitude": 48, "longitude": 16})
            b.save(prefs, {"autoRefresh": False})
            def switch(argv, **kwargs):
                lat, lon = map(float, argv[-1].split(","))
                b.save(loc, {"name": argv[2], "latitude": lat, "longitude": lon})
            with patch.object(b, "LOCATION", loc), patch.object(b, "PREFS", prefs), patch.object(b.subprocess, "run", side_effect=switch), patch.object(b, "fetch", return_value={"location": "Graz"}):
                response = b.main({"action": "location", "name": "Graz", "latitude": 47, "longitude": 15})
                self.assertEqual([x["name"] for x in response["preferences"]["locations"]], ["Wien", "Graz"])
                self.assertFalse(response["preferences"]["autoRefresh"])
                b.main({"action": "location", "name": "Wien", "latitude": 48.0, "longitude": 16.0})
                response = b.main({"action": "preferences", "autoRefresh": True})
                self.assertEqual(len(response["preferences"]["locations"]), 2)
                self.assertEqual(response["preferences"]["selectedLocation"], "48.000000,16.000000")
                self.assertTrue(b.preferences()["autoRefresh"])

    def test_offline_switch_preserves_places_but_not_wrong_weather(self):
        with tempfile.TemporaryDirectory() as tmp:
            loc, prefs = Path(tmp)/"location.json", Path(tmp)/"prefs.json"
            b.save(loc, {"name": "Wien", "latitude": 48, "longitude": 16})
            with patch.object(b, "LOCATION", loc), patch.object(b, "PREFS", prefs), patch.object(b.subprocess, "run"), patch.object(b, "fetch", side_effect=OSError):
                response = b.main({"action": "location", "name": "<img src=x>", "latitude": 47, "longitude": 15})
                self.assertIsNone(response["report"])
                self.assertEqual(response["error"], "network_error")
                self.assertEqual(len(b.read(prefs, {})["locations"]), 2)

    def test_invalid_places_are_rejected(self):
        self.assertIsNone(b.clean_location({"name": "Bad", "latitude": 100, "longitude": 0}))
        self.assertIsNone(b.clean_location({"name": "", "latitude": 48, "longitude": 16}))


if __name__ == "__main__":
    unittest.main()
