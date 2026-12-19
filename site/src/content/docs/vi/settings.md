---
title: Cài đặt
description: Mở Cài đặt, tìm đường trong đó, và chuyển cài đặt sang máy Mac khác.
section: app
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/settingswindow.md; docs/v2/settings.md; preview/Sources/SettingsKit; preview/Sources/LoginItemKit; preview/Sources/LocaleKit.
Pictures: settings-general (how to make them: site/PICTURES.md).
-->

Cài đặt của Zembil mở trong một cửa sổ riêng, các mục nằm trong thanh bên ở bên trái. Không có nút Lưu: mọi thay đổi có hiệu lực ngay và bạn thấy kết quả trong khi thay đổi.

## Mở Cài đặt

- Nhấn <kbd>⌘</kbd><kbd>,</kbd> khi bảng đang thả xuống.
- Hoặc bấm vào bánh răng trên thanh trên cùng của bảng.
- Hoặc bấm vào mục của Zembil trên thanh menu và chọn **Cài đặt**.

Cửa sổ Cài đặt độc lập: mở nó không làm bảng thả xuống, và bảng vẫn ẩn hiện theo quy tắc riêng trong khi cửa sổ mở. Cửa sổ mở trên màn hình bạn đang làm việc, ở mục bạn chọn lần trước, và nhớ kích thước của nó. Zembil vẫn không có biểu tượng trên Dock; khi cửa sổ bị các ứng dụng khác che, bánh răng, <kbd>⌘</kbd><kbd>,</kbd> hoặc **Cài đặt** sẽ đưa nó lên trước.

Đóng bằng nút đỏ, <kbd>⌘</kbd><kbd>W</kbd> hoặc <kbd>Esc</kbd>. Cửa sổ sáng hay tối theo cài đặt của máy Mac; màu nhấn của các điều khiển lấy từ chủ đề terminal của bạn.

## Các mục

Bấm vào một mục trong thanh bên, di chuyển bằng phím mũi tên ở đó, hoặc nhấn <kbd>⌘</kbd><kbd>1</kbd> đến <kbd>⌘</kbd><kbd>9</kbd>:

| ⌘ | Mục | Có gì trong đó | Xem thêm |
|---|---|---|---|
| ⌘1 | **Giao diện** | Chủ đề, phông chữ, cỡ chữ, giãn dòng, tiêu đề tab | [Chủ đề và giao diện](/docs/themes/) |
| ⌘2 | **Bảng** | Vị trí, kích thước, góc, nền, độ đục | [Bảng](/docs/panel/) |
| ⌘3 | **Phím tắt** | Phím toàn cục và các phím tắt riêng của ứng dụng | [Phím toàn cục](/docs/global-key/), [Phím tắt bàn phím](/docs/shortcuts/) |
| ⌘4 | **Tai thỏ** | Những gì đảo hiển thị, các linh vật | [Tai thỏ và các linh vật](/docs/notch/) |
| ⌘5 | **Âm thanh** | Âm thanh cho từng sự kiện, âm lượng | [Âm thanh](/docs/sounds/) |
| ⌘6 | **Liên kết thông minh** | Đường dẫn và liên kết thông minh, gợi ý, ⌘-bấm vào thư mục, trình soạn thảo cho ⌘O | [Đường dẫn và liên kết thông minh](/docs/smart-paths/) |
| ⌘7 | **Tài khoản Claude** | Chuyển tài khoản, các thẻ tài khoản, mục trên thanh menu, tự động chuyển và các quy tắc của nó | [Tài khoản Claude](/docs/claude-accounts/) |
| ⌘8 | **Cài đặt chung** | Ngôn ngữ, mở khi đăng nhập | Bên dưới |
| ⌘9 | **Giới thiệu** | Phiên bản, cập nhật và lời cảm ơn | [Cập nhật](/docs/updates/) |

Ở cuối thanh bên, nhìn thấy từ mọi mục: **Xuất** và **Nhập** (xem bên dưới), và **Tham quan**, để bắt đầu lại phần tham quan.

> [!TIP]
> <kbd>Tab</kbd> di chuyển giữa các nút điều khiển. Trên thanh trượt, các phím mũi tên di chuyển nó, bấm hai lần đưa nó về giá trị ban đầu, và bấm vào con số của nó cho phép bạn nhập giá trị.

## Cài đặt chung

![Mục Cài đặt chung trong cửa sổ Cài đặt, với Ngôn ngữ và Mở khi đăng nhập](/img/docs/vi/settings-general.webp "Cài đặt → Cài đặt chung")

