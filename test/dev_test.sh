#!/usr/bin/env bash
# Tests the database lifecycle of generator/templates/root/script/dev with stub
# tools: two instances in both exit orders, a server that was already running, and
# a failed start. Builds and runs nothing real.
# With DEV_REAL=1 (in the box image) the database helper and the server are real, for
# DEV_ENGINE=postgresql (default) or mysql; only the API, the app and curl are stubs.
set -u
repo=$(cd "$(dirname "$0")/.." && pwd)
template=$repo/generator/templates/root/script/dev
engine=${DEV_ENGINE:-postgresql}
tmp=$(mktemp -d); trap 'kill $(jobs -p) 2>/dev/null; [ -z "${DEV_REAL:-}" ] || HOME=$tmp/home "$repo/box/bin/saasdevbox-db" stop "$engine" >/dev/null 2>&1; rm -rf "$tmp"' EXIT
bin=$tmp/bin home=$tmp/home project=$tmp/project db=$tmp/db
mkdir -p "$bin" "$home" "$project/script" "$project/api/bin" "$project/app" "$db"
sed "s/__DATABASE__/$engine/g" "$template" >"$project/script/dev"; chmod +x "$project/script/dev"
fail=0

# A server is a directory: `start` reports who created it, as the real helper does.
if [ -n "${DEV_REAL:-}" ]; then
  # The real helper, with its servers under the test's own HOME. It logs its calls
  # and can be told to fail its start, like the stub below.
  cat >"$bin/saasdevbox-db" <<STUB
#!/bin/bash
echo "\$*" >>"\$DB/calls"
[ "\$1" != start ] || [ -z "\${START_FAILS:-}" ] || exit 1
exec "$repo/box/bin/saasdevbox-db" "\$@"
STUB
else
cat >"$bin/saasdevbox-db" <<'STUB'
#!/bin/bash
echo "$*" >>"$DB/calls"
case $1 in
  start) [ -z "${START_FAILS:-}" ] || exit 1
         if mkdir "$DB/server" 2>/dev/null; then echo "$RANDOM:$RANDOM" >"$DB/server/id"; echo "postgresql started"; else echo "postgresql is already running"; fi ;;
  stop) rm -rf "$DB/server"; echo "postgresql is stopped" ;;
  instance) cat "$DB/server/id" 2>/dev/null || exit 3 ;;
  status) [ -d "$DB/server" ] ;;
esac
STUB
fi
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
for tool in bash env sleep seq mkdir rmdir rm cat dirname flock grep head cp sed awk; do ln -sf "$(command -v "$tool")" "$bin/$tool"; done
path=$bin
[ -z "${DEV_REAL:-}" ] || path=$bin:/usr/bin:/usr/local/bin # the stubs stay first

dev() { # PORT: starts an instance in the background and waits until its app runs
  (cd "$project" && DB=$db HOME=$home PATH=$path API_PORT=$1 START_FAILS=${START_FAILS:-} script/dev >"$tmp/dev.$1.log" 2>&1) &
  pids[$1]=$!
  for _ in $(seq 100); do [ -e "$db/app.$1" ] && return; sleep 0.1; done
  echo "instance $1 did not start"; cat "$tmp/dev.$1.log"
}
release() { : >"$db/release.$1"; wait "${pids[$1]}"; }
expect() { # description, command...
  local desc=$1; shift
  if "$@"; then echo "ok   $desc"; else echo "FAIL $desc"; fail=1; fi
}
helper() { HOME=$home PATH=$path "$repo/box/bin/saasdevbox-db" "$@"; }
if [ -n "${DEV_REAL:-}" ]; then
  running() { helper status "$engine" >/dev/null 2>&1; }
  already_running() { helper start "$engine" >/dev/null; }
  shut_down() { helper stop "$engine" >/dev/null 2>&1 || true; }
else
  running() { [ -d "$db/server" ]; }
  already_running() { mkdir "$db/server" && echo "$RANDOM:$RANDOM" >"$db/server/id"; }
  shut_down() { :; }
fi
stopped() { ! running; }
reset() { shut_down; rm -rf "$db"/* "$home"/.saasdevbox; : >"$db/calls"; }
declare -A pids

reset; dev 4001; dev 4002
expect "two instances share one server" running
release 4001
expect "the starter leaving first keeps the server for the other" running
release 4002
expect "the last one out stops a server script/dev started" stopped

reset; dev 4001; dev 4002
release 4002
expect "a later instance leaving first keeps the server" running
release 4001
expect "the starter leaving last stops it" stopped

# Ctrl+C signals the whole process group of a terminal. The server the first
# script/dev started must not be in it, or the second one loses its database.
reset; set -m; dev 4001; set +m; dev 4002
kill -INT -- "-${pids[4001]}"; wait "${pids[4001]}" 2>/dev/null; sleep 2
expect "Ctrl+C in the starter keeps the server for the other" running
release 4002
expect "... and the last one out stops it" stopped

reset; already_running; dev 4001; dev 4002; release 4001; release 4002
expect "a server that was already running stays running" running

reset; dev 4001; release 4001; dev 4001; release 4001
expect "a second run after a full stop works and stops again" stopped

# A killed script/dev leaves its marker. It names the server that run started: if
# someone else has started another one since, that one is theirs and stays.
reset; dev 4001; cp "$home/.saasdevbox/dev-$engine.owner" "$tmp/stale"; release 4001
already_running; cp "$tmp/stale" "$home/.saasdevbox/dev-$engine.owner"; dev 4001; release 4001
expect "a marker of an earlier server does not stop a later one" running
expect "... and is removed" test ! -e "$home/.saasdevbox/dev-$engine.owner"

# Its own process group, so that everything it started can be killed at once. The
# database server is not in it: the real one is a daemon of its own session.
reset; set -m; dev 4001; set +m
kill -9 -- "-${pids[4001]}"; wait "${pids[4001]}" 2>/dev/null; rm -f "$db"/up.4001 "$db"/app.4001
dev 4002; release 4002
expect "after a killed run, the server it started is still stopped by the last one out" stopped

reset; already_running; dev 4001; : >"$home/.saasdevbox/dev-$engine.owner"; release 4001
expect "an empty marker, from an older script/dev, stops nothing" running

reset; START_FAILS=1 dev 4003 2>/dev/null; wait "${pids[4003]}" 2>/dev/null
expect "a failed start leaves no marker" test ! -e "$home/.saasdevbox/dev-$engine.owner"
expect "a failed start stops nothing" bash -c "! grep -q '^stop' '$db/calls'"

[ "$fail" = 0 ] && echo "all dev tests passed"
exit "$fail"
