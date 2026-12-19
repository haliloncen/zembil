---
title: 安装 Zembil
description: 从 GitHub 或通过 Homebrew 获取 Zembil，并第一次打开它。
section: start
order: 1
---

## 你需要什么

一台搭载 Apple 芯片、装有 macOS 26 或更高版本的 Mac。Zembil 免费且开源。

## 下载磁盘映像

1. 从 [GitHub Releases](https://github.com/haliloncen/zembil/releases/latest) 下载 `Zembil-<version>.dmg`。
2. 打开它，在窗口中把 Zembil 拖到“应用程序”文件夹。
3. 推出磁盘映像。

Zembil 使用 Developer ID 签名，并经过 Apple 公证，所以打开方式和其他 Mac App 一样。第一次打开时，macOS 可能会问你是否要打开从互联网下载的 App：选择**打开**。

## 用 Homebrew 安装

```sh
brew install --cask haliloncen/tap/zembil
```

Homebrew 会从 GitHub 下载同一个磁盘映像，并把 Zembil 放进“应用程序”文件夹。

> [!NOTE]
> Zembil 会自行更新，所以除非加上 `--greedy`，`brew upgrade` 不会更新它。请参阅[更新](/docs/updates/)。

## 打开 Zembil

从“应用程序”文件夹或用聚焦打开 Zembil。第一次打开时，面板会从屏幕顶部降下来，并开始一段简短的导览：[首次启动和导览](/docs/first-launch/)。

之后，按 <kbd>F1</kbd> 即可显示或隐藏面板。如果键盘最上面一排按键用来调节亮度和音量，请按 <kbd>fn</kbd><kbd>F1</kbd>，或者换一个按键：[全局快捷键](/docs/global-key/)。

Zembil 同一时间只运行一个副本。它运行时再次打开它，面板就会降下来。

## Zembil 在哪里

Zembil 没有程序坞图标，在 App 切换器中也没有窗口。它住在菜单栏里，点按那只蝙蝠会打开 Zembil 的菜单栏面板；它也住在刘海里，刘海会显示各个标签页在做什么。请参阅[菜单栏](/docs/menu-bar/)和[刘海和吉祥物](/docs/notch/)。

## 权限

Zembil 不需要任何特殊权限。全局快捷键无需“辅助功能”或“输入监控”权限即可工作，即使密码栏正在接收键盘输入，它也照常有效。

当你在 Zembil 中运行的命令想要访问“桌面”“文稿”或“下载”文件夹、可移除磁盘或网络磁盘、本地网络、麦克风、摄像头，或想要控制其他 App 时，macOS 会以 Zembil 的名义询问你，因为命令是在 Zembil 里运行的。询问的文字是“你在终端中运行的命令想要访问…”。和任何终端一样，你的回答适用于你在 Zembil 中运行的所有命令。

## 登录时启动

在“设置”→**通用**中打开**登录时打开**之前，Zembil 不会在你登录时自行启动。请参阅[设置](/docs/settings/)。
