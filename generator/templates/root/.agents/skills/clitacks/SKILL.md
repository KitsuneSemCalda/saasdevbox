---
name: clitacks
description: "Find and use existing CLIs, generators, scripts and safe one-liners before writing code or doing repetitive work by hand."
---

# CLITacks

A tool that already does it is better than code written to do it.

1. Look at the project's scripts (`bin/`, `script/`, `tool/`) and what is installed.
2. Find the native command and relevant options: ask the tool itself (`--help`, `bin/rails generate --help`, `mix help`, `dart help`, `go help`). Consult `man <command>` and `tldr <command>` when available to discover capabilities and concise examples that could replace manual steps, scripts or a longer pipeline. Check the installed tool's help or manual before using an example; do not rely on a remembered flag or assume an example matches this version or environment.
3. If a manual, `tldr`, or a page is unavailable, use the tool's help and applicable project or official documentation; report the limitation when it matters. Do not install or fetch a tool or example merely to satisfy this step. Read what the command will do, and use a dry run (`--pretend`, `--dry-run`) when there is one.
4. Run the simplest tool that fits: generators, migrations, formatters, analyzers, code generation from a contract, `git`, the database's own inspection commands.
5. Read what it produced. Remove what the task does not need.
6. Write by hand only what the tool cannot do.
7. Verify the behavior, not just that the command succeeded.

Use a deterministic command whenever no judgment is needed: counting, searching, comparing, converting. Prefer an understandable one-liner when it is sufficient; verify its inputs, quoting, output and error behavior, especially with unusual filenames. Inspect commands and examples before execution, limit their scope, and never trade safety or readability for brevity. For destructive or external effects, follow the project's authorization rules and preview where possible.

Do not add a dependency or install a tool to avoid a few obvious lines; adding either needs authorization. Never run a script from an untrusted source because it automates something.

## Further reading

For shell quoting and expansion when using Bash, consult the [Bash manual](https://man7.org/linux/man-pages/man1/bash.1.html); compare it with the installed shell and version.
