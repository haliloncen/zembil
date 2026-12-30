---
title: Quyền riêng tư
description: Zembil đọc gì, giữ gì, và những gì rời khỏi máy Mac của bạn.
section: help
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/agents.md (what is read, the index); docs/v2/accounts.md (storage, keychain, usage
endpoint, sign-in); docs/v2/updates.md (appcast, Sparkle); docs/v2/zembilpanel.md (menubar.log); preview/bundle/Info.plist
(usage descriptions, no SUEnableSystemProfiling); preview/packaging/homebrew/zembil.rb (zap paths);
preview/Sources/TerminalPreview/Log.swift; HotKeyKit/GlobalHotKey.swift; PtyKit/ZshIntegration.swift; docs/v2/tabs.md ("Restoring tabs");
RestoreKit (SessionStore, SavedOutput, SessionKeeper); TerminalPreview/AppController+Restore.swift; AccountKit/Model/Account.swift
(what accounts.json holds); SmartCardKit (FileKind: the first 8 KB; PageBody, MarkdownPage); GhosttyTerminalFixed TerminalFileStaging (dragged pictures);
SmartKit/CopyQuestion.swift and docs/v2/paste.md, "Programs and the clipboard".
Site: src/components/sections/Privacy.astro.
-->

Zembil là một terminal, nên nó thấy những gì bạn gõ và những gì lệnh của bạn in ra. Những thứ đó ở lại trên máy Mac của bạn. Trang này liệt kê mọi thứ Zembil đọc, giữ và gửi đi.

## Không theo dõi

Zembil không có phân tích, không có đo từ xa, không tải lên báo cáo sự cố, không có quảng cáo và không cần đăng ký. Nó không đếm cách bạn dùng nó, và không gửi những gì xảy ra trong terminal của bạn đi đâu cả.

## Không cần quyền đặc biệt

Zembil không xin quyền Trợ năng, Giám sát đầu vào hay Ghi màn hình. [Phím toàn cục](/docs/global-key/) hoạt động mà không cần chúng.

Các lệnh bạn chạy trong Zembil chạy như một phần của Zembil. Vì vậy khi một lệnh muốn truy cập thư mục Màn hình nền, Tài liệu hay Tải về, một ổ mạng hoặc ổ đĩa rời, mạng cục bộ, camera, micrô hay một ứng dụng khác, macOS hỏi dưới tên Zembil, ví dụ "Một lệnh bạn chạy trong terminal muốn truy cập thư mục Màn hình nền của bạn." Những gì bạn cho phép ở đó áp dụng cho các lệnh bạn chạy trong Zembil.

## Những gì đi qua mạng

Chỉ có ba thứ, và hai thứ sau chỉ khi bạn yêu cầu.

**Cập nhật.** Mỗi ngày một lần, Zembil hỏi `zembil.halil.works` xem có phiên bản mới hơn không. Yêu cầu này cho máy chủ biết bạn đang dùng phiên bản Zembil nào; hồ sơ hệ thống tùy chọn mà trình cập nhật (Sparkle) có thể gửi thì đang tắt. Phiên bản mới được tải về từ trang phát hành của Zembil trên GitHub, và Zembil kiểm tra chữ ký của nó trước khi giải nén. Bạn có thể chọn tự cài bản cập nhật: xem [Cập nhật](/docs/updates/).

**Tài khoản Claude**, chỉ khi bạn đã bật chúng trong Cài đặt → **Tài khoản Claude**. Khi đó Zembil hỏi Anthropic, bằng thông tin đăng nhập riêng của từng tài khoản đã lưu:

- `api.anthropic.com` để lấy giới hạn mức dùng và gói của từng tài khoản,
- `platform.claude.com` để làm mới thông tin đăng nhập của một tài khoản đã lưu không đang dùng, khi mức dùng của nó được đọc hoặc trước khi Zembil chuyển sang nó.

Zembil không bao giờ làm mới thông tin đăng nhập mà Claude Code đang dùng; Claude Code tự làm việc đó. Khi Tài khoản Claude tắt, Zembil không đọc thông tin đăng nhập nào và không gửi gì đến Anthropic. Xem [Tài khoản Claude](/docs/claude-accounts/).

