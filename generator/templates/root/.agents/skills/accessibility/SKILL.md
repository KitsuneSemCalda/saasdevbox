---
name: accessibility
description: "Keyboard, screen reader, contrast, focus, text scaling and motion for web and native interfaces. Use with any interface change."
---

# Accessibility

- Native elements and widgets first: a real button, label, list or heading.
- Everything works with the keyboard, in a sensible order, with visible focus; dialogs give it back.
- Controls and images that carry meaning have names (`label`, `alt`, Flutter `Semantics`).
- Never color alone for meaning. Contrast at least 4.5:1 for text and 3:1 for large text and controls (WCAG 2.2 AA).
- Text can grow to 200% without loss; touch targets are large enough; respect reduced motion.
- Errors are announced and tied to their field.
- Test with what exists (Flutter's `meetsGuideline`, an automated checker), then say that automation covers only part and that no screen reader was used unless one was.

For web-specific criteria and techniques, see the [W3C WCAG 2.2 quick reference](https://www.w3.org/WAI/WCAG22/quickref/). For an initial web review, [W3C Easy Checks](https://www.w3.org/WAI/test-evaluate/preliminary/) explains the limits of its checks.
