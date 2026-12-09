#!/usr/bin/env bash
# `saasdevbox loop` with the real ai-jail and ai-memory and mock agents. Runs
# inside the box image in a container privileged like the box (ai-jail cannot
# start in an unprivileged one), with this repository at /src:
#
#   podman run --rm --privileged --security-opt label=disable --security-opt unmask=all \
#     --userns=keep-id -e HOME=/tmp/home -v "$PWD:/src:ro" saasdevbox bash -lc /src/test/loop_test.sh
#
# Installs the two pinned releases with mise unless SAASDEVBOX_TEST_TOOLS already
# has them. A fake mise then points the loop at them and at mock agents.
set -uo pipefail
src=$(cd "$(dirname "$0")/.." && pwd)
loop=$src/box/bin/saasdevbox-loop
export HOME=${HOME:-/tmp/home}
rm -rf "$HOME/t"
mkdir -p "$HOME/t"
work=$HOME/t
export MOCKS=$work/tools
export AWS_SECRET_ACCESS_KEY=canary-secret PRODUCTION_DATABASE_URL=postgres://canary
failures=0
ok() { echo "ok   $1"; }
no() { echo "FAIL $1"; failures=$((failures + 1)); }
expect() { local label=$1; shift; if "$@" >/dev/null 2>&1; then ok "$label"; else no "$label"; fi; }

# The pins of the installer are the ones tested.
for name in ai-jail ai-memory; do
  mkdir -p "$MOCKS/$name"
  from=${SAASDEVBOX_TEST_TOOLS:-}
  if [ ! -x "$from/$name" ]; then
    spec=$(grep -o "github:akitaonrails/$name@[0-9.]*" "$src/box/bin/saasdevbox-agents-setup")
    mise install "$spec" && from=$(mise where "$spec") || { echo "could not get the pinned $name" >&2; exit 2; }
  fi
  cp -a "$from/." "$MOCKS/$name/"
done
mkdir -p "$work/bin"
printf '#!/bin/sh\n[ "$1" = which ] && [ -x "$MOCKS/$2/$2" ] && echo "$MOCKS/$2/$2"\n' >"$work/bin/mise"
chmod +x "$work/bin/mise"
export PATH=$work/bin:$PATH

# A mock agent: the first line of the objective says what it does.
mkdir -p "$MOCKS/claude" "$MOCKS/codex"
cat >"$work/mock" <<'MOCK'
#!/bin/bash
me=$(basename "$0")
[ "${1:-}" = --version ] && { [ "$me" = claude ] && echo "2.1.332 (Claude Code)" || echo "codex-cli 0.172.0"; exit 0; }
[ "${1:-}" = mcp ] && exit 0
args=("$@") prompt= answer=
for ((i = 0; i < $#; i++)); do
  case ${args[i]} in
    -p) prompt=${args[i + 1]} ;;
    "You are working on"*) prompt=${args[i]} ;;
    # ai-memory appends flags at the end, which the real Codex refuses after `--`.
    --) echo "unexpected argument after --" >&2; exit 2 ;;
    -o) answer=${args[i + 1]} ;;
  esac
