#!/usr/bin/env bash
# Runs inside the box image: Doom Emacs installed by saasdevbox-emacs-setup, in a
# terminal under tmux. Needs network the first time (Doom's packages). Pass a
# persistent HOME to keep Doom between runs, as the box home does:
#
#   podman run --rm --userns=keep-id -e HOME=/home/box -v "$DIR:/home/box" \
#     -v "$PWD:/src:ro" saasdevbox bash -l /src/test/emacs_test.sh
set -uo pipefail
fail=0
ok() { echo "ok   $1"; }
no() { echo "FAIL $1"; fail=1; }
expect() { local label=$1; shift; if "$@" >/dev/null 2>&1; then ok "$label"; else no "$label"; fi; }
export TERM=xterm-256color
out=$(mktemp -d)
trap 'tmux kill-server 2>/dev/null; rm -rf "$out"' EXIT

echo "--- setup"
saasdevbox-emacs-setup >"$out/setup.log" 2>&1
expect "saasdevbox-emacs-setup succeeds" test $? = 0
expect "Doom is at the pinned commit" test "$(git -C ~/.config/emacs rev-parse HEAD)" = \
  "$(sed -n 's/^DOOM_COMMIT=\([0-9a-f]*\).*/\1/p' "$(command -v saasdevbox-emacs-setup)")"
echo ";; mine" >>~/.config/doom/config.el
saasdevbox-emacs-setup >"$out/setup2.log" 2>&1
expect "a second run keeps your configuration" grep -q ";; mine" ~/.config/doom/config.el
sed -i '/;; mine/d' ~/.config/doom/config.el
expect "EDITOR is Emacs in the terminal" test "$EDITOR $VISUAL" = "emacs -nw emacs -nw"
expect "doom is on PATH" command -v doom
(HOME=$out/other; mkdir -p "$HOME/.config/emacs"; echo '(setq mine t)' >"$HOME/.config/emacs/init.el"
 saasdevbox-emacs-setup >"$out/other.log" 2>&1; echo $? >"$out/other.status")
expect "someone else's ~/.config/emacs is refused" test "$(cat "$out/other.status")" = 1
expect "... and left as it was" test "$(cat "$out/other/.config/emacs/init.el")" = '(setq mine t)'

echo "--- a project in each stack"
proj=$out/proj
mkdir -p "$proj" && cd "$proj"
git init -q && git config user.name Tester && git config user.email tester@example.invalid
printf 'module example.com/proj\n\ngo 1.27\n' >go.mod
go get -tool github.com/a-h/templ/cmd/templ@v0.3.1118 >/dev/null 2>&1 || no "templ tool downloads"
printf 'package main\n\nfunc main() {}\n' >main.go
printf 'package main\n\ntempl Hello() {\n\t<p>hi</p>\n}\n' >view.templ
printf 'class App\nend\n' >app.rb
printf 'name: proj\nenvironment:\n  sdk: ^3.0.0\n' >pubspec.yaml
printf 'void main() {}\n' >main.dart
printf '<p>hi</p>\n' >page.html; printf 'p { color: red; }\n' >style.css; printf 'export const a = 1;\n' >app.js
printf '{"a": 1}\n' >data.json; printf 'a: 1\n' >conf.yml; printf 'a = 1\n' >conf.toml
printf '# Proj\n' >README.md; printf '* Notes\n' >notes.org; printf 'defmodule A do\nend\n' >mix.ex
git add -A && git commit -qm initial

