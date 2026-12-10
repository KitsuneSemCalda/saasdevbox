# Checks and exceptions

## What blocks

Every check below blocks on any finding. A check that was skipped, could not start or could not update its data has **not passed**. `api/bin/checks` runs the API's checks in this order and stops at the first failure; each one was shown to fail on a defect injected on purpose (see `docs/tools.md`).

| Check | Command | Blocks on | Does not cover |
| --- | --- | --- | --- |
| Lockfile | `BUNDLE_FROZEN=true bundle check` | A Gemfile that `Gemfile.lock` does not match | |
| Expired exceptions | in `bin/checks` | A `review-by:` date in `config/bundler-audit.yml` that has passed | Exceptions recorded elsewhere |
| RSpec | `bundle exec rspec` | A failure; line or branch coverage under 100% (`MIN_COVERAGE`); an N+1 query (Bullet, Prosopite); a network call (WebMock); a response that differs from `openapi/v1.yml` (Committee) | Anything untested |
| Unused factories | `factory_trace` | A factory or trait no example uses | |
| Changed lines covered | `undercover` | Changed lines without coverage, against `UNDERCOVER_COMPARE` (set by CI on pull requests) | Runs only when that ref is set |
| OpenAPI | `rswag:specs:swaggerize` | `openapi/v1.yml` differing from what the specs generate | Behavior the specs do not describe |
| RuboCop | `bin/rubocop` | Any offense, including style (omakase, Rails, performance, RSpec, thread safety, Rake) | |
| Brakeman | `bin/brakeman --no-pager -q` | Any warning. The Rails wrapper adds `--ensure-latest`, so it also fails once a newer Brakeman exists: update the gem | Dynamic behavior |
| Reek | `reek app lib` | Any smell | `config/`, `db/` and specs |
| Flog, Flay | `flog -m`, `flay` | A method scoring over 20; any structural duplication | |
| RubyCritic | `rubycritic --minimum-score 95` | A score under 95 | |
| Debride | `debride` | A method that might never be called (REST actions are whitelisted; traceroute checks those) | Methods called only by reflection |
| Rails Best Practices | `rails_best_practices .` | Any warning | |
| Traceroute | `FAIL_ON_ERROR=1 rake traceroute` | A route without an action, or an action without a route | |
| Schema | `active_record_doctor`, `database_consistency` | Missing indexes or constraints, and models that disagree with the schema (run against the test database) | |
| Documentation | `yard stats --list-undoc` | Anything under `app/` or `lib/` without a doc comment | |
| Ruby advisories | `bin/bundler-audit check --update` | Known advisories, or a failed update. Without `--update` an old local database can report no findings | Dart, native and system packages |
| Licenses | `license_finder` | A license of a production dependency that is not in `doc/dependency_decisions.yml` | Development and test gems, which are not shipped |
| SBOM | `cyclonedx-ruby` | Failing to write `tmp/sbom.xml` | It is generated, not judged. The format is CycloneDX 1.1 |
| Migrations | `strong_migrations` | A migration that locks a table or loses data, when you run it | |
| App lockfile | `flutter pub get --enforce-lockfile` | A `pubspec.yaml` that `pubspec.lock` does not match, or a package whose hash differs | Analyzer plugins (import_rules): not in the lockfile |
| Format | `dart format --set-exit-if-changed` | Any file that is not formatted | |
| Dart analyzer | `flutter analyze` | Any finding, infos included (very_good_analysis), and any import that crosses a boundary in `import_rules` | |
| Dart dependencies | `dart run dependency_validator` | A package that is missing, unused or in the wrong section | |
| Dart licenses | `very_good packages check licenses` (very_good_cli 1.7.0) `--dependency-type=direct-main,transitive --allowed=MIT,BSD-2-Clause,BSD-3-Clause,Apache-2.0` | A package whose license is not on that list, including one whose license text it cannot identify (`unknown`); a missing `pubspec.lock`; a tool that cannot be installed or run | Development-only packages (`direct-dev`), which are not shipped; a package's license is read from the files in the pub cache, so it is only as accurate as those files |
| Complexity | `dart_code_linter` | Cyclomatic complexity over 10, nesting over 4, more than 4 parameters, 50 lines per function, 15 methods per class; unused files and unused code | `test/` and `integration_test/` |
| Flutter tests | `flutter test --coverage` | Failures; a leaked object; an accessibility guideline; a golden image that changed; a fake API answer that `api/openapi/v1.yml` does not allow | Anything untested |
| App coverage | in `tool/checks` | Line coverage under 100% (`MIN_COVERAGE`). `main()` is excluded because only `script/e2e` runs it | Branch coverage: Dart's `lcov` has none |
| App documentation | `dart doc --validate-links` | A broken link in a doc comment. A missing doc comment is the analyzer's finding | Runs only with `tool/checks --docs` (about a minute, more than half of the app checks); CI uses it |
| Mutation tests | `dart run mutation_test mutation-test.xml` | Under 80% of mutations caught (pull requests in CI only) | Files the XML does not list |
| Dart advisories | `osv-scanner scan source --lockfile app/pubspec.lock` | A known advisory, or a scanner that could not run (CI only) | Licenses: OSV reports `UNKNOWN` for Pub packages |
| API contract | `oasdiff breaking BASE NEW --fail-on ERR` | A change to `api/openapi/v1.yml` that breaks existing clients (pull requests in CI only) | |
| SBOM | `syft scan dir:.` | A failure to write it (CI keeps `sbom.cdx.json`, Ruby and Dart together) | It is generated, not judged |
| Secret scan | `gitleaks git` | Known secret patterns in commits | Uncommitted files and unknown patterns |
__WEB_CHECKS__

## Exceptions

Only for a confirmed false positive or a finding that cannot be fixed yet. Each one is the narrowest the tool allows (one line, one warning or one advisory, never a whole check), is reviewed by a person other than its author where possible, and records the reason, the reviewer and a date to look again, at most 90 days away:

| Tool | Where |
| --- | --- |
| RuboCop, Reek, Debride, Rails Best Practices, Traceroute, database_consistency | The tool's own ignore: `# rubocop:disable Cop/Name` on the line, `.reek.yml`, `.debride_whitelist`, `.traceroute.yaml`, `.database_consistency.yml` |
| Brakeman | `config/brakeman.ignore`, with a `note` |
| bundler-audit | `ignore:` in `api/config/bundler-audit.yml`, with the reason, the reviewer and `review-by: DATE`; `bin/checks` fails after that date. One is there already: see `docs/tools.md`, "Known exceptions" |
| Dart analyzer, dart_code_linter | `// ignore: rule_name` on the line; for dart_code_linter, the rule's own `exclude` in `analysis_options.yaml` |
| Dart licenses | Add the license to `--allowed` in `app/tool/checks` and to the list in the row above, after reading the package's license and its terms; record the package, the reviewer and the date in `docs/decisions/`. The tool has no per-package exception |
| OSV-Scanner | An `[[IgnoredVulns]]` entry in `osv-scanner.toml` with `id`, `reason` and `ignoreUntil` (the date is enforced) |
| gitleaks | The finding's fingerprint in `.gitleaksignore`. If a real secret was committed, revoke it; ignoring or deleting it is not enough |

Only the `bundler-audit` exceptions have an enforced review date. Check the others when updating dependencies.

When a service outage stops a check, rerun it later. Do not merge by removing or skipping it.
