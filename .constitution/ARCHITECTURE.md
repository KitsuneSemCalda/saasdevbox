# Architecture

Recorded by `vibedevbox init` from the developer's answers; the code is the authority. Update it when the structure changes.

Kind of project: the VibeDevBox tool itself (Bash, Ruby, a Containerfile).

Main parts:

- `box/`: the Arch box. `vibedevbox-host` (host side) builds the image from `box/Containerfile` and creates the Distrobox; `box/bin/` holds the commands that run inside it, among them `vibedevbox-loop`.
- `generator/`: Ruby. `bin/vibedevbox` runs `init` (create, set up, migrate, update, verify) from `lib/` and `templates/`. The templates are the generated project's files, including its skill library.
- `test/`: Ruby and shell tests. `generator_test.rb` and `links_test.rb` run anywhere with Ruby; the shell tests need Podman or the box.
- `docs/`: guide, numbered decisions, evidence and the task list. The guide summarizes; decisions and evidence are the record.

Must not change without a decision record: the commands' names and exit codes, what the loop's jail may see, and the rule that `init` never replaces a file.

Record significant decisions in `docs/decisions/` (the project's own), with an alternative considered and when to revisit.
