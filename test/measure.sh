#!/usr/bin/env bash
# Times generation and the generated checks, and measures disk use, for each database.
# Runs in the test image like pilot.sh; prints one table. One run is one sample: it
# says nothing about variance, and the network and caches decide most of the time.
set -euo pipefail
work=$(mktemp -d "${TMPDIR:-/tmp}/measure.XXXXXX")
names=()
cleanup() {
  for entry in "${names[@]}"; do
    for suffix in development test; do saasdevbox-db drop "${entry%%:*}" "${entry#*:}_$suffix" || true; done
  done
  rm -rf "$work"
}
trap cleanup EXIT
secs() { local start=$SECONDS; "$@" >"$work/last.log" 2>&1 || { tail -30 "$work/last.log" >&2; return 1; }; echo $((SECONDS - start)); }
mb() { du -sm "$@" 2>/dev/null | awk '{s += $1} END {print s + 0}'; }
echo "host: $(nproc) CPUs, $(awk '/MemTotal/ {printf "%d", $2/1024/1024}' /proc/meminfo) GB RAM; ruby $(ruby -v | cut -d' ' -f2), $(flutter --version 2>/dev/null | head -1 | cut -d' ' -f1-2)"
printf '%-11s %8s %9s %9s %9s %9s %9s %9s\n' database gen_s api_chk_s app_chk_s build_s proj_MB gems_MB pub_MB
for database in ${DATABASES:-postgresql mysql}; do
  name=measure_${database}_$$
  names+=("$database:$name")
  gen=$(secs saasdevbox new "$name" --dir "$work" --database "$database")
  cd "$work/$name"
  api=$(secs bash -c 'cd api && bin/checks')
  app=$(secs bash -c 'cd app && tool/checks')
  build=$(secs bash -c 'cd app && flutter build linux')
  printf '%-11s %8s %9s %9s %9s %9s %9s %9s\n' "$database" "$gen" "$api" "$app" "$build" \
    "$(mb "$work/$name")" "$(mb "${GEM_HOME:-$HOME/.gem}")" "$(mb "${PUB_CACHE:-$HOME/.pub-cache}")"
  cd "$work"
done
