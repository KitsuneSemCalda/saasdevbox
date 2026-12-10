# VibeDevBox

VibeDevBox helps developers set up a reusable Linux development environment and start Rails and Flutter projects with coding agents. It builds a local development box and generates a project with a working notes example, tests, checks, and instructions for agents.

**Early prototype:** the generated example uses fictitious data, has no authentication, and is not ready for production. The box and Linux desktop flow have been exercised on one x86_64 host; other environments may behave differently. See the [Distrobox pilot](Docs/evidence/2026-12-05-distrobox.md) and [task list](Docs/todo.md) for results and open work.

## Get started

You need an **x86_64 Linux host**, rootless Podman with subordinate user and group IDs configured, Distrobox, at least 15 GB free in your home, and network access. Running the desktop app also needs a graphical session. The [box guide](box/README.md#requirements) has details and installation options.

From a terminal on the host, clone the repository into your home, check the requirements, and build the box locally:

```sh
cd "$HOME"
git clone https://github.com/KitsuneSemCalda/saasdevbox.git vibedevbox
cd vibedevbox
box/vibedevbox-host doctor
box/vibedevbox-host setup
```

Fix any failed checks before running `setup`. The build downloads its tools and packages; no prebuilt image is published. Then create a project and start its Linux app:

```sh
box/vibedevbox-host new shop --dir "$HOME" --database postgresql
cd "$HOME/shop"
"$HOME/vibedevbox/box/vibedevbox-host" run -- script/dev
```

The generator creates `shop/` with a Rails API in `api/`, a Flutter client in `app/`, and an uncommitted Git repository. `script/dev` starts the database and API and opens the app. Add a note and reload the list to try the example. Close the app, press `q`, or use Ctrl+C to stop. The generated `README.md` explains how to run checks, manage the example data, and use the project.

Choose a new project name if the destination or its database names already exist. Use `--database mysql` for MariaDB, or `--android` to include an Android target. Android requires separate SDK setup and acceptance of Google's terms; its debug flow has been tried on one emulator, not a physical device or a release build. See the [Android pilot](Docs/todo.md#2-build-and-recreate-the-box) and the generated project's README.

The box shares your host home and display and runs with host networking and elevated container privileges. **It is not a security boundary** for untrusted code. See [files and persistence](box/README.md#files-and-persistence) before using it with agents or sensitive data.

## What you get

- A locally built Arch Linux development box, reusable across projects, with Ruby, Rails, Flutter, PostgreSQL, MariaDB, and command-line tools.
- A generator for a Rails API and Flutter Linux desktop app, with an optional Android target. The notes example exercises the client, API, and database; it does not supply SaaS business features.
- Project tests, local checks, a CI workflow, and an `AGENTS.md` that points coding agents to the project's context and verification commands. These help review work; they do not guarantee its correctness.
- A starting point you own: the generator creates new projects only and cannot reapply updates to existing ones without manual work.

VibeDevBox is inspired by [WebDevBox](https://github.com/akitaonrails/webdevbox). Its approach to **vibe engineering** is to use agents alongside human review, explicit decisions, and checks backed by evidence.

## Learn more

- [Development box](box/README.md) — configuration, databases, updates, platform tools, and troubleshooting.
- [Implementation plan](Docs/implementation-plan.md) and [task list](Docs/todo.md) — scope, progress, evidence, and open decisions.
- [Pilot definition](Docs/decisions/0001-pilot.md) and [container pilot](Docs/evidence/2026-12-05-container-pilot.md) — choices, observations, and limits.
- [Project foundations](Docs/research/2026-12-05-project-foundations.md) and [security and agent research](Docs/research/2026-12-05-security-agent-ecosystem.md) — alternatives and unvalidated hypotheses.
- [Agent instructions](AGENTS.md) — guidance for working on VibeDevBox itself.

## License

VibeDevBox is available under the [BSD 3-Clause License](LICENSE).
