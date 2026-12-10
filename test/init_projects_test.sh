#!/usr/bin/env bash
# `vibedevbox init` and `vibedevbox loop` on existing repositories, with the real
# ai-jail and a mock agent: the checks the init detected run in the checks' jail.
# Runs inside the box image in a container privileged like the box, with this
# repository at /src and the repositories to try at /projects (each a Git clone):
#
#   podman run --rm --privileged --security-opt label=disable --security-opt unmask=all \
#     --userns=keep-id -e HOME=/tmp/home -v "$PWD:/src:ro" -v "$DIR:/projects:ro" \
#     vibedevbox bash -lc /src/test/init_projects_test.sh
set -uo pipefail
src=$(cd "$(dirname "$0")/.." && pwd)
export HOME=${HOME:-/tmp/home}
work=$HOME/init-projects
rm -rf "$work" "$HOME/.vibedevbox"
mkdir -p "$work/bin" "$work/tools/claude" "$work/tools/ai-jail"
failures=0
ok() { echo "ok   $1"; }
no() { echo "FAIL $1"; failures=$((failures + 1)); }
expect() { local label=$1; shift; if "$@" >/dev/null 2>&1; then ok "$label"; else no "$label"; fi; }

spec=$(grep -o "github:akitaonrails/ai-jail@[0-9.]*" "$src/box/bin/vibedevbox-agents-setup")
mise install "$spec" >/dev/null 2>&1 && cp -a "$(mise where "$spec")/." "$work/tools/ai-jail/" || { echo "no ai-jail" >&2; exit 2; }
printf '#!/bin/sh\n[ "$1" = which ] && [ -x "%s/tools/$2/$2" ] && echo "%s/tools/$2/$2"\n' "$work" "$work" >"$work/bin/mise"
chmod +x "$work/bin/mise"
# A mock agent: "note" adds a line to the README; "break-go" leaves a broken Go file once.
cat >"$work/tools/claude/claude" <<'MOCK'
#!/bin/bash
args=("$@") prompt=
for ((i = 0; i < $#; i++)); do [ "${args[i]}" = -p ] && prompt=${args[i + 1]}; done
say() { echo "{\"type\":\"result\",\"structured_output\":{\"status\":\"$1\",\"summary\":\"mock $1\",\"questions\":[]}}"; exit 0; }
case ${prompt#*$'Objective:\n'} in
  note*) echo "Checked by the loop." >>README.md; say completed ;;
  break-go*) case $prompt in *"checks failed"*) rm -f broken.go; say completed ;; *) printf 'package uuid\nfunc (\n' >broken.go; say completed ;; esac ;;
esac
exit 64
MOCK
chmod +x "$work/tools/claude/claude"
export PATH=$work/bin:$PATH
mkdir -p "$HOME/.vibedevbox/login/claude"
echo '{"claudeAiOauth":{"token":"box"}}' >"$HOME/.vibedevbox/login/claude/.credentials.json"
unset DISTROBOX_HOST_HOME
cat >"$work/answers.yml" <<'YML'
kind: open_source
confidentiality: public
agents: [claude]
auth: [box]
memory: false
YML

for source in /projects/*/; do
  name=$(basename "$source")
  echo "--- $name"
  repo=$work/$name
  git clone -q "$source" "$repo"
  git -C "$repo" config user.name Tester
  git -C "$repo" config user.email tester@example.invalid
  before=$(git -C "$repo" status --porcelain; git -C "$repo" ls-files -s | sha256sum)
  (cd "$repo" && ruby "$src/generator/bin/vibedevbox" init --answers "$work/answers.yml") >"$work/$name.init" 2>&1
  expect "init succeeds" test $? = 0
  expect "no tracked file changed" test "$(git -C "$repo" ls-files -s | sha256sum)" = "$(echo "$before" | tail -1)"
  expect "checks were detected" bash -c "grep -A1 '^checks:' '$repo/.vibedevbox.yml' | grep -q '^- '"
  sed -n '/^checks:/,/^protected:/p' "$repo/.vibedevbox.yml" | sed 's/^/     /'
  git -C "$repo" add -A && git -C "$repo" commit -qm "chore: add the VibeDevBox setup"
  (cd "$repo" && timeout 1200 "$src/box/bin/vibedevbox-loop" --agent claude note) >"$work/$name.out" 2>&1
  status=$?
  if [ "$name" = uuid ]; then expect "uuid: blocked by its own failing check" test $status = 4; continue; fi
  expect "the loop passes the project's own checks" test $status = 0
  [ $status = 0 ] || tail -40 "$(sed -n 's/^Log: *//p' "$work/$name.out")" | sed 's/^/     log: /'
  clone=$(sed -n 's/^Clone: \(.*\) (branch.*/\1/p' "$work/$name.out")
  expect "and commits the change" grep -q 'Checked by the loop' <(git -C "$clone" show loop/repo:README.md)
done

if [ -d "$work/uuid" ]; then
  echo "--- uuid: a check that fails before any change"
  expect "the loop said so and did not start the agent" grep -q 'already fail before any change' "$work/uuid.out"
  # The person's fix: drop the check the project does not meet, and commit.
  sed -i '/gofmt/d' "$work/uuid/.vibedevbox.yml"
  git -C "$work/uuid" commit -qam "chore: the code is not gofmt-clean; leave that check out"
  (cd "$work/uuid" && timeout 1200 "$src/box/bin/vibedevbox-loop" --agent claude --fresh note) >"$work/uuid.out" 2>&1
  expect "then the loop passes" test $? = 0

  echo "--- a failing check goes back to the agent (uuid)"
  (cd "$work/uuid" && timeout 1200 "$src/box/bin/vibedevbox-loop" --agent claude --fresh break-go) >"$work/break.out" 2>&1
  expect "the loop recovers" test $? = 0
  log=$(sed -n 's/^Log: *//p' "$work/break.out")
  expect "after go vet failed" grep -q 'broken.go' "$log"
fi

echo
[ $failures = 0 ] || { echo "$failures check(s) failed"; exit 1; }
echo "All init project checks passed."
