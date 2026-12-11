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
- Backups cannot be edited, so choose and write down one: short backup lifetime with a re-deletion step after every restore (a list of erased subjects, kept without their data), or per-person encryption keys destroyed on erasure.
- Sharing: when data is corrected or erased, tell the processors and others you shared it with so they do the same (LGPD art. 18 §6, unless impossible or disproportionate).
- A retention duty applies to a specific record and has its own start date. Do not apply one number to everything. Known duty: a business that provides an internet application keeps its access logs for 6 months, under secrecy and in a secure environment (Marco Civil art. 15, read on 2026-12-09); the same law bars a connection provider from keeping them (art. 14). Check the rest with a lawyer.
- Test that deleting one person leaves the others intact.

Deleting real data needs authorization.

For Brazilian requests, the [ANPD overview of data subject rights](https://www.gov.br/anpd/pt-br/assuntos/titular-de-dados/direito-dos-titulares) is a starting point for assessing access, correction and deletion. Check the current law and applicable exceptions with the responsible person; this overview does not establish duties in other jurisdictions.
