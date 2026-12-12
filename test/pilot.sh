#!/usr/bin/env bash
# Runs inside the test image (test/Containerfile) with this repository at /src:
# CLI tests, then a freshly generated project with all of its checks.
set -euo pipefail

ruby /src/test/generator_test.rb
/src/test/shell_test.sh # needs the box's fish, starship and tmux
/src/test/db_test.sh # needs the real servers: database ownership tokens
/src/test/server_env_test.sh # needs the real servers: generation ignores settings that point at another server
for database in ${DATABASES:-postgresql mysql}; do
  DEV_REAL=1 DEV_ENGINE=$database /src/test/dev_test.sh # script/dev lifecycle against the real server
done

work=$(mktemp -d "${TMPDIR:-/tmp}/pilot work XXXXXX") # The spaces are intentional.
names=()
cleanup() {
  # Databases outlive project directories; drop the ones this run created.
  for entry in "${names[@]}"; do
    for suffix in development test; do
      vibedevbox-db drop "${entry%%:*}" "${entry#*:}_$suffix" || true
    done
  done
  rm -rf "$work"
}
trap cleanup EXIT

# Runs script/dev in the current project, then closes the app as a user would.
check_dev() {
  local database=$1 name=$2 log="$work/dev.log" pid
  API_PORT=3987 timeout 600 xvfb-run -a script/dev >"$log" 2>&1 &
  pid=$!
  for _ in $(seq 600); do
    # Wait until `flutter run` has attached; closing the app earlier leaves it retrying.
    grep -q 'Flutter run key commands' "$log" && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.5
  done
  if ! curl -sf -o /dev/null http://127.0.0.1:3987/up || ! pkill -f "bundle/$name\$"; then
    echo "script/dev did not start the API and the app with $database" >&2
    cat "$log" >&2
    return 1
  fi
  wait "$pid" || true # `flutter run` reports a lost connection when the app closes.
  if curl -s -o /dev/null http://127.0.0.1:3987/up; then
    echo "script/dev left the API running" >&2
    return 1
  fi
}
# The web client against the live API: the page lists a note the API holds,
# and a note added through the web client reaches the API.
check_web() {
  local log="$work/web.log" api web status=0
  (cd api && bin/rails runner 'Note.create!(title: "from the api")')
  # Each in its own process group, so that stopping it also stops what it started.
  (cd api && exec setsid bin/rails server -p 3988 >"$log" 2>&1) &
  api=$!
  (cd web && API_URL=http://127.0.0.1:3988 WEB_ADDR=127.0.0.1:8988 exec setsid mise exec -- go run . >>"$log" 2>&1) &
  web=$!
  for _ in $(seq 240); do
    curl -sf -o /dev/null http://127.0.0.1:3988/up && curl -sf -o /dev/null http://127.0.0.1:8988/ && break
    sleep 0.5
  done
  curl -sf http://127.0.0.1:8988/ | grep -q 'from the api' &&
    curl -sf -d title=from+the+web http://127.0.0.1:8988/notes | grep -q 'from the web' &&
    curl -sf http://127.0.0.1:3988/notes | grep -q 'from the web' || status=1
  kill -- -"$web" -"$api" 2>/dev/null || true
  wait "$web" "$api" 2>/dev/null || true
  [ "$status" = 0 ] || { echo "the web client did not work against the live API" >&2; cat "$log" >&2; }
  return "$status"
}

for database in ${DATABASES:-postgresql mysql}; do
  echo "=== $database"
  name=shop_${database}_$$ # unique, so an earlier run's databases do not collide
  web=() # one project also gets the web client
  [ "$database" = postgresql ] && web=(--web)
  vibedevbox init "$work/$name" --database "$database" "${web[@]}"
  names+=("$database:$name")
  cd "$work/$name"

  # init on what it created verifies it and changes nothing.
  before=$(find . -path ./.git -prune -o -print | LC_ALL=C sort | sha256sum)
  vibedevbox init . | grep -q 'Nothing to change'
  [ "$(find . -path ./.git -prune -o -print | LC_ALL=C sort | sha256sum)" = "$before" ]

  # A fresh repository with nothing committed, and nothing generated that should not be tracked.
  [ -d .git ] && ! git rev-parse -q --verify HEAD >/dev/null
  [ ! -e api/README.md ] && [ ! -e app/README.md ]

  # CI=true, as on GitHub: it changes what the specs refuse (coverage may not drop).
  (cd api && CI=true bin/checks)
  (cd app && CI=true tool/checks && flutter build linux --analyze-size)
  if [ -d web ]; then
    (cd web && tool/checks)
    check_web
  fi
  /src/test/e2e_sentinel_test.sh "$PWD" "$database" # a pre-existing database is refused and kept
  /src/test/e2e_concurrent_test.sh "$PWD" "$database" # two copies run script/e2e at once
  /src/test/e2e_interrupt_test.sh "$PWD" "$database" # INT and TERM drop only what the run created
  xvfb-run -a script/e2e
  script/appimage
  # The app must still be running when the timeout ends it (status 124).
  status=0
  APPIMAGE_EXTRACT_AND_RUN=1 timeout 8 xvfb-run -a "dist/$name-x86_64.AppImage" || status=$?
  [ "$status" = 124 ] || { echo "AppImage exited with status $status" >&2; exit 1; }

  # After logs, builds and packaging: no key, database, log or build output would be tracked.
  if git ls-files --others --exclude-standard |
    grep -E '\.(key|pem|sqlite3?|log|AppImage)$|(^|/)(tmp|log|build|dist|\.dart_tool|storage/.+\.db)/|(^|/)\.env'; then
    echo "these files should be ignored by git" >&2
    exit 1
  fi

  # script/dev stops only a database server that it started.
  vibedevbox-db stop "$database"
  check_dev "$database" "$name"
  if vibedevbox-db status "$database"; then
    echo "script/dev left the server it started running" >&2
    exit 1
  fi
  vibedevbox-db start "$database"
  check_dev "$database" "$name"
  vibedevbox-db status "$database"
done

# Concurrent generation of one name in two places: the databases are shared and neither run may
# drop them (decision 0032), so both runs may finish, and each finished run leaves its project.
for database in ${DATABASES:-postgresql mysql}; do
  name=race_${database}_$$
  mkdir -p "$work/race a" "$work/race b"
  names+=("$database:$name")
  vibedevbox new "$name" --dir "$work/race a" --database "$database" >"$work/race-a.log" 2>&1 &
  first=$!
  vibedevbox new "$name" --dir "$work/race b" --database "$database" >"$work/race-b.log" 2>&1 &
  second=$!
  winners=0
  wait "$first" && winners=$((winners + 1))
  wait "$second" && winners=$((winners + 1))
  projects=$(find "$work/race a" "$work/race b" -mindepth 1 -maxdepth 1 -name "$name" | wc -l)
  echo "race $database: $winners winner(s), $projects project(s)"
  [ "$winners" -ge 1 ]
  [ "$projects" = "$winners" ]
  for suffix in development test; do
    vibedevbox-db exists "$database" "${name}_$suffix"
  done
done

# The same name again, in another place: the existing databases are used, not refused, and stay.
for entry in "${names[@]}"; do
  mkdir -p "$work/again"
  vibedevbox new "${entry#*:}" --dir "$work/again" --database "${entry%%:*}"
  [ -d "$work/again/${entry#*:}/api" ]
  vibedevbox-db exists "${entry%%:*}" "${entry#*:}_development"
done
