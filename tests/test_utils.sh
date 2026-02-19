#!/usr/bin/env bash
set -euo pipefail

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${TESTS_DIR}/helpers.sh"
source "${LIB_DIR}/utils.sh"

# --- sanitize_session_name ---

test_sanitize_dots() {
  local result
  result="$(sanitize_session_name "my.project/feat.1")"
  assert_equals "my_project/feat_1" "${result}" "dots replaced with underscores"
}

test_sanitize_colons() {
  local result
  result="$(sanitize_session_name "proj:v2/main")"
  assert_equals "proj_v2/main" "${result}" "colons replaced with underscores"
}

test_sanitize_clean() {
  local result
  result="$(sanitize_session_name "myapp/main")"
  assert_equals "myapp/main" "${result}" "clean name unchanged"
}

test_sanitize_mixed() {
  local result
  result="$(sanitize_session_name "a.b:c/d.e:f")"
  assert_equals "a_b_c/d_e_f" "${result}" "mixed dots and colons"
}

# --- derive_project_name / derive_worktree_name / build_session_name ---

test_derive_project_name() {
  setup_test_dir
  mkdir -p "${TEST_DIR}/myapp/.bare"
  mkdir -p "${TEST_DIR}/myapp/main"

  local result
  result="$(derive_project_name "${TEST_DIR}/myapp/main")"
  assert_equals "myapp" "${result}" "project name from worktree path"

  teardown_test_dir
}

test_derive_worktree_name() {
  local result
  result="$(derive_worktree_name "/home/user/projects/myapp/feat-auth")"
  assert_equals "feat-auth" "${result}" "worktree name from path"
}

test_build_session_name() {
  setup_test_dir
  mkdir -p "${TEST_DIR}/myapp/.bare"
  mkdir -p "${TEST_DIR}/myapp/feat-auth"

  local result
  result="$(build_session_name "${TEST_DIR}/myapp/feat-auth")"
  assert_equals "myapp/feat-auth" "${result}" "full session name"

  teardown_test_dir
}

# --- die ---

test_die_exits_nonzero() {
  assert_exit_code 1 bash -c "source '${LIB_DIR}/utils.sh'; die 'test error'"
}

test_die_writes_stderr() {
  local stderr_output
  stderr_output="$(bash -c "source '${LIB_DIR}/utils.sh'; die 'test error'" 2>&1 1>/dev/null || true)"
  assert_contains "${stderr_output}" "test error" "die writes to stderr"
}

# --- resolve_worktree_path ---

test_resolve_worktree_path_absolute() {
  setup_test_dir
  mkdir -p "${TEST_DIR}/repo"
  git -C "${TEST_DIR}/repo" init -q

  local result
  result="$(resolve_worktree_path "${TEST_DIR}/repo")"
  assert_equals "${TEST_DIR}/repo" "${result}" "absolute path returned"

  teardown_test_dir
}

test_resolve_worktree_path_not_git() {
  setup_test_dir
  mkdir -p "${TEST_DIR}/notgit"

  assert_exit_code 1 bash -c "source '${LIB_DIR}/utils.sh'; resolve_worktree_path '${TEST_DIR}/notgit'"

  teardown_test_dir
}

# --- get_project_root ---

test_get_project_root() {
  setup_test_dir
  mkdir -p "${TEST_DIR}/myapp/.bare"
  mkdir -p "${TEST_DIR}/myapp/main"

  local result
  result="$(get_project_root "${TEST_DIR}/myapp/main")"
  assert_equals "${TEST_DIR}/myapp" "${result}" "project root found"

  teardown_test_dir
}

# --- is_bare_repo_layout ---

test_is_bare_repo_layout_true() {
  setup_test_dir
  mkdir -p "${TEST_DIR}/myapp/.bare"

  assert_exit_code 0 is_bare_repo_layout "${TEST_DIR}/myapp"

  teardown_test_dir
}

test_is_bare_repo_layout_false() {
  setup_test_dir
  mkdir -p "${TEST_DIR}/normalrepo"

  assert_exit_code 1 is_bare_repo_layout "${TEST_DIR}/normalrepo"

  teardown_test_dir
}

# --- Run all tests ---

run_test test_sanitize_dots
run_test test_sanitize_colons
run_test test_sanitize_clean
run_test test_sanitize_mixed
run_test test_derive_project_name
run_test test_derive_worktree_name
run_test test_build_session_name
run_test test_die_exits_nonzero
run_test test_die_writes_stderr
run_test test_resolve_worktree_path_absolute
run_test test_resolve_worktree_path_not_git
run_test test_get_project_root
run_test test_is_bare_repo_layout_true
run_test test_is_bare_repo_layout_false

report_results "test_utils.sh"
