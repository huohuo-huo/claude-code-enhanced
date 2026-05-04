# AI 执行版：安装 Claude Code Enhanced

把这份文档交给 AI 助手，它应该能在 Windows 上完成本项目的安装、验证和基本说明。

## 任务目标

把 `claude-code-enhanced` 应用到当前用户的 Claude Code 配置目录，让用户可以在项目中使用：

```text
/auto <长任务目标> --iterations 4
```

注意：本仓库不安装 Claude Code 本体。Claude Code 需要用户自行安装并登录。你只负责增强配置。

## 执行步骤

### 1. 检查仓库目录

确认当前目录包含：

```text
README.md
commands\auto.md
commands\overnight.md
scripts\install.ps1
scripts\claude-safe-loop.ps1
scripts\hooks\pretool-guard.ps1
templates\settings.example.json
```

缺少任一文件时停止并说明。

### 2. 检查 Claude Code

运行：

```powershell
claude --version
```

如果不可用，告诉用户先安装和登录 Claude Code。本项目不替用户完成 Claude Code 本体安装。

### 3. 执行安装脚本

运行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1
```

安装脚本会复制命令和脚本，并合并 `settings.json`。如果已有配置，会先备份到：

```text
%USERPROFILE%\.claude\backup-before-claude-code-enhanced-*
```

### 4. 验证配置

检查命令文件：

```powershell
Test-Path "$env:USERPROFILE\.claude\commands\auto.md"
Test-Path "$env:USERPROFILE\.claude\commands\overnight.md"
```

检查 Hook 语法：

```powershell
$hook = "$env:USERPROFILE\.claude\scripts\hooks\pretool-guard.ps1"
$tokens = $null
$errors = $null
[System.Management.Automation.Language.Parser]::ParseFile($hook, [ref]$tokens, [ref]$errors) | Out-Null
$errors
```

测试危险命令会被拦：

```powershell
$payload = '{"tool_name":"Bash","tool_input":{"command":"rm -rf src"}}'
$payload | powershell.exe -NoProfile -ExecutionPolicy Bypass -File $hook
```

预期输出包含 `deny`。

测试普通命令不会被拦：

```powershell
$payload = '{"tool_name":"Bash","tool_input":{"command":"dir"}}'
$payload | powershell.exe -NoProfile -ExecutionPolicy Bypass -File $hook
```

预期无错误。

### 5. 验证长任务脚本 dry-run

```powershell
$tmp = Join-Path $env:TEMP ("claude-enhanced-test-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $tmp | Out-Null
Set-Content -Path (Join-Path $tmp "PROMPT.md") -Value "Test prompt"
Push-Location $tmp
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\.claude\scripts\claude-safe-loop.ps1" -PromptFile PROMPT.md -Iterations 1 -DryRun
Pop-Location
Remove-Item -LiteralPath $tmp -Recurse -Force
```

预期输出包含：

```text
--permission-mode dontAsk
--allowedTools Read Grep Glob Edit Write MultiEdit Bash
```

## 给用户的最终说明

安装完成后，让用户重启 Claude Code，然后在项目目录中运行：

```powershell
cd <项目目录>
claude
```

进入 Claude Code 后输入：

```text
/auto <你的长任务目标> --iterations 4
```

示例：

```text
/auto 阅读 huohuospace、SilverGuide、HBUYBConsole，帮我完成 AI Agent 成果问卷，最终在当前根目录生成多个 md 文档用于申请 --iterations 4
```

日志位置：

```text
当前项目\.claude\loop-logs\
```

进度文件：

```text
当前项目\.claude\tasks\mission.md
```

## 最终汇报模板

```text
已安装 Claude Code Enhanced。

Claude 版本：...
Claude 配置目录：...
备份目录：...
已启用命令：/auto, /overnight
Hook 验证：普通命令放行，rm -rf 拦截
长任务 dry-run：通过

使用方式：
cd <项目目录>
claude
/auto <长任务目标> --iterations 4
```

