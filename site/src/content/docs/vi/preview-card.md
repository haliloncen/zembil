---
title: Thẻ xem trước
description: Xem một tệp mà không rời terminal, và sửa nhanh.
section: terminal
order: 5
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/smartcard.md ("Films and sounds", "PDF and web pages", "Markdown", "Every file in Finder"); preview/Sources/SmartCardKit; preview/Sources/MarkdownKit; preview/Sources/smart-demo/main.swift.
Pictures: smart-card (how to make them: site/PICTURES.md).
-->

Khi một lệnh hoặc một tác nhân in ra tên một tệp, bạn có thể xem bên trong tệp đó mà không rời terminal. Thẻ xem trước mở ra trong bảng, ngay cạnh cái tên bạn đã bấm. Nó không bao giờ che cái tên đó và không bao giờ đổi kích thước terminal.

## Mở thẻ

- Giữ <kbd>⌘</kbd> và bấm vào một tệp mà lệnh đã in ra: mã nguồn, văn bản, Markdown, bảng, log. (Ảnh và PDF thì mở trong Xem trước, còn liên kết web mở trong trình duyệt.)
- Thư mục mở trong Finder khi bạn giữ <kbd>⌘</kbd> và bấm vào nó. Để xem bên trong bằng thẻ, hãy giữ <kbd>⌥</kbd><kbd>⌘</kbd> và bấm. Hoặc đặt **Giữ ⌘, bấm thư mục** thành **Hiện thẻ xem trước** trong Cài đặt → **Liên kết thông minh**, khi đó chỉ cần giữ <kbd>⌘</kbd> và bấm là thẻ hiện ra.
- Giữ <kbd>⌘</kbd> và bấm chuột phải vào một tệp hoặc thư mục rồi chọn **Xem nhanh**. (Với ảnh và PDF, menu này đưa ra **Mở trong Xem trước** thay vào đó.)
- <kbd>⌘</kbd><kbd>Y</kbd> liệt kê mọi đường dẫn và liên kết trên màn hình. Nhấn <kbd>Space</kbd> để xem mục đang chọn trong thẻ.

![Thẻ xem trước cạnh terminal, hiển thị một tệp TypeScript với các nút Sửa và VS Code ở phần đầu](/img/docs/vi/smart-card.webp "Thẻ xem trước")

Cách đường dẫn được tìm và kiểm tra, và các gợi ý bạn thấy khi trỏ vào một đường dẫn: [Đường dẫn và liên kết thông minh](/docs/smart-paths/).

## Thẻ hiển thị gì

| Tệp | Trong thẻ |
|---|---|
| Mã và văn bản | Văn bản kèm số dòng, mã được tô màu. Khi lệnh có nêu dòng (`app.ts:45`), dòng đó được đánh dấu. |
| Markdown | **Xem** hiển thị bản đã dựng, để bạn cuộn và chọn chữ. **Nguồn** hiển thị văn bản gốc. Tệp Markdown trên 2 MB mở dưới dạng văn bản. |
| CSV và TSV | **Xem** hiển thị một bảng tối đa 1.000 dòng. **Nguồn** hiển thị văn bản gốc. |
| Tệp trên 12 MB | 5.000 dòng cuối, hoặc 5.000 dòng quanh dòng được nêu. Chỉ đọc. |
| Ảnh | Bức ảnh, theo chiều rộng của thẻ. |
| Video và âm thanh | Trình phát có nút phát, thời gian, thanh tiến trình để bấm hoặc kéo, và nút tắt tiếng. Không có gì được phát cho đến khi bạn nhấn nút phát. |
| PDF | Các trang, để bạn cuộn, thu phóng và chọn chữ. Liên kết web mở trong trình duyệt. PDF bị khóa sẽ hỏi mật khẩu. |
| Trang web (HTML) | **Xem** hiển thị trang, với các nút, biểu mẫu và script đều hoạt động. **Nguồn** hiển thị văn bản gốc. |
| Tài liệu Office và các tệp khác | Bản xem trước từ Xem nhanh của macOS. |
| Thư mục | 12 mục mới nhất kèm kích thước và tuổi của chúng, rồi đến số mục còn lại. Tệp ẩn được bỏ qua. Bấm hai lần vào một mục để mở nó trong cùng thẻ. |

Thẻ dùng chủ đề và phông chữ của terminal.

Một số bản xem trước không do Zembil vẽ mà do tiện ích mở rộng Xem nhanh của macOS hoặc của ứng dụng khác vẽ, ví dụ với phông chữ, tệp nén hoặc tệp 3D. Chúng không cuộn được trong thẻ. Khi bạn thử cuộn, thẻ ghi **Không cuộn được ở đây · Hiển thị trong Finder**: hãy bấm **Hiển thị trong Finder** ở phần đầu thẻ rồi mở tệp từ đó.

