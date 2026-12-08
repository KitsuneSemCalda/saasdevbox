# SaaSDevBox

**A planned development environment and project generator for building SaaS applications with coding agents.**

SaaSDevBox is for developers who want a reusable workspace and a practical starting point for projects they can understand, test, and maintain. Inspired by [WebDevBox](https://github.com/akitaonrails/webdevbox), it combines a development box with a generator for new SaaS projects.

> **Status: early prototype.** The box and generator have been run on one x86_64 host, with Podman and with Distrobox on a Wayland session. Other hosts and iOS and Windows builds are **not yet validated**; Android was tried with a debug build on one emulator. The CI workflows have run on GitHub, but CI does not run the Android emulator, a real desktop session or Distrobox, or the defect matrix (`test/defects_test.sh`). See the evidence for [Podman](Docs/evidence/2026-12-05-container-pilot.md) and [Distrobox](Docs/evidence/2026-12-05-distrobox.md).

## The idea

Set up the box once, then use it to start and work on multiple projects. Each generated project is intended to include an application skeleton, tests, and context that helps both people and agents navigate the code and verify their work.

The first stack being tried is:

- **Distrobox** with an **Arch Linux** image for the reusable development environment.
- **Ruby on Rails** for the backend and API.
- **Flutter** for desktop and mobile clients, with Linux desktop as the first target to validate.
- **PostgreSQL** (default) or **MariaDB** for the database.

The first pilot tests a small flow across a Flutter client, Rails API, and persistent database. Versions, database and generator interface are chosen for the experiment only. A generated project will be a starting point, not a finished production SaaS.

## What exists today

- A box description (Arch Linux, dated package snapshot) that you build locally; no image is published.
- `saasdevbox new NAME [--database postgresql|mysql]`, which generates a Rails API and a Flutter Linux desktop client with a synthetic notes flow, tests, `script/dev`, `AGENTS.md` and CI files. It only creates initial projects; it cannot update existing ones.
- Local checks for Ruby, Flutter and secrets. A Dart advisory gate was piloted but [not adopted](Docs/decisions/0002-dart-advisory-gate.md).

## How we intend to work

SaaSDevBox follows an approach the project calls **vibe engineering**: using coding agents to help investigate and build while keeping decisions, tests, and evidence available for human review.

The intended workflow favors concise agent instructions, research proportional to the decision, deliberate dependency choices, and checks that exercise meaningful behavior. Generated documentation should point back to the code and tests; a successful build or a confident agent response alone does not establish that a feature works as intended.

## Follow the project

- [Implementation plan](Docs/implementation-plan.md) — scope, milestones, and open questions.
- [Task list](Docs/todo.md) — progress and completion criteria.
- [Development box](box/README.md) — setup and generator usage.
- [Pilot definition](Docs/decisions/0001-pilot.md) — versions, decisions and revisit conditions.
- [Dart advisory gate pilot](Docs/decisions/0002-dart-advisory-gate.md) — proposal and observations.
- [Security and agent research](Docs/research/2026-12-05-security-agent-ecosystem.md) — candidates and limits; none approved.
- [Project foundations](Docs/research/2026-12-05-project-foundations.md) — initial research, alternatives, and unvalidated hypotheses.
- [Agent instructions](AGENTS.md) — guidance for working in this repository.

## License

SaaSDevBox is available under the [BSD 3-Clause License](LICENSE).
