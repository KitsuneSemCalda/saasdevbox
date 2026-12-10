# CLI and abbreviations

Three command groups exist: the host script, the generator and in-box tools.

## `saasdevbox-host` (on the host)

Source: `box/saasdevbox-host`. Run it from a clone, or install it with the Arch package in `packaging/arch`.

| Command | What it does |
| --- | --- |
| `doctor` | Checks the host against the requirements; changes nothing |
| `setup` | Builds the image and creates the box |
| `up` | `doctor`, `setup`, then `android`; does not start the emulator |
| `enter` | Opens a Fish shell in the box |
| `run -- CMD...` | Runs a command in the box, in the current directory |
| `new NAME [options]` | Creates a project; same options as `saasdevbox new` |
| `android` | Installs the Android SDK, emulator and system image; asks you to accept Google's terms |
| `ios` | Installs isim, a third-party iOS simulator |
| `xcross` | Unpacks xcross, a third-party physical-iPhone tool |
| `emulator [start\|stop\|status] [--ios] [--headless]` | Controls the emulator, only when asked |
| `update` | Rebuilds and recreates the box, keeping `saasdevbox:previous` |
| `remove` | Deletes the box and images, keeping the box home and databases |

## `saasdevbox` (generator, inside the box)

Source: `generator/bin/saasdevbox`.

```sh
saasdevbox --version
saasdevbox new NAME [--dir PARENT] [--database postgresql|mysql] [--android] [--windows] [--web]
                    [--answers FILE] [--no-input] [--verbose]
saasdevbox init [DIR] [--answers FILE] [--no-input]
saasdevbox loop [options] "objective"
```

| Option | Meaning |
| --- | --- |
| `--dir PARENT` | Directory that will contain the project (default: current) |
| `--database NAME` | `postgresql` (default) or `mysql` (MariaDB) |
| `--android` | Also create the Android app |
| `--windows` | Also create the Windows app; CI builds it |
| `--web` | Also create the web client in `web/` (Go, Templ, htmx, Alpine.js, Tailwind CSS) with its checks and CI steps ([decision 0016](../decisions/0016-web-quality-tools.md)) |
| `--answers FILE` | Answers to the product questions as YAML, instead of asking (keys: `product`, `purpose`, `audience`, `customers`, `business_model`, `jurisdictions`, `other_jurisdictions`, `data`, `requirements`) |
| `--no-input` | Ask nothing, even in a terminal |
| `--verbose` | Show the output of every command |

Names: `a-z`, `0-9` and `_`, starting with a letter, at most 50 characters. Names reserved by Dart, Ruby, Rails or the example are refused. Output is one line per step; the full log is a file whose path is printed and which is shown on failure.

In a terminal with `gum`, `new` asks about the product before creating anything (Ctrl+C cancels, leaving nothing). The answers fill `docs/product/context.md`; see [decision 0018](../decisions/0018-project-questionnaire.md) for the questions, the allowed values and what each one fills.

What `new` runs, in order: `rails new api --api` (many Rails parts skipped), `rails generate model Note`, the pinned quality gems added with a 7-day release cooldown, `flutter create`, the Dart packages, then the templates are copied in and `git init` runs without committing.

### `saasdevbox init`

Brings the method to an existing Git repository, at its root, without replacing anything: the constitution, `CLAUDE.md`, agent settings, subagents and the skills that fit, plus `.saasdevbox.yml`, the loop's configuration (checks, protected paths, approved agents, allowed logins, memory, hosts the checks may reach). It detects the build files and proposes their usual checks; in a terminal it asks with `gum`, and it shows the plan before writing. An existing `AGENTS.md` or `CLAUDE.md` gets a marked section appended only with consent (`modify_existing: true` in an answers file). By default no agent is approved, the personal host login is not allowed and memory is off. Answers file keys: `project`, `description`, `kind`, `architecture`, `checks`, `protected`, `confidentiality`, `agents`, `auth`, `memory`, `check_hosts`, `personal_data`, `constraints`, `modify_existing`. See [decision 0019](../decisions/0019-init-existing-projects.md).

