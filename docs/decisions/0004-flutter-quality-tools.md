# Quality, security and test tools in generated Flutter apps

> Since 2026-12-08 the versions are no longer pinned in templates; see [0010](0010-dependencies-by-official-cli.md).

Date: 2026-12-06. Status: **implemented and tested in the box; not run on GitHub**. Companion to [0003](0003-api-quality-gems.md).

## Context

The maintainer asked for a list of about 80 Dart and Flutter packages and tools to be generated, installed and configured as strictly as possible, with the same rule as for Ruby: only what applies. The generated app is a Linux desktop client with no state-management library, an `HttpClient` from `dart:io` (no Dio) and one screen.

## Decision

- **Lints**: `very_good_analysis` replaces `flutter_lints`; every finding, infos included, blocks. `dart fix --apply` and `dart format` run once at generation, because import order depends on the project name.
- **Exact pins** in `pubspec.yaml` (`generator/templates/pubspec/dev_dependencies`), with the hashes of `pubspec.lock` checked by `--enforce-lockfile`. A test checks that every pin is exact and every package is documented.
- **One entry point**, `app/tool/checks`, like `api/bin/checks`: format, analyzer, dependency_validator, dart_code_linter, tests with 100% line coverage, `dart doc`.
- **Tests** use mocktail, kiri_check (properties), alchemist (goldens with a machine-independent font), the accessibility guidelines, leak tracking, and api_validator, which checks the fake API against `api/openapi/v1.yml` so that mocks cannot drift from the real contract.
- **CI only**: OSV-Scanner on `pubspec.lock` (adopting [0002](0002-dart-advisory-gate.md)), Syft for one CycloneDX SBOM of Ruby and Dart, oasdiff to fail a pull request that breaks the OpenAPI document, and mutation_test on pull requests. mise installs the first three with checksums from `mise.lock`; CI sets `MISE_LOCKED`.

## Alternatives and what was left out

The generated `docs/tools.md` gives the reason for every package left out. The ones that shaped the design:

- **DCM** is commercial. `dart_code_linter` (MIT, maintained) gives the same metrics.
- **glados** and **dart_license_checker** require Dart below 3. `kiri_check` replaces the first. **Dart licenses were not checked at all when this was written; [0006](0006-dart-license-check.md) adds `very_good_cli` for them**: OSV-Scanner reports `UNKNOWN` for every Pub package (observed), and no maintained tool was found. This is a gap, not a decision that licenses do not matter.
- **import_rules** is an analyzer plugin, so it is pinned in `analysis_options.yaml` but not hash-checked in `pubspec.lock`.
- **pubguardian** repeats OSV-Scanner and fails on packages with no recent release, including ones the SDK pins.
- **Semgrep** needs Python and mutable remote rules, which makes a run unrepeatable.
- **patrol** has no Linux support; **MobSF** and **Firebase Test Lab** need a mobile build the generator does not make.
- **Internationalization** (slang, gen-l10n) changes how the app is built; add it per project.
- **mutation_test** is slow (about 3 minutes for 22 mutations) and young, so it runs on pull requests, not in `tool/checks`. Its first run found a real gap (the separator between several error messages was untested) and two equivalent mutants.

## Findings

- `dependency_validator` found `cupertino_icons` unused (it comes with `flutter create`); the generator removes it. It also rejects exact pins unless `allow_pins: true`, and reports `flutter` unused because the code imports `material_ui`; both are configured with the reason.
- The Ruby `openapi_parser` fails on a project path with a space, which `test/pilot.sh` exercises on purpose (fixed, see 0003). The Flutter side has no such problem.
- `locked = true` in `mise.toml` also applies to the user's global tools and breaks them, so the lock is enforced with `MISE_LOCKED` in CI only.
- A project directory with a space was not exercised on the Flutter side by this decision's checks; the pilot does.

## Evidence

2026-12-06, box with Flutter 3.50.2 and Dart 3.14.2: a new project passes `tool/checks` (21 tests, 100% of 99 lines, 0 analyzer issues). Sixteen defects were injected one at a time into copies of a generated project, and each was blocked: unformatted file, missing doc comment, import boundary, unused dependency, complex function, unused code, unused file, a changed behavior, a leaked controller, a missing accessibility label, a changed screen (golden), a fake API that breaks the contract, a client that breaks the contract, a title altered on the way, uncovered code and a lockfile out of step; a broken doc link is also blocked. The first round let five through, and each was a real gap in `tool/checks`, now fixed:

- `dart_code_linter` ignored `--fatal-warnings` for metrics; the flag that works is `--set-exit-on-violation-level=warning`.
- `dart doc --validate-links` exits 0 on a broken link; `tool/checks` now reads its summary and fails on any warning.
- The property test used random titles that rarely have spaces at the ends, so a `trim()` slipped through; it now pads each title.
- Two of the five were defects that did not do what I meant (a tap-target change that Material ignored, and a coverage defect that did not apply). The accessibility one now removes the tooltip; coverage was confirmed on its own step: baseline tests pass, a new untested function gives 99 of 101 lines and exit 1.

OSV-Scanner exits 0 on the clean lockfile and 1 on `http 0.13.0` (GHSA-4rgh-jx4f-qfcq). oasdiff exits 1 when a response property changes type and 0 when the document is unchanged. `MISE_LOCKED` refuses a tool that `mise.lock` does not list (tested with `jq`).

## Not verified

The GitHub workflow; the golden images on a GitHub runner (they were recorded in the box and use a machine-independent font, but that was not compared across machines); mutation testing in CI; `flutter build linux --analyze-size`, until the pilot.

## Revisit when

A maintained Dart license checker exists; the app gets a second platform (patrol, MobSF); the app needs another language; `import_rules` reaches 1.0 or analyzer plugins get lockfile support.
