---
name: children-data
description: "Children and adolescents as users: age, parental consent, limits on what is collected, profiling and advertising. Use when the product may be used by anyone under 18, even if it is not aimed at them."
---

# Children's data

Stop and ask before collecting anything about a person who may be under 18. The decisions below belong to a person and a lawyer.

1. Decide whether minors can use the product at all. If not, say how that is enforced; a checkbox is weak. Record the decision in `docs/decisions/`.
2. If they can, collect only what the service needs. Do not make the use of a game or application depend on more data (LGPD art. 14 §4).
3. A child's data (under 12 in Brazil's child statute, which a person must confirm) needs specific, prominent consent from a parent or guardian, and reasonable efforts to check who gave it (art. 14 §1 and §5). Without it, the data may only be used once to contact the parents or to protect the child, and is not passed on (§3). Adolescents are handled by the best-interest rule (art. 14 caput) and the lawful bases; ask which applies.
4. No profiling, advertising targeted at them, or sharing with third parties unless a person has decided it with legal advice.
5. Explain in simple, clear language aimed at the age (art. 14 §6), and give guardians a way to see, correct and delete.
6. Record the consent as events (who, which text version, when), and test that withdrawal stops the processing.
7. Fill in `docs/privacy/parental-consent.md`, and ask for an impact assessment (`privacy-assessment`): children's data is a high-risk factor.

Brazil also has the ECA Digital (Lei 15.211/2025) with duties on age checking, parental supervision, game mechanics and advertising. Its text could not be read on 2026-12-09, and the ANPD's page about it is only a summary. Read the law and the ANPD's current guidance before stating what it requires, and say which of them applies to this product.
