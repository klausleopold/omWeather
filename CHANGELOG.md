# Changelog

All notable changes are documented here. Versioning after the first release
will follow [Semantic Versioning](https://semver.org/).

## Unreleased

Initial public release preparation; no version has been tagged or published yet.

### Added
- Current modelled weather and 14-day forecast, expandable two-hour rows.
- Temperature, sunshine, wind/gust and precipitation visualizations.
- Independently collapsible charts and localized weather-symbol tooltips.
- Saved locations, search, automatic/manual refresh and offline cache.
- English/German/system language; metric and imperial presets, custom units,
  location timezone and clock format, refresh and chart defaults.
- Visible keyboard focus and keyboard navigation in forecast rows.
- Portable regression tests, GitHub Actions checks and contribution templates.

### Changed
- Adopted permanent ID `klausleopold.omweather` and author `klausleopold`.
- Switched local installation to Omarchy's official Git lifecycle with
  migration of the original development installation.
- Improved malformed-cache handling, missing-value display, location change
  error handling and concurrent refresh/preference coordination.

### Documentation
- English README, installation/removal and privacy details, screenshots,
  development guide, Marketplace preparation and responsible reporting policy.
- MIT software license with author copyright notice.
