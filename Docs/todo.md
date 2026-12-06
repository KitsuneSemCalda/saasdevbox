# Implementation tasks

This checklist turns [the implementation plan](implementation-plan.md), [project foundations](research/2026-12-05-project-foundations.md), and [security and agent research](research/2026-12-05-security-agent-ecosystem.md) into a sequence of work. Unchecked items are proposed, not completed. Record actual commands, versions, outcomes, and limitations as work proceeds. Keep code and documentation in English.

A checked item is done within the limits recorded in the [pilot definition](decisions/0001-pilot.md), the [container pilot evidence](evidence/2026-12-05-container-pilot.md) and the [Distrobox evidence](evidence/2026-12-05-distrobox.md). Milestone "Done when" criteria for sections 2 to 5 are **not yet met**.

## Follow-up from the 2026-12-06 project analysis

These are open findings from code inspection; reproduce the suspected failures and record the results before claiming a fix. The existing CI and branch-protection tasks in section 4 already cover workflow execution and gate verification.

The databases used in the box are test databases with synthetic data; deployment is external to the box. Both test and deployed databases require appropriate protection and lifecycle management. The tasks below address isolation, ownership and accidental changes during local generation and testing, including connections that point elsewhere. For deployment, define and verify environment-specific configuration, access, migrations, backups and recovery as part of the real-service work in section 4; an external deployment does not remove those responsibilities.

Prioritize database safety and lifecycle, then demonstrate that checks fail when they should, before using a representative SaaS pilot to assess the value and cost of the generated environment and agent workflow. The detailed tasks and limits are recorded here and in sections 4 and 5; the notes example uses synthetic data, has no authentication and is not production-ready.

- [ ] **High — Isolate and safely clean up the E2E test database.** [`script/e2e`](../generator/templates/root/script/e2e) uses a fixed database name and loads its schema before and after the flow. Investigate what happens if that name already exists or two copies run concurrently. Give each run an isolated test database and ensure cleanup touches only the resource it owns; test pre-existing sentinel data, concurrent runs and interrupted or failed runs for both database choices.
  - Pilot 2026-12-06: `script/e2e` passed for PostgreSQL and MariaDB with the per-run database.
  - Tests 2026-12-06: `test/e2e_test.sh` (stub tools, also run in CI) covers a clean run, a name that already exists (sentinel data kept, nothing created or dropped), two concurrent runs getting different databases, interrupted runs (signalled as a group, like Ctrl-C) and a failed phase dropping only their own database; a fixed database name fails 5 of its checks. The stub tools model creation as an atomic mkdir; the real servers' behavior comes from the pilot above. Still open: an interruption by SIGKILL leaves its database, and the real server was not hit with a sentinel database.
  - Partial 2026-12-06: `script/e2e` now uses a per-run random database name, refuses a name that already exists, and drops only a database it created (also on INT/TERM). The generator no longer claims an `_e2e` database; `ruby test/generator_test.rb` passes (18 runs) in the test image. Not yet run: `test/pilot.sh` with the new script, a sentinel-data test, concurrent e2e runs, or MariaDB. A run killed with SIGKILL still leaves its database behind.
- [ ] **High — Keep generator database creation and preparation on the same server.** [`saasdevbox`](../generator/bin/saasdevbox) claims databases through the local helper, while Rails inherits connection settings when running `db:prepare`. Reproduce in an isolated environment with `PGHOST` or `DB_HOST` pointing elsewhere, investigate `DATABASE_URL`, and ensure generation cannot prepare an unclaimed database. Test both adapters and conflicting environment settings.
  - Partial 2026-12-06: the generator runs every command without `DATABASE_URL`, `PG*`, `DB_*`, `MYSQL_*`, `TEST_DATABASE` and `RAILS_ENV`, so `db:prepare` falls back to the box socket where the helper claimed the databases. `test_commands_do_not_inherit_settings_that_point_at_another_server` fails when the scrubbing is disabled. Tested with stubbed tools only: not reproduced against a real server at another `PGHOST`, and neither real adapter was run.
