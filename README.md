# yoke

One command to spawn a complete dev environment: editor, AI agent, terminal, and git tools — all in a consistent tmux layout with per-worktree session isolation.

<!-- TODO: terminal recording / demo gif -->

## What it does

**yoke** creates a tmux session for each git worktree with two windows: a **code** window (editor + AI agent + terminal) and a **git** window (worktree picker + lazygit). Switching between worktrees is instant — yoke just switches tmux sessions, preserving all tool state. No processes are killed or restarted.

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
```

**Window 1 — Git:**
```
┌────────────┬─────────────────────────────────────┐
│            │                                     │
│  Worktree  │                                     │
│  Picker    │         lazygit                     │
│  (20%)     │         (80%)                       │
│            │                                     │
└────────────┴─────────────────────────────────────┘
```

## Quick Start

```bash
git clone https://github.com/user/yoke.git
cd yoke
make install
cd ~/projects/myapp/main && yoke
```

## Prerequisites

| Tool | Required | Install |
|------|----------|---------|
| tmux | yes | `brew install tmux` |
| nvim (or your editor) | yes | `brew install neovim` |
| claude (or your agent) | yes | see agent docs |
| lazygit | yes | `brew install lazygit` |
| fzf | yes | `brew install fzf` |
| git | yes | `brew install git` |

## Installation

```bash
make install
```

This installs:
- `yoke`, `yoke-init`, `yoke-worktree` to `~/.local/bin/`
- Library files to `~/.local/lib/yoke/`
- Example config to `~/.config/yoke/config` (if not already present)

To uninstall:

```bash
make uninstall
```

## Usage

### `yoke` — Launch a dev session

```bash
# Launch in current directory
yoke

# Launch in a specific worktree
yoke -d ~/projects/myapp/main

# Launch with overrides
yoke -a aider -e hx -c "make watch"
```

**Options:**

| Flag | Description | Default |
|------|-------------|---------|
| `-d DIR` | Worktree directory | current directory |
| `-a AGENT` | AI agent command | `claude` |
| `-e EDITOR` | Editor command | `nvim` |
| `-c CMD` | Auto-run command in terminal pane | _(none)_ |
| `-h` | Show help | |

If a session already exists for the worktree, yoke reattaches to it.

### `yoke-init` — Bootstrap a new project

Creates a bare repo + first worktree in the standard layout.

```bash
yoke-init myapp git@github.com:user/myapp.git
yoke-init myapp git@github.com:user/myapp.git -d ~/code
```

This creates:
```
~/projects/myapp/
  ├── .bare/       ← bare git repo
  └── main/        ← first worktree
```

### `yoke-worktree` — Worktree picker

Runs in the git window's left pane. An fzf-based TUI for managing worktrees:

- **Select a worktree** — switches to its tmux session
- **`n`** — create a new worktree + session
- **`d`** — delete a worktree + session
- **`r`** — refresh the list
- **`q`** — quit

## Configuration

Configuration is loaded in priority order (highest wins):

1. **CLI flags** (`-a`, `-e`, `-c`)
2. **Per-project config** (`.devrc` in project root, next to `.bare/`)
3. **Global config** (`~/.config/yoke/config`)
4. **Built-in defaults**

### Config file format

Shell-sourceable `key=value`:

```bash
# ~/.config/yoke/config
AGENT="claude"
EDITOR_CMD="nvim"
GIT_TUI="lazygit"
EDITOR_PCT=55
AGENT_PCT=60
```

```bash
# ~/projects/myapp/.devrc
AGENT="aider --model deepseek"
SHELL_CMD="npm run dev"
```

### Available settings

| Variable | Default | Description |
|----------|---------|-------------|
| `AGENT` | `claude` | AI agent command |
| `EDITOR_CMD` | `nvim` | Editor command |
| `GIT_TUI` | `lazygit` | Git TUI command |
| `EDITOR_PCT` | `55` | Editor pane width (% of terminal) |
| `AGENT_PCT` | `60` | Agent pane height (% of right column) |
| `SHELL_CMD` | _(empty)_ | Auto-run command in terminal pane |

## How it works

Every git worktree gets its own tmux session named `{project}/{worktree}`:

```
tmux server
  ├── session: "myapp/main"
  │     ├── window 0: "code"    (nvim + claude + shell)
  │     └── window 1: "git"     (worktree picker + lazygit)
  ├── session: "myapp/feat-auth"
  │     ├── window 0: "code"
  │     └── window 1: "git"
  └── ...
```

- **Switching worktrees** = `tmux switch-client` (instant, everything stays alive)
- **Switching projects** = separate terminal windows (e.g., macOS Spaces)
- **Reattaching** = if a session exists, yoke attaches to it instead of creating a duplicate

yoke assumes the bare-repo + worktree directory convention:

```
~/projects/myapp/
  ├── .bare/              ← git clone --bare
  ├── main/               ← worktree
  ├── feat-auth/          ← worktree
  └── fix-ci/             ← worktree
```

## Development

```bash
make lint          # run shellcheck
make check-syntax  # run bash -n on all scripts
make test          # run test suite
make all           # all of the above
```

## License

MIT
