# The reasoning behind the project

VibeDevBox puts into practice ideas the maintainer wrote on the blog [World of a Tailless Fox](https://worldoftaillessfox.com). This page summarizes them, in the order they matter to the project, and says where the project follows them and where it does not yet. The posts are opinion and experience reports, not specifications: where they and the code disagree, the code wins.

Posts used (all in Portuguese):

| Short name | Title | Date |
| --- | --- | --- |
| SaaS | [Se eu fosse desenvolver um SaaS hoje com vibe engineering](https://worldoftaillessfox.com/blog/se-eu-fosse-desenvolver-um-saas-hoje-com-vibe-engineering/) | 2026-12-05 |
| Agents | [Como eu escrevo projetos orientados a agentes](https://worldoftaillessfox.com/blog/como-eu-escrevo-projetos-orientados-a-agentes/) | 2026-12-03 |
| Supply chain | [O problema de supply chain e formas de evitá-la](https://worldoftaillessfox.com/blog/o-problema-de-supply-chain-e-formas-de-evita-la/) | 2026-12-02 |
| Choosing | [Como escolher tecnologias na era das LLMs](https://worldoftaillessfox.com/blog/como-escolher-tecnologias-era-das-llms/) | 2026-11-21 |
| OmaMovie 1 | [Construindo e testando um editor de vídeo com LLMs](https://worldoftaillessfox.com/blog/omamovie-construindo-editor-video-com-llms/) | 2026-11-28 |
| OmaMovie 2 | [Quando gastar tokens ajuda a simplificar](https://worldoftaillessfox.com/blog/omamovie-criando-a-verdadeira-gastanca-de-tokens/) | 2026-11-28 |
| Fake-React | *Fake-React: uma arquitetura existente sob uma nova perspectiva* | **Unpublished draft** (dated 2026-12-09); no URL yet |

## Vibe engineering

AI-assisted development in which the person stays responsible for decisions and verification. The Agents post calls the name a joke, not a quality guarantee. The aim is software "small enough to understand after the initial excitement fades". A SaaS is a company, not just a repository: billing, contracts, privacy, support and operations exist whether or not the code compiles, and a green pipeline does not run the service.

## Why Rails and Flutter

From the SaaS post:

- **Rails for the backend and API, as one monolith.** Business rules, data access and the API used by the apps live in one deployable. Split a part out only later, for a specific problem. Reason: conventions and integrated tools (routes, database, views, tests, background jobs) give reviewers an expected place to find things in LLM-written code. The post is explicit that this does not make the model follow the conventions or the code correct: authorization, tenant isolation, error handling and business rules still need checking.
- **Flutter for desktop and mobile.** One codebase compiled for several platforms avoids maintaining a different application per operating system. Caveats stated: sharing code does not remove per-platform work (integrations, permissions, appearance, accessibility, distribution, tests), plugin support is uneven, and deep OS integration would favor native apps. A responsive web UI might be enough for another product.
- **Each extra system costs something.** Every additional system adds dependencies, tests, versions and failure modes, and an LLM makes it tempting to ignore that bill. The post does not claim complexity grows at a fixed rate.
- **The web UI is server-rendered**, started with HTML and CSS, adding htmx (HTML fragments swapped into the page), Alpine.js (small local interactions) and Tailwind CSS only when a page needs them. None is mandatory.
- The post would change tools if requirements or results pointed elsewhere.

**Where it changed:** the SaaS post renders the web UI from Rails. The later Fake-React draft (next section) moves it to a separate Go and Templ client, which is what the design note and the [task list](../todo.md) plan for `web/`. Phoenix as an alternative backend is not argued in any post; it stays open.

## Why Go, Templ, HTMX, Alpine and Tailwind (Fake-React)

Source: an **unpublished draft** post, so it may change before release. The maintainer states the decision there: use this stack as the **planned default web frontend** of VibeDevBox, with Go and Templ as a presentation layer that can act as a BFF (a backend built for the frontend) in front of the Rails API. Flutter stays for desktop and mobile. Adopting the stack is the maintainer's decision; showing that it meets the requirements comes after.

The draft's question is how much of a web interface needs React, and how much can be done with what the browser already offers plus small libraries working with the server. It names the proposal "Fake-React" as a provocation, not as an imitation of React.

- **Division of work.** Go receives the request; Templ composes components that produce HTML; HTMX issues requests from HTML attributes and swaps the response into part of the page; Alpine holds local state and small interactions (a menu does not need a round trip); Tailwind supplies styles and says nothing about where logic runs. JavaScript, `fetch`, WebSocket, Web Components and other browser APIs stay available. Each API must be checked against the browsers the product targets.
- **It is not new.** The composition already existed in public starters (a GOTH setup from October 2024 lists the same five parts). The draft claims no novelty and sees no reason to build a framework to defend the name. Related ideas it distinguishes without equating: hypermedia-driven applications, Hotwire, server-driven UI, progressive enhancement, islands architecture and locality of behavior.
- **What it does not claim.** React is not a logical requirement for interactive web screens, and its abstractions (components, identity, state, transitions) can be legitimate reasons to choose it. The draft does not show parity, resource savings or better maintainability. No category of web interface was found technically impossible with the stack, which is far from proving every interface is reproducible at a reasonable cost.
- **When it would investigate it:** screens where most state belongs to the server and local interactions are small. For complex local state, many component identities or concurrent updates, it would also weigh what React's contracts save.
- **A small pilot** (same product built both ways: a 1,000-row table with filter, sort and menu; Chromium 158, one i5-1135G7 laptop, synthetic data, emulated network, three sessions per condition) found mixed results: React reached the first count sooner with a cold cache and no latency, the Go and Templ version sooner at 150 ms latency, and each server-side filter cost three requests where the React version cost none. Uncompressed assets were 225 KB for the React bundle against 108 KB for HTMX plus Alpine. The draft says three sessions cannot support percentiles or predict another product, and that bytes, requests, memory and agent costs are not settled.
- **Accessibility and security stay open.** A native `dialog` failed a strict "Tab cycles inside" test in both versions, and the draft notes that W3C's modal pattern and Chrome's guidance disagree, so this is not a verdict. HTMX output must be trusted or escaped; the server keeps authentication, authorization, CSRF and validation. Supply-chain comparison (one shared npm lockfile with eight direct dependencies, 19 selected Go modules, clean `npm audit` and `govulncheck` on that date) does not show which stack has less exposure.
- **Agent cost** (tokens, attempts, correctness for equal tasks) was **not measured**, so no claim is made.
- **For this project it requires:** testing the Go, Templ and frontend build and dependencies, the contract with Rails, authentication, CSRF, errors and the full generated path before calling the web client supported.

This is the project's own record of reasons; a decision record with a real alternative and a revisit condition is still required before `web/` is built (see the [todo](../todo.md)).

## How to choose technologies

The Choosing post rejects "tell the agent to write everything in the fashionable language and let the compiler catch errors". No technology is favored universally. Criteria:

- Constraints of the problem and target: hardware, SDKs, memory, platform interfaces.
- Existing code and interoperability.
- The team's familiarity, and who will operate and maintain the result.
- Ecosystem and conventions: a framework already solves many decisions.
- Measured behavior under realistic load, "never from a universal ranking".
- Lifetime cost: what each decision buys and where the bill arrives.
- For GUIs: licensing, accessibility, packaging, distribution.
- Whoever signs the decision must be able to debug and change the code later: "generating is not maintaining".

For business apps with orders, login, a relational database, mail and background jobs, it names Rails (or AdonisJS) and says the choice turns on the ecosystem more than the language. It describes Go as suited to network services with a simple toolchain, and Elixir/OTP to long-running concurrent services, each with costs to measure. This is why this project records an alternative and a revisit condition for every significant decision.

## Skill routing and paranoid routing

- **Skill routing** (Agents post): a table at the top of the instruction file maps task types to skills and says to choose the smallest set that covers the request. Skills the user must request (such as publishing a release) are separated from automatic ones, and loading an audit skill does not authorize changes. "A skill is a method; current facts stay in the code, tests and documents."
- **Paranoid routing** (SaaS post): a complementary layer that sends sensitive changes to proportional checks, for example cross-account access tests for authorization and duplicate-event tests for billing. Routing sends work to the right resource; it does not run every tool on every change.
- Both are "working instructions, not protection mechanisms". Executable CI checks, human review and recorded measurements remain.
- Evaluate routing by running representative tasks with and without a resource, and drop resources that add work without finding relevant issues.

Implemented in [constitution.md](constitution.md). The measurement of which skills agents actually pick is still small ([routing trial](../evidence/2026-12-09-skill-routing-trial.md)).

## Vetting other people's skills and agents

Do not trust a skill because it is published or claims an audit. Review its `SKILL.md`, files, scripts, dependencies, network destinations and permissions, looking for instructions that change priorities, hide actions, reach secrets or send unrelated data. Options: reject, use a reviewed and pinned version, or write a minimal own version (which loses upstream fixes). Treat the original as untrusted and test it with fictitious data and minimal permissions; the reviewing agent can itself be influenced by what it reads. This is the rule behind the [skill library](skills.md) and the not-adopted agent candidates.

Tools the SaaS post names for specific concerns: OWASP guidance and ASVS, Trail of Bits skills, lgpd-skills and Privacy-Data-Protection-Skills (not legal advice), ARTEX (authorized offensive testing only), ai-jail (limits an agent's environment; not a barrier against hostile code), ai-memory (not a security control; recalled content is data), BLA (only if protecting the app's implementation is a requirement), and NVIDIA SkillEvaluator for evaluating skills. The post says this integration was not tested.

## Verification: block on everything

From the SaaS post, and implemented in the generated `docs/checks.md`:

- Required checks block the merge; a nice CI is pointless if the merge button stays available after a failure.
- **Warnings block by default** ("deliberately paranoid"), and the policy must be configured per tool (for example `dart analyze --fatal-infos`) and then **tested** by introducing a controlled warning and confirming it fails.
- A skipped job, a tool that did not start, a missing report or a failed advisory query is not a clean result.
- Exceptions are narrow, reviewed, dated and say who accepted the risk and when the check returns.
- Branch protection must name the right checks on the right commit; jobs skipped by conditions can read as success.
- Cover the boundary between client and API, including errors, contract changes and cross-account access. A generated test can repeat the code's wrong assumption.
- Pin versions, keep lockfiles, and record which configurations were actually tested.
- A scanner's silence is not proof of safety; check that it covers the lockfiles and ecosystems present, including native and build dependencies.

## Supply chain

From the Supply chain post, behind [decision 0010](../decisions/0010-dependencies-by-official-cli.md) and the 7-day release cooldown:

- Ask first whether the library is necessary, then whether the standard library already covers the use case. Rewriting security-sensitive code such as cryptography is itself dangerous.
- Fewer packages is not safety. Look at the transitive tree, install-time and build-time code, maintenance, fix history and what changed between versions. A short list eases review but does not replace it.
- Lockfiles reproduce and reveal changes but can pin a malicious or vulnerable version. Advisories (`audit` tools) do not prove absence of malicious code.
- Limit blast radius: review install scripts, reduce the permissions and secrets available during builds, and use isolated environments. These reduce damage but do not make a compromised package trustworthy.
- Copying a single-file library into the repo makes it yours to track: record origin and version and update it.

The question to ask before installing: what am I bringing along, and can I look after it later?

## Facts, documents and drift

- Instruction files rot. An audit of OmaMovie found an 852-line guide that called forbidden a path the export code actually used. The fix: a short entry file, progressive reading, and "check mutable facts in the code and tests; a recorded decision alone does not prove a feature shipped".
- `docs/` is an auditable trail for questioning decisions, never a substitute for code and tests.
- The status vocabulary (implemented, tested, measured, validated) exists to distrust claims such as "supports any GPU" when one machine was examined.
- Research before deciding: at least one real alternative (including doing nothing), primary sources, a prototype or measurement for performance and feasibility claims with its limits stated, and a revisit condition. Tell the user when evidence contradicts their suggestion, including the maintainer's own.
- Use scripts to compute and measure instead of letting the model guess, and show inputs, method and results.

## Tokens and cost

- Expect to spend **more** tokens than by accepting a first answer: guidance, context, research, review and repeated checks all use model calls. The maintainer did not measure the increase and accepts slower work for more trustworthy delivery. Traditional CI uses no tokens.
- A token count is a measure, not a goal. Wasteful spending: rereading irrelevant files, rerunning tests without reason, pasting whole logs. Productive spending: reading the right code, forming a hypothesis, testing an alternative. Example: comparing an agent-suggested library against the existing code cost more tokens than installing it and avoided an unneeded dependency.
- Let scripts do repetitive work and filter logs; the model enters where there is doubt. Know what a summary left out.
- This is the stated reason for the two-layer routing and for keeping the entry file short, and why the cost of the [`verifier`](skills.md#subagents) pilot is still unmeasured: the project should track cost per task before claiming savings.

## Lessons from OmaMovie

A video editor built with LLM help (C++23, Qt Quick, FFmpeg, Vulkan) served as the maintainer's test of these ideas. Lessons applied here:

- LLM code compiles and still fails in real use, and an LLM states with equal confidence that something is right or fast. Run it on real hardware and read the logs.
- Cross-check against an independent tool, use property-based tests and fuzzing, and **inject a fault on purpose** to confirm a verifier catches it. Hence the project's habit of showing that a check fails on a deliberate defect.
- Report numbers with their conditions (machine, load, number of runs); they are not universal guarantees.
- Push back on an agent's suggestion by testing it before adopting it.

## Environment

The SaaS post proposes a Distrobox container with the exact tools, a manifest and install instructions with image and tool versions, no credentials or client data in it, and recreation checked before reuse. It also says Distrobox is not a security sandbox: it shares files, network and resources with the host, and untrusted code needs a disposable VM. The [box](usage.md) follows this.

## From SaaSDevBox to VibeDevBox (decisions, not a post)

This section comes from decisions [0024](../decisions/0024-vibedevbox-rename.md), [0025](../decisions/0025-one-init-command.md) and [0026](../decisions/0026-migrating-agent-projects.md), not from a blog post.

- **Why the rename.** Most of what the project had become (the constitution, routing, the loop, research, the knowledge library, `init` for any repository) does not depend on the product being SaaS. The maintainer made SaaS one use of a general method.
- **Why a rename that keeps old paths.** The name was in databases' directories, agent logins, ai-memory's workspace and existing projects' files. Moving them automatically risks the data the rename must not lose, so earlier installations are used where they are and moving is left to the person, documented.
- **Why one `init`.** Deciding whether a directory is new, conventional, already agent-oriented, older or half set up is the error-prone step; a program can decide it from files, show its evidence, and ask when the files allow two readings. The operations then share one plan and apply, so more states did not need more commands or more machinery.
- **Why the model only proposes in a migration.** Mapping someone's instructions onto the constitution is interpretation. A program places files and lists candidates reproducibly; an agent's reading goes through research, sandboxed, into a document the developer reviews. Earlier conclusions found in a repository stay *Documented* until research tests them.