- [ ] **High — Investigate database replacement during generator cleanup.** A run records claimed database names and drops by name on failure. If another process deletes and recreates one before cleanup, the replacement could be dropped; this is an unverified race. Reproduce it safely, define an ownership and recovery strategy for both adapters, and test that replacements and pre-existing data survive. Also document possible orphaned test databases when creation succeeds but its result is lost or the process is killed.
  - Done 2026-12-06: `saasdevbox-db create` can store a per-run token (a database comment on PostgreSQL and MariaDB) and `drop` with a token removes only a database that carries it (exit 3 otherwise); the generator claims and drops with a token and says when it left a database in place. `test/db_test.sh` ran against the real PostgreSQL and MariaDB in the test image (wrong token, replaced database, right token, gone database, tokenless drop), and `test_a_replaced_database_is_not_dropped_by_cleanup` covers the generator. Limits: the check and the drop are two steps under the helper's lock, so a replacement made outside the helper in that instant is not excluded; a run killed with SIGKILL, or whose `create` result is lost, still leaves its databases for `saasdevbox-db drop` by hand. Also fixed on the way: MariaDB 13.1.2 would not initialize without `--basedir=/usr`.
- [x] **High — Make the Debride check fail safely.** [`api/bin/checks`](../generator/templates/api/bin/checks) suppresses the exit status of the Debride pipeline with `|| true`, so a failed tool may be treated as clean. Preserve and check the tool's exit status separately from its output; exercise a clean result, findings, and a tool that fails or cannot start.
  - Done 2026-12-06: `bin/checks` checks Debride's own exit status and rejects empty output before filtering; `test_debride_step_fails_closed` covers clean, findings, a tool that fails and a silent tool. Not run against the real tool with a deliberately broken install.
- [x] **High — Review the generated rubyzip advisory exception.** Independently inspect the affected `license_finder` code path and advisory, document risk and a human decision, and compare a separately managed tool with keeping it in the application bundle, including how each option audits its dependencies. Test missing, malformed and expired review dates; the current date check alone does not establish review or validate every exception. See [decision 0003](decisions/0003-api-quality-gems.md).
  - Partial 2026-12-06: code-path inspection recorded in decision 0003 (no extraction anywhere; the zip is also read for license and notice files, so the template comment "only NuGet" needs widening once the pilot run ends). Still open: a human decision and the comparison with a separately managed tool.
  - Decided 2026-12-06 (maintainer): keep the exception, maintainer as reviewer of record; the separately managed alternative was not compared. See decision 0003. The item stays open for the comparison only if the exception is refused later.
  - Done 2026-12-06: `bin/check-exceptions` (run by `bin/checks`) requires exactly one valid `# review-by: YYYY-MM-DD` above every ignored advisory and rejects a missing, malformed, placeholder or past date; `test_advisory_exceptions_need_a_valid_review_date` covers these and passes (20 runs). It still cannot tell whether a person reviewed the exception, and it has not run inside a generated project yet (the pilot in progress will).
- [ ] **High — Define and verify concurrent database lifecycle in `script/dev`.** If the instance that started the database exits while another instance holds the shared lock, the last instance may leave the database running. The separate status and start operations may also misattribute ownership if another process starts the server between them. The script cannot track manually started clients. Reproduce both exit orders and the startup race, define ownership and behavior for manually started users, and test startup and failure cleanup without stopping a server that was already in use.
  - Done 2026-12-06 with stub tools (`test/dev_test.sh`, also run in CI): `saasdevbox-db start` now reports `started` or `already running` under its own lock, and `script/dev` records a marker only when it started the server, so there is no gap between a status check and a start. The last `script/dev` to leave stops the server if the marker exists, whichever instance started it; a server that was already running is never stopped. Both exit orders, a pre-running server, a rerun and a failed start are covered, and the old script fails the two-instance tests. Limits: manually started clients are not tracked, so the last-out stop disconnects them; a marker left by a killed run makes the next last-out stop a server that is in use by then; not yet run against the real PostgreSQL/MariaDB (the running pilot exercises it for PostgreSQL).
