---
name: privacy-assessment
description: "Impact assessment (DPIA/RIPD) and record of processing activities. Use for high-risk processing (sensitive or children's data, large scale, profiling, automated decisions, monitoring) or when asked for these documents."
---

# Privacy assessment

Decide first whether the report is required or a good practice. Resolução CD/ANPD 2/2022 art. 4 defines high risk by criteria; its text could not be read on 2026-12-09, so confirm it. Other libraries report that it needs at least one general criterion (large scale; significant effect on rights) and one specific criterion (new technology; surveillance of public areas; decisions made only by automated processing, including profiling; sensitive, children's, adolescents' or elderly people's data). Treat that as a lead to verify. GDPR art. 35 has its own test. Say which one applied.

Draft from what the code does, in `docs/privacy/`:

- Processing: data, people, purpose, lawful basis (as a person decided it), recipients, transfers, retention.
- Necessity: could the purpose be met with less?
- Risks to the people, not to the company: likelihood, severity, the existing control and where it is in the code, remaining risk. Check linking and re-identification, inferring sensitive traits, leaks through logs, SDKs and prompts, purpose creep, misleading interfaces, and, with automated decisions or a model, bias and data sent to outside providers.
- Open questions and who decides.

Mark each statement as observed in the code, told by a person, or assumed. This is a draft for the accountable person or a lawyer; you cannot approve it or declare compliance.

For a Brazilian assessment, the [ANPD's questions and answers about RIPD](https://www.gov.br/anpd/pt-br/canais_atendimento/agente-de-tratamento/relatorio-de-impacto-a-protecao-de-dados-pessoais-ripd) can help identify information to discuss with the responsible person. Check the current applicable requirements rather than treating the guidance as a determination for every jurisdiction.
