#!/usr/bin/env bash
# Runs in the box image with the real servers: a database that was dropped and
# replaced since it was claimed must not be dropped by the token of the first one.
set -u
helper=$(cd "$(dirname "$0")/.." && pwd)/box/bin/saasdevbox-db
fail=0
expect() { local desc=$1; shift; if "$@"; then echo "ok   $desc"; else echo "FAIL $desc"; fail=1; fi; }
for engine in ${DATABASES:-postgresql mysql}; do
  db=owner_${engine}_$$
  "$helper" start "$engine" >/dev/null || { echo "FAIL $engine did not start"; fail=1; continue; }
  expect "$engine: create with a token" "$helper" create "$engine" "$db" tokena
  expect "$engine: a second create is refused" bash -c "! '$helper' create '$engine' '$db' tokenb 2>/dev/null"
  expect "$engine: a wrong token leaves it (exit 3)" bash -c "'$helper' drop '$engine' '$db' wrong 2>/dev/null; [ \$? = 3 ]"
  expect "$engine: ... and it still exists" "$helper" exists "$engine" "$db"
  # Someone else deletes it and creates their own, without our token.
  "$helper" drop "$engine" "$db"; "$helper" create "$engine" "$db"
  expect "$engine: a replacement survives the first token" bash -c "'$helper' drop '$engine' '$db' tokena 2>/dev/null; [ \$? = 3 ]"
  expect "$engine: ... and still exists" "$helper" exists "$engine" "$db"
  "$helper" drop "$engine" "$db"; "$helper" create "$engine" "$db" tokenc
  expect "$engine: the right token drops it" "$helper" drop "$engine" "$db" tokenc
  expect "$engine: ... and it is gone" bash -c "! '$helper' exists '$engine' '$db'"
  expect "$engine: dropping one that is gone with a token is refused, not an error cascade" bash -c "'$helper' drop '$engine' '$db' tokenc 2>/dev/null; [ \$? = 3 ]"
  expect "$engine: dropping without a token still works" bash -c "'$helper' create '$engine' '$db' && '$helper' drop '$engine' '$db'"
done
[ "$fail" = 0 ] && echo "all database tests passed"
exit "$fail"
