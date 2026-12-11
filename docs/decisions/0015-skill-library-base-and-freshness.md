# 0015: The maintainer's Skill-Library as the base, with a review date on every skill

Date: 2026-12-09. Requested by the maintainer.

## Context

[Decision 0012](0012-skill-library.md) built the generated project's skills from public libraries, rewritten short. A comparison on 2026-12-09 with those sources showed what the short versions dropped (Docs/todo.md, "Skill library"). The maintainer keeps their own library, [KitsuneSemCalda/Dotfiles `Skill-Library`](https://github.com/KitsuneSemCalda/Dotfiles/tree/master/Skill-Library), and wants it as the base and its `skeptical-research` to keep each skill current.

## Choice

- Seven skills are imported from that library at commit `c7e90a9`: `ponytail`, `skeptical-research` (replacing `source-research`), `principled-refactoring`, `anti-ai-mediocrity`, `algorithmic-project-review`, `software-project-analysis`, `pr-audit`. Left out: the personal and GitHub-workflow skills (writing, ADHD, shopping, blog, release, PR bumping, issue triage, repository health, README, learn-from-work, loop, quantify-ambition); a generated project does not need them.
- Frontmatter stays `name` and `description` (the test checks it): `argument-hint` and `license` were removed from `ponytail`, and the Codex `agents/openai.yaml` files were not copied.
- The domain skills (`security`, the privacy ones, the stacks) stay ours. Security gained the cookie, header, CORS, SSRF, encryption and model-output rules; data lifecycle, incident and assessment gained what the comparison found missing; `children-data` is new.
- Every skill has a `SOURCE.md` with its origin and `- Review by: YYYY-MM-DD` (90 days from 2026-12-09 is 2027-03-09). `test_every_skill_names_its_source_and_has_a_review_date_that_has_not_passed` fails once a date has passed. Renewing means running `skeptical-research` on the skill against its origin as it is now, changing what differs, and setting a new date. Same idea as the advisory exceptions' `review-by`.

## Alternatives

- Keep the rewritten short skills and fix only the gaps: smaller, but cut loose from the maintainer's library.
- Import the whole library: about 20 more descriptions in every prompt (the test caps them at 6000 characters), most of them for work a generated project does not do.
- No test, only a procedure: nothing forces the review.

## Consequences

- The test fails on 2027-03-09 whether or not anything changed upstream. That is the intent; it also means a clean checkout can turn red on a date.
- The library's `ponytail` says not to use it merely because the task involves code. `SKILL_ROUTING.md` still says every code change uses it; the constitution wins, and this was not measured with a real model.
- Review dates are enforced in this repository's tests only. A generated project holds a copy that nothing renews (see 0012).
- Not verified against official texts, because they did not open on 2026-12-09: Resolução CD/ANPD 15/2024, Resolução CD/ANPD 2/2022 art. 4 and Lei 15.211/2025. The skills say so and state no deadline from them. Verified on planalto.gov.br: LGPD arts. 14, 16, 18 §6, and Marco Civil arts. 10, 13, 14, 15 (its page was cut off after art. 15 §3 and its accents were damaged).

## Revisit

When the three unread texts can be read, or on the first review date.
