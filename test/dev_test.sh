#!/usr/bin/env bash
# Tests the database lifecycle of generator/templates/root/script/dev with stub
# tools: two instances in both exit orders, a server that was already running, and
# a failed start. Builds and runs nothing real.
set -u
template=$(cd "$(dirname "$0")/.." && pwd)/generator/templates/root/script/dev
tmp=$(mktemp -d); trap 'kill $(jobs -p) 2>/dev/null; rm -rf "$tmp"' EXIT
bin=$tmp/bin home=$tmp/home project=$tmp/project db=$tmp/db
mkdir -p "$bin" "$home" "$project/script" "$project/api/bin" "$project/app" "$db"
sed 's/__DATABASE__/postgresql/g' "$template" >"$project/script/dev"; chmod +x "$project/script/dev"
fail=0

# A server is a directory: `start` reports who created it, as the real helper does.
cat >"$bin/saasdevbox-db" <<'STUB'
#!/bin/bash
echo "$*" >>"$DB/calls"
case $1 in
  start) [ -z "${START_FAILS:-}" ] || exit 1
         if mkdir "$DB/server" 2>/dev/null; then echo "postgresql started"; else echo "postgresql is already running"; fi ;;
  stop) rmdir "$DB/server" 2>/dev/null; echo "postgresql is stopped" ;;
  status) [ -d "$DB/server" ] ;;
esac
STUB
# The API is up while its process lives; the app runs until its release file appears.
cat >"$project/api/bin/rails" <<'STUB'
#!/bin/bash
[ "$1" = server ] || exit 0
port=$5; : >"$DB/up.$port"; trap 'rm -f "$DB/up.$port"; exit 0' TERM
while :; do sleep 0.1; done
STUB
cat >"$bin/curl" <<'STUB'
#!/bin/bash
for last; do :; done; port=${last##*:}; port=${port%%/*}
[ -e "$DB/up.$port" ]
STUB
cat >"$bin/bundle" <<'STUB'
#!/bin/bash
exit 0
STUB
cat >"$bin/flutter" <<'STUB'
#!/bin/bash
: >"$DB/app.$API_PORT"; while [ ! -e "$DB/release.$API_PORT" ]; do sleep 0.1; done
STUB
chmod +x "$bin"/* "$project/api/bin/rails"
for tool in bash env sleep seq mkdir rmdir rm cat dirname flock grep head; do ln -sf "$(command -v "$tool")" "$bin/$tool"; done

dev() { # PORT: starts an instance in the background and waits until its app runs
  (cd "$project" && DB=$db HOME=$home PATH=$bin API_PORT=$1 START_FAILS=${START_FAILS:-} script/dev >"$tmp/dev.$1.log" 2>&1) &
  pids[$1]=$!
  for _ in $(seq 100); do [ -e "$db/app.$1" ] && return; sleep 0.1; done
  echo "instance $1 did not start"; cat "$tmp/dev.$1.log"
}
release() { : >"$db/release.$1"; wait "${pids[$1]}"; }
expect() { # description, command...
  local desc=$1; shift
  if "$@"; then echo "ok   $desc"; else echo "FAIL $desc"; fail=1; fi
}
running() { [ -d "$db/server" ]; }
reset() { rm -rf "$db"/* "$home"/.saasdevbox; : >"$db/calls"; }
declare -A pids

reset; dev 4001; dev 4002
expect "two instances share one server" running
release 4001
expect "the starter leaving first keeps the server for the other" running
release 4002
expect "the last one out stops a server script/dev started" test ! -d "$db/server"

reset; dev 4001; dev 4002
release 4002
expect "a later instance leaving first keeps the server" running
release 4001
expect "the starter leaving last stops it" test ! -d "$db/server"

reset; mkdir "$db/server"; dev 4001; dev 4002; release 4001; release 4002
expect "a server that was already running stays running" running

reset; dev 4001; release 4001; dev 4001; release 4001
expect "a second run after a full stop works and stops again" test ! -d "$db/server"

reset; mkdir "$db/server"; dev 4001; : >"$home/.saasdevbox/dev-postgresql.owner"; release 4001
expect "a marker left by a crashed run makes the next last-out stop the server" test ! -d "$db/server"

reset; START_FAILS=1 dev 4003 2>/dev/null; wait "${pids[4003]}" 2>/dev/null
expect "a failed start leaves no marker" test ! -e "$home/.saasdevbox/dev-postgresql.owner"
expect "a failed start stops nothing" bash -c "! grep -q '^stop' '$db/calls'"

[ "$fail" = 0 ] && echo "all dev tests passed"
exit "$fail"
