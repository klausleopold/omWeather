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
- No public repository exists yet; license selection, privacy-safe preview,
  and final documentation belong to phase 5. GitHub publication and listing
  submission are separately owner-authorized steps. Do not tick submission
  checkboxes or submit before those conditions and approvals are met.

The plugin needs no sudo or system service. Python uses bounded HTTPS requests
to Open-Meteo, writes cache/preferences under the user state directory, and
calls the stock weather-location command when the user explicitly selects a
location. Review those capabilities before enablement.
