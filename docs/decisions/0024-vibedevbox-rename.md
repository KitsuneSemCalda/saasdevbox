# 0024: Rename SaaSDevBox to VibeDevBox, keeping earlier installations working

Date: 2026-12-10. Status: **implemented; tested on the host with stubs (`test/host_test.sh`, `test/generator_test.rb`) and in the box image (see Verification).** Requested by the maintainer. Earlier decision records keep the old name: they describe what was decided then.

## Context

The project started as a box and generator for SaaS projects (Rails API, Flutter client). Since then most of it is not SaaS-specific: `init` for any Git repository ([0019](0019-init-existing-projects.md)), the agent loop ([0011](0011-agent-environment.md), [0020](0020-loop-questions.md)), research mode and the knowledge library ([0023](0023-research-mode.md)), the constitution and skill routing. The maintainer renamed it to **VibeDevBox**, infrastructure for agent-assisted software engineering, with SaaS projects as one use of it.

The name is not only text. Inspected on 2026-12-10, it is also in state that outlives the code:

| Where | What depends on it |
| --- | --- |
| Host: `~/.config/saasdevbox/` | settings and `extra.Containerfile` |
| Host: `~/.local/share/saasdevbox/home` | the box's `$HOME`: tool caches, Doom, and the state below |
| Host: container and images `saasdevbox`, `saasdevbox-base`, `saasdevbox:previous` | the box itself; the image label `saasdevbox.source` |
| Box home: `~/.saasdevbox/` | **database data directories and sockets**, agent logins (`login/`), ai-memory data (`memory/`), loop clones and run logs, the Wine prefix |
| ai-memory: workspace `saasdevbox` | every page the loop's agents stored |
| Generated projects | `api/config/database.yml` and `script/dev` name `~/.saasdevbox`; `script/dev`, `script/e2e` and their docs call `saasdevbox-db` |
| `init` repositories | `.saasdevbox.yml`, read by the loop; the `<!-- saasdevbox:begin` marker in `AGENTS.md` |
| Arch package | `saasdevbox-git`, `/usr/bin/saasdevbox-host` |
| GitHub | the repository `KitsuneSemCalda/saasdevbox` |

A rename that moved or ignored any of these would lose databases, logins or accumulated memory, or break projects that already exist.

## Choice

Everything new uses VibeDevBox names: commands (`vibedevbox`, `vibedevbox-host`, `vibedevbox-db`, ...), files, `VIBEDEVBOX_*` variables, `.vibedevbox.yml`, the `vibedevbox:begin` marker, the image label `vibedevbox.source`, the package `vibedevbox-git`, Fish files and functions. What an earlier installation already holds is **used where it is and never moved**:

