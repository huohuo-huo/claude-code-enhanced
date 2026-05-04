# Claude Code Enhanced

一套给 Claude Code 准备的轻量增强配置，重点解决一个很具体的问题：

> 我想让 Claude Code 在本地项目里连续做事，少打断我，但又别把仓库删了。

这个项目不包含 Claude Code 本体，也不替用户安装或破解 Claude Code。你需要先自行安装并登录 Claude Code。本仓库只提供：

- 全局命令：`/auto`、`/overnight`
- 长任务循环脚本：多轮调用 `claude -p`
- 最小安全 Hook：只拦截高风险破坏命令
- Windows / PowerShell 友好的安装脚本和文档

## 适合谁

适合经常让 Claude Code 做这些事的人：

- 阅读一个大项目并生成总结
- 连续修 lint / test / 构建问题
- 分析多个本地项目并生成申请材料、技术说明或评估报告
- 做一轮又一轮的代码整理，而不是每一步都手动确认

如果你只偶尔问 Claude 一两个问题，这套配置可能没必要。

## 前置要求

请先自行安装 Claude Code，并确认命令可用：

```powershell
claude --version
```

如果还没有安装，请按 Claude Code 官方方式安装。安装和账号登录不属于本仓库职责。

## 快速安装

在 Windows PowerShell 中执行：

```powershell
git clone https://github.com/huohuo-huo/claude-code-enhanced.git
cd claude-code-enhanced
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1
```

安装脚本会：

- 备份你已有的 `~\.claude` 配置
- 复制 `commands\` 和 `scripts\`
- 合并一份宽松但带最低安全保护的 `settings.json`
- 自动把 Hook 路径改成当前用户目录

## 使用方式

进入你的项目目录：

```powershell
cd D:\Workspace\Projects
claude
```

在 Claude Code 里输入：

```text
/auto 阅读 huohuospace、SilverGuide、HBUYBConsole，帮我完成 AI Agent 成果问卷，最终在当前根目录生成多个 md 文档用于申请 --iterations 4
```

或者：

```text
/overnight 修复当前项目的 lint 和测试失败，能修就修，完成后生成总结 --iterations 4
```

`/auto` 是短命令，等价于 `/overnight`。

## 它会怎么跑

命令会在当前项目里创建或使用：

```text
PROMPT.md
.claude\tasks\mission.md
.claude\loop-logs\
```

然后调用：

```text
scripts\claude-safe-loop.ps1
```

循环脚本会多轮执行 `claude -p`。每一轮都是一个新的 Claude Code 非交互任务，它会读 `PROMPT.md`，继续推进任务，并把日志写到 `.claude\loop-logs\`。

默认策略是：尽量别打断长任务。它不会因为预算提示、turns 提示或 `DONE` 文本就停。它只在两种情况下停：

- 连续失败 3 次
- 安全 Hook 拦截了高风险命令

## 安全边界

为了长任务顺畅，本项目默认放开了常用工具：

```text
Read / Grep / Glob / Edit / Write / MultiEdit / WebSearch / Bash
```

但保留一个最小安全 Hook，拦截高风险破坏操作：

- `rm -rf`
- `Remove-Item -Recurse -Force`
- `rd /s /q`
- `git reset --hard`
- `git clean -fdx`
- `git push --force`
- `drop database`
- `truncate table`
- `format`
- `diskpart`
- `bcdedit`
- `cipher /w`

这不是沙箱，也不是完整安全系统。它只是避免长任务里最常见、最危险的误操作。不要在不信任的仓库里直接开长任务。

## 手动安装

如果不想运行安装脚本，可以手动复制：

```text
commands\auto.md        -> %USERPROFILE%\.claude\commands\auto.md
commands\overnight.md   -> %USERPROFILE%\.claude\commands\overnight.md
scripts\                -> %USERPROFILE%\.claude\scripts\
```

然后把 `templates\settings.example.json` 里的 Hook 路径改成你的用户名路径，再合并到：

```text
%USERPROFILE%\.claude\settings.json
```

## 文档

- [AI 执行安装方案](docs/AI执行版-安装方案.md)
- [问卷申请材料示例](docs/申请材料-项目说明.md)

## 许可证

Apache-2.0

