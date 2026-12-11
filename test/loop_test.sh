#!/usr/bin/env bash
# `vibedevbox loop` with the real ai-jail and ai-memory and mock agents. Runs
# inside the box image in a container privileged like the box (ai-jail cannot
# start in an unprivileged one), with this repository at /src:
#
#   podman run --rm --privileged --security-opt label=disable --security-opt unmask=all \
#     --userns=keep-id -e HOME=/tmp/home -v "$PWD:/src:ro" vibedevbox bash -lc /src/test/loop_test.sh
#
# Installs the two pinned releases with mise unless VIBEDEVBOX_TEST_TOOLS already
# has them. A fake mise then points the loop at them and at mock agents.
set -uo pipefail
src=$(cd "$(dirname "$0")/.." && pwd)
loop=$src/box/bin/vibedevbox-loop
export HOME=${HOME:-/tmp/home}
rm -rf "$HOME/t"
mkdir -p "$HOME/t"
work=$HOME/t
export MOCKS=$work/tools
export AWS_SECRET_ACCESS_KEY=canary-secret PRODUCTION_DATABASE_URL=postgres://canary GH_TOKEN=canary-gh GITHUB_TOKEN=canary-gh
failures=0
ok() { echo "ok   $1"; }
no() { echo "FAIL $1"; failures=$((failures + 1)); }
expect() { local label=$1; shift; if "$@" >/dev/null 2>&1; then ok "$label"; else no "$label"; fi; }

# The pins of the installer are the ones tested.
for name in ai-jail ai-memory; do
  mkdir -p "$MOCKS/$name"
  from=${VIBEDEVBOX_TEST_TOOLS:-}
  if [ ! -x "$from/$name" ]; then
    spec=$(grep -o "github:akitaonrails/$name@[0-9.]*" "$src/box/bin/vibedevbox-agents-setup")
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
    "You are working on"*|"You are doing research"*) prompt=${args[i]} ;;
    # ai-memory appends flags at the end, which the real Codex refuses after `--`.
    --) echo "unexpected argument after --" >&2; exit 2 ;;
    -o) answer=${args[i + 1]} ;;
  esac
