---
title: 隱私權
description: Zembil 讀取什麼、保留什麼，以及有什麼會離開你的 Mac。
section: help
order: 1
---

Zembil 是終端機，所以它看得到你輸入的內容和指令的輸出。這些都留在你的 Mac 上。本頁列出 Zembil 讀取、保留和傳送的所有東西。

## 沒有追蹤

Zembil 沒有分析、沒有遙測、不上傳當機報告、沒有廣告，也不需要註冊。它不會統計你如何使用它，也不會把終端機中發生的事情傳送到任何地方。

## 不需要特殊權限

Zembil 不要求「輔助使用」、「輸入監控」或「螢幕錄製」權限。[全域快速鍵](/docs/global-key/)不需要這些權限也能運作。

你在 Zembil 中執行的指令，是作為 Zembil 的一部分執行的。所以當某個指令想取用你的「桌面」、「文件」或「下載項目」檔案夾、網路或卸除式磁碟、區域網路、相機、麥克風或其他 App 時，macOS 會以 Zembil 的名義詢問，例如「你在終端機中執行的指令想要取用『桌面』檔案夾。」你在那裡允許的項目，會套用到你在 Zembil 中執行的指令。

## 有什麼會經過網路

只有三件事，而後兩件只在你要求時才會發生。

**更新**。Zembil 每天會向 `zembil.halil.works` 詢問一次是否有新版本。這個請求會告訴伺服器你使用的是哪個版本的 Zembil；更新程式（Sparkle）可以選擇傳送的系統資訊是關閉的。新版本會從 Zembil 在 GitHub 上的發行版本下載，Zembil 會在解開它之前檢查簽章。你可以選擇自己安裝更新：請參閱[更新](/docs/updates/)。

**Claude 帳號**，只在你於「設定」→「**Claude 帳號**」中開啟時。這時 Zembil 會用每個已儲存帳號自己的登入資訊向 Anthropic 詢問：

- 向 `api.anthropic.com` 查詢每個帳號的用量上限和方案，
- 向 `platform.claude.com` 更新未使用中的已儲存帳號的登入資訊，時機是讀取它的用量時，或 Zembil 切換到它之前。

Zembil 絕不會更新 Claude Code 正在使用的登入資訊；那是 Claude Code 自己的事。Claude 帳號關閉時，Zembil 不會讀取任何登入資訊，也不會傳送任何東西給 Anthropic。請參閱 [Claude 帳號](/docs/claude-accounts/)。

**預覽卡片中的網頁和 Markdown 檔案**，只在你按一下「**載入**」之後。你在[預覽卡片](/docs/preview-card/)中打開的 HTML 或 Markdown 檔案無法自行連上網際網路。當它引用網際網路上的內容時，卡片會告訴你；按一下「**載入**」後，只有這一個頁面可以取得它需要的內容，直到你關閉卡片為止。Markdown 檔案只會取得其中的圖片。

你在 Zembil 中看到的其他一切，例如瀏海、儀表板和預覽卡片的其餘部分，都是在你的 Mac 上產生的。

## Zembil 在你的 Mac 上讀取什麼

- **終端機中執行的東西**，用來顯示它，以及得知標籤頁在做什麼：文字、正在執行的指令、它的檔案夾，以及它何時結束。Zembil 啟動 zsh 時會帶上自己的一小段整合程式來回報這些資訊；你自己的 zsh 檔案會照常讀取，不會被更改。這些都不會寫入記錄檔。只有為了下次打開時恢復標籤頁，才會寫入磁碟：請參閱下方的「你的標籤頁及其顯示過的內容」。
- **代理程式的工作階段檔案**，供[代理程式儀表板](/docs/agents-dashboard/)使用，而且只在儀表板顯示在畫面上時讀取：Claude Code（`~/.claude/projects`）、Codex（`~/.codex/sessions`）、OpenCode（`~/.local/share/opencode`）、Gemini CLI（`~/.gemini/tmp`）和 Cursor Agent（`~/.cursor/chats`）。Zembil 只從中取出數字：Token、時間、模型名稱、工作階段 ID 和專案檔案夾。它會略過你的對話文字：這些文字從不解碼、儲存或顯示。
- **執行中的程序列表**，用來顯示目前有哪些代理程式工作階段在執行，以及標籤頁的指令用了多少資源（CPU、記憶體）。
- **終端機中出現的檔案和檔案夾**，在你指向它們時：它們是否存在、是什麼類型，以及（用於 <kbd>⌘</kbd><kbd>Y</kbd> 列表）它們最後何時更改和最多前 8 KB 的內容，用來分辨文字和其他檔案。只有在你於[預覽卡片](/docs/preview-card/)中打開檔案時，才會讀取其餘部分；如果是網頁或 Markdown 檔案，還會讀取它用到的東西：網頁所在檔案夾中的檔案，或文中引用的圖片。請參閱[智慧型路徑與連結](/docs/smart-paths/)。
- **開啟 Claude 帳號時**：你鑰匙圈中 Claude Code 的登入資訊（如果 Claude Code 把它存在 `~/.claude/.credentials.json`，則是那裡），以及 `~/.claude.json` 中它所登入的帳號，用來儲存帳號，並在切換或重新登入時更改它們。

