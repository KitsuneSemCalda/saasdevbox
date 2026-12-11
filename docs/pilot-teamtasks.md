# Pilot report: team task tracker

Date: 2026-12-07. One run, by one agent (Claude Code), with the maintainer choosing the domain and answering questions. Code in a separate local repository (`~/Projects/teamtasks`, four commits, no remote). Synthetic data only.

## Task and criteria

Teams, tasks (title, status, assignee) and sign-in with Rails `has_secure_password` and session tokens; Linux client; PostgreSQL. Acceptance criteria were written before the code (`docs/requirements.md` in the pilot).

## Result

All seven criteria met locally: `bin/checks` passes (100% line and branch coverage), `tool/checks --docs` passes (230 of 230 lines), and `script/e2e` (sign in, create, move to done, sign out, read after an API restart, API unavailable) passed 6 times in a row after the test fixes below, with no new exceptions to any check.

## Measured

| What | Value |
| --- | --- |
| Generation | 44 s, 96 MB |
| First run of the checks on the untouched project | API 158 s, app 153 s |
| Elapsed from generation to the passing client and e2e | about 38 min of wall time, which also included watching and fixing this repository's CI; not a development time measurement |
| Size after | about 735 lines of application code, 870 of tests |
| Dependencies | `bcrypt` 3.1.22 added (the maintainer approved it), `mocktail` removed (unused) |
| Model usage | Not available |
| Human review time | None spent yet |

## What the checks caught

| Finding | Check | Worth it? |
| --- | --- | --- |
| Unused eager load | Bullet | Yes |
| Case-insensitive uniqueness without a `lower(email)` index; foreign keys without `on_delete` | database_consistency, active_record_doctor | Yes |
| Unused dev dependency | dependency_validator | Yes, small |
| A branch that could not run | coverage | Small |
| Multiple expectations, too many `let`s, FeatureEnvy, an instance variable assumption | RuboCop RSpec, Reek | Style; changed the code's shape, found no defect |
| Callbacks, `update` and `destroy` reported as dead | Debride | **No: template defect.** Fixed in the generator |
| Methods of Rails' token authentication mixin reported as unreachable actions | Traceroute | No: false positive, avoided by not including the mixin |

## Failures and friction

- **Template defect:** the dead code step ran Debride without `--rails` and whitelisted only `index` and `create`, so any real app with a `before_action` or an `update` failed. Fixed with a test; on a generated project, callbacks and REST actions are no longer reported and an unused method still is.
- **Replacing the example is manual:** besides code and tests, `analysis_options.yaml` (import rules), `mutation-test.xml`, `script/e2e` (seeds), goldens, `README.md` and `AGENTS.md` name the notes example. Nothing lists these places.
- Running `rake rswag:specs:swaggerize` by hand fails on coverage unless `MIN_COVERAGE=0`.
- The e2e test was unreliable at first: on the real Linux embedder, typing into two fields without a settled frame sometimes sent an empty password, and a tap right after a dropdown choice missed. Both were fixed in the test.
- The box installed on this machine was older than the repository, so the repository's `box/bin` was put first on `PATH`. There is no check that tells a user their box is outdated.

## Not done

No comparison with a native or dev-container setup using the same task, so nothing here says the tool is faster or better. No mutation tests, no CI run of the pilot, no security review beyond the specs, no use by a person. Known gaps of the pilot itself: no sign-in rate limit, pagination, TLS, sign-up or roles.

## Next priorities

1. Ship the Debride fix.
2. List, in the generated README, the places to change when replacing the example.
3. Tell the user when the installed box is older than the repository.
4. If a comparison matters, repeat the same task and criteria in a plain Rails and Flutter setup.
