#!/usr/bin/env bash
# Runs inside the test image with the real servers (as a non-root user): a second
# database server is running on TCP and the environment points Rails at it, as
# PGHOST, DATABASE_URL and DB_HOST would on a developer's machine. The generator
# must still create and prepare its databases on the box's server, the one that
# `vibedevbox-db` claimed them on, and must not touch the other one.
set -u
fail=0
ok() { echo "ok   $*"; }
bad() { echo "FAIL $*"; fail=1; }

work=$(mktemp -d "${TMPDIR:-/tmp}/server env XXXXXX")
other=$work/other
mkdir -p "$other"
engines=()
cleanup() {
  for engine in "${engines[@]}"; do
    for suffix in development test; do vibedevbox-db drop "$engine" "${name}_$engine"_"$suffix" >/dev/null 2>&1 || true; done
  done
  pg_ctl -D "$other/pg" -m immediate stop >/dev/null 2>&1 || true
  mariadb-admin --no-defaults --socket="$other/my.sock" -u root shutdown >/dev/null 2>&1 || true
  rm -rf "$work"
}
trap cleanup EXIT
name=elsewhere_$$

for engine in ${DATABASES:-postgresql mysql}; do
  engines+=("$engine")
  project=${name}_$engine
  # The other server: reachable by TCP on the default port, trusting every local user.
  case $engine in
    postgresql)
      initdb -D "$other/pg" --auth=trust --encoding=UTF8 --locale=C.UTF-8 >/dev/null || exit 1
      pg_ctl -D "$other/pg" -l "$other/pg.log" -w -o "-k '$other' -c listen_addresses=127.0.0.1" start >/dev/null || exit 1
      elsewhere=(PGHOST=127.0.0.1 PGPORT=5432 PGUSER="$(id -un)" DATABASE_URL="postgres://127.0.0.1/elsewhere" TEST_DATABASE=elsewhere RAILS_ENV=test)
      other_has() { psql -h 127.0.0.1 -d postgres -tAc "select datname from pg_database where datname like '$project%'"; }
      box_has_notes() { psql -h "$HOME/.vibedevbox/run" -d "$1" -tAc "select to_regclass('public.notes')"; }
      stop_other() { pg_ctl -D "$other/pg" -m fast -w stop >/dev/null; }
      ;;
    mysql)
      mariadb-install-db --no-defaults --basedir=/usr --datadir="$other/my" \
        --auth-root-authentication-method=normal --skip-test-db >/dev/null || exit 1
      nohup mariadbd --no-defaults --datadir="$other/my" --socket="$other/my.sock" --bind-address=127.0.0.1 --port=3306 \
        --pid-file="$other/my.pid" >"$other/my.log" 2>&1 &
      for _ in $(seq 150); do mariadb-admin --no-defaults --socket="$other/my.sock" -u root ping >/dev/null 2>&1 && break; sleep 0.2; done
      elsewhere=(DB_HOST=127.0.0.1 DB_PASSWORD= MYSQL_HOST=127.0.0.1 MYSQL_TCP_PORT=3306 DATABASE_URL="trilogy://root@127.0.0.1/elsewhere" TEST_DATABASE=elsewhere RAILS_ENV=test)
      other_has() { mariadb --no-defaults --socket="$other/my.sock" -u root -N -e "select schema_name from information_schema.schemata where schema_name like '${project}%'"; }
      box_has_notes() { mariadb --no-defaults --socket="$HOME/.vibedevbox/run/mysql.sock" -u root -N -e "select table_name from information_schema.tables where table_schema='$1' and table_name='notes'"; }
      stop_other() { mariadb-admin --no-defaults --socket="$other/my.sock" -u root shutdown; }
      ;;
  esac

  env "${elsewhere[@]}" vibedevbox new "$project" --dir "$work" --database "$engine" >"$work/$engine.log" 2>&1
  status=$?
  [ "$status" = 0 ] && ok "$engine: generation succeeded with the environment pointing elsewhere" || { bad "$engine: generation failed ($status)"; tail -30 "$work/$engine.log"; }

  for suffix in development test; do
    db=${project}_$suffix
    vibedevbox-db exists "$engine" "$db" && ok "$engine: $db is on the box's server" || bad "$engine: $db is not on the box's server"
    [ "$(box_has_notes "$db")" = "notes" ] || [ "$(box_has_notes "$db")" = "public.notes" ] \
      && ok "$engine: $db was prepared there (notes table)" || bad "$engine: $db has no notes table on the box's server"
  done
  found=$(other_has)
  [ -z "$found" ] && ok "$engine: the other server got nothing from the project" || bad "$engine: the other server has: $found"
  stop_other
  rm -rf "$other"; mkdir -p "$other"
done
[ "$fail" = 0 ] && echo "all server environment tests passed"
exit "$fail"
