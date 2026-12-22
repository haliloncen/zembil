---
title: 隐私
description: Zembil 读取什么、保存什么，以及什么会离开你的 Mac。
section: help
order: 1
---

Zembil 是一个终端，所以它能看到你输入的内容和命令输出的内容。这些都留在你的 Mac 上。本页列出了 Zembil 读取、保存和发送的所有内容。

## 不做跟踪

Zembil 没有分析统计、没有遥测、不上传崩溃报告、没有广告，也不需要注册。它不统计你如何使用它，也不会把终端里发生的事发送到任何地方。

## 无需特殊权限

Zembil 不会请求“辅助功能”“输入监控”或“屏幕录制”权限。[全局快捷键](/docs/global-key/)不需要这些权限就能工作。

你在 Zembil 中运行的命令是作为 Zembil 的一部分运行的。所以当某个命令想要访问你的“桌面”“文稿”或“下载”文件夹、网络磁盘或可移除磁盘、本地网络、摄像头、麦克风或其他 App 时，macOS 会以 Zembil 的名义询问，例如“你在终端中运行的命令想要访问你的“桌面”文件夹。”你在那里允许的内容适用于你在 Zembil 中运行的命令。

## 哪些内容会通过网络传输

只有三样，而且后两样只在你要求时才有。

**更新**。Zembil 每天询问一次 `zembil.halil.works` 是否有新版本。请求会告诉服务器你使用的是哪个版本的 Zembil；更新程序（Sparkle）可以发送的可选系统概况是关闭的。新版本从 GitHub 上 Zembil 的发行版本下载，Zembil 会在解包前检查它的签名。你也可以选择自己安装更新：请参阅[更新](/docs/updates/)。

**Claude 账户**，仅在你于“设置”→**Claude 账户**中打开它时。这时 Zembil 会用每个已存储账户自己的登录信息询问 Anthropic：

- `api.anthropic.com`，获取每个账户的用量上限及其方案；
- `platform.claude.com`，在读取某个未在使用的已存储账户的用量或你切换到它时，更新它的登录信息。

Zembil 从不更新 Claude Code 正在使用的登录信息；这件事由 Claude Code 自己做。关闭 Claude 账户功能时，Zembil 不读取任何登录信息，也不向 Anthropic 发送任何内容。请参阅 [Claude 账户](/docs/claude-accounts/)。

**预览卡片中的网页**，仅在你点按**加载**之后。你在[预览卡片](/docs/preview-card/)中打开的 HTML 文件无法自行访问互联网。当它引用了互联网上的内容时，卡片会告诉你；点按**加载**后，只有这一个网页可以获取它需要的内容，直到你关闭卡片。

你在 Zembil 中看到的其他一切，例如刘海、智能体面板和预览卡片的其余部分，都是在你的 Mac 上生成的。

## Zembil 在你的 Mac 上读取什么

- **终端中运行的内容**，用于显示它们并了解标签页在做什么：文字、正在运行的命令、它所在的文件夹以及它何时结束。Zembil 启动 zsh 时会带上它自己的一个小型集成来报告这些信息；你自己的 zsh 文件照常读取，不会被更改。这些内容都不会写入磁盘或记入日志。
- **智能体的会话文件**，用于[智能体面板](/docs/agents-dashboard/)，而且只在智能体面板显示在屏幕上时读取：Claude Code（`~/.claude/projects`）、Codex（`~/.codex/sessions`）、OpenCode（`~/.local/share/opencode`）、Gemini CLI（`~/.gemini/tmp`）和 Cursor Agent（`~/.cursor/chats`）。Zembil 只从中提取数字：令牌、时间、模型名称、会话 ID 和项目文件夹。它会跳过你们对话的文字：这些文字从不被解码、存储或显示。
- **正在运行的进程列表**，用于显示当前有哪些智能体会话在运行，以及标签页中的命令用了多少资源（CPU、内存）。
- **终端中出现的文件和文件夹**，在你指向它们时：它们是否存在、是什么类型，以及（用于 <kbd>⌘</kbd><kbd>Y</kbd> 列表）上次更改的时间。只有当你在[预览卡片](/docs/preview-card/)中打开文件时，才会读取它的内容。请参阅[智能路径和链接](/docs/smart-paths/)。
- **打开 Claude 账户功能时**：钥匙串中 Claude Code 的登录信息（如果 Claude Code 把它存放在 `~/.claude/.credentials.json` 中，则读取那里），以及 `~/.claude.json` 中它所登录的账户，用于存储账户并在你切换时更改它们。

## Zembil 保存什么

| 内容 | 位置 |
|---|---|
| 你的设置 | `~/Library/Preferences/works.halil.zembil.plist` |
| 智能体面板的索引：每个智能体文件读到了哪里以及其中的数字，从不包含文字 | `~/Library/Application Support/Zembil/agents-index.plist` |
| 打开 Claude 账户功能时：名称、电子邮件地址、方案、用量读数和账户顺序，从不包含登录信息 | `~/Library/Application Support/Zembil/accounts.json` |
| 打开 Claude 账户功能时：账户的历史（切换的时间、原因和百分比），从不包含登录信息 | `~/Library/Application Support/Zembil/accounts-history.json` |
| 打开 Claude 账户功能时：你已存储账户的登录信息 | 你的登录钥匙串，每个账户一个项目，位于 `works.halil.zembil.accounts` 下 |
| 对菜单栏图标的点按，用于查找菜单栏问题：时间、屏幕上的位置以及 Zembil 的判断，从不包含标签页标题、路径、账户或输入的文字 | `~/Library/Logs/Zembil/menubar.log`，最多 64 KB，外加一个较旧的文件 |
| 安装前已下载的更新 | `~/Library/Caches/works.halil.zembil` |
| 一个空文件，用于防止 Zembil 的第二个副本启动 | `~/Library/Application Support/Zembil/running.lock` |

macOS 还可能在 `~/Library/HTTPStorages/works.halil.zembil` 中为更新检查保留一个小的网页缓存。Zembil 会向 macOS 系统日志写入几行关于它自己的信息，例如它何时启动、占用了哪个全局快捷键，从不包含 shell 中发生的事。

要移除所有这些内容，请参阅[卸载](/docs/uninstall/)。

## 本网站

本网站没有 Cookie、没有跟踪器、没有网页字体，也不从其他服务器加载任何内容。网站上显示视频的地方，只有在你按下播放时，才会从 `youtube-nocookie.com` 加载 YouTube 的播放器。
