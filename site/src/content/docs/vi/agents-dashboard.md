---
title: Bảng tác nhân
description: "Xem các tác nhân đã làm gì: phiên, token, mô hình và dự án, hôm nay hoặc theo thời gian."
section: agents
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/agents.md; preview/Sources/AgentPanelKit; preview/Sources/AgentKit; preview/Sources/agents-demo/main.swift.
Pictures: agents-summary, agents-claude (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): AgentSnapshot.windowDays = 30 (docs/v2/agents.md still says 14); the ranges are "Today", "30 days" and
"All time" (AgentPanelKitStrings.days), the chart is "Last 30 days" with "New" under it; the By agent switch starts on 30 days and is not
stored (DashboardModel.range); the tab is stored (agentsTab); tabs = agents with a session in the 30 days or a process running;
PriceTable.standard (2026-11-03) prices Claude models only; active time = clock hours with an answer, capped at the session's span;
longest sessions = top 5 in the 30 days, 3 shown (DashboardContent LongestList prefix(3)); readers read the default places only (AgentPlaces: no CLAUDE_CONFIG_DIR, CODEX_HOME);
ClaudeCodeReader counts one line per message.id+requestId, skips forkedFrom lines and toolUseResult.usage, reads subagents/ and
subagents/workflows/; gone Claude Code files keep their numbers (AgentIndex.history); stats-cache.json is never read.
No Claude accounts in any tab since feat/acct-settings (2026-12-19): their cards are in Settings → Claude accounts (docs/v2/agents.md).
-->

## Mở bảng tác nhân

Nhấn <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd>, hoặc bấm nút biểu đồ ở bên phải dải tab. Trong bảng thanh menu của Zembil, đó là ô **Tác nhân**, còn trong menu cổ điển của biểu tượng trên thanh menu là **Hiện tác nhân**; cả hai đều thả bảng xuống.

Bảng tác nhân mở thành một khung ở bên phải tab bạn đang ở, giống một khung chia. Kéo đường phân cách để cho nó nhiều hoặc ít chỗ hơn. Đóng nó bằng cùng phím hoặc nút đó, bằng dấu đóng của khung, hoặc bằng <kbd>⌘</kbd><kbd>W</kbd> khi nó đang được chọn.

Lần đầu tiên, Zembil đọc mọi tệp phiên nó tìm thấy và hiện tiến độ ("Đang đọc 120 / 2.848 tệp"). Sau đó, nó chỉ đọc những gì đã thay đổi, trong lúc bạn nhìn thấy bảng tác nhân, và không đọc gì khi bạn không nhìn thấy.

## Các tab

Ở trên cùng bảng tác nhân là các tab riêng của nó: **Tổng quan**, rồi mỗi tác nhân có phiên trong 30 ngày qua hoặc đang chạy có một tab. Zembil biết Claude Code, Codex, OpenCode, Gemini CLI và Cursor. Một chấm nhỏ trên tab của tác nhân nghĩa là một phiên của nó đang chạy ngay lúc này.

Bấm vào một tab, hoặc, khi bảng tác nhân đang được chọn, dùng <kbd>←</kbd> và <kbd>→</kbd> (<kbd>Home</kbd> và <kbd>End</kbd> cho tab đầu và tab cuối). Bảng tác nhân mở ở tab bạn chọn lần cuối.

## Tổng quan

Tổng quan gộp mọi tác nhân lại với nhau.

![Tab Tổng quan của bảng tác nhân: tổng số cho hôm nay, 30 ngày và toàn thời gian, rồi các tác nhân đặt cạnh nhau](/img/docs/vi/agents-summary.webp "Tổng quan")

Ở trên cùng, một bảng đặt **Hôm nay**, **30 ngày** và **Toàn thời gian** cạnh nhau: **Token**, **Đầu vào**, **Đầu ra**, **Đọc từ bộ nhớ đệm**, **Ghi vào bộ nhớ đệm**, **Trúng bộ nhớ đệm**, **Phiên**, **Thời gian hoạt động**, và **Ước tính** khi có.

