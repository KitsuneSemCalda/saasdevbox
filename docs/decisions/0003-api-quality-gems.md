# Quality, security and test gems in generated APIs

> Since 2026-12-08 the versions are no longer pinned in templates; see [0010](0010-dependencies-by-official-cli.md).

Date: 2026-12-06. Status: **implemented and tested in the box; not run on GitHub**.

## Context

The maintainer asked for a list of about 100 gems (static analysis, supply chain, tests, typing, architecture, performance, templates) to be generated, installed and configured as strictly as possible. Many entries exclude each other (RSpec or Minitest, RuboCop or Standard, Sorbet or Steep, strong_migrations or online_migrations) and some do not apply to an API without views.

## Decision

- **RSpec**, chosen by the maintainer over the Rails default (Minitest). `rails new --skip-test`; the example's tests were rewritten as specs, with a factory, model matchers, a property test and request specs that generate `openapi/v1.yml`.
- **Only what applies** to a Rails API with RSpec, also chosen by the maintainer. The installed list, with what each gem does, and the omitted ones, with the reason for each, are in the generated `docs/tools.md`.
- **Exact pins** (`= x.y.z`) for every added gem, `Gemfile.lock` with checksums (Bundler 4 writes them), `BUNDLE_FROZEN` in CI, and a test that every pin is exact and every gem is documented.
- **One entry point**, `api/bin/checks`, intended to stop at the first failure and treat a tool that cannot run as failed. Tools that print findings but exit 0 (Flog, Flay, Debride) get a threshold in the script. Inspection found that the Debride pipeline suppresses its exit status, so a failure can be missed; correction and failure-path checks remain open in [todo.md](../todo.md).
- **Contract**: rswag-specs generates the OpenAPI file from the specs; Committee validates every response in the specs against it; `bin/checks` fails if the file is stale.

## Alternatives considered

- Minitest, which needs fewer gems and no rewrite: not chosen, by the maintainer.
- Installing every listed gem: rejected for gems that conflict, serve views or gems, or are unmaintained (the omitted list gives dates). Installing unused tools adds supply-chain surface and CI time without a check that could fail.
- Keeping `license_finder` outside the application's bundle: that would hide its dependencies from `bundler-audit`, so it stays in the Gemfile with an explicit exception instead.

## Findings that shaped it

- **Mutant** is under a commercial EULA (a free tier for public open-source projects, per-developer otherwise, installed with a source URL given at purchase). It is not installed: doing so would accept the terms for the user, as with the Android SDK. Revisit if the maintainer holds a license.
- **`license_finder` 7.2.1** (latest as recorded in 2024) requires `rubyzip < 3`; `bundler-audit` reports GHSA-47m2-wp7j-p9vc (fixed in 3.4.0). The template states that the gem uses rubyzip to read NuGet packages. An exception is generated with a review date 90 days after generation; `bin/checks` rejects recognized dates after they pass, but does not establish that every exception has a valid date or has been reviewed. **No person has reviewed this exception.** Review the affected code path and alternatives before accepting the risk; see [todo.md](../todo.md).
  - Inspection on 2026-12-06 (license_finder 7.2.1, rubyzip 2.4.1; read by the assistant, not by a person): rubyzip is used in `package_managers/nuget.rb` (`Zip::File.open` then `read` of one `.nuspec`) and in `package_utils/license_files.rb` and `notice_files.rb` (`glob` and `get_input_stream.read` on license candidates inside a zip). No path calls `extract` or writes an entry to disk, which is what the advisory (path traversal while extracting) needs. The claim "only NuGet" in the exception comment was too narrow: the zip reading of license and notice files is reachable for any package manager that gives an archive as `install_path`. A person still has to review this; the exception stays marked as unreviewed.
  - Decision 2026-12-06 (maintainer, asked as a question): keep the exception for the generator's default, with the maintainer as reviewer of record and the 90-day review date, on the strength of the inspection above. The assistant did not verify it with a second reader; a separately managed `license_finder` was not compared and remains the alternative if the exception is ever refused. Each generated project still carries its own review date and "not yet reviewed" marker for its owner.
- **`active_record_doctor` and `database_consistency`** passed on a defect when run against the development database, which CI does not create; `bin/checks` runs them with `RAILS_ENV=test`.
- `cyclonedx-ruby` (2019) still works but writes CycloneDX 1.1.

## Evidence

2026-12-06, box image with Ruby 4.0.10 and Rails 8.1.4.1, PostgreSQL: all gems install and `bin/checks` passes. A defect of 22 kinds was injected one at a time and the matching check failed each time (the list is in [the generated tools documentation](../../generator/templates/root/docs/tools.md)). `undercover` was exercised against a local commit, failing on an uncovered changed method and passing once covered. Individual fixtures, commands and outputs were not retained in that record; MariaDB and GitHub CI were not verified for these checks. These observations do not establish that failures to launch a tool are detected.

## Revisit when

`license_finder` supports rubyzip 3 (drop the exception); a type checker is wanted (choose one); the project uses MariaDB at scale (strong_migrations' `target_version` is not set); more than one spec file makes `parallel_tests` worth its per-process databases; the maintainer takes a Mutant license.
