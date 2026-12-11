#!/usr/bin/env bash
# `vibedevbox loop` on the web client of a really generated project: the real
# web/tool/checks (Go, golangci-lint and Tailwind from mise, headless Chromium,
# govulncheck) run in the checks' jail; the agent is a mock. Slow: it generates
# a whole project first. Needs network. Runs in the box image, privileged like
# the box (ai-jail cannot start in an unprivileged container):
#
#   podman run --rm --privileged --security-opt label=disable --security-opt unmask=all \
#     --userns=keep-id -e HOME=/tmp/home -v "$PWD:/src:ro" vibedevbox bash -lc /src/test/loop_web_test.sh
set -uo pipefail
src=$(cd "$(dirname "$0")/.." && pwd)
loop=$src/box/bin/vibedevbox-loop
export HOME=${HOME:-/tmp/home}
work=$HOME/web-loop
rm -rf "$work"
mkdir -p "$work/bin" "$work/tools/claude"
failures=0
ok() { echo "ok   $1"; }
no() { echo "FAIL $1"; failures=$((failures + 1)); }

# The pinned ai-jail and ai-memory, as the installer has them; everything else
# from the real mise.
real=$(command -v mise)
{ echo '#!/bin/sh'
  for name in ai-jail ai-memory; do
    spec=$(grep -o "github:akitaonrails/$name@[0-9.]*" "$src/box/bin/vibedevbox-agents-setup")
    mise install -q "$spec" || { echo "could not get the pinned $name" >&2; exit 2; }
    echo "[ \"\$1 \$2\" = \"which $name\" ] && { echo \"$(mise where "$spec")/$name\"; exit 0; }"
  done
} >"$work/bin/mise"
cat >>"$work/bin/mise" <<EOF
[ "\$1 \$2" = "which claude" ] && { echo "$work/tools/claude/claude"; exit 0; }
exec "$real" "\$@"
EOF
# The mock agent: "none" changes nothing; "misformat" breaks gofumpt's format.
cat >"$work/tools/claude/claude" <<'EOF'
#!/bin/bash
[ "${1:-}" = --version ] && { echo "2.1.332 (Claude Code)"; exit 0; }
[ "${1:-}" = mcp ] && exit 0
for arg in "$@"; do case $arg in *misformat*) printf '\nfunc  misformatted( ) {}\n' >>server.go ;; esac; done
echo '{"type":"result","structured_output":{"status":"completed","summary":"mock completed","questions":[]}}'
EOF
chmod +x "$work/bin/mise" "$work/tools/claude/claude"

state=$HOME/.vibedevbox
mkdir -p "$state/login/claude"
echo '{"claudeAiOauth":{"token":"box"}}' >"$state/login/claude/.credentials.json"

echo "--- generating a project with --web (slow)"
vibedevbox init "$work/shop" --database postgresql --web --no-input >"$work/init.log" 2>&1 ||
  { tail -30 "$work/init.log"; echo "generation failed" >&2; exit 2; }
git -C "$work/shop" config user.name Tester
git -C "$work/shop" config user.email tester@example.invalid
git -C "$work/shop" add -A
git -C "$work/shop" commit -qm initial
vibedevbox-db stop postgresql >/dev/null 2>&1 || true

run() { # expected exit, label, objective
  (cd "$work/shop/web" && PATH=$work/bin:$PATH timeout 1800 "$loop" --agent claude --auth box --fresh \
    --max-iterations 2 "$3") >"$work/out" 2>&1
  local got=$?
  if [ "$got" = "$1" ]; then ok "$2"; else no "$2 (exit $got, wanted $1)"; tail -40 "$work/out" | sed 's/^/     /'; fi
}
run 0 "the real web checks pass in the jail" none
grep -q 'All web checks passed.' "$(sed -n 's/^Log: *//p' "$work/out")" && ok "every web check ran" || no "every web check ran"
run 6 "a misformatted change fails the checks and is not committed" misformat
clone=$(sed -n 's/^Clone: \(.*\) (branch.*/\1/p' "$work/out")
[ "$(git -C "$clone" log --oneline | wc -l)" = 1 ] && ok "nothing was committed" || no "nothing was committed"
grep -q 'golangci-lint fmt\|gofumpt\|misformatted' "$(sed -n 's/^Log: *//p' "$work/out")" && ok "the format check named it" ||
  no "the format check named it"

vibedevbox-db start postgresql >/dev/null 2>&1 || true
for db in development test; do vibedevbox-db drop postgresql "shop_$db" >/dev/null 2>&1 || true; done
echo
[ $failures = 0 ] || { echo "$failures check(s) failed"; exit 1; }
echo "All web loop checks passed."