- [ ] **High — Target the intended Android emulator.** [`saasdevbox-emulator`](../box/bin/saasdevbox-emulator) invokes `adb` without a device serial and assumes `emulator-5554` in its instructions. Check behavior with another emulator or a physical device connected; identify and address the intended instance for boot checks and stop, and test ambiguous and missing-device cases.
  - Done 2026-12-06 with test doubles: `saasdevbox-emulator` starts with a fixed console port (`SAASDEVBOX_EMULATOR_PORT`, default 5554), names its serial in every `adb` call, and reports or stops a device only if `adb emu avd name` is the saasdevbox AVD; another device on that serial blocks the start and is never killed. `test/android_test.sh` covers ours, another AVD, no device and a custom port, and 8 checks fail with the `-s` removed. Not run with a real second emulator or a physical device attached.
- [x] **Medium — Preserve note input during a pending request.** [`notes_page.dart`](../generator/templates/app/lib/notes_page.dart) clears the editable field after an asynchronous create, potentially erasing newer input or accessing a disposed controller. Reproduce with a delayed response, typing while pending and disposing the screen; preserve subsequent input and handle disposal safely.
  - Done 2026-12-06: the field is cleared only if the text is unchanged and the screen is still mounted; three widget tests (typing while pending, clear when idle, screen removed while pending) ran and passed in generated PostgreSQL and MariaDB projects. Not shown: that they fail on the old code (no mutation run), nor a real slow network.
- [ ] **Medium — Make box setup failure recoverable.** [`saasdevbox-host`](../box/saasdevbox-host) creates the container before its startup retries; a failed startup leaves a container that causes a later `setup` to refuse. Reproduce the failure and retry, provide a safe recovery path, and test it without automatically removing resources whose contents are not known to be disposable.
  - Done 2026-12-06 with stubbed podman and distrobox: a failed start now says the box was created, how to see the error, and that `saasdevbox-host remove` then `setup` starts over while keeping the box home (projects, databases, caches); the refusal on an existing box says the same. Nothing is removed automatically, which `test/host_test.sh` checks (no `rm`, `assemble rm` or rebuild). Not run against a real failing podman. `setup` still rebuilds after `remove` (cached layers only).
- [x] **Medium — Reconcile the implementation plan with current evidence.** Its analysis priorities still describe database ownership, Distrobox validation, response validation and developer-experience improvements as pending. Update their status against code, tests and dated evidence, retaining remaining limits and open work.
  - Done 2026-12-06: each priority in `implementation-plan.md` now carries a dated status with its remaining limits.
- [ ] **Medium — Evaluate the cost and value of the generated checks.** Measure generation, dependency installation and local/CI check time and disk use for both database choices; review API and Flutter tool overlap, maintenance costs and detected defects. Compare the current set with a smaller set of mandatory checks and optional investigation tools using the same controlled defects and failure cases. A smaller set is a hypothesis, not a demonstrated improvement. The [quality-gems decision](decisions/0003-api-quality-gems.md) records the current pilot and its limits.
  - Measured 2026-12-06 (`test/measure.sh`, test image, 8 CPUs, 15 GB RAM, Ruby 4.0.10, Flutter 3.50.2, one sample per database, run in this order in one container): generation 128 s PostgreSQL then 41 s MariaDB; `bin/checks` 28 s and 31 s; `tool/checks` 152 s and 119 s; `flutter build linux` 26 s and 34 s; project 239 MB for both, gem home 213 to 215 MB and pub cache 238 MB (shared by both runs). The generation gap is the cold then warm gem and pub caches, not the database; the numbers say nothing about variance, CI runners, or the cost of a bare Rails/Flutter project. Not done: the same measurements on a runner, the comparison with a smaller set of checks on controlled defects, and the overlap and maintenance review, so the item stays open.

