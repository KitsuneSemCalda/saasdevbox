# Skills and subagents

A **skill** is a short written method (`SKILL.md`) that an agent loads when its description matches the work. A generated project carries its own library in `.agents/skills/` (Claude Code sees the same files through relative links in `.claude/skills/`). The agent chooses skills itself from their descriptions; the user does not name them. Routing rules are in [`SKILL_ROUTING.md`](constitution.md#skill_routingmd).

Every skill folder has a `SOURCE.md` with its origin and a review date; the test suite fails when a date has passed, and the skill is renewed with `skeptical-research`. The library is copied into a project at creation, so later fixes do not reach existing projects. Design: [decision 0012](../decisions/0012-skill-library.md), [0015](../decisions/0015-skill-library-base-and-freshness.md).

## The library

### Required for any change to code

| Skill | What it does |
| --- | --- |
| `ponytail` | Finds the simplest solution that fully meets the request; challenges over-engineering and extra dependencies |
| `clitacks` | Use an existing CLI or generator before writing a file, migration, model, client, config or script by hand; hand-written code that a command could have produced is a defect |
| the stack skill | `rails-api`, `flutter-app`, `go-web` or `phoenix`, whichever matches the code being changed |
| `skeptical-research` | Required before adding, upgrading or choosing a dependency, tool or pattern, and before relying on remembered behavior: check the installed version and current official documentation |

### Stack skills

| Skill | What it does |
| --- | --- |
| `rails-api` | Rails API-only work: endpoints, models, Active Record, jobs, specs |
| `flutter-app` | Flutter and Dart for desktop and mobile: widgets, state, HTTP clients, tests, goldens |
| `go-web` | Server-rendered web with Go, templ, HTMX, Alpine, Tailwind (only in a project built that way) |
| `phoenix` | Phoenix and Elixir: contexts, Ecto, JSON APIs (only in an Elixir project) |

### Design and contracts

| Skill | What it does |
| --- | --- |
| `api-design` | Endpoints, payloads, error formats and versioning when others depend on the shape |
| `data-migrations` | Schema changes, backfills, renames and deletions without breaking data or clients |
| `ui-design` | Screens, layout, hierarchy, interaction and responsive behavior, web and native |
| `accessibility` | Keyboard, screen reader, contrast, focus, text scaling and motion |
| `observability` | Logging, metrics, tracing, audit trails and alerts |
| `performance` | Slowness or a numeric target, driven by measurement rather than speculation |

### Security and privacy

| Skill | What it does |
| --- | --- |
| `security` | Authentication, authorization, sessions, secrets, input, uploads, outbound requests, webhooks, dependencies |
| `personal-data` | Anything that collects, stores, shows, logs, exports or shares information about a person |
| `data-lifecycle` | Retention, deletion, account closure, anonymization, backups, data subject requests |
| `privacy-assessment` | Impact assessment (DPIA/RIPD) and record of processing for high-risk processing |
| `children-data` | Users under 18: age, parental consent, collection limits, profiling |
| `privacy-incident` | A suspected or confirmed leak, unauthorized access or exposed credential; used immediately |

### Quality and review

| Skill | What it does |
| --- | --- |
| `debugging` | Find the root cause of a failing test, error or intermittent behavior |
| `visual-verification` | Confirm that a changed interface renders and behaves: screenshots, goldens, end-to-end runs |
| `adversarial-review` | Try to disprove a finished decision or diff with fresh context |
| `anti-ai-mediocrity` | Critique AI-generated code, plans and tests that sound polished but are generic or ungrounded |
| `principled-refactoring` | Restructure code while preserving behavior |
| `algorithmic-project-review` | Audit algorithms, data structures and complexity of a path or project |
| `software-project-analysis` | Broad assessment across architecture, reliability, security, data and operations |
| `pr-audit` | Audit a pull request or commit range before merge |

### Rule for outside skills

From the design note: never use another person's skill without checking it and confirming it is true. Good ideas are re-implemented as local skills, written so that lighter and heavier models can both follow them. The candidates the note names are the same upstream libraries listed below.

### Sources and licenses

Skills were written for this project after reading upstream libraries at fixed revisions (listed in `.agents/skills/NOTICE.md`): the maintainer's own Skill-Library, `ponytail` (MIT), Addy Osmani's agent-skills (MIT), lgpd-skills (MIT), Privacy-Data-Protection-Skills (Apache-2.0, topic check only), garden-skills (MIT) and taste-skill (MIT). No upstream script, hook or dependency is included. `children-data`, `clitacks` and the four stack skills are this project's own.

## Subagents

A subagent runs in its own context with its own model. Each exists in two formats: `.claude/agents/*.md` and `.codex/agents/*.toml`.

| Subagent | Skill | Model | Use |
| --- | --- | --- | --- |
| `reviewer` | `adversarial-review` | Advanced model, high effort (`opus` / a GPT-6.2 model) | Independent review of one decision or diff, when `PARANOID_ROUTING.md` asks. Told to change no files |
| `researcher` | `skeptical-research` | The session's model, high effort | A question whose answer changes a significant decision |
| `verifier` | `visual-verification` | Small model (`haiku` / a GPT-6.1 model), low effort | Runs the interface or its rendering tests, looks, and reports what it saw and could not see. Told not to edit project files. A pilot: the cost saving is **not measured** ([decision 0014](../decisions/0014-verifier-subagent.md)) |

Most skills are not subagents on purpose: they shape how code is written, and a subagent sees the work only after it is done and pays for its brief and return. Only self-contained work with a clear input and short output is a candidate.

## Agent candidates, not adopted

The design note also lists tools that could add security checking at other levels: [BLA](https://github.com/qybaihe/bla), [ARTEX](https://github.com/BaaRai/ARTEX) and [chrome-devtools-mcp](https://github.com/ChromeDevTools/chrome-devtools-mcp). None is in the box or the templates. The project rule applies before any of them: examine origin, maintenance, dependencies and the code it runs, then trial it in a restricted setting. See the [security and agent research](../research/2026-12-05-security-agent-ecosystem.md).

## Limits

- Whether a model picks the right skill is not enforced. A small routing trial was run ([evidence](../evidence/2026-12-09-skill-routing-trial.md)); implementation tasks, model switching and escalation remain open.
- A skill never grants a tool, a permission, network access or an exception to a check.
- In an interactive Codex session, project subagents load only after you trust the project.
