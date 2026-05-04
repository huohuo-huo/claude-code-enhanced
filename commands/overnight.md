---
description: Start a bounded autonomous Claude Code loop for the current project
argument-hint: <goal> [--iterations N]
allowed-tools: Read, Write, Edit, Glob, Grep, Bash(*)
---

# Overnight Safe Loop

Prepare and start an autonomous Claude Code run in the current project.

## Usage

`/overnight <goal> [--iterations N]`

## Workflow

You are inside the project where the user wants the autonomous run.

Arguments:

`$ARGUMENTS`

1. Inspect current repo status and project instructions.
   - Prefer `Glob`, `Grep`, and `Read` for project discovery.
   - On Windows paths, avoid Unix-style `ls`, pipes, redirects, and fragile shell expansion unless they are clearly safe.
   - Run `git status --short` only if this is a git repository.
2. Parse optional flags from the arguments:
   - `--iterations N`, default `4`
3. Create or update `PROMPT.md` with:
   - project context
   - explicit goal from `$ARGUMENTS`
   - allowed scope
   - expected output files
   - current assumptions
   - blocker handling rules
4. Create `.claude/tasks/mission.md` if missing.
5. Start the loop:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\.claude\scripts\claude-safe-loop.ps1" -PromptFile PROMPT.md -Iterations <iterations> -PermissionMode auto
```

After starting, report the log directory and the effective settings.

## Safety Rules

- Use `--permission-mode auto` with broad `Bash(*)` access so safe commands can be approved automatically.
- Keep `PROMPT.md` specific enough to survive fresh `claude -p` contexts.
- Do not stop because of budget, turns, or a `DONE` marker.
- Stop only after repeated failures or when the safety hook blocks a dangerous command.
- The safety hook is intentionally minimal and blocks only high-risk destructive commands such as recursive forced deletion, hard reset, force push, destructive SQL, and disk/system wipe commands.
- If the project has uncommitted changes, include them in the prompt context and do not revert them.

## Arguments

$ARGUMENTS:
- Describe the autonomous task goal.
