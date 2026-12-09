---
name: api-design
description: "Design or change a contract between parts: HTTP endpoints, payloads, error formats, public interfaces, versioning. Use when a client or another module will depend on the shape."
---

# API design

- Write down who calls it and what they need; copy the project's conventions for names, errors, pagination and versioning.
- The contract file is the source; generate clients or checks from it where tooling exists.
- Validate at the boundary. One error shape, with a stable code and no internal details.
- Decide what repeats safely: a create or payment that can be retried needs an idempotency key or a natural unique constraint.
- Bound every list and input size.
- Every field returned is a promise and may leak data: return what is used.
- Adding optional fields is compatible; removing, renaming, retyping or tightening is breaking and needs authorization.
- Test success, invalid input, unauthorized, other-owner and not-found cases.
