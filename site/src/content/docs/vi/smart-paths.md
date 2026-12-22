---
title: Đường dẫn và liên kết thông minh
description: Mở tệp, thư mục và liên kết xuất hiện trong terminal bằng cách giữ ⌘ và bấm.
section: terminal
order: 4
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/smart.md; docs/v2/smartcard.md (the ⌘Y list); preview/Sources/SmartKit (SmartKitStrings,
SmartRouter, SmartScope, Editors); preview/Sources/SettingsKit/Sections/GeneralSection.swift (SmartLinksRow, SmartChoiceRows).
Pictures: smart-list, settings-smart-links (how to make them: site/PICTURES.md).
-->

Các lệnh và tác nhân lúc nào cũng in ra tên tệp, thư mục và địa chỉ web. Trong Zembil, bạn có thể mở chúng ngay tại chỗ, bằng <kbd>⌘</kbd>. Khi không giữ <kbd>⌘</kbd>, không có gì thay đổi: mọi cú bấm và phím vẫn đi đến chương trình trong terminal như trước.

## Giữ ⌘ và bấm vào đường dẫn hoặc liên kết

Giữ <kbd>⌘</kbd> và di con trỏ lên một đường dẫn hoặc địa chỉ web. Zembil kiểm tra tệp hoặc thư mục đó có thật sự tồn tại không rồi mới đánh dấu: tô màu kèm gạch chân, con trỏ thành hình bàn tay, và một mảnh nhỏ ở cuối dòng hiện đường dẫn đầy đủ cùng việc một cú bấm sẽ làm. Chữ chỉ trông giống đường dẫn, hoặc tệp không có ở đó, sẽ không được đánh dấu.

Bấm vào nó, vẫn giữ <kbd>⌘</kbd>:

