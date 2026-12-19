---
title: Âm thanh
description: Âm ngắn khi một tác nhân cần bạn hoặc một lệnh dài kết thúc, và cách đổi hoặc tắt chúng.
section: look
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/sounds.md; preview/Sources/SoundKit (SoundEvent, SoundRouter, SoundCatalog);
preview/Sources/SettingsKit/Sections/SoundsPage.swift; SettingsKitStrings (Sounds); ZembilMenuKit (speaker).
Pictures: settings-sounds (how to make them: site/PICTURES.md).
-->

Zembil có thể phát một âm ngắn khi có chuyện xảy ra trong một tab bạn không xem: một tác nhân hỏi bạn điều gì đó, một lượt build dài kết thúc, một lượt chạy kiểm thử thất bại. Mỗi âm thanh đi kèm một tin mà [tai thỏ](/docs/notch/) cũng hiển thị, nên bạn có thể rời mắt khỏi màn hình mà vẫn biết khi nào cần quay lại.

## Khi nào Zembil phát âm thanh

| Sự kiện | Khi nào | Âm |
|---|---|---|
| **Đang chờ bạn** | Một tác nhân xin phê duyệt hoặc câu trả lời | Glass |
| **Tác nhân xong** | Một tác nhân kết thúc lượt của nó | Hero |
| **Lệnh dài đã xong** | Một lệnh chạy ít nhất bằng **Thời gian tối thiểu** của tai thỏ (mặc định 10 giây) kết thúc tốt đẹp | Bottle |
| **Lỗi** | Một lệnh dài như vậy, hoặc một tác nhân, kết thúc với lỗi | Basso |
| **Chuông terminal** | Một chương trình rung chuông hoặc gửi thông báo | Tink |
| **Đã chuyển tài khoản** | [Tài khoản Claude](/docs/claude-accounts/) tự chuyển | Purr, mặc định tắt |

Tất cả đều là các âm ngắn có sẵn của macOS. **Đã chuyển tài khoản** chỉ có trong danh sách khi Tài khoản Claude đang bật, và chỉ phát khi Zembil tự chuyển (lúc chạm giới hạn, hoặc khi quay về một tài khoản xếp cao hơn trong thứ tự của bạn), không bao giờ phát khi bạn tự chuyển. Khi có bản cập nhật sẵn sàng, thông báo của nó ở tai thỏ phát một âm riêng, Submarine, khi **Phát âm thanh** đang bật. Nó không có dòng trong danh sách, và tắt tiếng cũng làm nó im.

## Một lúc, một âm

Zembil giữ cho âm thanh nhẹ nhàng:

- **Chỉ ở nơi bạn không xem.** Nếu tab đang ở trước mặt bạn, nó im lặng. "Đang xem" nghĩa là: bảng đang thả xuống và nhận bàn phím, tab đó là tab đang hiện, và bạn đang ở dòng mới nhất của nó, không cuộn ngược lên.
- **Một loạt tin, một âm.** Các tin đến trong vòng nửa giây chỉ phát một âm, là âm quan trọng nhất: **Đang chờ bạn**, rồi **Lỗi**, **Tác nhân xong**, **Lệnh dài đã xong**, **Đã chuyển tài khoản** và **Chuông terminal**. Sáu lượt build xong cùng lúc chỉ tạo một âm.
- **Không lặp lại.** Cùng một tin từ cùng một tab trong vòng 5 giây chỉ phát một lần. Các âm cách nhau ít nhất 1,2 giây, và cùng một sự kiện phát tối đa một lần mỗi 4 giây. Khi tác nhân thứ hai hỏi ngay sau tác nhân thứ nhất, bạn vẫn nghe thấy, 4 giây sau âm đầu.
- **Tiếng chuông đi kèm một tin không kêu hai lần.** Nhiều chương trình rung chuông khi chúng xong hoặc hỏi điều gì đó. Tiếng chuông trong vòng 2 giây quanh một tin khác từ cùng tab được coi là một phần của tin đó. Đó là lý do một tiếng chuông riêng lẻ kêu trễ khoảng 2 giây.
- **Khởi đầu yên tĩnh.** Không có âm nào trong 8 giây đầu sau khi Zembil khởi động, hoặc trong 3 giây đầu của một tab hay khung mới, để dấu nhắc đầu tiên của shell không bị coi là tin.

