---
name: ui-design
description: "Design and check user-facing interfaces for usability, visual hierarchy, interaction, responsive behavior and design-system consistency on web and native. Use for any interface change."
---

# Interface design

Identify the user, task and context, and whether the interface is operational software (dashboard, admin, productivity), a native app, or a marketing page. Check the existing flow and constraints before choosing a design.

- Use the existing design system, theme and components, then the platform's. A new token or component needs a reason.
- Operational screens: density, scanning, consistent placement, keyboard use. No hero sections, decorative motion or marketing copy.
- Native: follow the platform's conventions for navigation, input, windows and back.
- Marketing pages only: a stronger visual identity, still with real content and speed.
- One primary action; spacing and type before color and borders.
- Design the loading, empty, error, long-text and no-permission states.
- Check narrow and wide sizes, and large text.
- No invented testimonials, numbers or logos.

## Check the experience

Walk through the affected user goal, including the entry point, primary action and outcome. Check that labels and controls make available actions clear, related information is grouped, feedback follows actions, and users can recognize and recover from errors without losing work. Check navigation and consistency with the rest of the product and the platform. Exercise relevant loading, empty, error and success states, as well as the sizes and input methods the change affects.

Use the actual interface or an appropriate rendering or interaction test where available; apply `accessibility` and `visual-verification` for their specific checks. Describe what was exercised, in which environment, and any states or user research that could not be checked. A visual snapshot or automated accessibility check alone does not establish usability; report observed problems and their impact rather than claiming broad UX validation.

## Focused references

Read only what the affected task needs:

- [Usability](references/usability.md): evaluating a user journey, making actions understandable and reporting observed friction.
- [Interaction](references/interaction.md): form submission, asynchronous feedback, errors and recovery.
- [Visual design](references/visual-design.md): hierarchy, density, responsive layouts and content-driven verification.

For keyboard, assistive technology, contrast, scaling and motion use the existing `accessibility` skill; for rendering and visual checks use `visual-verification`. Their checks are not replaced by these references.

For examples of documented interface patterns and their research context, see the [GOV.UK Design System](https://design-system.service.gov.uk/get-started/); adapt examples to the product and platform.
