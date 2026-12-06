# Security policy

## Reporting a security concern

Do not open a public issue containing a suspected security vulnerability or
private information. After the public repository is created and GitHub private
vulnerability reporting is enabled, use its **Security → Report a vulnerability**
form. If that is unavailable, contact the maintainer privately via a known
contact route; do not post exploit details or personal data publicly.

Include the plugin version or commit, Omarchy version, impact, relevant
conditions and a minimal, sanitized description. Do not attach actual
coordinates, saved places, shell configuration, keys or unredacted desktop
images. Wait for the maintainer to agree on disclosure timing before publishing
vulnerability details.

The project is currently preparing its first release, with no published
supported version. Once released, security fixes will target the current
supported version. This is a volunteer-maintained project; no response-time
or support SLA is promised.

## Trust boundary

Omarchy plugins are not sandboxed. Review the code before enabling or updating
any third-party plugin. omWeather uses user-level local files and fixed weather
API endpoints, with no root privileges or credentials. See
[privacy and data handling](docs/privacy.md).
Marketplace compatibility or automated checks do not certify that a plugin is
secure.
