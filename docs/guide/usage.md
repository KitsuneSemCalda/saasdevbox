# How to use it

## Requirements

| Need | Notes |
| --- | --- |
| x86_64 Linux host | The only architecture checked |
| Rootless Podman with subordinate ids in `/etc/subuid` and `/etc/subgid` | Tested with 6.2.1 |
| [Distrobox](https://distrobox.it) | Tested with 1.8.2.5 |
| 15 GB free in your home | The image is about 8.6 GB |
| Network access | Setup and generation download packages |
| A graphical session | Only to run the Flutter desktop client |
| `/dev/kvm` | Only for the optional Android emulator |

`vibedevbox-host doctor` checks all of this, prints the fix for each gap and changes nothing.

## 1. Build the box (once)

```sh
cd "$HOME"
git clone https://github.com/KitsuneSemCalda/vibedevbox.git vibedevbox
cd vibedevbox
box/vibedevbox-host doctor
box/vibedevbox-host setup      # builds the image locally, creates the box and installs Doom Emacs in its home
```

The build downloads tools and packages and takes a while. Tools and the Arch snapshot are pinned by version and checksum in `box/Containerfile`.

## 2. Prepare a project: `init`

`init` takes a path (default: the current directory), looks at what is there and says which operation it will run and why, before anything is written ([decision 0025](../decisions/0025-one-init-command.md)):

| It finds | It does |
| --- | --- |
| Nothing, or an empty directory | **Creation**: a Rails API, a Flutter client, optionally a web client, with the notes example |
| A Git repository without agent instructions | **Initialization**: the method around your code, with a baseline report |
| A repository with `AGENTS.md`, `CLAUDE.md`, `.cursor/`, `.claude/` and so on | **Migration**: the same, keeping your instructions, skills and subagents, and listing possible conflicts ([decision 0026](../decisions/0026-migrating-agent-projects.md)) |
| `.saasdevbox.yml` (set up before the rename) | **Update**: adds what is missing; renames it to `.vibedevbox.yml` only with consent |
| `.vibedevbox.yml` | **Verification**, or **recovery** of the files that are missing |
| A project it generated | **Verification**, without changes |
| An empty repository, both configuration files, or a creation that was killed | Stops, shows the evidence and asks you to decide |

```sh
cd ~/Projects/my-service
vibedevbox-host init --dry-run        # the plan only
vibedevbox-host init                  # in a terminal: questions, the plan, then your approval

cd ~/Projects
vibedevbox-host init shop --database postgresql --web
```

`vibedevbox-host init` runs `vibedevbox init` in the box in the current directory; in the box, run `vibedevbox init` itself. When it creates a project, it first asks about the product with Gum (what it does, for whom, customers, business model, where it operates, the personal data it expects, other requirements, then the database and the optional platforms). The answers go to `docs/product/context.md` ([decision 0018](../decisions/0018-project-questionnaire.md)). For an existing repository it asks about the project instead: description, kind, architecture, the checks that verify a change, the files agents must not change, confidentiality, approved agents and logins ([decision 0019](../decisions/0019-init-existing-projects.md)). `--answers FILE` gives the answers as YAML, `--no-input` skips them, and without a terminal nothing is asked.

It never replaces a file. Changing one that exists (a section appended to `AGENTS.md` or `CLAUDE.md`, the rename) needs `modify_existing: true` in the answers file; without it, init keeps the file and says so. It does not run your checks (that would execute the project's code outside a sandbox); `vibedevbox loop` runs them in its jail before an agent starts. If init stops halfway, run it again: it adds only what is missing, and it writes `.vibedevbox.yml` last. For an existing repository, review what it wrote, including the baseline report in `.knowledge-library/research/`, and commit it: agents see only committed files.

Creation options: `--database postgresql|mysql` (mysql is MariaDB), `--android`, `--windows`, `--web`, `--verbose`. The project name is the directory's name. Creation runs `rails new` and `flutter create`, adds the notes example and runs `git init` without committing. It reuses databases of that name that already exist (and drops and creates them again if `db:prepare` cannot use them, [decision 0032](../decisions/0032-reuse-existing-databases.md)), refuses a destination that exists, and on failure removes only what it created. `--no-form` skips all of this stack and sets up only the framework in a new or empty directory. `vibedevbox new NAME --dir DIR` and `vibedevbox-host new NAME` still work and create `DIR/NAME`.

## 3. Run it

```sh
cd ~/Projects/shop
vibedevbox-host enter          # a Fish shell in the box (or: vibedevbox-host run -- script/dev)
dev                            # abbreviation for script/dev
```

`script/dev` starts the database server and the API, then opens the Linux app. Add a note, reload the list. Closing the app, pressing `q` or Ctrl+C stops what the script started.

## 4. Check your work

```sh
api-check        # cd api && bin/checks      (RSpec, RuboCop, Brakeman, bundler-audit, and more)
app-check        # cd app && tool/checks     (format, analyzer, lints, licenses, tests, goldens)
e2e              # script/e2e                (client against the live API; needs a display)
```

The generated `docs/checks.md` lists every check, what it blocks on and what it does not cover. Do not weaken or skip a check to finish a task.

## 5. Work with a coding agent

Two ways:

- **Interactive.** Claude Code, Codex, ai-jail and ai-memory are in the box already. Log in with your own account the first time you start `claude` or `codex` (the box home keeps the login; the loop does not need it, it uses the host's), then start the agent in the project. It reads `AGENTS.md` and the constitution, and chooses skills itself.
- **Unattended loop.** `vibedevbox loop --agent claude "Add pagination to the notes index"` runs the agent without permission prompts, inside the ai-jail sandbox, on a clone of `api/`, `app/` or `web/` (in a repository set up with `init`, of the whole repository), and commits only after the checks pass. When it needs you, it asks in Gum and continues with your answers. Nothing is pushed. ai-jail protects against an agent's mistakes, not against hostile code ([decision 0011](../decisions/0011-agent-environment.md)).
- **Research.** `vibedevbox research --agent claude "Is the notes search fast enough at 100,000 notes?"` investigates instead of implementing: the agent writes notes, sources and experiments only in `.knowledge-library/`, the runner executes its experiments on a throwaway copy and records the raw output as evidence, and you review the conclusion at the end. Research may end without any code change; an objective you approve is handed to `vibedevbox loop`, not run ([decision 0023](../decisions/0023-research-mode.md)).

## 6. Other targets

| Target | How | Status |
| --- | --- | --- |
| Linux desktop | default | Exercised on one host |
| AppImage | `script/appimage` | May not run on distributions older than the box |
| Android | `vibedevbox init PATH --android`, then `vibedevbox-host android` (you accept Google's terms) and `vibedevbox-host emulator start` | Debug build and notes flow on one emulator; no device, release or signing |
| Windows | `--windows` adds a CI job that builds it on a GitHub runner | The box cannot build it; not run |
| iOS | `vibedevbox-host ios` (isim) or `xcross` | Third-party; neither has been shown to run the generated app |

## 7. Maintain the box

| Task | Command |
| --- | --- |
| Rebuild and recreate, keeping `vibedevbox:previous` | `vibedevbox-host update` |
| Delete the box and images, keeping databases | `vibedevbox-host remove` |
| Delete everything including databases | `rm -r ~/.local/share/vibedevbox/home` (`saasdevbox` for a box made before the rename) |

`doctor` and every command that uses the box (`enter`, `run`, `init`, `new`, `android`, `ios`, `xcross`, `emulator`) warn when the box does not match your checkout; run `update` then. Settings live in `~/.config/vibedevbox/config`; extra packages go in `~/.config/vibedevbox/extra.Containerfile`. Details: [box/README.md](../../box/README.md).

A box set up as **SaaSDevBox** keeps its names: `vibedevbox-host` finds `~/.config/saasdevbox` and `~/.local/share/saasdevbox/home`, uses the box `saasdevbox` and its home as they are, and `doctor` reports it as `legacy`. `update` rebuilds that box with the new commands; the old command names still work and print a notice. Nothing is moved; [decision 0024](../decisions/0024-vibedevbox-rename.md) shows how to move it by hand if you want the new names.

## Safety notes

- The box shares your home, display and network and runs privileged. **It is not a security boundary.** Keep real customer data and credentials out of it.
- Databases listen on Unix sockets without passwords. Their data outlives both the box and projects.
- The generated `.claude/settings.json` and `.codex/config.toml` deny reading `.env` and Rails keys and ask before `git push`, `curl`, `wget` and adding a dependency. This is a minimum, not a guarantee; see the limits in the generated `AGENTS.md`.
