# Implementation tasks

This checklist turns [the implementation plan](implementation-plan.md) and [the research findings](research/2026-12-05-project-foundations.md) into a sequence of work. Unchecked items are proposed, not completed. Record actual commands, versions, outcomes, and limitations as work proceeds. Keep code and documentation in English.

## 1. Define the pilot

- [ ] Define the supported Linux host and architecture, target desktop/display environment, engine, and candidate box base image; check the selected Flutter version's supported-platform matrix.
- [ ] Inventory and pin candidate versions and sources for the base image, Distrobox, engine, Ruby, Rails, Flutter, system packages, and database. Record how each is updated and what remains mutable.
- [ ] Specify one synthetic end-to-end flow: create a record through Flutter, persist it through the Rails API, restart the API, and read the record back. Define request/response shape, error behavior, and data cleanup.
- [ ] Compare SQLite and PostgreSQL for the pilot, including migrations, restart persistence, test isolation, operational cost, and likely deployment differences. Select one for the experiment and record when to revisit it.
- [ ] Compare a Distrobox box with a documented native setup and a dev container against the research criteria; retain Distrobox as the starting choice unless practical evidence warrants revisiting it.
- [ ] Decide the generator's CLI, installation/distribution method, project structure, naming rules, and initial Linux platform option. Compare a thin wrapper using framework generators with Rails templates or a template repository.
- [ ] Record the initial decisions, alternatives, sources, and revisit conditions. Keep unsupported platforms and unmeasured claims explicit.

**Done when:** a contributor can identify the exact pilot inputs, success and failure conditions, and outstanding choices without treating the design as validated.

## 2. Build and recreate the box

- [ ] Write the image recipe and Distrobox configuration with only the pilot's required tools and Linux desktop build dependencies.
- [ ] Document host prerequisites, installation, entry, updates, project paths, actual mounts, and persistence. Keep credentials and real customer data out of the shared image and templates.
- [ ] Make the generator available in the box using the chosen distribution method; verify its version and discoverability.
- [ ] From a clean environment, create the box and record versions, setup time, disk usage, host characteristics, and errors. Run tool version checks and `flutter doctor`; record platform-specific warnings.
- [ ] Verify a project directory survives exit and recreation as documented. Check file ownership, network addressing, and graphical desktop access on the chosen host.
- [ ] Recreate from the recorded inputs and document any unresolved package or image drift and recovery steps.

**Done when:** documented setup succeeds on the selected host, tools are usable, and recreation and persistence have observed evidence. Record untested environments separately.

## 3. Implement the smallest complete generator

- [ ] Generate the Rails API and Flutter project using the chosen framework tooling and project-specific configuration; include lockfiles and version information.
- [ ] Validate names and destinations for both ecosystems, reject an existing destination by default, and handle spaces, invalid input, missing prerequisites, and failed subprocesses without shell interpolation of user input.
- [ ] Define and document partial-failure cleanup or recovery without deleting pre-existing user files.
- [ ] Implement the synthetic database-backed API flow and Flutter UI, including a visible unavailable-API error and configurable local API address.
- [ ] Document how to prepare dependencies, migrate or initialize the database, start and stop services, run the client, and remove only the example data.
- [ ] Generate two differently named projects in separate directories and confirm their configuration, databases, and data do not unintentionally interfere.

**Done when:** a contributor following only the generated documentation can create a record, restart the API, and retrieve it from the client in the selected environment.

## 4. Project instructions and verification

- [ ] Generate concise `AGENTS.md` instructions and, after confirming agent-specific loading behavior, a `CLAUDE.md` entry point; do not assume local skill paths or silently distribute skills.
- [ ] Provide task-based skill routing and a place for decisions and evidence. Review any bundled external skill's origin, version, contents, dependencies, permissions, and license before inclusion.
- [ ] Test an equivalent small task with Claude and Codex when each is available; record what each actually reads and does, with limitations. Do not claim support for an untested agent.
- [ ] Add Rails request and database tests, Flutter unit/widget checks, and a controlled client-to-live-API integration test where the selected environment permits it. Test unavailable API and database restart behavior.
- [ ] Demonstrate that a representative integration or authorization test detects a deliberately introduced defect when such behavior exists; restore the code and record the result.
- [ ] Add CI for the tested stack, including lockfile-based dependency installation, migrations, static analysis, tests, and platform builds where runners permit. Document any GUI or integration checks not run in CI.
- [ ] Document separately how to configure required checks and branch rules on the selected hosting service; verify the gate actually runs on the relevant commit.
- [ ] Once `ci` and `conventional commits` checks exist and have run successfully for this repository, require them in the `Protect master` ruleset with strict status checks, as in OmaMovie. Verify that a failing check blocks a pull request before claiming the gate works.
- [ ] Add proportionate dependency and secret checks; document coverage and limitations. Add authentication, cross-account tests, billing, and privacy-specific checks when those features and requirements exist.

**Done when:** checks can be reproduced, exercised failures are observed, and claims about agent and platform support match recorded evidence.

## 5. Pilot and iteration

- [ ] Use the tool on a small SaaS or representative project with bounded real requirements and synthetic development data.
- [ ] Record setup, development and review time, failures, maintenance burden, dependency changes, and model usage when available; do not claim productivity gains without a comparable baseline.
- [ ] Compare the experience with the documented native or dev-container baseline where feasible, using the same task and acceptance criteria.
- [ ] Review instructions, skills, dependencies, and checks for usefulness and maintenance cost; simplify or remove pieces when evidence supports it.
- [ ] Produce a short report of reproducible results, unresolved failures, untested targets, and next priorities. Revisit the box, database, or generator architecture if the pilot fails its criteria.

**Done when:** a second project and a recreated box work as documented, and the pilot report states what is and is not validated.
