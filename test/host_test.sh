#!/usr/bin/env bash
# Tests box/saasdevbox-host with stub podman, distrobox and df; builds nothing.
set -euo pipefail

script=$(cd "$(dirname "$0")/.." && pwd)/box/saasdevbox-host
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bin="$tmp/bin"; mkdir "$bin"
log="$tmp/calls"; : >"$log"
fakehome="$tmp/home"; mkdir -p "$fakehome/.config/saasdevbox"
conf="$fakehome/.config/saasdevbox"
fail=0

for tool in bash env tr sort tail seq uname dirname readlink awk cat mktemp rm mkdir id grep head cp sleep find sha256sum cut xargs; do ln -s "$(command -v "$tool")" "$bin/$tool"; done
stub() { printf '#!/bin/bash\n%s\n' "$2" >"$bin/$1"; chmod +x "$bin/$1"; }
stub df 'printf "Filesystem 1K-blocks Used Available Use%% Mounted\nx 1 1 ${FREE_KB:-99999999} 1%% /\n"'
stub podman 'echo "podman $*" >>"$CALLS"
[ "$1 $2" != "container inspect" ] || echo "${BOX_SOURCE:-<no value>}"
[ "$1 $2" != "container exists" ] || [ -n "${BOX_EXISTS:-}" ]'
# Keeps a copy of the manifest, which the script deletes after the call.
# WARM_FAILS=N makes the first N `enter` calls fail, like a first start whose pacman sync times out.
stub distrobox 'echo "distrobox $*" >>"$CALLS"
if [ "$1" = enter ] && [ -n "${WARM_FAILS:-}" ]; then
  n=$(cat "$CALLS.n" 2>/dev/null || echo 0); echo $((n+1)) >"$CALLS.n"; [ "$n" -ge "$WARM_FAILS" ] || exit 1
