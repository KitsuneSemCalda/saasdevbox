---
name: personal-data
description: "Anything that collects, stores, shows, logs, exports or shares information about a person: signup, profiles, contacts, analytics, uploads, third-party services. Use even when nobody mentions privacy."
---

# Personal data

While designing, not afterwards:

- List the fields, whose they are, why each is needed, where it goes and who can read it. Do not collect what has no use.
- Sensitive data (health, biometrics, religion, politics, sexual life, ethnicity, union membership): stop and ask. Children's data: stop and use `children-data`.
- Which law applies depends on where the people and the organization are. Ask; do not assume LGPD or GDPR.
- Each purpose needs a lawful basis. Consent is only one of them (LGPD arts. 7 and 11, GDPR art. 6); choosing is a person's decision, and consent must be recorded and revocable.
- Technical controls: server-side access control, minimization in responses and logs, encryption in transit, no real data in tests or fixtures, a way to export and delete.
- New processors or transfers abroad (hosting, email, analytics, AI APIs) need a person's approval. For each one record its role (processor or independent controller), what it receives, where it runs and the agreement, in `docs/privacy/processor-agreements.md`.
- Consent is a record, not a flag: who, which version of which text, when, how, and each withdrawal, as events that are only appended.
- Children and adolescents: use `children-data`.

Say in your result which data is processed and which decisions are open for a person or a lawyer. Passing checks is not legal compliance. For deletion, retention and requests use `data-lifecycle`. Read `references/law.md` before citing a rule.

For Brazilian processing, the [ANPD guide to controllers, processors and data protection officers](https://www.gov.br/anpd/pt-br/centrais-de-conteudo/materiais-educativos-e-publicacoes/guia-orientativo-para-definicoes-dos-agentes-de-tratamento-de-dados-pessoais-e-do-encarregado) can inform a review of each party's role. Confirm applicable law and the actual arrangements with the accountable person.
