#!/usr/bin/env python3
"""Local developer deployment through Omarchy's Git-based plugin commands.

A public checkout can instead be installed directly with `omarchy plugin add`.
This helper never writes shell.json. Legacy installations must be migrated
explicitly using Omarchy controls; see docs/development.md.
"""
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
    return any((entry.get("id") if isinstance(entry, dict) else entry) == plugin_id
               for section in config.get("bar", {}).get("layout", {}).values()
               for entry in section)


def references(config, plugin_id):
    return (any((entry.get("id") if isinstance(entry, dict) else entry) == plugin_id
                for entry in entries(config))
            or any(plugin_id in config.get(key, [])
                   for key in ("disabledPlugins", "cloneSourceRestores")))


def require_no_legacy(config, legacy):
    """Refuse legacy deployments before any install/update or config change."""
    if legacy.exists() or legacy.is_symlink() or references(config, LEGACY_ID):
        raise RuntimeError(
            "Legacy omWeather installation or configuration detected; "
            "follow the manual migration in docs/development.md first"
        )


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
    require_no_legacy(initial_config, legacy)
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
    # Only read configuration. All layout changes go through the shell owner.
    current = json.loads(config_path.read_bytes())
    require_no_legacy(current, legacy)
    fresh = not upgrading and not references(current, PLUGIN_ID)
    if fresh:
        # put is idempotent: it leaves an already placed widget where it is.
        print(run("omarchy", "bar", "put", PLUGIN_ID))
    expected = fresh or (has_bar_entry(current, PLUGIN_ID)
                         and PLUGIN_ID not in current.get("disabledPlugins", []))
    # No rollback writes: a backup is for inspection, not automatic restoration.
    run("omarchy", "restart", "shell")
    wait_for_registry(PLUGIN_ID, expected)
    print(f"Installed {PLUGIN_ID} at {revision}; backup: {backup}")


if __name__ == "__main__":
    try:
        deploy()
    except subprocess.CalledProcessError as exc:
        raise SystemExit(exc.stderr or str(exc)) from exc
