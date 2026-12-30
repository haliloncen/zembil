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
- `platform.claude.com`，在读取某个未在使用的已存储账户的用量时，或在 Zembil 切换到它之前，更新它的登录信息。

Zembil 从不更新 Claude Code 正在使用的登录信息；这件事由 Claude Code 自己做。关闭 Claude 账户功能时，Zembil 不读取任何登录信息，也不向 Anthropic 发送任何内容。请参阅 [Claude 账户](/docs/claude-accounts/)。

**预览卡片中的网页和 Markdown 文件**，仅在你点按**加载**之后。你在[预览卡片](/docs/preview-card/)中打开的 HTML 或 Markdown 文件无法自行访问互联网。当它引用了互联网上的内容时，卡片会告诉你；点按**加载**后，只有这一个页面可以获取它需要的内容，直到你关闭卡片。Markdown 文件只会获取其中的图片。

你在 Zembil 中看到的其他一切，例如刘海、智能体面板和预览卡片的其余部分，都是在你的 Mac 上生成的。

## Zembil 在你的 Mac 上读取什么

- **终端中运行的内容**，用于显示它们并了解标签页在做什么：文字、正在运行的命令、它所在的文件夹以及它何时结束。Zembil 启动 zsh 时会带上它自己的一个小型集成来报告这些信息；你自己的 zsh 文件照常读取，不会被更改。这些内容都不会记入日志。只有为了下次打开时恢复标签页，才会写入磁盘：请参阅下文的“你的标签页及其显示过的内容”。
- **智能体的会话文件**，用于[智能体面板](/docs/agents-dashboard/)，而且只在智能体面板显示在屏幕上时读取：Claude Code（`~/.claude/projects`）、Codex（`~/.codex/sessions`）、OpenCode（`~/.local/share/opencode`）、Gemini CLI（`~/.gemini/tmp`）和 Cursor Agent（`~/.cursor/chats`）。Zembil 只从中提取数字：令牌、时间、模型名称、会话 ID 和项目文件夹。它会跳过你们对话的文字：这些文字从不被解码、存储或显示。
- **正在运行的进程列表**，用于显示当前有哪些智能体会话在运行，以及标签页中的命令用了多少资源（CPU、内存）。
- **终端中出现的文件和文件夹**，在你指向它们时：它们是否存在、是什么类型，以及（用于 <kbd>⌘</kbd><kbd>Y</kbd> 列表）上次更改的时间和最多前 8 KB 的内容，用来区分文本和其他文件。只有当你在[预览卡片](/docs/preview-card/)中打开文件时，才会读取其余部分；如果是网页或 Markdown 文件，还会读取它用到的东西：网页所在文件夹中的文件，或文中引用的图片。请参阅[智能路径和链接](/docs/smart-paths/)。
- **打开 Claude 账户功能时**：钥匙串中 Claude Code 的登录信息（如果 Claude Code 把它存放在 `~/.claude/.credentials.json` 中，则读取那里），以及 `~/.claude.json` 中它所登录的账户，用于存储账户，并在切换或重新登录时更改它们。

## 你的剪贴板

你自己拷贝的内容，无论是选择文本还是按 <kbd>⌘</kbd><kbd>C</kbd>，都会立即进入剪贴板。终端中的程序只能提出请求，通过 ssh 连接的另一台电脑上的程序也一样，例如 vim、tmux 和 Claude Code：Zembil 会显示这段文本并询问“**要拷贝此文本吗？**”，在你点按**拷贝**之前不会拷贝任何内容。没有程序能通过 Zembil 读取你的剪贴板。

## Zembil 保存什么

| 内容 | 位置 |
|---|---|
| 你的设置 | `~/Library/Preferences/works.halil.zembil.plist` |
| **打开 Zembil 时恢复标签页**处于打开状态时（一开始就是打开的）：你的标签页，以及从 Zembil 退出到再次打开期间，标签页中显示过的文字。详见下文 | `~/Library/Application Support/Zembil/Session` |
| 智能体面板的索引：每个智能体文件读到了哪里以及其中的数字，从不包含文字 | `~/Library/Application Support/Zembil/agents-index.plist` |
| 打开 Claude 账户功能时：名称、电子邮件地址、Anthropic 给账户及其组织的 ID、组织名称、方案、用量读数、每个登录的到期时间和账户顺序。重新登录后，还有 Claude Code 之前所用登录信息的一个简短的单向标记，无法由它得出任何登录信息。从不包含登录信息 | `~/Library/Application Support/Zembil/accounts.json` |
| 打开 Claude 账户功能时：账户的历史（切换的时间、原因和百分比），从不包含登录信息 | `~/Library/Application Support/Zembil/accounts-history.json` |
| 打开 Claude 账户功能时：你已存储账户的登录信息，以及 Zembil 找到的不属于任何已存储账户的登录信息的副本 | 你的登录钥匙串，每份登录信息一个项目，位于 `works.halil.zembil.accounts` 下 |
| 对菜单栏图标的点按，用于查找菜单栏问题：时间、屏幕上的位置以及 Zembil 的判断，从不包含标签页标题、路径、账户或输入的文字 | `~/Library/Logs/Zembil/menubar.log`，最多 64 KB，外加一个较旧的文件 |
| 你从浏览器等其他 App 拖入终端的图片的副本，让终端中的程序能够打开它 | 你的临时文件夹中的 `ghostty-paste`；超过一天的副本会在你下次拖入图片时删除 |
| 安装前已下载的更新 | `~/Library/Caches/works.halil.zembil` |
| 一个空文件，用于防止 Zembil 的第二个副本启动 | `~/Library/Application Support/Zembil/running.lock` |

macOS 还可能在 `~/Library/HTTPStorages/works.halil.zembil` 中为更新检查保留一个小的网页缓存。Zembil 会向 macOS 系统日志写入几行关于它自己的信息，例如它何时启动、占用了哪个全局快捷键，从不包含 shell 中发生的事。

### 你的标签页及其显示过的内容

“设置”→**通用**中的**打开 Zembil 时恢复标签页**一开始就是打开的。它打开期间，Zembil 会在 `~/Library/Application Support/Zembil/Session` 中保存：

- **你的标签页**：它们的顺序和拆分、每个窗格所在的文件夹、你给标签页起的名称，以及哪些窗格中正在运行 Claude Code。Zembil 会在这些内容变化后片刻以及退出时写入。
- **窗格中显示过的内容**：Zembil 退出时每个窗格中的文字，包括颜色和你能向上滚动看到的部分。每个窗格最多保存最后 10,000 行（4 MB），总共最多 32 MB。vim 等全屏程序的画面不会保存。

这些文字可能包含你的命令输出过的任何内容，包括密码或密钥。文件没有加密，但只有你的用户账户能读取它们，而且这个文件夹不会进入“时间机器”备份。

下次打开时，Zembil 会重新显示这些文字，并删除这些文件。只要开关打开着，标签页列表就会保留。

如果你不想保存任何这类内容，请关闭这个开关：Zembil 会立即删除标签页和文字。在命令仍在运行时退出，Zembil 弹出的询问中也有同一个开关。

要移除 Zembil 保存的所有内容，请参阅[卸载](/docs/uninstall/)。

## 本网站

本网站没有 Cookie、没有跟踪器、没有网页字体，也不从其他服务器加载任何内容。网站上显示视频的地方，只有在你按下播放时，才会从 `youtube-nocookie.com` 加载 YouTube 的播放器。