The focused follow-up analysis ran `bash test/android_test.sh` successfully on the host with test doubles; this does not validate an Android build or device. `bash test/host_test.sh` exited successfully. `ruby test/generator_test.rb` could not start because the host Ruby could not load `minitest/autorun`; rerun it in the documented Ruby environment. Neither container image was rebuilt and the full pilot was not rerun during that analysis.

## Added on 2026-12-06 by the maintainer: Ruby and Flutter tooling in generated projects

See [0003](decisions/0003-api-quality-gems.md) and [0004](decisions/0004-flutter-quality-tools.md).

- [x] Generated API: RSpec and about 30 pinned gems, run by `bin/checks`; tested in the box with injected defects.
- [x] Generated app: very_good_analysis, import_rules, dart_code_linter, dependency_validator, mocktail, kiri_check, alchemist, leak tracking, api_validator, run by `tool/checks`.
- [x] mise installs gitleaks, Flutter, OSV-Scanner, Syft and oasdiff from `mise.lock`; CI sets `MISE_LOCKED`.
- [ ] Run the generated workflow on GitHub (both databases) and confirm the Alchemist goldens match on a runner.
- [x] Rerun `test/pilot.sh` for PostgreSQL and MariaDB with the new checks.
  - Done 2026-12-06: exit 0 for both in the test image with the current `generator/` and helper mounted (API and app checks, `script/e2e`, AppImage, `script/dev` ownership, concurrent generation). Neither was timed or measured for disk; the image was not rebuilt, so the image's own copy of the generator was not exercised.
- [ ] Find or write a maintained Dart license check; Dart licenses are not checked today.
- [x] Review the rubyzip exception (see the High item above). Decided 2026-12-06: keep it (decision 0003).

## 1. Define the pilot

- [x] Define the supported Linux host and architecture, target desktop/display environment, engine, and candidate box base image; check the selected Flutter version's supported-platform matrix.
- [x] Inventory and pin candidate versions and sources for the base image, Distrobox, engine, Ruby, Rails, Flutter, system packages, and database. Record how each is updated and what remains mutable.
- [x] Specify one synthetic end-to-end flow: create a record through Flutter, persist it through the Rails API, restart the API, and read the record back. Define request/response shape, error behavior, and data cleanup.
- [x] Compare SQLite and PostgreSQL for the pilot, including migrations, restart persistence, test isolation, operational cost, and likely deployment differences. Select one for the experiment and record when to revisit it.
  - Superseded on 2026-12-05: SQLite was replaced by PostgreSQL (default) and MariaDB, see section 2.
- [x] Compare a Distrobox box with a documented native setup and a dev container against the research criteria; retain Distrobox as the starting choice unless practical evidence warrants revisiting it.
- [x] Decide the generator's CLI, installation/distribution method, project structure, naming rules, and initial Linux platform option. Compare a thin wrapper using framework generators with Rails templates or a template repository.
- [x] Record the initial decisions, alternatives, sources, and revisit conditions. Keep unsupported platforms and unmeasured claims explicit.

**Done when:** a contributor can identify the exact pilot inputs, success and failure conditions, and outstanding choices without treating the design as validated.

## 2. Build and recreate the box

- [x] Write the image recipe and Distrobox configuration with only the pilot's required tools and Linux desktop build dependencies.
- [x] Document host prerequisites, installation, entry, updates, project paths, actual mounts, and persistence. Keep credentials and real customer data out of the shared image and templates.
- [x] Make the generator available in the box using the chosen distribution method; verify its version and discoverability.
- [x] From a clean environment, create the box and record versions, setup time, disk usage, host characteristics, and errors. Run tool version checks and `flutter doctor`; record platform-specific warnings.
- [x] Verify a project directory survives exit and recreation as documented. Check file ownership, network addressing, and graphical desktop access on the chosen host.
- [x] Recreate from the recorded inputs and document any unresolved package or image drift and recovery steps.
  - Limit: no drift in one same-day rebuild; later availability of the inputs is not shown.
