---
name: data-lifecycle
description: "Retention, deletion, account closure, anonymization, backups and data subject requests (access, correction, export, erasure)."
---

# Data lifecycle

- For each category: why it is kept, for how long, and what happens at the end. The period is a person's decision; do not invent one.
- Deletion must reach the copies: related tables, files, caches, search indexes, logs, processors. Say what remains in backups and for how long.
- A legal duty to keep something is an exception to record, not a reason to keep everything.
- Soft delete is not erasure. Removing names is not anonymization when the rows still lead to a person.
- Requests: verify who is asking without collecting more than needed, act only on that person's data, record the request and the answer. Deadlines depend on the law; see the `personal-data` references.
- Test that deleting one person leaves the others intact.

Deleting real data needs authorization.
