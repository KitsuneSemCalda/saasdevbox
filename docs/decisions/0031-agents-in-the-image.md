# 0031: The agents, their sandbox and their memory are in the image; Doom is installed by `setup`

Date: 2026-12-11. Requested by the maintainer after a box with a new, empty home needed several manual setup steps and a second login.

## Context

[0011](0011-agent-environment.md) installed Claude Code, Codex, ai-jail and ai-memory with `vibedevbox-agents-setup`, one `mise use -g` into the box home, and kept them out of the image. Doom Emacs ([0022](0022-terminal-emacs.md)) is installed into the home by `vibedevbox-emacs-setup`. A box created with a new home (a second box, a clean start, a new machine) therefore had no agents and no editor setup until the developer ran two more commands, and had to know to. The reasons for keeping the agents out of the image are not recorded in 0011 beyond "only when you ask".

## Choice

- The image build runs `vibedevbox-agents-setup --system`. The four tools, at the versions pinned in that script, are installed with mise into `/usr/local/share/mise`, listed in `/etc/mise/config.toml`, and linked into `/usr/local/bin`. `mise which claude` from any home finds them, which is how the loop locates its tools, and a project's `mise.toml` still does not choose the binary. The script stays the one place that pins the versions: the tests read the specs from it.
- `vibedevbox-agents-setup` without an argument still installs the same versions in the home. That is how a developer moves to other versions; a home install comes first on `PATH`.
- `vibedevbox-host setup` installs Doom Emacs in the home after creating the box, unless the home already has `~/.config/emacs`. A failure only warns, because the box works without it. `setup --no-emacs` and `emacs=false` in the settings skip it. `update` does not run it: the home survives `update`.
- Logins are unchanged ([0017](0017-host-login-reuse.md)): they stay in the home, never in the image. The loop uses the host's login; an interactive `claude` or `codex` in a box asks for its own login once per home.

## Consequences

- A box with a new home works for the loop, research and interactive agents with no extra command, apart from the interactive login.
- The image is larger by the four tools, and moving the pinned versions needs an image rebuild (`vibedevbox-host update`) or a home install.
- Doom's packages still come from their Git hosts at setup time, so `setup` needs the network for that step, and a new home spends a few minutes on it.

## Alternatives

- Keep the agents out of the image and have `setup` run `vibedevbox-agents-setup` in the home. Rejected: it repeats the download for every home and keeps the loop's tools in a directory the user can change.
- Put Doom in the image. Rejected: Doom's configuration and packages are the user's and change over time; they belong to the home.
- Share the host's agent logins with the box. Not decided here; 0017 rejected it for refresh-token and MCP-token reasons.

## When to revisit

If the image size becomes a problem, or the pinned versions need to change faster than image rebuilds.
