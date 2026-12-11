# Stack and the reasons for it

Rails and Flutter are "the first stack to explore, not a universal choice" ([plan](../implementation-plan.md)). Reasons come from decision records and from the maintainer's blog ([reasoning.md](reasoning.md)); where neither gives one, this page says so instead of inventing a rationale.

| Layer | Directory | Choice | Status |
| --- | --- | --- | --- |
| Backend | `api/` | Rails 8.1 API-only | Implemented, tested |
| Native | `app/` | Flutter (Linux desktop first; Android, Windows optional) | Implemented, tested; Android debug flow tried on one emulator |
| Web | `web/` | Go, Templ, HTMX, Alpine.js, Tailwind CSS | Implemented, tested, optional (`init --web`); not yet compared with an alternative stack |
| Alternative backend | `api/` | Phoenix | **Planned.** A skill exists; the generator and the box have no Elixir toolchain |
| Database | | PostgreSQL (default) or MariaDB | Implemented, tested |
| Environment | | Arch Linux in Distrobox on rootless Podman | Exercised on one host |

The directory names `api/`, `app/` and `web/` stay fixed whatever the technology behind them.

## The intended stack, and what is built

The maintainer's design note defines the target. Backend, web frontend and native frontend are **separate frameworks working separately**:

| Part | Intended technology | Built today |
| --- | --- | --- |
| Backend | Phoenix (Elixir) **or** Rails (Ruby) | Rails only |
| Web frontend | Go, Templ, HTMX, Alpine.js, Tailwind CSS | Yes, with `--web` |
| Native frontend | Flutter | Yes |

"For now" the maintainer uses Rails in API mode and Flutter for Mobile and Desktop. The note also reasons that a framework author's opinion means little when agents do the work, so each project starts with its own enforcement tooling (below) instead of relying on conventions alone.

### Tooling, and how much of the wishlist exists

The note lists about 150 tools across Rails, Flutter and shared categories: static analysis, security, supply chain, testing, type safety, contracts, architecture, database, performance, documentation, internationalization and reproducibility. It is a **candidate list**, not what is installed. Each tool is adopted only after checking its need, maintenance and what it adds; for example, the note's `dawnscanner`, `sorbet`, `packwerk` and `Semgrep` are not in the generated project, while `rubocop` (with Rails, performance, RSpec and thread-safety extensions), `brakeman`, `bundler-audit`, `reek`, `flog`, `flay`, `rubycritic`, `debride`, `rails_best_practices`, `simplecov`, `undercover`, `webmock`, `factory_trace`, `prop_check`, `committee`, `rswag`, `traceroute`, `database_consistency`, `active_record_doctor`, `strong_migrations`, `bullet`, `prosopite`, `yard`, `license_finder` and `cyclonedx-ruby` are. On the Flutter side the project uses `very_good_analysis`, `dart_code_linter`, `dependency_validator`, `very_good_cli`, `mocktail`, `kiri_check`, `mutation_test`, `alchemist`, `leak_tracker_flutter_testing`, `api_validator` and `import_rules`; and, shared, Gitleaks, OSV-Scanner, Syft, oasdiff, Mise, lockfiles and GitHub Actions. The exact set and the reason for each is in [decision 0003](../decisions/0003-api-quality-gems.md), [0004](../decisions/0004-flutter-quality-tools.md) and the generated `docs/tools.md`.

## Backend: Rails API

**What exists.** `rails new api --api` with Active Record, RSpec, and a `Note` model (title, up to 200 characters). Endpoints: `POST /notes` (201, or 422 with `{"errors": [...]}`) and `GET /notes` (oldest first). The contract is `api/openapi/v1.yml`, generated from the request specs by rswag and enforced by Committee, so the API cannot drift from its document. Rails parts the example does not need are skipped (mailer, Active Job, Active Storage, Action Cable, Solid, Kamal, Thruster).

