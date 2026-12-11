---
name: visual-verification
description: "Confirm that a changed interface renders and behaves: screenshots, goldens, end-to-end runs. Use after an interface change, before calling it done."
---

# Visual verification

- Run the real interface or a rendering test: Flutter widget and golden tests, `script/e2e`, a browser for web.
- Look at the image. A passing build does not show what the screen looks like.
- Check the states and sizes the change affects.
- Update a golden or snapshot only after seeing that the new one is right.
- Compare with the previous appearance for regressions elsewhere.

If nothing can render here, say that the interface was not seen.

For Flutter golden comparisons, see the [Flutter golden matcher reference](https://api.flutter.dev/flutter/flutter_test/matchesGoldenFile.html), including its platform and font limitations; use the documentation matching the project's SDK.
