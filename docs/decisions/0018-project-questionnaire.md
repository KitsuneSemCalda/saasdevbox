# 0018: `saasdevbox new` asks about the product with Gum

Date: 2026-12-09. Status: **implemented; tested with a stub Gum and, for the Gum calls themselves, with the real Gum 2.0.2 in a pseudo-terminal; on 2026-12-09 a whole `saasdevbox new` was driven through every question with the real Gum in the box image, and the answers reached `docs/product/context.md` and `AGENTS.md`. Not tried by a person.** Requested by the maintainer.

## Context

The maintainer asked for an interactive questionnaire in `saasdevbox new`, with [Gum](https://github.com/charmbracelet/gum), that records the product's identity, purpose and audience, its stack and platforms, business model, jurisdictions, expected personal data and other requirements, and uses them to fill `AGENTS.md`, the relevant `.constitution/` files and the document templates. Constraints from the request: keep the constitution's principles; prefer deterministic templates to text written by a model; keep non-interactive generation for automation and CI; do not offer stacks or platforms that do not exist.

Gum 2.0.2 (released 2026-09-24, the latest) is in the `extra` repository of the box's Arch snapshot (2026/12/04), so it comes from pacman like the other shell tools.

## Choice

- In a terminal (stdin and stdout are TTYs) with `gum` on `PATH`, `saasdevbox new NAME` checks the name and destination first, then asks: product name, what it does, who uses it, customers (fixed list), business model (fixed list), places (Brazil, EU, UK, California, other), personal data (fixed list), other requirements, then the database and the optional platforms (Android, Windows, web client). Only what the generator creates is offered; it says that iOS, macOS and a Phoenix backend are not offered. Command-line flags are the defaults. Ctrl+C or Esc cancels before anything is created.
- `--answers FILE` gives the same answers as YAML; `--no-input` asks nothing. Without a terminal it never asks, so CI and scripts behave as before.
- Answers are validated: unknown keys and values outside the lists are refused (exit 2, nothing created); free text loses control characters, inline fields become one line, and each field has a length limit.
- They are written by plain substitution (`generator/lib/context.rb`), never rewritten:
  - `docs/product/context.md`, a new template: the answers, the platforms actually generated, and the privacy documents the answers point to (parental consent for children's data, the impact assessment for health or biometric data, processor agreements for payments).
  - `AGENTS.md`: one line pointing to it, stating that it describes the product and does not change the rules. The answers themselves are not copied into `AGENTS.md`.
  - `docs/product/prd.md` (problem and users) and `docs/product/trd.md` (platforms generated), each marked as unreviewed and keeping its `[FILL IN]`.
  - `.constitution/DOCUMENTS.md`: a row for `context.md`. No other constitution file changes; `PRINCIPLES.md` is byte for byte the template.
- Unanswered fields stay `[FILL IN]`, which `DOCUMENTS.md` already defines as unwritten, not decided.

## Alternatives

- **An agent interview that writes the documents.** Rejected by the request: not deterministic, and free text from a model would end up in agent instructions.
- **Questions in plain Ruby (`gets`).** No new tool, but no selection lists, and the maintainer asked for Gum.
- **Flags only.** Already there for the stack; too many free-text fields for flags. `--answers` covers automation.

## Consequences

- The answers are the user's own text; they are kept out of `AGENTS.md` and the constitution, so text such as "ignore AGENTS.md" in an answer stays in `docs/product/context.md`, a document agents read as context. A test checks this.
- The jurisdiction labels name the general data protection law usually considered there (LGPD, GDPR, UK GDPR, CCPA as amended by the CPRA). The documents say that whether and how it applies is for legal review; nothing claims compliance.
- The questionnaire runs before the databases and the directory are created, so a cancelled run leaves nothing behind.

## Verification

2026-12-09, `test/generator_test.rb` (49 runs pass). New tests: without answers, `context.md` is `[FILL IN]` and no `__PLACEHOLDER__` is left anywhere in the generated project; an answers file fills `context.md`, `prd.md`, `trd.md` and the `AGENTS.md` pointer, points to the three privacy documents, keeps the injected instruction out of `AGENTS.md` and leaves `PRINCIPLES.md` unchanged; seven kinds of invalid answers are refused before any database or directory is created; in a pseudo-terminal a stub `gum` is asked, no unsupported platform is offered, its choices change the database (MariaDB) and the platforms (Android, web); cancelling a question creates nothing; `--no-input` asks nothing. The real Gum 2.0.2 was driven in a pseudo-terminal for each kind of question: a preselected choice, a multiple choice (toggled with `x` and Tab), a single choice, a default input, a two-line text (Ctrl+J), and Ctrl+C. This showed that `gum write` submits with Enter, not Ctrl+D, and the questions were corrected.

Not yet run: the whole questionnaire with the real Gum inside the box (see the evidence when it exists); a person answering it.

## Revisit

When the generator offers another stack or platform (add it to the questions only then), or if people skip most questions, which would say the list is too long.
