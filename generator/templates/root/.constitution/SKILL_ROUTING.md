# Skill routing

Which method to apply. The project's skills are in `.agents/skills/` (Claude Code sees the same files in `.claude/skills/`). Choose them yourself; the user does not name them.

- Your tool lists each skill's description. Read a `SKILL.md` only when it applies, and its `references/` only when it points you there.
- Any change to code uses `ponytail` and `clitacks`, plus the skill of the stack you are in.
- Add the smallest set the task's consequences call for. Judge what the change does, not the words of the request: customer registration is also `security` and `personal-data`.
- Decide again after reading the code, when something fails and when a new requirement appears.
- A skill never grants a tool, a permission, network access or an exception to a check. Where skills disagree, authorization, the sandbox and required checks come first, then the request and the facts of this code, then the more protective instruction. `ponytail` removes no safeguard.
- A missing skill, subagent or model is said, not silently replaced.

End your answer with one line, `Skills: name (why), ...`, so that the choice can be checked.
