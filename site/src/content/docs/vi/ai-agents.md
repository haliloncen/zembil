---
title: Claude Code và các tác nhân khác
description: Cách Zembil nhận ra Claude Code và các tác nhân lập trình khác, và báo cho bạn khi chúng cần bạn.
section: agents
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tools.md; docs/v2/busy.md; preview/Sources/ToolKit; preview/Sources/NotchKit.
Pictures: tool-marks (how to make them: site/PICTURES.md).
-->

Chạy Claude Code, Codex hoặc một tác nhân lập trình khác trong một tab Zembil, ẩn bảng đi, rồi làm việc khác. Tab, tai thỏ và thanh menu sẽ cho bạn biết khi nào tác nhân đang làm việc, khi nào nó xong, và khi nào nó cần bạn.

## Không cần thiết lập

Không có gì phải cài vào tác nhân và không có gì phải cấu hình. Zembil nhận ra tác nhân từ những gì nó vốn đã thấy trong tab:

- lệnh bạn đã gõ, kể cả qua `npx` hay `pnpm dlx`;
- chương trình đang chạy trong tab, khi nó được khởi động bởi một alias hoặc một hàm shell;
- tiêu đề cửa sổ mà tác nhân đặt.

Việc tác nhân đang làm được biết qua tiến độ và thông báo nó gửi đến terminal, và qua các dấu hiệu trong tiêu đề của nó. Claude Code còn báo trạng thái trực tiếp cho Zembil: nó hỏi terminal có hiểu các báo cáo này không, và Zembil trả lời có.

Khi Zembil xem chương trình đang chạy trong một tab, nó chỉ đọc tên chương trình và hai đối số đầu tiên. Chữ đến từ tác nhân, như một câu hỏi, được hiển thị dưới dạng văn bản thuần.

## Những tác nhân nào

Zembil biết Claude Code, Codex, OpenCode, Cursor Agent, Gemini CLI, Aider, Copilot CLI, Amp và Crush. Mỗi tác nhân có một ký hiệu nhỏ trên tab của nó. Claude Code, Codex, OpenCode, Cursor và Gemini CLI có ký hiệu riêng; các tác nhân khác dùng chung ký hiệu dành cho tác nhân.

![Ký hiệu của Claude Code, Codex, Gemini CLI, OpenCode và Cursor, màu sáng trên nền tối](/img/docs/tool-marks.webp "Các ký hiệu là hình vẽ riêng của Zembil, không phải logo của nhà sản xuất.")

Zembil cũng biết các công cụ dùng hằng ngày và gắn ký hiệu cho chúng: npm, pnpm, yarn, bun, deno, make, cargo, go, swift, gradle, pytest, vitest và jest; docker, docker compose, podman, kubectl, helm, k9s và terraform; git, lazygit và tig; ssh và mosh; vim, nvim, helix, nano, emacs, less, htop, btop và top.

## Bạn thấy gì

Một tác nhân luôn ở một trong các trạng thái sau:

| Trạng thái | Zembil nói gì | Trên tab |
|---|---|---|
| Đang làm việc | Claude Code đang làm việc | Một điểm sáng xoay theo vòng tròn |
| Đang chờ bạn | Claude Code cần phê duyệt, có câu hỏi, cần bạn đăng nhập, hoặc đang chờ bạn | Một dấu hỏi, và chữ **chờ** |
| Xong | Claude Code đã xong | Một dấu tích |
| Lỗi | Claude Code gặp lỗi | Một dấu chéo |
| Sẵn sàng | Claude Code đã sẵn sàng (đang mở, chờ lời nhắc tiếp theo của bạn) | Ký hiệu của tác nhân |

Bạn thấy trạng thái ở ba nơi:

- **Trên tab.** Khi tiêu đề tab được đặt là **Tự động** (Cài đặt → **Giao diện**), tab cho biết phiên làm việc nói về điều gì, ví dụ "Fix the login form", bên cạnh ký hiệu của tác nhân. Claude Code tự rút ra chủ đề này từ cuộc trò chuyện của bạn; nếu bạn đặt tên cho phiên bằng `/rename`, tab sẽ hiện tên đó. Khi chưa có chủ đề, tab ghi "Claude Code".
- **Ở tai thỏ**, khi bảng đang ẩn. Đảo hiện ký hiệu của tác nhân và việc nó đang làm. Trỏ vào đảo để xem mọi tab đang có việc. Xem thêm ở [Tai thỏ và các linh vật](/docs/notch/).
- **Trên thanh menu.** Mục của Zembil trên thanh menu mang ký hiệu của tab cần bạn nhất. Bấm vào để xem từng tab với trạng thái bên cạnh, như **đang chạy**, **đang chờ bạn** hoặc **xong**.

## Khi một tác nhân cần bạn

Khi một tác nhân xin phê duyệt hoặc hỏi bạn một câu trong lúc bảng đang ẩn:

1. Đảo mở một thẻ: ký hiệu của tác nhân, điều nó đang chờ, và câu hỏi của nó nếu tác nhân có gửi.
2. Zembil phát âm **Đang chờ bạn**, trừ khi bạn đã tắt nó. Xem [Âm thanh](/docs/sounds/).
3. Bấm **Mở tab** trên thẻ. Bảng thả xuống ở đúng tab đó, với khung của tác nhân sẵn sàng nhận câu trả lời của bạn.

Thẻ mở trong khoảng thời gian đặt ở **Thời gian mở** (Cài đặt → **Tai thỏ**, ban đầu là 5 giây) và trong lúc con trỏ còn ở trên nó, rồi thu vào tai thỏ. Khi **Thời gian mở** là **Tắt**, không có thẻ nào tự mở. Câu hỏi luôn đến được tai thỏ, kể cả khi tác nhân làm việc ít hơn **Thời gian tối thiểu** (xem bên dưới).

Bạn trả lời ngay trong tab, như khi không có Zembil.

> [!NOTE]
> Một số tác nhân chỉ hỏi bằng cách rung chuông terminal hoặc ngay trong màn hình riêng của chúng. Zembil không đọc được những câu hỏi đó, nên tab của chúng không chuyển sang **chờ**.

## Các lệnh dài khác

Build, lượt chạy kiểm thử và triển khai cũng được quan tâm như vậy. Shell của Zembil báo cho nó khi mỗi lệnh bắt đầu và kết thúc.

- Khi một lệnh đang chạy, tab của nó hiện vòng tròn xoay. Chương trình nào báo tiến độ thì vòng tròn đầy dần theo tiến độ thay vì xoay.
- Khi một lệnh đã chạy một lúc kết thúc, đảo cho biết nó xong hay lỗi và mất bao lâu.
- Với các lượt chạy kiểm thử, Zembil đếm kết quả từ chính đầu ra của lượt chạy, như "214 passed" hay "3 failed". Điều này hoạt động với jest, vitest, pytest, cargo, go, deno, bun, mocha, XCTest, Swift Testing và gradle. Lượt chạy có kiểm thử thất bại được tính là lỗi, kể cả khi lệnh kết thúc không báo lỗi.

Các lệnh ngắn hơn **Thời gian tối thiểu** (Cài đặt → **Tai thỏ**, ban đầu là 10 giây) không bao giờ đến tai thỏ, nên một lệnh `ls` nhanh vẫn im lặng. Đặt về 0 để thấy mọi lệnh.

Để xem các tác nhân đã dùng bao nhiêu token, hãy mở [Bảng tác nhân](/docs/agents-dashboard/).
