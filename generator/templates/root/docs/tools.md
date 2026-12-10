# Tools

The API's tools come first, then the Flutter app's.

## API

`vibedevbox init` adds the API's gems with `bundle add`, so Bundler picks each version when the project is created; the generator then pins `api/Gemfile` to that exact version. It skips releases published less than 7 days before. `Gemfile.lock` records a checksum for every gem, and Bundler checks them on each install; CI sets `BUNDLE_FROZEN` so it installs exactly that. The configuration files of the project set how strict each tool is, and `api/bin/checks` runs them all (see `docs/checks.md`).

Nobody reviewed the versions your project received: two projects created on different days can differ, and a new release can make a check fail.

To update one: change its version, run `bundle update GEM --conservative`, run `bin/checks`, and review the lockfile diff. Check the advisories, the maintainer and the gem's install-time code first; a new gem needs the same review.

### Installed

| Gem | What it does here |
| --- | --- |
| rubocop-rails-omakase, rubocop-rails, rubocop-performance, rubocop-rspec, rubocop-rspec_rails, rubocop-thread_safety, rubocop-rake | Style and bug-prone patterns (`.rubocop.yml`). The omakase style comes with Rails |
| reek, flog, flay, rubycritic | Smells, method complexity, duplication and a combined score. rubycritic needs the other three |
| debride | Methods that nothing calls |
| rails_best_practices | Rails-specific advice |
| brakeman, bundler-audit | Static security scan; known advisories in the gems |
| license_finder | Licenses of what ships (`doc/dependency_decisions.yml`) |
| cyclonedx-ruby | SBOM in `tmp/sbom.xml` (CycloneDX 1.1; the gem has had no release since 2019 but works, and CI keeps the file as an artifact) |
| rspec-rails, factory_bot_rails, shoulda-matchers, prop_check, webmock | Specs, factories, model matchers, property tests, no network |
| simplecov, undercover | 100% line and branch coverage; coverage of the lines a pull request changes |
| factory_trace | Factories no example uses |
| rswag-specs, committee | The request specs generate `openapi/v1.yml`, and every response in the specs is validated against it |
| active_record_doctor, database_consistency | Missing indexes and constraints; models that disagree with the schema |
| strong_migrations | Stops migrations that would lock a table or lose data |
| traceroute | Routes without actions and actions without routes |
| bullet, prosopite | N+1 queries raise in the specs |
| memory_profiler, benchmark-ips, stackprof, vernier, derailed_benchmarks, test-prof | Profiling and benchmarks, used on demand: nothing runs them for you. Example: `bundle exec stackprof`, `bundle exec derailed exec perf:mem` |
| yard | Every class and method under `app/` and `lib/` needs a doc comment |

### Left out, and why

| Gem | Reason |
| --- | --- |
| mutant, mutant-rspec | Its license is a commercial EULA: free only for open-source projects with a subscription, otherwise per developer, and installing it needs a source URL you get when you subscribe. Installing it for you would accept terms on your behalf. After you subscribe, follow Mutant's installation instructions and add a `mutant.yml`. |
| rubocop-minitest, standard | You use RSpec and the omakase style; `standard` is an alternative to RuboCop's rules, not an addition |
| rubocop-packaging | For gems, not applications |
| dawnscanner | Unmaintained since 2023 and overlaps Brakeman |
| bundler-leak | Unmaintained since 2022 and GPL |
| yardstick, benchmark-driver, benchmark-memory | Unmaintained for years; YARD's own statistics and benchmark-ips with memory_profiler cover them |
| online_migrations | Same job as strong_migrations; the two conflict |
| parallel_tests | Needs one database per process, and the generator only knows the databases it created (`vibedevbox-db drop`), so it could leave some behind. The example runs in under a second |
| rspec-retry | Retrying hides flaky tests. A failed check must stay failed |
| vcr | The API makes no outgoing requests. Add it with the first integration |
| capybara, selenium-webdriver, cuprite | No server-rendered pages: the client is Flutter. The client-to-API flow is `script/e2e` |
| erb_lint, herb, haml_lint, slim_lint, html-proofer, rack-mini-profiler, i18n-tasks | No views and no translations in an API |
| sorbet, sorbet-runtime, tapioca, steep, rbs, rbs-inline | Pick one type checker when the code needs it; two would not agree. Neither has an annotated example to check yet |
| dry-schema, dry-validation | The OpenAPI document is the contract; add them when requests need validation beyond Rails' |
| packwerk, packwerk-extensions, packs-rails | Module boundaries pay off in a larger code base than the example |

