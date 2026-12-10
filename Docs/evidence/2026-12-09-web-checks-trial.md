# Quality checks for a Go, Templ, HTMX, Alpine and Tailwind client (trial)

Date: 2026-12-09. Requested by the maintainer as research before building `web/` ([decision 0016](../decisions/0016-web-quality-tools.md)). **A throwaway trial, not the generator's `web/`.** Source, configuration and the defect script: [2026-12-09-web-checks-trial/](2026-12-09-web-checks-trial/). To reproduce, put the tools below on `PATH`, download the three scripts at the versions listed into `static/` and `testdata/` (their checksums are in the `SHA256SUMS` files), run `templ generate` and the Tailwind build, commit, and run `tool/checks`, then `python3 -I defects.py .`.

## Conditions

One host (8 threads, Intel i5-1135G7, Arch, busy with other work: load average 6 to 11), **outside the box**, which has no Go. Go 1.27.4, Chromium from the host. The notes screen of the [load prototype](2026-12-09-web-load.md), reworked to be testable: a `newHandler` function, the store behind an interface, `net/http`'s `CrossOriginProtection` for CSRF, and htmx, Alpine and the CSS served from the binary instead of CDNs.

| Tool | Version | Obtained from | Checked |
| --- | --- | --- | --- |
| golangci-lint | 2.16.0 (bundles staticcheck, gosec, revive and others) | GitHub release | sha256 against the release's checksum file |
| templ | 0.3.1118 | `go install` | Go checksum database |
| govulncheck | 1.10.0 (`golang.org/x/vuln`) | `go install` | Go checksum database |
| gremlins | 0.8.0 | `go install` | Go checksum database |
| go-licenses | 2.0.1 | `go install` | Go checksum database |
| deadcode | `golang.org/x/tools`, latest on that day | `go install` | Go checksum database |
| Tailwind CSS standalone CLI | 4.3.5 | GitHub release | sha256 against the release's `sha256sums.txt` |
| htmx, Alpine.js, axe-core | 4.0.2, 3.17.6, 4.14.1 | jsDelivr (npm tarball contents) | sha256 recorded here only; no publisher signature checked |
| chromedp | 0.24.8 (test dependency) | Go module | `go.sum` |
| osv-scanner, syft, gitleaks | 2.7.1, 1.57.2, 8.30.1 | already pinned by the project | |

## What `tool/checks` runs

In order, stopping at the first failure, like `api/bin/checks` and `app/tool/checks`:

1. `go mod verify` and `go mod tidy -diff`
2. The vendored scripts against `SHA256SUMS`
3. `templ generate` and `tailwindcss` leave `*_templ.go` and `static/app.css` unchanged
4. `templ fmt -fail`, `golangci-lint fmt --diff` (gofumpt, goimports)
5. `golangci-lint run` with an explicit list of 27 linters (`.golangci.yml`)
6. `deadcode -test`
7. `go test -race -tags browser` (handlers, the API client against a fake server, the page in headless Chromium through chromedp, and axe-core)
8. 100% statement coverage of hand-written code (`*_templ.go` and `main.go` excluded)
9. `govulncheck` (reachable vulnerabilities)
10. `go-licenses check` with an allow-list (MIT, BSD-2-Clause, BSD-3-Clause, Apache-2.0), shipped modules only

Clean run: 12, 14 and 13 seconds. Mutation testing (`gremlins`, efficacy threshold 80%, generated code and `main.go` excluded): 16 of 16 mutants killed, 5 seconds.

## Controlled defects

`defects.py` injects one defect at a time into the clean commit and runs `tool/checks`. From defect 6 on, it first runs `templ generate`, the CSS build and the formatters, as a developer would, so that a defect is not caught only by a stale or unformatted file.

