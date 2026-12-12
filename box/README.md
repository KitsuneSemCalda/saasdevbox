# The development box

This repository distributes the **description** of the box (`Containerfile`, `distrobox.ini` and scripts), not an image. No image is published to a registry: you build it on your own machine and can change it before building.

Inputs, versions and limits are in the [pilot definition](../docs/decisions/0001-pilot.md). Only an x86_64 host is covered.

## Requirements

| Need | Why | Required |
| --- | --- | --- |
| x86_64 Linux host | The only architecture checked | Yes |
| Rootless Podman (tested: 6.2.1) with subordinate ids for your user in `/etc/subuid` and `/etc/subgid` | Builds and runs the box | Yes |
| [Distrobox](https://distrobox.it) (tested: 1.8.2.5) | Creates the box and shares your home | Yes |
| 15 GB free in your home (the image is about 8.6 GB) | Image build | Yes |
| Network access | Setup and project generation download packages | Yes |
| A graphical session (Wayland or X11) | The Flutter desktop client | For the client |
| Access to `/dev/kvm` | The optional Android emulator | No |

On Arch: `sudo pacman -S podman distrobox`. Run `vibedevbox-host doctor` to check all of this and get the fix for each gap; it changes nothing.

## Install and enter

`vibedevbox-host` checks the host, builds the image locally and creates the box. The build takes a while and still downloads the packages and tools the Containerfile lists.

On Arch Linux, including Omarchy, install the package. It is built from the repository's default branch and is not published to the AUR:

```sh
git clone https://github.com/KitsuneSemCalda/vibedevbox.git vibedevbox && cd vibedevbox/packaging/arch
makepkg -si      # installs vibedevbox-host, podman and distrobox
vibedevbox-host doctor
vibedevbox-host setup
```

Without the package, run the same script from a clone: `box/vibedevbox-host setup`.

| Command | What it does |
| --- | --- |
| `doctor` | Checks the host against the requirements |
| `up` | `doctor`, then `setup`, then `android`, in one go. It does not start the emulator |
| `setup [--no-emacs]` | Builds the image, creates the box and installs Doom Emacs in its home (a few minutes; `--no-emacs` or `emacs=false` in the settings skips it, and a failure only warns) |
| `enter` | Opens a shell in the box: [Fish](#interactive-shell) |
| `run -- CMD...` | Runs a command in the box, in the current directory |
| `init [PATH] [options]` | Runs `vibedevbox init` in the box, in the current directory |
| `new NAME [options]` | Creates `NAME` in your projects directory with the configured database; kept from before `init` created projects |
| `android` | Installs the Android SDK, emulator and system image in the box; asks you to accept Google's terms first |
| `ios` | Installs [isim](#ios-simulator-isim), a third-party iOS simulator |
| `xcross` | Unpacks [xcross](#xcross-physical-iphone), a third-party tool for a physical iPhone |
| `emulator [start\|stop\|status] [--ios] [--headless]` | Starts, stops or checks the Android emulator, or isim with `--ios`, only when you ask. Inside the box the same thing is `vibedevbox-emulator start` |
| `update` | Rebuilds and recreates the box, keeping the previous image as `vibedevbox:previous` |
| `remove` | Deletes the box and its images, including `vibedevbox:previous`, keeping the box home and its databases |

### Settings

`~/.config/vibedevbox/config` holds one `key=value` per line (`#` starts a comment); all keys are optional and an unknown key or value is an error.

```ini
name=vibedevbox                          # box and image name
home=~/.local/share/vibedevbox/home      # the box's $HOME: caches, configuration, databases
projects=~/Projects                      # where `new` creates projects unless you pass --dir
database=postgresql                      # or mysql; the default for `new`
```

### Extra packages

To add packages or tools without editing this repository, create `~/.config/vibedevbox/extra.Containerfile`. It is built on top of the base image, and `update` rebuilds it:

```dockerfile
ARG BASE
FROM ${BASE}
RUN pacman -S --noconfirm neovim
```

The base image uses a dated package snapshot, so a package you add comes from that snapshot, not from current Arch. The extra layer is your responsibility: it is not tested here.

### Status

Tested with stub `podman` and `distrobox` (`test/host_test.sh`) and, on one real host (Arch, Podman 6.2.1, Distrobox 1.8.2.5, Intel GPU), by running `doctor`, `setup`, `update`, `new`, `run`, an `extra.Containerfile` layer, `remove`, the emulator (headless and with a window) and an Android debug build. `test/android_test.sh` runs the Android setup in a pseudo-terminal with a stub `sdkmanager`; with `LIVE=1` inside the box it also checks every package ID against the real `sdkmanager --list` and that `flutter doctor` accepts the toolchain. Not run end to end: `up` (its steps were run one by one), and the accept path with the real `sdkmanager` (a refusal was run for real; accepting means agreeing to Google's terms, which is yours to do). The package was built and its file layout checked, but not installed. `box/distrobox.ini` is only used by the manual steps below; the script writes its own manifest from your settings. A box created by hand from it does not get your host's Git, SSH and GitHub logins mounted (see [below](#git-ssh-and-github-logins)), and does not record the source hash that the update warning uses.

The first start of a new box runs `pacman` and can fail on a slow mirror; `setup` and `update` retry it three times. Commands run in the box through a login shell, because `GEM_HOME` and `CHROME_EXECUTABLE` come from `/etc/profile.d`.

The manual steps it runs, from the repository root:

```sh
podman build -t vibedevbox -f box/Containerfile .
distrobox assemble create --file box/distrobox.ini
distrobox enter vibedevbox
```

Inside, check the tools:

```sh
ruby --version && rails --version && flutter --version
postgres --version && mariadbd --version
flutter doctor
command -v vibedevbox
```

`flutter doctor` is expected to warn about Android until you run `vibedevbox-host android`. The box ships Chromium (`CHROME_EXECUTABLE=/usr/bin/chromium`) for Flutter web; this is untested on a real build, including whether Chromium's sandbox starts in the box. The host's Chrome is not used: `distrobox-host-exec` failed with exit 127 and no message when tried.

## Interactive shell

Fish is the login shell of your user inside the box (Distrobox runs `chsh -s /bin/fish` there when it creates the box), so `vibedevbox-host enter` and `distrobox enter vibedevbox` both open it. Your host shell is not changed, and the scripts, checks and CI stay in Bash. For a Bash session: `vibedevbox-host run -- bash -l`. A box created earlier needs `vibedevbox-host update`.

| Tool | Use |
| --- | --- |
| `starship` | Prompt |
| `zoxide` (`z`), `fzf` (Ctrl+R, Ctrl+T, Alt+C) | Moving around and searching interactively |
| `rg`, `fd`, `bat`, `eza` | Search contents, search files, view code, list files |
| `jq`, `yq` | JSON and YAML |
| `delta` | Diff viewer: `git diff \| delta`. `git` is not configured to use it |
| `lazygit`, `tmux` | Git interface and sessions |
| `mise` | Toolchain manager, activated in Fish |
| `gum` | Prompts: the questions of `vibedevbox init`, research and the loop |
| `go` | Go for `web/`, from go.dev with a pinned checksum; `GOTOOLCHAIN=local`, so it never downloads another toolchain |
| `ssh`, `gh` | Git over SSH and the GitHub CLI, with your host's logins ([below](#git-ssh-and-github-logins)) |
| `gh-cleaner` | Review and delete your GitHub repositories, with a classifier of your earlier choices ([gh-cleaner](https://github.com/KitsuneSemCalda/gh-cleaner)); start with `gh-cleaner --dry-run` |

Abbreviations, for a generated project's root: `api-check`, `app-check`, `web-check`, `dev`, `e2e` and `db` (`vibedevbox-db`); for the three steps: `vi-init`, `vi-plan` (`init --dry-run`), `clprompt` and `coprompt` (the loop), `clr-prompt` and `cor-prompt` (research). Every abbreviation is in [the CLI guide](../docs/guide/cli.md#fish-abbreviations).

In a generated project the prompt shows the Rails version in `api/Gemfile.lock`, the box's Flutter version, whether the database server is running and whether the API is. `API ●` means a server that wrote `api/tmp/pids/dev.pid` or `server.pid` is alive.

- Abbreviations for Git, listing files and going up (`gs`, `ll`, `...`), **Ctrl+G** to jump to a repository in your projects directory, and in tmux (prefix Ctrl+B) `|` and `-` to split, `h j k l` between panes, `S` to pick a session or open a project, `G` for lazygit and `P` for a shell in a popup. The full list is in [the CLI guide](../docs/guide/cli.md#keys).
- Your `~/.config/fish`, `~/.config/starship.toml` and `~/.tmux.conf` (or `~/.config/tmux/tmux.conf`) in the box home override the box defaults. A file in `~/.config/fish/conf.d/` named like one of the box's (`vibedevbox.fish`, `vibedevbox-abbr.fish`, `vibedevbox-keys.fish`) replaces it. The box's tmux files are in `/etc/vibedevbox/tmux/`.
- `tmux` in the box uses its own socket in `~/.vibedevbox/tmux`, so it does not join the host's server.
- Tools mise installs for a project come before the box's Ruby and Flutter; until you install one, the box's are used. A generated project has a `mise.toml` for CI, and mise warns about it until you run `mise trust` there.
- To make `git` page through delta: `git config --global core.pager delta` (it goes to the box's own Git settings).

## Git, SSH and GitHub logins

`setup` and `update` mount your host's `~/.gitconfig`, `~/.config/git/`, `~/.netrc`, `~/.ssh/` and `~/.config/gh/`, those that exist, **read-only** at the same places in the box home. So `git` commits as you, pushes over SSH or HTTPS, and `gh` and `gh-cleaner` are logged in, without a second login in the box. A box created earlier needs `vibedevbox-host update`. See [decision 0027](../docs/decisions/0027-host-git-logins.md).

- Change them on the host. `git config --global` in the box writes to the box's own `~/.config/vibedevbox/gitconfig`, which reads the host's files first.
- `gh auth login` fails in the box: log in on the host. A token kept in the host's keyring rather than `~/.config/gh/hosts.yml` is not seen; set `GH_TOKEN`.
- An edit to `~/.netrc` or `~/.gitconfig` that replaces the file reaches the box at the next `vibedevbox-host update`.
- SSH cannot remember a new host in the read-only `known_hosts`: connect to it once on the host.
- If the box home already has one of these with content of its own, it is kept and the host's is not mounted over it; `setup` says which.
- The agents of `vibedevbox loop` and `research` never see these files: their jail has its own home, no SSH and no network. Anything you run yourself in the box can use them, as on the host. The host's home stays reachable read-write at `$DISTROBOX_HOST_HOME`, as Distrobox always does.

## Editor

Emacs in the terminal is the box's editor: `EDITOR` and `VISUAL` are `emacs -nw`, so `git commit` and other tools open it. Doom Emacs goes in the box home, once; `setup` does it for a new home, and this is the command to run it by hand or to retry:

```sh
vibedevbox-emacs-setup   # Doom at a pinned commit; a few minutes the first time
emacs                    # SPC h d h is Doom's help; SPC g g is Magit
```

The configuration (`~/.config/doom`, copied from `/etc/vibedevbox/doom` only when you have none) covers Ruby and Rails, Go and Templ, HTML, CSS and JavaScript, Dart and Flutter, Elixir, Markdown, YAML, JSON, TOML and Org, with Magit and language servers through Eglot. The servers for Go, Ruby, Dart, HTML, CSS, JavaScript, JSON, YAML and TOML are in the box; Templ's is the `templ` that the project's `web/go.mod` pins (`go tool templ lsp`); Elixir's is not there. Doom lives in the box home and survives `vibedevbox-host update`; run `vibedevbox-emacs-setup` again after an update that changes its pinned commit, and `doom sync` after changing `~/.config/doom/init.el`. Your host's Emacs configuration is not used or touched. See [decision 0022](../docs/decisions/0022-terminal-emacs.md).

## Prepare a project

```sh
vibedevbox --version
vibedevbox init ~/Projects/shop --dry-run               # what it would do
vibedevbox init ~/Projects/shop                         # PostgreSQL
vibedevbox init ~/Projects/blog --database mysql        # MariaDB
cd ~/Projects/my-service && vibedevbox init             # an existing repository
```

In the box, `~` is the box's own home; use your host's paths (`$DISTROBOX_HOST_HOME/Projects/...`) or run `vibedevbox-host init` from the host directory.

`init` first says what it found and what it will do. For a missing or empty directory it creates a project; add `--web` for a web client in `web/` (Go, Templ, htmx, Alpine.js, Tailwind CSS). In a terminal it first asks about the product with `gum`; the answers go to `docs/product/context.md`. `--answers FILE` gives them as YAML, `--no-input` skips them.

For a repository that already exists, at its Git root, it adds the constitution, agent settings, skills and knowledge library without replacing any file, keeps any agent setup it finds, and writes `.vibedevbox.yml` with the checks, approved agents, logins and memory the loop may use. On a repository set up earlier it adds what is missing, or only verifies ([decisions 0019](../docs/decisions/0019-init-existing-projects.md), [0025](../docs/decisions/0025-one-init-command.md), [0026](../docs/decisions/0026-migrating-agent-projects.md)).

When it creates a project, it runs `rails new` and `flutter create`, which need network access, adds the example and runs `git init` without committing. It prints one line per step and keeps the full command output in a log under the temporary directory, whose path it prints; `--verbose` shows the output as it happens, and `vibedevbox --help` lists the naming rules.

It refuses a destination that already exists. A project's two databases (`_development` and `_test`) that already exist, for instance from an earlier project of the same name whose folder was removed, are reused with their data and say so (`Using the existing database ...`). If `rails db:prepare` cannot use one (tables of another kind of project under the same name), `init` drops it, creates it again and tries once more; the databases it creates it records as its own. If a step fails or you interrupt it, it prints the log and removes the files and the databases it created, and nothing else, so a reused database that was usable is never dropped (an empty directory you gave it stays); fix the cause and run it again. If it is killed outright, the next `init` there finds the `.vibedevbox-incomplete` it left and stops instead of building on it. Then, or if a database was created but the result never reached the generator, delete the incomplete directory and databases yourself (`vibedevbox-db drop postgresql NAME_development`, and `_test`). Gems already downloaded stay in your `GEM_HOME`.

Then start the project:

```sh
cd ~/Projects/shop
script/dev      # database, API and app
```

## Databases

```sh
vibedevbox-db start postgresql     # or mysql (MariaDB); also stop, status
vibedevbox-db create postgresql scratch          # fails if it exists
vibedevbox-db drop postgresql shop_development   # deletes that database
```

Servers listen on Unix sockets in `~/.vibedevbox/run` only, without passwords. Their data is in `~/.vibedevbox/` inside the box's home and **survives box recreation**. Before moving to a snapshot with a new major version, dump your data: the server will not open an older data directory.

## Other targets

- **AppImage:** `script/appimage` in a generated project. Expect it not to run on distributions older than the box's libraries.
- **Android:** Create a project with `vibedevbox init PATH --android`. Run `vibedevbox-host android` on the host to review Google's terms and install the SDK and emulator, then start the emulator with `vibedevbox-host emulator start`. See the generated project's README for the API and Flutter commands; `script/dev` runs the Linux client only. The [Android pilot](../docs/todo.md#2-build-and-recreate-the-box) exercised a debug build and notes flow on one emulator, both headless and windowed. A physical device, release build and signing have not been tested.
- **iOS:** see [isim](#ios-simulator-isim) below.
- **Windows:** `vibedevbox-wine program.exe` runs Windows programs with Proton-GE. Building a Flutter Windows app here does not work and is not set up.

## Coding agents

```sh
# Claude Code, Codex, ai-jail and ai-memory are already in the box (the image has them)
cd shop/api
vibedevbox loop --agent claude "Add pagination to the notes index"
```

`claude` and `codex` are then on `PATH` in Fish for ordinary sessions. `vibedevbox loop` (abbreviations `clprompt` and `coprompt`) is the unattended mode: no permission prompts, inside ai-jail, on a clone of `api/`, `app/` or `web/` (or of the whole repository set up with `init`), with commits only after the checks pass and nothing pushed. **ai-jail protects against an agent's mistakes, not against hostile code** ([decision 0011](../docs/decisions/0011-agent-environment.md)). One authenticated run with Claude Code and the host's login passed on 2026-12-09; Codex reached the API and hit the account's usage limit.

**Research.** `vibedevbox research --agent claude "question"` (abbreviations `clr-prompt` and `cor-prompt`) runs the same way but writes only the project's `.knowledge-library/`: research notes, sources, experiments and evidence. Experiments run on a throwaway copy, and their evidence is written by the runner, not the agent. You review the conclusion at the end and may approve an implementation objective for `vibedevbox loop` ([decision 0023](../docs/decisions/0023-research-mode.md)).

**Questions.** An agent that needs you stops an iteration with questions; the loop shows them with `gum`, with the agent's reasons, options, recommendation and evidence, and resumes with your answers. Decisions are recorded in `docs/decisions/`. Answers never loosen the jail, protected files or checks. Without a terminal the loop prints the questions and stops ([decision 0020](../docs/decisions/0020-loop-questions.md)).

**Login.** If you are logged in to Claude Code or Codex on the host, the loop uses that login: the box sees your home through Distrobox. It takes only the agent's own login from `~/.claude/.credentials.json` (not the MCP tokens kept in the same file) or `~/.codex/auth.json`, gives it to the agent in a private home for the project, and writes a renewed token back to that file. Both agents' refresh tokens work once, so a copy left behind would log the other side out ([decision 0017](../docs/decisions/0017-host-login-reuse.md)). Without a host login it uses the box's own (`vibedevbox loop login claude` or `codex`), then an API key from the environment (`ANTHROPIC_API_KEY`; `CODEX_API_KEY` or `OPENAI_API_KEY`). `--auth host|box|key` picks one. Not found: a login in the OS keyring or under a non-default `CLAUDE_CONFIG_DIR` or `CODEX_HOME`.

A generated project carries its own skills in `.agents/skills/` (Claude Code sees the same files through `.claude/skills/`) and three subagents, `reviewer`, `researcher` and `verifier` (the last runs on a small model; [decision 0014](../docs/decisions/0014-verifier-subagent.md)). The agents choose skills themselves; which ones they pick has not been measured yet ([decision 0012](../docs/decisions/0012-skill-library.md)).

## iOS simulator (isim)

```sh
vibedevbox-host ios                    # once: downloads isim 0.36.0 into the box home
vibedevbox-host emulator start --ios   # add --headless without a display
vibedevbox-host emulator stop --ios
```

[isim](https://github.com/kolabs-dev/isim) is **not Apple's simulator**. It runs Swift and Objective-C apps against its own reimplementation of the frameworks. **It has not been shown to run a Flutter app**, including the generated one, and it cannot build for a device ([decision 0008](../docs/decisions/0008-ios-alternatives.md)). Android stays the default and the only emulator that ran the app.

The release is pinned and checked against a checksum kept in `vibedevbox-ios-setup`; the project publishes no build attestation. `isim` on the box's `PATH` is that release (`isim install App.app`, `isim help`). Do not use `isim update`: it runs a script from the project's main branch.

## Files and persistence

| Path | Shared with the host | Survives box removal |
| --- | --- | --- |
| Your host home, same path | Yes, read and write | Yes |
| `~/.local/share/vibedevbox/home` (the box's `$HOME`: caches, configuration, databases) | Yes | Yes |
| Host `/tmp`, `/dev`, `/run/user/UID`; host root at `/run/host` | Yes | Yes (host files) |
| `/opt`, `/usr` and the rest of the box filesystem | No | **No** |

Keep projects under your host home. The container runs privileged on the host network, and also shares the display: **the box is not a security boundary**. Nothing in the image or templates should contain credentials or real customer data.

Your gems go to `$HOME/.gems/ruby-4.0`, which persists with the box's home. The Flutter SDK in `/opt/flutter` is writable inside the box, because Flutter writes into it; changes there are lost on recreation.

## Update or recreate

The image records a hash of the files it is built from (`box/Containerfile`, `box/bin`, `box/legacy`, `box/shell`, `box/doom`, `box/profile.sh` and `generator/`). `doctor` and every command that uses the box (`enter`, `run`, `init`, `new`, `android`, `ios`, `xcross`, `emulator`) warn when the box does not match your checkout, including a box built before this was recorded; run `update` then. It is a warning, not a block, and it says nothing about newer commits you have not pulled or about packages changed by hand inside the box.

The box is Arch Linux, with packages taken from one dated Arch Linux Archive snapshot. To update system packages, change `ARCH_SNAPSHOT` and the base image digest together; to update a tool, change its version and checksum; generator changes only need a rebuild. Running `pacman -Syu` inside the box has no effect beyond the snapshot. Then:

```sh
podman build -t vibedevbox -f box/Containerfile .
distrobox rm vibedevbox   # keeps the box home; do not pass --rm-home
distrobox assemble create --file box/distrobox.ini
```

After recreating, run `bundle install` and `flutter pub get` in each project (`gem pristine --all` if a native gem no longer loads). A rebuild is not bit-for-bit reproducible: transitive gems and the archive's availability can change. If a rebuild fails or misbehaves, keep the previous image under another tag (`podman tag vibedevbox vibedevbox:previous`, before building) and point `distrobox.ini` at it.

## Remove

```sh
distrobox rm vibedevbox
podman rmi vibedevbox
rm -r ~/.local/share/vibedevbox/home   # caches, configuration AND ALL DATABASES
```

## xcross (physical iPhone)

```sh
vibedevbox-host xcross                 # once: unpacks xcross 2.2.2 into the box home
```

[xcross](https://github.com/arxdeus/xcross) says it builds a Flutter app, signs it and installs it on an iPhone with iOS 17 or later from Linux. **It has not been run in this box**: no app was built with it and no iPhone was tried. The setup script only checks the pinned release against the checksum kept in `vibedevbox-xcross-setup` and unpacks it to `~/.local/lib/vibedevbox/xcross`; the project publishes no build attestation. It does not run `xcross setup` and does not install Swift 6.4, an Xcode SDK or any credentials. Those are yours, under Apple's terms.

xcross is under the AGPL-3.0. By default it signs in to Apple through a third-party anisette server that sees the login traffic; its documentation says an App Store Connect API key avoids that. See [decision 0008](../docs/decisions/0008-ios-alternatives.md).