Dưới **Theo tác nhân**, một biểu đồ xếp chồng token mỗi ngày theo tác nhân, bằng màu của từng tác nhân, và mỗi tác nhân có một dòng: token và phần trăm trên tổng, số phiên, token mỗi phiên, trúng bộ nhớ đệm và ước tính. Công tắc cạnh tiêu đề chọn khoảng thời gian mà các dòng so sánh: **Hôm nay**, **30 ngày** (giá trị ban đầu) hoặc **Toàn thời gian**. Bấm vào một dòng, hoặc **Chi tiết ›**, để mở tab của tác nhân đó.

Bên dưới là các phiên đang chạy của mọi tác nhân, và ước tính.

## Một tác nhân

Tab của một tác nhân hiện các con số tương tự, chỉ cho riêng tác nhân đó.

![Tab Claude Code của bảng tác nhân: token hôm nay, trúng bộ nhớ đệm, các phiên đang chạy và 30 ngày qua](/img/docs/vi/agents-claude.webp "Tab Claude Code")

- Ba ô: **Token hôm nay** (kèm đầu vào mới và đầu ra ở dưới), **Trúng bộ nhớ đệm** (kèm lượng đã ghi vào bộ nhớ đệm hôm nay) và **Đang chạy** (kèm số phiên hôm nay).
- Cùng bảng **Hôm nay**, **30 ngày** và **Toàn thời gian**.
- **30 ngày qua**: mỗi ngày một cột, cột hôm nay có nhãn **Hôm nay** nếu đủ chỗ. Bên dưới, **Mới** hiện trên thang đo riêng chỉ đầu vào mới và đầu ra, tức là các token không đến từ bộ nhớ đệm. Chúng chỉ là một phần nhỏ của tổng và gần như không thấy được trong biểu đồ đầu tiên.
- **Phiên đang chạy**: mỗi phiên kèm thư mục, đã bắt đầu bao lâu, mô hình và token hôm nay của nó.
- **Mô hình** và **Dự án**: token theo từng mô hình, và theo từng thư mục dự án.
- **Phiên dài nhất**: ba phiên trong 30 ngày qua có thời gian hoạt động nhiều nhất. Mỗi phiên hiện thời gian hoạt động và kéo dài bao lâu từ đầu đến cuối.
- Ước tính.

Các tài khoản Claude đã lưu của bạn không nằm trong bảng tác nhân: thẻ của chúng nằm trong Cài đặt → **Tài khoản Claude**. Xem [Tài khoản Claude](/docs/claude-accounts/).

Tab Cursor ngắn hơn. Cursor không lưu số token trong các tệp của nó, nên tab của nó ghi rõ điều đó và chỉ hiện các phiên, thời gian hoạt động của chúng và các phiên đang chạy, không có token hay ước tính.

## Hôm nay, 30 ngày và Toàn thời gian

- **Hôm nay** là ngày hôm nay theo đồng hồ máy Mac, tính từ nửa đêm.
- **30 ngày** là hôm nay và 29 ngày trước đó, cũng là các ngày trên biểu đồ.
- **Toàn thời gian** là mọi phiên trong các tệp Zembil đã đọc, kể cả các tệp Claude Code nay không còn nữa (xem bên dưới).

Một phiên được tính vào một khoảng thời gian khi nó có câu trả lời trong khoảng đó. **Thời gian hoạt động** cộng, cho mỗi phiên, các giờ mà mô hình của nó trả lời, nhưng không bao giờ nhiều hơn thời gian từ câu trả lời đầu tiên đến câu trả lời cuối cùng của phiên. Hai tác nhân làm việc trong cùng một giờ được tính là hai giờ.

## Token được đếm thế nào

Mỗi câu trả lời của mô hình mang theo bốn con số, và Zembil cộng chúng lại:

| | Là gì |
|---|---|
| **Đầu vào** | Những gì được gửi mới đến mô hình, không lấy từ bộ nhớ đệm |
| **Đầu ra** | Những gì mô hình viết ra |
| **Ghi vào bộ nhớ đệm** | Đầu vào mà mô hình đưa vào bộ nhớ đệm lời nhắc |
| **Đọc từ bộ nhớ đệm** | Đầu vào mà mô hình đọc lại từ bộ nhớ đệm, rẻ hơn nhiều |

