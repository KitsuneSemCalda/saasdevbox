# 0017: The loop reuses the host's Claude Code and Codex logins

Date: 2026-12-09. Status: **decided by the maintainer (option "host is the source"); implemented and tested with mock agents; one real Claude Code run (2026-12-09) used the host login through the loop, and the host file was left unchanged (its token was still valid). Codex accepted the host login and reached the API, which answered with the account's usage limit. A renewal written back by a real agent has not been observed yet.** Companion to [0011](0011-agent-environment.md).

## Context

The maintainer asked that a developer who already uses Claude Code or Codex on the host can run `clprompt` or `coprompt` (`saasdevbox loop`) in the box without logging in again, with account logins and API keys, without importing the host's skills, hooks, permissions, histories or unrelated credentials.

What was found before choosing (2026-12-09):

- **The box can read the host's files.** Distrobox mounts the host's home at its own path, and in the box `DISTROBOX_HOST_HOME` names it (`/home/kitsune` on the maintainer's box, whose `HOME` is `~/.local/share/saasdevbox/home`). Inspected with `podman inspect saasdevbox` and `distrobox enter saasdevbox -- printenv`.
- **Where each login lives on Linux.** Claude Code: `~/.claude/.credentials.json`, mode 0600, or under `CLAUDE_CONFIG_DIR` ([authentication docs](https://code.claude.com/docs/en/authentication)). Codex: `~/.codex/auth.json` under `CODEX_HOME`, or the OS keyring when `cli_auth_credentials_store` says so ([Codex auth docs](https://developers.openai.com/codex/auth)).
- **The Claude Code file holds more than the login.** On the maintainer's host it holds `claudeAiOauth` (the account login) and `mcpOAuth`, tokens for 27 MCP servers. Copying the file would hand those to the agent.
- **Refresh tokens are single use for both.** Claude Code's env-var reference says of `CLAUDE_CODE_OAUTH_REFRESH_TOKEN`: "A refresh token works once, because the exchange replaces it." Codex's source (`codex-rs/login/src/auth/manager.rs`) handles the server error `refresh_token_reused` with "your refresh token was already used. Please log out and sign in again." So a copy that renews breaks the other copy at its next renewal: copying a login into the box and leaving it there would, sooner or later, log the host out (or the box).
- **API keys.** Measured with invalid keys on the host: Claude Code 2.1.337 in `-p` mode uses `ANTHROPIC_API_KEY` (and `CLAUDE_CODE_OAUTH_TOKEN`); `codex exec` 0.174.0 uses `CODEX_API_KEY` and ignores `OPENAI_API_KEY` (it then sent no credential). Distrobox forwards the host's environment, so a key exported on the host is in the box's environment.
- **What the loop already did.** One login per agent in `~/.saasdevbox/login/AGENT` (from `saasdevbox loop login`), copied into each project's private agent home for a run and copied back only if the agent renewed it. ai-jail ran with `--private-home --no-agent-state --clean`, so the agent saw no host or box agent state and no inherited environment.
- **ai-memory and ai-jail.** Neither has an account login to reuse: the loop gives ai-memory a random token per project, and ai-jail has no credentials of its own. Nothing changes there.

## Choice

`saasdevbox loop --auth auto|host|box|key`, default `auto`, which takes the first that works in this order:

1. **host**: the host's login file, found through `DISTROBOX_HOST_HOME`. Only the agent's own login is used: the `claudeAiOauth` entry for Claude Code (never `mcpOAuth` or anything else in the file), the whole `auth.json` for Codex. A login whose refresh token has expired (`refreshTokenExpiresAt`, which Claude Code records) is skipped.
2. **box**: the box's own login, from `saasdevbox loop login AGENT`, as before.
3. **key**: `ANTHROPIC_API_KEY` for Claude Code; `CODEX_API_KEY`, or else `OPENAI_API_KEY` passed as `CODEX_API_KEY`, for Codex. The key reaches the jail by variable name (`ai-jail --env NAME`), not on a command line, and no login file is given in that case.

The host stays the only source of the login. Before a run the loop writes the agent's part into the project's private agent home. After the run, if the agent renewed it, the loop writes it back to the file it came from, keeping the rest of that file, its permissions, and replacing it atomically, **only if that file still holds the login the run started with**; if it changed meanwhile (the host's agent or another loop renewed first), it is left alone and the loop says so. Loops take a lock while reading and writing; agents on the host do not.

`Login: …` at the start of each run says which login was used.

## Alternatives

- **Long-lived credentials only** (`claude setup-token`, one year, no refresh; API keys). No writes to the host's files, but a Codex ChatGPT login would still need a second login in the box, and `setup-token` is one more step. Offered to the maintainer; not chosen.
- **The box's own login only, plus API keys.** What existed: safe, but every developer logs in twice. Not chosen; kept as the fallback.
- **Mount or link the host's `~/.claude` or `~/.codex` into the jail.** Rejected: it brings the host's settings, hooks, skills, history and, for Claude Code, the MCP tokens, which the request rules out.
- **Copy the host's login once.** Rejected: with single-use refresh tokens, the copy and the original break each other.

## Consequences

- The loop writes to the host's `~/.claude/.credentials.json` or `~/.codex/auth.json` when the agent renews a token. The file is replaced atomically with its own mode; a symbolic link is neither read nor written.
- If the host's agent renews at the same moment as a loop, one of the two ends up with a used refresh token and must log in again. The check before writing back narrows this window; it cannot close it, because the host's agents do not take the loop's lock.
- A host login kept in the OS keyring (Codex with `cli_auth_credentials_store = "keyring"`) or under a `CLAUDE_CONFIG_DIR` or `CODEX_HOME` other than the default is not found; `auto` falls back to the box's login or a key.
- With `auto`, an account login wins over an API key, so a key in the environment does not silently move a subscription user to API billing. `--auth key` chooses the key.
- Inside the jail the agent still sees only its own private home: the host's file is read and written by the loop, outside the jail.

## Verification

2026-12-09, `test/loop_test.sh` with the real ai-jail 3.7.1 and ai-memory 3.6.7 and mock agents, in the box image (privileged container like the box): 106 checks pass, 29 of them new. They cover the host login used first and announced; only `claudeAiOauth` reaching the agent (an MCP token in the same file does not); a renewal written back with the rest of the file and mode 0600 kept; a host login changed during the run left alone; an expired host login falling back to the box's; `--auth host` refusing it; Codex's whole `auth.json` used and written back; `OPENAI_API_KEY` reaching Codex as `CODEX_API_KEY` with no login file; `ANTHROPIC_API_KEY` reaching Claude; the host's credential file unreadable from inside the jail. With the "still the same login" check removed, 2 checks fail; with the whole host file passed instead of the entry, 1 fails.

Not yet run: an authenticated run of the real agents through the loop with a real host login (see the evidence below when it exists), a real token renewal, and the race with a host agent renewing at the same time.

## Revisit

If Claude Code or Codex change where or how they store logins, if either gets a supported way to share one login between machines, or if a write back is seen to log the host out.
