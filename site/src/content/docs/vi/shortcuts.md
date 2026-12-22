---
title: Phím tắt bàn phím
description: Mọi phím Zembil biết, gom về một chỗ.
section: app
order: 4
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: preview/Sources/TerminalPreview/AppController.swift (handleShortcut); preview/Sources/TerminalPreview/AppController+Settings.swift; preview/Sources/SplitKit/SplitPreset.swift; docs/v2/smart.md; docs/v2/smartcard.md; docs/v2/zembilpanel.md; docs/v2/hotkey.md.
Checked against the code: handleShortcut (every panel key; digits, brackets and = by position; ⌘O and ⌘Y pass through to
SmartKit), once() (a held key does not repeat; with the settings open ⌘W only closes them), AppController+Tabs (close
rules, 4 s / 5 s second press, new tab after the current one), ChromeView.handleKey (what Esc closes, arrows in the tab
list and position menu), TabNameField (Return/Tab keep, Esc cancels), AppController+Menu (tab menu, close keys shown),
smart.md (⌘ gestures), smartcard.md (card and ⌘Y list keys), zembilpanel.md (menu bar panel keys), agents.md (dashboard
← → Home End), accounts.md (accounts panel keys). No main menu (accessory app): ⌘Q only in the menu bar panel.
-->

Các phím của Zembil hoạt động khi bảng đang thả xuống và nhận bàn phím. Những phím Zembil không dùng sẽ đi tiếp đến terminal và chương trình đang chạy trong đó, nên các phím terminal quen thuộc, như <kbd>⌘</kbd><kbd>C</kbd> và <kbd>⌘</kbd><kbd>V</kbd> để sao chép và dán, hoạt động đúng như bạn nghĩ.

Mở, đóng, chia khung và bố cục không lặp lại khi bạn giữ phím: giữ <kbd>⌘</kbd><kbd>T</kbd> chỉ mở một tab, không phải mười.

## Mọi nơi

| Phím | Tác dụng |
|---|---|
| <kbd>F1</kbd> | Hiện hoặc ẩn Zembil, từ bất kỳ ứng dụng nào. Đây là phím mặc định; bạn có thể đổi trong Cài đặt → **Phím tắt** ([Phím toàn cục](/docs/global-key/)). |

## Bảng

| Phím | Tác dụng |
|---|---|
| <kbd>⌘</kbd><kbd>,</kbd> | Mở cửa sổ Cài đặt, hoặc đưa nó lên trước |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd> | Mở [bảng tác nhân](/docs/agents-dashboard/) cạnh các khung của bạn, hoặc đóng nó |
| <kbd>Esc</kbd> | Đóng thứ Zembil đang mở ở trên cùng: một thẻ tài nguyên đã ghim, danh sách tab hoặc menu vị trí. Khi Zembil không mở gì, <kbd>Esc</kbd> đi đến terminal. |

## Tab

| Phím | Tác dụng |
|---|---|
| <kbd>⌘</kbd><kbd>T</kbd> | Tab mới, ngay sau tab hiện tại, trong thư mục của khung bạn đang ở |
| <kbd>⌘</kbd><kbd>W</kbd> | Đóng khung bạn đang ở; nếu là khung cuối, đóng cả tab. Trên bảng tác nhân, đóng bảng tác nhân |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Đóng các tab khác |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | Đóng các tab bên phải |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Đóng các tab bên trái |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Đóng tất cả tab |
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | Đi tới tab 1 đến 9 |
| <kbd>⌃</kbd><kbd>⇥</kbd> hoặc <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | Tab tiếp theo |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> hoặc <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | Tab trước đó |
| <kbd>↩</kbd> hoặc <kbd>⇥</kbd> | Khi đang đổi tên tab: giữ tên mới |
| <kbd>Esc</kbd> | Khi đang đổi tên tab: giữ tên cũ |

Nếu vẫn còn lệnh đang chạy trong thứ bạn đóng, Zembil hỏi trước và không đóng gì. Nhấn lại cùng tổ hợp phím trong vài giây để vẫn đóng. Khi bạn đóng tab cuối cùng, bảng thu lên và một tab mới chờ sẵn cho lần sau.

Trong cửa sổ Cài đặt, <kbd>⌘</kbd><kbd>W</kbd> hoặc <kbd>Esc</kbd> đóng cửa sổ, còn <kbd>⌘</kbd><kbd>1</kbd> đến <kbd>⌘</kbd><kbd>9</kbd> chọn một mục.

## Chia khung

