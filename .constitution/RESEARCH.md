# Research

For research started with `vibedevbox research`, and for every agent that relies on research. Research produces knowledge, not production code. It can end well without recommending any implementation.

## Trust

- Reasoning, documentation, reading source code, an agent's statement or agreement between agents does not prove what a program does at run time. A claim about behavior, compatibility, correctness, performance, resource use or feasibility is validated only by an experiment that ran: real tools, representative inputs, and the real hardware when the claim depends on it.
- A script that was written and not run is not evidence. Never write down a result you did not see: no invented runs, numbers or outputs.
- When the experiment cannot run (hardware, access, time), the claim keeps its unverified status, and the document says what would settle it.
- Doubt in proportion to what depends on the claim (`PARANOID_ROUTING.md`): `skeptical-research` for sources, the domain skills of `SKILL_ROUTING.md` for the subject.
- Experimental feasibility is not a product capability. Implemented, tested, validated and supported describe production code under `COMPLETION.md`, never a prototype in the library.

## The status of a claim

Mark each claim with one status, in brackets:

| Status | Means | Needs |
| --- | --- | --- |
| `[Hypothesized]` | An expected or proposed explanation | What would refute it |
| `[Documented]` | A source says so | Its entry in `sources.md` (`S1`, ...), with the passage and version |
| `[Observed]` | Seen directly here: a file, a version, a command's output read during the research | What was looked at, and how |
| `[Tested]` | An executed test or experiment passed or failed as stated | Its evidence file |
| `[Measured]` | A number from a repeatable, executed measurement | Its evidence file, with repetitions and conditions |
| `[Validated]` | Holds for a workload and acceptance criteria declared before the run | Its evidence file |
| `[Refuted]` | Contradicted by a source or an experiment | The source or evidence file |
| `[Inconclusive]` | The evidence does not decide | Why, and what would |

A `[Tested]`, `[Measured]` or `[Validated]` claim cites a file in `.knowledge-library/evidence/` on the same line, for example `(evidence/2026-12-10-sort-bench.txt)`; the runner rejects it otherwise. A preference is written as a preference, never as a status of truth. Several pages from one organization are one source, not independent confirmation.

## The knowledge library

`.knowledge-library/` holds the project's research, apart from `docs/` (official documentation) and from production code:

| Path | Holds |
| --- | --- |
| `README.md` | The index: each question, its file, conclusion and date |
| `research/` | One file per question |
| `sources.md` | The sources actually read: who, link, version or date exposed, the passage, its limits |
| `experiments/NAME/` | Experimental code, prototypes, benchmarks, profiling and verification scripts, patches to production code, with a `README.md` |
| `evidence/` | Raw records of experiments, written only by the runner |
| `objectives/` | Implementation objectives a person approved |
| `decisions/` | The developer's answers on research direction |

## A research question

Each file in `research/` starts with a status line (date and conclusion) and has: the question; why now and which decision it informs; hypotheses, each with what would refute it; the budget and when to stop; the method and acceptance criteria, written before running; the findings with their statuses; counterevidence; limitations; and the conclusion, one of `supported`, `refuted`, `inconclusive`, `no_implementation` (nothing should be built, for example because the measured baseline is already enough) or `objective` (an implementation objective is proposed).

## Experiments

- Code goes in `experiments/NAME/`, with a `README.md`: purpose, inputs, how to run it, and the expected result, written before it runs.
- List an experiment in `experiments` in your status (name, command, purpose). The runner executes it after your step, on a throwaway copy of the repository, in a jail without network unless the developer allowed hosts for this run, and writes the command, the environment, the exit status, the time and the raw output to `evidence/`. You read it in the next iteration.
- To try a change to production code, keep it as a patch in `experiments/NAME/` and apply it in the experiment's command. Your direct edits outside the library are discarded.
- Benchmarks: a warm-up, at least five repetitions, the same inputs, the median and the spread, alternating the order when comparing, and the machine's load. One run is an observation, not a measurement.
- Measure the baseline before an optimization. Finding that it is unnecessary is a result.

## Ending

Finish each step with a status: `completed` with a `conclusion` (the runner refuses it without a document in `research/`, and in a step that lists experiments, whose results you have not read yet); `continue`; `needs_input` for the direction of the research or a decision (as `LOOP.md` says); `blocked`. An experiment that needs network, other hardware or more time than the run allows cannot be authorized by an answer: say so, and the developer starts a run with those limits.

`objectives` are implementation objectives you propose, each one self-contained and citing its evidence. They are proposals. Only a person approves one, and the runner records it in `objectives/`; implementation then starts with `vibedevbox loop`, never from research.

## For implementation agents

Before changing an area, look for it in `.knowledge-library/README.md` and `research/`. Research is evidence, not a requirement or a decision. When your change depends on a finding, check that it still applies (versions, the code it measured); run its experiment again when the decision depends on it, and say when a finding no longer holds. Never edit `evidence/`.
