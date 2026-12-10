#!/usr/bin/env bash
# What the real Claude Code and Codex see of a generated project's skills, from a
# subsystem, inside the jail, with no network and no account. No model is called,
# so this shows discovery and configuration, not which skill a model chooses.
# Needs the box image and a home where vibedevbox-agents-setup has run:
#
#   podman volume create agents-home
#   podman run --rm --userns=keep-id -e HOME=/h -v agents-home:/h:U -v "$PWD:/src:ro" vibedevbox bash -lc /src/box/bin/vibedevbox-agents-setup
#   podman run --rm --network=none --privileged --security-opt label=disable --security-opt unmask=all \
#     --userns=keep-id -e HOME=/h -v agents-home:/h:U -v "$PWD:/src:ro" vibedevbox bash -lc /src/test/skills_test.sh
set -uo pipefail
src=$(cd "$(dirname "$0")/.." && pwd)
template=$src/generator/templates/root
cd "$HOME" || exit 2
if ! { jail=$(mise which ai-jail) && claude=$(mise which claude) && codex=$(mise which codex); }; then
  echo "run vibedevbox-agents-setup first" >&2
  exit 2
fi
work=$(mktemp -d "$HOME/skills.XXXXXX")
trap 'rm -rf "$work"' EXIT
project=$work/project config=$work/config
mkdir -p "$project/api" "$project/.claude/skills" "$config/claude" "$config/codex"
cp -a "$template/." "$project/"
for dir in "$project"/.agents/skills/*/; do
  name=$(basename "$dir")
  ln -s "../../.agents/skills/$name" "$project/.claude/skills/$name" # as the generator does
done
cp -a "$project/.codex/agents" "$config/codex/agents" # as the loop does
skills=$(find "$project/.agents/skills" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort)

failures=0
check() { # label, expected, actual
  if [ "$2" = "$3" ]; then echo "ok   $1"; else printf 'FAIL %s\n  expected: %s\n  actual:   %s\n' "$1" "$2" "$3"; failures=$((failures + 1)); fi
}
jailed() {
  (cd "$project/api" && "$jail" --exec --clean --no-save-config --private-home --no-agent-state --no-toolchains --no-mise \
    --no-display --no-gpu --no-ssh --no-docker --no-worktree --no-network \
    --map "$project/.agents" --map "$project/.claude" --map "$project/.codex" --map "$project/.constitution" \
    --map "$project/AGENTS.md" --map "$project/CLAUDE.md" \
    --map "$(dirname "$claude")" --map "$(dirname "$(dirname "$codex")")" --rw-map "$config" \
    --env "CLAUDE_CONFIG_DIR=$config/claude" --env "CODEX_HOME=$config/codex" -- timeout 60 "$@" </dev/null)
}

init=$(jailed "$claude" -p hi --output-format stream-json --verbose 2>/dev/null | grep -m1 '"subtype":"init"')
check "claude lists every project skill" "$skills" "$(jq -r '.skills[]' <<<"$init" | grep -Fxf <(echo "$skills") | sort)"
check "claude lists the subagents" "researcher reviewer verifier" "$(jq -r '.agents[]' <<<"$init" | grep -xE 'reviewer|researcher|verifier' | sort | paste -sd' ')"

marker='project_root_markers=[".constitution"]'
input=$(jailed "$codex" debug prompt-input -c "$marker" hi 2>/dev/null)
listed() { grep -oE '[a-z-]+/SKILL\.md' <<<"$1" | sed 's|/SKILL.md||' | grep -Fxf <(echo "$skills") | sort -u; }
check "codex lists every project skill" "$skills" "$(listed "$input")"
check "codex lists the subagents" 3 "$(grep -oE 'Independent adversarial review|Answers one question from primary|Runs the real interface or its rendering' <<<"$input" | sort -u | wc -l)"
check "only descriptions are loaded, not the methods" 0 "$(grep -c 'without reducing its required behavior' <<<"$input")"
check "control: without the marker codex finds none" "" "$(listed "$(jailed "$codex" debug prompt-input hi 2>/dev/null)")"

# A model name that does not exist would only fail when the subagent starts.
models=$("$codex" debug models 2>/dev/null | jq -r '.models[].slug')
for model in $(sed -n 's/^model = "\(.*\)"/\1/p' "$template"/.codex/agents/*.toml); do
  check "codex knows the model $model" "$model" "$(grep -Fx "$model" <<<"$models")"
done

echo
[ $failures = 0 ] || { echo "$failures check(s) failed"; exit 1; }
echo "All skill discovery checks passed."
