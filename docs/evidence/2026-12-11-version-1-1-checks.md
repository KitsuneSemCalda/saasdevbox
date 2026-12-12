# Checks for version 1.1 (2026-12-11)

What was run for [v1.1.0](https://github.com/KitsuneSemCalda/vibedevbox/releases/tag/v1.1.0) and the fixes after it, on the maintainer's machine (Arch, Podman 6.2.1, Distrobox 1.8.2.5, a new box with an empty home), and on GitHub. Limits are stated with each item.

## v1.1.0

- **CI on GitHub.** PR #11, head `1ab19c5`: secret scan, conventional commits, shell script tests, and the pilots on PostgreSQL (18 min 10 s) and MariaDB (21 min 16 s); the `master` run on the merge commit `8d0c356` passed, and the `Release` workflow (gate, package, publish) passed for the tag.
- **Agents in the image.** After `vibedevbox-host update` from the repository: `claude`, `codex`, `ai-jail` and `ai-memory` answered `--version` with the pinned versions (2.1.332, 0.172.0, 3.7.1, 3.6.7), and with an empty `HOME` and a clean environment `mise which` found them in `/usr/local/share/mise`. Not run: a loop with the real agents (it uses the maintainer's login).
- **Doom Emacs in `setup`.** The unit tests (`test/host_test.sh`, 84 checks, stub Podman and Distrobox) cover the install, `--no-emacs`, `emacs=false`, an existing Doom and a failing install. The real `vibedevbox-emacs-setup` was run by hand in the new home (it finished); `setup` itself ran it only through the stubs.
- **`init --no-form`.** `generator_test` (two tests) and one run by hand in a temporary directory: only the framework was written, with a Git repository. Not run: the loop on a project made that way.

## Defects found by using the box, and fixed

- **`init --web` removed the project** in a box whose `PATH` holds the host's mise shims: `command -v tailwindcss` found a shim with no version, `tool/build` skipped `mise exec`, and the shim failed with its error hidden. Reproduced by running `tool/build` by hand; fixed (the build always goes through mise), with a test that fails on the old script. A real `init --web` afterwards created `api/`, `app/` and `web/`.
- **The stack form dropped `--web` and `--windows`.** Gum splits `--selected` at commas and the labels of those two options had them. Measured with Gum 2.0.2 in tmux: a label with a comma preselects nothing, the same label without it does. The labels were changed; a label with a comma now raises; a test runs the form with a fake `gum` and checks every preselected label against the options; the real form with only Enter pressed returned `web: true, windows: true`.
- **`init` stopped half way** on a repository that had a skill with the name of a library skill (the same link was planned twice, then `File exists`). Fixed, with a test.
- **`setup` on an empty home left `~/.config` owned by the container's root**, so the login profile could not create `~/.config/vibedevbox`. Fixed in `setup`; the existing home was repaired with `podman unshare chown`.
- **`vibedevbox --version` printed `0.1.0`** since the first commit. It prints `1.1.0` now, and the release gate refuses a tag that does not match the constant.

## Changes in v1.1.1

- **Existing databases are reused, and replaced when `db:prepare` cannot use them** ([decision 0032](../decisions/0032-reuse-existing-databases.md)). Covered by `generator_test` with stub tools (reuse after a failure keeps the database; a full creation over existing databases; recreation after a failed `db:prepare`; one retry only; two concurrent runs of one name). **Run against the real PostgreSQL of the box afterwards:** a leftover `reusetest_development` with a `notes` table of another shape and one row. `init` said it was reusing both databases, `db:prepare` failed on it, both were dropped and created again, and the creation ended as a complete generated project. Both databases were dropped, although only the development one was unusable: the recreation covers every reused database of that name.

## Not done

- `test/loop_test.sh` and the pilot were not run on the maintainer's machine for these changes; the pilot runs in CI.
- The checksum of the `v1.1.0` archive was not downloaded and compared (it was for `v1.0.0`).
