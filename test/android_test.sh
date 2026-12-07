#!/usr/bin/env bash
# Runs saasdevbox-android-setup in a pseudo-terminal with a stub sdkmanager and
# flutter, so the accept path and the package IDs are exercised.
#
# With LIVE=1 inside the box it also checks every ID against the real
# `sdkmanager --list`, which is the check that would have caught the
# `system-images;android-35;...` ID that sdkmanager 24 no longer knows.
set -u
script=$(cd "$(dirname "$0")/.." && pwd)/box/bin/saasdevbox-android-setup
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
bin=$tmp/bin; mkdir -p "$bin"
log=$tmp/calls
fail=0

cat >"$bin/sdkmanager" <<'STUB'
#!/bin/bash
echo "sdkmanager $*" >>"$CALLS"
# Behave like the real one: create the directories Flutter looks for.
for a in "$@"; do
  case $a in --sdk_root=*) root=${a#--sdk_root=} ;; esac
done
for a in "$@"; do
  case $a in
    platforms/*|build-tools/*|system-images/*|emulator|platform-tools) mkdir -p "$root/$a" ;;
    *";"*) echo "unknown package $a" >&2; exit 1 ;;   # sdkmanager 24 rejects the old ';' IDs
  esac
done
STUB
cat >"$bin/flutter" <<'STUB'
#!/bin/bash
echo "flutter $*" >>"$CALLS"
if [ "$1" = doctor ]; then
  # Mirrors the real check: no platform or build-tools directory, no SDK.
  [ -n "$(ls "$ANDROID_HOME/platforms" 2>/dev/null)" ] && [ -n "$(ls "$ANDROID_HOME/build-tools" 2>/dev/null)" ] ||
    { echo "[!] Android toolchain: Unable to locate Android SDK"; exit 1; }
  echo "[✓] Android toolchain"
fi
STUB
chmod +x "$bin/sdkmanager" "$bin/flutter"

# Runs the script in a pty, typing $1 at the prompt. Output is in $tmp/out.
tty_run() { # answer, args...
  local answer=$1; shift
  : >"$log"; rm -rf "$tmp/sdk"
  CALLS=$log ANDROID_HOME=$tmp/sdk SAASDEVBOX_SDKMANAGER=$bin/sdkmanager PATH=$bin:$PATH \
    script -qec "bash '$script' $*" /dev/null <<<"$answer" >"$tmp/out" 2>&1
  echo $? >"$tmp/status"
}
status() { cat "$tmp/status"; }
expect() { # description, condition command...
  local d=$1; shift
  if "$@"; then echo "ok   $d"; else echo "FAIL $d"; sed 's/^/     /' "$tmp/out" "$log"; fail=1; fi
}
calls() { grep -q -- "$1" "$log"; }
no_calls() { ! grep -q -- "$1" "$log"; }

tty_run accept
expect "accept installs and exits 0" test "$(status)" = 0
expect "installs the platform Flutter asks for" calls "platforms/android-36"
expect "installs the build tools Flutter asks for" calls "build-tools/28.0.3"
expect "points Flutter at the SDK" calls "flutter config --android-sdk $tmp/sdk"
expect "flutter doctor finds the SDK" grep -q "✓" "$tmp/out"
expect "no emulator without the flag" no_calls "emulator"

tty_run accept --emulator
expect "--emulator exits 0" test "$(status)" = 0
expect "--emulator installs the emulator" calls "sdkmanager .* emulator "
expect "default image uses the listed '/' form" calls "system-images/android-35/google_apis/x86_64"

: >"$log"; rm -rf "$tmp/sdk"
CALLS=$log ANDROID_HOME=$tmp/sdk SAASDEVBOX_SDKMANAGER=$bin/sdkmanager PATH=$bin:$PATH ANDROID_SYSTEM_IMAGE='system-images;android-34;google_apis;x86_64' \
  script -qec "bash '$script' --emulator" /dev/null <<<accept >"$tmp/out" 2>&1; echo $? >"$tmp/status"
expect "old ';' image override is converted" calls "system-images/android-34/google_apis/x86_64"

tty_run no
expect "anything but accept exits 1" test "$(status)" = 1
expect "refusal installs nothing" no_calls "sdkmanager"

tty_run accept --nope
expect "bad argument exits 2" test "$(status)" = 2

# Non-interactive: no pty, so nothing may be installed.
: >"$log"
CALLS=$log ANDROID_HOME=$tmp/sdk SAASDEVBOX_SDKMANAGER=$bin/sdkmanager PATH=$bin:$PATH bash "$script" </dev/null >"$tmp/out" 2>&1; echo $? >"$tmp/status"
expect "non-interactive exits 1" test "$(status)" = 1
expect "non-interactive installs nothing" no_calls "sdkmanager"

# Emulator preflight. The emulator bundles most of its libraries and its launcher
# adds them to the library path; checking without that path reported 22 false
# "missing libraries" and blocked every start. The stub ldd behaves the same way.
emu=$(dirname "$script")/saasdevbox-emulator
sdk=$tmp/esdk
mkdir -p "$sdk/emulator/qemu/linux-x86_64" "$sdk/emulator/lib64" "$sdk/platform-tools" \
  "$sdk/system-images/android-35/google_apis/x86_64"
printf '#!/bin/sh\n' >"$sdk/emulator/emulator"; chmod +x "$sdk/emulator/emulator"
: >"$sdk/emulator/qemu/linux-x86_64/qemu-system-x86_64"
: >"$tmp/kvm"
# A stub adb with one device on the serial. ADB_AVD names it; "none" means no device.
cat >"$sdk/platform-tools/adb" <<'STUB'
#!/bin/bash
echo "$*" >>"$tmp_adb"
[ "$1" = -s ] && { serial=$2; shift 2; }
case $1 in
  get-state) [ "${ADB_AVD:-saasdevbox}" != none ] && [ "${serial:-}" = emulator-${ADB_PORT:-5554} ] || exit 1 ;;
  shell) echo 1 ;;
  emu) [ "$2" = avd ] && printf '%s\nOK\n' "${ADB_AVD:-saasdevbox}" ;;
esac
exit 0
STUB
chmod +x "$sdk/platform-tools/adb"
cat >"$bin/ldd" <<'STUB'
#!/bin/bash
case ":${LD_LIBRARY_PATH:-}:" in
  *"/emulator/lib64:"*) ;;                     # bundled libraries resolve
  *) echo "	libbundled.so => not found" ;;
esac
[ -z "${REALLY_MISSING:-}" ] || echo "	$REALLY_MISSING => not found"
STUB
chmod +x "$bin/ldd"
tmp_adb=$tmp/adbcalls; export tmp_adb
emu_run() { env ANDROID_HOME="$sdk" SAASDEVBOX_KVM="$tmp/kvm" PATH=$bin:$PATH "$@" bash "$emu" start >"$tmp/out" 2>&1; echo $? >"$tmp/status"; }
emu_run
expect "emulator: bundled libraries are not reported missing" test "$(status)" = 0
emu_run REALLY_MISSING=libbsd.so.0
expect "emulator: a really missing library is reported" grep -q "missing libraries in the box: libbsd.so.0" "$tmp/out"
expect "emulator: ... and blocks the start" test "$(status)" = 1
emu_run SAASDEVBOX_KVM="$tmp/nokvm"
expect "emulator: no KVM is reported" grep -q "/dev/kvm is not accessible" "$tmp/out"

# Which device is ours: every adb call names the serial, and a device that is not
# the saasdevbox AVD is never reported as ours nor stopped.
emu_cmd() { env ANDROID_HOME="$sdk" SAASDEVBOX_KVM="$tmp/kvm" PATH=$bin:$PATH "$@" >"$tmp/out" 2>&1; echo $? >"$tmp/status"; }
: >"$tmp_adb"; emu_cmd bash "$emu" start
expect "emulator: our running device is recognized" grep -q "already running as emulator-5554" "$tmp/out"
expect "emulator: adb calls name the serial" bash -c "! grep -Ev '^(-s emulator-5554 |start-server)' '$tmp_adb'"
: >"$tmp_adb"; emu_cmd ADB_AVD=Pixel_Phone bash "$emu" start
expect "emulator: another device on the serial blocks the start" test "$(status)" = 1
expect "emulator: ... and is named" grep -q "in use by another device (Pixel_Phone)" "$tmp/out"
: >"$tmp_adb"; emu_cmd ADB_AVD=Pixel_Phone bash "$emu" stop
expect "emulator: stop refuses another device" test "$(status)" = 1
expect "emulator: ... without killing it" bash -c "! grep -q 'emu kill' '$tmp_adb'"
: >"$tmp_adb"; emu_cmd ADB_AVD=none bash "$emu" stop
expect "emulator: stop with no device says so" grep -q "No emulator is running on emulator-5554" "$tmp/out"
: >"$tmp_adb"; emu_cmd bash "$emu" stop
expect "emulator: stop kills only our serial" grep -qx -e "-s emulator-5554 emu kill" "$tmp_adb"
: >"$tmp_adb"; emu_cmd SAASDEVBOX_EMULATOR_PORT=5556 ADB_PORT=5556 bash "$emu" start
expect "emulator: the port is configurable" grep -q "already running as emulator-5556" "$tmp/out"

# Desktop mode is the default: a window needs a display, and without one the start
# says so and offers --headless. Headless needs none and passes -no-window.
# The pause stands for a slow runner: the script may report before the stub has written.
printf '#!/bin/sh\nsleep 0.5\necho "$*" >"$EMU_ARGS"\nsleep 1\n' >"$sdk/emulator/emulator"
mkdir -p "$sdk/cmdline-tools/latest/bin"
printf '#!/bin/sh\necho saasdevbox\n' >"$sdk/cmdline-tools/latest/bin/avdmanager"
chmod +x "$sdk/cmdline-tools/latest/bin/avdmanager"
export EMU_ARGS=$tmp/emuargs
launch() { # [env...] -- args
  : >"$EMU_ARGS"
  env -u DISPLAY -u WAYLAND_DISPLAY ANDROID_HOME="$sdk" SAASDEVBOX_KVM="$tmp/kvm" ADB_AVD=none \
    SAASDEVBOX_EMULATOR_TIMEOUT=3 PATH=$bin:$PATH "$@" >"$tmp/out" 2>&1; echo $? >"$tmp/status"
  # The emulator is started in the background: wait for it to record its arguments.
  if grep -q "^Starting the emulator" "$tmp/out"; then
    for _ in $(seq 50); do [ -s "$EMU_ARGS" ] && break; sleep 0.1; done
  fi
}
launch bash "$emu" start
expect "emulator: a window without a display is refused" grep -q "needs a display" "$tmp/out"
expect "emulator: ... pointing at --headless" grep -q -- "--headless" "$tmp/out"
expect "emulator: ... without starting it" test ! -s "$EMU_ARGS"
launch DISPLAY=:0 bash "$emu" start
expect "emulator: with X11 it starts with a window" bash -c "[ -s '$EMU_ARGS' ] && ! grep -q -- -no-window '$EMU_ARGS'"
launch WAYLAND_DISPLAY=wayland-1 bash "$emu" start
expect "emulator: with Wayland it starts with a window" bash -c "[ -s '$EMU_ARGS' ] && ! grep -q -- -no-window '$EMU_ARGS'"
launch bash "$emu" start --headless
expect "emulator: headless needs no display" grep -q -- "-no-window" "$EMU_ARGS"
expect "emulator: the GPU is software by default" grep -q -- "-gpu swiftshader_indirect" "$EMU_ARGS"
launch SAASDEVBOX_EMULATOR_GPU=auto bash "$emu" start --headless
expect "emulator: the GPU can be chosen" grep -q -- "-gpu auto" "$EMU_ARGS"

# The two libraries QEMU needs and does not bundle must stay in the image.
containerfile=$(dirname "$script")/../Containerfile
expect "Containerfile installs libxkbfile and libbsd for the emulator" \
  grep -Eq "pacman -S .*libxkbfile" "$containerfile"
expect "Containerfile installs libbsd for the emulator" grep -Eq "pacman -S .*libbsd" "$containerfile"
expect "Containerfile installs a browser for Flutter web" grep -Eq "pacman -S .*chromium" "$containerfile"
expect "profile.sh points Flutter at it" grep -q "CHROME_EXECUTABLE=/usr/bin/chromium" "$(dirname "$script")/../profile.sh"

# Live check against the real sdkmanager, inside the box only.
if [ "${LIVE:-}" = 1 ]; then
  real=${SAASDEVBOX_SDKMANAGER:-/opt/android-cmdline-tools/bin/sdkmanager}
  listed=$("$real" --sdk_root="$tmp/live" --list 2>/dev/null | awk '{print $1}')
  : >"$log"; tty_run accept --emulator
  ids=$(grep '^sdkmanager' "$log" | tr ' ' '\n' | grep -E '^[a-z-]+(/|$)' | grep -v '^sdkmanager$')
  for id in $ids; do
    expect "live: sdkmanager lists $id" grep -qx -- "$id" <<<"$listed"
  done
  # The package set is tied to what Flutter asks for (platform 36, build tools
  # 28.0.3 for Flutter 3.50); this fails when a newer Flutter wants others.
  if command -v flutter >/dev/null && [ -d "${ANDROID_HOME:-$HOME/Android/Sdk}/platforms" ]; then
    expect "live: flutter doctor accepts the Android toolchain" \
      bash -c 'flutter doctor 2>&1 | grep -q "^\[✓\] Android toolchain"'
  fi
fi

[ "$fail" = 0 ] && echo "all android tests passed"
exit "$fail"
