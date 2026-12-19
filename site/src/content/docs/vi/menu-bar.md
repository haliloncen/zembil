---
title: Thanh menu
description: "Biểu tượng Zembil trên thanh menu: bảng của nó, menu của nó và mục tài khoản."
section: app
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/zembilpanel.md; preview/Sources/ZembilMenuKit (ZembilMenuStrings, ZembilStatusItem,
ZembilClassicMenu, ZembilMenuView.handleKey); preview/Sources/TerminalPreview (StatusMenu, AppController.perform);
preview/Sources/zembilmenu-demo/main.swift.
Pictures: menu-panel, menu-classic (how to make them: site/PICTURES.md).
-->

Zembil không có biểu tượng trên Dock. Nhà của nó là chú dơi trên thanh menu: từ đó bạn đến được mọi thứ, kể cả khi bạn không nhớ phím nào.

Biểu tượng luôn là chú dơi. Tình trạng các tab (một lệnh dài đang chạy, một tác nhân đang chờ bạn, một lần build thất bại) được hiện ở [tai thỏ](/docs/notch/), hoặc trên màn hình không có tai thỏ là ở viên nang nhỏ giữa thanh menu.

## Bảng Zembil

Bấm vào biểu tượng và một bảng kính treo xuống từ đó. Từ trên xuống:

- **Phần đầu**: tên và phiên bản của Zembil, và phím hiện và ẩn terminal ("**F1** để hiện và ẩn"). Biểu tượng loa bên phải tắt và bật [âm thanh](/docs/sounds/) của Zembil. Bảng vẫn mở khi bạn bấm vào nó.
- **Hiện Zembil** thả terminal xuống; khi terminal đang thả xuống, nút ghi **Ẩn Zembil**.
- **Tab mới** mở một tab mới và hiện Zembil. **Cài đặt** mở cửa sổ Cài đặt. **Tác nhân** mở [bảng tác nhân](/docs/agents-dashboard/) ở tab bạn chọn lần cuối.
- **Tab**: mọi tab đang mở với trạng thái ở bên phải, như "đang chạy", "đang chờ bạn", "xong" hoặc "lỗi". Tab hiện tại được in đậm. Bấm vào một dòng để hiện Zembil ở tab đó. Nếu một tab có [các khung chia](/docs/splits/) cũng đang bận, mỗi khung có một dòng nhỏ hơn riêng dưới tab. Khi có hơn 8 dòng, danh sách sẽ cuộn.
- **Tài khoản Claude**, khi tính năng đó đang bật: tài khoản đang dùng với mức dùng của nó, như "5 giờ 64% · tuần 41%". Bấm vào để mở bảng tài khoản. Xem [Tài khoản Claude](/docs/claude-accounts/).
- **Ở dưới cùng**: **Kiểm tra bản cập nhật…**, **Giới thiệu**, **Tham quan** (bắt đầu lại chuyến tham quan) và **Thoát**. **Giới thiệu** mở mục Giới thiệu trong cửa sổ Cài đặt.

![Bảng Zembil dưới biểu tượng trên thanh menu: Hiện Zembil, các ô Tab mới, Cài đặt và Tác nhân, ba tab cùng trạng thái, mức dùng của một tài khoản Claude, và Kiểm tra bản cập nhật…, Giới thiệu, Tham quan và Thoát ở dưới cùng](/img/docs/vi/menu-panel.webp "Bấm vào biểu tượng Zembil.")

Đôi khi phần trên của bảng cho bạn biết thêm:

- **Vấn đề với phím**: một cảnh báo màu cam thay chỗ cho "F1 để hiện và ẩn", như "F1 đang được ứng dụng khác dùng", kèm **Dùng F2** và **Đổi phím tắt…**. Xem [Phím toàn cục](/docs/global-key/#khi-ứng-dụng-khác-đã-dùng-phím-đó).
- **Bản cập nhật** đang chờ có một dòng dưới phần đầu: "Zembil 1.0.1 đã sẵn sàng" kèm **Khởi động lại**, hoặc, khi tự động cài đặt đang tắt, "Đã có Zembil 1.0.1" kèm **Xem bản cập nhật**. Xem [Cập nhật](/docs/updates/).

Bấm lại vào biểu tượng, bấm vào bất cứ đâu khác, hoặc nhấn <kbd>Esc</kbd> để đóng bảng. Bảng terminal vẫn ở nguyên chỗ cũ: mở bảng này không bao giờ tự thả terminal xuống.

## Bàn phím trong bảng

Bảng nhận bàn phím ngay khi mở, nên bạn có thể dùng nó mà không cần chuột:

| Phím | Tác dụng |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Đi từ dòng này sang dòng khác |
| <kbd>←</kbd> <kbd>→</kbd> | Đi dọc một dòng, như ba ô |
| <kbd>⇥</kbd> và <kbd>⇧</kbd><kbd>⇥</kbd> | Đi qua từng mục |
| <kbd>Return</kbd> hoặc <kbd>Space</kbd> | Chọn |
| <kbd>⌘</kbd><kbd>T</kbd> | Tab mới |
| <kbd>⌘</kbd><kbd>,</kbd> | Cài đặt |
| <kbd>⌘</kbd><kbd>Q</kbd> | Thoát Zembil |
| <kbd>Esc</kbd> | Đóng bảng |

Khi bảng đóng, bàn phím quay về chỗ cũ. Phím bạn giữ để đóng bảng, như <kbd>Esc</kbd>, không lọt vào terminal phía sau.

## Menu cổ điển

Bấm chuột phải vào biểu tượng, hoặc giữ Control và bấm, để mở một menu đơn giản với cùng các lựa chọn:

- **Hiện bảng** hoặc **Ẩn bảng**, kèm phím phía sau, như "Hiện bảng (F1)"
- **Cài đặt…**
- **Tắt âm thanh** hoặc **Bật âm thanh**
- **Hiện tác nhân** (<kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd>)
- **Tham quan Zembil** và **Giới thiệu về Zembil**
- **Kiểm tra bản cập nhật…**
- **Thoát Zembil**

Các tab có tin, cũng là những tab tai thỏ hiển thị, được liệt kê ở trên cùng. Vấn đề với phím hoặc bản cập nhật đang chờ có dòng riêng.

![Menu cổ điển của biểu tượng Zembil: Hiện bảng (F1), Cài đặt…, Hiện tác nhân, Tham quan Zembil, Giới thiệu về Zembil và Thoát Zembil](/img/docs/vi/menu-classic.webp "Bấm chuột phải vào biểu tượng Zembil.")

## Mục tài khoản

Khi bạn bật Tài khoản Claude (Cài đặt → **Tài khoản Claude** → **Chuyển tài khoản**), một biểu tượng thứ hai xuất hiện cạnh biểu tượng của Zembil. Nó hiện mức dùng của tài khoản Claude mà Claude Code đang dùng, và bấm vào sẽ mở bảng tài khoản. Để ẩn nó, hãy tắt **Hiện trên thanh menu** trong cùng mục đó; dòng tài khoản trong bảng Zembil vẫn mở được bảng tài khoản. Mọi thứ về nó có trong [Tài khoản Claude](/docs/claude-accounts/).
