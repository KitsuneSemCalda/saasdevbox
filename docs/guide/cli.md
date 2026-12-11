# CLI and abbreviations

Three command groups exist: the host script, `vibedevbox` and the in-box tools.

## `vibedevbox-host` (on the host)

Source: `box/vibedevbox-host`. Run it from a clone, or install it with the Arch package in `packaging/arch`.

| Command | What it does |
| --- | --- |
| `doctor` | Checks the host against the requirements; changes nothing |
| `setup [--no-emacs]` | Builds the image and creates the box, with the host's Git, SSH, netrc and gh logins read-only in its home, then installs Doom Emacs in the home (`--no-emacs`, or `emacs=false` in the settings, skips it) |
| `up` | `doctor`, `setup`, then `android`; does not start the emulator |
| `enter` | Opens a Fish shell in the box |
| `run -- CMD...` | Runs a command in the box, in the current directory |
| `init [PATH] [options]` | Runs `vibedevbox init` in the box, in the current directory |
| `new NAME [options]` | Creates `NAME` in your projects directory (`projects=` setting), with the `database=` setting; kept from before `init` created projects |
| `android` | Installs the Android SDK, emulator and system image; asks you to accept Google's terms |
| `ios` | Installs isim, a third-party iOS simulator |
| `xcross` | Unpacks xcross, a third-party physical-iPhone tool |
| `emulator [start\|stop\|status] [--ios] [--headless]` | Controls the emulator, only when asked |
| `update` | Rebuilds and recreates the box, keeping `vibedevbox:previous` |
| `remove` | Deletes the box and images, keeping the box home and databases |

## `vibedevbox` (inside the box)

Source: `generator/bin/vibedevbox`. Three commands are the public interface: `init` prepares a project, `research` produces verifiable knowledge, `loop` implements an approved objective.

```sh
vibedevbox --version
vibedevbox init [PATH] [--dry-run] [--answers FILE] [--no-input] [--as create|initialize] [--no-form]
                [--database postgresql|mysql] [--android] [--windows] [--web] [--verbose]
vibedevbox research --agent claude|codex [--allow-host HOST]... "question"
vibedevbox loop --agent claude|codex [options] "objective"
vibedevbox new NAME [--dir PARENT] [creation options]     # kept: the same as init PARENT/NAME
```

### `vibedevbox init`

Inspects PATH (default: the current directory), classifies it from the files there, and prints the operation and its evidence before anything else ([decision 0025](../decisions/0025-one-init-command.md)):

