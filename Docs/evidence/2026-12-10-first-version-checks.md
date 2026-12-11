# Checks before the first version

Date: 2026-12-10 (host time, UTC−3; the runs ended at 2026-12-11 UTC). Requested by the maintainer to close the task list for a first version. Host: the maintainer's x86_64 Arch machine; box and test images rebuilt from the commits named below.

## On GitHub

Run [48689427837](https://github.com/KitsuneSemCalda/vibedevbox/actions/runs/48689427837) on PR #9, commit `c23daa7`: **all six jobs passed**. Pilot PostgreSQL 19 min 18 s, MariaDB 15 min 24 s, shell script tests 60 s, secret scan 11 s, commit subjects 12 s. The run before it (`48685347912`, on `1593f9e`) failed both pilots on `test/shell_test.sh` (below). One run per leg; disk use was not recorded.

## In the box image

- **`test/pilot.sh`** at `3938cc4`, both databases, creation through `vibedevbox init`, the web client on PostgreSQL: **passed** in 70 min (generator tests 67 runs; database, server-environment and `script/dev` tests; API, app and web checks; the web client against the live API; concurrent, interrupted and sentinel `script/e2e` runs; the concurrent-creation race, whose loser printed "database exists" as expected).
  - A first attempt failed in `test/shell_test.sh`: "git reads the host's settings". The test was wrong: `git config --global KEY` does not follow `[include]` (Git turns includes off when a file is named), while a commit reads every scope and did get the host's settings. Fixed in `753fd88`. Two later attempts were stopped: one ran out of space because its home was on a 7.7 GB tmpfs, the other read a template edited while it ran.
- **`test/loop_web_test.sh`** (new) at `80e8d78`: a project generated with `--web`, then the loop in `web/` with a mock agent and the **real** `web/tool/checks` in the checks' jail: **passed**. With no change, every web step passed in the jail (golangci-lint, deadcode, tests with headless Chromium and axe-core, 100% coverage, govulncheck, go-licenses); with a misformatted change, the checks failed and nothing was committed. It found two defects, fixed in `afd90d0`: mise refused the clone's `mise.toml` as untrusted, so the jail silently got none of the pinned tools; and mise's Go was mapped without its root, so it had no `GOROOT`, standard library or `go.env`.
- **`test/loop_test.sh`** after that fix: all passed.
- **`test/skills_test.sh`** with Claude Code 2.1.332 and Codex 0.172.0 installed in a throwaway volume, no login: **all passed**; both agents list every project skill, `system-docs` included, and the three subagents.

## On the host

`ruby test/generator_test.rb` (67 runs, 1744 assertions), `test/host_test.sh` and `ruby test/links_test.rb` (206 files): passed.

## Not run

- The repository's own CI on the commits after `c23daa7`.
- The generated project's workflow with `--web` or `--windows` on GitHub.
- Anything with a real agent login: the loop and research ran only with mock agents here.
- `test/defects_test.sh` and `test/init_projects_test.sh`.
