# 0016: Quality, security and test tools for the generated `web/` client

Date: 2026-12-09. Status: **implemented as `saasdevbox new --web`; checks pass in the box and in the pilot (PostgreSQL run, 2026-12-09), with the client served against the live API.** Earlier: trialled outside the box. Requested by the maintainer, who asked for `web/` to have checks as strong as `api/` and `app/`. Companion to [0003](0003-api-quality-gems.md) and [0004](0004-flutter-quality-tools.md). Evidence: [the trial](../evidence/2026-12-09-web-checks-trial.md).

## Context

`web/` is planned as a Go and Templ presentation layer with HTMX, Alpine.js and Tailwind CSS, possibly a BFF in front of the Rails API (the maintainer's decision; see [the guide](../guide/reasoning.md#why-go-templ-htmx-alpine-and-tailwind-fake-react)). The generator does not create it yet and the box has no Go. Before building it, the maintainer asked for this research and decided on 2026-12-09 that **`web/` has no npm**: Tailwind's standalone CLI builds the CSS, and htmx and Alpine are vendored files with pinned versions and checksums. That decision follows the maintainer's [supply-chain post](../guide/reasoning.md#supply-chain): fewer transitive packages and no install-time scripts from a JavaScript registry.

## Decision

`web/tool/checks`, one entry point like `api/bin/checks` and `app/tool/checks`, that stops at the first failure and blocks on any finding:

| Concern | Tool | Why this one |
| --- | --- | --- |
| Modules | `go mod verify`, `go mod tidy -diff` | Part of Go; `go.sum` is checked against the checksum database |
| Vendored scripts | `sha256sum -c` against a checked-in list | Nothing else notices a changed file |
| Generated code | `templ generate` and `tailwindcss`, comparing hashes before and after | A stale `_templ.go` or CSS file would ship code nobody reviewed |
| Format | `templ fmt -fail`, gofumpt and goimports through `golangci-lint fmt` | One tool for Go formatting and lint |
| Lint | golangci-lint 2.x with an **explicit** list of linters, including staticcheck, gosec, errorlint, noctx, bodyclose, revive, gocritic, wrapcheck, and complexity limits matching the app's (cyclomatic 10, nesting 4, 50 lines per function) | Bundles the maintained Go analysers in one pinned binary; an explicit list keeps upgrades from changing what blocks |
| Exceptions | `nolintlint` requiring a linter name and a reason | The narrowest exception the tool allows, as in `docs/checks.md` |
| Dead code | `deadcode` (`golang.org/x/tools`) | Whole-program reachability, beyond the `unused` linter |
| Tests | `go test -race`, `httptest` for handlers and the API client | Standard library; the race detector finds unsynchronised state |
| Browser | chromedp driving the box's Chromium | Pure Go, no Node and no downloaded browser; the alternatives are below |
| Accessibility | axe-core, vendored and injected by the browser test | The same engine as most audits; works without npm |
| Coverage | 100% of statements in hand-written code (`*_templ.go` and `main.go` excluded) | Same bar as the API and the app; templ's generated write-error branches cannot be covered |
| Advisories (local) | `govulncheck` | Official; reports vulnerabilities the code calls |
| Licenses | `go-licenses check` with the app's allow-list | Reads the shipped module graph |

CI only, beside the existing steps:

| Concern | Tool |
| --- | --- |
| Advisories by version | `osv-scanner scan source --no-call-analysis=go` on `web/go.mod`, so a vulnerable module fails even when no call reaches it (the policy `bundler-audit` already applies to gems) |
| Vendored scripts' advisories | osv-scanner on a checked-in CycloneDX file (`web/static/vendor.cdx.json`) with the npm purls of htmx, Alpine and axe-core, generated from the same list as the checksums so they cannot disagree |
| Mutation tests | gremlins, efficacy at least 80%, generated code excluded (pull requests, as for the app) |
| SBOM | syft, plus the vendored-scripts file (syft does not see vendored files) |
| Secrets | gitleaks, already run for the whole repository |

The Go toolchain and every tool above are pinned by version and checksum, in the box (Go from the Arch snapshot or the official release) and through `mise.lock` for CI, as [0010](0010-dependencies-by-official-cli.md) does for the other ecosystems. htmx starts at 4.x, the maintained major version; the template must show 4xx and 5xx responses to the user, because htmx 4 swaps them by default.

## Alternatives

- **npm with a lockfile** (Tailwind's npm package, htmx and Alpine from the registry, ESLint, Playwright): a larger tool ecosystem, `npm audit` for free and the usual layout, at the cost of a JavaScript dependency tree and install scripts. Rejected by the maintainer's decision above; revisit if a needed tool exists only on npm.
- **Playwright** (through playwright-go) instead of chromedp: richer assertions and several browsers, but it downloads a Node driver and its own browsers. **go-rod**: last release in July 2024. chromedp released on the day of the trial.
- **golangci-lint `default: all`**: 117 linters, mostly style findings, and a moving target. **staticcheck alone**: no gosec, no complexity limits.
- **go-mutesting** (avito-tech): last release December 2025; gremlins is maintained and has thresholds and file exclusion.
- **`gorilla/csrf`** for CSRF: last release April 2025; Go's `net/http.CrossOriginProtection` (Go 1.25 and later) covers same-origin browser requests without tokens. Requests that carry neither `Sec-Fetch-Site` nor `Origin` are allowed, so non-browser clients must be authenticated by other means.
- **A Go HTML validator or the Nu Html Checker** (Java): not tried; left as a gap.

## Consequences

- Five more binaries to pin and update (golangci-lint, templ, gremlins, go-licenses, deadcode), the Tailwind CLI (about 109 MB), and three vendored scripts whose updates nobody announces. The vendored list and its CycloneDX file need a review date, like the skills.
- golangci-lint and go-test-coverage are GPL-3.0. Running them in CI does not license the project's code; go-test-coverage was not adopted anyway (a short `awk` over `go tool cover` does the job).
- Errors that the server returns as HTML must be designed with htmx 4's swapping in mind, and tested in the browser.
- `tool/checks` took about 13 seconds on the trial's screen. A real `web/` will be slower, mostly in the browser tests.

## Not covered

HTML validity, Alpine expressions, visual regressions, keyboard behaviour after a swap, the contract with `api/openapi/v1.yml` (the client was tested against a fake), and anything inside the box or on a runner. See the evidence.

## Revisit

When `web/` is generated and these checks run in the box and on GitHub; when a vendored script or tool has no release for six months; when an npm-only tool becomes necessary; or when the browser tests take more than a minute.
