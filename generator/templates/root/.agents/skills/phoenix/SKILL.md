---
name: phoenix
description: "Phoenix and Elixir work: contexts, Ecto, controllers, JSON APIs, OTP processes. Use only in an Elixir project."
---

# Phoenix

- Use Mix generators (`mix help`, `mix phx.gen.*`, `mix ecto.gen.migration`) and trim what they create.
- Web code calls contexts; contexts own queries and changesets.
- Cast only permitted fields; enforce uniqueness and references with database constraints and `unique_constraint`/`foreign_key_constraint`.
- Scope queries to the current user or account inside the context, not in the controller.
- Preload associations instead of querying per row.
- Let supervised processes crash on bugs; return tagged tuples for expected failures. Do not add a GenServer to hold what the database or a function can.
- Verify with `mix format --check-formatted`, `mix compile --warnings-as-errors`, `mix test` and whatever else the project runs.

For context boundaries and generators, the [Phoenix contexts guide](https://phoenix.hexdocs.pm/contexts.html) is useful; select the project's Phoenix version.
