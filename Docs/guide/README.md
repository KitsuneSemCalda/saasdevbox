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

VibeDevBox combines two things:

1. **The box.** A reusable Linux development environment (Arch Linux in a Distrobox container, built locally from a recipe; no image is published). It carries Ruby, Rails, Flutter, PostgreSQL, MariaDB, an optional Android toolchain, and command-line tools. It is inspired by [WebDevBox](https://github.com/akitaonrails/webdevbox).
2. **The generator.** A command, `vibedevbox new NAME`, that creates a SaaS project prepared for work with coding agents: a Rails API, a Flutter client, a working "notes" example, tests, local checks, CI, and the instructions agents read (`AGENTS.md`, a constitution and a skill library).

## The idea

From the maintainer's design note: VibeDevBox is an **enforced vibe-engineering environment**. It is opinionated on purpose: it builds on **Claude Code** and **Codex** as the base agents, and the good practices (tests, checks, review, documented decisions) are enforced by tooling and written rules instead of being left to each session. Local models are a possible future direction, not a current goal.

Three rules shape everything:

- **Backend, web frontend and native frontend are separate parts**, each with its own framework, directory (`api/`, `web/`, `app/`) and checks, talking over a contract.
- **Skills are routed in two layers** to save tokens in daily use: *skill routing* chooses which method to apply, and *paranoid routing* chooses how hard to question and verify, according to risk. The agent's entry file stays small and points to a "constitution" split into short files. See [constitution.md](constitution.md).
- **Third-party skills and agents are never used unchecked.** Good ideas from other people's libraries are re-implemented as local skills, after reading the source and confirming it. See [skills.md](skills.md).

The goal is understandable, verifiable SaaS applications built with agents under human review. A generated project is **not** production-ready and does not contain business features, authentication or billing.

```text
vibedevbox/                 this repository
├── box/                    the development box: Containerfile, host script, in-box tools, Fish shell
├── generator/
│   ├── bin/vibedevbox      the generator (`vibedevbox new`, `vibedevbox loop`)
│   └── templates/          what a generated project is made of (api/, app/, root/, db/)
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

- **Implemented and exercised on one x86_64 Arch host:** the box, the generator, the Rails API, the Flutter Linux client, Android debug flow on one emulator, the agent loop's sandbox wiring.
- **Not implemented:** the web client (`web/`), Phoenix as an alternative backend, authentication, billing, any production deployment. They are planned or proposed only.
- **Not covered:** ARM64, other hosts, Docker as the engine, macOS, iOS builds (third-party options were studied but none was shown to run a Flutter app).
- **Not yet run on GitHub:** the CI workflows. Their runner limits and the branch gate are unmeasured.

The [task list](../todo.md) is the live record of what is open.
