# Architecture outline

A checklist for documenting a whole system, adapted from the twelve sections of the [arc42 template](https://arc42.org/overview). Use the sections that have content. Write "not yet known" rather than inventing one.

| Section | Answers |
| --- | --- |
| Goals | What the system is for, for whom, and the few quality goals that shape it |
| Constraints | What was given: technologies, platforms, laws, organization, deadlines |
| Context | The system as one box: its users, the external systems, and what crosses each boundary |
| Solution strategy | The handful of choices that shape everything else, and why |
| Building blocks | The parts (applications, services, modules, data stores), what each owns and its interfaces |
| Runtime | The important scenarios step by step: a request, a job, start and stop, a failure and its recovery |
| Deployment | Where each part runs, how it is configured, built, released and rolled back |
| Crosscutting concepts | Rules every part follows: errors, security, personal data, logging, configuration, testing |
| Decisions | Links to the decision records, not copies of them |
| Quality requirements | Measurable targets (time, load, availability) and how each is checked |
| Risks and debt | Known weaknesses, their consequences, and what would address them |
| Glossary | The project's terms and abbreviations |

Each section names its sources in the code. A section without a source is a hypothesis and says so.