## Video và âm thanh

Bấm nút phát hoặc bấm vào hình để phát, bấm lần nữa để tạm dừng. Khi thẻ đã nhận phím, <kbd>Space</kbd> phát và tạm dừng, <kbd>←</kbd> và <kbd>→</kbd> lùi và tiến 5 giây, còn <kbd>M</kbd> tắt tiếng.

Video không bao giờ phát khi bạn không nhìn thấy nó. Khi bạn ẩn bảng, video tạm dừng, và vẫn ở đúng chỗ đó khi bảng trở lại. Đóng thẻ thì video dừng hẳn, chuyển sang tab khác cũng vậy.

Các định dạng macOS không phát được, như WebM và MKV, sẽ hiện bản xem trước của Xem nhanh.

## Markdown

Zembil tự vẽ các tệp Markdown. Bạn cuộn văn bản bằng con lăn chuột và bàn di chuột, và khi thẻ đã nhận phím thì cả bằng các phím nêu bên dưới.

- **Hình ảnh** trên máy Mac của bạn mà văn bản nhắc đến hiện đúng chỗ của chúng. Với hình ảnh trên internet, thẻ ghi **Trang này tải nội dung từ internet**; cho đến khi bạn bấm **Tải**, bạn thấy phần mô tả thay cho hình.
- **Liên kết** đến địa chỉ web mở trong trình duyệt. Liên kết đến một tệp khác trên ổ đĩa của bạn mở trong thẻ.
- **Khối mã** có ghi tên ngôn ngữ được tô màu. Sơ đồ, như Mermaid, và công thức không được vẽ: bạn thấy mã của chúng.
- **Tìm chữ** bằng <kbd>⌘</kbd><kbd>F</kbd> dùng được trong **Nguồn**.

## Trang web

Một tệp HTML trên ổ đĩa của bạn hoạt động trong thẻ như trong trình duyệt: bạn có thể bấm các nút, điền biểu mẫu và phát video trong trang. Khi lệnh có nêu dòng (`index.html:42`), thẻ mở tại dòng đó trong **Nguồn**.

- **Không tự tải gì từ internet.** Khi một trang có tham chiếu đến internet, thẻ ghi **Trang này tải nội dung từ internet** và không tải gì cho đến khi bạn bấm **Tải**. Trang chỉ đọc được các tệp trong thư mục của chính nó.
- **Liên kết** đến địa chỉ web mở trong trình duyệt. Liên kết đến một tệp khác trên ổ đĩa của bạn mở trong thẻ.
- **Phím**: bấm vào trang thì trang nhận phím, nên bạn gõ được vào các ô của nó. <kbd>Esc</kbd> đóng thẻ.

## Kích thước, ngắt dòng và vị trí

- **Độ rộng**: thẻ có văn bản hoặc mã mở rộng vừa đủ cho các dòng dài nhất của tệp, tối đa khoảng ba phần tư terminal. Hình ảnh, thư mục và bảng giữ kích thước riêng.
- **Dòng dài**: nút tròn có mũi tên xuống dòng ở đầu thẻ, hoặc <kbd>⌥</kbd><kbd>Z</kbd> khi thẻ đã nhận phím, tắt và bật ngắt dòng. Khi tắt ngắt dòng, dòng dài được giữ nguyên và bạn cuộn sang ngang. Zembil nhớ lựa chọn này cho thẻ tiếp theo.
- **Kích thước**: kéo bất kỳ cạnh hay góc nào của thẻ. Thẻ văn bản hoặc mã bạn đã đổi kích thước sẽ giữ kích thước đó cho các thẻ sau cho đến khi bạn thoát Zembil.
- **Vị trí**: kéo thẻ ở phần đầu (không phải ở các nút) để di chuyển. Thẻ ở yên đó khi còn mở; thẻ tiếp theo lại đặt cạnh tên của nó.

## Gõ phím vẫn vào terminal

Thẻ không nhận phím nào cho đến khi bạn bấm vào nó. Trước đó, mọi thứ bạn gõ đi đến chương trình trong terminal như trước, và phần đầu thẻ ghi **Phím vào terminal**. Vì vậy thẻ không bao giờ lấy mất phím mà Claude Code hay shell của bạn đang chờ.

Bấm vào thẻ và phần đầu của nó ghi **Phím cách · Esc để đóng**, hoặc **Phím cách để phát · Esc để đóng** với video hay âm thanh. (Thẻ hẹp không đủ chỗ cho những chữ này.) Giờ phím thuộc về thẻ. Khi bạn không sửa, chúng làm như sau:

