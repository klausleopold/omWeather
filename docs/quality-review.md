# Local release-readiness review

Date: 2026-12-06. Branch: first-public-release preparation.
At the time of the local quality review no public repository, release tag,
hosted CI run or Marketplace submission existed.

## Evidence

- Omarchy 4.6.0-1, Python 3.14.10, Node 24.22.1 on the development desktop.
- 26 Python tests pass, including two concurrent access tests: six regular
  refreshes share one mocked provider request, and six independent preference
  changes preserve all fields. JavaScript conversion, weather-category and
  translation key/placeholder tests pass.
- Omarchy manifest validation passes. Actual local official add/update/remove
  and migration passed in phase 4 (see [marketplace.md](marketplace.md)).
- Installed UI reopened under its new ID. The gear was reached by Tab and
  opened by Return; author and data credits were visibly separate. The first
  forecast row showed a focus outline, opened with Return, and Tab moved
  the focus outline to the following row. Tab traversal to day 14 followed by
  Return and End reached the 22:00 row, visually checked. Escape closed the panel.
- Captures are real plugin crops: location header, saved places, timezone,
  surrounding windows and image metadata are omitted. Weather values are
  captured examples. Owner should review imagery before any public upload.
- Shared Button, Dropdown, WidgetButton and plugin Label text sinks were
  checked against the installed Omarchy implementation for PlainText;
  weather descriptions come only from local translations/finite WMO categories.

![Keyboard focus and final hourly row](screenshots/keyboard-navigation.png)

## Short performance observations

Controlled synthetic 14-day fixture, no provider network traffic:

| Measurement | Samples | Median | Range |
| --- | ---: | ---: | ---: |
| Normalize forecast | 200 | 0.572 ms | 0.491–1.027 ms |
| Fresh-cache lock/read, same process | 200 | 0.182 ms | 0.158–0.419 ms |
| Fresh-cache CLI with Python startup | 20 | 44.167 ms | 40.249–49.645 ms |

The cache benchmark used one mocked provider request to populate the cache;
200 subsequent regular reads made no additional provider requests.

The shared Quickshell process (all shell functionality, not just omWeather)
was observed for two five-second windows on the same desktop:

| State | CPU (one core) | RSS at start → end |
| --- | ---: | ---: |
| Popup closed | 0.20% | 317.9 → 311.1 MiB |
| Popup open | 0.40% | 322.4 → 317.4 MiB |

These are short, system-specific observations, not an isolated plugin memory
measurement, a latency guarantee or a long-running/multi-monitor benchmark.
The test desktop reported one virtual monitor at scale 1.

## Publication and privacy gates

Reviewed all unique content blobs reachable from local Git refs at the
start of phase 5 (58 blobs) for common private-key/token patterns, embedded
absolute home paths, and actual state-file presence. No matching credentials
or absolute home paths were identified; the state-file mentions are source,
docs, ignored names and controlled fixtures. Commit email metadata uses
GitHub's noreply address. No third-party font, runtime binary or source
package was vendored in that history. This is a bounded review, not a proof
that secrets or licensing issues cannot exist. Repeat after the final commit
and before publication, including pixels of every screenshot.

Weather data credit is separate from software licensing; Open-Meteo's free
API terms restrict noncommercial use even if the selected code license allows
commercial reuse. The author selected the [MIT License](../LICENSE) on 2026-12-06.
The owner authorized publishing the project and screenshots to the public
GitHub repository on 2026-12-06. Confirm applicable rights explicitly before
Marketplace submission, which requires separate approval.

Remaining unverified: long-running memory/network behaviour, exhaustive
theme/scale and physical multi-monitor testing, and hosted CI/Marketplace
validation on the final public commit. The first release does not display
visibility or snow depth; the supported display units are documented in
README/Settings. Prior phase 3 functional acceptance does not substitute for
those unmeasured tests.
