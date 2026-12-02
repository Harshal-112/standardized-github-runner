# Standardized GitHub Actions Runner

An Ansible-managed GitHub Actions self-hosted runner environment for Ubuntu 24.04 LTS (x86_64).

This project standardizes runner environments by installing pinned tool versions, validating their functionality, and providing example CI workflows for Node.js, Python, and HashiCorp Vault.

## Objectives

- Provision tools using a single Ansible role.
- Maintain consistent, pinned tool versions.
- Run GitHub Actions jobs as a non-root user.
- Validate exact tool versions and functionality.
- Demonstrate Node.js, Python, and Vault workflows.
- Demonstrate break/fix recovery.

## Repository Structure

    .
    ├── .github/
    │   └── workflows/
    │       ├── node-service.yml
    │       ├── python-service.yml
    │       ├── runner-check.yml
    │       └── vault-release-helper.yml
    ├── ansible/
    │   ├── inventory/
    │   │   └── hosts.ini
    │   ├── roles/
    │   │   └── runner_setup/
    │   │       ├── defaults/
    │   │       │   └── main.yml
    │   │       └── tasks/
    │   │           └── main.yml
    │   └── site.yml
    ├── docs/
    │   └── TOOLS.md
    ├── examples/
    │   ├── node-service/
    │   └── python-service/
    └── scripts/
        └── validate-tools.sh

## Target Environment

- Ubuntu 24.04 LTS
- x86_64 architecture
- GitHub Actions self-hosted runner
- Non-root runner execution user
- Ansible Core 2.16 or later

## Prerequisites

- Ubuntu 24.04 LTS VM
- Internet connectivity
- A sudo-capable user
- Git and Ansible
- A GitHub repository where you can register a self-hosted runner

Install prerequisites:

    sudo apt update
    sudo apt install -y git ansible

## Provisioning

Clone the repository on a fresh VM:

    git clone https://github.com/Harshal-112/standardized-github-runner.git
    cd standardized-github-runner

Run the Ansible playbook:

    ansible-playbook -i ansible/inventory/hosts.ini ansible/site.yml --ask-become-pass

The playbook installs pinned APT packages, Node.js, npm, and Vault. It also configures executable links and verifies installed versions.

Ansible provisions the tools. It does not register or install the GitHub Actions runner service.

## Runner Registration

1. Open the repository's Settings page on GitHub.
2. Navigate to Actions → Runners.
3. Select New self-hosted runner.
4. Choose Linux and x64.
5. Follow GitHub's generated installation and configuration instructions.
6. Configure the runner using the short-lived registration token.

Use these labels:

    self-hosted,linux,x64,ubuntu-24.04,standardized

Run the runner as a non-root user and install it as a service using the runner package's service instructions.

Never commit registration tokens or other secrets.

## Environment Validation

Run:

    ./scripts/validate-tools.sh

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

    RESULT: ALL CHECKS PASSED

The runner-check.yml workflow executes this validator on the self-hosted runner.

## Example Workflows

| Workflow | Purpose |
|---|---|
| runner-check.yml | Validates the runner environment |
| node-service.yml | Installs dependencies, tests, builds, and archives a Node.js service |
| python-service.yml | Creates a virtual environment, installs dependencies, runs tests and linting |
| vault-release-helper.yml | Tests Vault authentication, restricted secret access, GitHub CLI, ZIP assets, and API connectivity |

The workflows target the standardized self-hosted runner labels. They can be triggered through their configured push events or manually through GitHub Actions where workflow dispatch is enabled.

## Vault Lab Configuration

The Vault workflow expects a local development server on the same VM:

    http://127.0.0.1:8200

Start it in a separate terminal:

    vault server -dev -dev-listen-address=127.0.0.1:8200

Configure a restricted lab token with read-only access to the dummy secret.

Add that token as a repository Actions secret named:

    LAB_VAULT_TOKEN

Do not use production credentials or expose the Vault root token. The development server stores data in memory, so its data is lost when it stops.

## Break/Fix Demonstration

On your lab VM, temporarily disable the Node.js executable link:

    sudo mv /usr/local/bin/node /usr/local/bin/node.disabled

Run the validator:

    ./scripts/validate-tools.sh

The validator should report failures because Node.js is unavailable.

Restore the environment using Ansible:

    ansible-playbook -i ansible/inventory/hosts.ini ansible/site.yml --ask-become-pass

Run validation again:

    ./scripts/validate-tools.sh

The validator should pass after Ansible restores the executable link.

Only perform this demonstration on your own lab VM.

## Security

- Runner jobs execute as a non-root user.
- Ordinary workflow jobs must not require sudo.
- Registration tokens must never be committed.
- Vault integration uses a local development server and restricted lab credentials.
- Do not expose production infrastructure or credentials.
- Do not run untrusted pull-request code on a self-hosted runner.

## Documentation

See [docs/TOOLS.md](docs/TOOLS.md) for pinned tool versions, installation methods, and version verification details.