| Phím | Tác dụng |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> <kbd>Page Up</kbd> <kbd>Page Down</kbd> <kbd>Home</kbd> <kbd>End</kbd> | Cuộn |
| <kbd>⌘</kbd><kbd>F</kbd> | Tìm chữ trong tệp |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Sao chép, chọn tất cả |
| <kbd>⌥</kbd><kbd>Z</kbd> | Ngắt dòng dài hoặc không |
| <kbd>⌘</kbd><kbd>O</kbd> | Mở tệp trong trình sửa của bạn |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Hiển thị tệp trong Finder |
| <kbd>Space</kbd> hoặc <kbd>Esc</kbd> | Đóng thẻ (với video hay âm thanh, <kbd>Space</kbd> phát và tạm dừng) |
| <kbd>Return</kbd> hoặc một chữ cái | Đóng thẻ và gửi phím đó tiếp đến chương trình |
| <kbd>⌘</kbd><kbd>W</kbd> | Đóng thẻ (không đóng tab) |

## Mở ở nơi khác

Các nút ở phần đầu thẻ tùy thuộc vào tệp:

- **VS Code** (<kbd>⌘</kbd><kbd>O</kbd>) mở tệp trong trình sửa của bạn, tại đúng dòng. Nút giữ tên này, nhưng nó mở trình sửa được chọn ở **Trình sửa cho ⌘O** trong Cài đặt → **Liên kết thông minh**.
- **Mở trong Xem trước** cho ảnh và PDF.
- **Mở trong trình duyệt** cho trang web.
- **Hiển thị trong Finder** (<kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd>) cho mọi tệp và thư mục: một nút ghi những chữ này, hoặc nút tròn hình thư mục cạnh **✕**.
- **✕** đóng thẻ.

Trên thẻ hẹp, các nút hiện biểu tượng thay cho chữ. Đặt con trỏ lên một nút để xem nó làm gì.

## Sửa và lưu

Để sửa nhanh, bạn không cần trình sửa:

1. Bấm **Sửa**, hoặc bấm hai lần vào một dòng. Con trỏ nhập đến dòng đó.
2. Gõ. Một chấm cạnh tên tệp nghĩa là có thay đổi chưa lưu.
3. Nhấn <kbd>⌘</kbd><kbd>S</kbd> hoặc bấm **Lưu**.

<kbd>⌘</kbd><kbd>Z</kbd> hoàn tác và <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> làm lại. Chưa có gì được lưu cho đến khi bạn nhấn <kbd>⌘</kbd><kbd>S</kbd>. <kbd>Esc</kbd> thôi sửa, và hỏi trước nếu có gì chưa lưu.

Tệp trên 12 MB chỉ đọc.

## Khi một tác nhân thay đổi tệp

Tác nhân thường ghi vào chính tệp bạn đang xem. Thẻ theo kịp:

- **Không có thay đổi chưa lưu:** thẻ theo tệp trên ổ đĩa và nháy sáng dòng đầu tiên đã thay đổi (**Đã cập nhật · dòng 12**).
- **Có thay đổi chưa lưu:** thẻ ghi **Đã thay đổi trên ổ đĩa** và đưa ra **Tải lại**. Tải lại sẽ nạp phiên bản mới, và <kbd>⌘</kbd><kbd>Z</kbd> đưa các chỉnh sửa của bạn trở lại nếu bạn muốn.
- **Bạn vẫn nhấn Lưu:** Zembil không ghi đè lên tệp mới hơn. Thẻ ghi **Chưa lưu: trên ổ đĩa có phiên bản mới hơn**. Hãy tải lại, rồi sửa lại.
- **Tệp đã bị xóa hoặc di chuyển:** thẻ ghi **Tệp không còn nữa**.

Bản Markdown đã dựng, trang web, PDF hoặc video đã thay đổi sẽ hiện phiên bản mới và giữ nguyên vị trí đang xem.

Tệp trên 12 MB không được theo dõi. Mở lại thẻ để xem các dòng mới.

## Đóng thẻ

- Khi thẻ đã nhận phím, nhấn <kbd>Esc</kbd> hoặc <kbd>⌘</kbd><kbd>W</kbd>. (Trước khi bạn bấm vào thẻ, <kbd>⌘</kbd><kbd>W</kbd> đóng khung như thường.)
- Bấm **✕**.
- Bấm vào bất cứ đâu trong terminal bên ngoài thẻ. Cú bấm đó chỉ đóng thẻ; chương trình không nhận được nó.

Nếu bạn có thay đổi chưa lưu, thẻ hỏi trước: **Thay đổi chưa lưu**, với **Lưu**, **Bỏ thay đổi** và **Hủy**. <kbd>Return</kbd> lưu, <kbd>Esc</kbd> hủy. Zembil cũng hỏi như vậy trước khi bạn đóng khung hoặc tab chứa tệp đó, và trước khi bạn thoát.

Ẩn bảng vẫn giữ thẻ và các chỉnh sửa của bạn. Chúng trở lại khi bảng thả xuống, còn video đang phát trước đó thì ở trạng thái tạm dừng.