## App (Flutter)

`vibedevbox init` adds the app's Dart packages with `flutter pub add`, so Pub picks each version when the project is created; the generator then pins `app/pubspec.yaml` to that exact version. Pub has no minimum release age, so a release published the same day can be picked. `pubspec.lock` records a hash for every package and `flutter pub get --enforce-lockfile` checks it. `app/tool/checks` runs the checks (see `docs/checks.md`). To update a package, change its version, run `flutter pub upgrade PACKAGE`, run `tool/checks`, and review the lockfile diff.

### Installed

| Package or tool | What it does here |
| --- | --- |
| `flutter analyze`, `dart format` | The analyzer (every finding blocks, infos included) and the formatter |
| very_good_analysis | The lint set. It replaces `flutter_lints` and `lints`, which it includes and tightens (documentation on every public member, `package:` imports, 80 columns) |
| import_rules | Import boundaries, in `analysis_options.yaml`: the API client may not import Flutter or the screens. It is an analyzer plugin, so it is **not** in `pubspec.lock` and its own dependencies are not hash-checked |
| dart_code_linter | Cyclomatic complexity, nesting, size, unused files and unused code. A maintained, free stand-in for DCM |
| dependency_validator | Dependencies that are missing, unused or in the wrong section |
| very_good_cli | `very_good packages check licenses`: the licenses of the packages that ship must be on an allowlist (MIT, BSD-2-Clause, BSD-3-Clause, Apache-2.0). `tool/checks` installs version 1.7.0 with `dart pub global activate`; its own dependencies are resolved at that moment and are **not** locked or hash-checked, unlike the app's packages. Offline it works from the pub cache |
| mocktail | Mocks of the API client in widget tests |
| kiri_check | Property-based tests: any title reaches the API unchanged |
| api_validator | The fake API of the tests is checked against `api/openapi/v1.yml`, so mocks cannot drift from the real contract |
| alchemist | Golden images of the screen in three states, with a font that is the same on every machine. Accept a change with `flutter test --update-goldens` after looking at it |
| leak_tracker_flutter_testing | An object that a test leaves undisposed fails the test (`test/flutter_test_config.dart`) |
| flutter_test | Widget tests and the accessibility guidelines (tap target size, labels, contrast) |
| integration_test | The client-to-live-API test that `script/e2e` runs |
| mutation_test | Changes the code one line at a time and checks that a test fails. It takes minutes, so CI runs it on pull requests only: `dart run mutation_test mutation-test.xml`. The file lists the files to mutate; add new ones |
| dart doc | Generates the documentation and fails on a broken link. Only with `tool/checks --docs`: it is more than half of the run time (CI uses it) |
| OSV-Scanner | Known advisories in `pubspec.lock` (CI) |
| Syft | A CycloneDX SBOM of the whole project, Ruby and Dart (CI) |
| oasdiff | Fails a pull request that breaks `api/openapi/v1.yml` for existing clients (CI) |
| gitleaks | Secrets in commits (CI) |

OSV-Scanner, Syft, oasdiff and gitleaks are installed by mise (`mise.toml`, checksums in `mise.lock`) and run only in CI.

Useful by hand: `flutter pub outdated`, `flutter pub deps`, `flutter build linux --analyze-size`, DevTools, `dart run mutation_test`.

