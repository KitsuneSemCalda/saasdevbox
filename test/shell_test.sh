#!/usr/bin/env bash
# Runs inside the box image: the interactive shell and its prompt.
set -euo pipefail

work=$(mktemp -d); trap 'tmux kill-server 2>/dev/null || true; rm -rf "$work"' EXIT
export HOME=$work/home XDG_CONFIG_HOME= TERM=xterm-256color
unset STARSHIP_CONFIG TMUX TMUX_PANE
mkdir -p "$HOME"
fail=0
check() { # description, expected, actual
  if [ "$2" = "$3" ]; then echo "ok   $1"; else printf 'FAIL %s\n  expected: %s\n  actual:   %s\n' "$1" "$2" "$3"; fail=1; fi
}

for tool in fish starship zoxide fzf rg fd bat eza jq yq delta lazygit tmux mise; do
  command -v "$tool" >/dev/null || check "$tool is installed" yes no
done

# A login fish gets the same environment as a login bash, and drops host settings.
vars='printf "%s\n" "$GEM_HOME" "$CHROME_EXECUTABLE" "$TMUX_TMPDIR" "$GOTOOLCHAIN" "${DATABASE_URL-}"'
check "fish and bash login environments match" \
  "$(DATABASE_URL=host bash -lc "$vars")" \
  "$(DATABASE_URL=host fish -lc 'printf "%s\n" "$GEM_HOME" "$CHROME_EXECUTABLE" "$TMUX_TMPDIR" "$GOTOOLCHAIN" "$DATABASE_URL"')"
check "gems come first in fish's PATH" "$HOME/.gems/ruby-4.0/bin" "$(fish -lc 'echo $PATH[1]')"

# fish prints its own terminal queries; keep the last line.
interactive() { fish -ic "$1" </dev/null 2>"$work/err" | tail -n 1; }
check "abbreviations are defined" "5" "$(interactive 'count (abbr --list | string match -r "^(?:api-check|app-check|dev|e2e|db)\$")')"
check "init abbreviations" "vibedevbox init --dry-run" "$(interactive 'abbr --show | string match -r "vi-plan .*" | string replace -r "^.*vi-plan .(.*).\$" "\$1"')"
check "completions: init options" "--as --dry-run" "$(fish -c 'complete -C "vibedevbox init --"' | cut -f1 | grep -E '^--(as|dry-run)$' | sort | paste -sd' ')"
check "the state directory is the new one in a new home" "$HOME/.vibedevbox" "$(VIBEDEVBOX_STATE=/elsewhere bash -lc 'echo $VIBEDEVBOX_STATE')"
check "fish takes it from this home too" "$HOME/.vibedevbox" "$(VIBEDEVBOX_STATE=/elsewhere fish -lc 'echo $VIBEDEVBOX_STATE')"
# The host's Git settings, read-only (chmod here; a :ro mount in the box): read, never written.
mkdir -p "$work/git/.config/git"; printf '[user]\n\tname = Host Person\n' >"$work/git/.config/git/config"
printf '[core]\n\tautocrlf = input\n' >"$work/git/.gitconfig"; chmod a-w "$work/git/.config/git/config" "$work/git/.gitconfig"
# Read as Git does for a commit (every scope, includes followed): `git config --global KEY`
# alone does not follow [include], which is how the host's files are reached.
check "git reads the host's settings" "Host Person input" "$(cd / && HOME=$work/git bash -lc 'echo $(git config user.name) $(git config core.autocrlf)')"
check "git --global writes to the box's own file" "delta" "$(HOME=$work/git bash -lc 'git config --global core.pager delta && git config --global core.pager')"
check "and fish agrees" "Host Person delta" "$(cd / && HOME=$work/git fish -lc 'echo (git config user.name) (git config core.pager)')"
check "the host's files are unchanged" "0" "$(grep -c pager "$work/git/.config/git/config" "$work/git/.gitconfig" | cut -d: -f2 | sort -u)"
check "the box's own settings come after the host's" "box" "$(HOME=$work/git bash -lc 'git config --global user.name box && git config --global user.name')"
mkdir -p "$work/old/.saasdevbox"
check "an old home keeps ~/.saasdevbox" "$work/old/.saasdevbox" "$(HOME=$work/old bash -lc 'echo $VIBEDEVBOX_STATE')"
check "interactive start writes no error" "" "$(cat "$work/err")"
check "the box prompt is the default" /etc/vibedevbox/starship.toml "$(interactive 'echo $STARSHIP_CONFIG')"
check "mise is activated" fish "$(interactive 'echo $MISE_SHELL')"
check "the box's Flutter is used while mise has installed nothing" /opt/flutter/bin/flutter "$(interactive 'command -v flutter')"
check "git keeps its own pager" "" "$(git config --system core.pager || true)"
# As after plain `distrobox enter`, where no Bash has run first.
check "a login fish alone finds Java" yes "$(env PATH=/usr/bin:/bin "$(command -v fish)" -lc 'command -q java; and echo yes')"
check "completions: database engines" "mysql postgresql" "$(fish -c 'complete -C "vibedevbox-db start "' | sort | paste -sd' ')"