# Opens one file, gives Eglot time, and writes the mode, the server and the errors.
cat >"$out/probe.el" <<'EOF'
;;; probe.el -*- lexical-binding: t; -*-
(defun probe-file () (expand-file-name (getenv "PROBE_FILE")))
(add-hook 'doom-after-init-hook
  (lambda ()
    (run-at-time 1 nil (lambda () (find-file (probe-file)) (run-hooks 'post-command-hook)))
    (run-at-time 2 nil (lambda () (run-hooks 'post-command-hook)))
    (run-at-time (string-to-number (getenv "PROBE_WAIT")) nil
      (lambda ()
        (let ((line (with-current-buffer (get-file-buffer (probe-file))
                      (let ((s (and (fboundp 'eglot-current-server) (eglot-current-server))))
                        (format "%s %s" major-mode
                                (if s (file-name-nondirectory (car (process-command (jsonrpc--process s)))) "none"))))))
          (with-temp-file (concat (getenv "PROBE_OUT") "/" (getenv "PROBE_FILE") ".log")
            (insert (with-current-buffer "*Messages*" (buffer-string))))
          (with-temp-file (concat (getenv "PROBE_OUT") "/" (getenv "PROBE_FILE"))
            (insert line "\n" (with-current-buffer "*Messages*"
                                (mapconcat #'identity (seq-filter (lambda (l) (string-match-p "^Error\\|error:" l))
                                                                  (split-string (buffer-string) "\n")) "\n")))))
        (kill-emacs 0)))))
EOF
files="main.go view.templ app.rb main.dart page.html style.css app.js data.json conf.yml conf.toml README.md notes.org mix.ex"
# Four at a time: thirteen language servers starting together miss the wait.
set -- $files
while [ $# -gt 0 ]; do
  batch=("${@:1:4}"); shift $(( $# < 4 ? $# : 4 ))
  for f in "${batch[@]}"; do
    tmux new-session -d -s "p${f/./_}" -x 160 -y 45 \
      "PROBE_FILE=$f PROBE_WAIT=60 PROBE_OUT=$out emacs -nw -l $out/probe.el"
  done
  for _ in $(seq 1 90); do
    done_all=1; for f in "${batch[@]}"; do [ -f "$out/$f" ] || done_all=0; done
    [ $done_all = 1 ] && break; sleep 1
    # A key now and then, as a person would press: Eglot starts on the next command.
    for f in "${batch[@]}"; do tmux send-keys -t "p${f/./_}" Escape 2>/dev/null; done
  done
done
want() { # file, mode, server: as Eglot names it when it connects, or none
  local mode server
  mode=$(head -1 "$out/$1" 2>/dev/null | cut -d' ' -f1)
  server=$(sed -n "s/.*\[eglot\] Connected! Server ‘\([^’]*\)’.*/\1/p" "$out/$1.log" 2>/dev/null | head -1)
  if [ "$mode ${server:-none}" = "$2 $3" ]; then ok "$1: $2, server $3"; else no "$1: want '$2 $3', got '$mode ${server:-none}'"; fi
  [ -z "$(tail -n +2 "$out/$1" 2>/dev/null)" ] || { no "$1: errors at startup"; tail -n +2 "$out/$1" | sed 's/^/     /'; }
}
want main.go go-mode gopls
want view.templ templ-mode templ-lsp
want app.rb ruby-mode "Ruby LSP"
want main.dart dart-mode "Dart SDK LSP Analysis Server"
want page.html web-mode vscode-html-language-server
want style.css css-mode vscode-css-language-server
want app.js js-mode typescript-language-server
want data.json json-mode vscode-json-language-server
want conf.yml yaml-mode yaml-language-server
want conf.toml conf-toml-mode Taplo
want README.md gfm-mode none
want notes.org org-mode none
want mix.ex elixir-mode none

echo "--- Git opens Emacs for the commit message"
echo change >>README.md && git add README.md
tmux new-session -d -s git -x 160 -y 45 -c "$proj"
tmux set -g remain-on-exit on
tmux send-keys -t git "git commit" Enter
for _ in $(seq 1 60); do tmux capture-pane -p -t git | grep -q COMMIT_EDITMSG && break; sleep 0.5; done
sleep 2
tmux send-keys -t git i; sleep 0.3; tmux send-keys -t git -l "Edit the readme from Emacs"; sleep 0.3
tmux send-keys -t git Escape; sleep 0.5; tmux send-keys -t git ":wq" Enter
for _ in $(seq 1 20); do [ "$(git log -1 --format=%s)" = "Edit the readme from Emacs" ] && break; sleep 0.5; done
expect "the commit has the message typed in Emacs" test "$(git log -1 --format=%s)" = "Edit the readme from Emacs"

echo "--- startup"
tmux new-session -d -s start -x 160 -y 45 "emacs -nw"
for _ in $(seq 1 100); do tmux capture-pane -p -t start | grep -q "Doom loaded" && break; sleep 0.1; done
line=$(tmux capture-pane -p -t start | grep -o "Doom loaded.*")
[ -n "$line" ] && ok "dashboard: $line" || no "the dashboard did not appear"

echo
[ $fail = 0 ] && echo "All Emacs checks passed." || echo "Some Emacs checks failed."
exit $fail
