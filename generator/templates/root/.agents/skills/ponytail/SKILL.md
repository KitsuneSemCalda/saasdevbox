---
name: ponytail
description: "The smallest complete solution. Use for every task that writes, changes, reviews or designs code, or adds a dependency. Not for questions that change nothing."
---

# Ponytail

Solve the whole problem with the least new code.

Before writing, read the code the task touches and list what the change must reach: callers, tests, fixtures, config, documents.

Take the first option that fully works:

1. Does it need to exist? Leave out features and flexibility nobody asked for, and say so in one line.
2. Something this project already has.
3. The standard library, the framework or the platform.
4. A dependency already installed.
5. Only then, the minimum new code.

- Finish the change: what it breaks is part of it.
- Fix a bug at its root, once, after finding every caller.
- No abstraction, option or wrapper for later. Deleting beats adding.
- New logic with a branch, money or security leaves a test behind.
- A deliberate shortcut gets a comment: its limit and when to replace it.

Never cut validation at trust boundaries, handling that prevents data loss, security, privacy, accessibility, required checks or anything asked for. Smaller is not the goal when it is less correct.