- **Ngôn ngữ**: **Hệ thống** theo ngôn ngữ của máy Mac, hoặc chọn một trong 20 ngôn ngữ của Zembil. Ngôn ngữ mới hiện ra vào lần tới Zembil mở: Zembil không bao giờ tự khởi động lại, vì thoát ra sẽ dừng các lệnh đang chạy trong tab của bạn.
- **Mở khi đăng nhập**: khởi động Zembil khi bạn đăng nhập vào máy Mac. Xem bên dưới.

Các lựa chọn về cập nhật không ở đây mà ở **Giới thiệu**: xem [Cập nhật](/docs/updates/).

## Mở khi đăng nhập

Bật **Mở khi đăng nhập**, và Zembil khởi động khi bạn đăng nhập vào máy Mac. Nó khởi động lặng lẽ: không có gì hiện lên màn hình, mục của nó chờ trên thanh menu, và <kbd>F1</kbd> hoạt động như thường. Công tắc này tắt cho đến khi bạn bật.

Công tắc hiển thị những gì macOS báo, không phải một cài đặt riêng của Zembil. Nếu bạn xóa Zembil khỏi các mục đăng nhập trong Cài đặt hệ thống, công tắc ở đây cũng tắt theo.

Đôi khi macOS muốn bạn cho phép mục đăng nhập trước. Khi đó công tắc vẫn bật và ghi **Đang chờ bạn chấp thuận trong Cài đặt hệ thống.** Bấm **Mở Mục đăng nhập…** và cho phép Zembil trong danh sách mở ra. Dòng chữ đó biến mất ngay khi macOS báo đã chấp thuận.

Nếu macOS từ chối thay đổi, một dòng có biểu tượng cảnh báo sẽ ghi **Không thể thêm Zembil vào Mục đăng nhập.** hoặc **Không thể xóa Zembil khỏi Mục đăng nhập.** Hãy thử lại công tắc.

## Chuyển cài đặt sang máy Mac khác

Mọi cài đặt của bạn nằm gọn trong một tệp nhỏ mà bạn có thể mang sang máy Mac khác, hoặc giữ làm bản sao lưu.

**Xuất:**

1. Bấm **Xuất** ở cuối thanh bên của Cài đặt.
2. Chọn nơi lưu tệp. Zembil gợi ý một tên kèm ngày hôm nay, như `Cài đặt Zembil 2026-12-18.json`.

**Nhập:**

1. Trên máy Mac kia, bấm **Nhập** và chọn tệp. Hoặc kéo tệp từ Finder thả vào Cài đặt: viền sáng lên và chân Cài đặt ghi **Thả tệp cài đặt vào đây**.
2. Việc đọc tệp chưa thay đổi gì. Một thẻ cho thấy tệp sẽ thay đổi những gì, như **Chủ đề** Wombat → Nord, và những gì không dùng được trên máy Mac này.
3. Bấm **Áp dụng** để lấy cài đặt từ tệp, hoặc **Hủy** để giữ nguyên mọi thứ. Đóng Cài đặt cũng là hủy.

Sau khi **Áp dụng**, thẻ cho biết có bao nhiêu cài đặt đã thay đổi, và nút **Hoàn tác** ở lại trong 20 giây. **Hoàn tác** chỉ trả lại những gì tệp đã thay đổi: cài đặt bạn tự chỉnh sau đó vẫn giữ như bạn đặt.

Tệp chứa cài đặt của bạn và không có gì về bạn: không có thư mục, không có tên tab, không có tên máy Mac.

> [!NOTE]
> Khi máy Mac kia thiếu thứ gì đó mà tệp nêu tên, cài đặt đó giữ nguyên và thẻ sẽ cho biết. Ví dụ một phông chữ chưa được cài ở đó, một âm thanh không có trên máy Mac đó, hoặc một phím toàn cục mà hệ thống không cấp cho Zembil.

Zembil chỉ đọc tệp cài đặt của chính nó. Nó từ chối tệp không phải loại đó ("Đây không phải tệp cài đặt Zembil.") hoặc lớn hơn 1 MB. Tệp từ phiên bản Zembil mới hơn cũng dùng được: các cài đặt mà phiên bản này biết sẽ được đọc, phần còn lại bị bỏ qua.

## Những gì không chuyển theo

Một số thứ thuộc về một máy Mac và ở lại đó:

- **Ngôn ngữ**
- **Mở khi đăng nhập**
- Các tài khoản Claude đã lưu và thứ tự của chúng. Bản thân các cài đặt tài khoản, như quy tắc tự chuyển, thì có chuyển theo.
- Các lựa chọn về cập nhật trong **Giới thiệu**
