# Implementation plan: SaaS development environment and project generator

## Vision

Build a local tool that combines a reusable development environment inspired by [WebDevBox](https://github.com/akitaonrails/webdevbox) with a generator for SaaS projects prepared for agent-assisted development.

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

- Maintain a versioned recipe to build and configure the box with Distrobox and a compatible container engine.
- Install the tools required for Rails, Flutter, the database, Git, and the checks selected for the first stack. Define versions and sources during implementation.
- Document installation, entering the box, updates, recreation, and troubleshooting common problems.
- Keep projects in directories chosen by the user; document which directories are shared with the box and how they persist.
- Recreate the box from its recipe in a clean installation and record what was actually reproduced. A manifest describes the process but does not by itself guarantee exact reproduction of external packages.
- Keep credentials and real customer data out of the image and shared templates.

### Project generator

Provide a CLI that accepts a project name and destination and creates an initial structure with:

- A Rails backend configured as an API, development and test databases, and a minimal example flow.
- A Flutter client connected to the API, with documented local development configuration and basic handling of communication errors.
- Documented commands to prepare dependencies, start components, and run checks.
- Tests relevant to the example behavior, including at least one client-to-API integration test when feasible in the selected environment.
- CI files appropriate to the platforms actually checked, with separate instructions for configuring any branch rules on the repository hosting provider.
- Lockfiles and version configuration appropriate to the ecosystems used.
- Initial documentation of architecture, decisions, limitations, and project evolution.

The generator must refuse to overwrite an existing directory by default and provide understandable errors when tools or parameters are missing. Define interface details and options after prototyping the complete flow; avoid options that are not yet implemented and validated.

### Agent preparation

Each generated project should contain:

- A concise `AGENTS.md` with purpose, important paths, verification commands, and decision boundaries, for agents that use it.
- Instructions for other agents only when their behavior for reading those files has been checked; avoid maintaining independent copies of rules.
- Initial skill routing by task type, selecting the smallest useful set and making clear that availability depends on the local installation.
- Directories or conventions for recording architecture decisions, investigations, plans, and evidence, without generating extensive empty documentation.
- Instructions to check code and tests before repeating claims from old documents.
- Guidance to consider alternatives and primary sources for significant decisions and use scripts for calculations and repetitive checks.

External skills are candidates for evaluation, not automatically trusted dependencies. Before distributing or installing them as part of the flow, examine their instructions, associated files, scripts, dependencies, and permissions. Record the origin and version of those adopted.

### Risk-proportionate checks

The generated project should allow specific rules and tests to be added as the SaaS evolves. Examples of routing:

- Identity, account, or authorization changes: review server-side permissions and test cross-account access attempts when these features exist.
- Billing changes: define and test communication failures, repeated events, and idempotency according to the chosen integration.
- Personal data changes: identify applicable data, access, and retention requirements, with human validation appropriate to the context.
- Dependency changes: review necessity, lockfiles, the dependency tree, and known advisories, including build tools where applicable.

These routes help formulate questions; they do not replace executable tests or review. Tests should cover risk-related behavior and, where appropriate, their ability to detect defects should be checked by deliberately causing a failure.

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
- Try a small task with a compatible agent and record what it read, ran, and failed to do.

**Completion criterion:** a person can reproduce the commands, locate evidence of the results, and understand the limits of the checks. Configuration of required repository rules is documented separately from workflows.

### 5. Pilot and review

- Use the box and generator to start a small SaaS or representative project with clearly bounded real requirements.
- Record difficulties, revised decisions, added dependencies, setup and validation time, and model costs when available.
- Evaluate whether each instruction, skill, and check contributed to the work; remove or simplify what does not demonstrate sufficient value.
- Recreate the environment and generate another project to check that the process is reusable.
- Prioritize the next version based on the pilot and the platforms that can be tested.

**Completion criterion:** a report records results, failures, limitations, and decisions for the next stage; no productivity gain is claimed without an appropriate comparison.

## Questions to resolve during research

- CLI name and interface, distribution format, and template system.
- Versions of Ruby, Rails, Flutter, the database, and tools, including the update policy.
- The first example flow and which account or authentication requirements it actually needs.
- Flutter targets available for builds and tests in each environment; requirements for platform-specific SDKs and operating systems.
- How to integrate locally available skills without assuming identical paths or tools across installations.
- Which checks run locally and in CI, which block delivery, and how to record justified exceptions.
- How to update previously generated projects without overwriting maintainers' changes; until a tested solution exists, treat the generator as initial project creation.

## References

- [WebDevBox](https://github.com/akitaonrails/webdevbox)
- [Is it worth using LLMs for programming? Costs, risks, and learning](https://worldoftaillessfox.com/blog/usar-llms-para-programar-custos-riscos/)
- [How to choose technologies in the age of LLMs](https://worldoftaillessfox.com/blog/como-escolher-tecnologias-era-das-llms/)
- [OmaMovie: building and testing a video editor with LLMs](https://worldoftaillessfox.com/blog/omamovie-construindo-editor-video-com-llms/)
- [OmaMovie: when spending tokens helps simplify](https://worldoftaillessfox.com/blog/omamovie-criando-a-verdadeira-gastanca-de-tokens/)
- [Software supply chain attacks](https://worldoftaillessfox.com/blog/o-problema-de-supply-chain-e-formas-de-evita-la/)
- [How I prepare projects for AI agents](https://worldoftaillessfox.com/blog/como-eu-escrevo-projetos-orientados-a-agentes/)
- [If I were developing a SaaS today with vibe engineering](https://worldoftaillessfox.com/blog/se-eu-fosse-desenvolver-um-saas-hoje-com-vibe-engineering/)
