# VibeDevBox rename and the single init: what was run

Date: 2026-12-10. Code: branch `dev`, commits `adf4da0` to `1136550`. Decisions: [0024](../decisions/0024-vibedevbox-rename.md), [0025](../decisions/0025-one-init-command.md), [0026](../decisions/0026-migrating-agent-projects.md).

Machine: one laptop, Intel Core i5-1135G7 (8 threads), Arch-based host (Omarchy), Podman 6.2.1, Distrobox 1.8.2.5. In the image: Ruby 4.0.10, Gum 2.0.2, Git 2.56.1. The existing SaaSDevBox installation on this machine (box `saasdevbox`, home `~/.local/share/saasdevbox/home`) was **not touched**: the new image was built as `localhost/vibedevbox`, a name nothing used, and every test ran in throwaway containers.

## Baseline before the change

Commit `c925fba`: `ruby test/generator_test.rb` 53 runs, 0 failures; `test/host_test.sh`, `image_scan_test.sh`, `android_test.sh`, `ios_test.sh`, `xcross_test.sh`, `dev_test.sh`, `e2e_test.sh` all exit 0 on the host. (`skills_test.sh`, `defects_test.sh` and `loop_test.sh` need the box image and are not host tests.)

## Tested on the host (stubs for Rails, Flutter, the database helper and Podman; real Git and files)

| Check | Result |
| --- | --- |
| `ruby test/generator_test.rb` | **67 runs, 1,500 assertions, 0 failures** |
| `test/host_test.sh` | exit 0; includes 7 new checks: legacy box, home and settings used; `update` rebuilds the legacy box on its own home; `doctor` reports it; nothing in the legacy home or settings changed; the new names once both new directories exist; the old `saasdevbox-host` runs the new one; host `init` passes its arguments into the box |
| The other host suites listed above | exit 0 |

Defects introduced on purpose, one at a time, each reverted after: configuration written in plan order; changes without consent; removal of a directory that existed before; a dry run that writes; no decision for an empty repository; recovery ignoring the approved configuration; a lost conflict pattern; reading through a link out of the repository; writing through a link out of the repository. **All nine made a test fail.** The recovery one passed at first: the test did not regenerate the only file that renders the approved agents; the test was strengthened. Separately, two cancellation tests were found passing for the wrong reason (the stub Gum could not match a header with a space and failed, which init treats as Esc); they now check that the named question was asked.

## Tested in the box image

`podman build -t localhost/vibedevbox:latest -f box/Containerfile .`, then `test/Containerfile` on top. The first build **failed**: `.containerignore` did not let `box/legacy/` into the build context (fixed in `5a7d3f6`). Then:

- **Old command names.** 14 links `saasdevbox*` in `/usr/local/bin`; `saasdevbox-db status postgresql` and `saasdevbox --version` ran the new commands and printed the notice on stderr.
- **Data of an older home.** In a fresh container: PostgreSQL started with its data in `~/.saasdevbox` (as an older box home has it), database `olddata` created and a value 42 written, server stopped. Then a login Bash and a login Fish both set `VIBEDEVBOX_STATE` to `~/.saasdevbox`; `vibedevbox-db` started without the variable at all found `olddata`, and the value read back was 42; no `~/.vibedevbox` was created beside it. The loop's rule was checked by evaluating the same Ruby expression, **not** by running the loop in an older home.
- **init in the image.** On a repository with only `AGENTS.md`: `--dry-run` printed "Migration" and its plan; `--no-input` applied it; a second run printed "Verification" and "Nothing to change".
- **`test/loop_test.sh`** (privileged container, real ai-jail and ai-memory, mock agents): **207 checks, all passed.** New in it: a repository migrated by the real `vibedevbox init` (its own `AGENTS.md` and a Claude skill, which init linked under `.agents/skills/`) runs the loop, which commits on its branch; after renaming its configuration to `.saasdevbox.yml` the loop still runs and says it read the old name; research runs on the migrated repository.
- **`test/shell_test.sh`** first run (inside the pilot): **2 failures**. The profile kept an inherited `VIBEDEVBOX_STATE`, so a login shell with another `HOME` used the first home's state directory and tmux socket. Fixed in `1136550` (always from the shell's own `HOME`); new checks for Bash, Fish and an older home. Rerun on the rebuilt image: all passed.
- **`test/pilot.sh`** (both databases, creation through `vibedevbox init PATH`, a second `init` on the result expected to change nothing, the web client against the live API, the concurrent-creation race through the old `new`): **not recorded.** No run of the pilot for this change was written down, so it counts as not run.

## Host logins, gh and gh-cleaner

Checked on 2026-12-10, for [decision 0027](../decisions/0027-host-git-logins.md), after the change was committed:

- **`test/host_test.sh`** on the host, with a fake home: all passed. It checks that `setup` maps the host's `.ssh`, `.config/gh`, `.config/git` and `.netrc` read-only into the box home and does not cover a `.netrc` the box home already has.
- **In the locally built `vibedevbox` image** (its source revision was not recorded): `gh --version` printed 2.106.0, `ssh -V` printed OpenSSH 10.6p2, and `gh-cleaner` is at `/usr/local/bin/gh-cleaner`.
- **Not run:** a box created with real host logins, `git` over SSH or `gh` against GitHub from the box, and `gh-cleaner` against an account. This record does not show how the limits listed in the decision were established.

## The Arch package

`makepkg --nodeps` on a copy of `packaging/arch/PKGBUILD` whose source is this repository's `dev` branch (`git+file://`), in a temporary directory, not installed: built `vibedevbox-git-0.r145.1136550-1`. It contains `/usr/bin/vibedevbox-host`, `/usr/bin/saasdevbox-host`, `box/doom/` and `box/legacy/`, and declares `provides`, `conflicts` and `replaces = saasdevbox-git`. Unpacked, the 247 files the host script hashes for its source id are present, `vibedevbox-host --help` runs, and `saasdevbox-host --help` runs it with the notice.

## Not run, or not shown

- `test/init_projects_test.sh` (public repositories cJSON and google/uuid): not rerun; it needs the clones.
- `test/defects_test.sh` and `test/skills_test.sh`: not rerun; their changes are the rename only.
- Installing the Arch package with pacman (and its replacement of `saasdevbox-git`): not done, to leave this machine's installation alone. The `box/doom/` omission was found by reading, not by a failed install.
- A real host `update` of an existing SaaSDevBox box, and the manual move in decision 0024: not done, by design (the maintainer's installation was left alone). The legacy host behavior is tested with stubs only.
- Migration of real third-party repositories with large agent setups; the recall of the conflict patterns; a research run asked to propose a migration.
- A person using `init` interactively: the Gum paths were driven by stubs, and by the real Gum only in earlier evidence for the product questions.
- CI on GitHub: nothing was pushed.
