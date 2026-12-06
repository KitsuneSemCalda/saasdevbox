#!/usr/bin/env bash
# Tests box/saasdevbox-host with stub podman, distrobox and df; builds nothing.
set -euo pipefail

script=$(cd "$(dirname "$0")/.." && pwd)/box/saasdevbox-host
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bin="$tmp/bin"; mkdir "$bin"
log="$tmp/calls"; : >"$log"
fail=0

for tool in bash env uname dirname readlink awk cat; do ln -s "$(command -v "$tool")" "$bin/$tool"; done
stub() { printf '#!/bin/bash\n%s\n' "$2" >"$bin/$1"; chmod +x "$bin/$1"; }
stub df 'printf "Filesystem 1K-blocks Used Available Use%% Mounted\nx 1 1 ${FREE_KB:-99999999} 1%% /\n"'
stub podman 'echo "podman $*" >>"$CALLS"; [ "$1 $2" != "container exists" ] || [ -n "${BOX_EXISTS:-}" ]'
stub distrobox 'echo "distrobox $*" >>"$CALLS"'

run() { CALLS=$log PATH=$bin "$@" 2>&1; }
check() { # description, expected exit, expected output pattern, command...
  local desc=$1 code=$2 pattern=$3 out status=0; shift 3
  : >"$log"
  out=$(run "$@") || status=$?
  if [ "$status" = "$code" ] && grep -q -- "$pattern" <<<"$out$(cat "$log")"; then echo "ok   $desc"
  else echo "FAIL $desc (exit $status)"; echo "$out"; cat "$log"; fail=1; fi
}

check "no command prints usage and exits 2" 2 "Usage:" bash "$script"
check "unknown command exits 2" 2 "Usage:" bash "$script" nope
check "--help exits 0" 0 "setup" bash "$script" --help
check "setup builds, then assembles" 0 "distrobox assemble create --file" bash "$script" setup
grep -q "podman build -t saasdevbox" "$log" || { echo "FAIL setup did not build"; fail=1; }
check "setup refuses an existing box" 1 "already exists" env BOX_EXISTS=1 bash "$script" setup
check "setup refuses low disk space" 1 "GB free" env FREE_KB=1000 bash "$script" setup
if grep -q "podman build" "$log"; then echo "FAIL built despite low disk"; fail=1; fi
check "enter without a box" 1 "setup' first" bash "$script" enter
check "enter with a box" 0 "distrobox enter saasdevbox" env BOX_EXISTS=1 bash "$script" enter
check "update replaces the box" 0 "assemble create --replace" env BOX_EXISTS=1 bash "$script" update
grep -q "podman tag saasdevbox saasdevbox:previous" "$log" || { echo "FAIL update kept no previous image"; fail=1; }
check "update without a box" 1 "setup' first" bash "$script" update
check "remove keeps the home" 0 "DATABASES" env BOX_EXISTS=1 bash "$script" remove
grep -q "assemble rm" "$log" || { echo "FAIL remove did not delete the box"; fail=1; }
if grep -q "rm-home" "$log"; then echo "FAIL remove deleted the home"; fail=1; fi
rm "$bin/podman"
check "missing podman" 1 "podman is missing" bash "$script" setup
exit $fail