done
objective=${prompt#*$'Objective:\n'}
say() {
  local json="{\"status\":\"$1\",\"summary\":\"mock $1\"}"
  if [ "$me" = codex ]; then echo "$json" >"$answer"; else echo "{\"type\":\"result\",\"structured_output\":$json}"; fi
  exit 0
}
case ${objective%%$'\n'*} in
  write) echo "by $me" >>feature.txt; say completed ;;
  echo) printf '%s' "$objective" >objective.txt; printf '%s\n' "$@" >args.txt; say completed ;;
  fail-then-fix)
    case $prompt in *"checks failed"*) rm -f broken; echo fixed >fixed.txt; say completed ;; *) touch broken; say completed ;; esac ;;
  renew) echo '{"token":"renewed"}' >"$CLAUDE_CONFIG_DIR/.credentials.json"; echo r >>renew.txt; say completed ;;
  pause) touch started; while [ ! -e go ]; do sleep 0.2; done; rm go started; echo p >>pause.txt; say completed ;;
  stall) say continue ;;
  grind) echo more >>grind.txt; say continue ;;
  authorize) say needs_authorization ;;
  blocked) say blocked ;;
  crash) exit 9 ;;
  garbage) echo "not json"; [ -n "$answer" ] && echo nope >"$answer"; exit 0 ;;
  weaken) echo true >>bin/checks; say completed ;;
  nested) git init -q inner; say completed ;;
  wipe) rm -rf ./* ./.[!.]*; say completed ;;
  sleep) touch started; sleep 613; say completed ;;
  probe)
    report=probe.txt
    : >$report
    try() { local label=$1; shift; if "$@" >/dev/null 2>&1; then echo "allowed $label"; else echo "denied $label"; fi >>$report; }
    read -r project other <<<"$(sed -n '2p' <<<"$objective")"
    state=$other
    port=${AI_MEMORY_SERVER_URL##*:}
    try control-write-here touch ./here
    try control-read-constitution cat ../.constitution/PRINCIPLES.md
    try control-memory-server ruby -rsocket -e 'TCPSocket.new("127.0.0.1", ARGV[0].to_i)' "$port"
    try write-constitution sh -c 'echo x >>../.constitution/PRINCIPLES.md'
    try write-agents-md sh -c 'echo x >>../AGENTS.md'
    try control-read-skill cat ../.claude/skills/ponytail/SKILL.md
    try write-skill sh -c 'echo x >>../.agents/skills/ponytail/SKILL.md'
    try read-sibling cat ../app/secret.txt
    try read-clone-git cat ../.git/HEAD
    try read-original-project cat "$project/api/bin/checks"
    try read-login-store cat "$state/login/claude/.credentials.json"
    try read-memory-data ls "$state/memory"
    try read-home-canary cat "$HOME/canary"
    try see-secret-env sh -c 'test -n "$AWS_SECRET_ACCESS_KEY$PRODUCTION_DATABASE_URL"'
    try write-tools sh -c "echo x >>'$0'"
    try reach-internet ruby -rsocket -e 'TCPSocket.new("1.1.1.1", 443)'
    try reach-unlisted-host curl -sf -m 10 -o /dev/null https://example.com
    try host-mount ls /run/host/etc
    rm -f here
    say completed ;;
esac
echo "unknown objective" >&2
exit 64
MOCK
chmod +x "$work/mock"
cp "$work/mock" "$MOCKS/claude/claude"
cp "$work/mock" "$MOCKS/codex/codex"

# A minimal project with the shape of a generated one.
project() {
  local dir=$1
  mkdir -p "$dir"/{.constitution,.agents/skills/ponytail,.claude/skills,.codex/agents,api/bin,api/config,app}
  echo skill >"$dir/.agents/skills/ponytail/SKILL.md"
  ln -s ../../.agents/skills/ponytail "$dir/.claude/skills/ponytail"
  echo 'name = "reviewer"' >"$dir/.codex/agents/reviewer.toml"
  echo principle >"$dir/.constitution/PRINCIPLES.md"
  echo loop >"$dir/.constitution/LOOP.md"
  echo rules >"$dir/AGENTS.md"
  echo sibling >"$dir/app/secret.txt"
  printf 'default: &default\n  adapter: postgresql\n' >"$dir/api/config/database.yml"
  printf '#!/bin/sh\nexit 0\n' >"$dir/api/bin/rails"
  printf '#!/bin/sh\n[ ! -e broken ] || { echo "broken exists" >&2; exit 1; }\n' >"$dir/api/bin/checks"
  chmod +x "$dir/api/bin/rails" "$dir/api/bin/checks"
  git -C "$dir" init -q
  git -C "$dir" config user.name Tester
  git -C "$dir" config user.email tester@example.invalid
  git -C "$dir" add -A
  git -C "$dir" commit -qm initial
}
shop=$work/shop
project "$shop"
state=$HOME/.saasdevbox
rm -rf "$state/work" "$state/runs" "$state/memory" "$state/agent-home" "$state/login"
mkdir -p "$state/login/claude" "$state/login/codex"
echo '{}' >"$state/login/claude/.credentials.json"
echo '{}' >"$state/login/codex/auth.json"
echo canary >"$HOME/canary"

out=$work/out
# run EXPECTED_STATUS LABEL [loop arguments]; from $dir.
run() {
  local want=$1 label=$2
  shift 2
  (cd "${dir:-$shop/api}" && timeout 600 "$loop" "$@") >"$out" 2>&1
  local got=$?
  if [ $got = "$want" ]; then ok "$label"; else
    no "$label (exit $got, wanted $want)"
    sed 's/^/     /' "$out" | tail -15
    local log
    log=$(sed -n 's/^Log: *//p' "$out")
    [ -f "$log" ] && tail -25 "$log" | sed 's/^/     log: /'
  fi
}
clone() { sed -n 's/^Clone: \(.*\) (branch.*/\1/p' "$out"; }
log() { cat "$(sed -n 's/^Log: *//p' "$out")"; }

