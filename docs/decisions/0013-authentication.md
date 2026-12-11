# 0013: Authentication for the generated API (proposed)

Date: 2026-12-09. Status: **proposed; nothing is implemented.** The maintainer asked for a comparison that treats Devise as the leading candidate. This record says what the primary sources support and where they push back.

## Context

The generated project is a Rails API (`--api`) with Flutter clients (Linux desktop, optionally Android). The notes example has no authentication. A real service needs sign-up, sign-in, sign-out, token or session lifecycle, revocation and password recovery ([todo](../todo.md), section 4). Clients are not browsers: a Flutter app keeps credentials itself, so it needs something it can send on every request.

## Options compared

Facts read on 2026-12-09 from the projects' own repositories and the Rails source at tag `v8.1.4.1`. Nothing here was run.

| | Rails authentication generator | Devise | Managed provider |
| --- | --- | --- | --- |
| What it is | `bin/rails generate authentication --api`, part of Rails 8.1.4.1 (the option exists at that tag) | `devise` 5.0.4 (2026-05-08, MIT, pushed 2026-10), for Rails 7 and later | An external service the API trusts |
| How a client proves identity | A `Session` row and a signed cookie `session_id` (`cookies.signed`) | Cookies by default. Its README says API-only apps do not support cookie authentication and that Devise is only "somewhat" able to handle API mode, "as we still don't know the full extent of this compatibility". For tokens it points to HTTP Basic, or to the separate gem `devise-jwt` | Provider-issued tokens |
| Revocation | Delete the `Session` row: immediate | With `devise-jwt` 0.11.0 (2026-01-14, MIT, pushed 2026-06), a revocation strategy is required (allowlist or denylist, in the database); without one a token lives until it expires | The provider's |
| New dependencies | None | `devise`, `devise-jwt`, and their dependencies (Warden, JWT) | An SDK or JWKS validation, plus an account and a contract |
| Fit with the "pin every gem, review every dependency" rule of this project | Best | Two more gems to inventory, review and update | A vendor, not a gem |
| Features beyond login | Password reset by mail only; no confirmation, lockout or MFA | Confirmable, Lockable, Recoverable, Trackable, OmniAuth; MFA needs another gem | Usually all of them |

## What the evidence says about the Devise choice

- Devise's strength (many ready modules, a long record, 24k stars) is largely for server-rendered Rails with cookies. Here the client is Flutter, so the project would depend on `devise` **and** `devise-jwt`, a smaller project maintained by one author, and would still choose and test a revocation strategy.
- The Rails generator with `--api` leaves out views but still issues a cookie. A Flutter client can store and send a cookie, or the generated `Authentication` concern can read an `Authorization: Bearer <session id>` header instead; neither is written or tested.
- Neither option has been tried with this project's checks (RuboCop, Brakeman, mutation tests on the Flutter side, the OpenAPI contract). Which one passes them with the least extra code is unknown.

## Recommendation

Do not adopt either yet. Build the smallest sign-up, sign-in and sign-out flow twice in a disposable project, against the same acceptance tests: Rails generator (session id sent as a bearer token) and Devise with `devise-jwt` and an allowlist. Compare lines added, new gems and transitive dependencies, what the existing checks say, revocation after sign-out, and the Flutter client changes. Choose Devise if the Rails generator cannot meet the lifecycle requirements (lockout, confirmation, OmniAuth) without rebuilding them. A managed provider stays the answer if the project must not hold password hashes at all, which is a product decision for the maintainer.

## Consequences if Devise is chosen

- Two gems enter `LOADED_GEMS` in the generator, with the usual pins, license check and review of their install code.
- Every authenticated endpoint, the OpenAPI document and the Flutter client change; the client stores a token, which opens the `flutter_secure_storage` question in the todo.
- Cross-account access must be tested on every endpoint (`.constitution/PARANOID_ROUTING.md`).

## Revisit

When a real service needs MFA, OmniAuth, or an enterprise login; when `devise-jwt` stops being maintained; or when the prototype shows one option costing clearly more.
