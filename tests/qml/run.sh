#!/usr/bin/env bash
set -euo pipefail
source_dir=$(cd "$(dirname "$0")/../.." && pwd)
shell_dir="${OMARCHY_PATH:-/usr/share/omarchy}/shell"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/config"
for item in "$shell_dir"/*; do
  [[ $(basename "$item") == shell.qml ]] || ln -s "$item" "$work/config/"
done
ln -s "$source_dir" "$work/config/Plugin"
for test in sections locations; do
  cp "$source_dir/tests/qml/$test.qml" "$work/config/shell.qml"
  # Relative import resolves in the isolated Quickshell configuration.
  sed -i 's/^import Plugin$/import "Plugin" as Plugin/' "$work/config/shell.qml"
  QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software timeout -k 2 15 quickshell -p "$work/config" --no-color >"$work/output" 2>&1 || { cat "$work/output"; exit 1; }
  cat "$work/output"
  grep -q OMWEATHER_TEST_PASS "$work/output"
  if grep -q OMWEATHER_TEST_FAIL "$work/output"; then exit 1; fi
done
