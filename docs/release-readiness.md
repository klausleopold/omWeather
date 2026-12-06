# First public release: readiness gates

Baseline: 11 backend tests pass; manifest validation passes. No remote existed.
Public release and marketplace submission require separate owner approval.

## Audit findings / work remaining
- P0: license ownership and third-party attribution review before publication.
- P0: use official Git-managed installation; legacy installer currently disables
  the stock weather widget and assumes a fixed config path.
- P1: location-specific timezone, geocoding language, display units, settings persistence.
- P1: validate malformed remote and cached data, concurrent refresh/state writes,
  stale cache compatibility and location changes.
- P1: review all QML display sinks and shared component behavior.
- P1: measure idle CPU/RAM, refresh requests across monitors, popup/render latency.
- P1: test keyboard/mouse interaction, theme/scale, offline and clean install/update/removal.
- P1: capture privacy-safe real screenshots and root preview image.
- P1: verify marketplace ID uniqueness and current compatibility requirements.
- P2: document API limits, external services, local state and support policy.

Do not claim a completed gate until evidence is recorded.
