#!/usr/bin/env bash
# Tests saasdevbox-xcross-setup with local archives; downloads nothing and runs no
# real xcross.
set -euo pipefail

bin=$(cd "$(dirname "$0")/.." && pwd)/box/bin
tmp=$(mktemp -d)
export HOME=$tmp/home
mkdir -p "$HOME"
trap 'rm -rf "$tmp"' EXIT
fail=0
check() { # description, expected exit, expected output pattern, command...
  local desc=$1 code=$2 pattern=$3 out status=0; shift 3
  out=$("$@" 2>&1 </dev/null) || status=$?
  if [ "$status" = "$code" ] && grep -q -- "$pattern" <<<"$out"; then echo "ok   $desc"
  else echo "FAIL $desc (exit $status)"; echo "$out"; fail=1; fi
}
setup=$bin/saasdevbox-xcross-setup

check "an argument is refused" 2 "usage:" "$setup" --now
check "a failed download installs nothing" 37 "Could not open" env SAASDEVBOX_XCROSS_URL="file://$tmp/none.tar.gz" "$setup"
echo "not xcross" >"$tmp/bad.tar.gz"
check "a download with another checksum is refused" 1 "does not match the pinned checksum" env SAASDEVBOX_XCROSS_URL="file://$tmp/bad.tar.gz" "$setup"
check "and nothing is left behind" 0 "^$" ls -A "$HOME/.local/lib/saasdevbox"

# The pinned checksum is of the real archive, so a stub is accepted only when the
# checksum check is told to expect it: swap the pin in a copy of the script.
mkdir -p "$tmp/stub/bin"
printf '#!/bin/sh\necho stub xcross\n' >"$tmp/stub/bin/xcross"
chmod +x "$tmp/stub/bin/xcross"
tar -czf "$tmp/ok.tar.gz" -C "$tmp/stub" bin
sed "s/^sha256=.*/sha256=$(sha256sum "$tmp/ok.tar.gz" | cut -d' ' -f1)/" "$setup" >"$tmp/setup-copy"
chmod +x "$tmp/setup-copy"
check "a matching archive is unpacked" 0 "xcross 2.2.2 is unpacked" env SAASDEVBOX_XCROSS_URL="file://$tmp/ok.tar.gz" "$tmp/setup-copy"
check "the link points to the release" 0 "stub xcross" "$HOME/.local/lib/saasdevbox/xcross/bin/xcross"
check "a second run downloads nothing" 0 "xcross 2.2.2 is unpacked" env SAASDEVBOX_XCROSS_URL="file://$tmp/missing.tar.gz" "$tmp/setup-copy"

printf 'x' >"$tmp/empty-file"
tar -czf "$tmp/nobin.tar.gz" -C "$tmp" empty-file
rm -rf "$HOME/.local/lib/saasdevbox"
sed "s/^sha256=.*/sha256=$(sha256sum "$tmp/nobin.tar.gz" | cut -d' ' -f1)/" "$setup" >"$tmp/setup-copy"
check "an archive without bin/xcross is refused" 1 "no bin/xcross" env SAASDEVBOX_XCROSS_URL="file://$tmp/nobin.tar.gz" "$tmp/setup-copy"
check "and nothing is left behind again" 0 "^$" ls -A "$HOME/.local/lib/saasdevbox"
exit $fail
