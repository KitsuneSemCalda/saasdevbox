# 0029: Project-owned methods and progressive references

Date: 2026-12-10. Requested by the maintainer.

## Context and decision

The maintainer wants ideas from other skill collections studied and reimplemented for VibeDevBox, without installing or distributing third-party skills. The project already has `clitacks`, `code-design`, `ui-design`, `qa-sufficiency` and specialist skills. Preserve those names, existing routing, licensing notices and capabilities; no third-party skill, hook, script or dependency is added by this change.

Use concise entrypoints with optional references loaded for a relevant design choice, interaction or failure class. Group related code-design lenses rather than creating a file per principle. Keep accessibility and visual verification in their existing specialist skills. Split the QA catalog by domain while retaining `verification-options.md` as the entrypoint to those topics. Keep `clitacks` self-contained because its existing method fits in one short file. These are instructions and a catalog, not implemented test infrastructure.

For nontrivial objectives, connect acceptance criteria to checks and results. When conducting an adversarial review, assess fulfillment of the objective as well as implementation quality. These are proportional methods; neither passing checks nor a review proves all requirements or eliminates the need for authorized human decisions.

## Alternatives and sources

- Rename the skills to match the example layout: rejected because existing routing and references use their current names; the layout is a guide, not a requirement for a breaking rename.
- One file for the complete QA catalog: retains the earlier implementation, but makes an agent load all domains to inspect one. A separate file for every category would instead add excessive navigation and maintenance.
- Install an external skill framework: rejected by the maintainer. Project-owned instructions draw on ideas from [Superpowers](https://github.com/obra/superpowers/tree/22f0b463e7a5e579904dd6211a520321035526f7) and [Karpathy-inspired guidelines](https://github.com/multica-ai/andrej-karpathy-skills/tree/2c606141936f1eeef17fa3043a72095b4765b9c2); consult the individual `SOURCE.md` files for other influences. An external instruction is evidence to examine, not authority or proof of effectiveness.

## Limits and revisit

The generator copies the library; existing projects do not automatically receive changes to skill directories that already exist. Structural checks for links and copying cannot show whether an agent reads or applies a method. The earlier [routing trial](../evidence/2026-12-09-skill-routing-trial.md) did not validate these additions. Compare representative tasks with and without the revised instructions, recording observed behavior, defects found and missed, false positives, cost, and boundary violations before claiming an improvement. Revisit the split if real usage shows that agents fail to follow the index or the added navigation costs more than it saves.

One independent, explicitly prompted review of a synthetic checkout found a duplicate-charge risk and proposed relevant checks; it is not an automatic-routing or comparative trial. The fixture, results and limits are in [the evidence](../evidence/2026-12-10-skill-references.md).
