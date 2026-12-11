# Container pilot, 2026-12-05

## Update: Arch, PostgreSQL/MariaDB and extra toolchains

Later the same day the base changed to Arch Linux and SQLite was replaced. **The sections below this one describe the earlier Ubuntu/SQLite run**; their method and limits (no Distrobox, virtual display, workflows never run) still apply.

- Image: 8.51 to 8.6 GB. Building the base layers took 530 s and adding the extra toolchains 738 s (one observation each). `test/pilot.sh` took 281 s with warm caches.
- Versions: Ruby 4.0.10, Rails 8.1.4.1, Flutter 3.50.2, PostgreSQL 18.7, MariaDB 13.1.2, OpenJDK 17.0.21. `flutter doctor`: Linux toolchain passes; Android SDK and Chrome missing.
- `test/pilot.sh` passed: 9 CLI tests, then for **each** database: 3 Rails tests, RuboCop, Brakeman (0 warnings), bundler-audit, `flutter analyze`, 6 Flutter tests, release build, `script/e2e`, `script/appimage` and a launch of the AppImage (still running after 8 s). Generating the same name again was refused and the data stayed.
- Deliberate defects and the agent test were not repeated.
- Proton-GE: `cmd /c ver` ran after adding 32-bit libraries (without `lib32-glibc` it failed). The Windows Dart 3.14.2 SDK ran, compiled a console `.exe`, and the `.exe` ran.
- Android: the setup script refused piped input and a "no" answer, installing nothing. Accepting was not tested.
- During testing, the first version of the Android script was run with no input and Google's tool installed `platform-tools` and recorded the license **without any prompt**. This was in a throwaway test home, which was deleted. The script now asks first.
- Found and fixed: databases left by an earlier generation broke the next one with the same name.
- The generated CI YAML parses for both databases but has never run. The repository workflow builds the 8.6 GB image and may exceed a hosted runner's disk or time limits.

Scope: the box image and the generator, run with rootless Podman directly. **Distrobox was not installed, so no box was created with it, and no real desktop session was used.** GUI tests ran on a virtual X display (Xvfb). The GitHub workflows have not run.

Host: x86_64 Omarchy, kernel 7.3.6, 8 threads, 15 GiB RAM, Podman 6.2.1.

## Reproduce

```sh
podman build -t saasdevbox -f box/Containerfile .
podman build -t saasdevbox-test - < test/Containerfile
podman run --rm --userns=keep-id -e HOME=/tmp/home -v "$PWD:/src:ro" saasdevbox-test \
  bash -lc 'mkdir -p "$HOME" && /src/test/pilot.sh'
```

The recorded runs used a home directory mounted from disk instead of `/tmp/home`.

## Measurements

One observation each, with network speed uncontrolled.

| What | Result |
| --- | --- |
| Image build, base image already present | 429 s; 496 s after changing the Ruby version |
| Image size | 4.57 GB |
| Generate a project, empty caches / warm caches | about 30 s / 7 to 8 s |
| `test/pilot.sh`, warm caches | 113 to 115 s |
| Box home after generating and building (caches, gems) | 382 MB |
| One generated project after builds | 555 MB |

Setup time and disk use of a Distrobox box were not measured.

## Results

- Versions in the image: Ruby 4.0.10, Rails 8.1.4.1, Flutter 3.50.2, Dart 3.14.2, SQLite 3.45.1.
- `flutter doctor`: Linux toolchain passes. Android toolchain and Chrome are reported missing, as expected.
- `test/pilot.sh` passed: 6 CLI tests; in a generated project, 3 Rails tests, RuboCop, Brakeman (0 warnings), bundler-audit (no advisories), `flutter analyze`, 6 Flutter tests, a Linux release build and `script/e2e`.
- `script/e2e`: note created in the app, API restarted, note read back, and an error shown with the API stopped.
- Two generated projects on ports 3000 and 3001: a note posted to one did not appear in the other, and survived an API restart.
- Projects were generated and built under paths containing spaces.
- gitleaks 8.30.1 run locally on this repository and on a sample generated project: no findings. No secret was planted, so detection was not exercised.

## Deliberate defects

| Defect | Detected by |
| --- | --- |
| Title validation removed | `bin/rails test` (1 failure, 1 error) |
| List endpoint returns nothing | `bin/rails test`, `script/e2e` |
| Client hides API errors | `flutter test` |

Authorization is not covered: the example has none.

## Problems found and changed

| Problem | Change |
| --- | --- |
| Ruby 4.0.9 first selected; Brakeman reported a critical RCE (CVE-2026-132825) | Ruby 4.0.10 |
| World-writable gem directory made `bundle install` fail, and `rails new` still exited successfully | Per-user `GEM_HOME`; the generator runs `bundle check` |
| `--no-fixtures` is not the Rails flag; placeholder fixtures broke a test | `--no-fixture` |
| Flutter 3.50 deprecates `package:flutter/material.dart` | `package:material_ui` |
| `db:reset` left the SQLite test database without tables (cause not investigated) | `db:schema:load` |
| A failed end-to-end run left rows that broke `bin/rails test` | `script/e2e` uses its own database |
| Builds under a `/tmp` tmpfs hit its disk quota | Test workspace on disk |

## Agents

Same read-only task in a generated project: plan lowering the title limit, list the checks and what needs approval. No implementation task was tried.

| | Claude Code 2.1.337 (claude-sonnet-5-5) | Codex CLI 0.174.0 (gpt-6.1-terra) |
| --- | --- | --- |
| Read through tools | `AGENTS.md`, `CLAUDE.md`, `README.md`, API and client sources | `README.md`, API and client sources |
| Loaded without tools | `AGENTS.md` through `CLAUDE.md` | `AGENTS.md` |
| Result | Correct files, commands and approval rules | Correct files, commands and approval rules |
| Changed files / ran checks | No / no | No / no |

- Claude Code did **not** load any project instructions, even a plain `CLAUDE.md`, for a project under the `/tmp` scratch directory in non-interactive mode. Under the home directory it loaded them. The cause is unknown.
- Both agents ran with the user's global settings, hooks and plugins, which may have influenced them. The task preceded the addition of the skill routing table to the generated `AGENTS.md`.
