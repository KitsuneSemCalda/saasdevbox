# 0012: A skill library in each generated project, routed by the agents themselves

Date: 2026-12-08. Requested by the maintainer.

## Context

The generated constitution told agents to use whatever skills their installation had. The maintainer wants a curated library, chosen without naming skills, with model choice in native configuration. Sources and what was left out: [the upstream research](../research/2026-12-08-skill-upstreams.md).

## What the agents support

From the official documentation and the installed binaries (Claude Code 2.1.332, Codex 0.172.0):

- Claude Code: a skill's `model` applies when the user runs it as `/name`; when Claude picks the skill itself, the session keeps its model. A subagent (`.claude/agents/*.md`) has its own `model` and `effort` ([skills](https://code.claude.com/docs/en/skills), [subagents](https://code.claude.com/docs/en/sub-agents)).
- Codex: `SKILL.md` documents `name` and `description` only. Model and effort belong to custom agents in `.codex/agents/*.toml`, which inherit the parent's sandbox ([skills](https://learn.chatgpt.com/docs/build-skills), [subagents](https://learn.chatgpt.com/docs/agent-configuration/subagents)).

## Choice

- The canonical library is `.agents/skills/` in the generated project (source: `generator/templates/root/.agents/skills/`), with `.claude/skills/<name>` as relative links. No generation step and no second copy.
- Frontmatter is `name` and `description` only. Routing is the agent's own: it reads the descriptions and loads a method when it applies. `.constitution/SKILL_ROUTING.md` and `PARANOID_ROUTING.md` say how to choose and how hard to doubt. There is no keyword table and no router.
- Two subagents carry the model preference: `reviewer` (advanced: `opus` or `gpt-6.2-astra`, high effort) and `researcher` (the session's model, high effort). Everything else runs in the session's model, because a subagent loses context and costs more. No lightweight or visual profile is configured: nothing measured shows it would help.
- In the loop, subagents run inside the same jail. Codex needs `project_root_markers=[".constitution"]` there, and its two agent files are copied into its home instead of trusting the project.

## Alternatives

- Claude-only `context: fork` with `model` in the skills: not portable, and Codex does not document those fields.
- A router script or prompt that injects skills: a second routing system beside the agents' own.
- Installing the upstream libraries: hundreds of descriptions in every prompt, and hooks that execute code.

## Consequences

- Whether a model picks the right skill is not enforced and has to be measured with real models.
- Model names in the two Codex and Claude files age; `test/skills_test.sh` checks the Codex name against the installed catalog.
- The library is copied into each project at creation; later fixes do not reach existing projects.
- In an interactive Codex session the project's subagents load only after you trust the project.
- Phoenix and Go skills exist, but the generator creates neither stack, and neither toolchain is in the box.

## Verification

2026-12-09, one host, offline except where noted:

- Tested: `test/generator_test.rb` (35 runs) for the library, links, frontmatter, listing size, attribution and subagent references; `test/loop_test.sh` (mock agents) that skills are readable and not writable in the jail, and that Codex gets the root marker and subagent files.
- Tested with the real binaries, `test/skills_test.sh`: from `api/` inside the jail, Claude Code and Codex list all 21 skills and both subagents; Codex loads descriptions and not the methods; without the root marker it finds none; the configured Codex model is in its catalog.
- `test/pilot.sh` passed for PostgreSQL and MariaDB in an image built with the library. Not run on GitHub or in a real Distrobox box.
- Real models, planning only, one run per cell ([evidence](../evidence/2026-12-09-skill-routing-trial.md)): both agents selected `security` and `personal-data` for a registration request that names neither, left them out of a schema change, and chose almost nothing for a README typo. They mostly chose from the descriptions without reading the methods.
- **Not done:** whether a model wrongly skips a skill, whether the full method changes the output, whether it prefers generators, how it applies the doubt levels, whether a subagent actually runs on the configured model, escalation, behavior with an unavailable model, context carried across agents, and token or context use. Routing selection is tested on a small trial; applying the methods is not validated.

## Maintaining a skill

One directory, `name` equal to it, a description that says when to use it and when not, a body that fits on a screen or two, long material in `references/`. State a rule of law or tool behavior only with a primary source. Record any new upstream with its revision and license in `NOTICE.md`. Run `ruby test/generator_test.rb` and `test/skills_test.sh`.

## Revisit

If real runs show a skill that is never chosen, chosen wrongly or redundant; if either agent adds a portable model field; when the model names stop being offered.