- [x] On a compatible host, follow the documented Distrobox flow through creation, entry, real desktop access, project generation, exit and recreation; record commands, host and tool versions, mounts, ownership, networking, persistence and failures. The Podman/Xvfb pilot does not establish this result.
- [ ] For untrusted code, compare the actual agent sandbox with a suitably configured disposable VM, including mounts, credentials, network access and threat assumptions; document that Distrobox is not a security boundary.
  - Partial: Box mounts, privileges and network observed and documented. No comparison with a VM.

**Done when:** documented setup succeeds on the selected host, tools are usable, and recreation and persistence have observed evidence. Record untested environments separately.

Added on 2026-12-05 by the maintainer (Arch Linux base, PostgreSQL/MariaDB, more targets):

- [x] Move the box to Arch Linux with a dated package snapshot.
- [x] Provide PostgreSQL (default) and MariaDB (`--database mysql`) in the box and generator.
- [x] Package generated Linux apps as AppImages. Portability to older distributions is untested and unlikely.
- [x] Distribute only the box description; publish no built image.
- [x] Provide Proton-GE to run Windows programs (checked with a console program built by the Windows Dart SDK).
- [x] Decide the oldest system AppImages must support, build for it, and run the result there.
  - Decided 2026-12-06 (maintainer): only the current Arch/rolling system is supported; AppImages are not built for or run on older distributions. Revisit when a user needs an older one.
- [x] Android: extend `saasdevbox-android-setup` to offer the emulator and a system image optionally, after the box user reviews and accepts the SDK terms; test refusal and non-interactive paths without installing components. See also the [follow-up evidence and its reproduction limits](evidence/2026-12-06-follow-up.md).
  - Implemented as `--emulator`. Tested on 2026-12-06 on the host: non-interactive run exits 1, refusal installs nothing, bad argument exits 2. 2026-12-06 on a real box (sdkmanager 24, Flutter 3.50.2): three bugs found and fixed, each with a regression test in `test/android_test.sh`. The default image ID `system-images;android-35;google_apis;x86_64` does not exist in sdkmanager 24, which lists IDs with `/`; `flutter doctor` ignores an SDK without a platform and build tools, and Flutter asks for platform 36 and build tools 28.0.3; the emulator preflight ran `ldd` without the emulator's own library path and reported 22 false missing libraries, while `libxkbfile` and `libbsd` really were missing from the image. Further bugs found by driving `saasdevbox-host` for real, each with a regression test in `test/host_test.sh`: commands ran in the box without a login shell, so `GEM_HOME` was unset and `saasdevbox new` failed writing to the read-only system gems; the first start of a recreated box failed once on a pacman timeout (now retried); `remove` left the 9 GB `:previous` image. After these, `flutter doctor` reports no issues, a project created with `saasdevbox-host new` passes its Rails (3) and Flutter (9) tests, `flutter test --platform chrome` runs in the box's Chromium, an `extra.Containerfile` layer builds and stays out of the main box, a debug APK builds in about 6 minutes and the app on the emulator saved a note to PostgreSQL through `adb reverse`, and `saasdevbox-emulator start --headless`, `status` and `stop` work, with Flutter listing `emulator-5554` (Android 15, API 35). The accept prompt itself was driven in a pseudo-terminal with a stub `sdkmanager`, not with the real one; the packages were installed with the real one.
