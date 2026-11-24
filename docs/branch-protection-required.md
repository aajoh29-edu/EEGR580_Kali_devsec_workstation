# Required repository settings for enforced security gates

`security-gates.yml` defines the CI checks, but merging protection requires repository settings.

## Required admin actions

1. In **Settings → Branches / Rulesets**, add or update a ruleset for protected branches (for example `main`).
2. Require status checks before merging and select the `security` job from the `security-gates` workflow.
3. Require pull requests before merging.
4. Enable **Require signed commits** if your class policy requires verified GPG signatures.
5. Ensure bypass permissions are restricted to repository administrators only.

Until these settings are configured, the workflow YAML alone does not enforce merge blocking.
