#!/usr/bin/env python3
"""Install the user plugin without replacing unrelated shell configuration."""
import datetime
import json
import os
from pathlib import Path
import shutil
import subprocess
import time

source = Path(__file__).resolve().parent
home = Path.home()
env = dict(os.environ, OMARCHY_PATH="/usr/share/omarchy")
plugin_id = "klaus.omweather"
target = home / ".config/omarchy/plugins" / plugin_id
config = home / ".config/omarchy/shell.json"
backup = home / ".local/state/omweather/backups" / datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
backup.mkdir(parents=True)
shutil.copy2(config, backup / "shell.json")
layout = json.loads(config.read_text()).get("bar", {}).get("layout", {})
position = next(((section, i) for section, items in layout.items() for i, item in enumerate(items) if item.get("id") in (plugin_id, "omarchy.weather")), ("centerEnd", 0))
update = target.exists()
if update:
    shutil.copytree(target, backup / plugin_id)


def run(*args):
    return subprocess.run(args, env=env, check=True, capture_output=True, text=True, timeout=45).stdout


run("omarchy", "plugin", "validate", str(source))
target.mkdir(parents=True, exist_ok=True)
for name in ("manifest.json", "BarWidget.qml", "Label.qml", "WeatherSymbol.qml", "TemperatureChart.qml", "RainChart.qml", "WindChart.qml", "ChartHeader.qml", "backend.py", "LocalStrings.qml", "Display.js"):
    shutil.copy2(source / name, target / name)
shutil.copytree(source / "i18n", target / "i18n", dirs_exist_ok=True)
if update:
    print("Restarting the shell: RAM-only drafts in other shell plugins may be lost.")
    run("omarchy", "restart", "shell")
for _ in range(30):
    try:
        run("omarchy-shell", "shell", "ping")
        break
    except subprocess.SubprocessError:
        time.sleep(0.3)
else:
    raise RuntimeError("shell not ready")
for _ in range(30):
    try:
        run("omarchy-shell", "shell", "rescanPlugins")
        break
    except subprocess.SubprocessError:
        time.sleep(0.3)
else:
    raise RuntimeError("plugin registry not ready")
for _ in range(30):
    if plugin_id in run("omarchy-shell", "shell", "listPlugins"):
        break
    time.sleep(0.3)
else:
    raise RuntimeError("plugin not discovered")
if not any(item.get("id") == plugin_id for items in layout.values() for item in items):
    run("omarchy", "plugin", "disable", "omarchy.weather")
    run("omarchy", "plugin", "enable", plugin_id, "--section", position[0], "--index", str(position[1]))
print(f"Installed {plugin_id}; backup: {backup}")
