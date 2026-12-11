# 0020: Agents in the loop ask the developer through Gum

Date: 2026-12-09. Status: **implemented; tested with mock agents and a stub Gum, and with the real Claude Code and the real Gum. The real Codex reached the API with the host's login but hit the account's usage limit, so its question round is not validated yet.** Requested by the maintainer.

## Context

`saasdevbox loop` ran agents "without anyone to answer questions": an agent that needed a decision could only stop with `needs_authorization` (exit 3), losing the run's momentum. The maintainer asked that Claude Code and Codex ask structured questions that the developer answers in Gum, with enough context for an informed decision (why, alternatives, trade-offs, a justified recommendation, evidence, uncertainty), scaled to the stakes; single, multiple, confirm and free-text answers, with custom answers; answers returned and the run resumed with the same objective, clone and memory; significant decisions recorded; clarification kept apart from authorization; Gum run by the trusted runner outside the sandbox, questions treated as data; safe handling of cancellation, denial, limits and non-interactive use.

What existed: both agents already return a structured status validated by a JSON schema (`--json-schema` for Claude Code, `--output-schema` for Codex, whose strict mode wants every property required). The loop keeps the clone and the ai-memory workstream between iterations, so an iteration can resume where the last one stopped.

## Choice

- The status schema gains `needs_input` and a `questions` list (empty otherwise). Each question has `id`, `kind` (`clarification`, `decision` or `authorization`), `format` (`single`, `multiple`, `confirm`, `text`), `question`, `why`, `options` (label and details), `recommended`, `evidence`, `uncertainty` and `allow_custom`. Every field is required, with `""` and `[]` meaning not applicable, which both agents' schema modes accept.
- The loop, outside the jail, validates the questions (at most five, eight options each, known kinds and formats, options for choices, bounded lengths), strips control characters (escape sequences cannot reach the terminal), and shows each with `gum format`: the question, why it is needed, each option with its details, the agent's recommendation, the evidence and what is still uncertain. It then asks with `gum choose` (recommendation preselected, `Other (write your own answer)` when allowed), `gum confirm` or `gum write`. Labels follow `--`, so a label such as `--help` stays a label. Nothing in a question is run.
- An authorization is a confirm with Allow and Deny and a fixed note from the loop: it allows only what is asked; the sandbox, the protected files, the checks and the dependencies stay as they are. Changing those is still `needs_authorization`, which stops the loop for a person. A denial goes back to the agent as "no".
- The answers go into the next iteration's prompt, marked as input and not new permissions. The time spent answering does not count against `--max-minutes`; the iteration does count against `--max-iterations`.
- Decisions and authorizations are recorded by the loop in `docs/decisions/` of the clone, one file each with context, alternatives, the answer, the agent's recommendation, evidence and uncertainty, committed as `docs(decisions): …` (the agent cannot write there from its jail). Clarifications are not recorded. In a project without `docs/decisions/` nothing is written; the answers stay in the run log.
- Without a terminal or without Gum, the questions are printed with their context and written to the log, and the loop stops with exit 3. Cancelling a question (Ctrl+C or Esc) also stops with exit 3 and keeps the clone. Malformed questions, or `needs_input` without questions, stop with exit 3.
- `.constitution/LOOP.md` in generated projects (and projects set up with `init`) tells the agent when to ask, to keep working on what does not depend on the answer, how deep to go for each kind (routing skills, `skeptical-research` and `PARANOID_ROUTING.md` for decisions), and to compare options on their current properties, with the maintainer's example: passwordless sign-in is not weaker by definition; passkeys and magic links have different properties.

## Alternatives

- **Let the agent call Gum itself.** Rejected: Gum would run inside the jail without the developer's terminal, and an agent could make it show anything; the request puts Gum in the trusted runner.
- **An MCP server or a socket for questions during a turn.** More infrastructure, and it would keep a model call open while a person thinks. Ending the iteration with a status reuses the mechanism both agents already have and the loop already resumes.
- **Keep only `needs_authorization`.** What existed; it stops the run for every question.

## Consequences

- An agent can only ask; it cannot make the loop do anything but show text and pass answers back.
- Research for a decision happens in the agent's jail, which reaches only its provider's hosts: `evidence` comes from the repository, the documents, ai-memory and whatever the agent's own provider-side tools reach. The loop does not check the evidence; it shows it as the agent's claim.
- Recorded decisions are drafts by the loop from the agent's text; a person still reviews them before merging the clone's branch.

## Verification

2026-12-09:

- `test/loop_test.sh` (156 checks, box image, real ai-jail and ai-memory, mock agents, stub Gum in a pseudo-terminal through `script`): a question shows why, options and recommendation, preselects the recommendation, offers a custom answer, and its answer reaches the next iteration marked as not permission; the decision is recorded with its alternatives and committed; a custom answer from Codex's side; two rounds (text, then an authorization shown as Allow or Deny with the note); clarifications are not recorded; a denial goes back as "no" and the run ends at its iteration limit; cancelling stops with exit 3 and keeps the clone; without a terminal the questions are printed and the loop stops; hostile text (an OSC 52 clipboard sequence, `$(touch …)`, backticks, a `--help` label) is not run and reaches Gum without escape characters; malformed and empty questions stop the loop.
- Real run with Claude Code 2.1.332 (installed by `saasdevbox-agents-setup`), the host's login and Gum 2.0.2 in a pseudo-terminal, on a repository set up by `init`: the agent stopped with one clarification, the loop showed it with the recommendation, Enter chose it, the next iteration wrote the file, the checks passed and the loop committed it.
- Real run with Codex 0.172.0: the host's ChatGPT login was accepted, and the account answered "You've hit your usage limit"; the loop stopped with exit 7 and the provider's message in the log.

Not yet run: the Codex question round, a decision with options from a real agent, and a person answering with Gum on a desktop terminal.

## Revisit

If agents ask too often or too little (measure it on real runs), if either agent gets a supported way to ask mid-turn, or if recorded decisions turn out to need a person's edit before they are useful.
