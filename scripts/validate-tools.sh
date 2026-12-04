
#!/usr/bin/env bash

set -Eeuo pipefail

# Locate the repository independently of the current working directory.
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
VERSIONS_FILE="$REPO_ROOT/versions.json"

# Load and validate the central version configuration.
if [[ ! -f "$VERSIONS_FILE" ]]; then
  echo "[FAIL] versions.json not found at $VERSIONS_FILE" >&2
  exit 1
fi

if ! python3 -m json.tool "$VERSIONS_FILE" >/dev/null 2>&1; then
  echo "[FAIL] versions.json is not valid JSON" >&2
  exit 1
fi

read_version() {
  python3 -c '
import json, sys
with open(sys.argv[1], encoding="utf-8") as f:
    data = json.load(f)
value = data[sys.argv[2]]
if not isinstance(value, str):
    raise SystemExit(f"Expected a string for {sys.argv[2]}")
print(value)
' "$VERSIONS_FILE" "$1"
}

EXPECTED_NODE="${EXPECTED_NODE:-$(read_version nodejs_version)}"
EXPECTED_NPM="${EXPECTED_NPM:-$(read_version npm_version)}"
EXPECTED_PYTHON="${EXPECTED_PYTHON:-$(read_version python_version)}"
EXPECTED_PIP="${EXPECTED_PIP:-$(read_version pip_version)}"
EXPECTED_VAULT="${EXPECTED_VAULT:-$(read_version vault_version)}"

PASS_COUNT=0
FAIL_COUNT=0

pass() {
  echo "[PASS] $1"
  ((PASS_COUNT+=1))
}

fail() {
  echo "[FAIL] $1" >&2
  ((FAIL_COUNT+=1))
}

check_command() {
  local tool="$1"

  if command -v "$tool" >/dev/null 2>&1; then
    pass "$tool is installed"
  else
    fail "$tool is missing"
  fi
}

check_package_version() {
  local package="$1"
  local expected="$2"
  local actual

  if ! dpkg-query -W -f='${Version}' "$package" >/dev/null 2>&1; then
    fail "$package is not installed"
    return
  fi

  actual=$(dpkg-query -W -f='${Version}' "$package")

  if [[ "$actual" == "$expected" ]]; then
    pass "$package version $actual"
  else
    fail "$package expected $expected, found $actual"
  fi
}

check_exact_version() {
  local tool="$1"
  local expected="$2"
  shift 2
  local actual

  if ! command -v "$tool" >/dev/null 2>&1; then
    fail "$tool is missing"
    return
  fi

  if ! actual=$("$@" 2>&1); then
    fail "$tool could not report its version: $actual"
    return
  fi

  if [[ "$actual" == "$expected" ]]; then
    pass "$tool version $actual"
  else
    fail "$tool expected $expected, found $actual"
  fi
}

echo "=========================================="
echo " Standardized Runner Environment Check"
echo "=========================================="
echo "Version source: $VERSIONS_FILE"

TEMP_DIR=$(mktemp -d)
trap 'rm -rf "$TEMP_DIR"' EXIT

echo ""
echo "===== APT PACKAGE VERSION CHECKS ====="

while IFS= read -r package_pin; do
  [[ -n "$package_pin" ]] || continue

  package="${package_pin%%=*}"
  expected="${package_pin#*=}"

  check_package_version "$package" "$expected"
done < <(
  python3 -c '
import json, sys
with open(sys.argv[1], encoding="utf-8") as f:
    data = json.load(f)
for package in data["apt_packages"]:
    print(package)
' "$VERSIONS_FILE"
)

echo ""
echo "===== NODE.JS AND NPM ====="

check_exact_version node "$EXPECTED_NODE" node -p "process.versions.node"
check_exact_version npm "$EXPECTED_NPM" npm --version

if node -e "const x = {status: 'ok'}; if (x.status !== 'ok') process.exit(1)"; then
  pass "Node.js functional test"
else
  fail "Node.js functional test"
fi

echo ""
echo "===== PYTHON, PIP AND VENV ====="

check_exact_version python3.12 "$EXPECTED_PYTHON" python3.12 -c \
  "import platform; print(platform.python_version())"

