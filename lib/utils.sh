#!/usr/bin/env bash
# utils.sh — Shared utilities for yoke
set -euo pipefail

# Print error message to stderr and exit with code 1
die() {
  local msg="${1:-unknown error}"
  echo "error: ${msg}" >&2
  exit 1
}

# Print warning message to stderr, continue execution
warn() {
  local msg="${1:-}"
  echo "warning: ${msg}" >&2
}

# Replace '.' and ':' with '_' in session names (tmux restrictions)
sanitize_session_name() {
  local name="${1:?sanitize_session_name requires a name}"
  echo "${name//[.:]/_}"
}

# Extract project name from a worktree path
# Walks up from the worktree dir to find the parent of .bare/
derive_project_name() {
  local worktree_path="${1:?derive_project_name requires a path}"
  local project_root
  project_root="$(get_project_root "${worktree_path}")"
  basename "${project_root}"
}

# Extract worktree directory name from a worktree path
derive_worktree_name() {
  local worktree_path="${1:?derive_worktree_name requires a path}"
  basename "${worktree_path}"
}

# Build tmux session name as "{project}/{worktree}"
build_session_name() {
  local worktree_path="${1:?build_session_name requires a path}"
  local project
  local worktree
  project="$(derive_project_name "${worktree_path}")"
  worktree="$(derive_worktree_name "${worktree_path}")"
  sanitize_session_name "${project}/${worktree}"
}

# Resolve a directory path to absolute and validate it's inside a git worktree
resolve_worktree_path() {
  local dir="${1:?resolve_worktree_path requires a directory}"

  # Resolve to absolute path
  dir="$(cd "${dir}" 2>/dev/null && pwd)" || die "directory does not exist: ${1}"

  # Validate it's a git worktree
  if ! git -C "${dir}" rev-parse --is-inside-work-tree &>/dev/null; then
    die "not inside a git worktree: ${dir}"
  fi

  echo "${dir}"
}

# Find the project root directory (the one containing .bare/)
get_project_root() {
  local worktree_path="${1:?get_project_root requires a path}"
  local dir
  dir="$(cd "${worktree_path}" 2>/dev/null && pwd)" || die "directory does not exist: ${worktree_path}"

  # Walk up looking for a sibling .bare/ directory
  local parent
  parent="$(dirname "${dir}")"
  while [[ "${parent}" != "/" ]]; do
    if [[ -d "${parent}/.bare" ]]; then
      echo "${parent}"
      return 0
    fi
    parent="$(dirname "${parent}")"
  done

  die "could not find project root (.bare/ directory) from: ${worktree_path}"
}

# Check if a path follows the bare-repo + worktree convention
# Returns 0 if the path contains a .bare/ directory, 1 otherwise
is_bare_repo_layout() {
  local path="${1:?is_bare_repo_layout requires a path}"
  [[ -d "${path}/.bare" ]]
}
