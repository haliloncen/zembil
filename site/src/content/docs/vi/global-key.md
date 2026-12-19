---
title: Phím toàn cục
description: Hiện và ẩn Zembil từ bất kỳ ứng dụng nào bằng F1, hoặc chọn một phím khác.
section: start
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/hotkey.md; preview/Sources/HotKeyKit (GlobalHotKey, HotKeyCombo, HotKeyCapture,
HotKeyLaunch, HotKeyKitStrings); preview/Sources/SettingsKit/Sections/ShortcutSection.swift; TerminalPreview/AppController+HotKey.swift.
Pictures: settings-shortcuts (how to make them: site/PICTURES.md).
-->

Zembil có một phím dùng được ở mọi nơi: <kbd>F1</kbd>. Nhấn nó trong bất kỳ ứng dụng nào và bảng terminal sẽ thả xuống từ đỉnh màn hình. Nhấn lại và bảng biến mất.

## Nhấn F1

<kbd>F1</kbd> hiện bảng nếu bảng đang ẩn và ẩn bảng nếu bảng đang hiện. Nó hoạt động bất kể ứng dụng nào đang ở phía trước.

Phím này không cần quyền gì: Zembil không xin quyền Trợ năng hay Giám sát đầu vào. Nó cũng vẫn hoạt động khi một ứng dụng khác đang mở ô mật khẩu, lúc macOS giấu bàn phím khỏi hầu hết các ứng dụng.

Bảng thanh menu nhắc bạn phím này ngay dưới tên Zembil ("**F1** để hiện và ẩn"), còn menu cổ điển ghi nó sau **Hiện bảng**, ví dụ "Hiện bảng (F1)". Xem [Thanh menu](/docs/menu-bar/).

> [!NOTE]
> Khi <kbd>F1</kbd> là phím của Zembil, ứng dụng ở phía trước sẽ không nhận được nó. Một số ứng dụng dùng <kbd>F1</kbd> để mở Trợ giúp. Nếu bạn cần phím đó ở đấy, hãy chọn một phím khác như bên dưới.

## F1 lại đổi độ sáng

Trên nhiều bàn phím Mac, hàng phím trên cùng điều khiển độ sáng, âm lượng, v.v., và các phím F cần <kbd>fn</kbd>. Bạn có thể làm một trong hai cách:

- Nhấn <kbd>fn</kbd><kbd>F1</kbd>. Trên các bàn phím mới hơn, <kbd>fn</kbd> là phím có hình quả địa cầu.
- Hoặc cho hàng phím trên cùng gửi phím F: Cài đặt hệ thống → Bàn phím → **Phím tắt bàn phím…** → **Phím chức năng**, rồi bật **Sử dụng các phím F1, F2, v.v. làm phím chức năng tiêu chuẩn**.

Khi máy Mac của bạn cần <kbd>fn</kbd>, Cài đặt của Zembil ghi rõ dưới phím: "Trên máy Mac này, hãy nhấn cùng fn".

## Chọn một phím khác

1. Mở Cài đặt: nhấn <kbd>⌘</kbd><kbd>,</kbd> khi bảng đang thả xuống, hoặc chọn **Cài đặt** trong bảng thanh menu.
2. Vào **Phím tắt**.
3. Dưới **Hiện và ẩn bảng**, bấm vào phím lớn ("Bấm để thay đổi").
4. Khi thấy dòng "Nhấn phím tắt mới", hãy nhấn tổ hợp phím bạn muốn.

Phím mới có hiệu lực ngay và được lưu lại.

![Mục Phím tắt trong Cài đặt: phím F1 lớn dưới Hiện và ẩn bảng, bên dưới là danh sách phím tắt riêng của ứng dụng](/img/docs/vi/settings-shortcuts.webp "Cài đặt → Phím tắt")

Những phím bạn có thể dùng:

- **F1 đến F20** dùng riêng được, hoặc kèm <kbd>⌘</kbd>, <kbd>⌥</kbd>, <kbd>⌃</kbd> hay <kbd>⇧</kbd>.
- **Mọi phím khác** cần <kbd>⌘</kbd>, <kbd>⌥</kbd> hoặc <kbd>⌃</kbd>, ví dụ <kbd>⌃</kbd><kbd>⌥</kbd><kbd>Space</kbd>. Một phím như chữ cái hay <kbd>Space</kbd>, dùng riêng hoặc chỉ kèm <kbd>⇧</kbd>, sẽ khiến bạn không gõ được phím đó ở bất cứ đâu, nên Zembil từ chối, ví dụ: "Phím cách không dùng riêng được; hãy thêm ⌘, ⌥ hoặc ⌃".

