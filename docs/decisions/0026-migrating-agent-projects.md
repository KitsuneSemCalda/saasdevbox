# 0026: Migrating projects that already work with agents

Date: 2026-12-10. Status: **implemented; tested with stubs (`test/generator_test.rb`) and with the real ai-jail in the box image (`test/loop_test.sh`).** The semantic mapping of a project's instructions onto the constitution is **not implemented** as an init step; it is delegated to research, as below. Requested by the maintainer. Extends [0019](0019-init-existing-projects.md) and [0025](0025-one-init-command.md).

## Context

Many repositories already have rules for agents: `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, Cursor and Windsurf rules, Copilot instructions, Claude Code skills and subagents, Codex configuration, ADRs and research notes. The maintainer asked that init recognize them, organize them along the VibeDevBox structure (`.constitution/`, `.agents/skills/`, `.knowledge-library/`), and establish a baseline, without discarding anything, without promoting earlier conclusions to verified evidence, without silently replacing custom instructions, without weakening checks, and without fixing technical debt (that is the loop's work). A model may help only by proposing; applying stays with the program and the developer.

What "organize" can mean splits in two. **Placing** artifacts where both agents find them, and **recording** what exists, can be done by a program from file names alone, reproducibly. **Interpreting** instructions (this line duplicates `PRINCIPLES.md`, that one contradicts `COMPLETION.md`, this rule belongs in `VERIFICATION.md`) needs reading prose, which is a model's job, and its output is a claim that needs review.

## Choice

**Init does the mechanical part; research does the interpretive part; nothing is moved or rewritten.**

- **Nothing of the project's changes.** Init's rule from [0019](0019-init-existing-projects.md) holds: files are created only where none exist; `AGENTS.md` and `CLAUDE.md` get a marked section only with `modify_existing: true`. The project's `AGENTS.md` stays first and authoritative; `.constitution/DOCUMENTS.md` lists every instruction file as such. A subagent or skill with the name of one of ours is kept, and ours is not installed.
- **Skills both agents can see, without copies.** Claude Code reads `.claude/skills/`, Codex `.agents/skills/` ([0012](0012-skill-library.md)). For each of the project's skills present in one and not the other, init adds a relative link in the other. The skill stays where it was.
- **A baseline report**, `.knowledge-library/research/DATE-baseline.md`, written once (initialization and migration only; later runs classify as verification and do not add another). It records: the commit and the number of uncommitted changes; technologies recognized from build files; the checks written to `.vibedevbox.yml` and that **init did not run them**; CI files (protected); instruction files, rule files (`.cursor/rules/`, `.github/instructions/`, `.windsurf/rules/`, `.roo/`, `.kiro/steering/`, `.amazonq/rules/`, `.junie/guidelines.md`, `.clinerules`), skills with the agent that reads each, subagents; places of earlier decisions and research (`docs/adr`, `docs/decisions`, `adr`, `rfcs`, `research`, `experiments`, `benchmarks`, ...), which are left in place and labelled **Documented**, not Tested, Measured or Validated ([0023](0023-research-mode.md)); and possible conflicts.
- **Possible conflicts are pattern matches, reported as candidates.** Lines in the project's instructions or rules that mention `--no-verify`, running agents without prompts or sandbox, pushing or force-pushing, committing to the main branch, or skipping or disabling tests, checks or lint; a `CLAUDE.md` with its own instructions that does not refer to `AGENTS.md` (two sources that can disagree); a subagent named like ours. Each entry cites file and line. The report says that patterns find wording, not meaning. Init changes none of these lines: whether `--no-verify` in an old note is a rule or a warning is for the developer.
- **Interpretation is a research question.** The report ends with the `vibedevbox research` command that asks an agent to compare the listed instructions with `.constitution/` and propose, rule by rule, what to keep, merge or drop. Research runs in ai-jail, writes only `.knowledge-library/`, and ends with the developer's review ([0023](0023-research-mode.md)). So the model only proposes, with the existing infrastructure and isolation, and its proposal is a document, not an edit.
- **Verification is not weakened.** Detected checks are proposals the developer confirms; CI files and dependency manifests are protected from agents; the constitution's checks add to the project's own. Nothing init writes disables a hook, a check or a CI job.
- **Safety with unknown repositories.** The report reads only regular files inside the repository (not through links, at most 1 MB each), and init writes nothing outside it, so a linked `.cursorrules` or `.agents/` cannot leak a file into a committed report or receive writes.

## Alternatives

- **Move or merge the project's instructions into `.constitution/`.** Rejected: it rewrites the developer's rules without review, and a merge done by a program would be either lossy or a concatenation.
- **Let init call an agent to produce the mapping.** Rejected for init itself: init would need a login, network and minutes, and its output would vary between runs. The research route gives the same help, sandboxed, with review and a record.
- **Copy earlier ADRs and research into `.knowledge-library/`.** Rejected: two copies drift. The report points to them; research can cite them as sources.
- **A conflict detector that understands meaning.** Out of reach for a deterministic program. Pattern matching finds the common, dangerous wordings; the research step covers the rest.

## Verification

- `test/generator_test.rb`: a repository with `AGENTS.md` (with `--no-verify`), `CLAUDE.md` (with "Skip the tests", no reference to `AGENTS.md`), `.cursorrules`, a Claude skill, a Codex skill, a custom `reviewer` subagent and `docs/adr/`: no file of the project changed; each skill linked for the other agent; the reviewer kept; the report cites `AGENTS.md:2` and `CLAUDE.md:1` with their reasons, the two-sources warning and the subagent collision, lists `.cursorrules` and `docs/adr/` as Documented, and contains no Tested, Measured or Validated marker; exactly one baseline file. A linked `.cursorrules` holding a secret outside the repository is not copied; a linked `.agents/` makes init stop with nothing written outside. Removing the `--no-verify` pattern or either containment guard makes a test fail.
- `test/loop_test.sh` in the box image, with the real ai-jail and a mock agent: a repository migrated by the real `vibedevbox init` (its own `AGENTS.md` and a Claude skill) runs the loop and research; the Claude skill is visible under `.agents/skills/`. See [the evidence of 2026-12-10](../evidence/2026-12-10-vibedevbox-init.md).
- **Not validated:** migration of real third-party repositories with large agent setups, and the quality of a research proposal for a migration. The conflict patterns were chosen from the constitution's rules, not measured against a corpus, so their recall and false-positive rate are unknown.

## Revisit

When migrations of real projects show missed artifacts (add them to `Classify::AGENT_ARTIFACTS` or `Baseline::RULE_GLOBS`) or patterns that mostly produce noise. If research proposals for migrations prove reliable, consider a step that applies an approved proposal, still as a plan the developer approves.