## Đổi âm thanh

Mở Cài đặt và chọn **Âm thanh** trong thanh bên (<kbd>⌘</kbd><kbd>5</kbd>). Viên nang **Âm thanh** ở góc dưới bên phải hình tai thỏ trong **Tai thỏ** (nó ghi **Bật** hoặc **Tắt**) cũng dẫn tới đó. Mục này có:

- **Phát âm thanh**: công tắc chính.
- **Âm lượng**: to đến đâu, tính theo một phần âm lượng của chính máy Mac. Mặc định là 60%. Zembil không bao giờ đổi âm lượng máy Mac của bạn. Khi bạn thả thanh trượt, bạn nghe mức mới một lần.
- **Sự kiện**: mỗi sự kiện một dòng, có nút phát để nghe thử, âm đã chọn và một công tắc.
- **Cả khi tôi đang xem**: phát âm cả cho tab trước mặt bạn. Mặc định tắt.
- **Âm thanh mặc định** ở góc trên bên phải: đưa âm và công tắc của mọi sự kiện, âm lượng và **Cả khi tôi đang xem** về như lúc đầu. Công tắc chính giữ nguyên.

Bấm vào một âm để chọn âm khác trong danh sách: **Không có âm**, các âm của macOS và **Âm thanh của bạn**. Chọn một âm sẽ phát nó một lần và bật sự kiện đó; chọn **Không có âm** thì công tắc giữ nguyên.

![Mục Âm thanh trong cửa sổ Cài đặt: Phát âm thanh, Âm lượng, và từng sự kiện với âm và công tắc của nó](/img/docs/vi/settings-sounds.webp "Cài đặt → Âm thanh")

## Âm thanh của riêng bạn

Đặt tệp âm thanh vào thư mục `Sounds` trong Thư viện của bạn (`~/Library/Sounds`), hoặc vào `/Library/Sounds` cho mọi người dùng trên máy Mac. Chúng xuất hiện trong danh sách dưới **Âm thanh của bạn**. Zembil đọc tệp AIFF, WAV, CAF, MP3, M4A, SND và AU; nó liệt kê theo tên và phát chúng bằng macOS, không sao chép chúng.

Zembil đọc danh sách khi bạn mở Cài đặt lần đầu. Âm bạn thêm trong lúc Zembil chạy sẽ xuất hiện sau khi bạn thoát rồi mở lại Zembil.

Nếu sau này một âm bạn đã chọn không còn nữa, sự kiện đó phát âm mặc định của nó, và danh sách hiện tên bị thiếu kèm "Không có trên máy Mac này".

## Tắt tiếng

Bấm vào biểu tượng loa ở góc trên bên phải [bảng thanh menu](/docs/menu-bar/) để tắt mọi âm thanh cùng lúc; bấm lại để bật lại. Menu cổ điển (bấm chuột phải vào biểu tượng Zembil) có cùng lựa chọn: **Tắt âm thanh**, hoặc **Bật âm thanh** khi đang tắt tiếng. Cả hai đều bật và tắt **Phát âm thanh**, và tắt tiếng cũng dừng âm đang phát. Bảng vẫn mở để bạn thấy biểu tượng loa thay đổi.

> [!NOTE]
> Chế độ tập trung và Không làm phiền của macOS không làm im âm thanh của Zembil. macOS không cho một ứng dụng như Zembil biết Chế độ tập trung có đang bật hay không nếu không xin thêm quyền. Thay vào đó, hãy dùng biểu tượng loa trong bảng thanh menu.

Zembil phát âm thanh qua đầu ra được chọn trong Cài đặt hệ thống → Âm thanh → **Đầu ra**. Lựa chọn **Phát hiệu ứng âm thanh qua** ở đó không áp dụng cho chúng.
