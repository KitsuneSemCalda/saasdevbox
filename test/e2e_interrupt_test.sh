#!/usr/bin/env bash
# Runs inside the test image, in a generated project (argument: its directory, and
# the database choice): interrupting script/e2e while its API is up, as Ctrl-C or a
# cancelled job does, must stop the server and drop the database the run created.
set -u -m # -m: each run gets its own process group, with INT not ignored
project=$1 engine=$2
cd "$project" || exit 1
name=$(basename "$project")
tmp=$(mktemp -d)
fail=0
port=${INTERRUPT_PORT:-4017}
mkdir "$tmp/bin"
vibedevbox-db start "$engine" >/dev/null || exit 1

display=110
for signal in INT TERM; do
  suffix=cafe0000${signal,,}
  db=${name}_e2e_$suffix
  printf '#!/bin/bash\necho " %s"\n' "$suffix" >"$tmp/bin/od"; chmod +x "$tmp/bin/od"
  PATH=$tmp/bin:$PATH E2E_PORT=$port xvfb-run -n $((display++)) script/e2e >"$tmp/$signal.log" 2>&1 &
  run=$!
  up=
  for _ in $(seq 600); do
    if curl -sf -o /dev/null "http://127.0.0.1:$port/up" && vibedevbox-db exists "$engine" "$db"; then up=1; break; fi
    kill -0 "$run" 2>/dev/null || break
    sleep 0.2
  done
  if [ -z "$up" ]; then
    echo "FAIL $engine $signal: the run never had its API and database up"; tail -n 20 "$tmp/$signal.log"; fail=1
    kill -KILL -- "-$run" 2>/dev/null; continue
  fi
  kill -"$signal" -- "-$run"
  wait "$run"; status=$?
  for _ in $(seq 150); do vibedevbox-db exists "$engine" "$db" || break; sleep 0.2; done
  [ "$status" != 0 ] && echo "ok   $engine $signal: the interrupted run fails" || { echo "FAIL $engine $signal: exit 0"; fail=1; }
  if vibedevbox-db exists "$engine" "$db"; then
    echo "FAIL $engine $signal: $db was left behind"; tail -n 20 "$tmp/$signal.log"; fail=1
    vibedevbox-db drop "$engine" "$db" >/dev/null 2>&1
  else
    echo "ok   $engine $signal: its database is gone"
  fi
  curl -sf -o /dev/null "http://127.0.0.1:$port/up" && { echo "FAIL $engine $signal: the API still answers"; fail=1; } ||
    echo "ok   $engine $signal: its API is stopped"
done
rm -rf "$tmp"
exit "$fail"
