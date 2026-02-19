# CLAUDE.md — Dev Session Launcher

## What This Project Is

A CLI tool that spawns and orchestrates a complete dev environment using tmux. One command creates a ready-to-work workspace with your editor, AI coding agent, terminal, and git tools — all arranged in a consistent layout with per-worktree session isolation.

This is a **spawner/orchestrator**, not an editor, not a git tool, not a multiplexer. It arranges existing tools (tmux, nvim, claude, lazygit, fzf) into a productive layout and manages switching between worktrees/projects.

## Architecture

### Session-Per-Worktree Model

Every git worktree gets its own tmux session. Each session has two windows. All tool state (nvim buffers, agent conversation history, shell history, lazygit state) persists independently per worktree because nothing is killed or restarted on switch — tmux just changes which session is visible.

```
tmux server
  ├── session: "myapp/main"
  │     ├── window 0: "code"    (nvim + agent + shell)
  │     └── window 1: "git"     (worktree picker + lazygit)
  ├── session: "myapp/feat-auth"
  │     ├── window 0: "code"
  │     └── window 1: "git"
  └── session: "api/main"
        ├── window 0: "code"
        └── window 1: "git"
```

Switching between worktrees = `tmux switch-client`. Switching between projects = macOS Spaces (Ctrl+←→) with separate Ghostty windows per project.

### Window Layouts

**Window 0 — Code:**
```
┌──────────────────────────┬───────────────────────┐
│                          │                       │
│                          │    AI Agent (60%)     │
│    Editor (55%)          │    (claude/aider/...) │
│    (nvim/hx/...)         │                       │
│                          ├───────────────────────┤
│                          │                       │
│                          │    Terminal (40%)     │
│                          │    (free shell)       │
│                          │                       │
└──────────────────────────┴───────────────────────┘
  Pane 0                     Pane 1 / Pane 2
```

**Window 1 — Git:**
```
┌────────────┬─────────────────────────────────────┐
│            │                                     │
│  Worktree  │                                     │
│  Picker    │         lazygit                     │
│  (20%)     │         (80%)                       │
│            │                                     │
│  ● main   │                                     │
│    feat-x  │                                     │
│    fix-y   │                                     │
│            │                                     │
│  [n]ew     │                                     │
│  [d]elete  │                                     │
│  [r]efresh │                                     │
└────────────┴─────────────────────────────────────┘
  Pane 0       Pane 1
```

### Worktree Picker Behavior

The left pane in the git window runs a bash/fzf script. It does NOT reload or restart anything in other panes.

- **Select existing worktree** → `tmux switch-client -t "project/worktree"` (instant, everything alive)
- **[n]ew worktree** → `git worktree add`, spawn a new session via the launcher, switch to it
- **[d]elete worktree** → confirm → `tmux kill-session` → `git worktree remove` → switch to another session
- **[r]efresh** → re-scan `git worktree list`

### Session Naming Convention

```
{project}/{worktree}

Derived from:
  project  = bare repo directory name
  worktree = worktree directory name

Examples:
  myapp/main
  myapp/feat-auth
  api/main
```

### Git Worktree Directory Convention

Assumes bare-repo + worktree layout:

```
~/projects/myapp/
  ├── .bare/              ← git clone --bare
  ├── main/               ← worktree: main branch
  ├── feat-auth/          ← worktree: feature branch
  └── fix-ci/             ← worktree: bugfix branch
```

## Configuration

### Hierarchy (highest priority wins)

1. CLI flags (`-a claude`, `-e nvim`, etc.)
2. Per-project config (`.devrc` in project root — next to `.bare/`)
3. Global config (`~/.config/{toolname}/config`)
4. Built-in defaults

### Configurable Values

| Variable | Default | Description |
|---|---|---|
| `AGENT` | `claude` | Coding agent command |
| `EDITOR_CMD` | `nvim` | Editor command (not `EDITOR` to avoid env collision) |
| `GIT_TUI` | `lazygit` | Git TUI command |
| `EDITOR_PCT` | `55` | Editor pane width (% of terminal) |
| `AGENT_PCT` | `60` | Agent pane height (% of right column) |
| `SHELL_CMD` | _(empty)_ | Auto-run command in terminal pane |

### Config File Format

Shell-sourceable key=value (same as v1 `nic`):

```bash
# ~/.config/{toolname}/config
AGENT="claude"
EDITOR_CMD="nvim"
GIT_TUI="lazygit"
```

```bash
# ~/projects/myapp/.devrc
AGENT="aider --model deepseek"
SHELL_CMD="npm run dev"
```

## File Structure

```
~/.local/bin/
  ├── {toolname}              ← main launcher CLI
  ├── {toolname}-init         ← project bootstrapper (bare repo + first worktree)
  └── {toolname}-worktree     ← worktree picker TUI (fzf-based, runs in git window pane)

~/.config/{toolname}/
  └── config                  ← global defaults

~/projects/{project}/
  └── .devrc                  ← per-project overrides (optional)
```

## CLI Interface

```bash
# Launch workspace in current worktree directory
{toolname}

# Launch workspace in specific directory
{toolname} -d ~/projects/myapp/main

# Launch with overrides
{toolname} -a aider -e hx -c "make watch"

# Bootstrap a new project (clone bare + create first worktree)
{toolname}-init myapp git@github.com:user/myapp.git

# Show help
{toolname} -h
```

## tmux Features to Use

### Critical (must ship)

