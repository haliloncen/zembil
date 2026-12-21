---
title: Chủ đề và giao diện
description: Chọn một trong 40 chủ đề, một phông chữ, và cách đặt tên cho các tab.
section: look
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/settings.md (Appearance); preview/Sources/SettingsKit/Model/ThemeCatalog.swift; preview/Sources/SettingsKit (Appearance section).
Pictures: settings-appearance (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): 40 themes, 28 dark and 12 light (ThemeCatalog + ThemeCatalog+More; dark = background luminance ≤ 0.4);
the closed gallery shows 8 dark and 4 light, a chosen theme from further down takes the last place of its group; default Wombat;
Palette.readable lifts colour 8 to 4:1 and the others to 3:1 (colour 0 stays); font list = installed fixed-pitch families, made once
when the settings are first opened (lazy settingsView); Size 11–20 pt (14), Line spacing 1.1–1.8 (1.4); tab titles SessionKit/TabTitle;
Background, Opacity, Corners and Text contrast are in the Panel section (PanelSection.swift): Blurred by default, Opacity 50–100 % (80 %),
Corners 14–34 pt (26), contrast warning below 7:1 (Contrast.comfortable); Reduce Transparency makes the sheet opaque (SheetView.effectiveMode).
-->

## Chọn chủ đề

Mở Cài đặt (<kbd>⌘</kbd><kbd>,</kbd>, bánh răng ở bên phải dải tab, hoặc **Cài đặt** trong bảng thanh menu của Zembil) và vào **Giao diện**. Mỗi chủ đề là một terminal nhỏ đang chạy thật; bấm vào một chủ đề và mọi tab đổi theo ngay. Wombat là chủ đề mặc định.

![Cài đặt → Giao diện: bộ sưu tập chủ đề, rồi đến phông chữ, cỡ chữ, giãn dòng và Tiêu đề tab](/img/docs/vi/settings-appearance.webp "Cài đặt → Giao diện")

Bộ sưu tập hiện trước mười hai chủ đề: tám chủ đề tối dưới **Tối** và bốn chủ đề sáng dưới **Sáng**. **Thêm chủ đề** hiện cả 40, **Ít chủ đề hơn** quay về mười hai. Nếu bạn chọn một chủ đề ở phía dưới, nó được giữ một chỗ trong mười hai chủ đề đó để bạn luôn thấy lựa chọn của mình.

| | Chủ đề |
|---|---|
| Tối, tám chủ đề đầu | Wombat, Grafit, Nord, Gruvbox Dark, Tokyo Night, Catppuccin Mocha, Rosé Pine, Dracula |
| Tối, trong Thêm chủ đề | One Dark, Monokai Pro, GitHub Dark, Solarized Dark, Night Owl, Kanagawa, Everforest, Ayu Dark, Catppuccin Macchiato, Catppuccin Frappé, Rosé Pine Moon, Tokyo Night Storm, Monokai, Ayu Mirage, Material Ocean, SynthWave ’84, Cobalt2, Snazzy, Nightfox, Vesper |
| Sáng, bốn chủ đề đầu | Gün, Kâğıt, Gruvbox Light, Buz |
| Sáng, trong Thêm chủ đề | Catppuccin Latte, GitHub Light, One Light, Solarized Light, Rosé Pine Dawn, Tokyo Night Day, Ayu Light, Everforest Light |

Grafit, Gün, Kâğıt và Buz là chủ đề riêng của Zembil; tên của chúng trong tiếng Thổ Nhĩ Kỳ nghĩa là than chì, ban ngày, giấy và băng. Các chủ đề khác giữ tên mà tác giả của chúng đặt.

## Sáng và tối

Chủ đề quyết định nhiều hơn màu của terminal. Với chủ đề sáng, cả bảng chuyển sang sáng: dải tab, menu của tab, bảng tác nhân và thẻ xem trước. Màu nhấn của các nút điều khiển là màu xanh lam riêng của chủ đề, nên nó cũng đổi theo chủ đề. Bảng thanh menu của Zembil là ngoại lệ: nó theo giao diện sáng hoặc tối của chính macOS, giống thanh menu. Cửa sổ Cài đặt cũng vậy: nó sáng hay tối theo cài đặt của macOS, và chỉ màu nhấn của các điều khiển là lấy từ chủ đề.

Các chương trình thường viết ghi chú phụ bằng một màu nhạt mà vài chủ đề khiến gần như không nhìn thấy. Zembil nâng những màu đó lên vừa đủ để bạn đọc được, và giữ phần còn lại của chủ đề đúng như tác giả đã vẽ.

## Phông chữ

Dưới **Văn bản**, các phông chữ lướt qua dưới một thấu kính bằng kính, mỗi phông được viết bằng chính nét chữ của nó. Kéo chúng, cuộn, dùng các phím mũi tên hoặc bấm vào một thẻ; phông chữ dừng lại trong thấu kính là phông bạn dùng. Danh sách gồm các phông chữ đơn cách (monospace) đã cài trên máy Mac. Zembil đọc danh sách này vào lần đầu bạn mở Cài đặt, nên phông chữ bạn cài sau sẽ xuất hiện sau khi bạn thoát Zembil rồi mở lại.

| Thanh trượt | Khoảng | Mặc định |
|---|---|---|
| **Cỡ** | 11 đến 20 pt | 14 pt |
| **Giãn dòng** | 1,1 đến 1,8 lần cỡ chữ | 1,4 |

Kéo thanh trượt, hoặc bấm vào con số của nó và nhập giá trị. Bấm hai lần vào thanh trượt để quay về giá trị mặc định.

## Tiêu đề tab

Dưới **Tiêu đề tab**, bạn chọn tên của tab khi bạn chưa tự đặt tên cho nó. Ví dụ bên phải chú thích cho thấy lựa chọn đó trên một tab đang chạy `claude`.

| Lựa chọn | Tab hiển thị |
|---|---|
| **Tự động** (mặc định) | Điều mà phiên của tác nhân nói đến, hoặc thứ khác đang chạy trong tab, theo tiêu đề riêng hoặc lệnh của nó; thư mục khi không có gì chạy |
| **Thư mục** | Tên thư mục |
| **Đường dẫn** | Đường dẫn thư mục, rút ngắn từ bên trái khi không đủ chỗ |
| **Chương trình** | Lệnh và thư mục, như `pnpm dev · web`; chỉ thư mục khi không có gì chạy |

Khi hai tab sắp có cùng tiêu đề, Zembil thêm một phần đường dẫn thư mục để phân biệt chúng. Tên bạn tự đặt cho tab luôn được ưu tiên: [Đổi tên tab](/docs/tabs/#đổi-tên-tab).

## Nền và độ đục

Mức màn hình nền hiện xuyên qua bảng không được đặt trong **Giao diện** mà trong Cài đặt → **Bảng**: **Nền** (**Kính**, **Nhòe** hoặc **Đục**) và **Độ đục**, với **Độ tương phản văn bản** ở bên dưới. Xem [Nền và độ đục](/docs/panel/#nền-và-độ-đục).

Chủ đề sáng trên màn hình nền tối, hoặc ngược lại, có thể làm chữ khó đọc khi bảng cho nhiều thứ xuyên qua. Khi đó **Độ tương phản văn bản** sẽ cảnh báo bạn.

> [!TIP]
> Nếu bạn bật Giảm độ trong suốt trong Cài đặt hệ thống → Trợ năng → Màn hình, bảng sẽ đục dù bạn chọn gì ở đó.
