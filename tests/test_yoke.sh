#!/usr/bin/env bash
set -euo pipefail

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${TESTS_DIR}/helpers.sh"

YOKE_BIN="${PROJECT_DIR}/bin/yoke"

# --- CLI tests ---

test_help_flag() {
  local output
  output="$("${YOKE_BIN}" -h 2>&1)"
  assert_contains "${output}" "Usage:" "help shows usage" && \
  assert_exit_code 0 "${YOKE_BIN}" -h
}

test_invalid_flag() {
  assert_exit_code 1 "${YOKE_BIN}" -z
}

test_not_in_worktree() {
  local output
  output="$("${YOKE_BIN}" -d /tmp 2>&1 || true)"
  assert_contains "${output}" "error:" "error when not in worktree"
}

test_syntax_valid() {
  assert_exit_code 0 bash -n "${YOKE_BIN}"
}

# --- Run all tests ---

run_test test_help_flag
run_test test_invalid_flag
run_test test_not_in_worktree
run_test test_syntax_valid

report_results "test_yoke.sh"