## 你的剪貼板

你自己拷貝的內容，無論是選取文字還是按 <kbd>⌘</kbd><kbd>C</kbd>，都會立即進入剪貼板。終端機中的程式只能提出要求，透過 ssh 連線的另一部電腦上的程式也一樣，例如 vim、tmux 和 Claude Code：Zembil 會顯示這段文字並詢問「**要拷貝此文字嗎？**」，在你點按**拷貝**之前不會拷貝任何內容。沒有程式能透過 Zembil 讀取你的剪貼板。

## Zembil 保留什麼

| 什麼 | 在哪裡 |
|---|---|
| 你的設定 | `~/Library/Preferences/works.halil.zembil.plist` |
| 開啟「**打開 Zembil 時恢復標籤頁**」時（一開始就是開啟的）：你的標籤頁，以及從 Zembil 結束到再次打開期間，標籤頁中顯示過的文字。詳見下方 | `~/Library/Application Support/Zembil/Session` |
| 儀表板的索引：每個代理程式檔案讀到哪裡以及其中的數字，絕不包含文字 | `~/Library/Application Support/Zembil/agents-index.plist` |
| 開啟 Claude 帳號時：名稱、電子郵件地址、Anthropic 給帳號及其組織的 ID、組織名稱、方案、用量讀數、每個登入的到期時間和帳號順序。重新登入後，還有 Claude Code 先前所用登入資訊的一個簡短的單向標記，無法由它得出任何登入資訊。絕不包含登入資訊 | `~/Library/Application Support/Zembil/accounts.json` |
| 開啟 Claude 帳號時：帳號的記錄（切換的時間、原因和百分比），絕不包含登入資訊 | `~/Library/Application Support/Zembil/accounts-history.json` |
| 開啟 Claude 帳號時：你已儲存帳號的登入資訊，以及 Zembil 找到的不屬於任何已儲存帳號的登入資訊副本 | 你的登入鑰匙圈，在 `works.halil.zembil.accounts` 之下每份登入資訊一個項目 |
| 對選單列圖像的點按，用來找出選單列的問題：時間、在螢幕上的位置，以及 Zembil 做了什麼決定，絕不包含標籤頁標題、路徑、帳號或輸入的文字 | `~/Library/Logs/Zembil/menubar.log`，最多 64 KB，外加一個較舊的檔案 |
| 你從瀏覽器等其他 App 拖入終端機的圖片副本，讓終端機中的程式能打開它 | 你的暫存檔案夾中的 `ghostty-paste`；超過一天的副本會在你下次拖入圖片時刪除 |
| 下載的更新，直到安裝為止 | `~/Library/Caches/works.halil.zembil` |
| 一個空檔案，用來防止第二份 Zembil 啟動 | `~/Library/Application Support/Zembil/running.lock` |

macOS 也可能會在 `~/Library/HTTPStorages/works.halil.zembil` 中為更新檢查保留一個小小的網頁快取。Zembil 會在 macOS 系統記錄中寫入幾行關於它自己的資訊，例如它何時啟動、使用了哪個全域快速鍵，但絕不會寫入 shell 中發生的事情。

### 你的標籤頁及其顯示過的內容

「設定」→「**一般**」中的「**打開 Zembil 時恢復標籤頁**」一開始就是開啟的。開啟期間，Zembil 會在 `~/Library/Application Support/Zembil/Session` 中保留：

- **你的標籤頁**：它們的順序和分割畫面、每個窗格所在的檔案夾、你給標籤頁取的名稱，以及哪些窗格中正在執行 Claude Code。Zembil 會在這些內容變更後片刻以及結束時寫入。
- **窗格中顯示過的內容**：Zembil 結束時每個窗格中的文字，包括顏色和你能往回捲動看到的部分。每個窗格最多保留最後 10,000 行（4 MB），總共最多 32 MB。vim 等全螢幕程式的畫面不會保留。

這些文字可能包含你的指令輸出過的任何內容，包括密碼或金鑰。檔案沒有加密，但只有你的使用者帳號能讀取它們，而且這個檔案夾不會進入「時光機」備份。

下次打開時，Zembil 會重新顯示這些文字，並刪除這些檔案。只要開關開啟著，標籤頁列表就會保留。

如果你不想保留任何這類內容，請關閉這個開關：Zembil 會立刻刪除標籤頁和文字。在指令仍在執行時結束，Zembil 跳出的詢問中也有同一個開關。

若要移除 Zembil 保留的所有東西，請參閱[解除安裝](/docs/uninstall/)。

## 本網站

本網站沒有 Cookie、沒有追蹤器，也沒有網路字型，而且不會從其他伺服器載入任何東西。網站顯示影片的地方，只有在你按下播放時，才會從 `youtube-nocookie.com` 載入 YouTube 的播放器。
