# Glossary and abbreviations

## Project terms

| Term | Meaning |
| --- | --- |
| Box | The Arch Linux Distrobox container built from `box/Containerfile` |
| Init | `vibedevbox init`: inspects a path, classifies it from its files and runs one operation (creation, initialization, migration, update, recovery or verification) after showing the plan |
| Generator | The part of `init` that creates a project from the templates; `vibedevbox new` before the rename |
| Migration | `init` on a repository that already has agent instructions: keeps them, links its skills for both agents, and reports possible conflicts |
| Baseline report | `.knowledge-library/research/DATE-baseline.md`, written by init: what the repository had at setup; nothing in it was run |
| Research | `vibedevbox research`: an agent investigates in the sandbox and writes only `.knowledge-library/` |
| Loop | `vibedevbox loop`, the unattended, sandboxed agent run |
| Knowledge library | `.knowledge-library/`: research, sources, experiments, runner-written evidence and approved objectives |
| SaaSDevBox | The project's name until 2026-12-10; its paths and commands still work (decision 0024) |
| `VIBEDEVBOX_STATE` | The box's state directory: databases, agent logins, memory, loop runs (`~/.vibedevbox`, or `~/.saasdevbox` in an older box home) |
| Constitution | `.constitution/` plus `AGENTS.md`: the rules agents follow in a project set up by init |
| Skill | A written method an agent loads when its description matches the work |
| Subagent | An agent with its own context and model, started by the main agent (`reviewer`, `researcher`, `verifier`) |
| Notes example | The synthetic feature (create and list notes) that exercises client, API and database |
| Pilot | The first end-to-end run used to validate a flow; see `docs/decisions/0001-pilot.md` |
| Decision record | A numbered file in `docs/decisions/` with context, choice, alternatives, consequences and when to revisit |
| Evidence | A dated record of what was actually run, with conditions and limits |
| Vibe engineering | Using agents to widen investigation and implementation, with justified decisions, executable checks and human review |
| `api/`, `app/`, `web/` | Backend, native client, web client directories of a generated project |

## Shell abbreviations (Fish, in the box)

`api-check`, `app-check`, `web-check`, `dev`, `e2e`, `db`, `vi-init`, `vi-plan`, `clprompt`, `coprompt`, `clr-prompt`, `cor-prompt`: see [cli.md](cli.md#fish-abbreviations).

## Technical abbreviations

| Abbreviation | Meaning |
| --- | --- |
| API | Application programming interface; here, the Rails HTTP API |
| AVD | Android Virtual Device (the emulator image) |
| CI | Continuous integration (GitHub Actions workflows) |
| CSRF | Cross-site request forgery |
| DPIA / RIPD | Data protection impact assessment / *relatório de impacto à proteção de dados* |
| e2e | End-to-end: the client against the live API |
| GE | Glorious Eggroll, the maintainer of Proton-GE |
| HTMX | A library that swaps server-rendered HTML fragments into a page |
| JWT | JSON Web Token |
| KVM | Linux kernel virtualization, needed by the Android emulator |
| LGPD | Brazil's general data protection law |
| MFA | Multi-factor authentication |
| OIDC / PKCE | OpenID Connect / Proof Key for Code Exchange |
| OSV | Open Source Vulnerabilities database and its scanner |
| PRD / TRD | Product requirements document / technical requirements document |
| SBOM | Software bill of materials (CycloneDX format here) |
| SaaS | Software as a service |
| Templ | A Go HTML templating language that compiles to Go code |
| TOML | The configuration format Codex uses for agents |
| YAGNI | You aren't gonna need it: the idea behind `ponytail` |
