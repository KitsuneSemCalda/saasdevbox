# Upstream skill libraries

Read on 2026-12-08 as shallow clones outside the repository. Nothing from them was installed or executed. Counts come from `find` and `grep` over each clone; scripts were not audited line by line, because none is distributed.

| Repository | Revision (date) | License | Skills | Executable parts | Useful | Left out |
| --- | --- | --- | --- | --- | --- | --- |
| [lgpd-skills](https://github.com/goul4rt/lgpd-skills) | `a6ba081` (2026-11-30) | MIT | 19 | Two helper scripts (build, Prisma validation) | Mapping, lawful basis, retention, requests, incidents, assessment as separate moments; code-level discovery | Portuguese document generators, Prisma/Node assumptions, deadlines not verified here, consent ledger as a default design |
| [Privacy-Data-Protection-Skills](https://github.com/mukul975/Privacy-Data-Protection-Skills) | `9b2ef9e` (2026-03-16) | Apache-2.0 | 282 distinct directories (824 `SKILL.md` counting plugin copies) | A Python script per skill; 47 script files mention network calls | A checklist of topics | Volume that would swamp any skill list, sector laws no project here has asked for, legal text not verified |
| [ponytail](https://github.com/DietrichGebert/ponytail) | `ebd8654` (2026-11-22) | MIT | 6 (plus copies) | `SessionStart` and `SubagentStart` hooks that run Node | The ladder of smallest complete change | Hooks, intensity levels, session mode, its reply format |
| [agent-skills](https://github.com/addyosmani/agent-skills) | `57d90c8` (2026-12-02) | MIT | 26 | Shell hooks (documentation cache, session start) | Debugging, API design, security, migrations, performance, observability, source-driven and doubt-driven work | Hooks, Node/web assumptions, a mandatory question to the user in every doubt cycle and calls to other vendors' CLIs, which an unattended sandboxed run cannot do |
| [garden-skills](https://github.com/ConardLi/garden-skills) | `f2d7ade` (2026-11-19) | MIT (no holder named) | 6 | Many scripts, React sites and scaffolds | Naming the kind of artifact before designing, verifying what renders | React, video, image generation, article and knowledge-base skills |
| [taste-skill](https://github.com/Leonxlnx/taste-skill) | `952435f` (2026-11-27) | MIT | 1 | A `Stop` hook in the skill's frontmatter that runs Node, browser checkers | Separating page kinds | The hook and scripts, its marketing-page rules (motion, photographs, one section per screen), which contradict operational software |

Conflicts between sources were resolved toward this project's rules: authorization and checks first, no new framework, no upstream hook.

Legal statements kept in the skills were checked against the LGPD and GDPR official texts; the ANPD incident regulation could not be read, so no deadline from it is stated.
