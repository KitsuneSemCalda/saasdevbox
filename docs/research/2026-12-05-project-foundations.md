# Project foundations and first implementation path

Research date and access date: 2026-12-05. Scope: documentary comparison and a read-only local tool-availability check. No application, image, container, or benchmark was built or run. This is a bounded investigation, not a complete ecosystem survey or a validation of the proposed product.

Later work: the [container pilot](../evidence/2026-12-05-container-pilot.md) and [Distrobox evidence](../evidence/2026-12-05-distrobox.md) record experiments after this research, including a Linux desktop flow on one host. Their results and limits supersede statements below about evidence missing at research time.

## Decision and hypotheses

A reasonable first pilot is a reusable Distrobox environment plus a thin local project generator that invokes the standard Rails and Flutter generators and adds only the project-specific files needed for one end-to-end flow. This remains a hypothesis until recreated and tested on a real desktop. Rails and Flutter are the project's selected starting stack; this research does not establish that they are the best choice for every SaaS.

Criteria for comparison: a user can recreate the environment, work on multiple independent projects, run a Rails API and Flutter desktop client with a persistent database, understand generated files, run tests, and continue using their preferred agent. Weigh installation and maintenance burden, version drift, portability, and actual failures against those outcomes. For the first pilot, use synthetic data and one Linux desktop target. A second project and clean recreation must work before calling the approach reusable.

Hypotheses and disconfirming observations:

1. **Distrobox is useful for the requested reusable workstation.** If GUI integration, filesystem ownership, recreation, or project isolation fails on the chosen host, compare the same flow using a native setup and a dev container. A working box alone does not demonstrate improved setup time or portability.
2. **A thin generator can reuse framework tooling.** If a reproducible project cannot be generated without extensive fragile edits, compare Rails application templates or a maintained template repository before adding a separate generation framework.
3. **A minimal database-backed flow tests the integration.** Creating a synthetic record in Flutter, restarting the API, and reading it back exercises client, API, and persistence. Failure or an unavailable GUI leaves end-to-end validation pending; a mocked widget test is not a substitute.
4. **Agent instructions can be reused.** A small task in separately generated projects should show whether each agent finds and applies the intended instructions. A file's presence does not prove it was loaded or followed.

## Findings and alternatives

### Environment and integration

Distrobox's [assemble documentation](https://github.com/89luca89/distrobox/blob/main/docs/usage/distrobox-assemble.md) describes a configuration file for creating boxes, including image and home settings. [WebDevBox's README](https://github.com/akitaonrails/webdevbox#readme) describes an Arch-based image with development tools and shows both a shared and a separate home. Its broad package selection is inspiration for the workflow, not evidence that every package belongs in this project. A separate home is not equivalent to complete separation from host files; document the actual mounts.

The [Dev Container specification overview](https://containers.dev/overview) describes development metadata associated with a container configuration. Compared on the same criteria, a dev container is a credible per-project alternative; a documented native install is the lowest-infrastructure baseline. Both require their own setup and validation. Distrobox is provisionally preferred because a reusable workstation is an explicit project goal, not because these sources prove it is faster or more reproducible. No version or distribution has been selected or measured.

Flutter's [Linux setup guide, Set up tooling and Validate your setup](https://docs.flutter.dev/platform-integration/linux/setup) identifies the native compiler, build tools and GTK development dependencies and recommends `flutter doctor`. The [supported-platform matrix](https://docs.flutter.dev/reference/supported-platforms), inspected for Flutter 3.50, lists Linux support by distribution and architecture. It does not establish that a particular container image, host, display server, or graphics configuration works. Check the matrix for the version selected for the pilot. Desktop display, permissions, API addressing, and project path persistence need a real test.

### Generator and database

The Rails [API-only guide, Creating a New API Application](https://guides.rubyonrails.org/api_app.html) documents `rails new --api` and its omission of browser-oriented features. The [Rails generators and templates guide](https://guides.rubyonrails.org/generators.html) documents built-in generators and local application templates. Flutter's [CLI reference](https://docs.flutter.dev/reference/flutter-cli) documents `flutter create`, `analyze`, `test`, and `run`. This supports trying a small wrapper around existing tools; it does not establish that their generated defaults are suitable without review. Names and destination handling must respect both tools' constraints. Avoid interpolating user input into shell commands.

For a first persistence experiment, compare SQLite's simpler embedded setup with PostgreSQL as a locally managed service. SQLite can reduce setup for the pilot; PostgreSQL can expose a client/server workflow and behaviors that an eventual deployment may need. Neither is selected as the production database. Record differences, startup and cleanup, migration behavior, test isolation, and persistence after restart before deciding. A separately managed service avoids assuming nested containers work. [Docker Compose's service and volume model](https://docs.docker.com/compose/intro/compose-application-model/) is another option if a service is needed; its documentation alone does not validate Podman, nested engines, or this project's host networking.

### Verification and agent context

Flutter's [integration-test guide](https://docs.flutter.dev/testing/integration-tests) documents desktop integration tests, but does not prove a test in this project reaches a live Rails API or database. An end-to-end pilot must explicitly start and stop its own controlled backend and test database, use synthetic records, and verify persistence and an unavailable-API error. Rails request tests and Flutter widget tests provide narrower, faster checks.

GitHub's [branch protection documentation](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches) describes required checks as repository settings. A workflow file alone cannot establish that a gate blocks merges. CI platform, available runners, GUI requirements, and branch settings remain to be checked in the actual repository.

Agent-specific discovery differs by tool and installation. The repository currently provides `CLAUDE.md` pointing to `AGENTS.md`; the generated project needs a separate observed check with each agent it claims to support. Installed skills and their licenses, versions, and invocation mechanisms may differ. Prefer instructions that point agents to available skills over silently bundling local copies.

## Local observation

On 2026-12-05, `command -v` found Podman, Docker, Ruby, and Git in this session's PATH; Distrobox, Rails, and Flutter were not found. This is only a PATH check: it does not establish installed versions, container engine operation, host-wide absence, display capabilities, or whether tools exist inside another environment. No installation or container execution was attempted.

## Foundation, limits, and stopping point

The relevant foundations are integration and acceptance testing (observable behavior at component boundaries), configuration management (recording inputs and recreating environments), and dependency management (tracking what must be maintained). The official product documentation above establishes described interfaces and requirements, not empirical reliability or comparative productivity. All sources are vendor or project documentation, versions are rolling unless stated, and publication/update dates are not consistently identified. They share no claim of independent experimental comparison.

Research stopped after inspecting the project plan, the upstream WebDevBox, Distrobox, Rails, Flutter, Dev Container, Compose, and GitHub documentation and checking local command availability. The decisive missing evidence is a clean, reproducible Linux desktop pilot with both the API and client. The actionable sequence and acceptance conditions are in [todo.md](../todo.md). Revisit the environment, database, and generator choices if that pilot fails or its maintenance cost exceeds the simpler alternatives.
