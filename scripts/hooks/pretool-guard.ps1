$ErrorActionPreference = "Stop"

function Get-Field {
  param($Object, [string]$Name)
  if ($null -eq $Object) { return $null }
  $property = $Object.PSObject.Properties[$Name]
  if ($null -eq $property) { return $null }
  return $property.Value
}

function Deny {
  param([string]$Reason)
  $response = @{
    decision = "deny"
    reason = $Reason
    hookSpecificOutput = @{
      permissionDecision = "deny"
    }
    systemMessage = "PreToolUse safety guard blocked this action: $Reason"
  }
  $response | ConvertTo-Json -Depth 6 -Compress
  exit 0
}

$raw = [Console]::In.ReadToEnd()
if ([string]::IsNullOrWhiteSpace($raw)) { exit 0 }

try {
  $payload = $raw | ConvertFrom-Json -ErrorAction Stop
} catch {
  exit 0
}

$toolName = [string](Get-Field $payload "tool_name")
$toolInput = Get-Field $payload "tool_input"
$command = [string](Get-Field $toolInput "command")

if ($toolName -eq "Bash" -and $command -and $env:CC_ALLOW_DANGEROUS -ne "1") {
  $dangerousPatterns = @(
    @{ Pattern = "(?i)\brm\s+-(?:[A-Za-z]*r[A-Za-z]*f|[A-Za-z]*f[A-Za-z]*r)\b"; Reason = "recursive forced rm is blocked" },
    @{ Pattern = "(?i)\bRemove-Item\b(?=.*\b-Recurse\b)(?=.*\b-Force\b)"; Reason = "Remove-Item -Recurse -Force is blocked" },
    @{ Pattern = "(?i)\brd\s+/s\s+/q\b"; Reason = "recursive forced Windows directory deletion is blocked" },
    @{ Pattern = "(?i)\bgit\s+reset\s+--hard\b"; Reason = "git reset --hard is blocked" },
    @{ Pattern = "(?i)\bgit\s+clean\s+-[A-Za-z]*[dxf][A-Za-z]*\b"; Reason = "destructive git clean is blocked" },
    @{ Pattern = "(?i)\bgit\s+push\b.*\s--force(?:-with-lease)?\b"; Reason = "force push is blocked" },
    @{ Pattern = "(?i)\b(?:drop\s+(?:database|schema|table)|truncate\s+table)\b"; Reason = "destructive SQL is blocked" },
    @{ Pattern = "(?i)\b(?:format|diskpart|bcdedit)\b"; Reason = "high-risk system command is blocked" },
    @{ Pattern = "(?i)\bcipher\s+/w\b"; Reason = "disk wipe command is blocked" }
  )

  foreach ($rule in $dangerousPatterns) {
    if ($command -match $rule.Pattern) {
      Deny $rule.Reason
    }
  }
}

exit 0

