# 0009: Fish as the box's interactive shell

Date: 2026-12-08. Requested by the maintainer, with the tool list, the prompt layout and the abbreviations.

## Context

The box opened the host's shell with no tooling. The request: Fish inside the box only, a prompt with project information, abbreviations, and Bash kept for scripts and CI.

## Choice

- All tools come from the box's dated Arch snapshot; no installer scripts and no plugin manager.
- Defaults are system-wide (`/etc/fish/conf.d`, `/etc/saasdevbox/starship.toml`, `/etc/tmux.conf`), so files in the box home override them and an `update` refreshes them.
- `saasdevbox-host enter` starts a login Bash that `exec`s Fish. Alternative: change the box user's login shell in an init hook, which would also change plain `distrobox enter`; not done, because Distrobox sets that user from the host's `SHELL`.
- Fish does not read `/etc/profile.d`, so `saasdevbox.fish` repeats `profile.sh` for login shells (this also covers a host whose shell is Fish). `test/shell_test.sh` compares the two.
- The prompt is Starship with a small Bash helper (`saasdevbox-prompt`). Alternative: a hand-written `fish_prompt`, which would reimplement Git status.
- mise is installed and not activated: activation puts mise's tools in front of the box's pinned Ruby and Flutter, and a generated project's `mise.toml` is meant for CI.
- tmux gets its own `TMUX_TMPDIR`, because the box shares `/tmp` with the host.

## Consequences

- The image grows by about 0.36 GB (9.26 to 9.62 GB as listed by Podman), much of it mise (166 MB).
- An existing box gets Fish only after `saasdevbox-host update`; until then `enter` opens Bash.
- `git` in the box pages through `delta`.

## Revisit

If the box should manage toolchains with mise, if people want plain `distrobox enter` to open Fish too, or if the prompt is slow on large repositories (it was not measured).