### `saasdevbox loop`

Unattended agent run: `--agent claude|codex`. Runs without permission prompts, only inside ai-jail, on a separate clone of one subsystem (`api` or `app`). Checks run in a second jail; commits are made outside it after they pass; nothing is pushed. Protected files (check definitions, lockfiles, `Gemfile`, `pubspec.yaml`, linter configuration) cannot be changed by the agent. Login (`--auth`, default `auto`): your login on the host is used first, then the box's own (`saasdevbox loop login claude` or `codex`), then an API key (`ANTHROPIC_API_KEY`; `CODEX_API_KEY` or `OPENAI_API_KEY`). From the host's file only the agent's own login is taken; a token the agent renews is written back to the host ([decision 0017](../decisions/0017-host-login-reuse.md)). Details: [decision 0011](../decisions/0011-agent-environment.md), and `saasdevbox loop --help`.

In a repository set up with `init`, the scope is the whole repository (branch `loop/repo`), the checks are those in `.saasdevbox.yml` and run once before the agent starts, and the file decides which agents and logins may be used and whether memory is kept.

When an agent needs the developer, it ends an iteration with `needs_input` and up to five questions; the loop shows each with `gum` (why it asks, the options and their trade-offs, its recommendation, evidence and uncertainty) and passes the answers to the next iteration. Decisions and authorizations are recorded in `docs/decisions/`. An answer never changes the sandbox, protected files or checks. Without a terminal, or on Ctrl+C, the loop prints the questions and stops with exit 3 ([decision 0020](../decisions/0020-loop-questions.md)).

## Tools inside the box

| Tool | Use |
| --- | --- |
| `saasdevbox-db start\|stop\|status postgresql\|mysql` | Database servers on Unix sockets in `~/.saasdevbox/run` |
| `saasdevbox-db create\|drop DB NAME` | Create or delete one database (`drop` deletes data) |
| `saasdevbox-agents-setup` | Installs Claude Code, Codex, ai-jail, ai-memory |
| `saasdevbox-android-setup`, `saasdevbox-emulator` | Android SDK and emulator |
| `saasdevbox-ios-setup`, `isim`, `saasdevbox-xcross-setup` | Third-party iOS options |
| `saasdevbox-wine program.exe` | Runs Windows programs with Proton-GE |
| `gum` | Prompts used by `new`, `init` and the loop's questions |
| `go` | Go 1.27.5 for `web/` (`GOTOOLCHAIN=local`: it never downloads another toolchain) |
| `saasdevbox-prompt` | Prompt segments for the project (Rails version, database, API state) |

Interactive shell tools: `starship`, `zoxide` (`z`), `fzf` (Ctrl+R, Ctrl+T, Alt+C), `rg`, `fd`, `bat`, `eza`, `jq`, `yq`, `delta`, `lazygit`, `tmux`, `mise`.

## Fish abbreviations

Defined in `box/shell/saasdevbox.fish`; interactive Fish only. Use them from a generated project's root. Scripts and CI stay in Bash.

| Abbreviation | Expands to | Purpose |
| --- | --- | --- |
| `api-check` | `cd api; and bin/checks` | Run all API checks |
| `app-check` | `cd app; and tool/checks` | Run all Flutter checks |
| `dev` | `script/dev` | Start database, API and app |
| `e2e` | `script/e2e` | Client against the live API |
| `db` | `saasdevbox-db` | Database helper |
| `clprompt` | `saasdevbox loop --agent claude` | Unattended Claude run |
| `coprompt` | `saasdevbox loop --agent codex` | Unattended Codex run |

Other project abbreviations (PRD, TRD, SBOM, DPIA and so on) are in the [glossary](glossary.md).
