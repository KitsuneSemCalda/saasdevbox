#!/usr/bin/env bash
# Tests vibedevbox-ios-setup and `vibedevbox-emulator --ios` with a stub isim;
# downloads nothing. The real simulator is not exercised here.
set -euo pipefail

bin=$(cd "$(dirname "$0")/.." && pwd)/box/bin
tmp=$(mktemp -d)
export HOME=$tmp/home TMPDIR=$tmp DISPLAY= WAYLAND_DISPLAY= VIBEDEVBOX_EMULATOR_TIMEOUT=10
unset ISIM_DATA
mkdir -p "$HOME"
record=$HOME/.local/share/isim/Library/isim/control
trap '[ ! -f "$record" ] || kill "$(head -n 1 "$record")" 2>/dev/null || true; rm -rf "$tmp"' EXIT
fail=0
check() { # description, expected exit, expected output pattern, command...
  local desc=$1 code=$2 pattern=$3 out status=0; shift 3
  out=$("$@" 2>&1 </dev/null) || status=$?
  if [ "$status" = "$code" ] && grep -q -- "$pattern" <<<"$out"; then echo "ok   $desc"
  else echo "FAIL $desc (exit $status)"; echo "$out"; fail=1; fi
}
emu=$bin/vibedevbox-emulator

check "start without isim says how to install it" 1 "vibedevbox-ios-setup" "$emu" start --ios --headless
check "status without isim" 0 "not running" "$emu" status --ios
check "unknown flag" 2 "Usage:" "$emu" start --ios --nope
check "--headless only goes with start" 2 "Usage:" "$emu" stop --ios --headless

echo "not isim" >"$tmp/bad.tar.gz"
check "a download with another checksum is refused" 1 "does not match the pinned checksum" env VIBEDEVBOX_ISIM_URL="file://$tmp/bad.tar.gz" "$bin/vibedevbox-ios-setup"
check "and nothing is left behind" 0 "^$" ls -A "$HOME/.local/lib/vibedevbox"

# A stub isim: `boot` becomes a process named isim-runtime, like the real one.
stub=$HOME/.local/lib/vibedevbox/isim/bin
mkdir -p "$stub"
cp "$(command -v sleep)" "$stub/isim-runtime"
cat >"$stub/isim" <<'STUB'
#!/usr/bin/env bash
data=$HOME/.local/share/isim/Library/isim
case $1 in
  boot) echo "boot $*" >"$HOME/boot-args"
    [ -z "${STUB_CRASH:-}" ] || { echo "stub crash"; exit 1; }
    mkdir -p "$data"; printf '%s\n%s\n' "$$" pipe >"$data/control"
    exec "$(dirname "$0")/isim-runtime" 60 ;;
  send) [ -n "${STUB_BLANK:-}" ] || echo png >"${2#shot }" ;;
esac
STUB
chmod +x "$stub/isim"

check "a window needs a display" 1 "needs a display" "$emu" start --ios
check "a crash on boot is reported" 1 "stub crash" env STUB_CRASH=1 "$emu" start --ios --headless
check "a device that never draws is not ready" 1 "did not draw" env STUB_BLANK=1 VIBEDEVBOX_EMULATOR_TIMEOUT=2 "$emu" start --ios --headless
check "stop the one left running" 0 "Stopped" "$emu" stop --ios
check "headless start waits for the screen" 0 "Ready" "$emu" start --ios --headless
check "headless is passed to isim" 0 "boot boot --headless" cat "$HOME/boot-args"
check "a second start does nothing" 0 "already running" "$emu" start --ios --headless
check "status sees it" 0 "is running" "$emu" status --ios
check "stop" 0 "Stopped" "$emu" stop --ios
check "stopped" 0 "not running" "$emu" status --ios
# A record left by a dead device, with the pid now used by something else.
printf '%s\n%s\n' $$ pipe >"$record"
check "a reused pid is not the simulator" 0 "not running" "$emu" stop --ios
rm "$record"
exit $fail
