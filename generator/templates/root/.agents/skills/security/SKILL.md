---
name: security
description: "Authentication, authorization, sessions, secrets, user input, uploads, outbound requests, webhooks and dependencies. Use when a change crosses a trust boundary, even if security is not mentioned."
---

# Security

First say what is protected, from whom, and where untrusted data enters.

- Authorize on the server for every object and action; test that another account is refused.
- Use the framework's authentication, password hashing, CSRF protection and escaping. Do not write cryptography or session handling.
- Parameterize queries and commands; never build a shell string or SQL from input.
- Allow-list file types, redirect targets and outbound hosts. Limit sizes, and rates on login, signup, reset and expensive endpoints.
- Do not reveal whether an account exists.
- Secrets stay out of code, logs, URLs and error messages.
- Verify webhook signatures and reject replays.
- A new dependency is code you will run: check need, source, maintenance, install scripts and advisories, and ask first.

Changing authentication or authorization needs a person's authorization. Passing scanners is not proof of security.
