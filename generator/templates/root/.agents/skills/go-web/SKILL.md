---
name: go-web
description: "Server-rendered web with Go, templ, HTMX, Alpine.js and Tailwind CSS. Use only in a project built that way. Do not introduce React, Next.js or a client-side router."
---

# Go web

- Prefer the standard library (`net/http`, `database/sql`) and the templating the project has.
- templ: edit `.templ`, run `templ generate`, never edit generated `_templ.go`.
- HTMX: the server returns HTML fragments; keep a working full-page response and correct status codes. Use `HX-Request` only to choose the fragment.
- Alpine is for local interface state; data and rules stay on the server.
- Tailwind: reuse the project's tokens and components; write class names whole so the compiler sees them.
- State-changing requests need CSRF protection and authorization on every handler, fragments included.
- Keyboard, focus and live-region behavior must survive swaps.
- Verify with `gofmt`, `go vet`, `go test ./...` and the project's checks.

For fragment requests, response handling and swaps, the [htmx documentation](https://htmx.org/docs/) is useful; check it against the project's installed version.
