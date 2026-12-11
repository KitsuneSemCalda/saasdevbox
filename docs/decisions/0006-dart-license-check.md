# Dart license check

Date: 2026-12-06. Status: **adopted on 2026-12-06 by the maintainer**: `very_good_cli` 1.7.0 runs in the generated app's `tool/checks` with an allowlist of MIT, BSD-2-Clause, BSD-3-Clause and Apache-2.0 over `direct-main,transitive`. It has not run on GitHub. The generated app has no license check for its Dart packages (the API has `license_finder`). The maintainer asked for a comparison with provenance and risks before any adoption.

## What was checked

Package metadata from the pub.dev API on 2026-12-06 (`https://pub.dev/api/packages/NAME`, `/publisher`, `/score`). Behavior in the table comes from search-result summaries of the packages' own documentation and a Very Good Ventures blog post, not from running the tools, so it is **unverified** for every candidate except `very_good_cli`, which was run (see "Trial").

| Candidate | Version, published | Publisher | Direct dependencies | Dart SDK | Claimed behavior |
| --- | --- | --- | --- | --- | --- |
| `very_good_cli` (`very_good packages check licenses`) | 1.7.0, 2026-11-16 | `verygood.ventures` (verified), 332k downloads in 30 days | 23 | ^3.13.0 | `--allowed`, `--forbidden`, `--dependency-type`; unknown license is a category |
| `legal` | 0.2.3, 2026-10-03 | `fischerscode.com`, 195 downloads in 30 days | 5 | ^3.13.0 | Policy file with allow and deny lists and `unknown: deny`; reads locally resolved packages, no network |
| `dart_license_checker` | 1.2.1, 2022-07-12 | none | 5 | <3.0.0 | Fails only on copyleft; not maintained, and its SDK range excludes the box's Dart |
| `pubguardian` | 0.1.10, 2026-08-10 | `sonofnos.com`, 126 downloads | 3 | ^3.5.0 | Flags copyleft families; the license step can be skipped |
| `license_checker_for_github_action` | 0.0.6, 2022-03-17 | none | 5 | <3.0.0 | Copyleft only; not maintained |

## Recommendation

Try `very_good_cli` first, in a disposable container, as a pinned global tool, with an explicit `--allowed` list (an allowlist fails on a license nobody reviewed; a copyleft-only check does not). It comes from the publisher whose `very_good_analysis` the app already depends on, and it is actively released. `legal` is the alternative if its policy file and local-only operation matter more than the publisher: it is small, but one maintainer and almost no use.

Reject the two 2022 packages (unmaintained, SDK range too old) and `pubguardian` (a copyleft-only scanner with a skippable license step).

## Trial of `very_good_cli`

2026-12-06, with the maintainer's authorization, in a throwaway container of the test image (Dart 3.14.2, Flutter 3.50.2), on a freshly generated app. `dart pub global activate very_good_cli` installed 1.7.0 in 8 s; the binary is run as `dart pub global run very_good_cli:very_good` because the pub cache's `bin` is not on the box's PATH.

| Case | Result |
| --- | --- |
| Default (direct main dependencies only) | 1 package checked, exit 0 |
| `--dependency-type=direct-main,transitive` | 85 packages: BSD-3-Clause 70, MIT 10, Apache-2.0 5, BSD-2-Clause 1; exit 0 |
| Plus `direct-dev` | 94 packages, one of them `unknown`; exit 0 without an allowlist |
| `--allowed=MIT,BSD-3-Clause,Apache-2.0` | `timezone` (BSD-2-Clause) is banned, exit 78 |
| `--allowed=MIT` | 76 packages banned, exit 78 |
| `--forbidden=unknown` on the clean set | exit 0 |
| No `pubspec.lock` | "Could not find a pubspec.lock", exit 66 |
| No network (`unshare -rn`) and a proxy that refuses connections | same result as with network, exit 0: it reads the license files in the pub cache |
| A `LICENSE` in the pub cache replaced by unrecognized text | reported as `unknown`; exit 78 under `--allowed` and under `--forbidden=unknown` |

So an allowlist of `MIT,BSD-3-Clause,BSD-2-Clause,Apache-2.0` over `direct-main,transitive` passes the generated app today, and a package with a license outside it, or text it cannot identify, fails with a non-zero exit. Not tried: a package that is missing from the pub cache (needs `flutter pub get` first), a tool that cannot start, which dev package is the `unknown` one, and a package with two different licenses.

## Risks and limits

- `very_good_cli` has 23 direct dependencies and is a global tool; installing it means running its transitive code in the box. Its dependency tree was not reviewed. It was installed once, in a container that was discarded.
- License identifiers on pub.dev come from pana's text matching; an `unknown` result is common and needs a human exception, with a reason and a review date as in `bin/check-exceptions`.
- `very_good_cli` exits 66 without a lockfile and 78 on a banned or unknown license, and needs no network once the packages are in the cache; the remaining case, a tool that cannot start, still has to be tested so that it counts as a failure (AGENTS.md), like those for OSV-Scanner in [0002](0002-dart-advisory-gate.md). `legal` was not run.
- Dev dependencies: with `direct-dev` one package is `unknown` and would block unless its license is reviewed; decide whether dev tools are in scope (they do not ship).
- The tools' SDK constraint is ^3.13.0; the Dart in the box's Flutter 3.50.2 was not checked against it.

## Adopted

The step is in `generator/templates/app/tool/checks`; `docs/checks.md` and `docs/tools.md` (generated) say what it blocks and how to add a license. `test_license_step_fails_closed` runs the step with a stand-in `dart`: the pinned version listed, another version listed, not installed, failing to install, license refused (78), no lockfile (66) and a tool that cannot start (127); the step passes only when the tool runs and exits 0, and the test fails when the `|| fail` is removed. In the test image the real `tool/checks` passed on a generated PostgreSQL project, and with one cached package's `LICENSE` replaced by unrecognized text it failed in this step with the package named.

Limits: the tool is installed with `dart pub global activate` at one version, but its own dependencies are resolved at that moment and are not locked or hash-checked, unlike the app's packages (stated in `docs/tools.md`); `direct-dev` packages are outside the check (one of them reports `unknown`); the generated GitHub workflow has not run; MariaDB was not run (the check does not depend on the database); `legal` was not run.
