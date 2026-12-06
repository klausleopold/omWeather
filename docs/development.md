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

Since v1.0.1 the developer helper refuses to install or update when a
legacy directory or configuration reference is present. It never rewrites
shell.json, including on failure. There is no shared atomic configuration
transaction for renaming an arbitrary plugin ID in the installed shell API.

For an old development installation only:

1. Note the legacy widget's position, enabled state and any widget-specific
   settings in Omarchy's bar settings. Back up the old plugin directory
   outside the plugin discovery path if you have local changes.
2. Remove the former ID using `omarchy plugin remove klaus.omweather`.
   Review and confirm the native removal prompt. Resolve any remaining
   legacy configuration entries separately; do not replace shell.json
   while the shell is running.
3. Install the new ID with `omarchy plugin add https://github.com/klausleopold/omWeather.git`
   (or use the local developer helper for a local Git checkout).
   If the former widget was enabled, select the same position in Omarchy
   bar settings or use `omarchy plugin enable klausleopold.omweather --section centerEnd --index N`
   with the recorded section/index. If it was disabled, leave it disabled.
   For a disabled local checkout, use native add without --enable rather
   than the developer helper, which places fresh installations on the bar.
4. Reapply widget-specific bar settings through Omarchy controls if needed.
   Saved weather locations, preferences and cache use the same paths and
   must not be deleted.

A failed developer deployment leaves its backup for inspection; it does not
automatically restore an earlier shell configuration or remove directories.
Use native plugin commands to recover and preserve subsequent user changes.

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

### Section settings interaction test

On Omarchy, run `tests/qml/run.sh` to load the real section settings
component in a temporary offscreen Quickshell window. It sends Qt mouse
press/move/release events to reorder the last row to the top, checks the
retained keyboard focus via Down, and uses Tab/Space to switch visibility.
The live shell, saved location and preferences are not modified.
