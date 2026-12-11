# 0011: Agents installed by mise, run unattended only inside ai-jail

Date: 2026-12-08. Decided by the maintainer.

## Context

The maintainer wants Claude Code and Codex in the box, with shared memory and unattended runs. [The ai-jail evidence](../evidence/2026-12-08-ai-jail.md) shows that ai-jail bounds accidents, not hostile code.

## Choice

- `saasdevbox-agents-setup` is one `mise use -g` of pinned versions of Claude Code, Codex, ai-jail and ai-memory (the last two through mise's `github:` backend). The image did not have them when this was decided; [0031](0031-agents-in-the-image.md) put them there.
- `saasdevbox loop` runs an agent without permission prompts inside ai-jail, on a clone of one subsystem. The checks run in a second jail. Commits are made outside, and nothing is pushed.
- The loop asks `mise which` from the home directory, so a project's `mise.toml` does not choose the binary.

## Alternative

A script of our own downloading each release against a checksum kept here. It was written first and dropped before release: it duplicated mise, which the box already has.

## Consequences

- Checksum and provenance verification is whatever mise does for each backend; the repository holds no checksum for these four.
- The agents are on `PATH` in Fish, so they can also be started outside the jail, with their own permission prompts.
- One loop per project at a time (`flock`). Different projects can run together and share one login: a run writes the credential back only when the agent renewed it. Two runs renewing at once still race, and the last one wins.
- A loop killed with `SIGKILL` releases its lock, but its memory server can survive and hold the port; the next run then says the port is taken.
- Claude Code is proprietary and both agents need the user's own account; installing is accepting those terms.

## Verification

2026-12-08, one host, container privileged like the box: mise installed the four pinned releases; `test/loop_test.sh` passed with the real ai-jail and ai-memory and mock agents; offline, the real Claude Code and Codex started through the loop and failed only for lack of network. That last run found that Codex refused the command line (ai-memory appends its flag after `--`), which is fixed and covered by the mock. Not tried: a real Distrobox box, an authenticated run of either agent, and a run on `app/` with Flutter.

## Revisit

If a release must be pinned by checksum (a `mise.lock`), or if ai-jail is expected to contain hostile code.
