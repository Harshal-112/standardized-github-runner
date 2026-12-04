# Standardized GitHub Actions Runner - Tool Inventory

## Target Environment

- Operating System: Ubuntu 24.04 LTS
- Architecture: x86_64
- Runner: GitHub Actions self-hosted runner
- Runner execution user: Non-root user
- Provisioning: Ansible

## Tool Inventory

Exact version pins are maintained centrally in
[`versions.json`](../versions.json). This file is the single source of truth
for provisioning and validation.

| Tool | Installation Method | Purpose |
|---|---|---|
| Git | APT | Clone repositories and manage source code |
| curl | APT | Make HTTP requests and verify API connectivity |
| jq | APT | Parse and manipulate JSON data |
| GNU tar | APT | Create and inspect build archives |
| zip | APT | Create ZIP release packages |
| unzip | APT | Extract and validate ZIP archives |
| GNU Make | APT | Run standardized project tasks such as linting |
| Node.js | Official binary archive | Execute and test the Node.js example service |
| npm | Bundled with Node.js | Install Node.js dependencies and run scripts |
| Python | APT | Execute and test the Python example service |
| pip | APT | Install Python project dependencies |
| HashiCorp Vault | Official binary archive | Authenticate and read the restricted lab secret |
| GitHub CLI | APT | Inspect GitHub releases and download release assets |
| ca-certificates | APT | Enable trusted HTTPS connections |
| gnupg | APT | Support package repository signing and key verification |
| xz-utils | APT | Extract compressed archives |

## Docker Decision

Docker is intentionally excluded from the standardized tool inventory because
the current acceptance workflows do not require container builds or
Docker-based execution.

Docker can be added when a documented workload requires container-related
operations. Tools should be included based on actual workflow requirements
rather than installed without a defined use case.

## Version Verification

The Ansible role installs the pinned versions.

The validation script at `scripts/validate-tools.sh` checks:

- Exact APT package versions using dpkg.
- Exact Node.js, npm, Python, pip, and Vault versions.
- Git repository and commit functionality.
- curl and jq functionality.
- tar, zip, and unzip archive operations.
- GNU Make execution.
- GitHub CLI version.

The workflow `.github/workflows/runner-check.yml` executes this validation
on the self-hosted runner.

## Version Management

`versions.json` is the authoritative source for pinned tool versions.

- Ansible loads versions from this file.
- `scripts/validate-tools.sh` reads expected versions from this file.
- Workflows should read versions from this file instead of hardcoding them.
- `docs/TOOLS.md` describes tool purposes and installation methods without
  maintaining a second copy of version numbers.

Review versions monthly and update the central file after checking upstream
releases or Ubuntu package availability. Test every update on a lab VM.

## Security and Execution

- Runner jobs execute as a non-root user.
- No runner registration tokens or Vault secrets are stored in the repository.
- Vault integration uses a local development server for lab testing.
- Testing and provisioning are restricted to the project owner's lab environment.

## Scope

The inventory covers tools required by runner validation and example workflows.
Additional tools should only be introduced when a documented workflow requires
them.
