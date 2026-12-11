# 0027: The host's Git, SSH, netrc and GitHub CLI logins in the box, read-only; gh and gh-cleaner

Date: 2026-12-10. Status: **implemented; tested with stubs on the host and in the box image (see Verification).** Requested by the maintainer: Git through `.gitconfig`, `.netrc` and `.ssh` in read-only mode, the GitHub CLI, and the maintainer's [gh-cleaner](https://github.com/KitsuneSemCalda/gh-cleaner).

## Context

The box has a home of its own (`~/.local/share/vibedevbox/home`), so the tools in it do not see the host's `~/.gitconfig`, `~/.config/git/`, `~/.netrc`, `~/.ssh/` or `~/.config/gh/`. Inspected on 2026-12-10: the image had no SSH client and no `gh`, so Git over SSH did not work in the box at all, and commits there had no identity unless one was set again in the box home.

Two facts limit what "read-only" can mean:

- **Distrobox mounts the host's home read-write at its own path** (`$DISTROBOX_HOST_HOME`), because projects live there. A process in the box can always reach the host's files through that path; only the copies in the box home can be read-only.
- **Agents run in the box.** If the loop's agents could read these files, an agent could push, or delete repositories through `gh` or gh-cleaner, with the maintainer's own credentials.

## Choice

**Mounts.** When it creates or recreates the box (`setup`, `update`), `vibedevbox-host` adds a Distrobox `volume` with `:ro` for each of `~/.gitconfig`, `~/.config/git`, `~/.netrc`, `~/.ssh` and `~/.config/gh` that exists on the host, at the same place in the box home. One the box home already has with content of its own is not covered (that would hide it): `setup` says so and mounts the rest. An empty file or directory there, the mount point an earlier box left, is mounted again.

**Git writes.** With the host's settings read-only, `git config --global` (and `gh auth setup-git`, and the box guide's `core.pager delta`) would fail. The box's shells set `GIT_CONFIG_GLOBAL` to `~/.config/vibedevbox/gitconfig`, a file of the box home that includes `~/.config/git/config` and then `~/.gitconfig`: Git reads the host's identity and settings, and `--global` writes go to the box's file, after them. Git ignores an include whose file is missing.

**Tools.** `openssh` and `github-cli` from the image's Archive snapshot. gh-cleaner built in the image from commit `3550730` with `go build -trimpath`, `-mod=readonly` (every module checked against its `go.sum`) and `GOTOOLCHAIN=local`; its module path is not its URL, so `go install URL@version` cannot fetch it. That commit is newer than the only tag, `v0.1.0`, and adds what matters for a tool that deletes repositories: **No** as the default of the second confirmation, and failing early without a `.netrc` entry.

**Agents.** No change: the jail already runs with `--private-home`, `--no-ssh`, `--no-network` and a clean environment. The loop's escape test now also tries the key, `.netrc` and the `gh` login in the box home, the host's key, the SSH agent's socket, and `GH_TOKEN`/`GITHUB_TOKEN`.

### What gh-cleaner is, checked before adopting it

Read on 2026-12-10, commit `3550730`: about 2,800 lines of Go, three direct dependencies (`google/go-github` v62, `jbrukh/bayesian`, `manifoldco/promptui`). It starts no processes; it talks only to the GitHub API through go-github; it reads `~/.netrc` (the GitHub entry on one line) and writes only under `~/.local/share/gh-cleaner/`. Deletion needs two confirmations; `--dry-run` sends no deletion but still records decisions locally. It is the maintainer's own project, marked experimental.

## Alternatives

- **Symbolic links from the box home to `$DISTROBOX_HOST_HOME`.** Nothing to recreate, but the links point at the read-write path: not read-only.
- **Copies made at setup.** Read-only to the host by construction, but a copy of a private key and a token in a second place, and stale after every change on the host.
- **Only the SSH agent's socket, no keys.** Better for keys, if the host runs an agent; it does not cover `.netrc`, `gh` or Git's settings, and the request named `.ssh`. Left open (below).
- **`gh` from its release tarball with a checksum,** like Go. The Archive snapshot already pins every package in the image; one more pinned download adds a version to move by hand.
- **gh-cleaner at `v0.1.0`.** Older than the safety changes above.

## Limits

- A mounted **single file** (`.netrc`, `.gitconfig`) follows the file the host had when the box was created: an editor that replaces the file (write a new one and rename it) leaves the box with the old content until `vibedevbox-host update`. Directories (`.ssh`, `.config/git`, `.config/gh`) follow every change.
- SSH cannot add a new host to the read-only `known_hosts`: it warns and connects after the prompt, every time. Accept new hosts on the host.
- `gh auth login` and `gh auth refresh` in the box fail: log in on the host. A token kept in the host's keyring instead of `hosts.yml` is not seen; `GH_TOKEN` is then the way.
- Anything you run yourself in the box, an agent outside the loop included, can use these logins, as it could on the host.
- A host home whose path has spaces was not tried.

## Verification

See the [evidence](../evidence/2026-12-10-vibedevbox-init.md#host-logins-gh-and-gh-cleaner).

## Revisit

If the maintainer prefers forwarding the SSH agent to mounting `~/.ssh`; if gh-cleaner tags a release with these changes (pin the tag); when moving the Archive snapshot (check `github-cli`).
