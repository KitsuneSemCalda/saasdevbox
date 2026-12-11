# 0019: `saasdevbox init` brings the method to existing repositories

Date: 2026-12-09. Status: **implemented; tested with stubs, and on two public repositories with the real ai-jail and a mock agent; one real Claude Code run.** Requested by the maintainer.

> **2026-12-10:** the project is now VibeDevBox ([0024](0024-vibedevbox-rename.md)): `saasdevbox init` is `vibedevbox init` and `.saasdevbox.yml` is `.vibedevbox.yml`. The split between `new` and `init`, and init's refusal of empty directories and generated projects, are **superseded** by [0025](0025-one-init-command.md); migration of projects with agent setups is [0026](0026-migrating-agent-projects.md). The questions, the configuration, the consent rule and the defaults below still hold. The text below is unchanged.

## Context

The maintainer asked for three workflows with the same method and commands: `saasdevbox new` (the opinionated SaaS generator, unchanged), `saasdevbox init` for an existing project of any kind, and the box on its own (`saasdevbox-host enter`, which already works without the generator). `init` must keep the project's architecture, dependencies, conventions, instructions and checks; never overwrite silently; reuse the project's own build, test and lint commands; let the loop, ai-jail and ai-memory work without `api/`, `app/` or `web/`; and respect organizational limits (approved AI providers, confidentiality, credentials, memory).

What the existing implementation assumed (read on 2026-12-09):

- The constitution is mostly general. Only `ARCHITECTURE.md`, `VERIFICATION.md` and `DOCUMENTS.md` describe the SaaS; `PRINCIPLES`, `SKILL_ROUTING`, `PARANOID_ROUTING`, `IMPLEMENTATION`, `COMPLETION` and `LOOP` hold for any code. Four of the 27 skills are tied to a stack (`rails-api`, `flutter-app`, `go-web`, `phoenix`) and five to personal data.
- The loop found a project by `.constitution/`, `api/` and `app/`; its scopes, protected files, checks and the hosts the checks reach were written for those two subsystems.
- ai-jail and ai-memory have no notion of project layout: the loop decides what they see.

## Choice

**`saasdevbox init [DIR] [--answers FILE] [--no-input]`**, at the root of a Git repository (`generator/lib/init.rb`):

