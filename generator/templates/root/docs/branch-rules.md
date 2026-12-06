# Branch rules (GitHub)

The workflow in `.github/workflows/ci.yml` reports a result. It does not block anything until the repository is configured to require it.

1. Push the project and let the `ci` check run successfully once.
2. In the repository, open Settings → Rules → Rulesets → New branch ruleset and target the default branch.
3. Require a pull request, block force pushes and deletion, and require the status check `ci` with branches up to date.
4. Verify the gate: open a pull request with a deliberately failing test and confirm that it cannot be merged. Check who is allowed to bypass the ruleset.

Required checks and rulesets may depend on your GitHub plan and repository visibility.
