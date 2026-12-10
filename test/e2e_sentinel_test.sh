#!/usr/bin/env bash
# Runs inside the test image, in a generated project (argument: its directory, and
# the database choice): script/e2e must refuse a database name that already exists
# on the real server and leave its data and the database in place.
set -u
project=$1 engine=$2
cd "$project" || exit 1
name=$(basename "$project")
suffix=cafe00000001
db=${name}_e2e_$suffix
tmp=$(mktemp -d); trap 'rm -rf "$tmp"; vibedevbox-db drop "$engine" "$db" >/dev/null 2>&1' EXIT
fail=0
rails() { (cd api && RAILS_ENV=test TEST_DATABASE=$db bin/rails runner "$1"); }

# Make script/e2e pick the name of the sentinel database.
mkdir "$tmp/bin"
printf '#!/bin/bash\necho " %s"\n' "$suffix" >"$tmp/bin/od"; chmod +x "$tmp/bin/od"

vibedevbox-db start "$engine" >/dev/null || exit 1
vibedevbox-db create "$engine" "$db" || exit 1
rails 'c = ActiveRecord::Base.connection; c.execute("create table sentinel (v integer)"); c.execute("insert into sentinel values (42)")' || exit 1

PATH=$tmp/bin:$PATH script/e2e >"$tmp/out" 2>&1
status=$?
[ "$status" = 1 ] && grep -q "already exists; not touching it" "$tmp/out" && echo "ok   $engine: script/e2e refused the existing database" || { echo "FAIL $engine: status $status"; cat "$tmp/out"; fail=1; }
vibedevbox-db exists "$engine" "$db" && echo "ok   $engine: the database is still there" || { echo "FAIL $engine: the database was dropped"; fail=1; }
value=$(rails 'puts ActiveRecord::Base.connection.select_value("select v from sentinel")' 2>&1)
[ "$value" = 42 ] && echo "ok   $engine: the sentinel row survived" || { echo "FAIL $engine: sentinel reads '$value'"; fail=1; }
exit "$fail"
