# Diagrams

How VibeDevBox fits together, how a generated project's agents decide what to do, and what CI runs. The diagrams use [Mermaid](https://mermaid.js.org), which GitHub renders in Markdown. Each one was drawn from the code named under it. When the code changes, check the diagram again. Dashed lines mark planned parts that do not exist yet.

1. [The big picture](#1-the-big-picture)
2. [Box lifecycle](#2-box-lifecycle)
3. [What `init` does with a path](#3-what-init-does-with-a-path)
4. [Creating a project](#4-creating-a-project)
5. [A generated project at run time](#5-a-generated-project-at-run-time)
6. [How an agent thinks](#6-how-an-agent-thinks)
7. [Paranoid routing](#7-paranoid-routing)
8. [The autonomous loop](#8-the-autonomous-loop)
9. [Repository CI and release](#9-repository-ci-and-release)
10. [A generated project's CI](#10-a-generated-projects-ci)

## 1. The big picture

```mermaid
flowchart LR
    subgraph Host["Host: x86_64 Linux"]
        H["vibedevbox-host<br/>doctor · setup · update · init · run"]
        P["Rootless Podman<br/>+ Distrobox"]
        HOME[("Your home<br/>shared with the box")]
    end

    subgraph Box["The box: Arch Linux, dated snapshot"]
        TOOLS["Ruby · Rails · Flutter · Go<br/>PostgreSQL · MariaDB · Chromium<br/>JDK · Android SDK (optional)"]
        GEN["vibedevbox init"]
        RES["vibedevbox research"]
        DB[("vibedevbox-db<br/>Unix sockets, $VIBEDEVBOX_STATE")]
        AG["Claude Code · Codex<br/>ai-jail · ai-memory"]
        LOOP["vibedevbox loop"]
    end

    subgraph Project["Project: created by init, or yours set up by it"]
        API["api/ Rails"]
        APP["app/ Flutter"]
        WEB["web/ Go + Templ"]
        RULES["AGENTS.md · .constitution/<br/>.agents/skills/ · subagents"]
        LIB[".knowledge-library/"]
        CI["CI workflow"]
    end

    H --> P --> Box
    GEN --> Project
    Project -. lives in .-> HOME
    DB --- API
    AG -- reads --> RULES
    LOOP -- jailed clone of api/, app/, web/ or the repository --> AG
    RES -- jailed clone, writes only --> LIB
    WEB --> API
```

The box is built on your machine from `box/Containerfile`; no image is published. It shares your home, display and network, so it is **not** a security boundary.

Source: `box/vibedevbox-host`, `box/Containerfile`, `generator/bin/vibedevbox`.

## 2. Box lifecycle

```mermaid
stateDiagram-v2
    [*] --> Checked: doctor
    Checked --> Built: setup (podman build + distrobox create)
    Built --> InUse: enter / run / init
    InUse --> Built: exit
    InUse --> Stale: checkout changed (hash of box/ and generator/)
    Stale --> Built: update (keeps vibedevbox:previous)
    Built --> Removed: remove (keeps box home and databases)
    Removed --> Built: setup
    Built --> Android: android (you accept Google's terms)
    Android --> Built
```

`up` runs `doctor`, `setup` and `android` in a row. A stale box only causes a warning. Nothing blocks you from using it.

Source: `box/vibedevbox-host`.

## 3. What `init` does with a path

```mermaid
flowchart TD
    A["vibedevbox init PATH"] --> I["Inspect: files only<br/>(generator/lib/classify.rb)"]
    I --> S{"State"}
    S -- "missing or empty" --> NF{"--no-form?"}
    NF -- no --> CR["Creation<br/>(section 4)"]
    NF -- "yes: git init, framework only,<br/>no Rails, Flutter or web" --> IN
    S -- "files, no agent setup" --> IN["Initialization"]
    S -- "AGENTS.md, .claude/, .cursor/ ..." --> MI["Migration"]
    S -- ".saasdevbox.yml" --> UP["Update"]
    S -- ".vibedevbox.yml or our files" --> RV["Recovery, or Verification<br/>when nothing is missing"]
    S -- "generated project" --> VG["Verification, no changes"]
    S -- "only .git" --> Q{"--as, or Gum choice"}
    Q --> CR
    Q --> IN
    S -- "only .git, with --no-form" --> IN
    S -- "both configs · killed creation ·<br/>no parent · not a directory" --> STOP["Stop with the evidence"]
    IN & MI & UP & RV --> CTX["Context: Gum, --answers, or defaults<br/>(existing .vibedevbox.yml wins)"]
    CTX --> PL["Plan: create missing · append or rename<br/>only with consent · link skills · baseline report"]
    PL --> DR{"--dry-run?"}
    DR -- yes --> OUT["Print the plan; write nothing"]
    DR -- no --> AP{"Approved?<br/>(Gum in a terminal)"}
    AP -- no --> NONE["Exit 130; nothing written"]
    AP -- yes --> W["Apply inside the repository only;<br/>.vibedevbox.yml last"]
    W --> V["Verify: plan again, nothing missing"]
    V --> R["Report: what was kept and why, what to commit"]
```

A run that stops halfway is finished by running init again: it adds only what is missing. See [decision 0025](../decisions/0025-one-init-command.md) and, for migration, [0026](../decisions/0026-migrating-agent-projects.md).

Source: `generator/bin/vibedevbox` (`run_init`), `generator/lib/classify.rb`, `generator/lib/init.rb`, `generator/lib/baseline.rb`.

## 4. Creating a project

```mermaid
flowchart TD
    A["vibedevbox init PATH --database ...<br/>(PATH missing or empty)"] --> B{"Name (directory) valid?<br/>a-z 0-9 _, ≤50, not reserved"}
    B -- no --> X1["Refuse"]
    B -- yes --> C{"Tools present?<br/>rails flutter dart git vibedevbox-db"}
    C -- no --> X2["Refuse: run inside the box"]
    C -- yes --> D{"Destination exists<br/>and is not empty?"}
    D -- yes --> X3["Refuse"]
    D -- no --> E["Start the database server<br/>create NAME_development and NAME_test with a run token;<br/>one that exists is reused and not claimed"]
    E --> F["rails new api --api<br/>(mailer, jobs, storage, cable... skipped)"]
    F --> G["bundle add the pinned quality,<br/>security and test gems<br/>(7-day release cooldown)"]
    G --> H["rails generate model Note<br/>+ notes example, specs, OpenAPI"]
    H --> HP{"db:prepare ok?"}
    HP -- "no, and a database was reused" --> HR["Drop the reused databases,<br/>create them again as this run's, try once more"]
    HR --> I
    HP -- yes --> I["flutter create app<br/>(linux, +android, +windows)"]
    I --> J["flutter pub add the Dart packages"]
    J --> K["dart fix, format,<br/>record golden images"]
    K --> L["Copy templates: AGENTS.md, .constitution/,<br/>skills, subagents, docs/, script/, CI"]
    L --> M["git init, no commit<br/>remove .vibedevbox-incomplete"]
    M --> V["Verify: classifies as a<br/>complete generated project"]
    V --> N["Print the next steps"]

    E & F & G & H & HR & I & J & K & L -. "failure or Ctrl+C" .-> Z["Print the log<br/>remove only the databases and files<br/>this run created (never a reused database<br/>that worked)"]
```

Libraries are added with each ecosystem's own CLI, never by editing `Gemfile` or `pubspec.yaml` by hand ([decision 0010](../decisions/0010-dependencies-by-official-cli.md)). Existing databases are reused, and replaced when `db:prepare` cannot use them ([decision 0032](../decisions/0032-reuse-existing-databases.md)).

Source: `generator/bin/vibedevbox` (`create`, `generate`, `claim_databases`, `verify_created`).

## 5. A generated project at run time

```mermaid
flowchart LR
    subgraph Clients
        APP["app/ Flutter<br/>Linux · Android · Windows"]
        BR["Browser"]
    end
    WEB["web/ Go + Templ<br/>BFF: HTML fragments for HTMX"]
    API["api/ Rails API<br/>127.0.0.1:3000"]
    DB[("PostgreSQL or MariaDB<br/>Unix socket")]
    OAS[["api/openapi/v1.yml<br/>the contract"]]

    APP -- "HTTP JSON" --> API
    BR --> WEB
    WEB -- "HTTP JSON" --> API
    API --> DB
    API -. "generated from request specs" .-> OAS
    APP -. "fake API checked against" .-> OAS
```

`script/dev` starts the database server and the API and then opens the app. On exit it stops only what it started. `script/e2e` runs the client against the live API. The web client exists when the project was created with `--web`; the pilot runs it against the live API ([stack.md](stack.md#web-go-templ-htmx-alpine-tailwind)).

Source: `generator/templates/root/script/dev`, `generator/templates/root/.constitution/ARCHITECTURE.md`.

## 6. How an agent thinks

This is the path the constitution lays out for every task in a generated project. The agent reads a file only when the task needs it.

```mermaid
flowchart TD
    T(["Task from the user<br/>or the loop's objective"]) --> A["AGENTS.md<br/>+ PRINCIPLES.md (always)"]
    A --> R["Read only the code, tests<br/>and docs the task touches"]
    R --> S{"SKILL_ROUTING.md<br/>Which method?"}

    S --> REQ["Required for any code change:<br/>ponytail · clitacks · stack skill<br/>(rails-api / flutter-app / go-web / phoenix)"]
    S --> DEP{"Adding or choosing a dependency,<br/>tool, API or pattern?"}
    DEP -- yes --> SR["skeptical-research:<br/>installed version, current docs"]
    S --> CONS["Smallest set the consequences call for:<br/>security · personal-data · api-design ·<br/>data-migrations · ui-design · debugging ..."]

    REQ & SR & CONS --> PR{"PARANOID_ROUTING.md<br/>How hard to doubt?"}
    PR --> AUTH{"Auth, billing, personal data,<br/>dependencies, deleting data,<br/>publishing, deploying?"}
    AUTH -- yes --> ASK["Ask the person first"]
    ASK --> IMPL
    AUTH -- no --> IMPL["IMPLEMENTATION.md<br/>failing test first → make it pass<br/>use the project's own commands"]

    IMPL --> VER["VERIFICATION.md<br/>api: bin/checks · app: tool/checks ·<br/>web: tool/checks (with --web) · script/e2e"]
    VER -- fails --> DBG["debugging skill,<br/>route skills again"] --> IMPL
    VER -- passes --> UI{"Interface changed?"}
    UI -- yes --> VS["verifier subagent<br/>(or visual-verification)"]
    UI -- no --> DONE
    VS --> DONE{"COMPLETION.md<br/>behavior · error tests ·<br/>checks pass · docs match?"}
    DONE -- no --> IMPL
    DONE -- yes --> OUT(["Answer + 'Skills: name (why), ...'<br/>+ what was not tested"])
```

Two layers do the deciding. **Skill routing** picks the method, and **paranoid routing** sets how much proof the work needs ([constitution.md](constitution.md)). Whether models actually follow this has been tried only in a small trial ([evidence](../evidence/2026-12-09-skill-routing-trial.md)).

## 7. Paranoid routing

```mermaid
flowchart TD
    C["A change, decision or assumption"] --> W{"If it is wrong: money, security,<br/>privacy, data loss, architecture?<br/>Reversible? Evidence so far?"}
    W -- "reversible, understood,<br/>covered by tests" --> L1["Level 1: Checks<br/>run the tests of the changed behavior"]
    W -- "new logic, a boundary,<br/>an unverified assumption" --> L2["Level 2: Doubt<br/>name the assumption, try to disprove it<br/>with a test, the code or the docs"]
    W -- "serious or irreversible<br/>and real uncertainty" --> L3["Level 3: Independent review<br/>ask the reviewer subagent once"]
    L3 --> F{"Each finding true<br/>against the code?"}
    F -- "material change made" --> L3b["At most one more round<br/>no reviewer of the reviewer"]
    F -- done --> STOP
    L1 & L2 & L3b --> STOP(["Stop when the evidence supports<br/>the decision within the stated scope"])
```

| Touches | Extra check |
| --- | --- |
| Accounts, authorization | Enforce on the server; test cross-account access |
| Billing | Failed communication, repeated events, idempotency |
| Personal data | Access and retention requirements; human review |
| Dependencies | Need, lockfiles, transitive tree, advisories |
| Migrations, deletion | What is lost and how to go back |

Source: `generator/templates/root/.constitution/PARANOID_ROUTING.md`.

## 8. The autonomous loop

`vibedevbox loop --agent claude|codex "objective"`, run inside `api/`, `app/` or `web/` of a generated project (one subsystem), or anywhere in a repository set up with `init` (the whole repository, branch `loop/repo`).

```mermaid
sequenceDiagram
    autonumber
    actor U as You
    participant L as vibedevbox loop<br/>(outside the jails)
    participant C as Clone of api/, app/, web/<br/>or the whole repository<br/>(committed state only)
    participant J1 as Jail 1: agent<br/>(ai-jail, the agent's hosts only)
    participant J2 as Jail 2: checks<br/>(ai-jail, no agent state)

    U->>L: objective
    L->>L: logged in? project committed?<br/>agent and login allowed by .vibedevbox.yml?
    L->>C: clone, or reuse the previous clone
    opt repository set up with init
        L->>J2: the checks in .vibedevbox.yml, before any change
        J2-->>L: already failing? stop, exit 4
    end
    loop up to 5 iterations, 60 minutes
        L->>J1: prompt (+ end of the last failure, + your answers)
        J1->>C: investigate, edit, no commits
        J1-->>L: status: completed | continue | needs_input | needs_authorization | blocked
        alt needs_input
            L->>U: up to 5 questions in Gum<br/>(why, options, recommendation, evidence)
            U-->>L: answers, passed to the next iteration
        end
        L->>L: changed a protected file?<br/>(checks, dependency files, lockfiles,<br/>lint config, the project's rules)
        alt protected file touched
            L-->>U: stop: needs your authorization
        end
        L->>J2: bin/checks, tool/checks or the configured checks
        J2-->>L: passed / failed
        opt passed
            L->>C: commit chore(scope): summary
        end
        alt completed and passed
            L-->>U: done, exit 0
        else needs_authorization / blocked
            L-->>U: stop, exit 3 / 4
        else nothing changed twice in a row
            L-->>U: no progress, exit 5
        end
    end
    L-->>U: limit reached, exit 6
    Note over L,C: Nothing is pushed or merged.<br/>ai-jail guards against mistakes, not hostile code.
```

Without a terminal, or on Ctrl+C at a question, the loop prints the questions and stops with exit 3 ([decision 0020](../decisions/0020-loop-questions.md)). A sandbox or infrastructure failure exits with 7. `vibedevbox research` uses the same runner on the whole repository and writes only `.knowledge-library/` ([decision 0023](../decisions/0023-research-mode.md)).

Source: `box/bin/vibedevbox-loop` (`iterate`, `stage`, `commit`, `PROTECTED`, `baseline`), [decision 0011](../decisions/0011-agent-environment.md).

## 9. Repository CI and release

CI of this repository (`.github/workflows/ci.yml`), on pull requests and pushes to `master`:

```mermaid
flowchart LR
    E(["push to master /<br/>pull request"]) --> S["secret scan<br/>gitleaks"]
    E --> SH["shell script tests<br/>host, image scan policy, Android,<br/>iOS, xcross, script/dev, script/e2e,<br/>Markdown links"]
    E --> CC["conventional commits<br/>(pull requests only)"]
    E --> PP["pilot (postgresql)<br/>build box · Grype image scan ·<br/>generate project · run its checks"]
    E --> PM["pilot (mysql)<br/>build box · generate project ·<br/>run its checks"]
    S & SH & CC & PP & PM --> G{"ci<br/>every job passed<br/>or was skipped?"}
    G -- yes --> OK(["required check green"])
    G -- no --> NO(["merge blocked"])
```

Release (`.github/workflows/release.yml`), started only when a person pushes a `vX.Y.Z` tag:

```mermaid
flowchart LR
    T(["push tag vX.Y.Z"]) --> GA["gate<br/>tag is annotated ·<br/>commit is on master ·<br/>ci passed on this exact commit"]
    GA --> PK["package<br/>git archive of box/, generator/<br/>and top-level files + checksum"]
    PK --> PB["publish<br/>verify checksum ·<br/>create GitHub Release"]
```

No image is built or published. The CI has run on GitHub's hosted runners since 2026-12-06, the box image included (pilot legs of 12 to 22 minutes); disk use was not recorded. `release.yml` ran only in a disposable copy of this repository. See the [task list](../todo.md) and [decision 0005](../decisions/0005-ci-graph.md).

## 10. A generated project's CI

A single job, `ci`, in the generated `.github/workflows/ci.yml`, on GitHub's `ubuntu-24.04` with a PostgreSQL or MariaDB service:

```mermaid
flowchart TD
    E(["push / pull request"]) --> A["Secret scan<br/>gitleaks"]
    A --> B["API checks<br/>bin/checks: lockfile · RSpec 100% ·<br/>N+1 · OpenAPI · RuboCop · Brakeman ·<br/>Reek · Flog/Flay · RubyCritic ·<br/>bundler-audit · licenses · SBOM ..."]
    B --> C["Client checks<br/>tool/checks --docs: format · analyzer ·<br/>lints · licenses · tests 100% ·<br/>goldens · leaks · a11y"]
    C --> D["Client build<br/>flutter build linux --analyze-size"]
    D --> F["Dart advisories<br/>OSV-Scanner"]
    F --> PR{"pull request?"}
    PR -- yes --> G["API contract changes<br/>oasdiff breaking"]
    G --> H["Mutation tests ≥ 80%"]
    H --> I
    PR -- no --> I["SBOM<br/>syft → sbom.cdx.json"]
    I --> J["Client to live API<br/>xvfb-run script/e2e"]
    J --> OK(["ci green"])
    W(["--windows"]) -.-> WJ["windows build job<br/>windows-2025 runner"]
    WB(["--web"]) -.-> WS["before the SBOM: web checks<br/>(web/tool/checks) · web advisories (OSV-Scanner) ·<br/>web mutation tests (pull requests)"]
```

Every step blocks on any finding. A step that was skipped or could not start has not passed ([`docs/checks.md`](constitution.md#documentsmd) in the generated project). It ran on GitHub for both databases on 2026-12-07; the `--web` and `--windows` steps have not run there yet.

Source: `generator/templates/root/.github/workflows/ci.yml`, `generator/templates/web_snippets/ci`, `generator/bin/vibedevbox` (`CI_DATABASES`, `CI_WINDOWS`).
