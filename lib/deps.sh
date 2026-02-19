#!/usr/bin/env bash
# deps.sh — Dependency checking for yoke
set -euo pipefail

# Check if a command exists in PATH
# Args: cmd, label (display name), hint (install suggestion)
check_command() {
  local cmd="${1:?check_command requires a command}"
  local label="${2:-${cmd}}"
  local hint="${3:-}"

  if ! command -v "${cmd}" &>/dev/null; then
    local msg="missing dependency: ${label}"
    if [[ -n "${hint}" ]]; then
      msg="${msg} (${hint})"
    fi
    die "${msg}"
  fi
}

# Extract the base command (first word) from a command string
# "aider --model deepseek" → "aider"
extract_base_command() {
  local cmd_string="${1:?extract_base_command requires a command string}"
  echo "${cmd_string%% *}"
}

# Check all required dependencies
# Args: editor command, agent command, git TUI command
check_all_deps() {
  local editor="${1:?check_all_deps requires editor}"
  local agent="${2:?check_all_deps requires agent}"
  local git_tui="${3:?check_all_deps requires git_tui}"

  local agent_base
  agent_base="$(extract_base_command "${agent}")"

  check_command "tmux" "tmux" "brew install tmux"
  check_command "git" "git" "brew install git"
  check_command "fzf" "fzf" "brew install fzf"
  check_command "${editor}" "${editor}" "brew install ${editor}"
  check_command "${agent_base}" "${agent}" "see agent documentation for install instructions"
  check_command "${git_tui}" "${git_tui}" "brew install ${git_tui}"
}