Trong lúc Zembil chờ phím mới, phím cũ không làm gì cả. Để dừng mà không thay đổi gì, nhấn <kbd>Esc</kbd>, bấm **Hủy**, hoặc bấm lại vào phím lớn.

Nếu bạn đã chọn phím khác, nút **Dùng F1** phía trên phím lớn đưa bạn về phím mặc định.

Nếu macOS từ chối một phím, Zembil ghi rõ dưới phím, ví dụ "Không thể đăng ký ⌃⌥Space (lỗi -50). Hãy thử phím khác.", và tiếp tục chờ một phím khác.

Danh sách dưới **Trong ứng dụng** liệt kê các phím tắt khác của Zembil. Bạn không đổi được các phím đó; tất cả có trong [Phím tắt bàn phím](/docs/shortcuts/).

## Khi ứng dụng khác đã dùng phím đó

macOS cho phép hai ứng dụng cùng lấy một phím. Khi đó, một lần nhấn có thể mở cả hai ứng dụng, hoặc chỉ mở ứng dụng kia. Vì vậy, trước khi lấy phím của mình, Zembil kiểm tra xem đã có ứng dụng nào khác giữ phím đó chưa.

Nếu có, Zembil vẫn lấy phím, để phím vẫn chạy được ở nơi có thể, và báo cho bạn:

- **Trên tai thỏ**, trong 30 giây: "F1 đang được ứng dụng khác dùng", kèm **Dùng F2** và **Đổi phím tắt…**. Bấm vào thẻ sẽ mở phần cài đặt phím tắt.
- **Trong Cài đặt → Phím tắt**: cùng câu đó màu cam dưới phím, kèm hai nút như trên.
- **Trong bảng thanh menu**: một cảnh báo thay cho "F1 để hiện và ẩn", kèm hai nút như trên. Menu cổ điển có mục "F1 đang được ứng dụng khác dùng; chọn phím tắt khác…".

Các nút:

- **Dùng F2** chuyển sang <kbd>F2</kbd> ngay và giữ nguyên. Zembil chỉ đưa ra lựa chọn này khi chưa biết ứng dụng nào khác giữ <kbd>F2</kbd>.
- **Đổi phím tắt…** mở Cài đặt → Phím tắt và chờ phím mới.

Trong lúc phím bị dùng chung, Zembil không ghi phím đó trong menu và trên tai thỏ, vì có thể nó không làm đúng như đã ghi. Khi ứng dụng kia thoát, Zembil xin lại phím. Nếu lúc này phím đã trống, các cảnh báo biến mất và phím xuất hiện lại trong menu.

Nếu tai thỏ không hiện được cảnh báo (bạn đã tắt **Hiện trạng thái khi bảng đang ẩn** trong Cài đặt → **Tai thỏ**, hoặc màn hình của bạn không có tai thỏ và viên nang trên thanh menu đang tắt), bảng sẽ báo một lần ở đầu terminal vào lần tới nó thả xuống.

> [!NOTE]
> Zembil chỉ thấy được những ứng dụng lấy phím làm phím tắt theo cách thông thường. Nó không thấy được ứng dụng theo dõi bàn phím bằng cách khác, và không biết được khi hàng phím trên cùng của bạn đang được đặt để điều khiển độ sáng (xem ở trên). Nếu phím cũng mở thứ gì khác mà Zembil không báo gì, hãy chọn phím khác trong Cài đặt → Phím tắt.

## Khi Zembil khởi động với F2

Lần đầu khởi động, Zembil thử <kbd>F1</kbd>. Nếu đã có ứng dụng khác giữ <kbd>F1</kbd>, Zembil lấy <kbd>F2</kbd>, giữ nguyên, và báo một lần trên tai thỏ: "Zembil dùng F2" và "Ứng dụng khác dùng F1", kèm **Đổi phím tắt…**. Nếu <kbd>F2</kbd> cũng đã bị lấy, Zembil ở lại <kbd>F1</kbd>, dùng chung, và chỉ đưa ra **Đổi phím tắt…**.

Các bản xem trước đầu tiên của Zembil dùng <kbd>F2</kbd>. Lần mở đầu tiên của một bản dùng <kbd>F1</kbd> sẽ chuyển <kbd>F2</kbd> đơn thuần sang <kbd>F1</kbd>, chỉ một lần. Mọi phím khác bạn đã chọn được giữ nguyên. Nếu muốn dùng lại <kbd>F2</kbd>, hãy chọn nó trong Cài đặt: việc chuyển đổi này không bao giờ chạy lại. Nếu lúc đó có ứng dụng khác giữ <kbd>F1</kbd>, Zembil ở lại <kbd>F2</kbd> và báo "Zembil vẫn dùng F2".
