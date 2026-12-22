---
title: Claude Code 和其他智能体
description: Zembil 如何识别 Claude Code 和其他编程智能体，并在它们需要你时告诉你。
section: agents
order: 1
---

在 Zembil 的标签页中运行 Claude Code、Codex 或其他编程智能体，隐藏面板，然后去忙别的。智能体在工作、已完成或需要你时，标签页、刘海和菜单栏都会告诉你。

## 无需设置

不用在智能体里安装任何东西，也不用做任何配置。Zembil 根据它在标签页中本来就能看到的信息识别智能体：

- 你输入的命令，包括通过 `npx` 或 `pnpm dlx` 运行的；
- 标签页中运行的程序（当它是由别名或 shell 函数启动时）；
- 智能体设置的窗口标题。

智能体在做什么，来自它发送给终端的进度和通知，以及它标题中的标志。Claude Code 还会直接向 Zembil 报告自己的状态：它会询问终端是否理解这些报告，而 Zembil 会回答“是”。

Zembil 查看标签页中运行的程序时，只读取程序的名称和它的前两个参数。来自智能体的文字（例如一个问题）会以纯文本显示。

## 支持哪些智能体

Zembil 认识 Claude Code、Codex、OpenCode、Cursor Agent、Gemini CLI、Aider、Copilot CLI、Amp 和 Crush。每一个在标签页上都有一个小标记。Claude Code、Codex、OpenCode、Cursor 和 Gemini CLI 有各自的标记；其他的共用智能体标记。

![Claude Code、Codex、Gemini CLI、OpenCode 和 Cursor 的标记，深色底上的浅色图形](/img/docs/tool-marks.webp "这些标记是 Zembil 自己画的，不是厂商的标志。")

Zembil 也认识日常工具，并给它们配上标记：npm、pnpm、yarn、bun、deno、make、cargo、go、swift、gradle、pytest、vitest 和 jest；docker、docker compose、podman、kubectl、helm、k9s 和 terraform；git、lazygit 和 tig；ssh 和 mosh；vim、nvim、helix、nano、emacs、less、htop、btop 和 top。

## 你会看到什么

智能体总是处于以下某种状态：

| 状态 | Zembil 怎么说 | 标签页上 |
|---|---|---|
| 工作中 | Claude Code 正在工作 | 一道光沿着圆环转动 |
| 等你回复 | Claude Code 需要批准、有个问题、需要你登录，或在等你 | 一个问号，以及**等待中**字样 |
| 已完成 | Claude Code 已完成 | 一个对勾 |
| 出错 | Claude Code 出错了 | 一个叉号 |
| 就绪 | Claude Code 已就绪（已打开，等着你的下一条提示词） | 智能体的标记 |

你会在三个地方看到状态：

- **标签页上**。当标签页标题设为**自动**（“设置”→**外观**）时，标签页会显示会话的话题，例如“Fix the login form”，旁边是智能体的标记。这个话题由 Claude Code 自己从你们的对话中得出；如果你用 `/rename` 给会话起了名字，就改为显示那个名字。还没有话题时，标签页显示“Claude Code”。
- **刘海中**（面板隐藏时）。岛会显示智能体的标记和它在做什么。指向岛，可以看到所有有动静的标签页。更多内容请参阅[刘海和吉祥物](/docs/notch/)。
- **菜单栏中**。Zembil 的菜单栏项目会显示最需要你的那个标签页的标记。点按它，可以看到每个标签页及其旁边的状态，例如**运行中**、**等你回复**或**已完成**。

## 智能体需要你时

面板隐藏期间，如果智能体请求批准或向你提问：

1. 岛会打开一张卡片：智能体的标记、它在等什么，以及智能体发来的问题（如果有）。
2. Zembil 会播放**等你回复**的声音，除非你关闭了它。请参阅[声音](/docs/sounds/)。
3. 点按卡片上的**打开标签页**。面板会在那个标签页上降下来，智能体的窗格已经准备好接收你的回答。

卡片会保持打开**保持显示**所设的时长（“设置”→**刘海**，初始为 5 秒），指针停在上面时也会保持打开，然后缩回刘海中。**保持显示**设为**关**时，卡片不会自己打开。问题总会到达刘海，即使智能体工作的时间短于**最短时间**（见下文）。

你直接在标签页中回答，就像没有 Zembil 时一样。

> [!NOTE]
> 有些智能体只通过响铃或在自己的界面里提问。Zembil 读不到这些问题，所以它们的标签页不会变成**等待中**。

## 其他长命令

构建、测试运行和部署也会得到同样的照顾。Zembil 的 shell 会告诉它每个命令何时开始、何时结束。

- 命令运行时，它的标签页会显示转动的圆环。报告进度的程序则会让圆环随进度逐渐填满。
- 运行了一段时间的命令结束时，岛会显示它是完成还是失败，以及用了多长时间。
- 对于测试运行，Zembil 会从运行本身的输出中统计结果，例如“214 passed”或“3 failed”。这适用于 jest、vitest、pytest、cargo、go、deno、bun、mocha、XCTest、Swift Testing 和 gradle。有测试失败的运行算作失败，即使命令本身没有报错。

短于**最短时间**（“设置”→**刘海**，初始为 10 秒）的命令从不会出现在刘海上，所以一个快速的 `ls` 不会打扰你。把它设为 0 就能看到每个命令。

要查看智能体用了多少令牌，请打开[智能体面板](/docs/agents-dashboard/)。