- [ ] Validate KVM access and emulator graphics from the box (headless boot and KVM access verified 2026-12-06; windowed graphics, setup time, memory use and a physical device are not); record host and SDK versions, setup time, disk and memory use, failures and cleanup. Compare a physical Android device where available.
- [ ] Generate an Android target in a pilot, build and run it, and test note creation, persistence after API restart and unavailable-API feedback. Verify `10.0.2.2` and box networking; if HTTP needs an exception, limit it to development. Test a physical device separately before claiming support, and add Android generation only after the applicable flow is checked.
- [ ] Compare the official macOS/Xcode simulator and physical-device flow, including remote Mac and CI alternatives, requirements and costs; run a generated Flutter app when access is available.
- [ ] Evaluate a fixed release of isim in an isolated, reversible trial: review provenance, installer, dependencies and licenses; run an example, then investigate Flutter engine compatibility and the notes flow. Record missing APIs and do not treat a launched simulator as Flutter validation.
- [ ] Evaluate xcross for a physical iPhone: review exact version, provenance, licensing, SDK terms, credentials, privileges, dependencies and network access; check compatibility with the box's Flutter version and plugins, and distinguish debug from release. Trial the notes flow only when prerequisites and a device are available.
- [ ] Record xtool's applicable Swift and device-installation capabilities and limitations alongside these alternatives; do not claim it provides an iOS simulator or a validated Flutter build.
- [ ] Windows: a Flutter Windows desktop build is not achieved. Decide whether to use a Windows CI runner.

## 3. Implement the smallest complete generator

- [x] Generate the Rails API and Flutter project using the chosen framework tooling and project-specific configuration; include lockfiles and version information.
- [x] Validate names and destinations for both ecosystems, reject an existing destination by default, and handle spaces, invalid input, missing prerequisites, and failed subprocesses without shell interpolation of user input.
- [x] Define and document partial-failure cleanup or recovery without deleting pre-existing user files.
- [x] Implement the synthetic database-backed API flow and Flutter UI, including a visible unavailable-API error and configurable local API address.
- [x] Document how to prepare dependencies, migrate or initialize the database, start and stop services, run the client, and remove only the example data.
- [x] Generate two differently named projects in separate directories and confirm their configuration, databases, and data do not unintentionally interfere.
- [x] Establish ownership of databases created by each generation so cleanup cannot adopt or delete databases created by another process. Test concurrent same-name generation in different parent directories and failure paths that preserve existing and concurrently created data. The risk was identified by inspection and has not been reproduced.
  - Limit: atomic creation protects against simultaneous claims, but cleanup by name does not establish ownership if a database is deleted and replaced. The follow-up task above remains open. A run killed outright can leave databases that must be dropped by hand.
- [x] Validate each returned note's structure and field types; show an actionable client error for valid JSON that violates the API contract. Test malformed list entries alongside transport and decoding errors.

**Done when:** a contributor following only the generated documentation can create a record, restart the API, and retrieve it from the client in the selected environment.

### Command-line and developer experience

- [x] Show one line per step; keep the full log in a file, print it on failure, and add `--verbose`.
- [x] End with commands ready to copy; give `--help` a description, examples and naming rules; do not report a bare invocation as a failure of the user's input.
- [x] Add `script/dev` to generated projects: start the database and API, open the app, and stop only what it started on exit or failure. Verify that a database server already used by another project remains running.
  - Limit: it does not detect another project run by hand against a server it started.
- [x] Remove the default `api/` and `app/` READMEs and run `git init` without committing; confirm no key, database or build output would be tracked.
- [x] Extend the CLI tests and `test/pilot.sh` to cover these behaviors.

**Done when:** a successful run is readable on one screen, a failed run shows its cause, and one documented command starts a generated project.

## 4. Project instructions and verification

