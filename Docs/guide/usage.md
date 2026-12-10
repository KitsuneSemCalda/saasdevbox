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
git clone https://github.com/KitsuneSemCalda/saasdevbox.git vibedevbox
cd vibedevbox
box/vibedevbox-host doctor
box/vibedevbox-host setup      # builds the image locally and creates the box
```

The build downloads tools and packages and takes a while. Tools and the Arch snapshot are pinned by version and checksum in `box/Containerfile`.

## 2. Create a project

```sh
box/vibedevbox-host new shop --dir "$HOME/Projects" --database postgresql
```

In a terminal it first asks, with Gum, about the product: what it does, for whom, customers, business model, where it will operate, the personal data it expects, other requirements, then the database and the optional platforms. The answers go to `docs/product/context.md` and prefill parts of the PRD and TRD; `AGENTS.md` points to them without changing its rules ([decision 0018](../decisions/0018-project-questionnaire.md)). `--answers FILE` gives them as YAML, `--no-input` skips them, and without a terminal nothing is asked.

Options: `--database postgresql|mysql` (mysql is MariaDB), `--android`, `--windows`, `--web`, `--answers FILE`, `--no-input`, `--verbose`. The generator runs `rails new` and `flutter create`, adds the notes example, and runs `git init` without committing. It refuses names that already exist as a directory or a database, and on failure removes only what it created.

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

- **Interactive.** Run `vibedevbox-agents-setup` once in the box (installs Claude Code, Codex, ai-jail and ai-memory through mise), log in with your own account, then start the agent in the project. It reads `AGENTS.md` and the constitution, and chooses skills itself.
- **Unattended loop.** `vibedevbox loop --agent claude "Add pagination to the notes index"` runs the agent without permission prompts, inside the ai-jail sandbox, on a clone of `api/` or `app/`, and commits only after the checks pass. Nothing is pushed. ai-jail protects against an agent's mistakes, not against hostile code ([decision 0011](../decisions/0011-agent-environment.md)).
- **Research.** `vibedevbox research --agent claude "Is the notes search fast enough at 100,000 notes?"` investigates instead of implementing: the agent writes notes, sources and experiments only in `.knowledge-library/`, the runner executes its experiments on a throwaway copy and records the raw output as evidence, and you review the conclusion at the end. Research may end without any code change; an objective you approve is handed to `vibedevbox loop`, not run ([decision 0023](../decisions/0023-research-mode.md)).

## 6. Other targets

| Target | How | Status |
| --- | --- | --- |
| Linux desktop | default | Exercised on one host |
| AppImage | `script/appimage` | May not run on distributions older than the box |
| Android | `vibedevbox new NAME --android`, then `vibedevbox-host android` (you accept Google's terms) and `vibedevbox-host emulator start` | Debug build and notes flow on one emulator; no device, release or signing |
| Windows | `--windows` adds a CI job that builds it on a GitHub runner | The box cannot build it; not run |
| iOS | `vibedevbox-host ios` (isim) or `xcross` | Third-party; neither has been shown to run the generated app |

## 7. Maintain the box

| Task | Command |
| --- | --- |
| Rebuild and recreate, keeping `vibedevbox:previous` | `vibedevbox-host update` |
| Delete the box and images, keeping databases | `vibedevbox-host remove` |
| Delete everything including databases | `rm -r ~/.local/share/vibedevbox/home` |

`enter`, `run`, `new` and `doctor` warn when the box does not match your checkout; run `update` then. Settings live in `~/.config/vibedevbox/config`; extra packages go in `~/.config/vibedevbox/extra.Containerfile`. Details: [box/README.md](../../box/README.md).

## Safety notes

- The box shares your home, display and network and runs privileged. **It is not a security boundary.** Keep real customer data and credentials out of it.
- Databases listen on Unix sockets without passwords. Their data outlives both the box and projects.
- The generated `.claude/settings.json` and `.codex/config.toml` deny reading `.env` and Rails keys and ask before `git push`, `curl`, `wget` and adding a dependency. This is a minimum, not a guarantee; see the limits in the generated `AGENTS.md`.
