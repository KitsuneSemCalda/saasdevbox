# VibeDevBox

VibeDevBox is infrastructure and a framework for agent-assisted software engineering. It helps people and agents investigate ideas, build solutions, and evolve projects with shared context, evidence, verification, and human review.

The infrastructure provides a reusable development box and a sandboxed runner for Claude Code and Codex. The framework brings together project instructions, skills, decisions, checks, and a knowledge library so that work and its evidence can be reviewed and revisited over time. Its capabilities and their validation are still evolving.

It works on three steps, each one command:

| Command | What it does |
| --- | --- |
| `vibedevbox init [PATH]` | Prepares a project: creates a new one (`--no-form` sets up only the framework, with no generated stack), or sets up, migrates, updates or checks an existing repository. It says what it found and what it will do before it writes anything. |
| `vibedevbox research --agent claude\|codex "QUESTION"` | An agent investigates a question in a sandbox. It writes only the project's knowledge library; experiments are run by the runner, which records their output as evidence. |
| `vibedevbox loop --agent claude\|codex "OBJECTIVE"` | An agent implements an approved objective in a sandbox, on a separate clone. The runner checks the work and leaves commits for you to review and merge. |

SaaS products are one use: `init` on an empty directory generates a Rails API, a Flutter client and an optional Go web client with a working example. It also sets up repositories in other languages, keeping their own tools and checks.

> **Early prototype.** The box has been exercised on one x86_64 Arch-based host. The generated example has no authentication and is not ready for production. The box shares your home and display and is **not a security boundary**; ai-jail limits an agent's mistakes, not hostile code. See [files and persistence](box/README.md#files-and-persistence) and the [task list](docs/todo.md).

## Get started

You need an **x86_64 Linux host**, rootless Podman with subordinate user and group IDs, Distrobox, at least 15 GB free in your home, and network access. The [box guide](box/README.md#requirements) has details.

Build the box on the host (no prebuilt image is published):

```sh
cd "$HOME"
git clone https://github.com/KitsuneSemCalda/vibedevbox.git vibedevbox
cd vibedevbox
box/vibedevbox-host doctor
box/vibedevbox-host setup
```

`vibedevbox-host init` runs `init` in the box, in the directory you are in. See what it would do with a repository you already have, then do it:

```sh
cd ~/Projects/my-service
~/vibedevbox/box/vibedevbox-host init --dry-run
~/vibedevbox/box/vibedevbox-host init
```

Or create a new project and start its Linux app:

```sh
cd ~/Projects
~/vibedevbox/box/vibedevbox-host init shop          # --web, --android, --database mysql
cd shop && ~/vibedevbox/box/vibedevbox-host run -- script/dev
```

Inside the box (`vibedevbox-host enter`) the same commands are `vibedevbox init`, `vibedevbox research` and `vibedevbox loop`. The box has a home of its own, so work in your host's directories, which the box sees at the same paths.

To use agents, approve them for the project (`agents:` in `.vibedevbox.yml`), commit what `init` wrote, and run `vibedevbox research` or `vibedevbox loop`. The [usage guide](docs/guide/usage.md) walks through it.

Projects and boxes set up under the earlier name, **SaaSDevBox**, keep working: their box, databases, logins and memory are used where they are. See [decision 0024](docs/decisions/0024-vibedevbox-rename.md).

## What you get

- **A box**: Arch Linux in Distrobox, built locally, with Ruby, Rails, Flutter, Go, PostgreSQL, MariaDB, Fish, tmux and Emacs, and optional Android, iOS-simulator and Wine tools.
- **A constitution** in each project (`.constitution/`): principles, completion rules, skill routing by kind of work, verification proportional to risk, and the rules for the loop and research. The project's own instructions stay authoritative.
- **A skill library** for Claude Code and Codex, and reviewer, researcher and verifier subagents.
- **A knowledge library** (`.knowledge-library/`) where research, sources, experiments and runner-written evidence are kept and labelled by how far they were checked.
- **Generated projects** with tests, local checks and CI. They help review work; they do not guarantee its correctness.

VibeDevBox is inspired by [WebDevBox](https://github.com/akitaonrails/webdevbox). Its idea of **vibe engineering** is agents working alongside human review, explicit decisions and checks backed by evidence.

## Learn more

- [Guide](docs/guide/README.md): what it is, [usage](docs/guide/usage.md), [commands](docs/guide/cli.md), [diagrams](docs/guide/diagrams.md) and the reasoning behind each choice.
- [Development box](box/README.md): configuration, databases, updates, platform tools and troubleshooting.
- [Decisions](docs/decisions/), [evidence](docs/evidence/) and the [task list](docs/todo.md): what was chosen, what was measured, and what is open.
- [Agent instructions](AGENTS.md): working on VibeDevBox itself.

## License

VibeDevBox is available under the [BSD 3-Clause License](LICENSE).
