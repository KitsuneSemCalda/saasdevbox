# Verification

The project's own checks, in order. `vibedevbox loop` runs exactly these (from `.vibedevbox.yml`) after each step of an agent; run the ones your change affects.

None recorded yet: `vibedevbox loop` refuses to run until `checks` in `.vibedevbox.yml` lists at least one.

Do not weaken, skip or add an exception to a check to finish a task: the files that define the checks and the dependencies are for a person to change. These paths are protected from the loop's agents:

- `.vibedevbox.yml`
- `AGENTS.md`
- `CLAUDE.md`
- `.constitution/**`
- `.agents/**`
- `.claude/**`
- `.codex/**`
- `.knowledge-library/evidence/**`
- `.github/workflows/**`
