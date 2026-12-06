# Marketplace preparation

Checked 2026-12-06 against Omarchy 4.6.0-1 and the official community-curated
[Marketplace submission guide](https://github.com/omacom/omarchy-plugin-marketplace/blob/main/SUBMISSION.md),
[registry](https://github.com/omacom/omarchy-plugin-marketplace/blob/main/registry.json),
and [security policy](https://github.com/omacom/omarchy-plugin-marketplace/blob/main/SECURITY.md).

- Plugin ID: `klausleopold.omweather`. Author: `klausleopold` (Klaus Leopold).
- Proposed listing category: Widgets; tags: bar, quickshell.
- The new ID was absent from the published registry (including retired IDs)
  and the local catalog before installation. Recheck before submission.
- Root manifest and QML entry point satisfy the installed Omarchy validator.
- Omarchy 4.6.0-1 installs Git repositories through `omarchy plugin add`,
  updates through `omarchy plugin update`, and removes through
  `omarchy plugin remove`. The local developer helper uses that same route.
- The separate Omacom hosted registry repository describes a future registry
  client, not the Git-based installer present in this Omarchy version.
- Initial listing requires a public GitHub repository, one root manifest,
  README with install/remove instructions, root license, and dependency
  documentation; a root preview image is optional (max 50 MB/40 megapixels).
- Marketplace approval requires a fresh exact-commit security baseline and
  explicit maintainer approval. Automated validation is not a security audit
  and the current installer follows mutable upstream Git HEAD.
- Public repository: https://github.com/klausleopold/omWeather. The root MIT
  license, privacy-safe preview and release documentation are prepared.
  Marketplace submission requires separate owner approval and confirmation
  of the submission checklist, including rights to the plugin and preview.

The plugin needs no sudo or system service. Python uses bounded HTTPS requests
to Open-Meteo, writes cache/preferences under the user state directory, and
calls the stock weather-location command when the user explicitly selects a
location. Review those capabilities before enablement.

## Historical v1.0.0 local lifecycle verification (Omarchy 4.6.0-1)

The actual Omarchy CLI installed the new ID from the local Git repository,
leaving the running legacy widget enabled and the new copy disabled. A
subsequent real update fast-forwarded from `1cd6c06` to `901b058`; the
installed checkout matched the expected commit. Removing the new test copy
removed both its directory and registry entry without disabling the legacy
widget.

The local migration helper then reinstalled the new ID and migrated the running
widget. Comparing the complete parsed shell configuration before and after
showed only the expected ID replacement. Byte-level checks of the saved
preferences and shared weather location confirmed they were unchanged.
The old directory was archived outside the plugin discovery path.
The new ID appeared enabled in the registry and the old ID was absent.
The popup opened under the new ID, temperature, wind and rain chart IPC
returned valid diagnostics, and the live popup was visually inspected.
No matching plugin-specific QML errors appeared in the checked journal window.

24 Python tests (including seven migration/installer checks), JavaScript
display tests and Omarchy manifest validation passed. These tests exercise
the real installed Git CLI and local migration; public GitHub installation,
Marketplace validation and maintainer review remain unperformed.


## v1.0.1 review correction

The [Marketplace review](https://github.com/omacom/omarchy-plugin-marketplace/issues/17102)
identified a race between comparison and replacement of shell.json during
legacy migration and rollback. The developer installer no longer performs
either write. It refuses old IDs before deployment, rechecks before native
placement, and leaves recovery to Omarchy commands. See
[development and manual migration](development.md). Existing permanent-ID
installations and runtime weather data are unaffected.


## Updating the existing listing

The [initial submission](https://github.com/omacom/omarchy-plugin-marketplace/issues/17102)
was published with maintainer-reviewed verification for v1.0.1.
Use the [existing listing](https://omarchyplugins.com/plugin.html?id=klausleopold.omweather)
and the [verification form](https://github.com/omacom/omarchy-plugin-marketplace/issues/new?template=verify-plugin.yml)
with **Verify and publish a newer upstream commit**, the unchanged plugin ID,
repository URL and full SHA of the new release on the default branch. The
previous snapshot remains recorded until compatibility checks, the baseline,
maintainer approval and publication succeed. See the official
[verification guide](https://github.com/omacom/omarchy-plugin-marketplace/blob/main/VERIFICATION.md).
Do not create a duplicate initial submission or advance main during review
unless intentionally updating the target commit.
