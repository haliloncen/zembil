---
title: Lần mở đầu tiên và chuyến tham quan
description: Điều gì xảy ra khi bạn mở Zembil lần đầu, và chuyến tham quan ngắn dẫn bạn đi một vòng ra sao.
section: start
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tour.md; preview/Sources/TourKit; preview/Sources/tour-demo/main.swift.
Pictures: tour-first (how to make them: site/PICTURES.md).
Checked against the code: TourStrings.swift (every label), TourGuide.Timing (1 s settle, 3 s / 6 s idle, 8 s aside doubling
to 60 s, 3 h Later), TourTask.isOffered (the island task only with a notch or the capsule), AppController+Tour.swift
(bottom right, bottom left beside the settings, 14 pt inset), TourDirector.launch(atLogin:), StatusMenu (Zembil Tour),
ZembilMenuStrings.tour and SettingsKitStrings.tour ("Tour"). main.swift: accessory app, no Dock icon.
-->

## Lần đầu bạn mở Zembil

Zembil nằm trên thanh menu. Nó không có biểu tượng trên Dock và không có cửa sổ thông thường: terminal là một bảng thả xuống từ đỉnh màn hình.

Lần đầu bạn mở, bảng tự thả xuống, chỉ một lần, và một mẩu ghi chú nhỏ bằng kính ở góc dưới bên phải hiện dòng **Chào mừng bạn đến với Zembil**. Mẩu ghi chú đó là điểm khởi đầu của chuyến tham quan.

![Ghi chú đầu tiên của chuyến tham quan ở góc dưới bên phải bảng: Chào mừng bạn đến với Zembil, nhấn F1 để ẩn bảng, chú dơi treo bên trái và một hàng chấm](/img/docs/vi/tour-first.webp "Chuyến tham quan bắt đầu bằng phím hiện và ẩn Zembil.")

Sau đó, Zembil không làm phiền bạn nữa. Khi nó mở lúc đăng nhập, bảng không thả xuống và không có ghi chú nào hiện ra; chuyến tham quan chờ đến khi bạn tự mở bảng. Nếu muốn Zembil khởi động cùng máy Mac, hãy bật **Mở khi đăng nhập** trong Cài đặt → **Cài đặt chung**.

> [!TIP]
> <kbd>F1</kbd> hiện và ẩn bảng. Nếu lúc Zembil khởi động lần đầu đã có ứng dụng khác dùng F1, Zembil sẽ lấy <kbd>F2</kbd> và báo cho bạn biết. Để đổi phím, xem [Phím toàn cục](/docs/global-key/).

## Chuyến tham quan

Chuyến tham quan dạy bằng cách cho bạn làm. Mỗi ghi chú yêu cầu một việc nhỏ, và việc đó được đánh dấu xong khi bạn thật sự làm nó trong ứng dụng, chứ không phải khi bạn bấm vào ghi chú. Ngay sau đó là một câu ngắn như "Tuyệt." hay "Làm tốt lắm.", và ghi chú tiếp theo đến khi bạn sẵn sàng. Một hàng chấm cho biết bạn đã đi được bao xa.

| Ghi chú | Việc cần làm |
|---|---|
| **Ẩn rồi gọi lại** (lần đầu tiên là **Chào mừng bạn đến với Zembil**) | Nhấn phím toàn cục (<kbd>F1</kbd>) để ẩn bảng, rồi nhấn lại. |
| **Mở tab mới** | Nhấn <kbd>⌘</kbd><kbd>T</kbd>, hoặc bấm **+** bên cạnh các tab. |
| **Di chuyển tab** | Kéo một tab sang trái hoặc phải dọc theo hàng. |
| **Chia khung nhìn** | Kéo một tab đến cạnh phải của terminal, hoặc nhấn <kbd>⌘</kbd><kbd>D</kbd>. |
| **Tạo thêm chỗ** | Kéo đường phân cách giữa hai khung, hoặc cạnh dưới của bảng. |
| **Đặt tên tab** | Bấm hai lần vào một tab và nhập tên. |
| **Một tab tốn bao nhiêu?** | Đặt con trỏ lên mặt đồng hồ nhỏ trong một tab. |
| **Tai thỏ luôn để mắt** | Ẩn bảng, rồi bấm vào đảo trên tai thỏ. |
| **Mở Cài đặt** | Nhấn <kbd>⌘</kbd><kbd>,</kbd> hoặc bấm vào bánh răng. |
| **Chọn một chủ đề** | Chọn bất kỳ chủ đề nào trong Cài đặt. |
| **Làm quen các bạn khác** | Chọn linh vật khác, hoặc làm nó sinh động hơn. |

Trên máy Mac có tai thỏ, tổng cộng có mười một việc. Nếu không màn hình nào của bạn có tai thỏ, việc về đảo sẽ có tên **Thanh menu luôn để mắt** và yêu cầu bạn bấm vào viên nang ở giữa thanh menu. Nếu bạn đã tắt viên nang đó, việc này được bỏ qua. Tìm hiểu thêm về đảo: [Tai thỏ và các linh vật](/docs/notch/).

Nếu bạn làm một việc trước khi ghi chú của nó xuất hiện, chuyến tham quan lặng lẽ đánh dấu xong và bỏ qua nó. Khi mọi việc đã xong, ghi chú cuối cùng hiện **Bạn đã sẵn sàng**; bấm **Đóng**, hoặc cứ tiếp tục làm việc.

## Chuyến tham quan không bao giờ cản đường bạn

- Ghi chú không bao giờ chiếm bàn phím và không bao giờ che chữ bạn đang gõ.
- Nó rời đi ngay khi bạn gõ vào shell hoặc khi một lệnh bắt đầu, và không có ghi chú nào xuất hiện khi lệnh đang chạy. Nó quay lại sau một lúc yên tĩnh: khoảng 8 giây lần đầu, mỗi lần phải rời đi thì lâu hơn một chút, tối đa một phút.
- Cài đặt mở trong cửa sổ riêng, nên ghi chú vẫn ở chỗ cũ, góc dưới bên phải của bảng.
- Ghi chú chỉ xuất hiện khi bảng đang thả xuống. Tiến độ của bạn được lưu lại, nên chuyến tham quan tiếp tục từ chỗ bạn dừng, kể cả sau khi bạn thoát Zembil.

## Để sau và Không hiển thị lại

Mọi ghi chú, trừ ghi chú cuối, đều có hai nút:

- **Để sau** ẩn chuyến tham quan trong ba giờ, hoặc đến khi Zembil khởi động lại.
- **Không hiển thị lại** kết thúc hẳn chuyến tham quan. Bạn vẫn có thể tự gọi nó lại (xem bên dưới).

## Tham quan lại

Bất kỳ cách nào dưới đây cũng đưa ghi chú tiếp theo ra ngay:

- **Tham quan** ở cuối thanh bên của Cài đặt.
- **Tham quan** ở chân bảng thanh menu của Zembil (bấm vào biểu tượng Zembil trên thanh menu).
- **Tham quan Zembil** trong menu hiện ra khi bạn bấm chuột phải hoặc giữ Control và bấm vào biểu tượng Zembil.

Nếu bạn đã hoàn thành mọi việc, chuyến tham quan bắt đầu lại từ đầu.
