---
title: 解除安裝
description: 移除 Zembil，以及（如果你願意）它保留的所有東西。
section: help
order: 3
---

## 結束 Zembil

按一下選單列中的 Zembil 圖像，然後選擇面板底部的「**結束**」，或在面板打開時按 <kbd>⌘</kbd><kbd>Q</kbd>。你也可以在圖像上按右鍵或按住 Control 鍵並按一下，然後選擇「**結束 Zembil**」。

Zembil 沒有 App 選單，所以在終端機面板中按 <kbd>⌘</kbd><kbd>Q</kbd> 不會結束它。

如果標籤頁中仍有指令在執行，Zembil 會先問你，因為結束會停止它們。選擇「**仍要結束**」，或選擇「**取消**」讓它們執行完畢。

## 停止在登入時打開

如果你開啟了「**登入時打開**」，請在移除 App 之前，先在「設定」→「**一般**」中把它關閉。如果 App 已經移除了，請打開「系統設定」→「一般」→「登入項目與延伸功能」，在那裡移除 Zembil。Zembil 設定中的 <strong>打開「登入項目」…</strong>也會打開同一個地方。

## 移除 App

把 Zembil 從「應用程式」檔案夾拖到垃圾桶。

如果你是用 Homebrew 安裝的，請改為執行：

```sh
brew uninstall --cask zembil
```

不論用哪一種方式，你的設定、代理程式儀表板的索引、你已儲存的 Claude 帳號，以及你的標籤頁和上次結束時其中顯示的文字，都會留在你的 Mac 上，所以之後重新安裝時，Zembil 會再次使用它們。如果不想留下標籤頁和文字，請在最後一次結束之前，在「設定」→「**一般**」中關閉「**打開 Zembil 時恢復標籤頁**」。

## 移除 Zembil 保留的所有東西

Homebrew 也可以移除 Zembil 的資料：

```sh
brew uninstall --cask --zap zembil
```

這會把以下項目移到垃圾桶：

| 在哪裡 | 是什麼 |
|---|---|
| `~/Library/Application Support/Zembil` | 代理程式儀表板的索引，你已儲存的 Claude 帳號的名稱、電子郵件地址、設定和記錄（不含登入資訊），以及你的標籤頁和上次結束時其中顯示的文字 |
| `~/Library/Preferences/<bundle id>.plist` | 你的設定 |
| `~/Library/Caches/<bundle id>` 和 `~/Library/HTTPStorages/<bundle id>` | 下載的更新，以及更新檢查保留的資料 |
| `~/Library/Logs/Zembil` | 一份記錄你點按 Zembil 選單列圖像的小型記錄檔（最多兩個 64 KB 的檔案），用來協助處理錯誤回報 |

`<bundle id>` 是 Zembil 的識別碼。用這個指令可以顯示它（如果你已經把 Zembil 移到垃圾桶，請把 `/Applications/Zembil.app` 改為 `~/.Trash/Zembil.app`）：

```sh
plutil -extract CFBundleIdentifier raw /Applications/Zembil.app/Contents/Info.plist
```

如果你沒有使用 Homebrew，請自己把同樣的檔案夾和檔案移到垃圾桶。在 Finder 中選擇「**前往 → 前往檔案夾⋯**」，然後輸入路徑。

`--zap` 不會移除**你已儲存的 Claude 登入資訊**。它們在你的登入鑰匙圈中，而不是在檔案裡。如果你想移除它們，請手動移除：見下方。

## 移除已儲存的 Claude 登入資訊

當你使用 [Claude 帳號](/docs/claude-accounts/)時，Zembil 會在你的鑰匙圈中保留每個已儲存帳號的登入資訊副本，以及它找到的任何不屬於已儲存帳號的登入資訊副本，以免遺失任何一個。

- **在 Zembil 仍然安裝時**：在「設定」→「**Claude 帳號**」中，在帳號卡片上按右鍵，選擇「**移除帳號**」，然後選擇「**移除**」。它在鑰匙圈中的副本也會一併移除。
- **之後**：打開「鑰匙圈存取」（用 Spotlight 找它），搜尋 `works.halil.zembil.accounts`，然後刪除你找到的項目。這也會移除不屬於任何已儲存帳號的登入資訊副本。

> [!NOTE]
> 移除 Zembil 不會讓你登出 Claude Code。Claude Code 會維持以它最後使用的帳號登入。
