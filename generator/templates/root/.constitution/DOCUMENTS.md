# Documents

Which document holds what, when to read it and when to update it. Read one when the task touches what it covers; do not read them all.

A document that is still a template (`[FILL IN]`) is unwritten, not decided: do not treat it as a requirement. Draft what the code and the request support, mark what a person must decide, and ask. Never claim that a legal document makes the product compliant.

## Kept as code or elsewhere

| Where | What | Update when |
| --- | --- | --- |
| `api/openapi/v1.yml` | API contract, generated from the request specs | The API changes (see `ARCHITECTURE.md`) |
| `api/db/schema.rb` | Database schema, written by migrations | A migration runs; never edit by hand |
| `docs/decisions/` | Decision records | A significant decision is made |
| `.knowledge-library/` | Research, sources, experiments and their evidence; not official documentation (`RESEARCH.md`) | Research runs, or a finding stops holding |
| `AGENTS.md` and `.constitution/` | Rules for agents | The way of working changes |
| `docs/checks.md`, `docs/tools.md` | What blocks and why | A check or tool changes |

## Templates in `docs/`

| File | Document | Update when | Owner |
| --- | --- | --- | --- |
| `docs/product/context.md` | Project context: product, customers, business model, places, personal data (answers given at generation) | Any of those changes | Person |
| `docs/product/prd.md` | Product requirements (PRD) | Scope or users change | Person |
| `docs/product/trd.md` | Technical requirements (TRD) | A requirement, the stack or a limit changes | Person |
| `docs/product/user-flows.md` | User flows | A screen, state or step changes | Person |
| `docs/product/plan.md` | Plan | Work starts, finishes or is re-ordered | Person |
| `docs/engineering/design-system.md` | Design system | A token or shared component is added or changed | Person (agent drafts) |
| `docs/engineering/error-map.md` | Error map | An error response is added, changed or removed | Person (agent drafts) |
| `docs/engineering/test-plan.md` | Test plan | A risk, feature or check changes | Person (agent drafts) |
| `docs/engineering/rollback-plan.md` | Rollback plan | Deploy steps or migrations change | Person (agent drafts) |
| `docs/engineering/secrets-map.md` | Secrets map | A secret, key or credential is added, moved or rotated | Person (agent drafts) |
| `docs/engineering/security-checklist.md` | Security checklist | Before each release and after a change to accounts, authorization, billing or personal data | Person (agent drafts) |
| `docs/privacy/privacy-policy.md` | Privacy policy | Data collected, a purpose, a processor or a retention period changes | Person, with legal review |
| `docs/privacy/terms-of-use.md` | Terms of use | Features, pricing, liability or acceptable use change | Person, with legal review |
| `docs/privacy/consent-record.md` | Proof of acceptance | A document version, the acceptance flow or consent wording changes | Person, with legal review |
| `docs/privacy/legal-basis.md` | Legal basis | A new use of personal data | Person, with legal review |
| `docs/privacy/processing-register.md` | Record of processing | Any change to data, purpose, recipients or retention | Person, with legal review |
| `docs/privacy/impact-assessment.md` | Impact assessment (DPIA/RIPD) | The risky processing changes | Person, with legal review |
| `docs/privacy/processor-agreements.md` | Processor agreements | A provider is added, removed or changes what it receives | Person, with legal review |
| `docs/privacy/breach-plan.md` | Data breach plan | The team, providers or the regulator's rules change | Person, with legal review |
| `docs/privacy/contact-channel.md` | Contact channel | The person, address or role changes | Person, with legal review |
| `docs/privacy/data-subject-requests.md` | Requests from people | A right, an identity check or a deadline changes | Person, with legal review |
| `docs/privacy/retention-and-disposal.md` | Retention and disposal | A new kind of data, a backup policy or a deletion job changes | Person, with legal review |
| `docs/privacy/parental-consent.md` | Parental consent | The age rules or the verification flow changes | Person, with legal review |
| `docs/privacy/access-log.md` | Access log | Logging, retention or who has access changes | Person, with legal review |

Owner is who approves the content. An agent may draft any of them; none is final until its owner reviews it. If the product has no children as users or uses no high-risk processing, delete `parental-consent.md` or `impact-assessment.md` and note why in a decision record.
