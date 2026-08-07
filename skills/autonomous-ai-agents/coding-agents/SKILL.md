---
name: coding-agents
description: "Orchestrate autonomous coding agent CLIs (Claude Code, Codex, OpenCode) from Hermes — shared patterns, PTY, background mode, PR review."
version: 1.0.0
author: Hermes Agent
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [Coding-Agent, Delegation, CLI, Automation]
    related_skills: [claude-code, hermes-agent]
---

# Autonomous Coding Agent CLIs

Orchestrate external autonomous coding agent CLIs (Claude Code, Codex, OpenCode) from the Hermes terminal. Each tool is a standalone CLI that reads files, writes code, runs shell commands, and manages git autonomously.

## When to Use Any Coding Agent

- Building features, refactoring, or batch-fixing issues
- PR reviews (review diffs with an independent agent's judgment)
- Parallel implementation in isolated worktrees
- Long-running coding sessions with progress monitoring

## Tool Selection

| Tool | Best For | Auth | Key Flag |
|------|----------|------|----------|
| **Claude Code** | Most tasks, deep analysis, multi-turn | Anthropic API key or OAuth | `-p` (print mode, non-interactive) |
| **Codex** | OpenAI-based workflows, quick edits | OpenAI API key or OAuth | `exec "prompt"` |
| **OpenCode** | Provider-agnostic, multi-model | Any provider (OpenRouter, etc.) | `run 'prompt'` |

For detailed Claude Code usage (hooks, custom agents, MCP, worktrees, slash commands), load the `claude-code` skill.

## Shared Patterns (All Tools)

### Prerequisites
- **Must run inside a git repository** — all three tools refuse to run outside one
- **Use `pty=true`** for interactive/TUI modes; print/run modes don't need PTY
- **Set `workdir`** to keep the agent focused on the right project

### One-Shot Mode (Preferred)
```bash
# Claude Code — print mode
terminal(command="claude -p 'Add error handling to API calls' --max-turns 10", workdir="~/project")

# Codex — exec mode
terminal(command="codex exec 'Add dark mode toggle to settings'", workdir="~/project", pty=true)

# OpenCode — run mode
terminal(command="opencode run 'Add retry logic to API calls'", workdir="~/project")
```

### Background Mode (Long Tasks)
```bash
# Start in background
terminal(command="<tool> ...", workdir="~/project", background=true, pty=true)
# Returns session_id

# Monitor
process(action="poll", session_id="<id>")
process(action="log", session_id="<id>")

# Kill if stuck
process(action="kill", session_id="<id>")
```

### Parallel Work with Worktrees
```bash
# Create worktrees for isolated work
terminal(command="git worktree add -b fix/issue-78 /tmp/issue-78 main", workdir="~/project")
terminal(command="git worktree add -b fix/issue-99 /tmp/issue-99 main", workdir="~/project")

# Launch agents in parallel
terminal(command="<tool> 'Fix issue #78...'", workdir="/tmp/issue-78", background=true, pty=true)
terminal(command="<tool> 'Fix issue #99...'", workdir="/tmp/issue-99", background=true, pty=true)

# After completion, push and create PRs
```

### PR Review Pattern
```bash
# Quick review via pipe
terminal(command="git diff main...feature | <tool> -p 'Review for bugs, security, style'", workdir="~/repo")

# Deep review with checkout
terminal(command="REVIEW=$(mktemp -d) && git clone <repo> $REVIEW && cd $REVIEW && gh pr checkout 42 && <tool> 'Review this PR vs main'", pty=true)
```

### Monitoring Interactive Sessions
For TUI-based tools (interactive Codex, OpenCode), use:
```bash
process(action="poll", session_id="<id>")   # Check if still running
process(action="log", session_id="<id>")    # Read recent output
```

Look for: prompt waiting for input (tool is done or asking), active tool use indicators, or error messages.

## Pitfalls (All Tools)

1. **Git repo required** — all tools refuse to run outside one. Use `mktemp -d && git init` for scratch work.
2. **Don't trust self-reports** — always verify the agent's claims by inspecting diffs and running tests yourself.
3. **Clean up worktrees** — remove temporary worktrees after accepting/rejecting work.
4. **Set max-turns/budget** — prevent runaway loops and costs.
5. **Use `--allowedTools` / `--full-auto`** — scope capabilities to what the task needs.
6. **Don't share workdirs** — each parallel agent needs its own workspace.

## References

- `references/codex.md` — Codex CLI specifics (flags, auth, review, batch)
- `references/opencode.md` — OpenCode CLI specifics (flags, auth, sessions)

For Claude Code deep dive, load the `claude-code` skill (comprehensive reference for hooks, MCP, custom agents, slash commands, worktrees).