**Trang web và tệp Markdown trong thẻ xem trước**, chỉ sau khi bạn bấm **Tải**. Tệp HTML hoặc Markdown bạn mở trong [thẻ xem trước](/docs/preview-card/) không thể tự truy cập internet. Khi tệp có tham chiếu đến internet, thẻ sẽ cho bạn biết, và **Tải** cho phép riêng trang này lấy những gì nó yêu cầu cho đến khi bạn đóng thẻ; tệp Markdown chỉ lấy các hình ảnh của nó.

Mọi thứ khác bạn thấy trong Zembil, như tai thỏ, bảng tác nhân và phần còn lại của thẻ xem trước, đều được tạo ra trên máy Mac của bạn.

## Zembil đọc gì trên máy Mac của bạn

- **Những gì chạy trong terminal**, để hiển thị và để biết một tab đang làm gì: văn bản, lệnh đang chạy, thư mục của nó và khi nào nó kết thúc. Zembil khởi động zsh với một phần tích hợp nhỏ của riêng nó để báo những điều này; các tệp zsh của bạn vẫn được đọc như thường và không bị thay đổi. Không gì trong số này được ghi log. Chúng chỉ được ghi ra ổ đĩa để khôi phục các tab của bạn vào lần sau: xem “Các tab của bạn và những gì chúng đã hiện” bên dưới.
- **Tệp phiên của các tác nhân**, cho [bảng tác nhân](/docs/agents-dashboard/), và chỉ khi bảng tác nhân đang hiện trên màn hình: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`) và Cursor Agent (`~/.cursor/chats`). Zembil chỉ lấy con số từ đó: token, thời gian, tên mô hình, mã phiên và thư mục dự án. Nó bỏ qua nội dung các cuộc trò chuyện của bạn: chúng không bao giờ được giải mã, lưu trữ hay hiển thị.
- **Danh sách tiến trình đang chạy**, để biết những phiên tác nhân nào đang chạy và các lệnh của một tab dùng bao nhiêu (CPU, bộ nhớ).
- **Tệp và thư mục xuất hiện trong terminal**, khi bạn trỏ vào chúng: chúng có tồn tại không và thuộc loại gì, và cho danh sách <kbd>⌘</kbd><kbd>Y</kbd> thì cả thời điểm chúng thay đổi lần cuối và nhiều nhất là 8 KB đầu tiên, để phân biệt văn bản với các tệp khác. Phần còn lại của một tệp chỉ được đọc khi bạn mở nó trong [thẻ xem trước](/docs/preview-card/), và với trang web hoặc tệp Markdown thì cả những gì nó dùng: các tệp trong thư mục của trang, hoặc các hình ảnh mà văn bản nhắc đến. Xem [Đường dẫn và liên kết thông minh](/docs/smart-paths/).
- **Khi bật Tài khoản Claude**: thông tin đăng nhập của Claude Code trong chuỗi khóa (hoặc trong `~/.claude/.credentials.json`, nếu Claude Code lưu ở đó) và tài khoản mà nó đăng nhập trong `~/.claude.json`, để lưu tài khoản và, khi chuyển hoặc khi có lần đăng nhập mới, để thay đổi chúng.

## Bảng nhớ tạm của bạn

Những gì bạn tự sao chép, bằng cách chọn văn bản hoặc bằng <kbd>⌘</kbd><kbd>C</kbd>, vào bảng nhớ tạm ngay. Một chương trình trong terminal chỉ có thể yêu cầu, kể cả chương trình trên máy khác qua ssh, như vim, tmux và Claude Code vẫn làm: Zembil cho bạn xem văn bản kèm câu hỏi **Sao chép văn bản này?**, và không có gì được sao chép cho đến khi bạn bấm **Sao chép**. Không chương trình nào đọc được bảng nhớ tạm của bạn qua Zembil.

## Zembil giữ gì

| Gì | Ở đâu |
|---|---|
| Cài đặt của bạn | `~/Library/Preferences/works.halil.zembil.plist` |
| Khi bật **Khôi phục các tab khi mở Zembil** (ban đầu đã bật): các tab của bạn và, từ lúc Zembil thoát đến khi mở lại, văn bản chúng đã hiện. Xem thêm bên dưới | `~/Library/Application Support/Zembil/Session` |
| Chỉ mục của bảng tác nhân: mỗi tệp tác nhân đã được đọc đến đâu và các con số của nó, không bao giờ có văn bản | `~/Library/Application Support/Zembil/agents-index.plist` |
| Khi bật Tài khoản Claude: tên, địa chỉ e-mail, mã định danh mà Anthropic đặt cho tài khoản và tổ chức của nó, tên tổ chức, gói, số đo mức dùng, thời điểm mỗi lần đăng nhập hết hạn và thứ tự các tài khoản. Sau một lần đăng nhập mới còn có một dấu ngắn, một chiều của thông tin đăng nhập mà Claude Code dùng trước đó; không thể tạo ra thông tin đăng nhập nào từ dấu này. Không bao giờ có thông tin đăng nhập | `~/Library/Application Support/Zembil/accounts.json` |
| Khi bật Tài khoản Claude: lịch sử các tài khoản (các lần chuyển kèm thời gian, lý do và phần trăm), không bao giờ có thông tin đăng nhập | `~/Library/Application Support/Zembil/accounts-history.json` |
| Khi bật Tài khoản Claude: thông tin đăng nhập của các tài khoản đã lưu, và bản sao các thông tin đăng nhập Zembil tìm thấy mà không thuộc tài khoản đã lưu nào | Chuỗi khóa đăng nhập của bạn, mỗi thông tin đăng nhập một mục dưới `works.halil.zembil.accounts` |
| Các cú bấm vào biểu tượng trên thanh menu, để tìm lỗi thanh menu: thời gian, vị trí trên màn hình và quyết định của Zembil, không bao giờ có tiêu đề tab, đường dẫn, tài khoản hay chữ đã gõ | `~/Library/Logs/Zembil/menubar.log`, tối đa 64 KB và một tệp cũ hơn |
| Bản sao của hình ảnh bạn kéo vào terminal từ ứng dụng khác, như trình duyệt, để chương trình trong terminal mở được nó | `ghostty-paste` trong thư mục tạm của bạn; các bản sao cũ hơn một ngày bị xóa khi bạn kéo hình ảnh vào lần sau |
| Bản cập nhật đã tải về cho đến khi được cài | `~/Library/Caches/works.halil.zembil` |
| Một tệp trống ngăn bản Zembil thứ hai khởi động | `~/Library/Application Support/Zembil/running.lock` |

macOS cũng có thể giữ một bộ nhớ đệm web nhỏ cho việc kiểm tra cập nhật trong `~/Library/HTTPStorages/works.halil.zembil`. Zembil ghi vài dòng về chính nó vào log hệ thống của macOS, như khi nó khởi động và nó đã lấy phím toàn cục nào, không bao giờ ghi những gì xảy ra trong shell.

### Các tab của bạn và những gì chúng đã hiện

**Khôi phục các tab khi mở Zembil** trong Cài đặt → **Cài đặt chung** ban đầu đã bật. Khi nó bật, Zembil giữ trong `~/Library/Application Support/Zembil/Session`:

- **Các tab của bạn**: thứ tự và cách chia khung, thư mục của từng khung, tên bạn đặt cho các tab, và những khung nào đang chạy Claude Code. Zembil ghi những điều này một lát sau khi chúng thay đổi và khi thoát.
- **Những gì các khung đã hiện**: khi Zembil thoát, văn bản của từng khung, kèm màu sắc và phần bạn cuộn ngược lên xem được. Nhiều nhất là 10.000 dòng cuối (4 MB) của một khung và 32 MB tổng cộng. Màn hình của chương trình toàn màn hình, như vim, không được giữ.

Văn bản này có thể chứa bất cứ thứ gì lệnh của bạn đã in ra, kể cả mật khẩu hay khóa. Các tệp không được mã hóa, nhưng chỉ tài khoản người dùng của bạn đọc được chúng, và thư mục này không nằm trong bản sao lưu Time Machine.

Lần sau khi mở, Zembil hiện lại văn bản và xóa các tệp này. Danh sách tab được giữ chừng nào công tắc còn bật.

Để không giữ gì trong số này, hãy tắt công tắc: Zembil xóa ngay các tab và văn bản. Câu hỏi Zembil đưa ra khi bạn thoát lúc còn lệnh đang chạy cũng có công tắc này.

Để xóa mọi thứ Zembil giữ, xem [Gỡ cài đặt](/docs/uninstall/).

## Trang web này

Trang web này không có cookie, không có trình theo dõi và không có phông chữ web, và không tải gì từ máy chủ khác. Ở chỗ trang có video, trình phát của YouTube chỉ tải từ `youtube-nocookie.com` khi bạn nhấn Phát.
