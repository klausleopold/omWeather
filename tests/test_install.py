import copy
import json
from pathlib import Path
import unittest

import install


class MigrationTests(unittest.TestCase):
    def test_preserves_slot_entry_settings_and_unrelated_config(self):
        original = {
            "bar": {"position": "bottom", "layout": {
                "left": [{"id": "omarchy.workspaces", "size": 5}],
                "centerEnd": [{"id": "other.plugin"}, {"id": install.LEGACY_ID, "custom": {"mode": 2}}, {"id": "next.plugin"}],
            }},
            "plugins": [{"id": "other.service", "settings": {"enabled": True}}],
            "disabledPlugins": ["omarchy.weather"],
            "dock": {"pinned": ["example.desktop"]},
        }
        before = copy.deepcopy(original)
        result = install.migrate_config(original)
        expected = copy.deepcopy(before)
        expected["bar"]["layout"]["centerEnd"][1]["id"] = install.PLUGIN_ID
        self.assertEqual(result, expected)
        self.assertEqual(original, before)
        self.assertEqual(install.migrate_config(result), result)

    def test_disabled_legacy_is_not_enabled(self):
        original = {"disabledPlugins": [install.LEGACY_ID, "omarchy.weather"], "bar": {"layout": {"right": []}}}
        result = install.migrate_config(original)
        self.assertEqual(result["disabledPlugins"], [install.PLUGIN_ID, "omarchy.weather"])
        self.assertFalse(install.has_bar_entry(result, install.PLUGIN_ID))

    def test_collision_fails_without_changes(self):
        original = {"bar": {"layout": {"left": [{"id": install.LEGACY_ID}], "right": [{"id": install.PLUGIN_ID}]}}}
        before = copy.deepcopy(original)
        with self.assertRaises(ValueError):
            install.migrate_config(original)
        self.assertEqual(original, before)

    def test_fresh_config_is_unchanged(self):
        original = {"bar": {"layout": {"centerEnd": [{"id": "omarchy.weather"}]}}, "plugins": []}
        self.assertEqual(install.migrate_config(original), original)

    def test_manifest_and_qml_use_same_id(self):
        root = Path(__file__).resolve().parents[1]
        manifest = json.loads((root / "manifest.json").read_text())
        self.assertEqual(manifest["id"], install.PLUGIN_ID)
        self.assertEqual(manifest["author"], "klausleopold")
        self.assertIn('moduleName: "' + install.PLUGIN_ID + '"', (root / "BarWidget.qml").read_text())
        self.assertIn('target: "' + install.PLUGIN_ID + '"', (root / "BarWidget.qml").read_text())
        self.assertTrue((root / manifest["entryPoints"]["barWidget"]).is_file())


if __name__ == "__main__":
    unittest.main()
