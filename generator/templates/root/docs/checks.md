# Checks and exceptions

## What blocks

Every check below blocks on any finding. A check that was skipped, could not start or could not update its data has **not passed**.

| Check | Command | Blocks on | Does not cover |
| --- | --- | --- | --- |
| Rails tests | `bin/rails test` | Failures and errors. It also succeeds with no tests, so CI first requires a test file | Anything untested |
| RuboCop | `bin/rubocop` | Any offense, including style | |
| Brakeman | `bin/brakeman --no-pager` | Any warning. The Rails wrapper adds `--ensure-latest`, so it also fails once a newer Brakeman exists: update the gem | Dynamic behavior |
| Ruby advisories | `bin/bundler-audit check --update` | Known advisories, or a failed update. Without `--update` an old local database can report no findings | Dart, native and system packages |
| Dart analyzer | `flutter analyze` | Errors, warnings and infos | Advisories |
| Flutter tests | `flutter test` | Failures, or no test files | |
| Secret scan | `gitleaks git` | Known secret patterns in commits | Uncommitted files and unknown patterns |

## Exceptions

Only for a confirmed false positive or a finding that cannot be fixed yet. Each one is the narrowest the tool allows (one line, one warning or one advisory, never a whole check), is reviewed by a person other than its author where possible, and records the reason, the reviewer and a date to look again, at most 90 days away:

| Tool | Where |
| --- | --- |
| RuboCop | `# rubocop:disable Cop/Name` on the line |
| Brakeman | `config/brakeman.ignore`, with a `note` |
| bundler-audit | `ignore:` in `api/config/bundler-audit.yml`, with a comment |
| Dart analyzer | `// ignore: rule_name` on the line |
| gitleaks | The finding's fingerprint in `.gitleaksignore`. If a real secret was committed, revoke it; ignoring or deleting it is not enough |

No tool enforces the review date: check the exceptions when updating dependencies.

When a service outage stops a check, rerun it later. Do not merge by removing or skipping it.
