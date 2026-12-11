# 0005: CI as a graph of small jobs, and a tag-driven release

Status: implemented 2026-12-06; first measurement below.

## Context

The first CI was one serial job: secret scan, shell tests, the box build, then both databases one after the other. It took 17 to 22 minutes, ran twice for a commit that had a pull request (once for the push, once for the pull request), had no `concurrency`, and gave one result for unrelated causes. The `omarchy-plugin-marketplace` workflows are the reference: one workflow per concern, small jobs with short timeouts, `needs:` graphs, a cancelling `concurrency` group, pinned actions and per-job permissions.

## Decision

- `ci.yml` runs on pull requests and on pushes to `master` only. Jobs: `secret scan`, `shell script tests`, `conventional commits` (pull requests), and `pilot (postgresql)` and `pilot (mysql)` in parallel, each building the box image itself. A final job named `ci` depends on all of them and fails if any failed or was cancelled; a skipped job counts as passed. The ruleset keeps requiring `ci` and `conventional commits`.
- `release.yml` reacts to a `vX.Y.Z` tag: `gate` (annotated tag, commit on `master`, `ci` green on that exact commit) then `package` (`git archive` of `box/`, `generator/` and the top-level files, with a checksum) then `publish` (GitHub Release). No image is built or published. Creating the tag stays a person's decision.
- There is no CD job: nothing is deployed.

## Alternatives considered

- Keep one job and add caching: the box image is about 9 GB and cannot be cached or shared without publishing it, which decision 0001 rules out.
- Run the pilot only when code paths change, or only on `master`: faster pull requests, but a defect could reach `master`. The maintainer chose to run it on every pull request.
- Require each job in the ruleset: renaming a job would break the gate, and a skipped job would stay pending.

## Consequences

- Measured on its own pull request (run 47704599161, one sample): wall time 17.5 min. `secret scan` 12 s, `shell script tests` 49 s, `conventional commits` 5 s, `ci` 2 s; `pilot (postgresql)` 11 min 28 s (build 314 s, generate and check 364 s) and `pilot (mysql)` 17 min 22 s (build 476 s, generate and check 560 s). The two legs ran the same steps and the MariaDB leg was about 1.5 times slower in both, so most of the gap looks like the runner, not the database, but one sample cannot tell. Compared with the single job (17 to 22 minutes), the **wall time did not improve in this sample**, because the slower leg alone took as long as both databases did in sequence before, and runner minutes rose from about 18 to about 29 because each leg builds the image. What improved is isolation and feedback: the cheap checks report in under a minute, and a failure names its job. The image build (5 to 8 minutes) is the cost left to attack.
- A buildx layer cache in the Actions cache was tried and removed. With all 12 layers served from the cache (run 47709572152) the build step took 349 s (PostgreSQL) and 200 s (MariaDB), against 314 s and 476 s without it; the cold run took 631 s and 882 s. Importing the cached layers and loading the roughly 9 GB image into Docker costs about as much as rebuilding it, so the cache does not pay for the two extra actions and the cache quota. One sample each; the whole run took 15.5 min, but the same pilot step varied from 364 s to 560 s between legs and runs, which is as large as the effect. A cheaper box (fewer or smaller layers) is the lever that is left, not caching.
- A change to the `ci` job name or to the `needs` list changes what the gate checks; keep the ruleset in step.
- The release workflow first ran on 2026-12-07 in a disposable private copy of the repository (see `Docs/todo.md`); it has not run in this repository.

## Revisit when

A change set that cannot affect the box or generator (documentation only) pays too much for the pilot; the image can be shared between legs without publishing it; or the repository has something to deploy.
