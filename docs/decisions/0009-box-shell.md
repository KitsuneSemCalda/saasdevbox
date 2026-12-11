# 0009: Fish as the box's interactive shell

Date: 2026-12-08. Requested by the maintainer, with the tool list, the prompt layout and the abbreviations.

## Context

The box opened the host's shell with no tooling. The request: Fish inside the box only, a prompt with project information, abbreviations, and Bash kept for scripts and CI.

## Choice

- All tools come from the box's dated Arch snapshot; no installer scripts and no plugin manager.
- Defaults are system-wide (`/etc/fish/conf.d`, `/etc/saasdevbox/starship.toml`, `/etc/tmux.conf`), so files in the box home override them and an `update` refreshes them.
- The box user's shell is Fish, set with `--env SHELL=fish` in the Distrobox manifest, so plain `distrobox enter` opens it too. Alternative: only `saasdevbox-host enter` starts Fish (the first version); replaced on 2026-12-08 at the maintainer's request.
- Fish does not read `/etc/profile.d`, so `saasdevbox.fish` repeats `profile.sh` for login shells and takes `PATH` from a login Bash. `test/shell_test.sh` compares the two.
- The prompt is Starship with a small Bash helper (`saasdevbox-prompt`). Alternative: a hand-written `fish_prompt`, which would reimplement Git status.
- mise is activated in interactive Fish (maintainer request, 2026-12-08; the first version only installed it). Tools it installs come before the box's pinned Ruby and Flutter. Its trust prompt is kept.
- `delta` is installed but is not `git`'s pager (maintainer request, 2026-12-08).
- tmux gets its own `TMUX_TMPDIR`, because the box shares `/tmp` with the host.

## Consequences

- The image grows by about 0.36 GB (9.26 to 9.62 GB as listed by Podman), much of it mise (166 MB).
- An existing box gets Fish only after `saasdevbox-host update`.
- `SHELL` is Fish inside the box: a tool that runs Bash syntax through `$SHELL` would fail there.

## Revisit

If the box should manage toolchains with mise, if `SHELL` being Fish breaks a tool, or if the prompt is slow on large repositories (it was not measured).
