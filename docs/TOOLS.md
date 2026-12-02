# Standardized GitHub Actions Runner - Tool Inventory

## Target Environment

- Operating System: Ubuntu 24.04 LTS
- Architecture: x86_64
- Runner: GitHub Actions self-hosted runner
- Runner execution user: Non-root user
- Provisioning: Ansible

## Pinned Tool Versions

| Tool | Exact Version | Installation Method |
|---|---|---|
| Git | 1:2.43.0-1ubuntu7.4 | APT |
| curl | 8.5.0-2ubuntu10.16 | APT |
| jq | 1.7.1-3ubuntu0.24.04.2 | APT |
| GNU tar | 1.35+dfsg-3ubuntu0.4 | APT |
| zip | 3.0-13ubuntu0.2 | APT |
| unzip | 6.0-28ubuntu4.1 | APT |
| GNU Make | 4.3-4.1build2 | APT |
| Node.js | 22.23.5 | Official binary archive |
| npm | 10.9.9 | Bundled with Node.js |
| Python | 3.12.3 | APT |
| Python APT package | 3.12.3-1ubuntu0.17 | APT |
| Python venv package | 3.12.3-1ubuntu0.17 | APT |
| pip runtime | 24.0 | APT |
| Python pip package | 24.0+dfsg-1ubuntu1.3 | APT |
| HashiCorp Vault | 2.2.2 | Official binary archive |
| GitHub CLI | 2.45.0-1ubuntu0.3 | APT |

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

The workflow `.github/workflows/runner-check.yml` executes this validation on the self-hosted runner.

## Version Management

Tool versions must be updated consistently in:

1. Ansible role defaults and verification tasks.
2. This tool inventory.
3. The validation script.

Changes must be tested on a lab VM before being proposed for deployment.

## Security and Execution

- Runner jobs execute as a non-root user.
- No runner registration tokens or Vault secrets are stored in the repository.
- Vault integration uses a local development server for lab testing.
- Testing and provisioning are restricted to the project owner's lab environment.

## Scope

The inventory covers tools required by runner validation and example workflows. Additional tools should only be introduced when a documented workflow requires them.