fi
while [ $# -gt 0 ]; do [ "$1" != --file ] || cp "$2" "$CALLS.manifest"; shift; done'

run() { CALLS=$log PATH=$bin HOME=$fakehome XDG_CONFIG_HOME= "$@" 2>&1; }
check() { # description, expected exit ("*" = any), expected output pattern, command...
  local desc=$1 code=$2 pattern=$3 out status=0; shift 3
  : >"$log"; rm -f "$log.manifest" "$log.n"
  out=$(run "$@") || status=$?
  if { [ "$code" = "*" ] || [ "$status" = "$code" ]; } && grep -q -- "$pattern" <<<"$out$(cat "$log")"; then echo "ok   $desc"
  else echo "FAIL $desc (exit $status)"; echo "$out"; cat "$log"; fail=1; fi
}
called() { grep -q -- "$1" "$log" || { echo "FAIL expected call: $1"; cat "$log"; fail=1; }; }
not_called() { ! grep -q -- "$1" "$log" || { echo "FAIL unexpected call: $1"; fail=1; }; }

check "no command prints usage and exits 2" 2 "Usage:" bash "$script"
check "unknown command exits 2" 2 "Usage:" bash "$script" nope
check "--help exits 0" 0 "doctor" bash "$script" --help

check "setup builds, tags, then assembles" 0 "distrobox assemble create --file" bash "$script" setup
called "podman build -t localhost/saasdevbox-base:latest"
called "podman tag localhost/saasdevbox-base:latest localhost/saasdevbox:latest"
grep -q "^\[saasdevbox\]" "$log.manifest" && grep -q "^image=localhost/saasdevbox:latest" "$log.manifest" || { echo "FAIL manifest"; fail=1; }
check "setup refuses an existing box" 1 "already exists" env BOX_EXISTS=1 bash "$script" setup
check "setup refuses low disk space" 1 "GB free" env FREE_KB=1000 bash "$script" setup
not_called "podman build"

check "enter without a box" 1 "setup' first" bash "$script" enter
check "enter with a box" 0 "distrobox enter saasdevbox" env BOX_EXISTS=1 bash "$script" enter
check "run passes the command through" 0 "distrobox enter saasdevbox -- bash -lc exec \"\$@\" bash ls -la" env BOX_EXISTS=1 bash "$script" run -- ls -la
check "run without a command" 1 "usage:" env BOX_EXISTS=1 bash "$script" run
check "run without a box" 1 "setup' first" bash "$script" run -- ls

check "new adds default dir and database" 0 "bash saasdevbox new shop --dir $fakehome/Projects --database postgresql" env BOX_EXISTS=1 bash "$script" new shop
[ -d "$fakehome/Projects" ] || { echo "FAIL projects dir not created"; fail=1; }
check "new keeps explicit options" 0 "bash saasdevbox new shop --database mysql --dir /x$" env BOX_EXISTS=1 bash "$script" new shop --database mysql --dir /x
not_called "--dir $fakehome/Projects"

check "android installs through the box" 0 "bash saasdevbox-android-setup --emulator" env BOX_EXISTS=1 bash "$script" android
check "android without a box" 1 "setup' first" bash "$script" android
check "emulator defaults to start" 0 "bash saasdevbox-emulator start" env BOX_EXISTS=1 bash "$script" emulator
check "emulator passes arguments" 0 "bash saasdevbox-emulator start --headless" env BOX_EXISTS=1 bash "$script" emulator start --headless
check "emulator without a box" 1 "setup' first" bash "$script" emulator stop
check "up stops when the host check fails" 1 "FAIL  disk" env FREE_KB=1000 bash "$script" up
# Regression: `up` used to open the emulator window, which takes screen and 3 GB of RAM.
check "up installs Android but does not start the emulator" 0 "emulator start (or, inside the box" env BOX_EXISTS=1 bash "$script" up
called "bash saasdevbox-android-setup --emulator"
not_called "saasdevbox-emulator start"
not_called "podman build"
check "update replaces the box" 0 "assemble create --replace --file" env BOX_EXISTS=1 bash "$script" update
called "podman tag localhost/saasdevbox:latest localhost/saasdevbox:previous"
check "update without a box" 1 "setup' first" bash "$script" update
check "remove keeps the home" 0 "DATABASES" env BOX_EXISTS=1 bash "$script" remove
called "podman rmi .*saasdevbox:previous"  # regression: the kept image was left behind, 9 GB
called "assemble rm --file"
not_called "rm-home"

printf '# comment\nname=work\nhome=~/boxhome\nprojects=~/code\ndatabase=mysql\n' >"$conf/config"
check "config renames the box" 0 "distrobox assemble create" bash "$script" setup
called "podman build -t localhost/work-base:latest"
grep -q "^\[work\]" "$log.manifest" && grep -q "^home=$fakehome/boxhome$" "$log.manifest" || { echo "FAIL config manifest"; fail=1; }
check "config sets new defaults" 0 "bash saasdevbox new shop --dir $fakehome/code --database mysql" env BOX_EXISTS=1 bash "$script" new shop
for bad in "colour=red" "database=sqlite" "name=Bad Name" "no equals sign"; do
  echo "$bad" >"$conf/config"
  check "config rejects '$bad'" 1 "config:1:" bash "$script" setup
done
rm "$conf/config"

printf 'ARG BASE\nFROM ${BASE}\n' >"$conf/extra.Containerfile"
check "extra layer builds on the base" 0 "distrobox assemble create" bash "$script" setup
called "podman build -t localhost/saasdevbox:latest --build-arg BASE=localhost/saasdevbox-base:latest -f $conf/extra.Containerfile"
not_called "podman tag"
rm "$conf/extra.Containerfile"

check "doctor reports podman and disk" "*" "ok    podman" bash "$script" doctor
check "doctor fails on low disk" 1 "FAIL  disk" env FREE_KB=1000 bash "$script" doctor
check "doctor warns about a missing box" "*" "warn  box" bash "$script" doctor
check "doctor sees an existing box" "*" "box .*'saasdevbox' was built from other files" env BOX_EXISTS=1 bash "$script" doctor
emu=$(dirname "$script")/bin/saasdevbox-emulator
check "emulator script: no command" 2 "Usage:" bash "$emu"
check "emulator script: bad flag" 2 "Usage:" bash "$emu" start --nope
check "emulator script: SDK missing" 1 "saasdevbox-android-setup --emulator" env ANDROID_HOME="$tmp/none" bash "$emu" start
# Regression: commands ran in a non-login shell, so GEM_HOME and CHROME_EXECUTABLE
# from /etc/profile.d were unset and `new` failed writing to the read-only system gems.
for c in "run -- true" "new shop" "android" "emulator"; do
  check "login shell: $c" 0 "distrobox enter saasdevbox -- bash -lc" env BOX_EXISTS=1 bash "$script" $c
done
check "setup gives the box user fish" 0 "Done" bash "$script" setup
grep -qx 'additional_flags="--env SHELL=/bin/fish"' "$log.manifest" || { echo "FAIL the manifest does not set the box shell"; fail=1; }
grep -qx "init_hooks=\"chsh -s /bin/fish $(id -un)\"" "$log.manifest" || { echo "FAIL the manifest does not make fish the login shell"; fail=1; }
check "xcross is unpacked in the box" 0 "distrobox enter saasdevbox -- bash -lc .* saasdevbox-xcross-setup" env BOX_EXISTS=1 bash "$script" xcross
check "ios installs isim in the box" 0 "distrobox enter saasdevbox -- bash -lc .* saasdevbox-ios-setup" env BOX_EXISTS=1 bash "$script" ios
check "emulator passes --ios on" 0 "saasdevbox-emulator start --ios" env BOX_EXISTS=1 bash "$script" emulator start --ios
# Regression: the first start of a new box failed once on a pacman timeout.
check "setup warms the box up" 0 "distrobox enter saasdevbox -- true" bash "$script" setup
check "warm-up retries a failed first start" 0 "attempt 2 of 3" env WARM_FAILS=2 bash "$script" setup
check "warm-up gives up after three failures" 1 "does not start" env WARM_FAILS=9 bash "$script" setup
called "distrobox assemble create"
not_called "podman rm"
not_called "assemble rm"
check "a failed start names the way to start over" 1 "saasdevbox-host remove.*saasdevbox-host setup" env WARM_FAILS=9 bash "$script" setup
check "the refusal names the recovery and keeps the home" 1 "remove' (it keeps $fakehome/.local/share/saasdevbox" env BOX_EXISTS=1 bash "$script" setup
not_called "assemble rm"
not_called "podman build"
check "update warms the box up" 0 "distrobox enter saasdevbox -- true" env BOX_EXISTS=1 WARM_FAILS=1 bash "$script" update

# An old box: the image records which files it was built from.
check "the build records its sources" 0 "label saasdevbox.source=[0-9a-f]\{16\}" bash "$script" setup
source_id=$(grep -o "saasdevbox.source=[0-9a-f]*" "$log" | head -1 | cut -d= -f2)
quiet() { # description, command... : succeeds without the warning
  local desc=$1 out; shift
  if out=$(CALLS=$log PATH=$bin HOME=$fakehome XDG_CONFIG_HOME= "$@" 2>&1) && ! grep -q "saasdevbox-host update" <<<"$out"; then echo "ok   $desc"
  else echo "FAIL $desc"; echo "$out"; fail=1; fi
}
for command in enter "run -- true" "new shop" android "emulator status"; do
  # shellcheck disable=SC2086
  check "$command warns about a box built from other files" 0 "warning: .*saasdevbox-host update" env BOX_EXISTS=1 BOX_SOURCE=0000000000000000 bash "$script" $command
  # shellcheck disable=SC2086
  quiet "$command is quiet for a current box" env BOX_EXISTS=1 BOX_SOURCE="$source_id" bash "$script" $command
done
check "a box built before this was recorded is warned about" 0 "warning: .*saasdevbox-host update" env BOX_EXISTS=1 bash "$script" enter
check "doctor reports an old box" "*" "warn  box .*saasdevbox-host update" env BOX_EXISTS=1 bash "$script" doctor
check "doctor accepts a current box" "*" "ok    box " env BOX_EXISTS=1 BOX_SOURCE="$source_id" bash "$script" doctor

# A change in anything the image copies changes the id.
copy=$tmp/copy; mkdir -p "$copy"; cp -r "$(dirname "$script")" "$copy/box"; cp -r "$(dirname "$script")/../generator" "$copy/generator"
echo "# changed" >>"$copy/generator/bin/saasdevbox"
check "a changed generator makes the box old" 0 "warning: " env BOX_EXISTS=1 BOX_SOURCE="$source_id" bash "$copy/box/saasdevbox-host" enter

rm "$bin/podman"
check "missing podman" 1 "podman is missing" bash "$script" setup
check "doctor fails without podman" 1 "FAIL  podman" bash "$script" doctor
exit $fail
