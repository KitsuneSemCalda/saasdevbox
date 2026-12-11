---
name: system-docs
description: "Document how a system works (architecture, parts, flows, operation, diagrams, guides), checked against its code."
---

# System documentation

Documentation is a claim about the system. Write only what the code, its configuration, its tests or a recorded decision supports, and name where it comes from.

## Before writing

- Name the reader and the question each page answers. Keep four kinds apart, as [Diátaxis](https://diataxis.fr/start-here/) describes them: a **tutorial** teaches by doing, a **how-to** reaches one goal for someone who already knows the basics, a **reference** describes the system neutrally and in its own structure, an **explanation** gives the reasons and trade-offs. A page that mixes them serves no reader well.
- Read `.constitution/DOCUMENTS.md` and the project's existing documents. Extend the place that already holds a fact; do not start a parallel document.
- Trace the code first: entry points, commands, configuration, the parts and how they talk, data stores, what runs where. List the facts you will document with the file each comes from.

## Write

- State the status of every capability with the project's words (planned, implemented, tested, measured, validated, supported) and its limits. Do not describe a plan as if it existed.
- Describe each part by what it does, what it owns, what it depends on and the contract between them. Link to the source file instead of copying code that will drift.
- Document behavior a reader cannot see from one file: the order things run in, failure and recovery paths, limits, defaults, exit codes, what is and is not persisted.
- For a whole system, check coverage against [the architecture outline](references/architecture-outline.md); include only the sections that have real content, and say which ones are not yet known.
- Record significant decisions where the project keeps them (`docs/decisions/`), with context, the choice, the alternatives, all consequences and when to revisit. A superseded decision is marked, not deleted.

## Diagrams

- Start with the system in its context, then its containers (applications, services, data stores), as in the [C4 model](https://c4model.com/diagrams). Go deeper only where it helps a reader.
- Give each diagram a title, a legend when shapes or colors carry meaning, an explicit label on every arrow, and the source files it was drawn from. Mark planned parts as planned.
- Prefer a text format the project already renders (Mermaid on GitHub), so that the diagram is reviewed like code.

## Verify before finishing

- Run or dry-run each command the document tells a reader to run, or say that it was not run.
- Check every relative link and anchor; use the project's link check if it has one.
- Compare each claim with the code once more. Where the code and the document disagree, the code wins: fix the document, or report the defect in the code.
- Report what was verified, what was taken from documents only, and what is still unknown.
