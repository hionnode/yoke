#!/usr/bin/env bash
set -euo pipefail

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${TESTS_DIR}/helpers.sh"
source "${LIB_DIR}/utils.sh"
source "${LIB_DIR}/config.sh"

# --- set_defaults ---

test_defaults() {
  set_defaults
  assert_equals "claude" "${AGENT}" "default AGENT" && \
  assert_equals "nvim" "${EDITOR_CMD}" "default EDITOR_CMD" && \
  assert_equals "lazygit" "${GIT_TUI}" "default GIT_TUI" && \
  assert_equals "55" "${EDITOR_PCT}" "default EDITOR_PCT" && \
  assert_equals "60" "${AGENT_PCT}" "default AGENT_PCT" && \
  assert_equals "" "${SHELL_CMD}" "default SHELL_CMD"
}

# --- config precedence ---

test_global_config_overrides_defaults() {
  setup_test_dir
  local save_config_dir="${YOKE_CONFIG_DIR}"
  YOKE_CONFIG_DIR="${TEST_DIR}"
  echo 'AGENT="aider"' > "${TEST_DIR}/config"

  set_defaults
  load_global_config

  assert_equals "aider" "${AGENT}" "global config overrides AGENT"
  assert_equals "nvim" "${EDITOR_CMD}" "EDITOR_CMD stays default"

  YOKE_CONFIG_DIR="${save_config_dir}"
  teardown_test_dir
}

test_project_config_overrides_global() {
  setup_test_dir
  local save_config_dir="${YOKE_CONFIG_DIR}"
  YOKE_CONFIG_DIR="${TEST_DIR}"
  echo 'AGENT="global-agent"' > "${TEST_DIR}/config"
  echo 'AGENT="project-agent"' > "${TEST_DIR}/.devrc"

  set_defaults
  load_global_config
  load_project_config "${TEST_DIR}"

  assert_equals "project-agent" "${AGENT}" "project config overrides global"

  YOKE_CONFIG_DIR="${save_config_dir}"
  teardown_test_dir
}

test_cli_overrides_everything() {
  setup_test_dir
  local save_config_dir="${YOKE_CONFIG_DIR}"
  YOKE_CONFIG_DIR="${TEST_DIR}"
  echo 'AGENT="global-agent"' > "${TEST_DIR}/config"
  echo 'AGENT="project-agent"' > "${TEST_DIR}/.devrc"

  set_defaults
  load_global_config
  load_project_config "${TEST_DIR}"
  apply_cli_overrides "cli-agent" "" ""

  assert_equals "cli-agent" "${AGENT}" "CLI overrides everything"

  YOKE_CONFIG_DIR="${save_config_dir}"
  teardown_test_dir
}

test_full_precedence_chain() {
  setup_test_dir
  local save_config_dir="${YOKE_CONFIG_DIR}"
  YOKE_CONFIG_DIR="${TEST_DIR}"
  echo 'AGENT="global-agent"' > "${TEST_DIR}/config"
  echo 'AGENT="project-agent"' > "${TEST_DIR}/.devrc"

  load_config "${TEST_DIR}" "cli-agent" "" ""

  assert_equals "cli-agent" "${AGENT}" "full chain: CLI wins"

  YOKE_CONFIG_DIR="${save_config_dir}"
  teardown_test_dir
}

test_missing_global_config() {
  setup_test_dir
  local save_config_dir="${YOKE_CONFIG_DIR}"
  YOKE_CONFIG_DIR="${TEST_DIR}/nonexistent"

  set_defaults
  load_global_config

  assert_equals "claude" "${AGENT}" "missing global config: defaults stay"

  YOKE_CONFIG_DIR="${save_config_dir}"
  teardown_test_dir
}

test_missing_project_config() {
  setup_test_dir

  set_defaults
  load_project_config "${TEST_DIR}"

  assert_equals "claude" "${AGENT}" "missing .devrc: defaults stay"

  teardown_test_dir
}

test_partial_override() {
  setup_test_dir
  echo 'AGENT="custom-agent"' > "${TEST_DIR}/.devrc"

  set_defaults
  load_project_config "${TEST_DIR}"

  assert_equals "custom-agent" "${AGENT}" "partial: AGENT overridden" && \
  assert_equals "nvim" "${EDITOR_CMD}" "partial: EDITOR_CMD stays default" && \
  assert_equals "lazygit" "${GIT_TUI}" "partial: GIT_TUI stays default"

  teardown_test_dir
}

test_empty_cli_args_no_override() {
  setup_test_dir
  echo 'AGENT="project-agent"' > "${TEST_DIR}/.devrc"

  set_defaults
  load_project_config "${TEST_DIR}"
  apply_cli_overrides "" "" ""

  assert_equals "project-agent" "${AGENT}" "empty CLI args don't override"

  teardown_test_dir
}

test_load_config_empty_overrides() {
  setup_test_dir

  load_config "${TEST_DIR}" "" "" ""

  assert_equals "claude" "${AGENT}" "load_config with empty overrides: AGENT default" && \
  assert_equals "nvim" "${EDITOR_CMD}" "load_config with empty overrides: EDITOR_CMD default" && \
  assert_equals "" "${SHELL_CMD}" "load_config with empty overrides: SHELL_CMD default"

  teardown_test_dir
}

# --- Run all tests ---

run_test test_defaults
run_test test_global_config_overrides_defaults
run_test test_project_config_overrides_global
run_test test_cli_overrides_everything
run_test test_full_precedence_chain
run_test test_missing_global_config
run_test test_missing_project_config
run_test test_partial_override
run_test test_empty_cli_args_no_override
run_test test_load_config_empty_overrides

report_results "test_config.sh"
