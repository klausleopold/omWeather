#!/usr/bin/env python3
"""Local developer deployment through Omarchy's Git-based plugin commands.

A public checkout can instead be installed directly with `omarchy plugin add`.
This helper also migrates the original local plugin ID without replacing its
bar entry, discarding user data, or disabling unrelated widgets.
"""
import copy
import datetime
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import time

PLUGIN_ID = "klausleopold.omweather"
LEGACY_ID = "klaus.omweather"
SOURCE = Path(__file__).resolve().parent


def entries(config):
    for section in config.get("bar", {}).get("layout", {}).values():
        yield from section
    yield from config.get("plugins", [])


def has_bar_entry(config, plugin_id):
    return any(isinstance(entry, dict) and entry.get("id") == plugin_id
               for section in config.get("bar", {}).get("layout", {}).values()
               for entry in section)


def references(config, plugin_id):
    return (any(isinstance(entry, dict) and entry.get("id") == plugin_id
                for entry in entries(config))
            or any(plugin_id in config.get(key, [])
                   for key in ("disabledPlugins", "cloneSourceRestores")))


def migrate_config(config):
    """Replace only exact legacy ID references; preserve all entry settings."""
    if references(config, LEGACY_ID) and references(config, PLUGIN_ID):
        raise ValueError("both plugin IDs are configured; resolve the duplicate manually")
    updated = copy.deepcopy(config)
    for entry in entries(updated):
        if isinstance(entry, dict) and entry.get("id") == LEGACY_ID:
            entry["id"] = PLUGIN_ID
    for key in ("disabledPlugins", "cloneSourceRestores"):
        if key in updated:
            updated[key] = [PLUGIN_ID if item == LEGACY_ID else item for item in updated[key]]
    return updated


def atomic_config(path, expected, replacement):
    """Do not overwrite a configuration that changed since it was inspected."""
    if path.read_bytes() != expected:
        raise RuntimeError("shell.json changed during deployment; retry after reviewing the backup")
    temp = None
    try:
        with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as stream:
            temp = Path(stream.name)
            stream.write(replacement)
        shutil.copymode(path, temp)
        if path.read_bytes() != expected:
            raise RuntimeError("shell.json changed during deployment")
        temp.replace(path)
    finally:
        if temp:
            temp.unlink(missing_ok=True)


def run(*args):
    env = dict(os.environ)
    env.setdefault("OMARCHY_PATH", "/usr/share/omarchy")
    return subprocess.run(args, env=env, check=True, capture_output=True,
                          text=True, timeout=60).stdout.strip()


def wait_for_registry(plugin_id, enabled=None):
    for _ in range(40):
        try:
            run("omarchy-shell", "shell", "ping")
            records = json.loads(run("omarchy-shell", "shell", "listPlugins"))
            for record in records:
                if record["id"] == plugin_id and (enabled is None or record["enabled"] == enabled):
                    return
        except (subprocess.SubprocessError, ValueError):
            pass
        time.sleep(0.25)
    raise RuntimeError(f"shell did not discover {plugin_id} with expected enable state")


def deploy():
    home = Path.home()
    plugins = home / ".config/omarchy/plugins"
    config_path = home / ".config/omarchy/shell.json"
    target = plugins / PLUGIN_ID
    legacy = plugins / LEGACY_ID
    origin = SOURCE.as_uri()
    if run("git", "-C", str(SOURCE), "status", "--porcelain"):
        raise RuntimeError("commit local source changes before installing from Git")
    revision = run("git", "-C", str(SOURCE), "rev-parse", "HEAD")
    manifest = json.loads((SOURCE / "manifest.json").read_text())
    if manifest["id"] != PLUGIN_ID:
        raise RuntimeError("source manifest has the wrong ID")
    original = config_path.read_bytes()
    initial_config = json.loads(original)
    migrate_config(initial_config)  # Fail on an ambiguous migration before installing.
    legacy_exists = legacy.exists() or legacy.is_symlink()
    if legacy_exists:
        if legacy.is_symlink() or json.loads((legacy / "manifest.json").read_text())["id"] != LEGACY_ID:
            raise RuntimeError("legacy installation is not the expected plugin directory")
    upgrading = target.exists() or target.is_symlink()
    run("omarchy", "plugin", "validate", str(SOURCE))
    if upgrading:
        if target.is_symlink() or not (target / ".git").is_dir():
            raise RuntimeError("existing new-ID plugin is not a Git checkout; review it manually")
        if run("git", "-C", str(target), "remote", "get-url", "origin") != origin:
            raise RuntimeError("installed plugin has a different origin; use omarchy plugin update")
        if run("git", "-C", str(target), "status", "--porcelain"):
            raise RuntimeError("installed checkout has local changes; preserve them before updating")
    backup_root = Path(os.environ.get("XDG_STATE_HOME", str(home / ".local/state"))) / "omweather/backups"
    backup_root.mkdir(parents=True, exist_ok=True)
    backup = Path(tempfile.mkdtemp(prefix=datetime.datetime.now().strftime("%Y%m%d-%H%M%S-"), dir=backup_root))
    shutil.copy2(config_path, backup / "shell.json")
    print(f"Backup: {backup}", flush=True)
    print("Plugin updates/restarts can lose RAM-only drafts in other shell plugins.", flush=True)

    if upgrading:
        print(run("omarchy", "plugin", "update", PLUGIN_ID, "--yes"))
    else:
        print(run("omarchy", "plugin", "add", origin, "--yes"))
    if run("git", "-C", str(target), "rev-parse", "HEAD") != revision:
        raise RuntimeError("installed commit differs from the intended source")
    wait_for_registry(PLUGIN_ID)
    # Read the latest config after the official add/update and preserve concurrent edits.
    before = config_path.read_bytes()
    current = json.loads(before)
    migrated = migrate_config(current)
    replacement = (json.dumps(migrated, ensure_ascii=False, indent=2) + "\n").encode("utf-8")
    migrating = legacy_exists or references(current, LEGACY_ID)
    config_changed = migrated != current
    moved = False
    try:
        if config_changed:
            (backup / "shell-before-migration.json").write_bytes(before)
            atomic_config(config_path, before, replacement)
        if legacy_exists:
            legacy.rename(backup / LEGACY_ID)
            moved = True
        if not upgrading and not migrating and not references(current, PLUGIN_ID):
            # Fresh installs add our widget without disabling the built-in weather.
            print(run("omarchy", "plugin", "enable", PLUGIN_ID))
        run("omarchy", "restart", "shell")
        expected = has_bar_entry(migrated, PLUGIN_ID) and PLUGIN_ID not in migrated.get("disabledPlugins", [])
        if not upgrading and not migrating and not references(current, PLUGIN_ID):
            expected = True
        wait_for_registry(PLUGIN_ID, expected)
    except Exception:
        # Restore only the migration edits, and only if nobody edited the file since.
        if moved:
            (backup / LEGACY_ID).rename(legacy)
        if config_changed and config_path.read_bytes() == replacement:
            atomic_config(config_path, replacement, before)
        print(f"Deployment failed; inspect backup and configuration: {backup}", flush=True)
        try:
            run("omarchy", "restart", "shell")
        except subprocess.SubprocessError:
            pass
        raise
    print(f"Installed {PLUGIN_ID} at {revision}; backup: {backup}")


if __name__ == "__main__":
    try:
        deploy()
    except subprocess.CalledProcessError as exc:
        raise SystemExit(exc.stderr or str(exc)) from exc
