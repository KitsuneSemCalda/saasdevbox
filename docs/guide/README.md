# VibeDevBox guide

This guide explains the whole project in one place. It summarizes; the detailed evidence is in [`Docs/decisions/`](../decisions), [`Docs/evidence/`](../evidence) and the [task list](../todo.md). Where a summary and the code disagree, the code and its tests win.

| Page | Read it for |
| --- | --- |
| [What it is](#what-it-is) | The idea and the two parts |
| [Status vocabulary](#status-vocabulary) | What "planned", "implemented", "tested" and so on mean here |
| [diagrams.md](diagrams.md) | Diagrams of the whole process: box, generation, runtime, how agents decide, the loop, CI and release |
| [usage.md](usage.md) | Installing, creating a project, daily work |
| [cli.md](cli.md) | Every command, option and shell abbreviation |
| [reasoning.md](reasoning.md) | The maintainer's blog reasoning: why Rails and Flutter, how to choose technologies, routing, verification, supply chain, tokens |
| [stack.md](stack.md) | Backend, Native, Web, databases and why each was chosen |
| [skills.md](skills.md) | The skill library and the subagents |
| [constitution.md](constitution.md) | The rules a generated project gives its agents |
| [glossary.md](glossary.md) | Abbreviations and terms |

## What it is

VibeDevBox is infrastructure and a framework for agent-assisted software engineering. It aims to help people and agents investigate ideas, build solutions, and evolve projects with shared context, evidence, verification, and human review. It was called SaaSDevBox until 2026-12-10; building SaaS products is now one use of it ([decision 0024](../decisions/0024-vibedevbox-rename.md)). Its infrastructure provides the environment and execution tools; its framework brings together project instructions, skills, decisions, checks, and knowledge. It combines:

1. **The box.** A reusable Linux development environment (Arch Linux in a Distrobox container, built locally from a recipe; no image is published). It carries Ruby, Rails, Flutter, Go, Chromium, PostgreSQL, MariaDB, an optional Android toolchain, and command-line tools. It is inspired by [WebDevBox](https://github.com/akitaonrails/webdevbox).
2. **The framework, in three commands.** `vibedevbox init` sets the conditions for engineering: it creates a project, or sets up, migrates, updates or checks an existing repository, deciding which from what it finds ([decision 0025](../decisions/0025-one-init-command.md)). `vibedevbox research` records research and evidence in the project's knowledge library. `vibedevbox loop` implements an approved objective and runs the project's checks before leaving changes for review. Each project gets the instructions agents read: `AGENTS.md`, a constitution, a skill library and subagents.
3. **A project template**, used when `init` creates a project: a Rails API, a Flutter client, an optional Go web client, a working "notes" example, tests, local checks and CI.

## The idea

From the maintainer's design note: VibeDevBox is an **enforced vibe-engineering environment**. It is opinionated on purpose: it builds on **Claude Code** and **Codex** as the base agents, and the good practices (tests, checks, review, documented decisions) are enforced by tooling and written rules instead of being left to each session. Local models are a possible future direction, not a current goal.

Three rules shape everything:

- **Backend, web frontend and native frontend are separate parts**, each with its own framework, directory (`api/`, `web/`, `app/`) and checks, talking over a contract.
- **Skills are routed in two layers** to save tokens in daily use: *skill routing* chooses which method to apply, and *paranoid routing* chooses how hard to question and verify, according to risk. The agent's entry file stays small and points to a "constitution" split into short files. See [constitution.md](constitution.md).
- **Third-party skills and agents are never used unchecked.** Good ideas from other people's libraries are re-implemented as local skills, after reading the source and confirming it. See [skills.md](skills.md).

The goal is understandable, verifiable software built with agents under human review, in a new project or an existing one. **Init prepares the project; research records knowledge and evidence; the loop implements objectives and runs checks for human review.** Passing checks does not prove correctness. A generated project is **not** production-ready and does not contain business features, authentication or billing.

```text
vibedevbox/                 this repository
├── box/                    the development box: Containerfile, host script, in-box tools, Fish shell, old command names (legacy/)
├── generator/
│   ├── bin/vibedevbox      `vibedevbox init`, and the entry to `research` and `loop` (which live in box/bin)
│   ├── lib/                classify (what init finds), init (plan and apply), baseline (the report), context (product questions)
│   └── templates/          what a project is made of (api/, app/, web/, root/, db/, init/)
├── test/                   tests for the box and the generator
├── Docs/                   plan, decisions, evidence, research, this guide
└── .github/                CI and release workflows
```

A generated project looks like this:

```text
shop/
├── api/                    Rails API (PostgreSQL or MariaDB)
├── app/                    Flutter client (Linux desktop; optional Android and Windows)
├── script/                 dev, e2e, appimage
├── .agents/skills/         the skill library (also seen as .claude/skills/)
├── .claude/ .codex/        agent settings and subagents
├── .constitution/          rules for agents
├── docs/                   decisions, checks, tools, product, engineering and privacy templates
├── AGENTS.md  CLAUDE.md    entry points for agents
└── .github/                the project's CI
```

## Status vocabulary

Used across the repository ([AGENTS.md](../../AGENTS.md)):

| Term | Meaning |
| --- | --- |
| planned | Intended work |
| implemented | Connected code exists |
| tested | Relevant tests exist |
| measured | Reproducible measurements exist |
| validated | A declared scenario was run and its outcome recorded |
| supported | A bounded commitment backed by suitable evidence |

## Current state, in short

- **Implemented and exercised on one x86_64 Arch host:** the box, `init` (creation, initialization, migration, update, recovery and verification), the Rails API, the Flutter Linux client, the optional Go web client (`--web`), Android debug flow on one emulator, the loop's and research's sandbox wiring.
- **Tested with mock agents only:** the loop on `web/` (its checks ran as a stub; real web checks inside the jail have not run). One real loop run with Claude Code passed; Codex hit its account's usage limit.
- **Not implemented:** Phoenix as an alternative backend, authentication, billing, any production deployment. They are planned or proposed only.
- **Not covered:** ARM64, other hosts, Docker as the engine, macOS, iOS builds (third-party options were studied but none was shown to run a Flutter app).
- **On GitHub:** this repository's CI has run since 2026-12-06 and its required checks block `master`; the generated project's workflow ran for both databases on 2026-12-07, without the `--web` and `--windows` steps. Disk use on the runner was not recorded.

The [task list](../todo.md) is the live record of what is open.
