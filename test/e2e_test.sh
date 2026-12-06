#!/usr/bin/env bash
# Tests which database generator/templates/root/script/e2e creates and drops, with
# stub tools: a name that already exists, concurrent runs, a failed run and an
# interrupted one. It starts no real server, Flutter or database.
set -u
template=$(cd "$(dirname "$0")/.." && pwd)/generator/templates/root/script/e2e
tmp=$(mktemp -d); trap 'kill $(jobs -p) 2>/dev/null; rm -rf "$tmp"' EXIT
bin=$tmp/bin project=$tmp/project db=$tmp/db
mkdir -p "$bin" "$project/script" "$project/api/bin" "$project/api/tmp/pids" "$project/app" "$db"
sed 's/__NAME__/shop/g; s/__DATABASE__/postgresql/g' "$template" >"$project/script/e2e"; chmod +x "$project/script/e2e"
fail=0

# A database is a directory, and creating one fails if it exists, as on a server.
cat >"$project/api/bin/rails" <<'STUB'
#!/bin/bash
echo "$TEST_DATABASE $*" >>"$DB/calls"
case $1 in
  runner) [ -d "$DB/$TEST_DATABASE" ] ;;
  db:create) mkdir "$DB/$TEST_DATABASE" ;;
  db:drop) sleep "${DROP_DELAY:-0}"; rm -rf "$DB/$TEST_DATABASE" ;;
  server) port=$5; : >"$DB/up.$port"; trap 'rm -f "$DB/up.$port"; exit 0' TERM
          while :; do sleep 0.1; done ;;
esac
STUB
cat >"$bin/curl" <<'STUB'
#!/bin/bash
for last; do :; done; port=${last##*:}; port=${port%%/*}
[ -e "$DB/up.$port" ]
STUB
# The app's phases: HANG=<phase> blocks that phase, FAIL=<phase> fails it.
cat >"$bin/flutter" <<'STUB'
#!/bin/bash
phase=; for a; do case $a in --dart-define=E2E_PHASE=*) phase=${a#*=} ; phase=${phase#E2E_PHASE=} ;; esac; done
[ "${FAIL:-}" != "$phase" ] || exit 1
if [ "${HANG:-}" = "$phase" ]; then : >"$DB/hanging.$$"; sleep 20; fi
STUB
cat >"$bin/od" <<'STUB'
#!/bin/bash
[ -z "${FIXED_SUFFIX:-}" ] && exec /usr/bin/od "$@"
echo " $FIXED_SUFFIX"
STUB
chmod +x "$bin"/* "$project/api/bin/rails"
for tool in bash env sleep seq mkdir rm cat dirname tr ls timeout setsid; do [ -e "$bin/$tool" ] || ln -s "$(command -v "$tool")" "$bin/$tool" 2>/dev/null; done

e2e() { # PORT [VAR=value...]: runs script/e2e, output to $tmp/e2e.PORT
  local port=$1; shift
  (cd "$project" && env DB="$db" PATH="$bin" PGHOST=stub E2E_PORT="$port" "$@" script/e2e >"$tmp/e2e.$port" 2>&1)
}
expect() { local desc=$1; shift; if "$@"; then echo "ok   $desc"; else echo "FAIL $desc"; fail=1; fi; }
none_left() { [ -z "$(ls -A "$db" | grep '^shop_e2e_')" ]; }
# Cleanup after a signal finishes a moment after the process is gone, so give it time.
eventually() { local _; for _ in $(seq 100); do "$@" && return 0; sleep 0.1; done; return 1; }
reset() { rm -rf "$db"/*; : >"$db/calls"; }

reset; e2e 4101; status=$?
expect "a clean run passes" test "$status" = 0
expect "... and drops its database" none_left
expect "... whose name is unique per run" grep -Eq '^shop_e2e_[0-9a-f]{12} db:create' "$db/calls"

reset; mkdir "$db/shop_e2e_aabbccddeeff"; echo mine >"$db/shop_e2e_aabbccddeeff/data"
e2e 4101 FIXED_SUFFIX=aabbccddeeff; status=$?
expect "an existing database stops the run" test "$status" = 1
expect "... which says so" grep -q "already exists; not touching it" "$tmp/e2e.4101"
expect "... keeps the other database and its data" test "$(cat "$db/shop_e2e_aabbccddeeff/data")" = mine
expect "... and never creates or drops anything" bash -c "! grep -Eq 'db:(create|drop)' '$db/calls'"

reset
# Hung runs are signalled as a group, as Ctrl-C does, and never outlive the test.
hung() { # PORT PHASE: starts a run whose app phase hangs; sets $pid when it has hung
  (cd "$project" && exec setsid env DB="$db" PATH="$bin" PGHOST=stub E2E_PORT="$1" HANG="$2" DROP_DELAY=1 timeout 30 script/e2e >"$tmp/e2e.$1" 2>&1) &
  pid=$!
}
waiting_for() { for _ in $(seq 100); do [ "$(ls "$db"/hanging.* 2>/dev/null | wc -l)" -ge "$1" ] && return; sleep 0.1; done; }

hung 4101 create; first=$pid; hung 4102 create; second=$pid
waiting_for 2
expect "concurrent runs use different databases" test "$(ls -d "$db"/shop_e2e_* | wc -l)" = 2
kill -TERM -- "-$first" "-$second" 2>/dev/null
# A second signal while the cleanup runs (timeout forwards one, a person presses Ctrl-C twice)
# must not cut the cleanup short.
sleep 0.3; kill -TERM -- "-$first" "-$second" 2>/dev/null
wait "$first" "$second" 2>/dev/null
expect "interrupted runs drop their own databases" eventually none_left
no_api() { [ -z "$(ls "$db"/up.* 2>/dev/null)" ]; }
expect "... and stop their APIs" eventually no_api

reset; e2e 4101 FAIL=read; status=$?
expect "a failed phase fails the run" test "$status" = 1
expect "... and still drops its own database" none_left

reset; mkdir "$db/shop_e2e_000000000000"
e2e 4101 FAIL=read
expect "a failed run leaves other databases alone" test -d "$db/shop_e2e_000000000000"

[ "$fail" = 0 ] && echo "all e2e tests passed"
exit "$fail"