- **Host.** If `~/.config/vibedevbox` does not exist and `~/.config/saasdevbox` does, it is the settings directory. If either the old settings directory or `~/.local/share/saasdevbox/home` exists and the new home does not, the defaults become the old ones: box `saasdevbox`, home `~/.local/share/saasdevbox/home`. Settings in the file still win. `doctor` reports this as `warn legacy`. `update` then rebuilds the old box from the new files, on its own home. Pure filesystem checks, so they are tested with stubs.
- **Box state.** `VIBEDEVBOX_STATE` names the state directory: `~/.vibedevbox`, or `~/.saasdevbox` in a home that has only that. `/etc/profile.d/vibedevbox.sh` and the Fish configuration set it, always from the shell's own `HOME` (Distrobox forwards the host's environment, and an inherited value would point at another home's databases; the pilot's shell test found the first version, which kept an inherited value); `vibedevbox-db`, `vibedevbox-loop` and `vibedevbox-wine` apply the same rule themselves, so a non-login command gets the same directory. Projects generated from now on read the variable (`database.yml`, `script/dev`) and default to `~/.vibedevbox`.
- **Older projects.** Their files name `~/.saasdevbox`, which stays in use in a home that has it. In the loop's check jail, which has a throwaway home, the API check links `~/.saasdevbox` to `~/.vibedevbox` first. The image keeps every old command name (`saasdevbox`, `saasdevbox-db`, ...) as a link to `box/legacy/saasdevbox`, which runs the new command with the same arguments and says the name changed, on stderr. `box/saasdevbox-host` does the same on the host, so links to it keep working; the package installs it as `/usr/bin/saasdevbox-host`.
- **`.saasdevbox.yml`.** The loop reads it when there is no `.vibedevbox.yml`, and says so. `vibedevbox init` classifies such a repository as one to update and proposes the rename ([0025](0025-one-init-command.md)). Both names are protected from agents.
- **ai-memory.** The workspace keeps the name `saasdevbox` (`MEMORY_WORKSPACE` in the loop). It is an internal key; renaming it would hide every stored page.
- **Old variables.** `SAASDEVBOX_PROJECTS` and `SAASDEVBOX_EMULATOR_GPU`, the two documented for users, are still read after the new names. The others were test hooks and are renamed only.
- **Package.** `vibedevbox-git` declares `provides`, `conflicts` and `replaces` for `saasdevbox-git`, so pacman swaps them.
- **Remote.** Initially the GitHub repository kept its old name. On 2026-12-10, with the maintainer's authorization, it was renamed to `KitsuneSemCalda/vibedevbox`; clone commands and the package URL now use the new address.

While renaming, the package was found to lack `box/doom/`, which the Containerfile copies since [0022](0022-terminal-emacs.md); a packaged `setup` would fail there. It now ships `box/doom/` and `box/legacy/`.

### Moving an installation to the new names (optional, by hand)

Nothing requires it. With the box stopped:

```bash
mv ~/.config/saasdevbox ~/.config/vibedevbox                      # if it exists
mv ~/.local/share/saasdevbox ~/.local/share/vibedevbox
vibedevbox-host update      # now creates the box "vibedevbox" on the moved home
podman rm saasdevbox; podman rmi localhost/saasdevbox:latest localhost/saasdevbox-base:latest localhost/saasdevbox:previous
```

Keep `~/.saasdevbox` inside the box home as it is: projects generated before the rename name it, and it stays in use while `~/.vibedevbox` does not exist. Moving it too means stopping the database servers first and editing `database.yml` and `script/dev` in each older project to read `VIBEDEVBOX_STATE`.

## Alternatives

- **Text-only rename.** Rejected: the first `update` would create a new, empty box home and a new box. Databases, logins and memory would still be on disk but unreachable from the tools, and older projects would call `saasdevbox-db`, which would no longer exist.
- **Migrate automatically** (move directories, rename the container, rewrite projects). Rejected: the maintainer forbade changing installations without explicit authorization, and moving database directories under running servers can corrupt them. A command to do it can be added if many installations need it.
- **Keep `~/.saasdevbox` as the state directory for everyone.** Simplest, but new projects would carry the old name forever. The fallback costs one rule in three tools and two shell profiles.
- **Symlink `~/.vibedevbox` to `~/.saasdevbox` on login.** Rejected: it changes the installation without asking. The link in the check jail is different: that home is thrown away after the run.

## Verification

- `test/host_test.sh`: a legacy home with old settings (`database=mysql`) makes `new` enter box `saasdevbox` with the old database setting; `update` builds `localhost/saasdevbox-base` with the old home in the manifest; `doctor` reports the legacy installation; nothing under the legacy settings or home changes; once the new directories exist, the new names are used; `box/saasdevbox-host` runs the new script and prints the notice.
- In the box image: see the evidence linked from [0025](0025-one-init-command.md) for the commands run and their results.

## Revisit

Remove the old command names, the `.saasdevbox.yml` fallback and the old variable names in a release after most known installations have updated, announced in its notes. Revisit `MEMORY_WORKSPACE` only together with a migration of ai-memory data.
