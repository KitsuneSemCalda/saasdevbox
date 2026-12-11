---
name: rails-api
description: "Rails API-only work: endpoints, models, Active Record, jobs, specs. Use when the change is in a Rails application. Not for other backends."
---

# Rails API

- Start from generators (`bin/rails generate ... --pretend` first) and delete the files you do not need.
- Constraints belong in the database too: `null: false`, unique indexes, foreign keys. A uniqueness validation alone races.
- Permit parameters explicitly. Scope every lookup of owned data to the current account or user (`current_account.notes.find`), never `Note.find(params[:id])`.
- Keep responses under the contract (`openapi/` when present) and test requests, including the failure statuses.
- Watch N+1 queries; load what a collection renders. Paginate lists.
- Jobs can run twice: make them idempotent and pass ids, not objects.
- Migrations on existing data: see `data-migrations`.
- The project's `bin/checks` decides; do not silence it.

For API-only behavior and configuration, the [Rails API application guide](https://guides.rubyonrails.org/api_app.html) is useful; select the project's Rails version.
