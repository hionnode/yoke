#!/usr/bin/env bash
# config.sh — Configuration loading for yoke
# Priority: CLI flags > per-project .devrc > global config > defaults
set -euo pipefail

YOKE_CONFIG_DIR="${HOME}/.config/yoke"

# Set default values for all config variables
set_defaults() {
  export AGENT="claude"
  export EDITOR_CMD="nvim"
  export GIT_TUI="lazygit"
  export EDITOR_PCT=55
  export AGENT_PCT=60
  export SHELL_CMD=""
}

# Source global config if it exists
load_global_config() {
  local config_file="${YOKE_CONFIG_DIR}/config"
  if [[ -f "${config_file}" ]]; then
    # shellcheck source=/dev/null
    source "${config_file}"
  fi
}

# Source per-project config if it exists
load_project_config() {
  local project_root="${1:?load_project_config requires project_root}"
  local devrc="${project_root}/.devrc"
  if [[ -f "${devrc}" ]]; then
    # shellcheck source=/dev/null
    source "${devrc}"
  fi
}

# Apply CLI flag overrides (only if non-empty)
apply_cli_overrides() {
  local cli_agent="${1:-}"
  local cli_editor="${2:-}"
  local cli_shell="${3:-}"

  if [[ -n "${cli_agent}" ]]; then export AGENT="${cli_agent}"; fi
  if [[ -n "${cli_editor}" ]]; then export EDITOR_CMD="${cli_editor}"; fi
  if [[ -n "${cli_shell}" ]]; then export SHELL_CMD="${cli_shell}"; fi
}

# Orchestrate config loading: defaults → global → project → CLI
load_config() {
  local project_root="${1:-}"
  local cli_agent="${2:-}"
  local cli_editor="${3:-}"
  local cli_shell="${4:-}"

  set_defaults
  load_global_config
  if [[ -n "${project_root}" ]]; then
    load_project_config "${project_root}"
  fi
  apply_cli_overrides "${cli_agent}" "${cli_editor}" "${cli_shell}"
}