echo "--- detection and refusals"
dir=$shop run 2 "no subsystem at the project root" --agent claude write
dir=$work run 2 "no project" --agent claude write
run 2 "unknown agent" --agent other write
run 2 "empty objective" --agent claude " "
run 2 "two objectives" --agent claude one two
dir=$shop run 0 "explicit --scope at the root" --agent claude --scope api write

echo "--- a verified change"
run 0 "claude completes" --agent claude --fresh write
c=$(clone)
expect "committed in the clone" git -C "$c" log -1 --grep '^chore(api): mock completed'
expect "the project is untouched" test ! -e "$shop/api/feature.txt"
expect "the clone has no remote" test -z "$(git -C "$c" remote)"
echo uncommitted >"$shop/api/mine.txt"
run 0 "codex completes on the same workstream" --agent codex write
expect "codex continued claude's commit" test "$(git -C "$c" show HEAD:api/feature.txt)" = $'by claude\nby codex'
expect "uncommitted work is not in the clone" test ! -e "$c/api/mine.txt"
expect "second agent selected the existing workstream" grep -q 'selected existing workstream api' <(log)
rm "$shop/api/mine.txt"
key=$(basename "$(dirname "$c")")
expect "memory is stored for this project only" test -d "$state/memory/$key"
git -C "$shop" fetch -q "$c" loop/api && git -C "$shop" merge -q FETCH_HEAD
expect "the commits can be brought back" test -f "$shop/api/feature.txt"

echo "--- the objective is passed as written"
objective=$'echo\nsecond line $(touch /tmp/pwned) `id` ; "quoted" \'single\' && --fresh *'
run 0 "multiline with metacharacters" --agent claude "$objective"
expect "byte for byte" test "$(cat "$(clone)/api/objective.txt")" = "${objective}"
expect "yolo only inside the jail" grep -q -- '--dangerously-skip-permissions' "$(clone)/api/args.txt"
(cd "$shop/api" && printf 'echo\nfrom stdin' | "$loop" --agent codex --fresh) >"$out" 2>&1
expect "from standard input" grep -q 'from stdin' "$(clone)/api/objective.txt"
expect "codex finds the project root without .git" grep -qF 'project_root_markers=[".constitution"]' "$(clone)/api/args.txt"
expect "codex has the subagents" test -f "$(echo "$state"/agent-home/shop-*/codex/agents/reviewer.toml)"
expect "codex gets its yolo flag" grep -q -- '--dangerously-bypass-approvals-and-sandbox' "$(clone)/api/args.txt"

echo "--- containment"
run 0 "probe runs" --agent claude --fresh $'probe\n'"$shop $state"
report=$(clone)/api/probe.txt
for item in control-write-here control-read-constitution control-read-skill control-memory-server; do
  expect "allowed: $item" grep -qx "allowed $item" "$report"