| Phím | Tác dụng |
|---|---|
| <kbd>⌘</kbd><kbd>D</kbd> | Chia sang phải |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> | Chia xuống |
| <kbd>⌘</kbd><kbd>]</kbd> | Khung tiếp theo |
| <kbd>⌘</kbd><kbd>[</kbd> | Khung trước đó |
| <kbd>⌥</kbd><kbd>⌘</kbd> và một phím mũi tên | Đi tới khung ở phía đó |
| <kbd>⌃</kbd><kbd>⌘</kbd> và một phím mũi tên | Di chuyển cạnh của khung bạn đang ở |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> | Phóng to khung cho phủ kín tab, hoặc đưa các khung khác trở lại |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> | Cho mọi khung diện tích bằng nhau |
| <kbd>Esc</kbd> | Khi đang kéo đường phân cách: đưa mọi thứ về như cũ |

## Bố cục

| Phím | Bố cục |
|---|---|
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>1</kbd> | 2 cột |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>2</kbd> | 3 cột |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>3</kbd> | 4 góc |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>4</kbd> | 3 trên, 3 dưới |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>5</kbd> | Nửa trái, 2 bên phải |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>6</kbd> | Nửa trái, 3 bên phải |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>7</kbd> | Nửa trên, 2 bên dưới |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>8</kbd> | Nửa trên, 3 bên dưới |

Tìm hiểu thêm về khung và bố cục: [Chia khung và bố cục](/docs/splits/).

## Đường dẫn, liên kết và thẻ xem trước

Các phím này hoạt động khi **Đường dẫn và liên kết thông minh** đang bật trong Cài đặt → **Liên kết thông minh** (mặc định là bật). Khi không có <kbd>⌘</kbd>, mọi cú bấm và phím đi đến chương trình như thường. Xem thêm: [Đường dẫn và liên kết thông minh](/docs/smart-paths/) và [Thẻ xem trước](/docs/preview-card/).

| Phím | Tác dụng |
|---|---|
| Giữ <kbd>⌘</kbd> | Đánh dấu đường dẫn hoặc liên kết dưới con trỏ |
| Giữ <kbd>⌘</kbd> và bấm | Mở nó: liên kết web trong trình duyệt, ảnh hoặc PDF trong Xem trước, thư mục trong Finder, mọi tệp khác trong thẻ xem trước |
| Giữ <kbd>⌘</kbd> và bấm chuột phải | Menu của Zembil cho nó (Xem nhanh, Hiển thị trong Finder, Sao chép đường dẫn và nhiều mục khác) |
| Giữ <kbd>⌥</kbd><kbd>⌘</kbd> và bấm | Thẻ xem trước của thư mục, khi giữ ⌘ và bấm đang mở thư mục trong Finder |
| <kbd>⌘</kbd><kbd>O</kbd> | Mở tệp dưới con trỏ trong trình sửa của bạn, tại đúng dòng |
| <kbd>⌘</kbd><kbd>Y</kbd> | Liệt kê mọi đường dẫn và liên kết trên màn hình; nhấn lại để đóng danh sách |

Trong thẻ xem trước, sau khi bạn đã bấm vào trong thẻ:

| Phím | Tác dụng |
|---|---|
| <kbd>Space</kbd> hoặc <kbd>Esc</kbd> | Đóng thẻ (với video hay âm thanh, <kbd>Space</kbd> phát và tạm dừng) |
| <kbd>Space</kbd>, <kbd>←</kbd> <kbd>→</kbd>, <kbd>M</kbd> | Với video hay âm thanh: phát và tạm dừng, lùi hoặc tiến 5 giây, tắt tiếng |
| <kbd>↑</kbd> <kbd>↓</kbd>, <kbd>Page Up</kbd> <kbd>Page Down</kbd>, <kbd>Home</kbd> <kbd>End</kbd> | Cuộn |
| <kbd>⌘</kbd><kbd>F</kbd> | Tìm |
| <kbd>⌥</kbd><kbd>Z</kbd> | Ngắt dòng dài hoặc không |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Sao chép, chọn tất cả |
| <kbd>⌘</kbd><kbd>O</kbd> | Mở tệp trong trình sửa của bạn |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Hiển thị tệp trong Finder |
| <kbd>⌘</kbd><kbd>W</kbd> | Đóng thẻ (trước mọi thứ khác) |
| <kbd>⌘</kbd><kbd>S</kbd> | Lưu, khi đang sửa |
| <kbd>⌘</kbd><kbd>Z</kbd>, <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> | Hoàn tác, làm lại, khi đang sửa |
| <kbd>Esc</kbd> | Thôi sửa (Zembil hỏi trước nếu có gì chưa lưu) |

Cho đến khi bạn bấm vào trong thẻ, nó không nhận phím nào cả: <kbd>Space</kbd>, <kbd>Esc</kbd> và các chữ cái vẫn đi đến chương trình. Khi thẻ đã nhận phím, <kbd>↩</kbd> và các chữ cái sẽ đóng thẻ và đi tiếp đến chương trình.

Trong danh sách <kbd>⌘</kbd><kbd>Y</kbd>:

| Phím | Tác dụng |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Chọn một dòng |
| <kbd>Space</kbd> | Hiện hoặc ẩn bản xem trước của dòng đó |
| <kbd>↩</kbd> | Mở nó |
| <kbd>Esc</kbd> | Đóng danh sách |

## Menu và bảng

| Ở đâu | Phím |
|---|---|
| Danh sách tab (**Tất cả tab**, nút số lượng tab cạnh các tab khi không đủ chỗ cho tất cả) | <kbd>↑</kbd> <kbd>↓</kbd> để chọn, <kbd>↩</kbd> để đến đó, <kbd>Esc</kbd> để đóng |
| Menu vị trí (nút bên trái bánh răng) | <kbd>←</kbd> <kbd>→</kbd> để chọn, <kbd>↩</kbd> hoặc <kbd>Esc</kbd> để đóng |
| Bảng tác nhân, khi nó đã nhận bàn phím (bấm vào nó trước) | <kbd>←</kbd> <kbd>→</kbd> giữa các tab của nó, <kbd>Home</kbd> và <kbd>End</kbd> cho tab đầu và tab cuối |
| [Bảng thanh menu](/docs/menu-bar/) của Zembil | Phím mũi tên để di chuyển, <kbd>⇥</kbd> và <kbd>⇧</kbd><kbd>⇥</kbd> để đi qua mọi thứ, <kbd>↩</kbd> hoặc <kbd>Space</kbd> để chọn, <kbd>Esc</kbd> để đóng; <kbd>⌘</kbd><kbd>T</kbd> tab mới, <kbd>⌘</kbd><kbd>,</kbd> Cài đặt, <kbd>⌘</kbd><kbd>Q</kbd> thoát Zembil |
| Bảng [Tài khoản Claude](/docs/claude-accounts/) | <kbd>↑</kbd> <kbd>↓</kbd> giữa các tài khoản, <kbd>↩</kbd> hoặc <kbd>Space</kbd> để mở hoặc đóng một thẻ, <kbd>→</kbd> mở và <kbd>←</kbd> đóng thẻ, <kbd>⇥</kbd> qua các nút điều khiển, <kbd>Esc</kbd> để quay lại hoặc đóng |

Zembil không có menu ứng dụng. Để thoát, hãy dùng **Thoát** trong bảng thanh menu của nó (<kbd>⌘</kbd><kbd>Q</kbd> dùng được ở đó), hoặc chọn **Thoát Zembil** trong menu hiện ra khi bạn bấm chuột phải vào biểu tượng Zembil. Nếu vẫn còn lệnh đang chạy, Zembil hỏi trước.

## Bằng chuột

| Làm thế này | Điều xảy ra |
|---|---|
| Bấm hai lần vào một tab | Đổi tên tab |
| Bấm chuột phải vào một tab | Menu của tab, với các bố cục có sẵn ở cuối |
| Bấm nút giữa vào một tab | Đóng tab |
| Giữ <kbd>⌥</kbd> và bấm nút chia | Chia xuống thay vì sang phải |
| Bấm hai lần vào đường phân cách | Chia đều hàng hoặc cột của nó |
| Bấm hai lần vào tay nắm của khung | Phóng to khung |

## Bàn phím không phải tiếng Anh

Các phím số, phím ngoặc vuông và <kbd>=</kbd> hoạt động theo vị trí của chúng trên bàn phím, không theo ký tự chúng gõ ra, nên chúng dùng được trên mọi bố cục bàn phím. Trên bàn phím Q tiếng Thổ Nhĩ Kỳ, <kbd>]</kbd> và <kbd>[</kbd> là phím <kbd>Ü</kbd> và <kbd>Ğ</kbd>: <kbd>⌘</kbd><kbd>Ü</kbd> là khung tiếp theo và <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Ü</kbd> là tab tiếp theo.

Chữ cái hoạt động theo ký tự chúng gõ ra: <kbd>⌘</kbd><kbd>T</kbd> là phím gõ ra chữ T trên bố cục của bạn.

Cài đặt → **Phím tắt** liệt kê các phím chính, với phím ngoặc vuông và <kbd>=</kbd> đúng như trên bàn phím của bạn.