| Defect | Caught by |
| --- | --- |
| Unused module in `go.mod` | `go mod tidy -diff` |
| Vendored `htmx.min.js` changed | checksums |
| `.templ` edited, not regenerated | generated files |
| New Tailwind class, CSS not rebuilt | generated files |
| Unformatted Go | format |
| An error ignored (`list, _ :=`) | tests (errcheck does not flag `_` by default) |
| A shell command built from form input | lint (gosec) |
| Outbound request without the request's context | lint (noctx) |
| A function with complexity over 10 | lint (cyclop, gocognit, nestif) |
| An unused function | lint (unused) |
| Data race (lock removed, concurrent test) | race detector |
| Title rendered with `templ.Raw` (XSS) | tests (escaping assertion) |
| CSRF protection removed | tests (cross-site POST must get 403) |
| Input without a label | axe-core in the browser test |
| Form posting to the wrong path | browser test |
| Title length counted in bytes | tests (200 multi-byte characters) |
| Off-by-one in the length limit | tests |
| A branch without a test | coverage gate |
| Known-vulnerable call (`golang.org/x/text` 0.3.7, `ParseAcceptLanguage`) | govulncheck |
| AGPL module shipped (`github.com/minio/pkg/v3`) | go-licenses |

20 of 20 caught, one run each.

## Findings that shape the design

- **`default: all` in golangci-lint is not a stable gate.** It enabled 117 linters and produced 60 findings on the trial's first version (about 300 lines of Go, tests included), mostly style (wsl, exhaustruct, varnamelen, paralleltest), and every release adds linters. An explicit list fails only on what was chosen. `contextcheck` gave a false positive on templ's generated calls and was left out.
- **gosec G704 (SSRF) flags the API client** because its base URL comes from the environment. It was kept and silenced on four lines with `//nolint:gosec // reason`; `nolintlint` makes a reason and a linter name mandatory, so an exception cannot be blanket.
- **Tailwind 4's automatic source detection is not deterministic here.** It scanned Go files and the coverage profile, and the CSS changed between two runs with no template change. `@import "tailwindcss" source(none); @source "./*.templ";` fixed it (two further runs identical).
- **A "generated files are current" check must not compare with the last commit.** The first version used `git diff`, which fails for anyone with a correct uncommitted change. It now compares hashes before and after regenerating.
- **htmx 4 is current (4.0.2)**, and 2.0.11 is still patched. htmx 4 renames events (`htmx:after:request`), makes attribute inheritance explicit, and **swaps 4xx and 5xx responses by default**. The trial used `hx-status:4xx="swap:none"`, which hides errors from the user; the real template must show them.
- **govulncheck reports only vulnerabilities the code calls.** With `x/text` 0.3.7 required but `ParseAcceptLanguage` not called, it reported nothing, and osv-scanner on `go.mod` also reported nothing, because it runs the same call analysis by default. With `--no-call-analysis=go` osv-scanner reported three advisories for the module. The local check is about reachable code; a version-level check needs that flag.
- **Vendored scripts are invisible to every scanner.** No lockfile names them, so syft's SBOM (11 components) left them out and osv-scanner never sees them. A CycloneDX file listing `pkg:npm/htmx.org@4.0.2` and the others made osv-scanner check them; a control with `lodash` 4.17.15 failed with five advisories (exit 1).
- **chromedp 0.24 changed its API** (generic actions, `chromedp.Do`, no timeout on the first `Run`); an example written from memory of older versions did not compile.
- Coverage of `*_templ.go` cannot reach 100%: templ generates an error branch for every write. Excluding generated code mirrors how the app excludes `main()`.

## What it does not show

- Inside the box, or on a GitHub runner; Chromium was the host's.
- That the browser and axe tests catch more than this one screen's defects; axe finds a subset of accessibility problems, and keyboard behaviour after an HTMX swap was not tested.
- HTML validity (no validator was run), Alpine expressions (nothing checks them before a browser runs them), visual regressions (no screenshot comparison), and contrast beyond what axe reports.
- The contract with the Rails API: the client was tested against a fake server, not against `api/openapi/v1.yml`.
- Repeatability: one run per defect, three timed clean runs, on a loaded machine.
