# 0032: Creation reuses databases that already exist

Date: 2026-12-11. Requested by the maintainer after `vibedevbox init twitterclone` stopped on `database "twitterclone_development" already exists`, left by an earlier project of the same name whose folder had been removed.

## Context

Databases outlive project directories: they live in the box's server, not in the project. Creation used to claim a project's two databases (`NAME_development`, `NAME_test`) by creating them and refused to go on when either existed, so that data the run did not create was never adopted, even by a concurrent run. The cost showed up in ordinary use: after removing a generated project, or when two projects used one name in different folders, the next `init` of that name stopped and the developer had to drop the databases by hand.

## Choice

- If a database already exists, `init` uses it as it is and says so. The generator changes nothing in it except what `rails db:prepare` does to any database: load or migrate the schema.
- If `rails db:prepare` fails on a reused database, `init` drops the reused databases of that name, creates them again, now claimed by this run, and tries `db:prepare` once more. The maintainer chose this over asking the developer to drop them by hand: an unusable database is replaced, and its data is lost. If the second try fails, the run fails and removes what it created, including the new databases.
- Only a database the run creates is claimed, with the ownership token that creation has always recorded. Cleanup after a failure or an interrupt drops only the claimed ones, so a reused database that was usable is never dropped.
- The destination directory is still refused when it exists and is not empty.

## Consequences

- Making a project again under the same name finds its old data in the development database, and its `db:prepare` migrates it. A project of another kind under the same name finds tables it may not expect, `db:prepare` fails on them, and the databases are dropped and created again, so that data is gone. The data of a project that works is kept; that of one that does not is not.
- Two runs of one name at once share the databases instead of one of them failing. Each drops nothing the other created while both succeed; if one fails after the other created a database, the failing one leaves it (it holds no token of its own).
- The safeguard against adopting someone else's data is gone by choice: the developer's name for a project is trusted to mean the same data.

## Alternatives

- Keep refusing, and print the `drop` command. Rejected by the maintainer: it makes the common case, recreating a project, a manual step.
- Reuse only when the development database is empty. Not chosen: it would still stop the recreation of a project that had data.

## When to revisit

If a developer loses or mixes data through a reused database, or if the box starts to host databases for people who do not own the project names.

## Amendment: one creation of a name at a time

Found by the pilot on `master` (2026-12-12): two creations of one name ran together, the second reused the databases the first was still preparing, its `db:prepare` failed on that race, and the recreation dropped the databases under the first run. One finished and its databases were gone.

A creation now takes a lock per database and name (`flock` on a file in the temporary directory, released with the process) before it touches the databases. A second creation of the same name prints that it is waiting, then finds the databases ready and reuses them. Creations of different names do not wait for each other.