- Detects build files (Cargo, Go modules, npm, pnpm or Yarn, Python, Bundler, Dart or Flutter, Mix, CMake, Meson, Make) and proposes their usual check commands and the files that define dependencies, checks and CI as protected. Proposals only: in a terminal the developer edits them in Gum; with `--answers` they are replaced; without answers they are written as found.
- Asks with Gum (or reads YAML): name, description, kind of project, architecture, checks, protected paths, confidentiality, **approved AI agents (none by default)**, which logins the loop may use (the box's own or a key by default, not the personal host login), agent memory (off by default), hosts the checks may reach, personal data, other organizational rules.
- Shows the whole plan before writing. It **creates only files that do not exist**: `.saasdevbox.yml` (the loop's configuration), the six general constitution files as they are, `ARCHITECTURE`, `VERIFICATION`, `DOCUMENTS` and a new `ORGANIZATION.md` from the answers, `CLAUDE.md` (`@AGENTS.md`), Claude Code and Codex settings, the three subagents, and the general skills plus those the detected stack or personal data call for, linked for Claude Code. The routing table drops rows whose skills the project did not get.
- An existing `AGENTS.md` or `CLAUDE.md` is never rewritten: a marked section is appended only with consent (`modify_existing: true`, or yes in the terminal), and only once. Existing settings, skills of the same name and subagents are kept and listed as kept. `DOCUMENTS.md` lists the project's own documents and agent instructions (including `GEMINI.md`, `.cursorrules` and Copilot instructions) as authoritative, and points decisions to the project's own ADR folder when there is one.
- It refuses a directory that is not a Git repository, a subdirectory of one, and a project made by `saasdevbox new`.

**`saasdevbox loop` on such a repository** (found by `.saasdevbox.yml`, read from the committed `HEAD`):

- One scope, the whole repository, on branch `loop/repo`; it runs from any directory inside it.
- Refuses an agent the file does not approve, and a login it does not allow (`--auth`, decision [0017](0017-host-login-reuse.md)).
- The checks are the file's commands, in order, in the checks' jail, with only the hosts it lists. Before the agent starts, they run once on the clean clone: if they already fail, the loop stops (exit 4) instead of spending iterations on failures the agent did not cause.
- The rules (`AGENTS.md`, `CLAUDE.md`, `.constitution/`, `.agents/`, `.claude/`, `.codex/`, `.saasdevbox.yml`) are mapped read-only over the writable clone, `.git` is hidden behind an empty directory, and a change to them or to the file's protected globs stops the loop for a person.
- With `memory: false`, no ai-memory server runs and the agent's home (sessions, history) lives in the run's scratch directory and is deleted with it. With `true`, memory is kept per project, as for generated projects.
- Tools the repository pins with mise and that are already installed are mapped read-only into both jails; nothing is installed by the loop.

## Alternatives

- **Reuse `saasdevbox new`'s templates with conditionals.** Rejected: the SaaS generator stays opinionated, and its templates name `api/`, `app/` and their tools.
- **Overwrite or merge existing instruction files.** Rejected by the request; appending a marked section with consent keeps the project's text first and is easy to remove.
- **Let the agent write the constitution from the repository.** Rejected for the same reasons as in [0018](0018-project-questionnaire.md): not deterministic, and agent-written text would become agent instructions.
- **Several scopes per repository (monorepo packages).** Not done: one scope covers every layout and the checks decide what passes. Revisit if a monorepo needs parallel loops.

## Consequences

- `init` writes nothing a person did not see in the plan, and an existing file is never changed without consent. Its suggestions can be wrong for a project (see the uuid result below); the baseline run makes that visible before an agent is involved.
- Defaults are conservative for professional use: no agent approved, no personal host login, no memory kept. A person must say otherwise in `.saasdevbox.yml`, a protected file.
- The run logs in `~/.saasdevbox/runs/` keep the objective, the agent's output and the answers to its questions, also with `memory: false`. Delete them if that is not acceptable.
- Organizational rules in `ORGANIZATION.md` are instructions to agents; the loop enforces what it can (approved agents, logins, memory, network of the checks). It cannot stop a person from running an agent outside the loop.
- The checks' jail has no network unless `check_hosts` names hosts; checks that download dependencies need them listed, or the dependencies already in the clone.

## Verification

2026-12-09:

- `test/generator_test.rb` (52 runs pass), four tests for `init`. On a repository with Go and npm files, its own `AGENTS.md`, `.claude/settings.json` and `docs/adr/`, `init` changes no existing file, detects the checks and protected files of both stacks, approves no agent, keeps the general skills only, drops the personal-data row from the routing table, leaves no placeholder, and a second run changes nothing. With consent and answers, the section is appended after the project's own text exactly once, and the organization's rule, confidentiality, logins and hosts are recorded. It refuses a non-repository, a subdirectory, six kinds of invalid answers (writing nothing) and a generated project.
- `test/loop_test.sh` (156 checks pass, in the box image with the real ai-jail 3.7.1 and ai-memory 3.6.7 and mock agents): a run from a subdirectory commits `chore: …` on `loop/repo`; with memory off no memory or agent home is kept; the checks from the file run and a failure goes back to the agent; inside the jail the agent can write the repository but not `AGENTS.md`, `.constitution/` or `.saasdevbox.yml`, cannot read `.git` and has no memory server; a protected glob stops the loop; an unapproved agent and a disallowed login are refused; the committed configuration is the one used; a file without checks is refused; the generated-project tests still pass after these runs.
- `test/init_projects_test.sh` on two public repositories, cloned on 2026-12-09: [DaveGamble/cJSON](https://github.com/DaveGamble/cJSON) at `6d9f244` and [google/uuid](https://github.com/google/uuid) at `2d3c2a9`. `init` changed no tracked file in either. cJSON: CMake, `ctest` and `make test` detected; the loop passed those checks in the jail and committed the agent's change. uuid: the proposed `gofmt` check fails on the untouched repository under Go 1.27.5 (`null.go`, `uuid.go`, `version4.go` are not formatted), and the loop stopped before starting the agent; with that check removed by a person, the loop passed `go vet` and `go test`, and when the mock agent left a file that broke `go vet`, the failure went back to it and it recovered.
- One real Claude Code run through the loop on a repository set up by `init` (see [0020](0020-loop-questions.md)).

Not tested: repositories that need network for their checks, Python, Rust or Node projects (their toolchains are not in the box), a monorepo, `init` driven through its Gum questions with the real Gum (the same Gum calls were exercised by `new`), and a person using it on their own project.

## Revisit

When a project type needs a check the detection does not propose, when a monorepo needs parallel loops, or when an organization needs its rules enforced beyond what the loop controls.
