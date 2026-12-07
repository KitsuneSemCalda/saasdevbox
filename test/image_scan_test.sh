#!/usr/bin/env bash
# Tests the policy of test/image_scan_check.rb on small Grype reports. A scanner
# that did not read the distribution, or a report that cannot be read, must fail.
set -u
check=$(cd "$(dirname "$0")" && pwd)/image_scan_check.rb
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
fail=0
expect() { local name=$1; shift; if "$@" >/dev/null 2>&1; then echo "ok   $name"; else echo "FAIL $name"; fail=1; fi; }
run() { ruby "$check" "$@" >"$tmp/out" 2>&1; echo $? >"$tmp/status"; }
status() { cat "$tmp/status"; }

report() { # distro, then "type:id:state" matches
  local distro=$1; shift
  ruby -rjson -e '
    distro, *m = ARGV
    matches = m.map { |x| t, id, st = x.split(":"); { "artifact" => { "type" => t, "name" => "pkg", "version" => "1" },
      "vulnerability" => { "id" => id, "severity" => "High", "fix" => { "state" => st, "versions" => st == "fixed" ? ["2"] : [] } } } }
    puts JSON.generate("matches" => matches, "distro" => distro.empty? ? nil : { "name" => distro })' "$distro" "$@"
}
today=$(date +%F)
past=2020-01-01
future=2099-01-01
: >"$tmp/none"

report archlinux "alpm:AVG-1:not-fixed" "binary:CVE-1:fixed" >"$tmp/a.json"
run "$tmp/a.json" "$tmp/none"
expect "unfixed and non-package findings are reported, not blocking" test "$(status)" = 0
expect "... and counted" grep -q "2 not blocking" "$tmp/out"

report archlinux "alpm:AVG-2:fixed" >"$tmp/b.json"
run "$tmp/b.json" "$tmp/none"
expect "a fixed Arch package blocks" test "$(status)" = 1
expect "... and is named" grep -q "AVG-2" "$tmp/out"

echo "AVG-2 package updated in the next snapshot $future" >"$tmp/ex"
run "$tmp/b.json" "$tmp/ex"
expect "a dated exception lets it through" test "$(status)" = 0
echo "AVG-2 package updated in the next snapshot $past" >"$tmp/ex"
run "$tmp/b.json" "$tmp/ex"
expect "an expired exception blocks again" test "$(status)" = 1
expect "... and says it expired" grep -q "expired" "$tmp/out"
echo "AVG-2 no date" >"$tmp/ex"
run "$tmp/b.json" "$tmp/ex"
expect "an exception without a date is refused" test "$(status)" = 2

report "" "alpm:AVG-1:not-fixed" >"$tmp/c.json"
run "$tmp/c.json" "$tmp/none"
expect "a report without the distribution fails" test "$(status)" = 2
report debian >"$tmp/d.json"
run "$tmp/d.json" "$tmp/none"
expect "another distribution fails" test "$(status)" = 2
echo '{' >"$tmp/e.json"
run "$tmp/e.json" "$tmp/none"
expect "an unreadable report fails" test "$(status)" = 2
run "$tmp/missing.json" "$tmp/none"
expect "a missing report fails" test "$(status)" = 2
report archlinux >"$tmp/f.json"
run "$tmp/f.json" "$tmp/none"
expect "a clean Arch report passes" test "$(status)" = 0

[ "$fail" = 0 ] && echo "all image scan tests passed"
exit $fail