# The prompt, in a project made of just the files it reads.
project=$work/teamtasks
mkdir -p "$project"/{script,app,api/config,api/tmp/pids,api/app}
touch "$project/script/dev"
printf 'default:\n  adapter: postgresql\n' >"$project/api/config/database.yml"
printf '    rails (8.1.4.1)\n' >"$project/api/Gemfile.lock"
git -C "$project" init -q -b feat/authentication
cd "$project/api/app"
check "header names the project from a subdirectory" "VibeDevBox · teamtasks" "$(vibedevbox-prompt header)"
flutter=$(sed -n 's/.*"frameworkVersion": *"\([0-9]*\.[0-9]*\).*/\1/p' /opt/flutter/bin/cache/flutter.version.json)
[ -n "$flutter" ] || check "Flutter version is readable" yes no
check "stack versions" "Rails 8.1 · Flutter $flutter" "$(vibedevbox-prompt stack)"
check "nothing running" "PostgreSQL ○ · API ○" "$(vibedevbox-prompt services)"
echo $$ >"$project/api/tmp/pids/dev.pid"
vibedevbox-db start postgresql >/dev/null
check "database and API running" "PostgreSQL ● · API ●" "$(vibedevbox-prompt services)"
vibedevbox-db stop postgresql >/dev/null
echo 999999999 >"$project/api/tmp/pids/dev.pid"
check "a stale pid file is not a running API" "PostgreSQL ○ · API ○" "$(vibedevbox-prompt services)"
prompt=$(STARSHIP_CONFIG=/etc/vibedevbox/starship.toml STARSHIP_SHELL=sh starship prompt 2>"$work/err" | sed 's/\x1b\[[0-9;]*m//g')
for line in "╭─ VibeDevBox · teamtasks" "│  Rails 8.1" "│  PostgreSQL ○ · API ○" "│  Git: feat/authentication \[ ?" "╰─ ❯"; do
  grep -q "$line" <<<"$prompt" || check "prompt line: $line" "$line" "$prompt"
done
check "starship accepts the config" "" "$(cat "$work/err")"
cd "$work"
check "no stack line outside a project" "" "$(vibedevbox-prompt stack)$(vibedevbox-prompt services)"

# tmux must not use the socket under /tmp, which the host shares.
bash -lc 'tmux new-session -d -s shelltest'
check "tmux socket is in the box home" "$HOME/.vibedevbox/tmux" "$(bash -lc 'tmux display -p "#{socket_path}"' | sed 's|/tmux-[0-9]*/default$||')"
check "tmux panes run fish" /usr/bin/fish "$(bash -lc 'tmux show -gv default-shell')"
bash -lc 'tmux kill-server'

# Fish: abbreviations, keys and the user's own files.
check "git and file abbreviations" "git status -sb|eza -l --git --group-directories-first" "$(interactive 'abbr --show | string match -rq "abbr -a -- gs .git status -sb." ; and echo -n "git status -sb|"; abbr --show | string match -rq "abbr -a -- ll .eza -l"; and echo eza -l --git --group-directories-first')"
check "... expands to cd ../../" "cd ../../" "$(interactive 'vibedevbox_dotdot ...')"
check "Ctrl+G picks a project" "bind ctrl-g vibedevbox_project" "$(interactive 'echo (bind ctrl-g)[1]')"
check "Ctrl+F still accepts the suggestion" "bind --preset ctrl-f forward-char" "$(interactive 'bind ctrl-f')"
check "fzf follows the terminal's colors" yes "$(interactive 'string match -q "*prompt:cyan*" -- $FZF_DEFAULT_OPTS; and echo yes')"
check "your FZF_DEFAULT_OPTS wins" "--height=10" "$(FZF_DEFAULT_OPTS=--height=10 fish -ic 'echo $FZF_DEFAULT_OPTS' </dev/null 2>/dev/null | tail -n 1)"
mkdir -p "$HOME/.config/fish/conf.d"
echo 'abbr -a g "echo mine"' >"$HOME/.config/fish/conf.d/vibedevbox-abbr.fish"
check "a file of the same name in your conf.d replaces the box's" "1 echo mine" \
  "$(interactive 'abbr --list | string match -q gs; echo -n $status" "; abbr --show | string match -r "echo mine"')"
rm -r "$HOME/.config/fish"

# Projects and tmux.
mkdir -p "$work/projects/shop/.git" "$work/projects/deep/x/node_modules/y/.git"
git init -q "$work/projects/my.lib"
export VIBEDEVBOX_PROJECTS=$work/projects
check "projects: repositories, not dependencies" "$work/projects/my.lib $work/projects/shop" "$(vibedevbox-projects | paste -sd' ')"
tm() { bash -lc "tmux $*"; }
tm new-session -d -s main -x 120 -y 30
check "tmux loads the box files without errors" "" "$(tm show-messages | grep -i error || true)"
check "windows count from 1" 1 "$(tm display -p -t main "'#{window_index}'")"
check "prefix S opens the session picker" yes "$(tm list-keys -T prefix S | grep -q vibedevbox-session && echo yes)"
check "prefix R reloads" "" "$(tm source-file /etc/tmux.conf 2>&1)"
script -qfc "bash -lc 'tmux attach -t main'" /dev/null >/dev/null 2>&1 &
for _ in 1 2 3 4 5 6 7 8 9 10; do [ "$(tm list-clients | wc -l)" = 1 ] && break; sleep 0.5; done
tm send-keys -t main vibedevbox-session Enter; sleep 2
tm send-keys -t main my.lib; sleep 1; tm send-keys -t main Enter; sleep 2
check "a project becomes a session in its directory" "my_lib $work/projects/my.lib" "$(tm list-sessions -F "'#S #{session_path}'" | grep my_lib)"
check "and the client switches to it" my_lib "$(tm list-clients -F "'#{client_session}'")"
tm kill-server
echo 'set -g status-style bg=red' >"$HOME/.tmux.conf"
tm new-session -d -s mine
check "your ~/.tmux.conf wins" "bg=red" "$(tm show -gv status-style)"
tm kill-server
rm "$HOME/.tmux.conf"
exit $fail
