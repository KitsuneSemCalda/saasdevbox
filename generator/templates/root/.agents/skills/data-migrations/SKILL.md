---
name: data-migrations
description: "Schema changes, backfills, renames, deletions, deprecations and moving data between systems. Use whenever existing data or an existing client could be affected."
---

# Data migrations

1. State what happens to the rows that exist now, and what is lost.
2. Expand, move, contract: add the new shape, write both or backfill, switch reads, remove the old one in a later change.
3. Backfills run in batches, can be restarted and are safe to run twice.
4. Large tables: check which locks the engine takes (PostgreSQL and MariaDB differ).
5. Test on data that looks like the real data, including nulls and duplicates, and test the way back. If there is none, say so.
6. Before removing something, show it is unused with a search or a measurement.

Deleting data, and anything irreversible on a shared environment, needs authorization first.

For changes that must coexist with existing clients or data, see [Parallel Change](https://martinfowler.com/bliki/ParallelChange.html) for the expand, migrate and contract approach. Check the actual database and deployment constraints before applying it.
