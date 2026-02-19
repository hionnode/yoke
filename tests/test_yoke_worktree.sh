#!/usr/bin/env bash
set -euo pipefail

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${TESTS_DIR}/helpers.sh"

YOKE_WORKTREE_BIN="${PROJECT_DIR}/bin/yoke-worktree"

# --- CLI tests ---

test_syntax_valid() {
  assert_exit_code 0 bash -n "${YOKE_WORKTREE_BIN}"
}

# --- Run all tests ---

run_test test_syntax_valid

report_results "test_yoke_worktree.sh"
