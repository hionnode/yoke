#!/usr/bin/env bash
# layout.sh — Window and pane layout construction for yoke
set -euo pipefail

# Create Window 0 — Code window
# Layout: editor (left) | agent (top-right) / terminal (bottom-right)
create_code_window() {
  local session_name="${1:?create_code_window requires session_name}"
  local worktree_dir="${2:?create_code_window requires worktree_dir}"
  local editor_cmd="${3:?create_code_window requires editor_cmd}"
  local agent_cmd="${4:?create_code_window requires agent_cmd}"
  local shell_cmd="${5:-}"
  local editor_pct="${6:-55}"
  local agent_pct="${7:-60}"

  local right_pct=$((100 - editor_pct))

  # Rename default window to "code"
  tmux rename-window -t "=${session_name}:0" "code"

  # Split horizontally: left = editor, right = agent+terminal
  tmux split-window -t "=${session_name}:code.0" -h -l "${right_pct}%" -c "${worktree_dir}"

  # Split right column vertically: top = agent, bottom = terminal
  local terminal_pct=$((100 - agent_pct))
  tmux split-window -t "=${session_name}:code.1" -v -l "${terminal_pct}%" -c "${worktree_dir}"

  # Send commands to panes
  tmux send-keys -t "=${session_name}:code.0" "${editor_cmd}" Enter
  tmux send-keys -t "=${session_name}:code.1" "${agent_cmd}" Enter
  if [[ -n "${shell_cmd}" ]]; then
    tmux send-keys -t "=${session_name}:code.2" "${shell_cmd}" Enter
  fi

  # Set pane titles
  tmux select-pane -t "=${session_name}:code.0" -T "editor"
  tmux select-pane -t "=${session_name}:code.1" -T "agent"
  tmux select-pane -t "=${session_name}:code.2" -T "terminal"

  # Focus editor pane
  tmux select-pane -t "=${session_name}:code.0"
}

# Create Window 1 — Git window
# Layout: worktree picker (left 20%) | lazygit (right 80%)
create_git_window() {
  local session_name="${1:?create_git_window requires session_name}"
  local worktree_dir="${2:?create_git_window requires worktree_dir}"
  local git_tui="${3:?create_git_window requires git_tui}"
  local picker_script="${4:?create_git_window requires picker_script}"

  # Create new window named "git"
  if ! tmux new-window -t "=${session_name}" -n "git" -c "${worktree_dir}"; then
    warn "failed to create git window"
    return 0
  fi

  # Split horizontally: left = picker (20%), right = lazygit (80%)
  tmux split-window -t "=${session_name}:git.0" -h -l 80% -c "${worktree_dir}" || true

  # Send commands to panes
  tmux send-keys -t "=${session_name}:git.0" "${picker_script}" Enter
  tmux send-keys -t "=${session_name}:git.1" "${git_tui}" Enter

  # Set pane titles (non-critical)
  tmux select-pane -t "=${session_name}:git.0" -T "worktrees" 2>/dev/null || true
  tmux select-pane -t "=${session_name}:git.1" -T "lazygit" 2>/dev/null || true
}

# Focus the editor pane in the code window
focus_editor() {
  local session_name="${1:?focus_editor requires session_name}"
  tmux select-window -t "=${session_name}:code"
  tmux select-pane -t "=${session_name}:code.0"
}
