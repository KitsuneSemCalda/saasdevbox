# Architecture

- `api/`: Rails API with a `__DATABASE__` database.
- `app/`: Flutter Linux desktop client. It reaches the API over HTTP only.
__WEB_ARCHITECTURE__
- `api/openapi/v1.yml`: the contract between the API and its clients, generated from the API's request specs. The Flutter client's tests check their fake API against it. A change that breaks existing clients needs authorization.

Record significant decisions in `docs/decisions/`, with an alternative considered and when to revisit.
