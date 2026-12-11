# 0022: Doom Emacs in the terminal as the box's editor, Fish as the login shell

Date: 2026-12-10. Status: **implemented; tested in an image built from the box with these changes (`test/emacs_test.sh`, `test/shell_test.sh`, `test/host_test.sh`). Fish as login shell through Distrobox is checked after a real `saasdevbox-host update`. Not yet used by a person day to day.** Requested by the maintainer.

## Context

The maintainer asked for a terminal-first editor in the box: Fish as the login shell (`chsh -s /bin/fish`), Bash kept for scripts and CI, Emacs with Doom Emacs in the terminal as the default editor for Git and other tools, configured for the box's stacks (Ruby and Rails, Elixir and Phoenix, Go and Templ, HTML/CSS/JavaScript, Dart and Flutter, Markdown, YAML, JSON, TOML, Magit, Org, language servers), with the host's shell, editor and files untouched and the supply-chain rules followed.

Checked on 2026-12-10: Arch snapshot 2026/12/04 has `emacs-nox` 31.1; Doom's README supports Emacs 27.1–31.1 and installs with `git clone` and `bin/doom install`. Doom has no releases; its master pins every package to a commit, and its modules are a Git submodule (`doomemacs/modules`) pinned by the core commit.

## Choice

- **Emacs** `emacs-nox` from the snapshot, in the image.
- **Doom** in the box home, by `saasdevbox-emacs-setup`, at a pinned commit (`412f6a9`, master of 2026-12-09). The box home survives `saasdevbox-host update`, so Doom and its packages do too; the setup moves Doom to the pinned commit and runs `doom sync`. It refuses a `~/.config/emacs` that is not a Doom checkout and never replaces `~/.config/doom`; the box's configuration (`box/doom/`, in the image at `/etc/saasdevbox/doom/`) is copied only when there is none. It refuses to run with the host home as `HOME`.
- **Modules**: evil, vertico, corfu, magit, org, Eglot (`(lsp +eglot)`, the client built into Emacs), `:os tty` (clipboard through the terminal), and the languages: Ruby with Rails, Elixir, Go, web, JavaScript, JSON, YAML, Dart with Flutter, Markdown, sh, data. Nothing is reformatted on save.
- **Language servers**: HTML, CSS, JSON, YAML, TypeScript and TOML (taplo) from the snapshot; `gopls` v0.24.0 built with the box's Go (verified by the Go checksum database) and `ruby-lsp` 0.26.11 as a gem for the box's Ruby, because the Arch packages of those two pull in a second Go and a second Ruby; Dart's from Flutter; templ's from the web client's own `go tool templ`. `marksman` (Markdown) is left out: its package needs the .NET runtime. There is no Elixir language server in the box (and no Elixir); Eglot says so when an Elixir file opens.
- **Templ**: a `templ-mode` derived from `web-mode` in the configuration, with templ's server. The `templ-ts-mode` package was tried and dropped: it calls `go-ts-mode` and `js-ts-mode` internals that Emacs 31 no longer has.
- **Editor**: `EDITOR` and `VISUAL` are `emacs -nw` in Bash login shells (`profile.sh`) and Fish; Git uses them. `doom` is on `PATH`.
- **Clipboard**: `xclip` and `wl-clipboard` from the snapshot, which Doom uses on the shared display.
- **Fish as login shell**: Distrobox runs `chsh -s /bin/fish USER` inside the box when it creates it (an init hook in the manifest), so the box's `/etc/passwd` says Fish; `SHELL=/bin/fish` is still passed for `distrobox enter`. The host's `/etc/passwd` is not touched; Bash stays for every script.

## Alternatives

- **Doom in the image.** Rejected: `doom sync` writes into Doom's directory, which then has to be in the home; a copy in the image would go stale against the home's configuration.
- **`emacsclient` with a daemon as `EDITOR`.** Faster for each commit, but a background process per box; Doom starts in under a second here, so plain `emacs -nw`, as asked.
- **lsp-mode.** More packages; Eglot is part of Emacs.

## Consequences

- The image grows by about 640 MB (Emacs, Node.js for the snapshot's language servers, gopls, ruby-lsp). Doom in the home takes about 360 MB.
- Doom's packages come from their Git hosts at the commits Doom pins; they are not in the image and are not checked beyond Git's own hashes. `saasdevbox-emacs-setup` needs network the first time.
- Doom master moves fast; changing `DOOM_COMMIT` needs a new run of `test/emacs_test.sh`.

## Verification

2026-12-10, in an image built from the box with these changes, with a persistent home as the box has:

- `saasdevbox-emacs-setup` installed Doom in 466 s; a second run kept the configuration; a non-Doom `~/.config/emacs` was refused and left as it was.
- `test/emacs_test.sh` passed twice in a row. Opening a file of each kind in `emacs -nw` under tmux, with Eglot connected to: gopls (Go), templ-lsp (`.templ`), Ruby LSP, the Dart analysis server, the HTML, CSS, JSON, TypeScript and YAML servers, and Taplo (TOML); Markdown, Org and Elixir open in their modes without a server, and no errors were logged at startup. `git commit` opened Emacs, the message typed there (evil insert, `:wq`) became the commit's. The dashboard reported Doom loaded (180 packages, 44 modules) in 0.6–0.7 s.
- The same home was used across several rebuilt images (as after `saasdevbox-host update`): Doom started each time without reinstalling.
- `test/shell_test.sh` and `test/host_test.sh` pass (the manifest sets the init hook).

Not tested: Rails-specific commands of Doom's Rails support, Flutter's hot reload from Emacs, a Phoenix project, the clipboard on a real display, and use by a person.

## Revisit

When Doom tags releases, when `templ-ts-mode` supports Emacs 31, or if the image size matters more than the language servers.
