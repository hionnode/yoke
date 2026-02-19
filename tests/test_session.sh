#!/usr/bin/env bash
set -euo pipefail

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${TESTS_DIR}/helpers.sh"
source "${LIB_DIR}/utils.sh"
source "${LIB_DIR}/session.sh"

# Use a dedicated tmux socket for test isolation
TMUX_SOCKET="yoke-test-$$"
TMUX_CMD="tmux -L ${TMUX_SOCKET}"

# Override session functions to use test socket
session_exists() {
  ${TMUX_CMD} has-session -t "=${1}" 2>/dev/null
}

create_session() {
  ${TMUX_CMD} new-session -d -s "${1}" -c "${2}"
}

kill_session() {
  ${TMUX_CMD} kill-session -t "=${1}"
}

set_session_options() {
  local session_name="${1}"
  local project_root="${2}"
  local worktree_name="${3}"
  ${TMUX_CMD} set-option -t "=${session_name}" detach-on-destroy off 2>/dev/null || true
  ${TMUX_CMD} set-option -t "=${session_name}" default-terminal "tmux-256color"
  ${TMUX_CMD} set-option -t "=${session_name}" escape-time 0
  ${TMUX_CMD} set-option -t "=${session_name}:" -w pane-border-status top 2>/dev/null || true
  ${TMUX_CMD} set-environment -t "=${session_name}" PROJECT_ROOT "${project_root}"
  ${TMUX_CMD} set-environment -t "=${session_name}" WORKTREE "${worktree_name}"
}

list_sessions_for_project() {
  ${TMUX_CMD} list-sessions -F "#{session_name}" 2>/dev/null | grep "^${1}/" || true
}

cleanup_tmux() {
  ${TMUX_CMD} kill-server 2>/dev/null || true
}

# --- session_exists ---

test_session_exists_true() {
  cleanup_tmux
  ${TMUX_CMD} new-session -d -s "test-session" -c /tmp
  session_exists "test-session"
  local result=$?
  cleanup_tmux
  assert_equals "0" "${result}" "session exists returns 0"
}

test_session_exists_false() {
  cleanup_tmux
  local result=0
  session_exists "nonexistent" || result=$?
  assert_not_equals "0" "${result}" "session not exists returns nonzero"
}

# --- create_session ---

test_create_session() {
  cleanup_tmux
  setup_test_dir
  create_session "test-create" "${TEST_DIR}"
  session_exists "test-create"
  local result=$?
  cleanup_tmux
  teardown_test_dir
  assert_equals "0" "${result}" "created session exists"
}

test_create_session_working_dir() {
  cleanup_tmux
  setup_test_dir
  create_session "test-cwd" "${TEST_DIR}"
  # Use list-panes to get pane_current_path (display-message can be empty for detached sessions)
  local cwd
  cwd="$(${TMUX_CMD} list-panes -t "=test-cwd" -F "#{pane_current_path}" | head -1)"
  cleanup_tmux
  teardown_test_dir
  assert_equals "${TEST_DIR}" "${cwd}" "session working directory matches"
}

# --- set_session_options ---

test_set_session_options() {
  cleanup_tmux
  setup_test_dir
  create_session "test-opts" "${TEST_DIR}"
  set_session_options "test-opts" "/path/to/project" "main"

  local escape_time
  escape_time="$(${TMUX_CMD} show-option -t "=test-opts" -v escape-time)"
  cleanup_tmux
  teardown_test_dir
  assert_equals "0" "${escape_time}" "escape-time is 0"
}

test_set_session_env_vars() {
  cleanup_tmux
  setup_test_dir
  create_session "test-env" "${TEST_DIR}"
  set_session_options "test-env" "/path/to/project" "feat-auth"

  local project_root
  project_root="$(${TMUX_CMD} show-environment -t "=test-env" PROJECT_ROOT | cut -d= -f2)"
  local worktree
  worktree="$(${TMUX_CMD} show-environment -t "=test-env" WORKTREE | cut -d= -f2)"

  cleanup_tmux
  teardown_test_dir
  assert_equals "/path/to/project" "${project_root}" "PROJECT_ROOT env var" && \
  assert_equals "feat-auth" "${worktree}" "WORKTREE env var"
}

# --- is_inside_tmux ---

test_is_inside_tmux_true() {
  TMUX="/tmp/tmux-fake/default,12345,0"
  is_inside_tmux
  local result=$?
  unset TMUX
  assert_equals "0" "${result}" "inside tmux returns 0"
}

test_is_inside_tmux_false() {
  local saved_tmux="${TMUX:-}"
  unset TMUX
  local result=0
  is_inside_tmux || result=$?
  if [[ -n "${saved_tmux}" ]]; then
    export TMUX="${saved_tmux}"
  fi
  assert_not_equals "0" "${result}" "outside tmux returns nonzero"
}

# --- kill_session ---

test_kill_session() {
  cleanup_tmux
  ${TMUX_CMD} new-session -d -s "test-kill" -c /tmp
  kill_session "test-kill"
  local result=0
  session_exists "test-kill" || result=$?
  cleanup_tmux
  assert_not_equals "0" "${result}" "killed session no longer exists"
}

# --- list_sessions_for_project ---

test_list_sessions_for_project() {
  cleanup_tmux
  ${TMUX_CMD} new-session -d -s "myapp/main" -c /tmp
  ${TMUX_CMD} new-session -d -s "myapp/feat" -c /tmp
  ${TMUX_CMD} new-session -d -s "other/main" -c /tmp

  local result
  result="$(list_sessions_for_project "myapp")"

  cleanup_tmux
  assert_contains "${result}" "myapp/main" "lists myapp/main" && \
  assert_contains "${result}" "myapp/feat" "lists myapp/feat" && \
  assert_not_contains "${result}" "other/main" "excludes other project"
}

# --- Run all tests ---

run_test test_session_exists_true
run_test test_session_exists_false
run_test test_create_session
run_test test_create_session_working_dir
run_test test_set_session_options
run_test test_set_session_env_vars
run_test test_is_inside_tmux_true
run_test test_is_inside_tmux_false
run_test test_kill_session
run_test test_list_sessions_for_project

# Final cleanup
cleanup_tmux

report_results "test_session.sh"
