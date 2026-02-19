#!/usr/bin/env bash
# helpers.sh — Minimal test framework for yoke
set -euo pipefail

_TESTS_PASSED=0
_TESTS_FAILED=0
_TESTS_RUN=0
_CURRENT_TEST=""

# Source all library files relative to this helper
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "${TESTS_DIR}")"
LIB_DIR="${PROJECT_DIR}/lib"

# Assert two strings are equal
assert_equals() {
  local expected="${1}"
  local actual="${2}"
  local label="${3:-assert_equals}"

  if [[ "${expected}" == "${actual}" ]]; then
    return 0
  else
    echo "  FAIL: ${label}" >&2
    echo "    expected: '${expected}'" >&2
    echo "    actual:   '${actual}'" >&2
    return 1
  fi
}

# Assert two strings are not equal
assert_not_equals() {
  local unexpected="${1}"
  local actual="${2}"
  local label="${3:-assert_not_equals}"

  if [[ "${unexpected}" != "${actual}" ]]; then
    return 0
  else
    echo "  FAIL: ${label}" >&2
    echo "    unexpected: '${unexpected}'" >&2
    echo "    actual:     '${actual}'" >&2
    return 1
  fi
}

# Run a command and check its exit code
assert_exit_code() {
  local expected="${1}"
  shift
  local actual
  set +e
  "$@" >/dev/null 2>&1
  actual=$?
  set -e

  if [[ "${actual}" -eq "${expected}" ]]; then
    return 0
  else
    echo "  FAIL: exit code for '$*'" >&2
    echo "    expected: ${expected}" >&2
    echo "    actual:   ${actual}" >&2
    return 1
  fi
}

# Assert haystack contains needle
assert_contains() {
  local haystack="${1}"
  local needle="${2}"
  local label="${3:-assert_contains}"

  if [[ "${haystack}" == *"${needle}"* ]]; then
    return 0
  else
    echo "  FAIL: ${label}" >&2
    echo "    haystack: '${haystack}'" >&2
    echo "    needle:   '${needle}'" >&2
    return 1
  fi
}

# Assert haystack does not contain needle
assert_not_contains() {
  local haystack="${1}"
  local needle="${2}"
  local label="${3:-assert_not_contains}"

  if [[ "${haystack}" != *"${needle}"* ]]; then
    return 0
  else
    echo "  FAIL: ${label}" >&2
    echo "    haystack should not contain: '${needle}'" >&2
    return 1
  fi
}

# Assert a file exists
assert_file_exists() {
  local path="${1}"
  if [[ -f "${path}" ]]; then
    return 0
  else
    echo "  FAIL: file does not exist: ${path}" >&2
    return 1
  fi
}

# Assert a file does not exist
assert_file_not_exists() {
  local path="${1}"
  if [[ ! -f "${path}" ]]; then
    return 0
  else
    echo "  FAIL: file should not exist: ${path}" >&2
    return 1
  fi
}

# Create a temporary directory for test isolation
setup_test_dir() {
  TEST_DIR="$(cd "$(mktemp -d)" && pwd -P)"
  export TEST_DIR
}

# Remove the temporary test directory
teardown_test_dir() {
  if [[ -n "${TEST_DIR:-}" && -d "${TEST_DIR}" ]]; then
    rm -rf "${TEST_DIR}"
  fi
}

# Create a mock PATH with specified commands as stubs
# Usage: setup_mock_path cmd1 cmd2 cmd3
setup_mock_path() {
  local mock_bin
  mock_bin="$(mktemp -d)"
  for cmd in "$@"; do
    printf '#!/usr/bin/env bash\nexit 0\n' > "${mock_bin}/${cmd}"
    chmod +x "${mock_bin}/${cmd}"
  done
  export ORIGINAL_PATH="${PATH}"
  export PATH="${mock_bin}:${PATH}"
  export MOCK_BIN="${mock_bin}"
}

# Restore original PATH after mock
teardown_mock_path() {
  if [[ -n "${ORIGINAL_PATH:-}" ]]; then
    export PATH="${ORIGINAL_PATH}"
  fi
  if [[ -n "${MOCK_BIN:-}" && -d "${MOCK_BIN}" ]]; then
    rm -rf "${MOCK_BIN}"
  fi
}

# Run a single test function, track pass/fail
run_test() {
  local test_fn="${1}"
  _CURRENT_TEST="${test_fn}"
  (( _TESTS_RUN++ )) || true

  if "${test_fn}"; then
    (( _TESTS_PASSED++ )) || true
    if [[ "${VERBOSE:-0}" == "1" ]]; then
      echo "  PASS: ${test_fn}"
    fi
  else
    (( _TESTS_FAILED++ )) || true
    echo "  FAIL: ${test_fn}"
  fi
}

# Print summary and return appropriate exit code
report_results() {
  local file_name="${1:-tests}"
  echo ""
  echo "${file_name}: ${_TESTS_PASSED} passed, ${_TESTS_FAILED} failed (${_TESTS_RUN} total)"

  if [[ ${_TESTS_FAILED} -gt 0 ]]; then
    return 1
  fi
  return 0
}
