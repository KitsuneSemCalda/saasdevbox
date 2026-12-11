# Dart advisory gate

Date: 2026-12-05. Status: **adopted on 2026-12-06** at the maintainer's request, in the generated CI only (see [0004](0004-flutter-quality-tools.md)). It has not run on GitHub. Below is the original proposal and its observations.

## Proposal

Add OSV-Scanner to the generated CI, pinned by version and checksum like gitleaks: `osv-scanner scan source -L app/pubspec.lock`, blocking on any non-zero exit.

Alternative: rely on the advisory warnings of `dart pub get`. They need no new tool but cannot block: every observed case exited 0. Parsing that text would depend on an output format.

## Observed

OSV-Scanner 2.7.1 (Google release, SHA-256 `fb7dab19a8bd9bbe5c3189f09d4b7ee1820c9553a23bac202648a56efd2f6ee8`, matched against the release's checksum file) and Dart 3.14.2, in the Podman test image. The vulnerable case is `http 0.13.0` (GHSA-4rgh-jx4f-qfcq).

| Case | `dart pub get` | OSV-Scanner exit |
| --- | --- | --- |
| Lockfile of a new app (32 packages) | Not run for advisories | 0 |
| Vulnerable direct dependency | Warns, exit 0 (also with `--enforce-lockfile`) | 1 |
| Vulnerable transitive dependency | Warns, exit 0 | 1 |
| Missing lockfile | | 127 (named file), 128 (directory scan) |
| Corrupt lockfile | | 127 |
| Lockfile with no packages | | 128 |
| Advisory service unreachable | Warns from cached data, exit 0 | 127 |
| `pub get --offline` | Warns from cached data, exit 0 | |

With the service unreachable, OSV-Scanner still prints "Total 0 packages affected": only its exit status is reliable.

Exceptions: an `[[IgnoredVulns]]` entry with `id`, `reason` and a future `ignoreUntil` gave exit 0 and printed the reason; a past date gave exit 1. The tool reports `ignoreUntil` as deprecated in favor of `effectiveUntil`, which was not tried. The current generated API checks separately inspect recognized bundler-audit review dates; that does not establish that all exceptions have valid dates or have been reviewed.

## Coverage and data

- Covers advisories that OSV has for the `Pub` ecosystem, matched by package and version. The Ruby gate stays `bundler-audit`. Neither covers native libraries, the Flutter engine, system packages or build tools.
- The scan sends package names, versions and ecosystem to `api.osv.dev`, and `pub get` talks to pub.dev. Traffic was not captured. Whether private, path or git package names are sent was not checked.
- One known advisory was exercised; this says nothing about how complete the database is.

## Revisit

When adopting: confirm the private-package behavior, use `effectiveUntil`, and decide who updates the pinned version. Revisit if Pub gains a failing audit command.
