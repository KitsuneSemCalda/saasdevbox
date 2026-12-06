# 0005: CI as a graph of small jobs, and a tag-driven release

Status: implemented 2026-12-06 on a branch; not yet measured on GitHub. Update this record with the run times once it has run.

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

- Wall time is the box build (about 5.5 minutes) plus the slower database leg, instead of the sum of both. The pilot still builds the image twice, once per leg, so total runner minutes go up. Not measured yet.
- A change to the `ci` job name or to the `needs` list changes what the gate checks; keep the ruleset in step.
- The release workflow has never run; the first tag will be its first test.

## Revisit when

A change set that cannot affect the box or generator (documentation only) pays too much for the pilot; the image can be shared between legs without publishing it; or the repository has something to deploy.