| Bạn bấm vào | Điều xảy ra |
|---|---|
| Liên kết web (http hoặc https) | Nó mở trong trình duyệt ở chế độ nền, nên bạn vẫn ở lại terminal. |
| Ảnh hoặc PDF | Nó mở trong Xem trước. |
| Thư mục | Nó mở trong Finder (bạn có thể đổi điều này, xem [Thư mục](#thư-mục)). |
| Mọi tệp khác | Nó mở trong [thẻ xem trước](/docs/preview-card/), ngay trong terminal. |
| Ứng dụng, chương trình hoặc gói dự án như `.xcodeproj` | Nó chỉ được hiển thị trong Finder, không bao giờ được chạy. |
| Liên kết loại khác | Zembil hỏi trước: "Mở liên kết này?", kèm địa chỉ và ứng dụng sẽ mở nó. |

Liên kết web cũng được hỏi trước khi địa chỉ của nó có thể đánh lừa bạn: nó chứa tên người dùng hoặc mật khẩu, tên miền dùng các chữ cái trông giống nhau, hoặc chữ bạn thấy nêu tên một trang khác với trang nó sẽ mở.

Các liên kết có thể chạy mã, như `javascript:` hay `smb:`, không bao giờ được mở: mảnh nhỏ ghi "chưa mở: loại liên kết này có thể chạy mã".

Zembil tìm được đường dẫn ở nhiều dạng: kèm số dòng (`src/app.ts:12:3`), trong dấu ngoặc kép hoặc Markdown, bị ngắt qua hai dòng, địa chỉ `file://`, và các đường dẫn `a/` và `b/` của git diff. Đường dẫn tương đối được tìm từ thư mục shell của bạn đang ở, và từ thư mục của chương trình đang chạy trong đó.

## Mở tệp trong trình sửa

Giữ <kbd>⌘</kbd> trên một tệp và nhấn <kbd>O</kbd> (<kbd>⌘</kbd><kbd>O</kbd>). Tệp mở trong trình sửa của bạn, tại đúng dòng mà terminal đã nêu.

Zembil biết Visual Studio Code, Cursor, Zed, Sublime Text, Nova, BBEdit, Xcode và TextEdit. Nó dùng trình sửa bạn đã chọn ở **Trình sửa cho ⌘O** trong Cài đặt → **Liên kết thông minh**; khi trình sửa đó chưa được cài, nó dùng trình sửa đầu tiên trong danh sách này đã được cài. TextEdit mở tệp nhưng không nhảy đến dòng.

Trên liên kết, <kbd>⌘</kbd><kbd>O</kbd> đi đến chương trình trong terminal như thường.

## Menu: giữ ⌘ và bấm chuột phải

Giữ <kbd>⌘</kbd> và bấm chuột phải vào một đường dẫn hoặc liên kết đã đánh dấu để mở menu của nó. Menu đưa ra gì tùy vào thứ bạn bấm:

- **Tệp**: **Xem nhanh** (thẻ xem trước), **Mở bằng Visual Studio Code tại dòng 12** (với tên trình sửa của bạn, và số dòng khi terminal có nêu), **Hiển thị trong Finder**, **Sao chép đường dẫn**
- **Thư mục**: **Xem nhanh**, **Mở trong Finder**, **Tab mới tại đây**, **Sao chép đường dẫn**
- **Ảnh hoặc PDF**: **Mở trong Xem trước**, **Hiển thị trong Finder**, **Sao chép đường dẫn**
- **Ứng dụng**: **Hiển thị trong Finder**, **Sao chép đường dẫn**
- **Liên kết**: **Mở trong trình duyệt**, **Sao chép liên kết**

Nếu bạn đã chọn một đoạn chữ, **Sao chép** đứng đầu. Dùng phím mũi tên và <kbd>Return</kbd> để chọn, <kbd>Esc</kbd> để đóng. Bấm chuột phải thông thường, không giữ <kbd>⌘</kbd>, vẫn hiện menu quen thuộc của terminal.

## Mọi thứ trên màn hình: ⌘Y

<kbd>⌘</kbd><kbd>Y</kbd> liệt kê mọi tệp, thư mục và liên kết trên màn hình ở cạnh phải của terminal, dưới **Trên màn hình**. Tệp và thư mục thay đổi trong 10 phút gần nhất đứng đầu dưới **Vừa thay đổi**, rồi đến **Khác**, rồi **Liên kết**.

- <kbd>↑</kbd> và <kbd>↓</kbd> di chuyển trong danh sách.
- <kbd>Space</kbd> hiện hoặc ẩn bản xem trước của tệp đang chọn cạnh danh sách.
- <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> hiển thị tệp đang chọn trong Finder.
- <kbd>Return</kbd> làm việc chính cho mục đó: tệp mã và tệp văn bản mở trong trình sửa, ảnh và PDF trong Xem trước, liên kết trong trình duyệt, còn thư mục và các tệp khác được hiển thị trong Finder.
- <kbd>Esc</kbd> hoặc nhấn lại <kbd>⌘</kbd><kbd>Y</kbd> sẽ đóng danh sách. Gõ một chữ cái cũng đóng nó, và chữ cái đó đi đến chương trình.

![Danh sách Trên màn hình ở cạnh phải của terminal, liệt kê các tệp và liên kết tìm thấy trên màn hình](/img/docs/vi/smart-list.webp "Danh sách ⌘Y")

## Qua ssh và trong các chương trình khác

Zembil kiểm tra đường dẫn trên máy Mac của bạn, nên nó cẩn thận ở những nơi đường dẫn có thể thuộc về máy tính khác:

- **ssh, mosh, et, kubectl, docker, podman, orb và limactl**: chỉ liên kết web được đánh dấu, và mảnh nhỏ nêu tên chương trình, ví dụ "ssh · chỉ liên kết". Đường dẫn ở đó nằm trên máy kia. Điều tương tự xảy ra khi shell của bạn báo thư mục của nó nằm trên máy tính khác.
- **tmux**: chỉ đường dẫn đầy đủ (`/…` và `~/…`) được đánh dấu, vì Zembil không biết một khung tmux đang ở thư mục nào.
- **Các chương trình khác ở phía trước**, như vim hay psql: đường dẫn được đánh dấu kèm "cục bộ:" trong mảnh nhỏ, để nhắc rằng chúng được tìm thấy trên máy Mac này.

Thư mục trên ổ mạng không bao giờ được kiểm tra, nên đường dẫn ở đó không được đánh dấu. Ổ đĩa chậm không bao giờ làm terminal phải chờ: Zembil bỏ qua lần kiểm tra nào mất quá lâu.

## Gợi ý khi trỏ

Khi con trỏ dừng trên một đường dẫn hoặc liên kết một lúc mà không giữ <kbd>⌘</kbd>, Zembil gạch chân nó bằng một đường nét đứt. Vài lần đầu, nó còn hiện một gợi ý nhỏ, như "Giữ ⌘ và bấm để xem trước · ⌘O mở trong trình sửa" hoặc "Giữ ⌘ và bấm để mở trong Finder". Sau năm gợi ý đầu tiên của một loại, bạn chỉ thấy tối đa một gợi ý mỗi ngày, và khi bạn đã giữ ⌘ và bấm vào loại đó, gợi ý của nó thôi hiện. Ngoài ra không có gì thay đổi: con trỏ và chương trình vẫn hoạt động như trước.

Chọn mức bạn muốn thấy trong Cài đặt → **Liên kết thông minh** → **Gợi ý khi trỏ**:

- **Tắt**: không có gợi ý.
- **Chỉ gạch chân**: đường nét đứt, không có gợi ý.
- **Gạch chân và gợi ý** (mặc định).

## Thư mục

Cài đặt → **Liên kết thông minh** → **Giữ ⌘, bấm thư mục** quyết định việc giữ ⌘ và bấm vào thư mục sẽ làm gì:

- **Mở trong Finder** (mặc định): thư mục mở trong một cửa sổ Finder. Để xem thư mục trong thẻ xem trước thay vào đó, hãy giữ <kbd>⌥</kbd><kbd>⌘</kbd> và bấm vào nó.
- **Hiện thẻ xem trước**: nội dung thư mục hiện trong [thẻ xem trước](/docs/preview-card/), ngay trong terminal.

Liên kết tượng trưng (symbolic link) trỏ đến một thư mục, như `/tmp`, được tính là thư mục.

![Mục Liên kết thông minh trong Cài đặt, với Đường dẫn và liên kết thông minh đang bật, Gợi ý khi trỏ, Giữ ⌘, bấm thư mục và Trình sửa cho ⌘O](/img/docs/vi/settings-smart-links.webp "Cài đặt → Liên kết thông minh")

## Tắt tính năng

Tắt **Đường dẫn và liên kết thông minh** trong Cài đặt → **Liên kết thông minh**. Khi đó terminal hoạt động y hệt như khi không có tính năng này: <kbd>⌘</kbd> không đánh dấu gì, <kbd>⌘</kbd><kbd>O</kbd> và <kbd>⌘</kbd><kbd>Y</kbd> đi đến chương trình, và không có gợi ý nào hiện ra.
