param(
  [string]$ClaudeHome = "$env:USERPROFILE\.claude",
  [switch]$SkipSettingsMerge
)

$ErrorActionPreference = "Stop"

$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$target = $ClaudeHome
$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$backup = Join-Path $target "backup-before-claude-code-enhanced-$timestamp"

function Copy-DirectoryContent {
  param([string]$Source, [string]$Destination)
  New-Item -ItemType Directory -Force -Path $Destination | Out-Null
  Copy-Item -Path (Join-Path $Source "*") -Destination $Destination -Recurse -Force
}

New-Item -ItemType Directory -Force -Path $target | Out-Null

$itemsToBackup = @("commands", "scripts", "settings.json")
$hasExisting = $false
foreach ($item in $itemsToBackup) {
  if (Test-Path -LiteralPath (Join-Path $target $item)) {
    $hasExisting = $true
    break
  }
}

if ($hasExisting) {
  New-Item -ItemType Directory -Force -Path $backup | Out-Null
  foreach ($item in $itemsToBackup) {
    $src = Join-Path $target $item
    if (Test-Path -LiteralPath $src) {
      Copy-Item -LiteralPath $src -Destination (Join-Path $backup $item) -Recurse -Force
    }
  }
  Write-Host "Backup created: $backup"
}

Copy-DirectoryContent -Source (Join-Path $repoRoot "commands") -Destination (Join-Path $target "commands")
Copy-DirectoryContent -Source (Join-Path $repoRoot "scripts") -Destination (Join-Path $target "scripts")

if (-not $SkipSettingsMerge) {
  $settingsPath = Join-Path $target "settings.json"
  if (Test-Path -LiteralPath $settingsPath) {
    $settings = Get-Content -LiteralPath $settingsPath -Raw | ConvertFrom-Json
  } else {
    $settings = [pscustomobject]@{}
  }

  if (-not $settings.PSObject.Properties["permissions"]) {
    $settings | Add-Member -NotePropertyName "permissions" -NotePropertyValue ([pscustomobject]@{})
  }
  if (-not $settings.permissions.PSObject.Properties["allow"]) {
    $settings.permissions | Add-Member -NotePropertyName "allow" -NotePropertyValue @()
  }

  $allow = @($settings.permissions.allow)
  foreach ($tool in @("Read", "Grep", "Glob", "Edit", "Write", "MultiEdit", "WebSearch", "Bash(*)")) {
    if ($allow -notcontains $tool) {
      $allow += $tool
    }
  }
  $settings.permissions.allow = $allow

  $hookPath = Join-Path $target "scripts\hooks\pretool-guard.ps1"
  $hookCommand = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$hookPath`""
  $guard = [pscustomobject]@{
    matcher = "Bash"
    hooks = @(
      [pscustomobject]@{
        type = "command"
        command = $hookCommand
        timeout = 10
      }
    )
  }

  $existingHooks = @()
  if ($settings.PSObject.Properties["PreToolUse"]) {
    $existingHooks = @($settings.PreToolUse) | Where-Object {
      $serialized = $_ | ConvertTo-Json -Depth 10 -Compress
      $serialized -notmatch "pretool-guard\.ps1"
    }
  }

  if (-not $settings.PSObject.Properties["PreToolUse"]) {
    $settings | Add-Member -NotePropertyName "PreToolUse" -NotePropertyValue @()
  }
  $settings.PreToolUse = @($existingHooks + $guard)
  $settings | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $settingsPath -Encoding UTF8
  Get-Content -LiteralPath $settingsPath -Raw | ConvertFrom-Json | Out-Null
}

$hook = Join-Path $target "scripts\hooks\pretool-guard.ps1"
$tokens = $null
$errors = $null
[System.Management.Automation.Language.Parser]::ParseFile($hook, [ref]$tokens, [ref]$errors) | Out-Null
if ($errors.Count -gt 0) {
  throw "Hook syntax check failed: $($errors[0].Message)"
}

Write-Host ""
Write-Host "Claude Code Enhanced installed."
Write-Host "Claude home: $target"
Write-Host "Commands: /auto, /overnight"
Write-Host ""
Write-Host "Restart Claude Code, then run:"
Write-Host "/auto <your long-running task> --iterations 4"
