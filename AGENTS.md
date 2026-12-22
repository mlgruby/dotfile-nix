# Agent instructions

This repository is the declarative configuration for Satya's personal and work
Macs. Use this file as the shared guide for coding agents. Read the relevant
module and documentation before changing its configuration.

## Configuration and package ownership

- `flake.nix` composes nix-darwin, Home Manager, Stylix, nix-homebrew and the
  agent extras flake. Inputs are pinned in `flake.lock` and
  `home-manager/agent-extras/flake.lock`.
- `hosts.nix` defines shared and per-host settings. `lib/hosts.nix` validates
  them. Keep host-specific values configurable and preserve validation.
- `darwin/` owns macOS defaults, system services, security and Nix policy.
- `home-manager/modules/` owns user program configuration. Keep each program
  in its own module and register new modules in `home-manager/default.nix`.
- `home-manager/modules/packages/` owns grouped user CLI packages and language
  tooling. Prefer project-local toolchains for exact project versions.
- `darwin/homebrew-packages/` owns shared GUI apps, fonts, vendor SDKs and
  selected Homebrew-only CLI tools. Declare third-party taps in `taps.nix`.
  `darwin/homebrew.nix` composes these lists; keep package declarations out of
  that module.
- `darwin/profiles/personal.nix` and `darwin/profiles/work.nix` own profile
  overrides. Use `extraCasks`, `removeCasks`, `extraBrews`, `removeBrews` and
  the other profile options for packages specific to one Mac.
- `home-manager/aliases/` owns modular Zsh aliases and helper functions.
  Keep stateful setup in the relevant program module.

Maintain one owner per package or setting. Preserve the existing
`stateVersion` values and centralized Nix policy unless the task explicitly
requires a migration. Prefer declarative changes in the repository to edits
of generated files or standalone package installs. Homebrew activation
uninstalls casks and formulae removed from the composed package lists.

## Rebuild and update workflows

- Use `rebuild --personal` for `satya-pmbp`, `rebuild --work` for `satya-wmbp`,
  or `rebuild --current` when the current profile is appropriate. Check the
  target before activating a configuration.
- Use `nix flake check --no-build` to evaluate the configuration without
  switching the system. `rebuild-check` previews the current host's build.
- Use `update --personal` or `update --work` for an intentional dependency
  refresh. It updates both lock files, validates the repository, builds the
  configured hosts, upgrades Homebrew and activates the requested profile.
  A failed update restores its saved lock files. A normal rebuild uses the
  existing pins.
- For rollback, use `rollback` to select a generation or `rollback --previous`
  to return to the preceding generation.
- When asked to apply a change, verify the activation result and the relevant
  installed package, generated file, or live service. Report any failure and
  the actual system state instead of assuming that a successful Nix build
  means activation succeeded.

## Performance and runtime behavior

- Keep interactive shell startup fast. Load AWS SSO helpers lazily, deduplicate
  PATH and avoid network calls or expensive initialization in Zsh startup.
- Keep terminal status scripts nonblocking. Reuse cached results and prevent
  overlapping provider refreshes. AI usage is configured to refresh after 60
  seconds on either power source, with both short and weekly quota windows
  where supported.
- Herdr's dev status mod uses the same status scripts as tmux. Keep shared
  status behavior in `home-manager/scripts/tmux/status/` and Herdr-specific UI
  in `home-manager/modules/herdr/app/`. Herdr settings, layout and keybindings
  belong in the Nix-managed Herdr module.
- Use `scripts/monitoring/analyze-build-performance.sh` when investigating
  build and store performance.

## Secrets and workspace safety

- Preserve existing local changes. Review the worktree and limit edits to
  the requested task.
- Keep credentials, tokens, private keys, private account data and local Git
  identity files out of version control, Nix store outputs and command logs.
  Work and personal Git email addresses belong in local Git config files.
- Keep host configuration validation, package ownership and profile separation
  intact. Avoid introducing duplicate packages or implicit global side effects.

## Validation before pull requests

GitHub Actions runs `scripts/testing/pre-pr-check.sh` on pull requests and
`nix flake check` on pushes to main. Before creating or updating a PR:

- Run `./scripts/testing/pre-pr-check.sh` and confirm all checks pass. It runs
  the onboarding guardrails, strict shellcheck, flake evaluation, Zsh syntax
  checks and Herdr Python unit tests.
- Run `./scripts/testing/pre-pr-check.sh --build` when Nix inputs, lock files
  or module/package derivations change.
- When modifying Zsh aliases, helpers or integration scripts, smoke-test in a
  clean Zsh shell and verify standard builtins and commands are not shadowed.
- Report the actual local check results in the PR summary. Surface failed or
  unavailable checks instead of marking them as passed.

## Graphify

When `graphify-out/graph.json` exists, start architecture and codebase questions
with `graphify query "<question>"` or the `query_graph` MCP tool. Use
`graphify path "<A>" "<B>"` / `shortest_path` for relationships and
`graphify explain "<concept>"` / `get_node` for focused concepts.
Use `graphify-out/wiki/index.md` for broad navigation when present. Read
`graphify-out/GRAPH_REPORT.md` for architecture reviews or when scoped queries
are insufficient. After changing code, run `graphify update .` when the local
graph and tool are available. If they are unavailable, inspect the source
directly.

## Reference documentation

- [Repository overview](README.md)
- [Configuration basics](docs/guides/configuration-basics.md)
- [Package management](docs/guides/package-management.md)
- [Toolchain ownership](docs/guides/toolchain-ownership.md)
- [Home Manager package groups](home-manager/modules/packages/README.md)
- [Alias documentation](home-manager/aliases/README.md)
- [Documentation index](docs/README.md)
- [Refactoring backlog](docs/refactoring-backlog.md)
