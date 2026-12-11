# Implementation plan: VibeDevBox

## Vision

VibeDevBox aims to provide infrastructure and a framework for agent-assisted software engineering: helping people and agents investigate ideas, build solutions, and evolve projects with shared context, evidence, verification, and human review. This is the product direction; the milestones and evidence below describe what has actually been implemented and checked.

Build a local tool that combines a reusable development environment inspired by [WebDevBox](https://github.com/akitaonrails/webdevbox) with a generator for SaaS projects prepared for agent-assisted development.

> **2026-12-10, direction change by the maintainer:** the project is renamed VibeDevBox (it was SaaSDevBox) and becomes general infrastructure for agent-assisted engineering, with SaaS as one application ([decision 0024](decisions/0024-vibedevbox-rename.md)). Its public interface is three commands: `init` prepares a project, new or existing ([decision 0025](decisions/0025-one-init-command.md), [0026](decisions/0026-migrating-agent-projects.md)); `research` produces verifiable knowledge ([0023](decisions/0023-research-mode.md)); `loop` implements approved objectives ([0011](decisions/0011-agent-environment.md)). The vision and initial scope below are the first milestone's, kept as written; the generator they describe is what `init` runs when it creates a project.

The environment brings together tools for working on multiple projects. The generator creates the initial application and files that help people and agents investigate, implement, and verify changes. The first stack to explore is Rails for the backend and API and Flutter for desktop and mobile clients.

The goal is to make it easier to create and maintain understandable, verifiable SaaS applications. Generating a project does not mean that it is ready for production or that every business requirement has been addressed.

## Principles

- **Vibe engineering:** use agents to expand investigation and implementation, with justified decisions, executable checks, and human review.
- **Accessible, current context:** provide concise instructions pointing to code, tests, decisions, and evidence; verify changing facts against the implementation.
- **Proportionate investigation:** compare alternatives and measure when it helps a decision, without demanding extensive research for every small change.
- **Responsible simplicity:** evaluate existing capabilities and standard libraries first; justify new dependencies, including their maintenance and transitive dependency costs.
- **Visible total cost:** consider setup, development, review, and correction time, as well as model consumption when data is available. Do not optimize token counts alone.
- **Adaptable choices:** Rails and Flutter are the first combination to validate, not a universal requirement for every project.
- **Precise claims:** distinguish planned, implemented, tested, measured, and validated work, including the conditions and limitations of each check.

## Initial scope

The first result should allow a person on a compatible Linux environment to:

1. Set up and enter a development box.
2. Run a command to create a SaaS project in a chosen directory.
3. Provide a name and select the initial platforms supported by the generator.
4. Start the backend and at least one Flutter client locally.
5. Run the documented tests and checks.
6. Give a compatible agent a small task and check whether it can find the generated project's context and commands.

The flow should produce a working end-to-end demonstration project with fictitious data to validate client and API integration. The platforms supported in the first delivery depend on the availability of their SDKs and build environments; Linux desktop is the first candidate for validation. Additional platforms will be described as supported only after their own checks have been performed.

The first delivery does not include generating a complete SaaS from a free-form description, automatically publishing the application, providing hosting, integrating every payment provider, or guaranteeing support for every Flutter platform. Authentication, billing, and business features will be included only when requirements and tests have been defined for them.

## Proposed organization

### Reusable environment

Direction set by the maintainer on 2026-12-05; see the [pilot definition](decisions/0001-pilot.md) for versions and limits and the [evidence](evidence/2026-12-05-container-pilot.md) for what has been run.

- Use Arch Linux as the default distribution, with packages from a dated snapshot. Flutter does not list Arch as a supported platform, so rely only on this project's own checks.
- Distribute the box's description (recipe, manifest and scripts), as WebDevBox does with its Dockerfile, so that each person builds and adjusts it locally. Do not publish a built image.
- Provide PostgreSQL and MariaDB. "MySQL" means MariaDB and does not establish compatibility with Oracle's MySQL.
- Provide tools for these targets, claiming each only as far as it has been checked:
  - **Linux desktop:** the first target.
  - **AppImage:** packaging for Linux. Builds made against Arch libraries are unlikely to run on older distributions.
  - **Android:** the SDK is installed by the user, who must agree to Google's terms.
  - **Windows:** Proton-GE to run Windows programs. A Flutter Windows desktop build has not been achieved; it needs Visual Studio's toolchain.
- Maintain a versioned recipe to build and configure the box with Distrobox and a compatible container engine.
- Install the tools required for Rails, Flutter, the database, Git, and the checks selected for the first stack. Define versions and sources during implementation.
- Document installation, entering the box, updates, recreation, and troubleshooting common problems.
- Keep projects in directories chosen by the user; document which directories are shared with the box and how they persist.
- Recreate the box from its recipe in a clean installation and record what was actually reproduced. A manifest describes the process but does not by itself guarantee exact reproduction of external packages.
- Keep credentials and real customer data out of the image and shared templates.

### Mobile platform investigation

The next platform pilot is Android. The host inspected on 2026-12-05 has `/dev/kvm`, but KVM access and emulator graphics inside the box have not been checked. Extend the existing Android setup to offer the official emulator and a system image as optional components; each box user must review and accept Google's SDK terms themselves before installation. Test refusal and non-interactive paths without installing anything. Compare the emulator with an Android device as a practical alternative, and record host and SDK versions, setup time, disk and memory use, failures, and cleanup.

Generate an Android target in a pilot project, build and run it, and exercise the notes flow: create a note, restart the API, read the note, and show an error when the API is unavailable. The emulator's `127.0.0.1` is its own loopback; [Android documents `10.0.2.2`](https://developer.android.com/studio/run/emulator-networking-address) as an alias for the host loopback. Check that address with the box's actual networking and provide appropriate configuration. Android may restrict cleartext HTTP by default: test the client and, if needed, scope any exception to development; do not weaken production transport. Test a real device separately before claiming it works. Add Android generation or advertise support only after the relevant flow is checked.

For iOS, compare these routes without treating them as equivalent or including them in the box by default:

- **macOS and Xcode:** the [official Flutter iOS flow](https://docs.flutter.dev/platform-integration/ios/setup) can use a simulator or physical device. Evaluate local or remote Mac access and a macOS CI runner, including cost, credentials, simulator interaction and build limitations.
- **isim:** an [independent Linux simulator and SDK implementation](https://github.com/kolabs-dev/isim) with partial platform coverage. Its maintainers describe Swift and Objective-C support, not verified Flutter support; it is not Apple's simulator and does not produce distribution builds. In an isolated, reversible trial, inspect a fixed release and its installer, run an example, then investigate Flutter engine compatibility and the notes flow. An opening window alone is not validation.
- **xcross:** a [third-party Flutter-to-iPhone workflow](https://github.com/arxdeus/xcross) whose maintainers describe building, signing and debugging on a physical iPhone from Linux, not a simulator. Its [requirements](https://xcross.sh/docs/requirements/) include iOS 17 or later, Swift, LLVM and an Xcode archive. Check compatibility with the box's Flutter version and plugins, debug and release capabilities, SDK terms, credentials, licensing, dependencies and device access before any trial. Published claims are not project validation.
- **xtool:** a candidate for Swift-based projects and device installation, not a demonstrated Flutter build or Linux iOS simulator; see its [Flutter discussion](https://github.com/xtool-org/xtool/discussions/307) and [simulator request](https://github.com/xtool-org/xtool/issues/311).

For each iOS route, record the exact version, provenance, executable installation steps, licenses, privileges, network access, credentials, hardware and costs. Use synthetic data; do not embed or distribute Apple SDKs, credentials or signing keys. Test a generated Flutter app and its dependencies before claiming compatibility, and distinguish simulator, physical-device, debug, release and distribution results. Stop an experimental trial if prerequisites, permissions or terms cannot be established. None of these routes has been tested in this project.

### Project generator

Provide a CLI that accepts a project name and destination and creates an initial structure with:

- A Rails backend configured as an API, development and test databases, and a minimal example flow.
- A database choice per project: PostgreSQL by default, MariaDB with `--database mysql`. Never adopt or delete data that existed before the run.
- A Flutter client connected to the API, with documented local development configuration and basic handling of communication errors.
- Documented commands to prepare dependencies, start components, and run checks.
- Tests relevant to the example behavior, including at least one client-to-API integration test when feasible in the selected environment.
- CI files appropriate to the platforms actually checked, with separate instructions for configuring any branch rules on the repository hosting provider.
- Lockfiles and version configuration appropriate to the ecosystems used.
- Initial documentation of architecture, decisions, limitations, and project evolution.

The generator must refuse to overwrite an existing directory by default and provide understandable errors when tools or parameters are missing. Define interface details and options after prototyping the complete flow; avoid options that are not yet implemented and validated.

#### Command-line and developer experience

The interface was first a non-interactive command, `new NAME [--dir PARENT] [--database postgresql|mysql]`; since 2026-12-10 it is `vibedevbox init [PATH]`, which creates a project when PATH is missing or empty and asks with Gum in a terminal ([decision 0025](decisions/0025-one-init-command.md)). Its intended safeguards are short actionable errors, no overwriting, no reuse of existing databases, cleanup limited to what the run created, and no dependency beyond Ruby. The concurrent database cleanup risk described below must be addressed before claiming that cleanup is limited to resources created by the run.

Observed weaknesses (all but the last were fixed by 2026-12-06; see section 3 of [the task list](todo.md)): a run printed about 200 lines, mostly from Rails and Flutter, hiding the step markers; `--help` has no description, examples or naming rules, and running without arguments reports usage as an error; the final message only points to the README; the default `api/` and `app/` READMEs remain beside the project's; running the project takes manual commands in two terminals; the project is not under version control; and only Linux desktop can be generated.

Planned improvements, in priority order:

1. Concise progress: one line per step, the full log in a file and shown on failure, and a `--verbose` option.
2. A final message with commands ready to copy, and `--help` with a description, examples and naming rules.
3. A `script/dev` in generated projects that starts the database and API and then opens the app, stopping only processes it started, including on failure; do not stop a database server already used by other projects.
4. Remove the default tool READMEs and run `git init` without committing.

No interactive wizard or graphical interface is planned: with a name and two options, flags are enough and work for agents and CI. Revisit if the number of options or user feedback shows otherwise. Platform selection waits until a second platform has been generated and checked.

### Priorities from the project analysis

Status as of 2026-12-06 is given under each item, from the task list and the dated evidence; later work is tracked in [the task list](todo.md) and is not restated here. Address data protection first, then validate the intended environment and delivery checks before prioritizing convenience improvements.

1. **Protect databases during concurrent generation.** The generator checks whether database names exist before generation, but on failure it drops those names without establishing that this run created them. A different process could create a database between the check and cleanup, including when two projects with the same name are generated under different parents. This risk follows from code inspection and has not yet been reproduced. Establish ownership of created resources so that existing or concurrently created data cannot be adopted or deleted; another existence check alone does not close the race. Exercise concurrent creation and failure paths with tests that verify data is preserved.
   - Status: partly done. Atomic claiming of each database name is implemented and tested, including concurrent same-name generation (`test/pilot.sh`). Cleanup by name still cannot tell a replaced database from the one this run created, and a killed run can leave databases behind; both stay open in the task list, with `script/e2e` isolation and the `DATABASE_URL`/`PGHOST` question.
2. **Validate the intended Distrobox workflow.** On a compatible host, follow the documented setup through creation, entry, real desktop access, project generation, exit and box recreation. Record commands, host and tool versions, failures, file ownership, mounts, networking and project persistence. The existing Podman and virtual-display pilot does not establish these results.
   - Status: done on a real Arch host (box creation, entry, desktop access, generation, recreation); see the Distrobox evidence. No comparison with a disposable VM was made, and windowed emulator graphics are untested.
3. **Run and verify CI and branch protection.** Run both repository and generated-project workflows for the applicable database choices, and record failures, runtime and disk use. The approximately 8.6 GB image may exceed hosted runner limits; measure before deciding whether to split or otherwise change it. Configure the documented required checks and demonstrate that a failing check blocks a pull request on the relevant commit before claiming an effective gate.
   - Status: not done. The workflows have never run on GitHub, so runner disk and time limits, the golden images on a runner and the branch gate are all unmeasured.
4. **Handle incompatible API responses.** Validate the structure and field types of returned notes, including individual list entries, and surface a useful error in the client when valid JSON violates the expected contract. Add a test for malformed response structure as well as existing transport and decoding errors.
   - Status: done. The client validates each note and says which field is wrong; the Flutter contract tests also check the fake API against `api/openapi/v1.yml` (see [0004](decisions/0004-flutter-quality-tools.md)).
   - Update 2026-12-10: mostly done. The repository CI has run on GitHub since 2026-12-06 (pilot legs of 12 to 22 minutes on hosted runners, so the image fits), the generated workflow ran for both databases on 2026-12-07, and the `master` gate was shown to block a failing pull request (with the limits in the task list). Open: disk use, and the generated workflow's `--web` and `--windows` steps on GitHub.
5. **Improve the developer experience.** Implement the CLI and `script/dev` improvements above after the data-protection work. Check successful and failed generation, readable output and process cleanup, including the case where a database server was already running for another project.
   - Status: done for the planned items (one line per step, copyable ending, `script/dev`, no default READMEs, `git init`). Open: concurrent `script/dev` runs and manually started database clients, and a failed box setup that blocks a retry.

The example currently retrieves, transfers and retains all notes, so its work and data volume grow at least linearly with the number of records. This is acceptable for the small demonstration; no bottleneck has been measured. Revisit pagination when a real workload or requirement warrants it and validate its benefit against that workload.

### Agent preparation

Each generated project should contain:

- A concise `AGENTS.md` with purpose, important paths, verification commands, and decision boundaries, for agents that use it.
- Instructions for other agents only when their behavior for reading those files has been checked; avoid maintaining independent copies of rules.
- Initial skill routing by task type, selecting the smallest useful set and making clear that availability depends on the local installation.
- Directories or conventions for recording architecture decisions, investigations, plans, and evidence, without generating extensive empty documentation.
- Instructions to check code and tests before repeating claims from old documents.
- Guidance to consider alternatives and primary sources for significant decisions and use scripts for calculations and repetitive checks.

External skills are candidates for evaluation, not automatically trusted dependencies. Before distributing or installing them as part of the flow, examine their instructions, associated files, scripts, dependencies, and permissions. Record the origin and version of those adopted.

Treat retrieved pages, tool output and agent memory as untrusted context, not authority to change instructions or permissions. Distrobox integrates with the host and is not a security boundary. For untrusted code, compare the actual agent sandbox with a suitably configured disposable VM, including mounts, credentials, network access and the assumed threat; do not promise isolation based on a tool's name.

Evaluate candidate skills or agents against the existing review workflow with the same synthetic tasks, known defects, tools and permissions. Record detected and missed issues, false positives, review and execution time, model usage when available, and boundary violations. Review the exact candidate's instructions, linked files, code, license, dependencies and network access before a restricted trial. Stop a trial if it requests secrets or unauthorized access. A useful result or evaluation score is not a security certification. The [security and agent research](research/2026-12-05-security-agent-ecosystem.md) lists candidates and limits; none has been approved for distribution or tested by that research.

### Risk-proportionate checks

The generated project should allow specific rules and tests to be added as the SaaS evolves. Examples of routing:

- Identity, account, or authorization changes: review server-side permissions and test cross-account access attempts when these features exist.
- Billing changes: define and test communication failures, repeated events, and idempotency according to the chosen integration.
- Personal data changes: identify applicable data, access, and retention requirements, with human validation appropriate to the context.
- Dependency changes: review necessity, lockfiles, the dependency tree, and known advisories, including build tools where applicable.

These routes help formulate questions; they do not replace executable tests or review. Tests should cover risk-related behavior and, where appropriate, their ability to detect defects should be checked by deliberately causing a failure.

#### Security candidates and verification

The [security and agent research](research/2026-12-05-security-agent-ecosystem.md) compares the existing prototype with alternatives and records sources and proposed tests. Its findings are documentary, not a security audit or validation of a library. The notes example has no authentication, handles fictitious data and is intended for local use; do not describe it as production-ready. Select controls against an explicit threat model and actual product requirements, rather than adding all candidate packages by default.

| Need | Candidates or existing alternatives | When to decide |
| --- | --- | --- |
| Rails authentication | Rails authentication generator, Devise, or a managed identity provider | After defining login, sessions, recovery, MFA and client requirements. |
| Rails authorization | Pundit or local Ruby policies and scoped queries | When accounts and access rules exist; test isolation on the server. |
| Rate limiting | Rails `rate_limit` or Rack::Attack | When abuse scenarios and the production environment are defined. |
| Sensitive Rails fields | Active Record Encryption, built into Rails | When sensitive data, key management and recovery requirements exist. |
| Flutter credential storage | `flutter_secure_storage` or in-memory credentials | When persistent tokens are needed and the target platform's secure storage has been checked. |
| Flutter OAuth/OIDC | `oauth2_client`, `flutter_appauth` or a provider-supported client | If OAuth/OIDC is chosen; verify the complete flow and platform compatibility, particularly Linux. |
| Dart dependency advisories | OSV-Scanner, a CI tool rather than an application library | Pilot now using clean and known-vulnerable lockfiles and failure cases. |

These are candidates, not a list of approved dependencies. Before adding one, assess its necessity, version, origin, maintenance, license, transitive dependencies, executable code and compatibility with the selected environment. The tests and decision criteria below apply to each relevant choice.

1. **Dependency and CI coverage:** Pilot a Dart advisory gate for generated projects. Pub can report advisories during dependency resolution; whether that alone provides the desired blocking behavior must be checked. OSV-Scanner is a candidate that documents `pubspec.lock` support; compare it with the existing Ruby `bundler-audit` and other appropriate checks before adoption. Test clean and known-vulnerable lockfiles, a transitive dependency, a missing lockfile, and scanner or advisory-service failure. Record versions, coverage, exit codes, data sent to services and how exceptions are reviewed. A clean result cannot rule out unknown or uncovered vulnerabilities.
2. **Gate integrity:** Exercise the existing Rails, Flutter and secret checks with controlled defects and representative warnings; define which warnings block and verify each tool's exit behavior. A missing, skipped or failed-to-start check must not be treated as a clean result. Define a narrowly scoped, reviewed and time-limited exception for an outage or confirmed false positive, with a recheck. Verify required checks on the relevant pull-request commit and demonstrate that a failing check blocks merging.
3. **Supply chain and environments:** Inventory the actual direct and transitive dependencies, build tools, native Flutter plugins and image packages. Review provenance, maintenance, licensing, executable installation/build steps, privileges, lockfiles and update paths. Compare image scanners, including Trivy where appropriate, against the actual Arch snapshot and document coverage; do not infer coverage from a product description or lockfile alone.
4. **Identity and access, when required:** Define sessions or tokens, recovery, revocation, MFA and account boundaries before selecting authentication. Compare the Rails generator, Devise and a managed provider for API-only Rails and the target clients. Compare scoped queries and local Ruby policies with Pundit for authorization. Enforce access on the server and test listing, reading and modifying another account's data, guessed identifiers, roles and background jobs; remove a scope deliberately to confirm the tests fail.
5. **Abuse, data and transport, when applicable:** Compare Rails rate limiting with Rack::Attack against actual abuse scenarios; test worker coordination, proxy configuration, shared-store failure and legitimate traffic. For sensitive fields, evaluate Rails encryption against explicit key management, rotation, recovery and query requirements; test backups and restores. Require authenticated TLS for nonlocal production traffic, reject invalid certificates and do not embed secrets in client builds.
6. **Client credentials and platforms, when required:** Prefer no persistent credentials if the flow does not need them. If it does, evaluate `flutter_secure_storage` and alternatives on each target, including Linux keyring availability, locked or missing keyrings, logout and AppImage packaging; do not silently fall back to plaintext. If OAuth/OIDC is chosen, compare platform-compatible implementations using the external-browser and PKCE requirements for native public clients, and test redirects, cancellation, expiry and revocation. Apply mobile-specific guidance only to mobile targets actually built and checked.
7. **Operational and business risks:** Before using generated projects for a real service, define ownership and requirements for data lifecycle, logs, backup and recovery, and incident response. For billing or personal data, define failure, repetition, retention and access scenarios as the relevant features are introduced; seek human review appropriate to the jurisdiction and context.

## Milestones

### 1. Research and define the first flow

- Examine WebDevBox, Distrobox, and official instructions for candidate tools; record relevant sources, versions, and constraints.
- Define the Linux environment and first Flutter target to validate, along with how to run the local database.
- Compare at least one alternative for significant decisions, including reusing existing tools or maintaining a manual configuration.
- Design a minimal example flow spanning client, API, and database, with fictitious data and observable criteria.
- Define how the generator will be distributed and run inside the box. Record decisions and conditions for revisiting them.

**Completion criterion:** the flow, requirements, alternatives, and an initial tool and version list are recorded. Functionality is not claimed until the prototype runs.

### 2. Box prototype

- Create the image recipe and configuration needed to instantiate the box.
- Prepare the first stack's tools and document host dependencies.
- Validate installation, entry, project persistence, and recreation in a clean environment.
- Record time, disk usage, and problems found, along with the test machine's characteristics.

**Completion criterion:** a fresh installation can run the documented basic checks for the tools. Record platforms or components not yet tested separately.

### 3. Generator prototype

- Create the CLI and minimal Rails and Flutter templates.
- Generate an example project and demonstrate the complete flow across client, API, and database.
- Document configuration, execution, and cleanup of example data.
- Check input errors and protection against overwriting existing files.

**Completion criterion:** the generated project works in the selected environment by following only the documented instructions.

### 4. Agent context and checks

- Add concise instructions, initial routing, and a structure for recording decisions and evidence.
- Integrate tests, static analysis, and CI appropriate to the included code and platforms.
- Confirm that each advertised check actually runs and detects representative errors.
- Pilot the Dart advisory gate and verify the selected CI and dependency checks, including their own failure paths, against the criteria above.
- Try a small task with a compatible agent and record what it read, ran, and failed to do.
- Compare any candidate external security skill or agent against a baseline using controlled tasks and restricted permissions before adopting it.

**Completion criterion:** a person can reproduce the commands, locate evidence of the results, and understand the limits of the checks. Configuration of required repository rules is documented separately from workflows.

### 5. Pilot and review

- Use the box and generator to start a small SaaS or representative project with clearly bounded real requirements.
- Record difficulties, revised decisions, added dependencies, setup and validation time, and model costs when available.
- Evaluate whether each instruction, skill, and check contributed to the work; remove or simplify what does not demonstrate sufficient value.
- Recreate the environment and generate another project to check that the process is reusable.
- Prioritize the next version based on the pilot and the platforms that can be tested.

**Completion criterion:** a report records results, failures, limitations, and decisions for the next stage; no productivity gain is claimed without an appropriate comparison.

## Questions to resolve during research

Several have provisional answers for the pilot in the [pilot definition](decisions/0001-pilot.md): CLI, distribution, versions, databases and the first example flow. Still open: building Windows apps, Android and iOS workflows for generated projects, the oldest system AppImages should support, and whether the box image fits a hosted CI runner.

- CLI name and interface, distribution format, and template system.
- Versions of Ruby, Rails, Flutter, the database, and tools, including the update policy.
- The first example flow and which account or authentication requirements it actually needs.
- Flutter targets available for builds and tests in each environment; requirements for platform-specific SDKs and operating systems.
- How to integrate locally available skills without assuming identical paths or tools across installations.
- Which checks run locally and in CI, which block delivery, and how to record justified exceptions.
- How to update previously generated projects without overwriting maintainers' changes. Partly answered on 2026-12-10: `vibedevbox init` on a set-up project adds only the files that are missing and never replaces one ([decision 0025](decisions/0025-one-init-command.md)). Still open: bringing a newer version of a file the project already has, such as a fixed skill or constitution file, into that project.

## References

- [WebDevBox](https://github.com/akitaonrails/webdevbox)
- [Is it worth using LLMs for programming? Costs, risks, and learning](https://worldoftaillessfox.com/blog/usar-llms-para-programar-custos-riscos/)
- [How to choose technologies in the age of LLMs](https://worldoftaillessfox.com/blog/como-escolher-tecnologias-era-das-llms/)
- [OmaMovie: building and testing a video editor with LLMs](https://worldoftaillessfox.com/blog/omamovie-construindo-editor-video-com-llms/)
- [OmaMovie: when spending tokens helps simplify](https://worldoftaillessfox.com/blog/omamovie-criando-a-verdadeira-gastanca-de-tokens/)
- [Software supply chain attacks](https://worldoftaillessfox.com/blog/o-problema-de-supply-chain-e-formas-de-evita-la/)
- [How I prepare projects for AI agents](https://worldoftaillessfox.com/blog/como-eu-escrevo-projetos-orientados-a-agentes/)
- [If I were developing a SaaS today with vibe engineering](https://worldoftaillessfox.com/blog/se-eu-fosse-desenvolver-um-saas-hoje-com-vibe-engineering/)
