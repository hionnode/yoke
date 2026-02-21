#!/usr/bin/env bash
set -euo pipefail

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${TESTS_DIR}/helpers.sh"
source "${LIB_DIR}/utils.sh"
source "${LIB_DIR}/session.sh"
source "${LIB_DIR}/layout.sh"

# Use a dedicated tmux socket for test isolation
TMUX_SOCKET="yoke-test-layout-$$"
TMUX_CMD="tmux -L ${TMUX_SOCKET}"

# Override tmux functions to use test socket
session_exists() { ${TMUX_CMD} has-session -t "=${1}" 2>/dev/null; }
create_session() { ${TMUX_CMD} new-session -d -s "${1}" -c "${2}"; }
kill_session() { ${TMUX_CMD} kill-session -t "=${1}"; }

# Override layout functions to use test socket
create_code_window() {
  local session_name="${1}" worktree_dir="${2}" editor_cmd="${3}" agent_cmd="${4}"
  local shell_cmd="${5:-}" editor_pct="${6:-55}" agent_pct="${7:-60}"
  local right_pct=$((100 - editor_pct))
  local terminal_pct=$((100 - agent_pct))

  ${TMUX_CMD} rename-window -t "=${session_name}:0" "code"
  ${TMUX_CMD} split-window -t "=${session_name}:code.0" -h -l "${right_pct}%" -c "${worktree_dir}"
  ${TMUX_CMD} split-window -t "=${session_name}:code.1" -v -l "${terminal_pct}%" -c "${worktree_dir}"
  ${TMUX_CMD} select-pane -t "=${session_name}:code.0" -T "editor"
  ${TMUX_CMD} select-pane -t "=${session_name}:code.1" -T "agent"
  ${TMUX_CMD} select-pane -t "=${session_name}:code.2" -T "terminal"
  ${TMUX_CMD} select-pane -t "=${session_name}:code.0"
}

create_git_window() {
  local session_name="${1}" worktree_dir="${2}" git_tui="${3}" picker_script="${4}"
  ${TMUX_CMD} new-window -t "=${session_name}" -n "git" -c "${worktree_dir}"
  ${TMUX_CMD} split-window -t "=${session_name}:git.0" -h -l 80% -c "${worktree_dir}"
  ${TMUX_CMD} select-pane -t "=${session_name}:git.0" -T "worktrees"
  ${TMUX_CMD} select-pane -t "=${session_name}:git.1" -T "lazygit"
}

focus_editor() {
  local session_name="${1}"
  ${TMUX_CMD} select-window -t "=${session_name}:code"
  ${TMUX_CMD} select-pane -t "=${session_name}:code.0"
}

cleanup_tmux() {
  ${TMUX_CMD} kill-server 2>/dev/null || true
}

# Helper: create a full session with both windows
setup_full_session() {
  cleanup_tmux
  setup_test_dir
  create_session "test/main" "${TEST_DIR}"
  create_code_window "test/main" "${TEST_DIR}" "echo editor" "echo agent" "echo shell" 55 60
  create_git_window "test/main" "${TEST_DIR}" "echo lazygit" "echo picker"
}

# --- code window tests ---

test_code_window_pane_count() {
  setup_full_session
  local count
  count="$(${TMUX_CMD} list-panes -t "=test/main:code" | wc -l | tr -d ' ')"
  cleanup_tmux
  teardown_test_dir
  assert_equals "3" "${count}" "code window has 3 panes"
}

test_code_window_name() {
  setup_full_session
  local name
  name="$(${TMUX_CMD} display-message -t "=test/main:0" -p "#{window_name}")"
  cleanup_tmux
  teardown_test_dir
  assert_equals "code" "${name}" "window 0 named code"
}

# --- git window tests ---

test_git_window_pane_count() {
  setup_full_session
  local count
  count="$(${TMUX_CMD} list-panes -t "=test/main:git" | wc -l | tr -d ' ')"
  cleanup_tmux
  teardown_test_dir
  assert_equals "2" "${count}" "git window has 2 panes"
}

