---
title: 卸载
description: 移除 Zembil，如果你愿意，也可以移除它保存的所有内容。
section: help
order: 3
---

## 退出 Zembil

点按菜单栏中的 Zembil 图标，然后选择面板底部的**退出**，或在面板打开时按 <kbd>⌘</kbd><kbd>Q</kbd>。你也可以右键点按或按住 Control 键点按图标，然后选择**退出 Zembil**。

Zembil 没有 App 菜单，所以在终端面板中按 <kbd>⌘</kbd><kbd>Q</kbd> 不会退出它。

如果标签页中还有命令在运行，Zembil 会先询问，因为退出会停止它们。选择**仍然退出**，或选择**取消**让它们运行完。

## 不再在登录时打开

如果你打开了**登录时打开**，请在移除 App 之前，在“设置”→**通用**中把它关闭。如果 App 已经不在了，请打开“系统设置”→“通用”→“登录项与扩展”，在那里移除 Zembil。Zembil 设置中的<strong>打开“登录项”…</strong>会打开同一个位置。

## 移除 App

把 Zembil 从“应用程序”文件夹拖到废纸篓。

如果你是用 Homebrew 安装的，请改为运行：

```sh
brew uninstall --cask zembil
```

无论哪种方式，你的设置、智能体面板的索引、已存储的 Claude 账户，以及你的标签页和上次退出时其中显示的文字，都会留在你的 Mac 上，所以以后再安装 Zembil 时，它会重新用上这些内容。如果不想留下标签页和文字，请在最后一次退出之前，在“设置”→**通用**中关闭**打开 Zembil 时恢复标签页**。

## 移除 Zembil 保存的所有内容

Homebrew 也可以移除 Zembil 的数据：

```sh
brew uninstall --cask --zap zembil
```

这会把以下内容移到废纸篓：

| 位置 | 内容 |
|---|---|
| `~/Library/Application Support/Zembil` | 智能体面板的索引，你已存储的 Claude 账户的名称、电子邮件地址、设置和历史（不含登录信息），以及你的标签页和上次退出时其中显示的文字 |
| `~/Library/Preferences/<bundle id>.plist` | 你的设置 |
| `~/Library/Caches/<bundle id>` 和 `~/Library/HTTPStorages/<bundle id>` | 已下载的更新，以及更新检查保留的内容 |
| `~/Library/Logs/Zembil` | 一份关于你点按 Zembil 菜单栏图标的小日志（最多两个 64 KB 的文件），用于帮助处理错误报告 |

`<bundle id>` 是 Zembil 的标识符。下面的命令可以显示它（如果你已经把 Zembil 移到了废纸篓，请把 `/Applications/Zembil.app` 改写为 `~/.Trash/Zembil.app`）：

```sh
plutil -extract CFBundleIdentifier raw /Applications/Zembil.app/Contents/Info.plist
```

如果你没有使用 Homebrew，请自己把这些文件夹和文件移到废纸篓。在访达中选取**前往 → 前往文件夹…**，然后输入路径。

`--zap` 不会移除**你已存储的 Claude 登录信息**。它们在你的登录钥匙串中，而不在文件里。如果你想把它们也删掉，请手动移除：见下文。

## 移除已存储的 Claude 登录信息

使用 [Claude 账户](/docs/claude-accounts/)时，Zembil 会在你的钥匙串中为每个已存储账户保留一份登录信息的副本；它找到的不属于任何已存储账户的登录信息，也会各保留一份副本，这样就绝不会丢失任何一个。

- **Zembil 仍在安装时**：在“设置”→**Claude 账户**中，右键点按账户卡片，选择**移除账户**，然后选择**移除**。它在钥匙串中的副本也会一并移除。
- **卸载之后**：打开“钥匙串访问”（用聚焦搜索它），搜索 `works.halil.zembil.accounts`，然后删除找到的项目。这也会移除不属于任何已存储账户的登录信息副本。

> [!NOTE]
> 移除 Zembil 不会让你退出 Claude Code 的登录。Claude Code 会继续使用它上次使用的账户保持登录。
