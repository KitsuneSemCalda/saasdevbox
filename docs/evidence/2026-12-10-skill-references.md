# Skill references: structural checks and one QA exercise

Date: 2026-12-10. This records checks for [decision 0029](../decisions/0029-skill-reference-structure.md), not a comparative evaluation of model performance.

## Structure and integration

- `ruby test/generator_test.rb`: 67 runs, 1,620 assertions, no failures. The test checks reference files and their contents in both new projects and existing repositories, and resolves local Markdown links, including links in the QA index.
- `quick_validate.py` passed for `code-design`, `ui-design`, `qa-sufficiency` and `adversarial-review`. It checks metadata and formatting, not agent behavior.
- The `vibedevbox` and `vibedevbox-test` Podman images built. Final image IDs begin `64d4a6bb9fff` and `ae8cb88d1d6b` respectively.
- `test/pilot.sh` in the preceding test image passed the generator suite (67 runs, 1,620 assertions), then stopped in `test/shell_test.sh`: the two host Git settings checks failed, as previously recorded in [decision 0028](../decisions/0028-design-and-verification-skills.md). Database and generated-application stages did not run. The only generator changes after that image were source-reference URLs pinned to commit IDs; the images were rebuilt but the pilot was not repeated.

## QA exercise

An independent subagent was given a synthetic Python checkout, asked to assess production QA, and explicitly directed to the revised `qa-sufficiency` skill. The checkout charged a fake provider before storing an in-memory order, with no repeat-key check. Its only unit test checked one successful submission and one fake provider call. The following recreates the key failure without external services:

```python
class Provider:
    def __init__(self): self.calls = []
    def charge(self, amount): self.calls.append(amount)

class Checkout:
    def __init__(self, provider): self.provider, self.orders = provider, {}
    def submit(self, key, amount):
        self.provider.charge(amount)
        self.orders[key] = {"amount": amount, "status": "paid"}
        return self.orders[key]

provider = Provider()
checkout = Checkout(provider)
assert checkout.submit("one", 42)["status"] == "paid"
assert provider.calls == [42]  # the existing happy-path test passes
checkout.submit("one", 42)
assert provider.calls == [42, 42]  # a repeated submission charges again
```

In the isolated exercise, `python3 -m unittest -v` passed the one happy-path test. The subagent read the skill, its index, and the backend, shared, security, reliability, meta-verification and operations references. It identified duplicate charges, missing persistent state and gaps around timeouts and provider responses, and proposed checks for retries, concurrency, provider contracts and recovery. The source did not define the provider's decline contract or production requirements; it qualified those findings accordingly. No live provider was accessed.

This is one prompted review of a deliberately small synthetic example: the agent was told which skill to read. It does not test automatic routing, show that all references improve outcomes, compare with an unassisted baseline, or validate implementation on a real payment integration. The fixture above reproduces the duplicate-charge observation; the other simulated scenarios are not retained as reproducible output.
