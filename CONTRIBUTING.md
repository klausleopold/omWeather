# Contributing

Thank you for your interest in omWeather. Contributions are welcome once the
repository is public. For substantial changes, first discuss the problem or
proposal in an issue. Keep changes focused and preserve native Omarchy styling,
keyboard navigation, localization, weather semantics and user privacy.

## Development workflow

1. Read [the development guide](docs/development.md) and `AGENTS.md`.
2. Branch from current main, with a descriptive `feat/`, `fix/`, `refactor/`
   or `docs/` name.
3. Add or update regression coverage; run Python and JavaScript tests and
   Omarchy plugin validation. For UI changes verify the real popup, visible
   focus, confirmation and cancellation and share privacy-safe screenshots.
4. Keep commits coherent (Conventional Commits preferred), describe what
   changed and how it was tested, and open a pull request.
5. Wait for the required reviews and checks before merging.

Use English for source documentation and issue/PR descriptions when possible.
Keep both English and German catalogs synchronized. Do not submit private
location data, credentials, state files, raw logs or unrelated shell config.
Security issues belong in private reports, not public issues.

Do not edit files installed by Omarchy or the plugin manager. Keep missing
weather measurements distinct from genuine zero values, and preserve source
credits and API service limits. The eventual selected software license will
govern accepted contributions; confirm you have the right to contribute code
or assets and identify third-party materials.
