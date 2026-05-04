# AI 执行版：安装 Claude Code Enhanced

把这份文档交给 AI 助手，它应该能在 Windows 上完成本项目的安装、验证和基本说明。

## 项目意义

Claude Code Enhanced 解决的是“长任务执行体验”问题，而不是替代 Claude Code 本体。

Claude Code 默认适合人机协作式开发：用户提出目标，Claude 读文件、改代码、跑命令，并在关键操作上请求确认。这个模式安全，但当任务变成长时间、重复、多轮执行时，人工确认会频繁打断节奏，例如：

- 连续修复 lint、test、build 失败
- 阅读多个项目并生成总结材料
- 反复跑验证命令并根据结果继续修改
- 在上下文重启后继续同一个任务

本项目提供一套轻量配置，让 Claude Code 在可信项目里更接近“自动执行员”：

- 用 `/auto` 和 `/overnight` 统一入口描述长任务
- 把目标和约束写入 `PROMPT.md`，让后续 `claude -p` 子进程能继续执行
- 多轮启动非交互 Claude Code，并把日志留在 `.claude\loop-logs\`
- 默认使用 `--permission-mode auto` 和 `Bash(*)`，减少低风险命令审批
- 保留 PreToolUse Hook，拦截递归强删、硬重置、强推、删库等高危命令

它不是沙箱，也不是完整安全系统。只应在你信任的本地项目里使用。

## 任务目标

把 `claude-code-enhanced` 应用到当前用户的 Claude Code 配置目录，让用户可以在项目中使用：

```text
/auto <长任务目标> --iterations 4
```

注意：本仓库不安装 Claude Code 本体。Claude Code 需要用户自行安装并登录。你只负责增强配置。

安装完成后的预期效果：

- 用户在 Claude Code 里可以输入 `/auto` 或 `/overnight`
- 长任务会被整理成 `PROMPT.md`
- 循环脚本会多轮运行 `claude -p`
- 普通读写、搜索、构建、测试命令尽量自动审核
- 明显破坏性命令仍会被 Hook 拦截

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
--permission-mode auto
--allowedTools Read Grep Glob Edit Write MultiEdit Bash(*)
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

说明口径：

- `/auto` 是 `/overnight` 的短别名
- 当前交互会话仍可能需要一次启动命令审批
- 启动后的循环子进程默认使用 `--permission-mode auto`
- 本项目保留最低安全 Hook，不会无条件执行所有命令
- 不要在不信任仓库、生产服务器、生产数据库目录里开启长任务

## 最终汇报模板

```text
已安装 Claude Code Enhanced。

Claude 版本：...
Claude 配置目录：...
备份目录：...
已启用命令：/auto, /overnight
Hook 验证：普通命令放行，rm -rf 拦截
长任务 dry-run：通过，permission-mode auto，Bash(*) 生效

使用方式：
cd <项目目录>
claude
/auto <长任务目标> --iterations 4
```
