#!/usr/bin/env bash
# session.sh — tmux session creation and management for yoke
set -euo pipefail

# Check if a tmux session exists
# Returns 0 if session exists, 1 otherwise
session_exists() {
  local session_name="${1:?session_exists requires a session name}"
  tmux has-session -t "=${session_name}" 2>/dev/null
}

# Create a new detached tmux session
create_session() {
  local session_name="${1:?create_session requires a session name}"
  local worktree_dir="${2:?create_session requires a worktree directory}"
  tmux new-session -d -s "${session_name}" -c "${worktree_dir}"
}

# Attach to an existing session
# Uses switch-client if already inside tmux, attach-session otherwise
attach_session() {
  local session_name="${1:?attach_session requires a session name}"
  if is_inside_tmux; then
    tmux switch-client -t "=${session_name}"
  else
    tmux attach-session -t "=${session_name}"
  fi
}

# Kill a tmux session
kill_session() {
  local session_name="${1:?kill_session requires a session name}"
  tmux kill-session -t "=${session_name}"
}

# Set session options: detach-on-destroy, escape-time, pane-border-status, env vars
set_session_options() {
  local session_name="${1:?set_session_options requires a session name}"
  local project_root="${2:?set_session_options requires project_root}"
  local worktree_name="${3:?set_session_options requires worktree_name}"

  tmux set-option -t "=${session_name}" detach-on-destroy off 2>/dev/null || true
  tmux set-option -t "=${session_name}" default-terminal "tmux-256color"
  tmux set-option -t "=${session_name}" escape-time 0
  tmux set-option -t "=${session_name}:" -w pane-border-status top 2>/dev/null || true
  tmux set-environment -t "=${session_name}" PROJECT_ROOT "${project_root}"
  tmux set-environment -t "=${session_name}" WORKTREE "${worktree_name}"
}

# Check if currently running inside a tmux session
is_inside_tmux() {
  [[ -n "${TMUX:-}" ]]
}

# List all sessions matching a project prefix (e.g., "myapp/*")
list_sessions_for_project() {
  local project_name="${1:?list_sessions_for_project requires a project name}"
  tmux list-sessions -F "#{session_name}" 2>/dev/null | grep "^${project_name}/" || true
}
