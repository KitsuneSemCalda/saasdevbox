# 0021: Fish and tmux keys, popups and colors

Date: 2026-12-10. Status: **implemented; tested in the box image (`test/shell_test.sh`), including the session picker driven through an attached tmux client. Not yet used by a person day to day.** Requested by the maintainer, with [craftzdog/dotfiles](https://github.com/craftzdog/dotfiles) (read at `e726259`, 2026-12-10) as inspiration. Extends [0009](0009-box-shell.md).

## Context

The box had Fish with seven project abbreviations and a one-line tmux configuration (Fish as the shell). The maintainer asked for better abbreviations, keys and navigation in Fish, and keys, pane and session management, popups, a theme and a status line in tmux, consistent between the two and modular, without redundant plugins, keeping the box's integrations, Starship and the isolation from the host.

The reference repository has **no license**, so its text is not copied: only ideas are taken. Its tmux setup uses TPM with tmux-pain-control and its own Claude plugin, a `Ctrl+T` prefix, Solarized hex colors and lazygit in a popup; its Fish setup uses Fisher with Tide, z, fzf.fish, bass and an ssh-agent plugin, `eza` aliases and an fzf repository picker on `Ctrl+F`.

## Choice

- **No plugin managers or plugins.** The box already has Starship (prompt), zoxide (z), fzf with its own Fish keys, eza, lazygit and tmux 3.8, which cover what Tide, z, fzf.fish and pain-control add. Plugins would be code fetched at run time, outside the image's pins.
- **Fish**, three files in `/etc/fish/conf.d/` (environment and tools; abbreviations; keys) and two functions in `/usr/share/fish/vendor_functions.d/`. Abbreviations rather than aliases, so the history shows the command run. Ctrl+G picks a repository (`saasdevbox-projects`, which lists Git repositories under the projects directory without descending into dependencies). Fish's own keys are kept: `Ctrl+F` accepts the autosuggestion in Fish, so the reference's binding there is not taken.
- **tmux**, three files in `/etc/saasdevbox/tmux/` (options, bindings, theme) sourced by `/etc/tmux.conf`. The prefix stays Ctrl+B, because Ctrl+T is fzf's file search in Fish. `h j k l` and `H J K L` for panes, as pain-control does, with tmux's `l` (last window) moved to `a`. `g` is left alone: in tmux 3.8 it opens the floating-pane keys, so lazygit is on `G`. `S` is a session picker that also opens a project as a session (`saasdevbox-session`).
- **Colors**: the terminal's palette (ANSI names, not hex), with cyan as the accent, matching the prompt's existing cyan header; fzf and bat get the same through `FZF_DEFAULT_OPTS` and `BAT_THEME=ansi`, only when you have not set them. A light or dark terminal theme carries through.
- Every file can be replaced by the user's own, as before (see `box/README.md`).

## Alternatives

- **Copy the reference files.** Not allowed without a license, and they are personal (macOS paths, ghq, a private Claude plugin).
- **TPM and Fisher.** Rejected: they download code at first start and duplicate tools already in the image.
- **A Ctrl+T or Ctrl+A prefix.** Ctrl+T conflicts with fzf; Ctrl+A with the shell's beginning of line. Ctrl+B is what tmux documents.

## Verification

`test/shell_test.sh` in an image built from the box with these files (2026-12-10): all checks pass, among them the Git and file abbreviations, `...` expanding to `cd ../../`, Ctrl+G bound and Ctrl+F unchanged, fzf colors and a user's `FZF_DEFAULT_OPTS` winning, a same-named file in `~/.config/fish/conf.d/` replacing the box's, repositories listed without those inside `node_modules`, tmux loading without errors, windows counting from 1, reloading, the session picker turning `my.lib` into a session `my_lib` in its directory and switching the attached client to it, and a user's `~/.tmux.conf` winning. Not checked by a test: how the status line looks in a real terminal and in a light theme.

## Revisit

If people rebind the prefix or the pane keys often, or if a plugin offers something the box's tools do not.
