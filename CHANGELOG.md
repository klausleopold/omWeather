# Changelog

All notable changes are documented here. Versioning after the first release
will follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.2.0] - 2026-12-17

### Added
- Remove inactive saved places in settings with confirmation, without changing the
  active Omarchy location or requesting weather data.

### Changed
- Updated the README and Marketplace preview with a dark 16:9 collage of
  temperature, sunshine, precipitation and coastal wave charts.

## [1.1.0] - 2026-12-06

### Added
- Optional coastal marine forecasts (ECMWF WAM via Open-Meteo, with swell and
  sea temperature from Best Match).
- Daily wave height, period, incoming direction and estimated deep-water wave
  power (kW/m), with explanatory tooltips.
- Configure section visibility, ordering via drag and drop or keyboard, and
  initial expansion in one settings list, with a section-only reset.
- Preserve existing chart preferences and saved locations.

## [1.0.1] - 2026-12-06

### Fixed
- Removed automatic legacy-ID migration and rollback writes to shell.json.
  The optional developer installer now refuses legacy configurations and uses
  only native Omarchy commands for placement; manual migration is documented.
  This prevents the reported lost concurrent shell-settings update.

## [1.0.0] - 2026-12-06

First stable release of omWeather for Omarchy.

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
