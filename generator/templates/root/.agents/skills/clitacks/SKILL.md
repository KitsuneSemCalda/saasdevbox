---
name: clitacks
description: "Use existing CLIs, generators and scripts before writing code or doing work by hand. Use before creating files, migrations, models, components, clients or reports, and before any repetitive or mechanical step."
---

# CLITacks

A tool that already does it is better than code written to do it.

1. Look at the project's scripts (`bin/`, `script/`, `tool/`) and what is installed.
2. Find the native command: ask the tool itself (`--help`, `bin/rails generate --help`, `mix help`, `dart help`, `go help`). Do not rely on a remembered flag.
3. Read what it will do, and check its documentation when the help is not enough. Use a dry run (`--pretend`, `--dry-run`) when there is one.
4. Run the simplest tool that fits: generators, migrations, formatters, analyzers, code generation from a contract, `git`, the database's own inspection commands.
5. Read what it produced. Remove what the task does not need.
6. Write by hand only what the tool cannot do.
7. Verify the behavior, not just that the command succeeded.

Use a deterministic command whenever no judgment is needed: counting, searching, comparing, converting.

Do not add a dependency or install a tool to avoid a few obvious lines; adding either needs authorization. Never run a script from an untrusted source because it automates something.
