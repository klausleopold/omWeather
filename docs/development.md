# Development and local installation

The root contains one Omarchy plugin: `manifest.json` declares the permanent
ID `klausleopold.omweather` and `BarWidget.qml` as its entry point. The QML
UI uses native Omarchy components, local EN/DE catalogs, and a shared
PlainText label. `Display.js` converts metric data for rendering. The Python
helper communicates via one newline-delimited JSON request on stdin and JSON
only on stdout. See `AGENTS.md` for repository conventions.

## Run checks

From the repository root:

```sh
python3 -B -m unittest discover -s tests -v
node tests/test_display.js
python3 -m json.tool manifest.json >/dev/null
omarchy plugin validate .
omarchy agent look plugin .
```

Python/JavaScript checks use controlled fixtures with no external service
requests. The Omarchy checks require a local compatible shell installation.
The GitHub workflow runs the portable checks; it cannot exercise desktop input.

## Local deployment

From a clean, committed local Git checkout, run:

```sh
python3 install.py
```

This invokes Omarchy's official Git add/update using the local repository URI
and verifies the installed commit. It refuses to overwrite dirty installed
checkouts or silently change their origin. From an upstream installation use
`omarchy plugin update klausleopold.omweather` instead.
The helper creates timestamped backups in `$XDG_STATE_HOME/omweather/backups`
(default `~/.local/state/omweather/backups`). It restarts the shell to reload
QML, so save drafts first. Do not edit packaged Omarchy or installed copies.

### Upgrade from the former development ID

For a legacy `klaus.omweather` installation, the local helper migrates exact
ID references in shell.json, preserving the bar entry, its settings and other
entries, and archives the former plugin directory. Both IDs already configured
is an explicit conflict; the helper refuses to guess. Weather state files use
the same paths before and after migration. Fresh installs leave stock weather
alone.

To recover: inspect the timestamped backup, archive/disable the new plugin
if necessary, restore the archived former directory, reverse the relevant ID
change in shell.json using the backup as a reference, then restart the shell.
Do not restore the entire old configuration over later changes.

## Desktop smoke checks

```sh
OMARCHY_PATH=/usr/share/omarchy omarchy-shell shell summon klausleopold.omweather
OMARCHY_PATH=/usr/share/omarchy omarchy-shell klausleopold.omweather temperature
OMARCHY_PATH=/usr/share/omarchy omarchy-shell klausleopold.omweather wind
OMARCHY_PATH=/usr/share/omarchy omarchy-shell klausleopold.omweather precipitation
```

Check bar, popup, chart collapse/expand, tooltips and scroll to day 14. Use
keyboard Tab, Enter/Space, Page Up/Down, Home/End and Escape; verify visible
focus and scroll reachability. Check locale and units, selected location and
offline behaviour. Inspect the user journal for plugin-specific QML errors.
When preparing screenshots, crop to the plugin, omit personal locations and
other windows, strip metadata and review the actual pixels before committing.

## State and external services

See [privacy.md](privacy.md). Normal tests use temporary state directories
and mock remote responses. Never commit real cache, preference files, actual
coordinates, tokens or screenshots containing private information.
