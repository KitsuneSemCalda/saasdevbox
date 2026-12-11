# Interaction and recovery

Trace the affected action from initiation through pending, success and failure. Identify which transitions can take time, fail, be repeated or lose user input. Check the behavior against the actual application contract, not just a mock's assumed behavior.

- Explain what an action will do when its effect is consequential or unclear. Choose confirmation, undo or neither according to reversibility and harm; confirmation alone does not make an operation safe.
- Give feedback appropriate to the operation: show pending work where a delay matters, then a recognizable result or an actionable failure. Do not report success before the operation has succeeded.
- For forms, make required information and constraints understandable. On validation failure associate the message with the relevant input and preserve safe user-entered values. Distinguish invalid input, lost connectivity and insufficient permission when their remedies differ.
- Consider repeated activation, navigation away, interrupted requests and retry where they can change state. The interface must not promise safe retries unless the underlying operation supports them.
- Follow platform behavior for focus and keyboard interactions. Apply the existing `accessibility` skill to implementation and checking; a visually correct control alone is not evidence it is operable.

Exercise representative success, failure and retry paths in a suitable environment, using isolated services and fictitious data where possible. Follow project authorization rules before actions with external or irreversible effects; do not repeat real transactions to test a retry without authorization. Record any unavailable backend or platform and avoid treating a fake service as proof of a live integration.

References: [GOV.UK Design System, recovery from validation errors](https://design-system.service.gov.uk/patterns/validation/); [W3C, keyboard interface practices](https://www.w3.org/WAI/ARIA/apg/practices/keyboard-interface/). Adapt the patterns to the product and platform rather than assuming every detail applies everywhere.