**Why Rails.** From the maintainer's [SaaS post](reasoning.md#why-rails-and-flutter): a single monolith that holds business rules, data access and the API; its conventions and integrated tools (routes, database, tests, background jobs) give a reviewer an expected place to look in LLM-written code. The post says conventions do not make the code correct, so authorization, tenant isolation and error handling are still tested. No benchmark against other backends is recorded. What the project does record is how it works with the framework: use Rails' own generators and commands before writing code by hand ([`clitacks`](skills.md#required-for-any-change-to-code)).

**Quality gates.** Every check blocks on any finding. RSpec at 100% line and branch coverage, N+1 detection (Bullet, Prosopite), WebMock, RuboCop with Rails/performance/RSpec/thread-safety extensions, Brakeman, bundler-audit, Reek, Flog/Flay, RubyCritic at 95, Debride, Rails Best Practices, Traceroute, active_record_doctor, database_consistency, strong_migrations, YARD, license_finder, SBOM. Gem selection and each tool's reason: [decision 0003](../decisions/0003-api-quality-gems.md) and the generated `docs/tools.md`. Gems are pinned to exact versions and a gem release younger than 7 days is not picked.

**Authentication.** Not implemented. [Decision 0013](../decisions/0013-authentication.md) (proposed) compares the Rails authentication generator, Devise with `devise-jwt`, and a managed provider. Recommendation: build the smallest sign-up/sign-in/sign-out flow twice in a disposable project and decide on evidence.

**Alternative: Phoenix.** The `phoenix` skill (contexts, Ecto, JSON APIs) exists so that a project can use it, but nothing generates it. The open task is to compare it with a real alternative and add the toolchain with pinned checksums first.

## Native: Flutter

**What exists.** A Flutter app that talks to the API over HTTP only (`API_URL`, default `127.0.0.1:3000`), lists and creates notes, validates every field of each response and says which field is wrong, and shows a visible, retryable error when the API is unreachable. Linux desktop is the first target; `--android` and `--windows` add targets.

**Why Flutter.** One codebase compiled for several platforms avoids maintaining a different application per operating system. The same post lists the costs: per-platform work for integrations, permissions, accessibility and distribution, uneven plugin support, and native apps if deep OS integration is needed. One recorded consequence you should know: Flutter's documentation does not list Arch as a supported desktop platform (Debian and Ubuntu LTS are), so Flutter on this box rests on the project's own checks ([pilot definition](../decisions/0001-pilot.md)).

**Quality gates.** `dart format`, `flutter analyze` with very_good_analysis and import boundaries, dependency_validator, a license allow-list, dart_code_linter limits, 100% line coverage, golden images (alchemist), property tests (kiri_check), leak tracking, accessibility guidelines, a contract test of the fake API against `openapi/v1.yml`, mutation tests at 80% (pull requests in CI), and an OSV advisory scan (CI). Reasons: [decision 0004](../decisions/0004-flutter-quality-tools.md), [0002](../decisions/0002-dart-advisory-gate.md), [0006](../decisions/0006-dart-license-check.md).

**Platforms.** Android: debug build and notes flow on one emulator, headless and windowed; no physical device, release build or signing. Windows: built only by a GitHub runner when `--windows` is used. iOS: third-party routes (isim, xcross) were studied and neither has been shown to run a Flutter app ([decision 0008](../decisions/0008-ios-alternatives.md)). macOS and Flutter web are not covered.

## Web: Go, Templ, HTMX, Alpine, Tailwind

**Decision.** The SaaS post would render web pages from Rails with htmx, Alpine and Tailwind added only as needed. The Go and Templ client is a later maintainer decision of 2026-12-09, argued in an unpublished draft post ([reasoning.md](reasoning.md#why-go-templ-htmx-alpine-and-tailwind-fake-react)): Go and Templ as a presentation layer, possibly a BFF in front of the Rails API. The draft's own pilot was small and mixed, and no decision record with an alternative exists yet. Maintainer decision of 2026-12-09: add a server-rendered web client in `web/`. The `go-web` skill states its rules: prefer the standard library; edit `.templ` files and never the generated `_templ.go`; the server returns HTML fragments for HTMX and keeps a working full-page response; Alpine only holds local interface state; CSRF protection and authorization on every handler; no React, Next.js or client-side router.

**What has been done.** A throwaway prototype of the notes screen and a server-side load test ([evidence](../evidence/2026-12-09-web-load.md)). On one busy machine, Go and Templ with notes in memory served thousands of full pages per second, and in front of the real Rails API (development mode) Rails set the limit at roughly 65 to 90 requests per second. Browser cost, HTMX swaps, Alpine and Tailwind were **not** measured, and no alternative stack was measured. The result supports "the web layer is cheap", not "this stack is better".

**Checks.** [Decision 0016](../decisions/0016-web-quality-tools.md) (proposed) sets out a `web/tool/checks` as strict as the API's and the app's, without npm: golangci-lint with an explicit list of linters, templ and Tailwind output kept current, race-enabled tests, chromedp with axe-core in the box's Chromium, 100% coverage of hand-written code, govulncheck, go-licenses, and in CI osv-scanner (by module version and for the vendored scripts), gremlins mutation tests and an SBOM. A trial outside the box caught 20 of 20 injected defects ([evidence](../evidence/2026-12-09-web-checks-trial.md)).

**Status (checked 2026-12-10).** `init --web` generates it: the box has Go with a pinned checksum, `web/` has its own `tool/checks` and CI steps, and the pilot runs the web client against the live API. Still open ([task list](../todo.md)): comparing the stack with one real alternative.

## Database

PostgreSQL by default and MariaDB with `--database mysql` (maintainer decision, 2026-12-05, replacing an earlier SQLite choice). "MySQL" here means MariaDB and does not prove compatibility with Oracle's MySQL; CI uses `postgres:18` and `mariadb:11.8`. Servers run as your user on Unix sockets only, without passwords, started by `vibedevbox-db`. The generator claims a project's two databases (`_development`, `_test`) by creating them, so it never adopts or deletes data it did not create.

## Environment

Arch Linux with packages from one dated Arch Linux Archive snapshot, by the maintainer's decision. The trade-off is the Flutter support gap above; the alternative, Ubuntu 24.04, was built and passed the same pilot, and the choice is revisited if a Flutter failure traces to Arch. The recipe is distributed instead of an image so each person builds and adjusts it, as WebDevBox does. Every tool is pinned by version and checksum. Rootless Podman with Distrobox is the engine; Docker is not covered.

## Other recorded choices

| Choice | Reason in short | Record |
| --- | --- | --- |
| Dependencies added by each ecosystem's official CLI | Pins and lockfiles come from the tool, not from hand edits | [0010](../decisions/0010-dependencies-by-official-cli.md) |
| Fish as the interactive shell only | Scripts, CI and checks stay in Bash | [0009](../decisions/0009-box-shell.md) |
| Grype as the image scanner | Trivy did not recognize Arch packages; Grype did | [0007](../decisions/0007-image-vulnerability-scanner.md) |
| CI as a graph of small jobs, and a tag-driven release | One serial job took 17 to 22 minutes and gave one result for unrelated causes | [0005](../decisions/0005-ci-graph.md) |
| ai-jail for unattended agents | Protects against mistakes, not hostile code | [0011](../decisions/0011-agent-environment.md) |
