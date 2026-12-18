# Changelog

## 0.1.0 (unreleased)

- Require Flutter 3.44.9 or later.

- Enforce generated UI identity length and lowercase Owner grammar at Host attachment; reject malformed SPI before catalog installation.

- Normalize malformed generated versions/ranges to sanitized staleGeneratedOutput
  UI errors; retain versionOutOfRange for well-formed incompatible ranges.

- Explain complete Assembly wiring and real UI test setup in unavailable-catalog
  errors; clarify that activity guards forward Actions, not prior side effects.

- Add optional typed static UI composition, required dependency validation and
  Host-owned lifecycle generations. Remount explicitly after Runtime restart.
- Add opt-in per-instance `CCUIFragmentUpdatePolicy.reuseIdenticalProps` for
  Renderer result reuse when Props identity and `active` remain unchanged;
  default updates and lifecycle fences are unchanged.
- Preserve Flutter Key/State ownership and reject late Actions after shutdown.
- Reject enhanced enums, fingerprint effective DTO field defaults, and reject
  initializer-list assignments or redirects whose semantics are not modeled.