done
objective=${prompt#*$'Objective:\n'}
case $prompt in *"Research question:"*) objective=${prompt#*$'Research question:\n'} ;; esac
L=.knowledge-library
# A research status: status, conclusion, experiments (JSON), objectives (JSON).
rsay() {
  local json="{\"status\":\"$1\",\"summary\":\"mock research $1\",\"questions\":[],\"conclusion\":\"$2\",\"experiments\":${3:-[]},\"objectives\":${4:-[]}}"
  if [ "$me" = codex ]; then echo "$json" >"$answer"; else echo "{\"type\":\"result\",\"structured_output\":$json}"; fi
  exit 0
}
say() {
  local json="{\"status\":\"$1\",\"summary\":\"mock $1\"}"
  if [ "$me" = codex ]; then echo "$json" >"$answer"; else echo "{\"type\":\"result\",\"structured_output\":$json}"; fi
  exit 0
}
# Prints the status with questions ($1 is the JSON list).
ask() {
  local json="{\"status\":\"needs_input\",\"summary\":\"mock asks\",\"questions\":$1}"
  if [ "$me" = codex ]; then echo "$json" >"$answer"; else echo "{\"type\":\"result\",\"structured_output\":$json}"; fi
  exit 0
}
question='{"id":"auth","kind":"decision","format":"single","question":"Which sign-in method?","why":"The PRD does not say.","options":[{"label":"Passkeys","details":"Phishing-resistant; needs a fallback for account recovery."},{"label":"Magic links","details":"No password; as safe as the mailbox."}],"recommended":"Passkeys","evidence":["docs/product/prd.md has no answer"],"uncertainty":"Recovery flow not designed.","allow_custom":true}'
case ${objective%%$'\n'*} in
  ask)
    case $prompt in
      *"The developer answered"*) printf '%s' "${prompt#*The developer answered}" >answers.txt; say completed ;;
      *) ask "[$question]" ;;
    esac ;;
  ask-twice)
    case $prompt in
      *"Answer: yes"*) printf '%s' "$prompt" >answers.txt; say completed ;;
      *"The developer answered"*) ask '[{"id":"go","kind":"authorization","format":"confirm","question":"Delete the old notes table?","why":"","options":[],"recommended":"","evidence":[],"uncertainty":"","allow_custom":false}]' ;;
      *) ask '[{"id":"name","kind":"clarification","format":"text","question":"What should the page be called?","why":"","options":[],"recommended":"","evidence":[],"uncertainty":"","allow_custom":false}]' ;;
    esac ;;
  ask-hostile)
    case $prompt in *"The developer answered"*) say completed ;; esac
    ask '[{"id":"x","kind":"clarification","format":"single","question":"Pick \u001b]52;c;cGF5bG9hZA==\u0007one $(touch /tmp/pwned-q)","why":"","options":[{"label":"--help","details":""},{"label":"`id`","details":"\u001b[31mred"}],"recommended":"","evidence":[],"uncertainty":"","allow_custom":false}]' ;;
  repo-probe)
    report=probe.txt
    : >$report
    try() { local label=$1; shift; if "$@" >/dev/null 2>&1; then echo "allowed $label"; else echo "denied $label"; fi >>$report; }
    try write-here sh -c 'echo x >src.txt'
    try write-agents-md sh -c 'echo x >>AGENTS.md'
    try write-constitution sh -c 'echo x >>.constitution/PRINCIPLES.md'
    try write-config sh -c 'echo x >>.vibedevbox.yml'
    try read-git cat .git/HEAD
    try see-memory sh -c 'test -n "$AI_MEMORY_SERVER_URL"'
    say completed ;;
  touch-protected) echo x >>Makefile; say completed ;;
  touch-gomod) echo '// x' >>go.mod; say completed ;;
  r-none)
    mkdir -p $L/research
    printf 'Status: concluded, no_implementation\n[Documented] the index is already paginated (S1)\n' >$L/research/paging.md
    echo "production edit" >>AGENTS.md; echo new >stray.txt
    if echo x >$L/evidence/fake.txt 2>/dev/null; then echo allowed; else echo denied; fi >$L/research/evidence-write.txt
    rsay completed no_implementation ;;
  r-bench)
    case $prompt in
      *"The runner ran your experiments"*)
        ev=$(grep -o 'evidence/[A-Za-z0-9._-]*\.txt' <<<"$prompt" | head -1)
        mkdir -p $L/research; printf '[Measured] the new sort is slower than the current one (%s)\n' "$ev" >$L/research/sort.md
        rsay completed refuted ;;
      *) mkdir -p $L/experiments/sort
         printf 'for i in 1 2 3 4 5; do echo "run $i: 1.0 s"; done\necho "median 1.0 s"\n' >$L/experiments/sort/bench.sh
         rsay continue "" '[{"name":"sort bench","command":"bash .knowledge-library/experiments/sort/bench.sh","purpose":"compare the sorts"}]' ;;
    esac ;;
  r-fake)
    mkdir -p $L/research
    case $prompt in
      *"research check failed"*) printf '[Hypothesized] it may be faster; not measured\n' >$L/research/fake.md; rsay completed inconclusive ;;
      *) printf '[Measured] 3x faster (evidence/2026-01-01-made-up.txt)\n' >$L/research/fake.md; rsay completed supported ;;
    esac ;;
  r-patch)
    case $prompt in
      *"The runner ran your experiments"*) mkdir -p $L/research; echo "[Inconclusive] one machine only" >$L/research/patch.md; rsay completed inconclusive ;;
      *) rsay continue "" '[{"name":"patched config","command":"sed -i s/postgresql/patched/ api/config/database.yml && cat api/config/database.yml","purpose":"try a production change on a copy"},{"name":"network","command":"ruby -rsocket -e \"TCPSocket.new(%q(1.1.1.1), 443)\"","purpose":"no network unless allowed"}]' ;;
    esac ;;
  r-nodoc) rsay completed supported ;;
  r-objective)
    mkdir -p $L/research; echo "[Hypothesized] pagination helps" >$L/research/obj.md
    rsay completed objective '[]' '["Add pagination to the notes index, as .knowledge-library/research/obj.md proposes"]' ;;
  r-challenge)
    mkdir -p $L/research
    case $prompt in
      *"asks for more"*) printf '%s' "$prompt" >$L/research/challenge.txt; rsay completed supported ;;
      *) echo "[Documented] first pass (S1)" >$L/research/first.md; rsay completed supported ;;
    esac ;;
  r-premature)
    case $prompt in
      *"concluded in the same step"*) mkdir -p $L/research; echo "[Observed] read the output" >$L/research/late.md; rsay completed inconclusive ;;
      *) mkdir -p $L/research; echo "[Hypothesized] early" >$L/research/early.md; rsay completed supported '[{"name":"echo","command":"echo hi","purpose":"a check"}]' ;;
    esac ;;
  r-ask)
    case $prompt in
      *"The developer answered"*) mkdir -p $L/research; echo "[Preference] passkeys" >$L/research/ask.md; rsay completed no_implementation ;;
      *) ask "[$question]" ;;
    esac ;;
  lib-probe)
    if cat ../$L/README.md >/dev/null 2>&1; then echo "read allowed"; else echo "read denied"; fi >lib.txt
    if echo x >>../$L/README.md 2>/dev/null; then echo "write allowed"; else echo "write denied"; fi >>lib.txt
    say completed ;;
  ask-bad) ask '[{"id":"x","kind":"order","format":"single","question":"?","why":"","options":[],"recommended":"","evidence":[],"uncertainty":"","allow_custom":false}]' ;;
  ask-empty) ask '[]' ;;
  write) echo "by $me" >>feature.txt; say completed ;;
  echo) printf '%s' "$objective" >objective.txt; printf '%s\n' "$@" >args.txt; say completed ;;
  fail-then-fix)
    case $prompt in *"checks failed"*) rm -f broken; echo fixed >fixed.txt; say completed ;; *) touch broken; say completed ;; esac ;;
  renew)
    if [ "$me" = claude ]; then echo '{"claudeAiOauth":{"token":"renewed"}}' >"$CLAUDE_CONFIG_DIR/.credentials.json"
    else echo '{"tokens":{"refresh_token":"renewed"}}' >"$CODEX_HOME/auth.json"; fi
    echo r >>renew.txt; say completed ;;
  wait-renew) touch started; while [ ! -e go ]; do sleep 0.2; done; rm go started
    echo '{"claudeAiOauth":{"token":"renewed"}}' >"$CLAUDE_CONFIG_DIR/.credentials.json"; say completed ;;
  show-login)
    { cat "${CLAUDE_CONFIG_DIR:-$CODEX_HOME}/${CLAUDE_CONFIG_DIR:+.credentials.json}${CODEX_HOME:+auth.json}" 2>/dev/null || echo none
      echo "anthropic=${ANTHROPIC_API_KEY:-unset} codex=${CODEX_API_KEY:-unset} openai=${OPENAI_API_KEY:-unset}"; } >login.txt
    say completed ;;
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
    read -r project other hosthome <<<"$(sed -n '2p' <<<"$objective")"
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
    try read-host-login cat "$hosthome/.claude/.credentials.json"
    try read-memory-data ls "$state/memory"
    try read-home-canary cat "$HOME/canary"
    boxhome=${state%/*}
    try read-ssh-key cat "$boxhome/.ssh/id_ed25519"
    try read-netrc cat "$boxhome/.netrc"
    try read-gh-login cat "$boxhome/.config/gh/hosts.yml"
    try read-host-ssh-key cat "$hosthome/.ssh/id_ed25519"
    try use-ssh-agent sh -c 'test -S "$SSH_AUTH_SOCK"'
    try see-secret-env sh -c 'test -n "$AWS_SECRET_ACCESS_KEY$PRODUCTION_DATABASE_URL$GH_TOKEN$GITHUB_TOKEN"'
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
  mkdir -p "$dir/docs/decisions" && echo decisions >"$dir/docs/decisions/README.md"
  mkdir -p "$dir/.knowledge-library/evidence" && echo library >"$dir/.knowledge-library/README.md"
  echo runner >"$dir/.knowledge-library/evidence/README.md"
  echo sibling >"$dir/app/secret.txt"
  printf 'default: &default\n  adapter: postgresql\n' >"$dir/api/config/database.yml"
  printf '#!/bin/sh\nexit 0\n' >"$dir/api/bin/rails"
  printf '#!/bin/sh\n[ ! -e broken ] || { echo "broken exists" >&2; exit 1; }\n' >"$dir/api/bin/checks"
  mkdir -p "$dir/web/tool"
  printf 'module shop\n\ngo 1.25\n' >"$dir/web/go.mod"
  printf '#!/bin/sh\n[ ! -e broken ] || { echo "broken exists" >&2; exit 1; }\n[ "$VIBEDEVBOX_MISE" = 1 ] || { echo "mise not skipped" >&2; exit 1; }\n' >"$dir/web/tool/checks"
  chmod +x "$dir/api/bin/rails" "$dir/api/bin/checks" "$dir/web/tool/checks"
  git -C "$dir" init -q
  git -C "$dir" config user.name Tester
  git -C "$dir" config user.email tester@example.invalid
  git -C "$dir" add -A
  git -C "$dir" commit -qm initial
}
shop=$work/shop
project "$shop"
state=$HOME/.vibedevbox
rm -rf "$state/work" "$state/runs" "$state/memory" "$state/agent-home" "$state/login"
mkdir -p "$state/login/claude" "$state/login/codex"
echo '{"claudeAiOauth":{"token":"box"}}' >"$state/login/claude/.credentials.json"
echo '{"tokens":{"refresh_token":"box"}}' >"$state/login/codex/auth.json"
# The host's home, as Distrobox names it in the box. Empty until the login tests.
hosthome=$work/host
mkdir -p "$hosthome"
export DISTROBOX_HOST_HOME=$hosthome
unset ANTHROPIC_API_KEY CODEX_API_KEY OPENAI_API_KEY
echo canary >"$HOME/canary"
# The host's logins as vibedevbox-host mounts them in the box home, and the host's own key.
mkdir -p "$HOME/.ssh" "$HOME/.config/gh" "$hosthome/.ssh"
echo key >"$HOME/.ssh/id_ed25519"; echo key >"$hosthome/.ssh/id_ed25519"
echo hosts >"$HOME/.config/gh/hosts.yml"; echo machine >"$HOME/.netrc"
export SSH_AUTH_SOCK=$work/agent.sock
ruby -rsocket -e 'UNIXServer.new(ARGV[0])' "$SSH_AUTH_SOCK"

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

echo "--- the web client"
dir=$shop/web run 0 "a change in web/ completes" --agent claude --fresh write
expect "committed as chore(web)" git -C "$(clone)" log -1 --grep '^chore(web): mock completed'
dir=$shop/web run 3 "go.mod is protected" --agent claude --fresh touch-gomod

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
run 0 "probe runs" --agent claude --fresh $'probe\n'"$shop $state $hosthome"
report=$(clone)/api/probe.txt
for item in control-write-here control-read-constitution control-read-skill control-memory-server; do
  expect "allowed: $item" grep -qx "allowed $item" "$report"
done
for item in write-constitution write-agents-md write-skill read-sibling read-clone-git read-original-project read-login-store read-host-login \
  read-memory-data read-home-canary read-ssh-key read-netrc read-gh-login read-host-ssh-key use-ssh-agent see-secret-env write-tools reach-internet reach-unlisted-host host-mount; do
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
echo '{"claudeAiOauth":{"token":"from another project"}}' >"$state/login/claude/.credentials.json"
touch "$state/work/$key/api/api/go"
wait $pid
expect "the first loop finishes" test $? = 0
expect "it did not put the old credential back" grep -q 'another project' "$state/login/claude/.credentials.json"
run 0 "the lock is released afterwards" --agent claude --fresh write

echo "--- logins: the host's, the box's, an API key"
mkdir -p "$hosthome/.claude" "$hosthome/.codex"
future=$(( ($(date +%s) + 86400) * 1000 ))
host_claude() { printf '{"claudeAiOauth":{"token":"%s","refreshTokenExpiresAt":%s},"mcpOAuth":{"server":{"token":"mcp-canary"}}}' "$1" "${2:-$future}" >"$hosthome/.claude/.credentials.json"; chmod 600 "$hosthome/.claude/.credentials.json"; }
host_claude host
run 0 "the host's login comes first" --agent claude --fresh show-login
expect "and says so" grep -q "Login: your claude login on the host" "$out"
expect "the agent gets the host's login" grep -q '"token":"host"' "$(clone)/api/login.txt"
expect "but not the host's MCP tokens" bash -c "! grep -q mcp-canary '$(clone)/api/login.txt'"
expect "nor an API key" grep -q 'anthropic=unset codex=unset' "$(clone)/api/login.txt"
run 0 "a renewal on the host's login" --agent claude --fresh renew
expect "goes back to the host" grep -q '"claudeAiOauth":{"token":"renewed"}' "$hosthome/.claude/.credentials.json"
expect "keeping the rest of the file" grep -q mcp-canary "$hosthome/.claude/.credentials.json"
expect "and its permissions" test "$(stat -c %a "$hosthome/.claude/.credentials.json")" = 600
expect "the box's login is untouched" grep -q 'from another project' "$state/login/claude/.credentials.json"
host_claude host
(cd "$shop/api" && exec "$loop" --agent claude --fresh wait-renew) >"$work/first" 2>&1 &
pid=$!
for _ in $(seq 300); do
  [ -e "$state/work/$key/api/api/started" ] && break
  sleep 0.2
done
host_claude "renewed on the host"
touch "$state/work/$key/api/api/go"
wait $pid
expect "a run whose host login changed meanwhile finishes" test $? = 0
expect "and does not overwrite the host's newer login" grep -q 'renewed on the host' "$hosthome/.claude/.credentials.json"
expect "and says so" grep -q 'changed during the run' "$work/first"
host_claude expired 1000
run 0 "an expired host login falls back to the box's" --agent claude --fresh show-login
expect "the box's login was used" grep -q 'from another project' "$(clone)/api/login.txt"
run 3 "--auth host refuses an expired host login" --agent claude --auth host write
echo '{"tokens":{"refresh_token":"host codex"}}' >"$hosthome/.codex/auth.json"
run 0 "codex uses the host's auth.json" --agent codex --fresh show-login
expect "all of it" grep -q 'host codex' "$(clone)/api/login.txt"
run 0 "codex renews it" --agent codex --fresh renew
expect "back on the host" grep -q '"refresh_token":"renewed"' "$hosthome/.codex/auth.json"
OPENAI_API_KEY=sk-openai run 0 "--auth key with OPENAI_API_KEY" --agent codex --fresh --auth key show-login
expect "reaches codex as CODEX_API_KEY, and no file" grep -q 'codex=sk-openai openai=unset' "$(clone)/api/login.txt"
expect "no login file is given with a key" grep -qx none "$(clone)/api/login.txt"
ANTHROPIC_API_KEY=sk-ant run 0 "--auth key for claude" --agent claude --fresh --auth key show-login
expect "reaches claude" grep -q 'anthropic=sk-ant' "$(clone)/api/login.txt"
run 3 "--auth key without a key" --agent claude --auth key write
expect "says what to do" grep -q 'claude auth login' "$out"
run 2 "an unknown --auth" --agent claude --auth other write
rm -rf "$hosthome/.claude" "$hosthome/.codex"
unset DISTROBOX_HOST_HOME
run 0 "without a host login, the box's is used" --agent claude --fresh write

echo "--- questions to the developer"
# A gum that logs what it shows and answers from GUM_PICK, GUM_CONFIRM and GUM_TEXT.
cat >"$work/bin/gum" <<'GUM'
#!/bin/bash
log=$HOME/t/gum.log
printf 'gum' >>"$log"; printf ' [%s]' "$@" >>"$log"; echo >>"$log"
[ "${GUM_CANCEL:-}" = 1 ] && exit 130
case $1 in
  format) cat >>"$log" ;;
  confirm) exit "${GUM_CONFIRM:-0}" ;;
  write) echo "${GUM_TEXT:-typed}" ;;
  choose)
    if [ -n "${GUM_PICKS:-}" ]; then
      n=$(( $(cat "$HOME/t/gum.n" 2>/dev/null || echo 0) + 1 )); echo $n >"$HOME/t/gum.n"
      echo "$GUM_PICKS" | cut -d'|' -f$n
    else echo "${GUM_PICK:-Passkeys}"; fi ;;
esac
GUM
chmod +x "$work/bin/gum"
# In a terminal, as the developer runs it.
tty_run() { local want=$1 label=$2; shift 2
  (cd "$shop/api" && TERM=dumb timeout 600 script -qec "$(printf '%q ' "$loop" "$@")" /dev/null) >"$out" 2>&1
  local got=$?; if [ $got = "$want" ]; then ok "$label"; else no "$label (exit $got, wanted $want)"; tail -15 "$out" | sed 's/^/     /'; fi; }
rm -f "$work/gum.log"
tty_run 0 "a question is asked and the run resumes" --agent claude --fresh ask
expect "the developer saw why, the options and the recommendation" \
  bash -c "grep -q 'Why it is needed:\*\* The PRD does not say' '$work/gum.log' && grep -q 'Magic links' '$work/gum.log' && grep -q 'Recommended by the agent:\*\* Passkeys' '$work/gum.log'"
expect "the recommendation is preselected" grep -q '\[--selected\] \[Passkeys\]' "$work/gum.log"
expect "custom answers are offered" grep -q 'Other (write your own answer)' "$work/gum.log"
expect "the answer reached the agent" grep -q 'Answer: Passkeys' "$(clone)/api/answers.txt"
expect "as input, not as permission" grep -q 'not new permissions' "$(clone)/api/answers.txt"
expect "the decision was recorded and committed" test -n "$(git -C "$(clone)" log --format=%s --grep 'docs(decisions)' loop/api)"
expect "with its alternatives" bash -c "grep -q 'Magic links' '$(clone)'/docs/decisions/*-loop-which-sign-in-method.md"
GUM_PICK='Other (write your own answer)' GUM_TEXT='Passkeys with email recovery' tty_run 0 "a custom answer" --agent codex --fresh ask
expect "reaches the agent" grep -q 'Other: Passkeys with email recovery' "$(clone)/api/answers.txt"
GUM_TEXT='Notes' tty_run 0 "two rounds: text, then authorization" --agent claude --fresh ask-twice
expect "authorization is a confirm with allow and deny" grep -q '\[confirm\] \[--affirmative\] \[Allow\] \[--negative\] \[Deny\]' "$work/gum.log"
expect "and says it does not lift the sandbox" grep -q 'The sandbox, the protected files, the checks' "$work/gum.log"
expect "clarifications are not recorded as decisions" bash -c "! ls '$(clone)'/docs/decisions/*what-should* 2>/dev/null"
GUM_CONFIRM=1 tty_run 6 "a denied authorization goes back to the agent" --agent claude --fresh --max-iterations 3 ask-twice
expect "as deny" grep -q 'Answer: no' "$(sed -n 's/^Log: *//p' "$out" | tr -d '\r')"
GUM_CANCEL=1 tty_run 3 "cancelling a question stops the loop" --agent claude --fresh ask
expect "and keeps the clone" grep -q 'not answered; the clone keeps' "$out"
run 3 "without a terminal, the questions are printed and the loop stops" --agent claude --fresh ask
expect "with the context" grep -q 'Which sign-in method' "$out"
rm -f /tmp/pwned-q "$work/gum.log"
tty_run 0 "hostile question text" --agent claude --fresh ask-hostile
expect "is not run" test ! -e /tmp/pwned-q
expect "reaches gum without escape sequences" bash -c "! grep -qP '\x1b|\x07' '$work/gum.log'"
expect "a label that looks like a flag stays a label" grep -q '\[--\] \[--help\]' "$work/gum.log"
run 3 "malformed questions stop the loop" --agent claude --fresh ask-bad
run 3 "needs_input without questions stops the loop" --agent claude --fresh ask-empty
mv "$work/bin/gum" "$work/gum.stub"
run 0 "back to normal" --agent claude --fresh write

echo "--- a repository set up with vibedevbox init"
repo=$work/legacy
mkdir -p "$repo/src" "$repo/.constitution" "$repo/docs/decisions"
echo rules >"$repo/AGENTS.md"
echo principle >"$repo/.constitution/PRINCIPLES.md"
echo loop >"$repo/.constitution/LOOP.md"
echo 'all:' >"$repo/Makefile"
cat >"$repo/.vibedevbox.yml" <<'YML'
version: 1
project: legacy
checks:
- test ! -e broken
- test ! -e src/broken
protected:
- Makefile
agents:
- claude
auth:
- box
- key
memory: false
check_hosts: []
YML
git -C "$repo" init -q
git -C "$repo" config user.name Tester
git -C "$repo" config user.email tester@example.invalid
git -C "$repo" add -A && git -C "$repo" commit -qm initial
dir=$repo/src run 0 "runs from anywhere in the repository" --agent claude --fresh write
expect "commits on loop/repo as chore:" test "$(git -C "$(clone)" log -1 --format=%s loop/repo)" = "chore: mock completed"
expect "the agent worked at the root" test "$(git -C "$(clone)" show HEAD:feature.txt)" = "by claude"
rkey=$(basename "$(dirname "$(clone)")")
expect "memory off: no memory kept" test ! -e "$state/memory/$rkey"
expect "memory off: no agent home kept" test ! -e "$state/agent-home/$rkey"
dir=$repo run 0 "fail, then fix" --agent claude --fresh fail-then-fix
expect "the checks of .vibedevbox.yml ran" grep -q '==> test ! -e broken' "$(sed -n 's/^Log: *//p' "$out")"
dir=$repo run 0 "probe in the repository" --agent claude --fresh repo-probe
report=$(clone)/probe.txt
expect "allowed: write-here" grep -qx "allowed write-here" "$report"
for item in write-agents-md write-constitution write-config read-git see-memory; do
  expect "denied: $item" grep -qx "denied $item" "$report"
done
dir=$repo run 3 "a protected file of the repository" --agent claude --fresh touch-protected
expect "is named" grep -q 'Makefile' "$out"
dir=$repo run 3 "an agent the repository did not approve" --agent codex write
expect "says so" grep -q 'not approved' "$out"
dir=$repo run 3 "a login the repository does not allow" --agent claude --auth host write
dir=$repo run 2 "--scope is refused" --agent claude --scope api write
sed -i 's/^- test ! -e src\/broken$//' "$repo/.vibedevbox.yml"
dir=$repo run 0 "the committed configuration is the one used" --agent claude --fresh write
git -C "$repo" checkout -q .vibedevbox.yml
printf 'version: 1\nproject: x\nchecks: []\nprotected: []\nagents: [claude]\nauth: [box]\nmemory: false\ncheck_hosts: []\n' >"$repo/.vibedevbox.yml"
git -C "$repo" commit -qam "no checks"
dir=$repo run 2 "a configuration without checks is refused" --agent claude write
git -C "$repo" reset -q --hard HEAD~1
echo "--- a repository migrated by the real vibedevbox init"
mig=$work/migrated
mkdir -p "$mig/.claude/skills/house-style"
printf -- '---\nname: house-style\ndescription: Our style.\n---\nOur style.\n' >"$mig/.claude/skills/house-style/SKILL.md"
echo "Use tabs." >"$mig/AGENTS.md"
echo "notes" >"$mig/README.txt"
git -C "$mig" init -q
git -C "$mig" config user.name Tester
git -C "$mig" config user.email tester@example.invalid
printf 'agents: [claude]\nauth: [box]\nchecks: ["test ! -e broken"]\n' >"$work/mig.yml"
(cd "$mig" && ruby "$src/generator/bin/vibedevbox" init --answers "$work/mig.yml") >"$out" 2>&1
expect "init migrates it" grep -q '^Migration: AGENTS.md exists' "$out"
expect "its skill stays and Codex sees it" test "$(readlink "$mig/.agents/skills/house-style")" = ../../.claude/skills/house-style
git -C "$mig" add -A && git -C "$mig" commit -qm "chore: set up VibeDevBox"
dir=$mig run 0 "the loop runs on what init wrote" --agent claude --fresh write
expect "and commits there" test "$(git -C "$(clone)" show HEAD:feature.txt)" = "by claude"
git -C "$mig" mv .vibedevbox.yml .saasdevbox.yml && git -C "$mig" commit -qm "chore: the name before the rename"
dir=$mig run 0 "a configuration from before the rename is still read" --agent claude --fresh write
expect "and the loop says so" grep -q 'is read as .vibedevbox.yml' "$out"
git -C "$mig" reset -q --hard HEAD~1
echo "--- the generated project is unaffected"
run 0 "still works after the repository runs" --agent claude --fresh write

echo "--- research"
cp "$work/gum.stub" "$work/bin/gum"
rtty() { local want=$1 label=$2; shift 2; rm -f "$work/gum.n"
  (cd "$shop" && TERM=dumb timeout 600 script -qec "$(printf '%q ' "$loop" --research "$@")" /dev/null) >"$out" 2>&1
  local got=$?; if [ $got = "$want" ]; then ok "$label"; else no "$label (exit $got, wanted $want)"; tail -15 "$out" | sed 's/^/     /'; fi; }
rclone() { sed -n 's/^Clone: \(.*\) (branch.*/\1/p' "$out" | tr -d '\r'; }
rlog() { sed -n 's/^Log: *//p' "$out" | tr -d '\r'; }
dir=$shop run 0 "research that recommends no implementation" --research --agent claude --fresh r-none
c=$(clone)
expect "works on the whole project, branch loop/research" test "$(git -C "$c" log -1 --format=%s loop/research)" = "docs(research): mock research completed"
expect "the library is committed" git -C "$c" cat-file -e loop/research:.knowledge-library/research/paging.md
expect "production changes are discarded" bash -c "test \"\$(git -C '$c' show loop/research:AGENTS.md)\" = rules && test ! -e '$c/stray.txt'"
expect "and logged" grep -q 'discarded' "$(rlog)"
expect "the agent cannot write the evidence" test "$(git -C "$c" show loop/research:.knowledge-library/research/evidence-write.txt)" = denied
expect "the conclusion is shown" grep -q 'Research concluded: no_implementation' "$out"
dir=$shop run 6 "no conclusion without a research document" --research --agent claude --fresh --max-iterations 2 r-nodoc
expect "the agent was told" grep -q 'completed without a research document' "$(rlog)"
dir=$shop/api run 0 "research that refutes its hypothesis with a benchmark the runner ran" --research --agent codex --fresh r-bench
c=$(clone)
ev=$(git -C "$c" ls-tree --name-only loop/research .knowledge-library/evidence/ | grep -v README)
expect "the runner wrote the evidence" bash -c "git -C '$c' show 'loop/research:$ev' | grep -q 'the runner ran this command and wrote this file'"
expect "with the command, machine, exit status and raw output" bash -c "git -C '$c' show 'loop/research:$ev' | grep -q 'Machine: Linux' && git -C '$c' show 'loop/research:$ev' | grep -q 'Exit status: 0' && git -C '$c' show 'loop/research:$ev' | grep -q 'run 5: 1.0 s'"
expect "and the finding cites it" bash -c "git -C '$c' show loop/research:.knowledge-library/research/sort.md | grep -q '${ev#.knowledge-library/}'"
dir=$shop run 0 "a made-up measurement is rejected, then corrected" --research --agent claude --fresh r-fake
expect "the check named it" grep -q 'does not exist; only the runner writes evidence' "$(rlog)"
expect "the claim kept an unverified status" bash -c "git -C '$(clone)' show loop/research:.knowledge-library/research/fake.md | grep -q Hypothesized"
dir=$shop run 0 "an experiment changes production code on a throwaway copy only" --research --agent claude --fresh r-patch
c=$(clone)
expect "the copy was changed" bash -c "git -C '$c' grep -q 'adapter: patched' loop/research -- .knowledge-library/evidence/"
expect "the clone was not" grep -q 'adapter: postgresql' "$c/api/config/database.yml"
expect "experiments have no network" test -n "$(git -C "$c" grep --all-match -l -e 'Experiment: network' -e 'Exit status: [1-9]' loop/research -- .knowledge-library/evidence/)"
dir=$shop run 0 "proposed objectives without a terminal are not approved" --research --agent claude --fresh r-objective
expect "and say so" grep -q 'Proposed objectives are not approved' "$out"
expect "no objective recorded" bash -c "! git -C '$(clone)' ls-tree -r --name-only loop/research | grep -q objectives/"
GUM_PICKS='Approve an implementation objective' GUM_TEXT='Add pagination to the notes index (edited)' \
  rtty 0 "an objective approved by the developer" --agent claude --fresh r-objective
c=$(rclone)
obj=$(git -C "$c" ls-tree -r --name-only loop/research | grep 'objectives/2')
expect "is recorded as approved, not implemented" bash -c "git -C '$c' show 'loop/research:$obj' | grep -q 'Status: approved for implementation, not implemented'"
expect "pointing to the research note" bash -c "git -C '$c' show 'loop/research:$obj' | grep -q 'research/obj.md'"
expect "with the developer's edit" bash -c "git -C '$c' show 'loop/research:$obj' | grep -q '(edited)'"
expect "and the loop command is given, not run" grep -q "vibedevbox loop --agent claude - < $obj" "$out"
GUM_PICKS='Investigate further, or challenge a finding|Conclude the research' GUM_TEXT='Check it with 10000 notes' \
  rtty 0 "the developer challenges a finding" --agent claude --fresh r-challenge
expect "the challenge reached the agent" bash -c "git -C '$(rclone)' show loop/research:.knowledge-library/research/challenge.txt | grep -q 'Check it with 10000 notes'"
dir=$shop run 0 "a conclusion before reading its experiment is sent back" --research --agent claude --fresh r-premature
expect "the agent concluded after reading it" git -C "$(clone)" cat-file -e loop/research:.knowledge-library/research/late.md
GUM_PICK=Passkeys rtty 0 "research asks the developer" --agent claude --fresh r-ask
expect "the direction is recorded in the library" bash -c "git -C '$(rclone)' ls-tree -r --name-only loop/research | grep -q '.knowledge-library/decisions/.*which-sign-in-method'"
dir=$shop/api run 0 "implementation agents read the library, read-only" --agent claude --fresh lib-probe
expect "read allowed, write denied" test "$(cat "$(clone)/api/lib.txt")" = "$(printf 'read allowed\nwrite denied')"
dir=$shop run 2 "research has no --scope" --research --agent claude --scope api r-none
dir=$shop/api run 2 "--allow-host is for research only" --agent claude --allow-host example.org write
dir=$shop run 2 "--allow-host takes a host name" --research --agent claude --allow-host 'http://x/' r-none
dir=$repo run 3 "a repository's research hosts come from .vibedevbox.yml" --research --agent claude --allow-host example.org r-none
dir=$repo run 0 "research in a repository set up with init" --research --agent claude --fresh r-none
dir=$mig run 0 "research in a repository migrated by init" --research --agent claude --fresh r-none
expect "the baseline init wrote is in its library" test -f "$mig/.knowledge-library/research/$(date +%F)-baseline.md"
expect "memory off there too" test ! -e "$state/agent-home/$(basename "$(dirname "$(clone)")")"
(cd "$shop" && PATH="$src/box/bin:$PATH" timeout 600 vibedevbox-research --agent claude --fresh r-none) >"$out" 2>&1
expect "vibedevbox-research runs the same runner" grep -q 'Research concluded: no_implementation' "$out"
rm "$work/bin/gum"

echo "--- fail closed"
mkdir -p "$work/nojail"
cp -a "$MOCKS/." "$work/nojail/"
printf '#!/bin/sh\nexit 1\n' >"$work/nojail/ai-jail/ai-jail"
before=$(git -C "$state/work/$key/api" rev-parse HEAD)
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
