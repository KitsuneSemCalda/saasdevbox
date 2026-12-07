# Branch rules (GitHub)

The workflow in `.github/workflows/ci.yml` reports a result. It does not block anything until the repository is configured to require it.

1. Push the project and let the `ci` check run successfully once.
2. In the repository, open Settings → Rules → Rulesets → New branch ruleset and target the default branch.
3. Require a pull request, block force pushes and deletion, and require the status check `ci` with branches up to date.
4. Verify the gate: open a pull request with a deliberately failing test and confirm that it cannot be merged. Check who is allowed to bypass the ruleset.

Things that went wrong when this was set up for the box repository that generated this project:

- The workflow file must exist on the branch a pull request targets. A pull request into a branch without it shows no checks and stays blocked, which looks like a working gate but proves nothing.
- Require the job's `name` (`ci`), not the workflow's.
- A ruleset lets the repository administrator bypass it by default. Set the bypass to pull requests only, or remove it, or you will not be blocked yourself.
- Check the gate with a draft pull request that has a failing check, and read its merge state (`gh pr view N --json mergeStateStatus`, expect `BLOCKED`). Do not try to merge it. Close it and delete its branch afterwards.
- A ruleset can be kept in the repository as JSON and applied with `gh api -X PUT repos/OWNER/REPO/rulesets/ID --input ruleset.json`.

This was tried on 2026-12-07 on a generated project in a disposable public repository, using this repository's ruleset JSON (`.github/rulesets/master.json`): after `ci` had passed once on `master`, a direct push to `master` was rejected (GH013), and a draft pull request with a deliberately failing spec showed `BLOCKED` while its `ci` run failed. A passing pull request was not merged to see it unblock, and the bypass for the administrator was not tried. Rulesets depend on your GitHub plan and repository visibility: in a private repository of a free personal account, creating one failed with "Upgrade to GitHub Pro or make this repository public to enable this feature" (HTTP 403).
