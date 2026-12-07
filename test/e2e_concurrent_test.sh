#!/usr/bin/env bash
# Runs inside the test image, in a generated project (argument: its directory, and
# the database choice): two copies of the project run script/e2e at the same time
# against the same real server, as two checkouts would. Both must pass, and neither
# may leave a database behind. (One copy cannot run two at once: they would share
# app/build and the API's pid file, which has nothing to do with the databases.)
set -u
project=$1 engine=$2
name=$(basename "$project")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail=0
cp -a "$project" "$tmp/copy"
# What Flutter generated for the original points back into it (absolute symlinks in
# the ephemeral directory); regenerating it in the copy would break the original.
rm -rf "$tmp/copy/app/build" "$tmp/copy/app/.dart_tool" "$tmp/copy/app/linux/flutter/ephemeral" "$tmp/copy/api/tmp"

e2e_databases() {
  case $engine in
    postgresql) psql -h "$HOME/.saasdevbox/run" -d postgres -tAc "select datname from pg_database where datname like '${name}_e2e_%'" ;;
    mysql) mariadb --no-defaults --socket="$HOME/.saasdevbox/run/mysql.sock" -u root -N -e "select schema_name from information_schema.schemata where schema_name like '${name}\\_e2e\\_%'" ;;
  esac
}

saasdevbox-db start "$engine" >/dev/null || exit 1
[ -z "$(e2e_databases)" ] || { echo "FAIL $engine: e2e databases exist before the test"; exit 1; }

run() { # run DIRECTORY PORT LABEL DISPLAY (each its own display: two `xvfb-run -a` race for the same one)
  (cd "$1" && start=$(date +%s.%N) && E2E_PORT=$2 xvfb-run -n $4 script/e2e >"$tmp/$3.log" 2>&1; status=$?
   echo "$status $start $(date +%s.%N)" >"$tmp/$3.result")
}
run "$project" 3991 a 101 & first=$!
run "$tmp/copy" 3992 b 102 & second=$!
wait "$first" "$second"

read -r status_a start_a end_a <"$tmp/a.result"
read -r status_b start_b end_b <"$tmp/b.result"
[ "$status_a" = 0 ] && [ "$status_b" = 0 ] && echo "ok   $engine: both concurrent runs passed" || { echo "FAIL $engine: statuses $status_a and $status_b"; for log in a b; do echo "--- $log"; grep -m1 -B2 -A12 -iE "error|exception|fail" "$tmp/$log.log" || tail -20 "$tmp/$log.log"; done; fail=1; }
awk -v a="$start_a" -v b="$end_a" -v c="$start_b" -v d="$end_b" 'BEGIN { exit !(a < d && c < b) }' \
  && echo "ok   $engine: the runs overlapped in time" || { echo "FAIL $engine: the runs did not overlap, so nothing was shown"; fail=1; }
left=$(e2e_databases)
[ -z "$left" ] && echo "ok   $engine: no e2e database was left behind" || { echo "FAIL $engine: left behind: $left"; fail=1; }
exit "$fail"
