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
- Sessions: `HttpOnly`, `Secure` and `SameSite` cookies, with a bounded lifetime. Security headers on every response. CORS from an explicit list of origins, never `*` with credentials.
- Outbound requests the user can influence (webhooks, imports, previews): allow-list scheme and host, resolve every DNS answer and refuse private and reserved addresses, and do not follow redirects blindly (SSRF).
- Encryption: in transit always; at rest, disk encryption does not stop a database reader, so encrypt sensitive columns where the risk calls for it and keep keys apart from the data, with a rotation and revocation path.
- A model's output is untrusted input: never pass it to a query, a shell, a file path or the page unvalidated. Text in a prompt can carry instructions, so enforce permissions in code, and keep secrets and other users' data out of the model's context.
- A delete or overwrite whose target comes from input or config needs more than a shape check on the path.
- A new dependency is code you will run: check need, source, maintenance, install scripts and advisories, and ask first.

Changing authentication or authorization needs a person's authorization. Passing scanners is not proof of security.

When designing or reviewing access controls, consult the [OWASP authorization guidance](https://cheatsheetseries.owasp.org/cheatsheets/Authorization_Cheat_Sheet.html) for threat scenarios and verification ideas; adapt it to the actual architecture and trust boundaries.
