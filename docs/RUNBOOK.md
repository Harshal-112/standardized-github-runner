# Runner Rollout and Rollback Runbook

## 1. Purpose

This runbook describes how to provision, verify, and roll back a standardized GitHub Actions self-hosted runner.

The configuration uses Ansible and targets Ubuntu 24.04 LTS x86_64.

All initial provisioning and lifecycle tests must be performed in a lab or sandbox environment. Never test registration or removal against an organization's production runner without explicit approval.

## 2. Prerequisites

Before applying the configuration, ensure that:

- The target machine runs Ubuntu 24.04 LTS x86_64.
- Ansible is installed on the control machine.
- Administrative access is available.
- The repository is cloned.
- The target has network access to GitHub and required package sources.
- A temporary GitHub Actions runner registration token is available when fresh registration is required.
- A separate removal token is available when deregistration is required.
- Tokens are never committed to Git or stored in repository files.

## 3. Configuration Review

Before provisioning:

1. Review `ansible/roles/runner_setup/defaults/main.yml`.
2. Confirm the runner name, repository URL, directory, user, group, and service name.
3. Confirm that the runner directory does not contain an unrelated registration.
4. Confirm that `configure_github_runner` is `false` unless an explicitly approved lifecycle test is being performed.
5. Review the pinned versions and checksums in `versions.json` and Ansible defaults.

The managed runner must use a separate directory and unique name. Do not reuse or overwrite an unrelated runner registration.

## 4. Applying the Configuration

### 4.1 Provisioning tools only

Run the normal Ansible playbook with runner lifecycle configuration disabled:

```bash
ansible-playbook -i ansible/inventory/hosts.ini ansible/site.yml --ask-become-pass
```

This installs and verifies the standardized tools without registering another GitHub Actions runner.

### 4.2 Registering a new lab runner

Only perform this step on an isolated lab runner after confirming that the target directory and runner name are unique.

1. Generate a short-lived registration token from the appropriate GitHub repository settings.
2. Export the token in the Ansible control-machine environment.
3. Enable `configure_github_runner` explicitly for the lab run.
4. Run the playbook.
5. Unset the registration token immediately after the operation.

Example:

```bash
read -s -p "Runner registration token: " RUNNER_REGISTRATION_TOKEN
echo
export RUNNER_REGISTRATION_TOKEN

ansible-playbook \
  -i ansible/inventory/hosts.ini \
  ansible/site.yml \
  -e configure_github_runner=true \
  --ask-become-pass

unset RUNNER_REGISTRATION_TOKEN
```

Use a shell that reliably executes the cleanup command. If the playbook is interrupted, unset the variable manually.

The runner configuration command receives the token as a process argument. `no_log: true` hides Ansible task output but does not prevent brief exposure through process inspection. Restrict registration to trusted administrators and use short-lived tokens.

Do not enable this option on a machine containing an unrelated or production runner registration.

## 5. Verification

### 5.1 Tool verification

Run:

```bash
./scripts/validate-tools.sh
```

Verify that:

- All required tools are installed.
- Exact tool versions match the central version inventory.
- The validation script reports no failures.

The current successful baseline is:

```text
26 passed
0 failed
```

The count may change as additional checks are introduced.

### 5.2 Runner service verification

Check the intended service:

```bash
sudo systemctl status '<runner-service-name>'
sudo systemctl is-enabled '<runner-service-name>'
```

Check recent service logs:

```bash
sudo journalctl -u '<runner-service-name>' -n 50 --no-pager
```

Verify that:

- The intended service is active.
- The service runs under the configured non-root account.
- The runner appears online in the correct GitHub repository settings.
- The runner has the expected name and labels.
- A validation workflow completes successfully.

Do not use a broad service wildcard to stop or restart runners when multiple registrations may exist.

## 6. Rollback

### 6.1 General precautions

- Identify the exact runner name, directory, repository, and systemd service before taking action.
- Never stop or remove another runner's service.
- Never delete runner credentials or configuration before completing deregistration.
- Restoring a VM snapshot does not automatically remove a registration from GitHub.
- Confirm that the target is the managed lab runner before executing any destructive command.

### 6.2 Lab runner rollback

Perform the following only for the intended disposable lab runner.

Set the values to match the managed runner:

```bash
RUNNER_DIR="/home/harshal/actions-runner-managed"
RUNNER_SERVICE="<exact-runner-service-name>"
```

Stop and disable only that service:

```bash
sudo systemctl disable --now "$RUNNER_SERVICE"
```

Generate a short-lived removal token through the appropriate GitHub repository settings.

Remove the registration:

```bash
read -s -p "Runner removal token: " RUNNER_REMOVE_TOKEN
echo

sudo -u harshal "$RUNNER_DIR/config.sh" remove \
  --unattended \
  --token "$RUNNER_REMOVE_TOKEN"

unset RUNNER_REMOVE_TOKEN
```

The command above assumes the configured runner account is `harshal`. If another account is configured, use that account instead.

Confirm in GitHub repository settings that the temporary runner registration has disappeared.

Only after successful deregistration, remove the service unit and directory:

```bash
sudo rm -f "/etc/systemd/system/$RUNNER_SERVICE"
sudo systemctl daemon-reload
sudo rm -rf "$RUNNER_DIR"
```

Verify that the original runner remains active and online.

If deregistration fails, stop and investigate. Do not delete the directory or its credentials while the GitHub registration may still exist.

### 6.3 Existing runner protection

The original lab runner in this project uses:

```text
/home/harshal/actions-runner
```

Never apply the managed-runner rollback commands to that directory or its systemd service.

### 6.4 Tool configuration rollback

If a tool update causes failures:

1. Identify the affected package or tool version.
2. Restore the previously approved version configuration in `versions.json`.
3. Reapply the Ansible tool setup.
4. Run `scripts/validate-tools.sh`.
5. Confirm that the validation workflow succeeds.

## 7. Security Considerations

- Never commit registration tokens, removal tokens, or Vault credentials.
- Use short-lived GitHub runner tokens.
- Registration tokens may briefly be visible in process arguments.
- Run GitHub Actions jobs as a non-root user.
- Restrict access to runner credential files.
- Use restricted Vault tokens for lab testing.
- Never use production secrets in the lab environment.
- Keep the existing runner registration separate from the managed test runner.

## 8. Version Update Policy

Review pinned versions regularly, preferably monthly.

Before updating a version:

1. Check upstream releases or Ubuntu package availability.
2. Update the central version definition in `versions.json`.
3. Update any related checksums in Ansible defaults.
4. Verify archive checksums.
5. Test changes on a lab VM.
6. Run the tool validation script.
7. Execute all example workflows.
8. Update `docs/TOOLS.md` and submit the changes for review.
