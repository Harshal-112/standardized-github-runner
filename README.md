# Standardized GitHub Actions Runner

An Ansible-managed GitHub Actions self-hosted runner environment for Ubuntu 24.04 LTS (x86_64).

This project standardizes runner environments through pinned tool versions, automated installation, functional validation, and reusable GitHub Actions workflows.

## Objectives

- Provision tools using a single Ansible role.
- Maintain consistent versions through a central `versions.json` file.
- Configure GitHub Actions runners through optional Ansible lifecycle automation.
- Run GitHub Actions jobs as a non-root user.
- Validate installed tool versions and functionality.
- Provide reusable runner validation.
- Demonstrate Node.js, Python, and HashiCorp Vault workflows.
- Demonstrate intentional break/fix recovery.

## Repository Structure

```text
.
├── .github/
│   └── workflows/
│       ├── node-service.yml
│       ├── python-service.yml
│       ├── runner-check.yml
│       ├── reusable-runner-check.yml
│       └── vault-release-helper.yml
├── ansible/
│   ├── inventory/
│   │   └── hosts.ini
│   ├── roles/
│   │   └── runner_setup/
│   │       ├── defaults/
│   │       │   └── main.yml
│   │       └── tasks/
│   │           ├── main.yml
│   │           └── runner.yml
│   └── site.yml
├── docs/
│   ├── RUNBOOK.md
│   └── TOOLS.md
├── examples/
│   ├── node-service/
│   └── python-service/
├── scripts/
│   └── validate-tools.sh
├── versions.json
└── README.md
```

## Target Environment

- Ubuntu 24.04 LTS
- x86_64 architecture
- GitHub Actions self-hosted runner
- Non-root runner execution user
- Ansible Core 2.16 or later

## Prerequisites

- Ubuntu 24.04 LTS lab VM
- Internet connectivity
- A sudo-capable user
- Git and Ansible

Install prerequisites:

```bash
sudo apt update
sudo apt install -y git ansible
```

## Provisioning

**Important:** Perform provisioning and testing on your own lab or sandbox VM. The playbook installs packages and modifies system-level executable links. Do not run it casually on a shared or production runner.

Clone the repository:

```bash
git clone https://github.com/Harshal-112/standardized-github-runner.git
cd standardized-github-runner
```

Run the Ansible playbook:

```bash
ansible-playbook -i ansible/inventory/hosts.ini ansible/site.yml --ask-become-pass
```

The default playbook:

- Installs pinned APT packages.
- Installs Node.js and npm.
- Installs HashiCorp Vault.
- Configures executable links.
- Verifies installed tool versions.

Tool versions and APT package pins are maintained centrally in `versions.json`.

### Runner lifecycle

Runner lifecycle configuration is disabled by default:

```yaml
configure_github_runner: false
```

The default provisioning command installs and verifies tools without registering, replacing, or starting another GitHub Actions runner.

The optional lifecycle tasks support:

- Ensuring a non-root runner user and group exist.
- Creating a separate runner directory.
- Downloading a pinned GitHub Actions runner archive.
- Verifying the archive checksum.
- Registering a runner using a temporary registration token.
- Installing and starting a systemd service.
- Checking existing registration identity and installed runner version.

The lifecycle is opt-in. Do not enable it on a machine containing an unrelated or production runner registration.

The registration token is supplied through:

```text
RUNNER_REGISTRATION_TOKEN
```

Never commit registration tokens or store them in repository files.

The lifecycle currently supports fresh registration and reuse of a matching existing registration. Automatic unregistering, replacement, and complete rollback automation are not implemented.

See [docs/RUNBOOK.md](docs/RUNBOOK.md) before attempting runner registration.

## Environment Validation

Run:

```bash
./scripts/validate-tools.sh
```

The validator checks:

- Exact APT package versions.
- Node.js and npm versions.
- Python, pip, and virtual environment functionality.
- Git repository and commit functionality.
- curl and jq functionality.
- tar, zip, and unzip operations.
- GNU Make execution.
- Vault version.
- GitHub CLI version.

A successful run ends with:

```text
RESULT: ALL CHECKS PASSED
```

## GitHub Actions Workflows

| Workflow | Purpose |
|---|---|
| `runner-check.yml` | Calls the reusable runner validation workflow |
| `reusable-runner-check.yml` | Validates standardized runner tools and versions; can be called by another repository |
| `node-service.yml` | Installs dependencies, tests, builds, and archives a Node.js service |
| `python-service.yml` | Creates a virtual environment, installs dependencies, runs tests and linting |
| `vault-release-helper.yml` | Tests Vault authentication, restricted secret access, GitHub CLI, ZIP assets, and API connectivity |

The reusable workflow targets runners with the expected standardized labels.

External repositories can call it using:

```yaml
jobs:
  runner-validation:
    uses: Harshal-112/standardized-github-runner/.github/workflows/reusable-runner-check.yml@main
```

The caller must have access to the reusable workflow, and its runner must have the required labels.

## Vault Lab Configuration

The Vault workflow expects a local development server on the same VM:

```text
http://127.0.0.1:8200
```

Start it in a separate terminal:

```bash
vault server -dev -dev-listen-address=127.0.0.1:8200
```

Configure a restricted lab token with read-only access to the dummy secret.

Add that token as a repository Actions secret named:

```text
LAB_VAULT_TOKEN
```

Do not use production credentials or expose the Vault root token. The development server stores data in memory, so its data is lost when it stops.

## Docker Decision

Docker is intentionally excluded from the standardized tool inventory because the current acceptance workflows do not require container builds or Docker-based execution.

Docker can be added when a documented workload requires container-related operations. Tools should be included based on actual workflow requirements rather than installed without a defined use case.

## Break/Fix Demonstration

**Warning:** This demonstration temporarily disables the Node.js executable link and can cause running or newly scheduled jobs on the affected runner to fail.

Perform it only on an isolated lab VM with no active runner workloads. Do not perform this demonstration on a shared or production runner.

On your lab VM, temporarily disable the Node.js executable link:

```bash
sudo mv /usr/local/bin/node /usr/local/bin/node.disabled
```

Run the validator:

```bash
./scripts/validate-tools.sh
```

The validator should report failures because Node.js is unavailable.

Restore the environment using Ansible:

```bash
ansible-playbook -i ansible/inventory/hosts.ini ansible/site.yml --ask-become-pass
```

Run validation again:

```bash
./scripts/validate-tools.sh
```

The validator should pass after Ansible restores the executable link.

Only perform this demonstration on your own isolated lab VM.

## Validation Status

Tool installation, version validation, and GitHub Actions workflow checks have been validated in the current lab environment.

Fresh runner registration and deregistration procedures are documented but have not yet been tested on a disposable VM. Do not treat those procedures as production-validated.

A successful CI workflow validates the checks executed by that workflow. It does not independently prove that every runner lifecycle operation works.

## Security

- Runner jobs execute as a non-root user.
- Ordinary workflow jobs must not require sudo.
- Registration tokens must never be committed.
- Runner registration must use short-lived tokens.
- Token arguments may be briefly visible in process listings during registration.
- Vault integration uses a local development server and restricted lab credentials.
- Do not expose production infrastructure or credentials.
- Do not run untrusted pull-request code on a self-hosted runner.
- Keep runner registration credentials and directories protected.

## Documentation

- [TOOLS.md](docs/TOOLS.md): Tool versions, installation methods, and verification details.
- [RUNBOOK.md](docs/RUNBOOK.md): Runner rollout, verification, and rollback procedures.