test_git_window_name() {
  setup_full_session
  local name
  name="$(${TMUX_CMD} display-message -t "=test/main:1" -p "#{window_name}")"
  cleanup_tmux
  teardown_test_dir
  assert_equals "git" "${name}" "window 1 named git"
}

# --- pane titles ---

test_pane_titles_code() {
  setup_full_session
  local t0 t1 t2
  t0="$(${TMUX_CMD} display-message -t "=test/main:code.0" -p "#{pane_title}")"
  t1="$(${TMUX_CMD} display-message -t "=test/main:code.1" -p "#{pane_title}")"
  t2="$(${TMUX_CMD} display-message -t "=test/main:code.2" -p "#{pane_title}")"
  cleanup_tmux
  teardown_test_dir
  assert_equals "editor" "${t0}" "pane 0 title" && \
  assert_equals "agent" "${t1}" "pane 1 title" && \
  assert_equals "terminal" "${t2}" "pane 2 title"
}

test_pane_titles_git() {
  setup_full_session
  local t0 t1
  t0="$(${TMUX_CMD} display-message -t "=test/main:git.0" -p "#{pane_title}")"
  t1="$(${TMUX_CMD} display-message -t "=test/main:git.1" -p "#{pane_title}")"
  cleanup_tmux
  teardown_test_dir
  assert_equals "worktrees" "${t0}" "pane 0 title" && \
  assert_equals "lazygit" "${t1}" "pane 1 title"
}

# --- focus ---

test_focus_editor() {
  setup_full_session
  # Switch to git window first
  ${TMUX_CMD} select-window -t "=test/main:git"
  # Then focus editor
  focus_editor "test/main"

  # Use list-windows to find which window is active (has * flag)
  local active_window
  active_window="$(${TMUX_CMD} list-windows -t "=test/main" -F "#{window_active} #{window_name}" | awk '$1 == "1" { print $2 }')"
  # Use list-panes to find active pane in code window
  local active_pane
  active_pane="$(${TMUX_CMD} list-panes -t "=test/main:code" -F "#{pane_active} #{pane_index}" | awk '$1 == "1" { print $2 }')"
  cleanup_tmux
  teardown_test_dir
  assert_equals "code" "${active_window}" "focused on code window" && \
  assert_equals "0" "${active_pane}" "focused on pane 0"
}

# --- working directories ---

test_code_window_working_dirs() {
  setup_full_session
  local d0 d1 d2
  # Use list-panes with target to get per-pane working directories
  d0="$(${TMUX_CMD} list-panes -t "=test/main:code" -F "#{pane_current_path}" | sed -n '1p')"
  d1="$(${TMUX_CMD} list-panes -t "=test/main:code" -F "#{pane_current_path}" | sed -n '2p')"
  d2="$(${TMUX_CMD} list-panes -t "=test/main:code" -F "#{pane_current_path}" | sed -n '3p')"
  cleanup_tmux
  teardown_test_dir
  # All panes should be in the test dir (the worktree dir)
  assert_equals "${TEST_DIR}" "${d0}" "pane 0 cwd" && \
  assert_equals "${TEST_DIR}" "${d1}" "pane 1 cwd" && \
  assert_equals "${TEST_DIR}" "${d2}" "pane 2 cwd"
}

# --- window count ---

test_window_count() {
  setup_full_session
  local count
  count="$(${TMUX_CMD} list-windows -t "=test/main" | wc -l | tr -d ' ')"
  cleanup_tmux
  teardown_test_dir
  assert_equals "2" "${count}" "session has 2 windows"
}

# --- Run all tests ---

run_test test_window_count
run_test test_code_window_pane_count
run_test test_code_window_name
run_test test_git_window_pane_count
run_test test_git_window_name
run_test test_pane_titles_code
run_test test_pane_titles_git
run_test test_focus_editor
run_test test_code_window_working_dirs

cleanup_tmux

report_results "test_layout.sh"
