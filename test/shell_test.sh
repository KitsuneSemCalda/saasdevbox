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
check "interactive start writes no error" "" "$(cat "$work/err")"
check "the box prompt is the default" /etc/saasdevbox/starship.toml "$(interactive 'echo $STARSHIP_CONFIG')"
check "mise is activated" fish "$(interactive 'echo $MISE_SHELL')"
check "the box's Flutter is used while mise has installed nothing" /opt/flutter/bin/flutter "$(interactive 'command -v flutter')"
check "git keeps its own pager" "" "$(git config --system core.pager || true)"
# As after plain `distrobox enter`, where no Bash has run first.
check "a login fish alone finds Java" yes "$(env PATH=/usr/bin:/bin "$(command -v fish)" -lc 'command -q java; and echo yes')"
check "completions: database engines" "mysql postgresql" "$(fish -c 'complete -C "saasdevbox-db start "' | sort | paste -sd' ')"

# The prompt, in a project made of just the files it reads.
project=$work/teamtasks
mkdir -p "$project"/{script,app,api/config,api/tmp/pids,api/app}
touch "$project/script/dev"
printf 'default:\n  adapter: postgresql\n' >"$project/api/config/database.yml"
printf '    rails (8.1.4.1)\n' >"$project/api/Gemfile.lock"
git -C "$project" init -q -b feat/authentication
cd "$project/api/app"
check "header names the project from a subdirectory" "SaaSDevBox · teamtasks" "$(saasdevbox-prompt header)"
flutter=$(sed -n 's/.*"frameworkVersion": *"\([0-9]*\.[0-9]*\).*/\1/p' /opt/flutter/bin/cache/flutter.version.json)
[ -n "$flutter" ] || check "Flutter version is readable" yes no
check "stack versions" "Rails 8.1 · Flutter $flutter" "$(saasdevbox-prompt stack)"
check "nothing running" "PostgreSQL ○ · API ○" "$(saasdevbox-prompt services)"
echo $$ >"$project/api/tmp/pids/dev.pid"
saasdevbox-db start postgresql >/dev/null
check "database and API running" "PostgreSQL ● · API ●" "$(saasdevbox-prompt services)"
saasdevbox-db stop postgresql >/dev/null
echo 999999999 >"$project/api/tmp/pids/dev.pid"
check "a stale pid file is not a running API" "PostgreSQL ○ · API ○" "$(saasdevbox-prompt services)"
prompt=$(STARSHIP_CONFIG=/etc/saasdevbox/starship.toml STARSHIP_SHELL=sh starship prompt 2>"$work/err" | sed 's/\x1b\[[0-9;]*m//g')
for line in "╭─ SaaSDevBox · teamtasks" "│  Rails 8.1" "│  PostgreSQL ○ · API ○" "│  Git: feat/authentication \[ ?" "╰─ ❯"; do
  grep -q "$line" <<<"$prompt" || check "prompt line: $line" "$line" "$prompt"
done
check "starship accepts the config" "" "$(cat "$work/err")"
cd "$work"
check "no stack line outside a project" "" "$(saasdevbox-prompt stack)$(saasdevbox-prompt services)"

# tmux must not use the socket under /tmp, which the host shares.
bash -lc 'tmux new-session -d -s shelltest'
check "tmux socket is in the box home" "$HOME/.saasdevbox/tmux" "$(bash -lc 'tmux display -p "#{socket_path}"' | sed 's|/tmux-[0-9]*/default$||')"
check "tmux panes run fish" /usr/bin/fish "$(bash -lc 'tmux show -gv default-shell')"
bash -lc 'tmux kill-server'
exit $fail
