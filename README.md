# SaaSDevBox

**A planned development environment and project generator for building SaaS applications with coding agents.**

SaaSDevBox is for developers who want a reusable workspace and a practical starting point for projects they can understand, test, and maintain. Inspired by [WebDevBox](https://github.com/akitaonrails/webdevbox), it combines a development box with a generator for new SaaS projects.

> **Status: planning and research.** The box, project generator, and example application have not been implemented. There is no installation or usage command yet.

## The idea

Set up the box once, then use it to start and work on multiple projects. Each generated project is intended to include an application skeleton, tests, and context that helps both people and agents navigate the code and verify their work.

The first stack under consideration is:

- **Distrobox** for the reusable Linux development environment.
- **Ruby on Rails** for the backend and API.
- **Flutter** for desktop and mobile clients, with Linux desktop as the first target to validate.

The first pilot will test a small flow across a Flutter client, Rails API, and persistent database. The exact versions, database, supported platforms, and generator interface are still open decisions. A generated project will be a starting point, not a finished production SaaS.

## How we intend to work

SaaSDevBox follows an approach the project calls **vibe engineering**: using coding agents to help investigate and build while keeping decisions, tests, and evidence available for human review.

The intended workflow favors concise agent instructions, research proportional to the decision, deliberate dependency choices, and checks that exercise meaningful behavior. Generated documentation should point back to the code and tests; a successful build or a confident agent response alone does not establish that a feature works as intended.

## Follow the project

- [Implementation plan](Docs/implementation-plan.md) — scope, milestones, and open questions.
- [Task list](Docs/todo.md) — proposed work and completion criteria.
- [Project foundations](Docs/research/2026-12-05-project-foundations.md) — initial research, alternatives, and unvalidated hypotheses.
- [Agent instructions](AGENTS.md) — guidance for working in this repository.

## License

SaaSDevBox is available under the [BSD 3-Clause License](LICENSE).