| State, from files | Operation | Writes |
| --- | --- | --- |
| PATH missing, or an empty directory | Creation | The whole project |
| Files, no agent instructions | Initialization | Constitution, skills, subagents, knowledge library, `AGENTS.md`, `CLAUDE.md`, agent settings, `.vibedevbox.yml`, a baseline report |
| `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `.cursorrules`, `.cursor/`, `.claude/`, `.codex/`, `.agents/`, `.github/copilot-instructions.md` and others | Migration | The same, keeping the project's files; links its skills for the other agent; the report lists possible conflicts ([decision 0026](../decisions/0026-migrating-agent-projects.md)) |
| `.saasdevbox.yml` | Update | What is missing; the rename to `.vibedevbox.yml` with consent |
| `.vibedevbox.yml`, or VibeDevBox files without it | Recovery, or Verification when nothing is missing | What is missing |
| `.constitution/`, `api/` and `app/`, no `.vibedevbox.yml` | Verification of a generated project | Nothing |
| Only `.git` | Needs a decision: `--as create` or `--as initialize` (Gum asks in a terminal) | |
| Both configuration files; `.vibedevbox-incomplete` (a killed creation) | Stops with the evidence | Nothing |

| Option | Meaning |
| --- | --- |
| `--dry-run` | Print the state, the evidence and the plan; write nothing, touch no database |
| `--answers FILE` | YAML answers. Creation: the product questions (`product`, `purpose`, `audience`, `customers`, `business_model`, `jurisdictions`, `other_jurisdictions`, `data`, `requirements`). Otherwise: `project`, `description`, `kind`, `architecture`, `checks`, `protected`, `confidentiality`, `agents`, `auth`, `memory`, `check_hosts`, `personal_data`, `constraints`, `modify_existing` |
| `--no-input` | Ask nothing, even in a terminal |
| `--as OPERATION` | Only where init needs a decision |
| `--no-form` | For a path that is missing or empty (or has only `.git`): skip creation and set up only the framework, in a new Git repository, with none of the Rails, Flutter or web stack. The toolchain is yours: put its commands in `checks` of `.vibedevbox.yml`. Refused with a stack option or for a directory that has files |
| `--database`, `--android`, `--windows`, `--web`, `--verbose` | Creation only; refused for any other operation. `--web` adds the Go, Templ, htmx, Alpine.js and Tailwind CSS client ([decision 0016](../decisions/0016-web-quality-tools.md)) |

Rules that hold for every operation: no file is replaced; an existing file is changed (a marked section appended to `AGENTS.md` or `CLAUDE.md`, the rename) only with `modify_existing: true`; nothing is written outside the repository, even through a link; in a terminal the plan is approved before it is applied, and Ctrl+C leaves nothing; `.vibedevbox.yml` is written last, so a stopped run is finished by running again, and a run with nothing to do changes nothing. By default no agent is approved, the personal host login is not allowed and memory is off.

Creation: the name is the directory's name (`a-z`, `0-9` and `_`, starting with a letter, at most 50 characters; names reserved by Dart, Ruby, Rails or the example are refused). In a terminal with `gum` it asks about the product first ([decision 0018](../decisions/0018-project-questionnaire.md)). It runs, in order: `rails new api --api` (many Rails parts skipped), `rails generate model Note`, the pinned quality gems added with a 7-day release cooldown, `flutter create`, the Dart packages, optionally the web client, then the templates and `git init` without committing. Output is one line per step; the full log is a file whose path is printed and which is shown on failure. At the end it checks that the result is a complete generated project.

Initialization and migration detect the build files and propose their usual checks; init does not run them. See [decision 0019](../decisions/0019-init-existing-projects.md) for the questions and `.vibedevbox.yml`.

### `vibedevbox loop`

Unattended agent run: `--agent claude|codex`. Runs without permission prompts, only inside ai-jail, on a separate clone of one subsystem (`api`, `app` or `web`, from the directory you are in or `--scope`). Checks run in a second jail; commits are made outside it after they pass; nothing is pushed. Protected files (check definitions, lockfiles, `Gemfile`, `pubspec.yaml`, `go.mod`, `mise.toml`, linter configuration) cannot be changed by the agent. Limits: `--max-iterations` (default 5) and `--max-minutes` (default 60); `--fresh` starts a new clone. Exit status: 0 completed, 2 usage, 3 needs your authorization or answers, 4 blocked, 5 no progress, 6 limit reached, 7 sandbox or infrastructure failure, 130 interrupted. Login (`--auth`, default `auto`): your login on the host is used first, then the box's own (`vibedevbox loop login claude` or `codex`), then an API key (`ANTHROPIC_API_KEY`; `CODEX_API_KEY` or `OPENAI_API_KEY`). From the host's file only the agent's own login is taken; a token the agent renews is written back to the host ([decision 0017](../decisions/0017-host-login-reuse.md)). Details: [decision 0011](../decisions/0011-agent-environment.md), and `vibedevbox loop --help`.

In a repository set up with `init`, the scope is the whole repository (branch `loop/repo`), the checks are those in `.vibedevbox.yml` and run once before the agent starts, and the file decides which agents and logins may be used and whether memory is kept.

When an agent needs the developer, it ends an iteration with `needs_input` and up to five questions; the loop shows each with `gum` (why it asks, the options and their trade-offs, its recommendation, evidence and uncertainty) and passes the answers to the next iteration. Decisions and authorizations are recorded in `docs/decisions/`. An answer never changes the sandbox, protected files or checks. Without a terminal, or on Ctrl+C, the loop prints the questions and stops with exit 3 ([decision 0020](../decisions/0020-loop-questions.md)).

### `vibedevbox research`

Research instead of implementation, with the same runner, login, jail, memory and questions as the loop ([decision 0023](../decisions/0023-research-mode.md)). The agent may read the whole project and writes only `.knowledge-library/`; its other changes are discarded. Experiments it lists run on a throwaway copy of the project in the checks' jail, without network unless `--allow-host` names hosts (a repository set up with `init` must list them in `research_hosts` in `.vibedevbox.yml`); the runner writes each one's command, machine, exit status, time and raw output to `.knowledge-library/evidence/`, which the agent cannot write. A claim marked `[Tested]`, `[Measured]` or `[Validated]` must cite such a file. The run ends with your review in Gum: conclude, investigate further or challenge a finding, or approve one of the proposed implementation objectives. An approved objective is recorded in `.knowledge-library/objectives/` and the `vibedevbox loop` command to implement it is printed; nothing is implemented or merged by research. Rules for agents: `.constitution/RESEARCH.md`.

## Tools inside the box

| Tool | Use |
| --- | --- |
| `vibedevbox-db start\|stop\|status postgresql\|mysql` | Database servers on Unix sockets in `$VIBEDEVBOX_STATE/run` (`~/.vibedevbox`, or `~/.saasdevbox` in a box home from before the rename) |
| `vibedevbox-db create\|drop DB NAME [TOKEN]` | Create or delete one database (`drop` deletes data). With a token, `create` records it and `drop` removes only a database that carries it (exit 3 otherwise); the generator and `script/e2e` use this |
| `vibedevbox-db exists DB NAME`, `vibedevbox-db instance DB` | Used by scripts: whether a database exists; which server instance is running |
| `vibedevbox-emacs-setup` | Installs Doom Emacs in the box home at a pinned commit, with the box's configuration unless you have one |
| `vibedevbox-agents-setup` | The pinned Claude Code, Codex, ai-jail and ai-memory. The image build runs it with `--system`; without an argument it installs the same versions in your home, which you use to move to other versions |
| `vibedevbox-android-setup`, `vibedevbox-emulator start\|stop\|status [--ios] [--headless]` | Android SDK and emulator. `VIBEDEVBOX_EMULATOR_GPU` (default `swiftshader_indirect`; `auto` uses the host GPU), `VIBEDEVBOX_EMULATOR_PORT` (default 5554) and `VIBEDEVBOX_EMULATOR_TIMEOUT` (boot, default 300 s) change it |
| `vibedevbox-ios-setup`, `isim`, `vibedevbox-xcross-setup` | Third-party iOS options |
| `vibedevbox-wine program.exe` | Runs Windows programs with Proton-GE |
| `gum` | Prompts used by `init` and the loop's and research's questions |
| `go` | Go 1.27.5 for `web/` (`GOTOOLCHAIN=local`: it never downloads another toolchain) |
| `vibedevbox-prompt` | Prompt segments for the project (Rails version, database, API state) |
| `vibedevbox-projects`, `vibedevbox-session` | Used by Fish's Ctrl+G and tmux's `prefix S`: list the Git repositories in your projects directory, open one as a tmux session |
| `ssh`, `gh` | Git over SSH and the GitHub CLI with the host's logins, mounted read-only ([box guide](../../box/README.md#git-ssh-and-github-logins)) |
| `gh-cleaner [--dry-run] [--forks]` | Review and delete your GitHub repositories; reads `~/.netrc`; deleting asks twice |

Interactive shell tools: `starship`, `zoxide` (`z`), `fzf` (Ctrl+R, Ctrl+T, Alt+C), `rg`, `fd`, `bat`, `eza`, `jq`, `yq`, `delta`, `lazygit`, `tmux`, `mise`.

## Fish abbreviations

Defined in `box/shell/fish/conf.d/vibedevbox-abbr.fish`; interactive Fish only. Abbreviations expand when you press Space or Enter, so the history keeps the full command. Scripts and CI stay in Bash.

| Abbreviation | Expands to | Purpose |
| --- | --- | --- |
| `api-check` | `cd api; and bin/checks` | Run all API checks |
| `app-check` | `cd app; and tool/checks` | Run all Flutter checks |
| `web-check` | `cd web; and tool/checks` | Run all web client checks |
| `dev` | `script/dev` | Start database, API and app |
| `e2e` | `script/e2e` | Client against the live API |
| `db` | `vibedevbox-db` | Database helper |
| `vi-init` | `vibedevbox init` | Prepare the project in this directory |
| `vi-plan` | `vibedevbox init --dry-run` | What init would do here, without doing it |
| `clprompt` | `vibedevbox loop --agent claude` | Unattended Claude implementation run |
| `coprompt` | `vibedevbox loop --agent codex` | Unattended Codex implementation run |
| `clr-prompt` | `vibedevbox research --agent claude` | Claude research run |
| `cor-prompt` | `vibedevbox research --agent codex` | Codex research run |
| `g`, `gs`, `gd`, `gds`, `ga`, `gc`, `gsw`, `gl` | `git`, `git status -sb`, `git diff`, `git diff --staged`, `git add`, `git commit`, `git switch`, `git log --oneline --graph --decorate -20` | Git |
| `lg` | `lazygit` | Git interface |
| `ll`, `la`, `lt` | `eza -l`, `eza -la` (with Git status, directories first), `eza --tree --level=2 --git-ignore` | Listing files |
| `..`, `...`, `....` | `cd ..`, `cd ../..`, `cd ../../..` | Going up |
| `tm` | `tmux new-session -A -s main` | Attach to the session `main`, or create it |

## Keys

Fish: **Ctrl+G** picks a Git repository in your projects directory (`VIBEDEVBOX_PROJECTS`, by default `Projects` in your host home) and goes there. fzf keeps Ctrl+R (history), Ctrl+T (files) and Alt+C (directories); Fish's own keys are unchanged.

tmux (prefix **Ctrl+B**, as in tmux; `prefix ?` lists every key):

| Key | Action |
| --- | --- |
| `\|`, `-` (also `%`, `"`) | Split side by side, or one above the other, in the current directory; `c` opens a window there |
| `h` `j` `k` `l` | Move between panes; `H` `J` `K` `L` resize (repeatable). Last window, tmux's `l`, is on `a` |
| `e` | Close the other panes, after asking |
| `S` | Popup: switch to a session, or open a project as a session named after it |
| `N` | New named session; tmux's `s` still lists sessions and windows |
| `G` | Popup: lazygit in the current directory |
| `P` | Popup: a shell in the current directory |
| `R` | Reload the box's files and your own |
| Ctrl+Shift+Left/Right (no prefix) | Move the window left or right |
| Copy mode | `v` selects, Ctrl+V for a rectangle, `y` copies (also to the system clipboard through the terminal) |

Windows and panes count from 1, the mouse works, and new windows are named after their directory. The status line, borders, popups, prompt and fzf use the terminal's own colors with cyan as the accent, so they follow a dark or light terminal theme. See [decision 0021](../decisions/0021-shell-and-tmux.md).

Other project abbreviations (PRD, TRD, SBOM, DPIA and so on) are in the [glossary](glossary.md).
