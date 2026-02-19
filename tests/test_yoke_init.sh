#!/usr/bin/env bash
set -euo pipefail

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${TESTS_DIR}/helpers.sh"

YOKE_INIT_BIN="${PROJECT_DIR}/bin/yoke-init"

# --- CLI tests ---

test_missing_args() {
  local output
  output="$("${YOKE_INIT_BIN}" 2>&1 || true)"
  assert_contains "${output}" "missing arguments" "error on missing args"
}

test_help_flag() {
  local output
  output="$("${YOKE_INIT_BIN}" -h 2>&1)"
  assert_contains "${output}" "Usage:" "help shows usage"
}

test_syntax_valid() {
  assert_exit_code 0 bash -n "${YOKE_INIT_BIN}"
}

test_existing_project_dir() {
  setup_test_dir
  mkdir -p "${TEST_DIR}/existing-project"
  local output
  output="$("${YOKE_INIT_BIN}" existing-project "https://example.com/fake.git" -d "${TEST_DIR}" 2>&1 || true)"
  assert_contains "${output}" "already exists" "error on existing project dir"
  teardown_test_dir
}

# --- Run all tests ---

run_test test_missing_args
run_test test_help_flag
run_test test_syntax_valid
run_test test_existing_project_dir

report_results "test_yoke_init.sh"