if python3.12 -m pip --version >/dev/null 2>&1; then
  ACTUAL_PIP=$(python3.12 -m pip --version | awk '{print $2}')
  if [[ "$ACTUAL_PIP" == "$EXPECTED_PIP" ]]; then
    pass "pip version $ACTUAL_PIP"
  else
    fail "pip expected $EXPECTED_PIP, found $ACTUAL_PIP"
  fi
else
  fail "Python pip is unavailable"
fi

if python3.12 -m venv "$TEMP_DIR/test-venv"; then
  pass "Python venv creation"
else
  fail "Python venv creation"
fi

if python3.12 -c "import json; assert json.loads('{\"status\":\"ok\"}')['status'] == 'ok'"; then
  pass "Python JSON functional test"
else
  fail "Python JSON functional test"
fi

echo ""
echo "===== GIT ====="

if git init -q "$TEMP_DIR/git-test" &&
   cd "$TEMP_DIR/git-test" &&
   git config user.name "Runner Test" &&
   git config user.email "runner-test@example.com" &&
   echo "test" > test.txt &&
   git add test.txt &&
   git commit -qm "Test commit" &&
   git log -1 --oneline >/dev/null; then
  pass "Git repository and commit test"
else
  fail "Git functional test"
fi

echo ""
echo "===== CURL ====="

if curl --version >/dev/null 2>&1; then
  pass "curl executable test"
else
  fail "curl executable test"
fi

echo ""
echo "===== JQ ====="

if printf '{"status":"ok"}' | jq -e '.status == "ok"' >/dev/null; then
  pass "jq JSON parsing test"
else
  fail "jq JSON parsing test"
fi

echo ""
echo "===== ARCHIVE TOOLS ====="

if tar -czf "$TEMP_DIR/test.tar.gz" -C "$TEMP_DIR" git-test &&
   tar -tzf "$TEMP_DIR/test.tar.gz" >/dev/null; then
  pass "tar archive test"
else
  fail "tar archive test"
fi

if zip -qr "$TEMP_DIR/test.zip" "$TEMP_DIR/git-test" &&
   unzip -t "$TEMP_DIR/test.zip" >/dev/null; then
  pass "zip and unzip archive test"
else
  fail "zip/unzip archive test"
fi

echo ""
echo "===== GNU MAKE ====="

printf 'check:\n\t@echo make-ok\n' > "$TEMP_DIR/Makefile"

if make -s -C "$TEMP_DIR" check | grep -qx "make-ok"; then
  pass "make execution test"
else
  fail "make execution test"
fi

echo ""
echo "===== HASHICORP VAULT ====="

if command -v vault >/dev/null 2>&1; then
  ACTUAL_VAULT=$(vault version 2>&1 | awk 'NR==1 {print $2}' | sed 's/^v//')

  if [[ "$ACTUAL_VAULT" == "$EXPECTED_VAULT" ]]; then
    pass "Vault version $ACTUAL_VAULT"
  else
    fail "Vault expected $EXPECTED_VAULT, found $ACTUAL_VAULT"
  fi
else
  fail "Vault is missing"
fi

echo ""
echo "===== GITHUB CLI ====="

if command -v gh >/dev/null 2>&1; then
  ACTUAL_GH=$(gh --version | awk 'NR==1 {print $3}')

  GH_PACKAGE_PIN=$(
    python3 -c '
import json, sys
with open(sys.argv[1], encoding="utf-8") as f:
    data = json.load(f)
for item in data["apt_packages"]:
    if item.startswith("gh="):
        print(item.split("=", 1)[1])
        break
else:
    raise SystemExit("gh package pin missing from versions.json")
' "$VERSIONS_FILE"
  )

  EXPECTED_GH="${GH_PACKAGE_PIN%%-*}"

  if [[ "$ACTUAL_GH" == "$EXPECTED_GH" ]]; then
    pass "GitHub CLI version $ACTUAL_GH"
  else
    fail "GitHub CLI expected $EXPECTED_GH, found $ACTUAL_GH"
  fi
else
  fail "GitHub CLI is missing"
fi

echo ""
echo "=========================================="
echo " Validation Summary"
echo "=========================================="
echo "Passed: $PASS_COUNT"
echo "Failed: $FAIL_COUNT"

if (( FAIL_COUNT > 0 )); then
  echo "RESULT: FAILED"
  exit 1
fi

echo "RESULT: ALL CHECKS PASSED"