### Left out, and why

| Package or tool | Reason |
| --- | --- |
| DCM (dcm.dev) | Commercial license. dart_code_linter covers the same metrics for free; `dart_code_metrics` is discontinued |
| flutter_lints, lints | very_good_analysis includes them |
| custom_lint, custom_lint_builder, clean_code_lints | Only useful to write your own rules or when a plugin needs them; import_rules is a native analyzer plugin |
| riverpod_lint, bloc_lint, bloc_test | The app uses neither Riverpod nor BLoC |
| pana, melos, widgetbook | For published packages, monorepos and component catalogs; the app is none of these |
| architecture_lints, clean_arch_lint, import_lint | Same job as import_rules; one is enough |
| test, mockito, http_mock_adapter, fake_async, clock | `flutter_test` bundles `test`; mocktail replaces mockito; the app uses no Dio, no timers to fake and no clock |
| glados | Does not support Dart 3 (SDK `<3.0.0`); kiri_check replaces it |
| dart_license_checker | Does not support Dart 3 (SDK `<3.0.0`). very_good_cli checks the licenses; OSV-Scanner reports `UNKNOWN` for every Pub package |
| pubguardian | Repeats OSV-Scanner's advisory scan and fails on packages with no recent release, including ones the SDK pins |
| dart_pre_commit | Discontinued. CI runs every check |
| flutter_sast, fluttr_scope, flutter_health_check | Experimental, 0.x, unknown maintainers, and they would run as code in your development environment |
| Semgrep | Needs Python and rules fetched from a registry that changes over time, so a run cannot be reproduced. Revisit with a pinned local rule set |
| patrol, patrol_cli | Support Android, iOS, macOS and web, not Linux. Add it when the app has a mobile target |
| MobSF, Firebase Test Lab | They check mobile builds, and the generator only makes a Linux app |
| golden_toolkit | Discontinued; alchemist replaces it |
| api_validator_dio | The app uses `dart:io`, not Dio |
| json_serializable, build_runner, swagger_dart_code_generator, openapi_generator | They would replace the hand-written client, which already checks every field and says which one is wrong. Generated code is also more to review |
| slang, slang_build_runner, flutter gen-l10n | Translations change how the app is built (ARB files, generated code). Add one when the product needs a second language |
| coverage, benchmark_harness, vm_service, flutter_driver, leak_tracker | `flutter test --coverage` and the leak tooling cover what the app needs; there is nothing yet worth benchmarking; `flutter_driver` is legacy |
__WEB_TOOLS__

## Known exceptions

- **GHSA-47m2-wp7j-p9vc (rubyzip < 3.4.0)** in `api/config/bundler-audit.yml`. Only `license_finder` 7.2.1, its latest release, needs rubyzip below 3. It uses rubyzip to read NuGet (.NET) packages, which a Ruby project never scans, and extracts nothing. Nobody has reviewed this yet: it is dated 90 days from generation, and `bin/checks` fails after that until the date is renewed or the exception is removed. Drop it once `license_finder` supports rubyzip 3.

## What was verified

On 2026-12-06 in the box (Ruby 4.0.10, Rails 8.1.4.1) all gems install and `bin/checks` passes on a new PostgreSQL project. A defect of each kind was injected, one at a time, and the matching check failed: uncovered code, an undocumented method, an N+1 query, a response that differs from the contract, a stale OpenAPI file, a complex method, duplicated code, a dead method, a code smell, a style offense, SQL injection, an unreachable route, a unique validation without an index, a missing index, an unsafe migration, an unused factory, a network call in a spec, an expired exception, a vulnerable gem, a license that is not allowed, a Rails Best Practices warning and a Gemfile that the lockfile does not match. Not verified: MariaDB, the GitHub workflow, `undercover` on a real pull request (it was run against a local commit), and the profiling gems beyond installing them.