**Token** là tổng của bốn con số. **Trúng bộ nhớ đệm** là phần trăm đầu vào đến từ bộ nhớ đệm.

Mỗi câu trả lời chỉ được tính một lần. Claude Code ghi một câu trả lời vào tệp của nó một lần cho mỗi phần (văn bản, một lần gọi công cụ, một lần gọi công cụ khác), mỗi dòng mang cùng các con số; Zembil đếm câu trả lời, không đếm dòng. Các dòng Claude Code sao chép sang một phiên rẽ nhánh không được tính lại, và tổng số mà một tác nhân phụ báo về cho tác nhân cha cũng không, vì tệp riêng của tác nhân phụ đã được tính. Tác nhân phụ và tác nhân workflow có tệp riêng, và chúng được tính.

Với Codex, vốn tính phần lưu trong bộ nhớ đệm vào đầu vào, Zembil tách phần đó ra, để bốn con số mang cùng ý nghĩa với mọi tác nhân.

## Vì sao con số khác với thống kê của chính Claude Code

Tab Stats trong `/usage` của Claude Code và bảng tác nhân của Zembil đếm khác nhau, nên tổng số hiếm khi khớp. Zembil đọc các tệp phiên trên máy Mac của bạn và đếm mỗi câu trả lời một lần. Phần Stats của Claude Code thì:

- **Đếm mỗi câu trả lời nhiều lần.** Nó cộng mọi dòng mà một câu trả lời được ghi vào, mỗi phần một dòng. Ở nơi đã đo, con số này lên đến khoảng 2,3 lần số câu trả lời thật.
- **Bỏ qua tác nhân workflow.** Zembil có đếm chúng.
- **Giữ các ngày mà tệp đã mất.** Claude Code xóa tệp phiên sau 30 ngày trừ khi bạn đổi cài đặt `cleanupPeriodDays` của nó, và giữ tổng số của chúng trong Stats. Zembil giữ con số của mọi tệp Claude Code mà nó đã đọc, nên **Toàn thời gian** của nó không bị giảm khi tệp mất đi. Nhưng nó không đếm được các tệp đã bị xóa trước khi nó kịp đọc, nên những ngày trước khi bạn cài Zembil có thể bị thiếu.

## Ước tính

Ước tính là chi phí của số token đó theo giá niêm yết API của các mô hình, dựa trên một bảng giá có ghi ngày trong chú thích bên dưới ("Giá niêm yết API ngày 3 thg 11, 2026"). Ghi vào bộ nhớ đệm được tính giá bằng 1,25 lần giá đầu vào khi được giữ 5 phút và 2 lần khi được giữ một giờ.

Đây không phải hóa đơn của bạn. Các gói đăng ký như Claude Pro hay Max được tính tiền theo cách khác, và giá có thể thay đổi. Bảng giá chỉ có các mô hình Claude: token của mô hình khác vẫn được đếm, và chú thích cho biết có bao nhiêu token chưa rõ giá.

## Zembil đọc những gì

Zembil đọc các tệp riêng của tác nhân ở vị trí thông thường của chúng, và không đọc gì khác:

| Tác nhân | Tệp |
|---|---|
| Claude Code | `~/.claude/projects` |
| Codex | `~/.codex/sessions` |
| OpenCode | `~/.local/share/opencode` |
| Gemini CLI | `~/.gemini/tmp` |
| Cursor | `~/.cursor/chats` |

Zembil chỉ lấy từ đó các con số, thời gian, tên mô hình, mã phiên và tên thư mục. Nó không bao giờ giữ hay hiển thị nội dung tin nhắn của bạn, và một dự án chỉ hiện bằng tên thư mục của nó. Các phiên được lưu ở nơi khác, như một hồ sơ Claude Code trong thư mục khác (`CLAUDE_CONFIG_DIR`), không được tính.

Zembil giữ chỉ mục các con số này trong `~/Library/Application Support/Zembil/agents-index.plist`, để không phải đọc lại mọi thứ mỗi lần khởi động. Xem thêm ở [Quyền riêng tư](/docs/privacy/).
