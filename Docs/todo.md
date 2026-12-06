# Implementation tasks

This checklist turns [the implementation plan](implementation-plan.md), [project foundations](research/2026-12-05-project-foundations.md), and [security and agent research](research/2026-12-05-security-agent-ecosystem.md) into a sequence of work. Unchecked items are proposed, not completed. Record actual commands, versions, outcomes, and limitations as work proceeds. Keep code and documentation in English.

A checked item is done within the limits recorded in the [pilot definition](decisions/0001-pilot.md), the [container pilot evidence](evidence/2026-12-05-container-pilot.md) and the [Distrobox evidence](evidence/2026-12-05-distrobox.md). Milestone "Done when" criteria for sections 2 to 5 are **not yet met**.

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
- [ ] Decide the oldest system AppImages must support, build for it, and run the result there.
- [x] Android: extend `saasdevbox-android-setup` to offer the emulator and a system image optionally, after the box user reviews and accepts the SDK terms; test refusal and non-interactive paths without installing components.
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
  - Limit: a run killed outright can leave databases that must be dropped by hand.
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
  - Partial: Workflows written for this repository and generated projects; never run on GitHub.
  - Risk: this repository's workflow builds an image of about 8.6 GB and may exceed a hosted runner's disk or time limits.
- [ ] Document separately how to configure required checks and branch rules on the selected hosting service; verify the gate actually runs on the relevant commit.
  - Partial: Written in the generated `docs/branch-rules.md`; no gate has been verified.
- [ ] Once `ci` and `conventional commits` checks exist and have run successfully for this repository, require them in the `Protect master` ruleset with strict status checks, as in OmaMovie. Verify that a failing check blocks a pull request before claiming the gate works.
- [x] Add initial dependency and secret checks and document their coverage and limitations. Further Dart, native-dependency and gate checks remain open below.

### Security, CI and agent evaluation

- [x] Pilot a Dart advisory gate: compare Pub's existing advisory reporting and OSV-Scanner with the current Ruby checks. Exercise clean and known-vulnerable lockfiles, a transitive dependency, a missing lockfile, and scanner or advisory-service failures; record versions, coverage, exit codes, data sent and exception handling.
  - Result: [proposal and observations](decisions/0002-dart-advisory-gate.md). The gate is not adopted.
- [ ] Run the repository and generated-project workflows for the applicable database choices; record failures, runtime and disk use, including whether the approximately 8.6 GB image fits the runner. Decide on changes from observed results.
- [x] Exercise Rails, Flutter and secret checks with controlled defects and representative warnings. Define blocking warnings and verify exit behavior; missing, skipped or failed-to-start checks must not count as clean. Define reviewed, narrowly scoped, time-limited exceptions and rechecks for outages or confirmed false positives.
  - Limit: exercised locally; the workflow guards have not run on GitHub, and no tool enforces exception review dates.
- [ ] Inventory direct and transitive dependencies, native plugins, build tools and image packages. Review provenance, maintenance, licenses, installation/build code, privileges, lockfiles and updates; compare image scanners including Trivy against the Arch snapshot and document actual coverage before adopting one.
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
