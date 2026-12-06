# First public release: readiness gates

Baseline: 11 backend tests pass; manifest validation passes. No remote existed.
Public release and marketplace submission require separate owner approval.

## Audit findings / work remaining
- P0: license ownership and third-party attribution review before publication.
- Done locally: Git-managed installation, real add/update/remove and migration verified (see marketplace.md).
- P1: location-specific timezone, geocoding language, display units, settings persistence.
- P1: validate malformed remote and cached data, concurrent refresh/state writes,
  stale cache compatibility and location changes.
- P1: review all QML display sinks and shared component behavior.
- P1: measure idle CPU/RAM, refresh requests across monitors, popup/render latency.
- P1: test keyboard/mouse interaction, theme/scale, offline and clean install/update/removal.
- P1: capture privacy-safe real screenshots and root preview image.
- Done locally: new Marketplace ID checked against local catalog and published registry; recheck before submission.
- P2: document API limits, external services, local state and support policy.

Do not claim a completed gate until evidence is recorded.

## Phase 3: robustness pass
- Added regression coverage for malformed cache entries, offline schema compatibility, consecutive forecast dates and invalid negative weather readings.
- Serialize cache refreshes and preference updates across widget instances using local file locks. Retry location refresh when the UI worker is busy; clear weather when the shared location changes.
- Verification: 17 Python tests, JS conversion tests, manifest validation and offscreen bar rendering passed. Live desktop interaction, concurrency stress tests and performance measurements remain open.

Phase 3 functional changes were accepted by Klaus; exhaustive performance and multi-monitor measurements remain unrecorded. Phase 4 local compatibility and migration checks are documented in [marketplace.md](marketplace.md).
