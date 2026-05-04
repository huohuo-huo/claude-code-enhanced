param(
  [string]$PromptFile = "PROMPT.md",
  [int]$Iterations = 1,
  [string]$Model = "sonnet",
  [ValidateSet("auto", "dontAsk", "default", "plan", "acceptEdits", "bypassPermissions")]
  [string]$PermissionMode = "auto",
  [string[]]$AllowedTools = @(
    "Read",
    "Grep",
    "Glob",
    "Edit",
    "Write",
    "MultiEdit",
    "Bash(*)"
  ),
  [switch]$DryRun
)

$ErrorActionPreference = "Stop"

if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
  throw "claude CLI was not found on PATH. Install and login to Claude Code first."
}

if (-not (Test-Path -LiteralPath $PromptFile -PathType Leaf)) {
  throw "Prompt file not found: $PromptFile"
}

$claudeDir = Join-Path (Get-Location) ".claude"
$logDir = Join-Path $claudeDir "loop-logs"
$lockFile = Join-Path $claudeDir "safe-loop.lock"
New-Item -ItemType Directory -Force -Path $logDir | Out-Null

try {
  New-Item -ItemType File -Path $lockFile -ErrorAction Stop | Out-Null
} catch {
  throw "Another safe loop appears to be running: $lockFile"
}

try {
  $consecutiveFailures = 0

  for ($i = 1; $i -le $Iterations; $i++) {
    $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $logFile = Join-Path $logDir "iteration-$i-$timestamp.log"
    $prompt = Get-Content -LiteralPath $PromptFile -Raw
    $boundedPrompt = @"
$prompt

---
Autonomous loop bounds for this iteration:
- Continue autonomously until the requested work is complete for this iteration.
- Do not stop because of budget, turns, or a DONE marker.
- If blocked, update `.claude/tasks/mission.md` with the exact blocker and next best action.
"@

    Write-Host "Starting Claude safe-loop iteration $i/$Iterations"
    Write-Host "Log: $logFile"

    $argsList = @(
      "-p", $boundedPrompt,
      "--permission-mode", $PermissionMode,
      "--model", $Model,
      "--allowedTools"
    ) + $AllowedTools

    if ($DryRun) {
      Write-Host "Dry run: would execute claude with:"
      Write-Host ($argsList -join " ")
      continue
    }

    $output = & claude @argsList 2>&1 | Tee-Object -FilePath $logFile
    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0) {
      $consecutiveFailures += 1
      Write-Warning "Claude exited with code $exitCode. Consecutive failures: $consecutiveFailures"
      if ($consecutiveFailures -ge 3) {
        Write-Warning "Stopping after 3 consecutive failures."
        exit $exitCode
      }
    } else {
      $consecutiveFailures = 0
      $text = $output | Out-String
      if ($text -match "PreToolUse safety guard blocked|permissionDecision.+deny|hook.+blocked") {
        Write-Warning "Stopping because a safety hook blocked an action."
        exit 2
      }
    }

    Start-Sleep -Seconds 2
  }
} finally {
  Remove-Item -LiteralPath $lockFile -Force -ErrorAction SilentlyContinue
}