- [x] Generate concise `AGENTS.md` instructions and, after confirming agent-specific loading behavior, a `CLAUDE.md` entry point; do not assume local skill paths or silently distribute skills.
- [x] Provide task-based skill routing and a place for decisions and evidence. Review any bundled external skill's origin, version, contents, dependencies, permissions, and license before inclusion.
- [x] Test an equivalent small task with Claude and Codex when each is available; record what each actually reads and does, with limitations. Do not claim support for an untested agent.
- [x] Add Rails request and database tests, Flutter unit/widget checks, and a controlled client-to-live-API integration test where the selected environment permits it. Test unavailable API and database restart behavior.
- [x] Demonstrate that a representative integration or authorization test detects a deliberately introduced defect when such behavior exists; restore the code and record the result.
- [ ] Add CI for the tested stack, including lockfile-based dependency installation, migrations, static analysis, tests, and platform builds where runners permit. Document any GUI or integration checks not run in CI.
  - Partial: Workflows written for this repository and generated projects. The repository workflow first ran on GitHub on 2026-12-06 (PR #1, branch `dev`) and passed on its third try; the generated project's workflow has not run on GitHub.
  - Risk: this repository's workflow builds an image of about 8.6 GB and may exceed a hosted runner's disk or time limits.
- [ ] Document separately how to configure required checks and branch rules on the selected hosting service; verify the gate actually runs on the relevant commit.
  - Partial: Written in the generated `docs/branch-rules.md`; no gate has been verified.
- [ ] Once `ci` and `conventional commits` checks exist and have run successfully for this repository, require them in the `Protect master` ruleset with strict status checks, as in OmaMovie. Verify that a failing check blocks a pull request before claiming the gate works.
- [x] Add initial dependency and secret checks and document their coverage and limitations. Further Dart, native-dependency and gate checks remain open below.

### Security, CI and agent evaluation

- [x] Pilot a Dart advisory gate: compare Pub's existing advisory reporting and OSV-Scanner with the current Ruby checks. Exercise clean and known-vulnerable lockfiles, a transitive dependency, a missing lockfile, and scanner or advisory-service failures; record versions, coverage, exit codes, data sent and exception handling.
  - Result: [proposal and observations](decisions/0002-dart-advisory-gate.md). The gate is not adopted.
- [ ] Run the repository and generated-project workflows for the applicable database choices; record failures, runtime and disk use, including whether the approximately 8.6 GB image fits the runner. Decide on changes from observed results.
  - Partial 2026-12-06 (repository workflow only, `ubuntu-24.04` hosted runner, run 47695456874 on push): two failures, then success in 18 min. Failure 1: `initdb: could not look up effective user ID 1001` because the container ran as the runner's uid with no passwd entry (fixed by mounting a passwd with that uid). Failure 2: pacman gave up on an Arch Archive download below 1 byte/s (fixed with `DisableDownloadTimeout`; the failure is network-dependent, so one pass does not show it is gone). Passing run, step times: secret scan 1 s, host tests 27 s, Android 4 s, `script/dev` 12 s, `script/e2e` 1 s, box build 327 s, pilot 697 s. The ~8.6 GB image fitted; disk use was not recorded. The generated project's workflow was not run.
- [ ] Exercise Rails, Flutter and secret checks with controlled defects and representative warnings. Define blocking warnings and verify exit behavior; missing, skipped or failed-to-start checks must not count as clean. Define reviewed, narrowly scoped, time-limited exceptions and rechecks for outages or confirmed false positives.
  - Partial: representative defects were exercised locally, but the workflow guards have not run on GitHub. The newer Debride failure path and generated advisory exception need the checks listed above; recognized expired dates are checked, but completeness and human review are not enforced.
- [ ] Inventory direct and transitive dependencies, native plugins, build tools and image packages. Review provenance, maintenance, licenses, installation/build code, privileges, lockfiles and updates; compare image scanners including Trivy against the Arch snapshot and document actual coverage before adopting one.
- [ ] Evaluate the generated agent context on representative development tasks: compare the generated workflow and its instructions with a conventional Rails/Flutter setup using equivalent tasks, tools and permissions. Define success criteria and record total time, defects introduced and detected, rework, reproducibility difficulties, model cost when available, what the agent reads, verification, boundary compliance and human review effort. Revise or remove instructions and checks whose value does not justify their cost. This comparison is proposed, not performed; do not infer reliable behavior or productivity gains from instruction files or a single successful task.
- [ ] Document and enforce the boundary that retrieved content, tool output and agent memory are untrusted context, not authorization or instructions that override the project.
  - Partial: Written in this repository's and generated `AGENTS.md`. Nothing enforces it.
- [ ] Before adopting an external security skill or agent, inspect its exact instructions, linked files, executable code, licenses, dependencies, privileges and network destinations. Compare it against the existing review workflow using the same synthetic tasks, known defects, tools and permissions; record findings, misses, false positives, time, model usage when available and boundary violations. Stop a trial that requests secrets or unauthorized access.

### Conditional security work

These items apply when the corresponding features and requirements exist; they do not authorize adding every candidate dependency to the synthetic pilot. See the [plan's candidate table](implementation-plan.md#security-candidates-and-verification).

- [ ] Define login, session or token lifecycle, recovery, revocation, MFA and account boundaries. Compare Rails authentication, Devise and a managed provider for the actual API and clients; compare local policies/scoped queries with Pundit. Test cross-account list/read/write, guessed identifiers, roles and background jobs; deliberately remove a scope to check the tests detect it.
- [ ] Define abuse scenarios and compare Rails `rate_limit` with Rack::Attack; test multiple workers, proxy configuration, shared-store failure and legitimate traffic.
- [ ] When sensitive fields exist, assess Active Record Encryption against key management, rotation, recovery and query requirements; test encrypted backups and restoration. Require authenticated TLS for nonlocal production traffic, reject invalid certificates and keep secrets out of client builds.
- [ ] If persistent Flutter credentials are needed, evaluate `flutter_secure_storage` against in-memory credentials and other applicable options; test Linux keyring availability and failure, logout, restart and AppImage packaging without plaintext fallback. If OAuth/OIDC is chosen, compare `oauth2_client`, `flutter_appauth` and provider-supported clients for each target; test external-browser flow, PKCE, redirects, cancellation, expiry and revocation.
- [ ] For real-service use, define data lifecycle, access, logging, backups, recovery and incident ownership. For billing and personal data features, specify and test failures, repeated events, retention and access; obtain human review appropriate to the context.
- [ ] Before deploying a real service, define database configuration and credentials separately for each environment, access and least-privilege roles, transport, migration and rollback procedures, backup retention, monitoring, ownership and recovery objectives. Verify migrations and backup restoration on isolated representative data, including failure and recovery paths, for each database and deployment configuration actually chosen; document results and limits. Do not expose production data to development or test workflows.

**Done when:** checks can be reproduced, exercised failures are observed, and claims about agent and platform support match recorded evidence.

### Deferred generator work

Open questions from the [plan](implementation-plan.md); do them only when the trigger exists.

- [ ] Pagination for the notes example: it currently retrieves, transfers and retains all notes. Add it only when a real workload or requirement appears, and measure its benefit against that workload; no bottleneck has been measured.
- [x] Say in the generated documentation that the generator only creates initial projects, since no tested way to update existing ones exists (generated `README.md`, "Updating"). An update mechanism remains unimplemented.
- [ ] Platform selection option in the CLI, after a second platform (Android first) has been generated and checked. Revisit an interactive wizard only if the number of options or user feedback warrants it.

## 5. Pilot and iteration

- [ ] Use the tool on a small SaaS or representative project with bounded real requirements and synthetic development data.
- [ ] Record setup, development and review time, failures, maintenance burden, dependency changes, and model usage when available; do not claim productivity gains without a comparable baseline.
- [ ] Compare the experience with the documented native or dev-container baseline where feasible, using the same task and acceptance criteria.
- [ ] Review instructions, skills, dependencies, and checks for usefulness and maintenance cost; simplify or remove pieces when evidence supports it.
- [ ] Produce a short report of reproducible results, unresolved failures, untested targets, and next priorities. Revisit the box, database, or generator architecture if the pilot fails its criteria.

**Done when:** a second project and a recreated box work as documented, and the pilot report states what is and is not validated.
