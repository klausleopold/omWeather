import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import install


class InstallerTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)
        self.plugins = self.home / ".config/omarchy/plugins"
        self.plugins.mkdir(parents=True)
        self.config = self.plugins.parent / "shell.json"
        self.legacy = self.plugins / install.LEGACY_ID
        self.target = self.plugins / install.PLUGIN_ID
        self.original = {"bar": {"layout": {"centerEnd": [
            {"id": "other.plugin", "custom": {"mode": 2}},
            {"id": install.PLUGIN_ID, "custom": {"mode": 3}},
            {"id": "next.plugin"}]}}, "dock": {"pinned": ["example.desktop"]}}
        self.config.write_text(json.dumps(self.original))
        self.commands = []
        self.start_patch(patch.object(install.Path, "home", return_value=self.home))
        self.start_patch(patch.dict(install.os.environ, {"XDG_STATE_HOME": str(self.home / "state")}))
        self.start_patch(patch.object(install, "run", side_effect=self.fake_run))
        self.registry = self.start_patch(patch.object(install, "wait_for_registry"))

    def start_patch(self, patcher):
        self.addCleanup(patcher.stop)
        return patcher.start()

    def fake_run(self, *args):
        self.commands.append(args)
        if args[-2:] == ("rev-parse", "HEAD"):
            return "verified-revision"
        if args[-3:] == ("remote", "get-url", "origin"):
            return install.SOURCE.as_uri()
        return ""

    def assert_no_mutating_command(self):
        self.assertTrue(all(cmd[0] == "git" for cmd in self.commands))

    def test_refuses_legacy_reference_before_any_mutation(self):
        configs = [
            {"bar": {"layout": {"left": [{"id": install.LEGACY_ID}]}}},
            {"bar": {"layout": {"left": [install.LEGACY_ID]}}},
            {"plugins": [{"id": install.LEGACY_ID}]},
            {"disabledPlugins": [install.LEGACY_ID]},
            {"cloneSourceRestores": [install.LEGACY_ID]},
            {"bar": {"layout": {"left": [{"id": install.LEGACY_ID},
                                         {"id": install.PLUGIN_ID}]}}},
        ]
        for config in configs:
            with self.subTest(config=config):
                before = json.dumps(config).encode()
                self.config.write_bytes(before)
                with self.assertRaisesRegex(RuntimeError, "Legacy"):
                    install.deploy()
                self.assertEqual(self.config.read_bytes(), before)
                self.assert_no_mutating_command()

    def test_refuses_legacy_directory_even_without_config_reference(self):
        self.legacy.mkdir()
        before = self.config.read_bytes()
        with self.assertRaisesRegex(RuntimeError, "Legacy"):
            install.deploy()
        self.assertEqual(self.config.read_bytes(), before)
        self.assertTrue(self.legacy.is_dir())
        self.assert_no_mutating_command()

    def test_refuses_broken_legacy_symlink(self):
        self.legacy.symlink_to(self.home / "absent")
        with self.assertRaisesRegex(RuntimeError, "Legacy"):
            install.deploy()
        self.assertTrue(self.legacy.is_symlink())
        self.assert_no_mutating_command()

    def test_update_preserves_slot_and_concurrent_settings_even_on_failure(self):
        (self.target / ".git").mkdir(parents=True)
        concurrent = json.loads(self.config.read_text())
        concurrent["dock"]["pinned"].append("concurrent.desktop")
        changed = json.dumps(concurrent).encode()

        def registry(*args):
            if len(args) == 2:
                self.config.write_bytes(changed)
                raise RuntimeError("simulated registry failure")

        self.registry.side_effect = registry
        with self.assertRaisesRegex(RuntimeError, "simulated registry"):
            install.deploy()
        self.assertEqual(self.config.read_bytes(), changed)
        self.assertIn(("omarchy", "plugin", "update", install.PLUGIN_ID, "--yes"), self.commands)
        self.assertNotIn(("omarchy", "bar", "put", install.PLUGIN_ID), self.commands)

    def test_update_preserves_disabled_state(self):
        self.config.write_text(json.dumps({"bar": {"layout": {"left": []}}}))
        (self.target / ".git").mkdir(parents=True)
        before = self.config.read_bytes()
        install.deploy()
        self.assertEqual(self.config.read_bytes(), before)
        self.registry.assert_called_with(install.PLUGIN_ID, False)
        self.assertNotIn(("omarchy", "bar", "put", install.PLUGIN_ID), self.commands)

    def test_fresh_install_delegates_placement_to_shell(self):
        self.config.write_text(json.dumps({"bar": {"layout": {"left": [
            {"id": "omarchy.weather"}, {"id": "other.plugin", "size": 5}]}}}))
        before = self.config.read_bytes()
        install.deploy()
        self.assertEqual(self.config.read_bytes(), before)
        self.assertIn(("omarchy", "plugin", "add", install.SOURCE.as_uri(), "--yes"), self.commands)
        self.assertIn(("omarchy", "bar", "put", install.PLUGIN_ID), self.commands)
        self.registry.assert_called_with(install.PLUGIN_ID, True)

    def test_legacy_appearing_during_install_stops_before_placement(self):
        self.config.write_text("{}")
        changed = json.dumps({"bar": {"layout": {"left": [{"id": install.LEGACY_ID}]}}}).encode()
        self.registry.side_effect = lambda *_: self.config.write_bytes(changed)
        with self.assertRaisesRegex(RuntimeError, "Legacy"):
            install.deploy()
        self.assertEqual(self.config.read_bytes(), changed)
        self.assertNotIn(("omarchy", "bar", "put", install.PLUGIN_ID), self.commands)
        self.assertNotIn(("omarchy", "restart", "shell"), self.commands)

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
