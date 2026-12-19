---
title: 安裝 Zembil
description: 從 GitHub 或透過 Homebrew 取得 Zembil，並第一次打開它。
section: start
order: 1
---

## 你需要什麼

一台搭載 Apple 晶片、安裝 macOS 26 或以上版本的 Mac。Zembil 免費且開放原始碼。

## 下載磁碟映像檔

1. 從 [GitHub Releases](https://github.com/haliloncen/zembil/releases/latest) 下載 `Zembil-<version>.dmg`。
2. 打開它，將 Zembil 拖到視窗中的「應用程式」檔案夾。
3. 退出磁碟映像檔。

Zembil 以 Developer ID 簽署，並經過 Apple 公證，所以打開方式和其他 Mac App 一樣。第一次打開時，macOS 可能會問你是否要打開從網際網路下載的 App：請選擇「**打開**」。

## 使用 Homebrew 安裝

```sh
brew install --cask haliloncen/tap/zembil
```

Homebrew 會從 GitHub 下載同一個磁碟映像檔，並把 Zembil 放進「應用程式」。

> [!NOTE]
> Zembil 會自行更新，因此除非加上 `--greedy`，否則 `brew upgrade` 不會動它。請參閱[更新](/docs/updates/)。

## 打開 Zembil

從「應用程式」或用 Spotlight 打開 Zembil。第一次打開時，面板會從螢幕頂端落下，並開始一段簡短的導覽：[首次啟動與導覽](/docs/first-launch/)。

之後，按下 <kbd>F1</kbd> 即可顯示或隱藏面板。如果鍵盤最上排是用來控制亮度和音量，請按 <kbd>fn</kbd><kbd>F1</kbd>，或改用其他按鍵：[全域快速鍵](/docs/global-key/)。

同一時間只會執行一份 Zembil。在它執行時再次打開它，面板就會落下來。

## Zembil 住在哪裡

Zembil 沒有 Dock 圖像，App 切換器中也沒有它的視窗。它住在選單列裡，按一下蝙蝠就會打開 Zembil 選單列面板；它也住在瀏海裡，瀏海會顯示你的標籤頁正在做什麼。請參閱[選單列](/docs/menu-bar/)和[瀏海與吉祥物](/docs/notch/)。

## 權限

Zembil 不要求任何特殊權限。全域快速鍵不需要「輔助使用」或「輸入監控」權限，而且在密碼欄位取得鍵盤焦點時也照樣能用。

當你在 Zembil 中執行的指令想取用你的「桌面」、「文件」或「下載項目」檔案夾、卸除式或網路磁碟、區域網路、麥克風、相機，或想控制其他 App 時，因為指令是在 Zembil 裡執行的，macOS 會以 Zembil 的名義詢問你。詢問的內容是「你在終端機中執行的指令想要取用⋯」。就像任何終端機一樣，你的回答會套用到你在 Zembil 中執行的每個指令。

## 登入時啟動

在你於「設定」→「**一般**」中開啟「**登入時打開**」之前，Zembil 不會在你登入時自行啟動。請參閱[設定](/docs/settings/)。