- **Sessions** — one per worktree, `has-session` for reattach-if-exists logic
- **Windows** — two per session: "code" and "git", named explicitly
- **Panes + split-window** — layout construction within each window
- **send-keys** — launching tools in panes after layout is built
- **switch-client** — worktree switching from the picker script
- **Targeting syntax** — `"session:window.pane"` for precise pane addressing
- **Command sequencing** — `\;` chaining for atomic layout creation

### Should Have (v1)

- **`detach-on-destroy off`** — when a session is killed, switch to another instead of detaching
- **Hooks (`pane-died`)** — auto-respawn crashed tools or show notification
- **Keybindings** — bind `g`/`c` for window switching, `w` for worktree picker
- **`pane-border-status top`** — label panes ("editor", "agent", "terminal")
- **`set-environment`** — inject `PROJECT_ROOT` and `WORKTREE` into session env
- **`escape-time 0`** — critical for nvim users (no Escape delay)
- **`respawn-pane`** — clean restart of agent/editor without destroying layout

### Nice to Have (later)

- **Formats** (`list-sessions -F`) — rich display in worktree picker (dirty state, branch info)
- **Status bar customization** — show project/worktree/branch in tmux status
- **Layout capture** (`list-windows -F "#{window_layout}"`) — save/restore exact layout
- **`monitor-activity`** — highlight git window when lazygit detects changes
- **`pipe-pane`** / **`capture-pane`** — programmatic capture of pane output

## tmux Session Options to Set

```bash
# Per-session, set during creation:
set-option detach-on-destroy off          # don't detach on kill, switch to next
set-option default-terminal "tmux-256color"
set-option escape-time 0                   # nvim compat
setw pane-border-status top                # show pane labels
set-environment PROJECT_ROOT "/path/to/project"
set-environment WORKTREE "feat-auth"

# Pane titles:
select-pane -t 0 -T "editor"
select-pane -t 1 -T "agent"
select-pane -t 2 -T "terminal"
```

## Dependency Checks

The launcher must verify these before proceeding:

- `tmux` — hard requirement
- `$EDITOR_CMD` (default `nvim`) — hard requirement
- `$AGENT` (default `claude`) — hard requirement, extracted base command from string
- `$GIT_TUI` (default `lazygit`) — hard requirement for git window
- `fzf` — hard requirement for worktree picker
- `git` — hard requirement

Exit with clear error message and install hint if any are missing.

## Behavioral Rules

1. **Reattach if exists** — if a session for this worktree already exists, attach to it. Never create duplicates.
2. **Don't kill, don't restart** — switching worktrees switches sessions. All tool state is preserved.
3. **Fail fast** — check all dependencies before creating anything.
4. **Sanitize session names** — tmux doesn't like dots/colons in session names. Replace `.` and `:` with `_`.
5. **Focus editor on attach** — after creating or reattaching, focus should land on the editor pane in the code window.
6. **Working directory** — all panes in a session start in the worktree directory.

## Future: Multiplexer Abstraction

The tool is built on tmux for v1 because of three critical requirements: scriptable session creation from outside, `send-keys` for injecting commands into arbitrary panes, and `switch-client` for programmatic session switching.

However, Zellij has better UX for several things (floating panes for worktree picker, command panes for re-runnable dev servers, session resurrection, WASM plugin system). If a Zellij backend is added later, abstract the multiplexer interface:

```
src/
  ├── multiplexer/
  │     ├── interface.sh        ← function signatures
  │     ├── tmux.sh             ← tmux implementation
  │     └── zellij.sh           ← zellij implementation (future)
  └── ...
```

Interface functions needed:
- `mux_create_session <name> <cwd>`
- `mux_has_session <name>`
- `mux_kill_session <name>`
- `mux_switch_session <name>`
- `mux_attach_session <name>`
- `mux_create_window <session> <name> <cwd>`
- `mux_split_horizontal <session:window> <percentage> <cwd>`
- `mux_split_vertical <session:window> <percentage> <cwd>`
- `mux_send_keys <session:window.pane> <keys>`
- `mux_focus_pane <session:window.pane>`
- `mux_set_pane_title <session:window.pane> <title>`

Don't build this abstraction until a second backend is actually needed. For v1, call tmux directly.

## Code Style

- Pure bash (no python, no node, no compiled language). This is a shell tool.
- `set -euo pipefail` in all scripts.
- Use `#!/usr/bin/env bash` shebang.
- ShellCheck clean — no warnings.
- Functions over inline code. Each logical unit is a function.
- Quote all variables. No unquoted expansions.
- Use `[[ ]]` over `[ ]`.
- Prefer `local` variables inside functions.
- Error messages go to stderr: `echo "error: ..." >&2`
- No color in error output (keep it pipe-friendly). Color only in interactive TUI (worktree picker).
- Comments for non-obvious logic. No comments for obvious code.

## What NOT to Build

- No custom tmux status bar theme — users have their own tmux.conf.
- No tmux.conf modifications — the tool should work with any existing tmux config.
- No editor plugins or config — nvim/helix/vim are the user's domain.
- No auto-update mechanism.
- No network calls.
- No telemetry.
- No interactive setup wizard — config file + CLI flags are sufficient.

## Testing

- Test each script with `bash -n` for syntax validation.
- Test dependency checks with mocked PATH.
- Test session creation/reattach logic against a running tmux server.
- Test config file precedence (CLI > project > global > default).
- Test session name sanitization edge cases.
- Test behavior when git repo has no worktrees configured.

## Open Item

**The tool needs a name.** Current placeholder is `{toolname}`. Requirements for the name: short (3-6 chars), no conflicts with existing CLI tools, meaningful given that it spawns two windows for the same project, easy to type. Replace all `{toolname}` occurrences once decided.
