# 0010: Official tools add the libraries; templates configure them

Date: 2026-12-08. Decided by the maintainer.

## Context

The generator appended a Gemfile fragment from `generator/templates/` to the project and fed `flutter pub add` from a list of pinned versions there. The maintainer wants templates to enforce the hardest configuration of each library, not to add libraries.

## Choice

- After scaffolding, `bundle add` and `flutter pub add` add the libraries and resolve their versions. The generator holds only the names and whether a gem is loaded.
- Projects still record exact versions: the generator replaces the loose constraint that `bundle add` wrote with the version in `Gemfile.lock`, removes the caret that `pub add` wrote and runs `flutter pub get --enforce-lockfile`. `bundle add --strict` was tried and rejected: Bundler 4.0.20 wrote `= 8.3` for 8.3.1, which installs 8.3.0.
- Gems use `--cooldown=7`. `pub add` has no equivalent.

This replaces the version pins in templates of [0003](0003-api-quality-gems.md) and [0004](0004-flutter-quality-tools.md). The `import_rules` analyzer plugin and `very_good_cli` keep their versions in configuration, because neither is added to the project's dependencies.

## Alternative

Keep the pins and pass them to the official tools. Reproducible and reviewed, but the generator, not the ecosystem's tool, would still choose what a new project gets.

## Verification

2026-12-08: `test/generator_test.rb` (32 runs) and `test/pilot.sh` without `test/shell_test.sh` passed for PostgreSQL and MariaDB in the box image. `test/shell_test.sh` failed two checks unrelated to this change (`mise is activated`, `git keeps its own pager`) against the image then built. Not run on GitHub.

## Consequences

Projects created on different dates can differ. A new release can break a fresh project's own checks, or the generator, without a change here, and nothing detects that until someone generates. Dart packages can be picked on their release day.

## Revisit

If generation breaks because of upstream releases more than occasionally, if a compromised release matters here, or if Pub gains a minimum release age.
