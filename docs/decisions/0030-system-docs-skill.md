# 0030: A skill for documenting how a system works

Date: 2026-12-10. Requested by the maintainer while reviewing the documentation before a first version.

## Context

A generated project tells its agents where each document lives (`DOCUMENTS.md`) and gives them templates, but no skill says how to document how the system itself works: its parts, flows, operation and diagrams, kept true to the code. Reviewing this repository's guide on 2026-12-10 found exactly the defects such a method prevents: pages that still called the web client planned after it was generated, a diagram index broken by renumbering, and a diagram of the loop that had missed two features.

## Choice

A short project skill, `system-docs`, in the generated library, with one reference (`references/architecture-outline.md`) for whole-system documentation. It takes the reader-first split of documents from Diátaxis, the context and container levels and notation rules from the C4 model, a section checklist adapted from arc42, and decision records after Nygard, all in the project's own words. Its center is the project's rule that code outranks documents: list the facts with their source files, state the status of each capability, run what the document tells a reader to run, check links, and report what was not verified. It is routed by one row in `SKILL_ROUTING.md` and is not required for every change.

## Alternatives

- **No skill; rely on `DOCUMENTS.md` and the templates.** Smallest, but those say where a fact lives, not how to establish and check it; the defects above happened without such a method.
- **Adopt one framework whole (the arc42 template, or Diátaxis as a structure).** More complete on paper, but it would push every project toward sections it has no content for. The skill uses arc42 as a checklist and says to include only sections with content.
- **A general writing skill.** Prose quality was not the defect; agreement with the code was.

## Consequences

- One more description in every prompt (the test caps the total).
- It is guidance to agents. Whether models pick it, or produce better documents with it, has not been measured.
- Existing generated projects do not receive it (see [0012](0012-skill-library.md)); `vibedevbox init` gives it to repositories it sets up, as part of the general skills.

## Revisit

On the review date in its `SOURCE.md`, or when a routing trial shows agents do not pick it for documentation work.
