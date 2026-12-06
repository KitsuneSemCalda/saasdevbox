# Dart license check

Date: 2026-12-06. Status: **proposed; nothing adopted, installed or run.** The generated app has no license check for its Dart packages (the API has `license_finder`). The maintainer asked for a comparison with provenance and risks before any adoption.

## What was checked

Package metadata from the pub.dev API on 2026-12-06 (`https://pub.dev/api/packages/NAME`, `/publisher`, `/score`). Behavior in the table comes from search-result summaries of the packages' own documentation and a Very Good Ventures blog post, not from running the tools, so every behavior claim is **unverified** here.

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

## Risks and limits

- `very_good_cli` has 23 direct dependencies and is a global tool; installing it means running its transitive code in the box. This was not reviewed, and was not installed: the attempt to run it in a container was declined by the environment's permission check, so nothing here is observed.
- License identifiers on pub.dev come from pana's text matching; an `unknown` result is common and needs a human exception, with a reason and a review date as in `bin/check-exceptions`.
- Whether either tool exits non-zero when it cannot run, when the lockfile is missing, or when the network is down is not known. A check that cannot run must count as a failure (AGENTS.md); that needs its own tests, like those for OSV-Scanner in [0002](0002-dart-advisory-gate.md).
- Dev dependencies are covered or not depending on `--dependency-type`; decide which ones ship before choosing.
- The tools' SDK constraint is ^3.13.0; the Dart in the box's Flutter 3.50.2 was not checked against it.

## To adopt

A maintainer decision, then: install by exact version in `mise.lock` or the generated `tool/checks`; list the allowed licenses with the reason for each; test a clean lockfile, a package with an unlisted license, an `unknown` license, a missing lockfile and no network; wire into `tool/checks`; record the result here.
