#!/usr/bin/env bash
set -euo pipefail

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${TESTS_DIR}/helpers.sh"
source "${LIB_DIR}/utils.sh"
source "${LIB_DIR}/deps.sh"

# --- check_command ---

test_check_command_exists() {
  # bash should always exist
  assert_exit_code 0 bash -c "source '${LIB_DIR}/utils.sh'; source '${LIB_DIR}/deps.sh'; check_command bash"
}

test_check_command_missing() {
  assert_exit_code 1 bash -c "source '${LIB_DIR}/utils.sh'; source '${LIB_DIR}/deps.sh'; check_command nonexistent_command_xyz"
}

# --- extract_base_command ---

test_extract_base_command_simple() {
  local result
  result="$(extract_base_command "claude")"
  assert_equals "claude" "${result}" "simple command"
}

test_extract_base_command_with_args() {
  local result
  result="$(extract_base_command "aider --model deepseek")"
  assert_equals "aider" "${result}" "command with args"
}

test_extract_base_command_with_path() {
  local result
  result="$(extract_base_command "/usr/bin/nvim")"
  assert_equals "/usr/bin/nvim" "${result}" "command with path"
}

# --- check_all_deps ---

test_check_all_deps_all_present() {
  setup_mock_path tmux git fzf nvim claude lazygit
  assert_exit_code 0 bash -c "
    export PATH='${PATH}'
    source '${LIB_DIR}/utils.sh'
    source '${LIB_DIR}/deps.sh'
    check_all_deps nvim claude lazygit
  "
  teardown_mock_path
}

test_check_all_deps_missing_tmux() {
  setup_mock_path git fzf nvim claude lazygit
  local output
  output="$(bash -c "
    export PATH='${MOCK_BIN}'
    source '${LIB_DIR}/utils.sh'
    source '${LIB_DIR}/deps.sh'
    check_all_deps nvim claude lazygit
  " 2>&1 || true)"
  assert_contains "${output}" "tmux" "error mentions tmux"
  teardown_mock_path
}

test_check_all_deps_missing_agent() {
  setup_mock_path tmux git fzf nvim lazygit
  local output
  output="$(bash -c "
    export PATH='${MOCK_BIN}'
    source '${LIB_DIR}/utils.sh'
    source '${LIB_DIR}/deps.sh'
    check_all_deps nvim claude lazygit
  " 2>&1 || true)"
  assert_contains "${output}" "claude" "error mentions agent"
  teardown_mock_path
}

test_check_all_deps_missing_fzf() {
  setup_mock_path tmux git nvim claude lazygit
  local output
  output="$(bash -c "
    export PATH='${MOCK_BIN}'
    source '${LIB_DIR}/utils.sh'
    source '${LIB_DIR}/deps.sh'
    check_all_deps nvim claude lazygit
  " 2>&1 || true)"
  assert_contains "${output}" "fzf" "error mentions fzf"
  teardown_mock_path
}

# --- Run all tests ---

run_test test_check_command_exists
run_test test_check_command_missing
run_test test_extract_base_command_simple
run_test test_extract_base_command_with_args
run_test test_extract_base_command_with_path
run_test test_check_all_deps_all_present
run_test test_check_all_deps_missing_tmux
run_test test_check_all_deps_missing_agent
run_test test_check_all_deps_missing_fzf

report_results "test_deps.sh"
