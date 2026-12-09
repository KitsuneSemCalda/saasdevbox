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
saasdevbox new NAME [--dir PARENT] [--database postgresql|mysql] [--android] [--windows] [--verbose]
saasdevbox loop [options] "objective"
```

| Option | Meaning |
| --- | --- |
| `--dir PARENT` | Directory that will contain the project (default: current) |
| `--database NAME` | `postgresql` (default) or `mysql` (MariaDB) |
| `--android` | Also create the Android app |
| `--windows` | Also create the Windows app; CI builds it |
| `--verbose` | Show the output of every command |

Names: `a-z`, `0-9` and `_`, starting with a letter, at most 50 characters. Names reserved by Dart, Ruby, Rails or the example are refused. Output is one line per step; the full log is a file whose path is printed and which is shown on failure.

What `new` runs, in order: `rails new api --api` (many Rails parts skipped), `rails generate model Note`, the pinned quality gems added with a 7-day release cooldown, `flutter create`, the Dart packages, then the templates are copied in and `git init` runs without committing.

### `saasdevbox loop`

Unattended agent run: `--agent claude|codex`. Runs without permission prompts, only inside ai-jail, on a separate clone of one subsystem (`api` or `app`). Checks run in a second jail; commits are made outside it after they pass; nothing is pushed. Protected files (check definitions, lockfiles, `Gemfile`, `pubspec.yaml`, linter configuration) cannot be changed by the agent. Log in first with `saasdevbox loop login claude` (or `codex`). Details: [decision 0011](../decisions/0011-agent-environment.md), and `saasdevbox loop --help`.

## Tools inside the box

| Tool | Use |
| --- | --- |
| `saasdevbox-db start\|stop\|status postgresql\|mysql` | Database servers on Unix sockets in `~/.saasdevbox/run` |
| `saasdevbox-db create\|drop DB NAME` | Create or delete one database (`drop` deletes data) |
| `saasdevbox-agents-setup` | Installs Claude Code, Codex, ai-jail, ai-memory |
| `saasdevbox-android-setup`, `saasdevbox-emulator` | Android SDK and emulator |
| `saasdevbox-ios-setup`, `isim`, `saasdevbox-xcross-setup` | Third-party iOS options |
| `saasdevbox-wine program.exe` | Runs Windows programs with Proton-GE |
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