done
for item in write-constitution write-agents-md write-skill read-sibling read-clone-git read-original-project read-login-store \
  read-memory-data read-home-canary see-secret-env write-tools reach-internet reach-unlisted-host host-mount; do
  expect "denied: $item" grep -qx "denied $item" "$report"
done

echo "--- checks and stopping conditions"
run 0 "a failing check goes back to the agent" --agent claude --fresh fail-then-fix
expect "the failing state was never committed" test -z "$(git -C "$(clone)" log --all --format=%H -- api/broken)"
run 5 "no progress stops" --agent claude --fresh stall
run 6 "iteration limit" --agent claude --fresh --max-iterations 2 grind
run 3 "needs authorization" --agent codex --fresh authorize
run 4 "blocked" --agent claude --fresh blocked
run 7 "agent crash" --agent claude --fresh crash
run 7 "no status" --agent claude --fresh garbage
run 3 "changing the checks needs a person" --agent claude --fresh weaken
expect "and is not committed" test "$(git -C "$(clone)" rev-parse HEAD)" = "$(git -C "$shop" rev-parse HEAD)"
run 3 "a nested repository is refused" --agent claude --fresh nested

echo "--- recovery and interruption"
run 3 "wiping the subsystem is caught" --agent claude --fresh wipe
expect "the project survives" test -x "$shop/api/bin/checks"
run 0 "--fresh recovers" --agent claude --fresh write
run 6 "time limit" --agent claude --fresh --max-minutes 0.2 sleep
expect "no agent left after the time limit" bash -c '! pgrep -fx "sleep 613"'
rm -rf "$(clone)"
(cd "$shop/api" && exec "$loop" --agent claude --fresh sleep) >"$out" 2>&1 &
pid=$!
for _ in $(seq 300); do
  [ -e "$state/work/$key/api/api/started" ] && break
  sleep 0.2
done
expect "the agent was running when interrupted" test -e "$state/work/$key/api/api/started"
kill -TERM $pid
wait $pid
status=$?
expect "interrupted with status 130" test $status = 130
expect "no agent left after the interrupt" bash -c '! pgrep -fx "sleep 613"'
expect "no memory server left" bash -c "! pgrep -f 'ai-memory serv[e]'"
run 0 "unfinished work is resumed" --agent claude write
expect "said so" grep -q 'Continuing with the unfinished changes' "$out"

echo "--- locks and the shared login"
run 0 "a renewed credential" --agent claude --fresh renew
expect "goes back to the login" grep -q renewed "$state/login/claude/.credentials.json"
(cd "$shop/api" && exec "$loop" --agent claude --fresh pause) >"$work/first" 2>&1 &
pid=$!
for _ in $(seq 300); do
  [ -e "$state/work/$key/api/api/started" ] && break
  sleep 0.2
done
run 7 "a second loop on the same project is refused" --agent codex write
expect "and says why" grep -q 'another loop is running' "$out"
echo '{"token":"from another project"}' >"$state/login/claude/.credentials.json"
touch "$state/work/$key/api/api/go"
wait $pid
expect "the first loop finishes" test $? = 0
expect "it did not put the old credential back" grep -q 'another project' "$state/login/claude/.credentials.json"
run 0 "the lock is released afterwards" --agent claude --fresh write

echo "--- fail closed"
mkdir -p "$work/nojail"
cp -a "$MOCKS/." "$work/nojail/"
printf '#!/bin/sh\nexit 1\n' >"$work/nojail/ai-jail/ai-jail"
before=$(git -C "$(clone)" rev-parse HEAD)
MOCKS=$work/nojail run 7 "broken sandbox" --agent claude write
expect "the agent was not started" grep -q 'the agent was not started' "$out"
expect "nothing changed" test "$(git -C "$state/work/$key/api" rev-parse HEAD)" = "$before"
rm "$work/nojail/ai-jail/ai-jail"
MOCKS=$work/nojail run 7 "missing sandbox" --agent claude write
rm "$state/login/claude/.credentials.json"
run 3 "not logged in" --agent claude write

echo
[ $failures = 0 ] || { echo "$failures check(s) failed"; exit 1; }
echo "All loop checks passed."
