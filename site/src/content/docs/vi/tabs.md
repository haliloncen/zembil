---
title: Tab
description: Mở, di chuyển, đổi tên và đóng tab, và xem thứ gì đang chạy trong từng tab.
section: terminal
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tabs.md; docs/v2/resources.md; docs/v2/tools.md; preview/Sources/PanelKit (tab strip); preview/Sources/ResourceKit; preview/Sources/TerminalPreview/AppController.swift (handleShortcut).
Pictures: tabs-strip, resources-card (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): newTab opens in the focused shell's folder (OSC 7) or home, right after the current tab (AppController+Tabs);
⌘1–⌘9 select tab 1–9; ⌃⇥/⇧⌘] and ⌃⇧⇥/⇧⌘[ wrap around; the tab menu (AppController+Menu); a ring only for OSC 9;4 progress or an agent's
"working" report, ✓/✕ only for commands that ran at least the notch's Minimum time while the tab was not seen (SessionKit/TabActivity);
close asks again for running commands (4 s for ⌘W and clicks, 5 s for key groups, 10 s for menu items); resource gauge rules and the
heavy gate (ResourceKit/ResourceUse.swift HeavyGate: 0.9 core or 4 GB for 10 s, below 0.7 core and 3.2 GB for 5 s); looks every 5 s while
the panel shows, every second with the card open, none while hidden.
-->

## Mở tab

Nhấn <kbd>⌘</kbd><kbd>T</kbd>, hoặc bấm **+** bên cạnh các tab. **Tab mới** cũng có trong menu chuột phải của tab và trong bảng thanh menu của Zembil, mục này cũng hiện Zembil ra.

Tab mới mở ngay sau tab bạn đang ở, trong cùng thư mục với shell của tab đó. Khi Zembil không biết thư mục đó, tab bắt đầu ở thư mục người dùng của bạn.

![Một dải tab có sáu tab, mỗi tab có một ký hiệu nhỏ cho thứ đang chạy trong nó, như một tác nhân, một trình soạn thảo, hay một vòng xoay cho lượt chạy kiểm thử](/img/docs/tabs-strip.webp "Mỗi tab cho biết thứ đang chạy trong nó.")

## Di chuyển giữa các tab

| Phím | Tab |
|---|---|
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | Tab thứ nhất đến tab thứ chín |
| <kbd>⌃</kbd><kbd>⇥</kbd> hoặc <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | Tab tiếp theo |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> hoặc <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | Tab trước đó |

Tiếp theo và trước đó đi vòng: sau tab cuối là tab đầu.

Các tab hẹp dần khi bạn mở thêm. Khi chúng sắp quá hẹp, dải tab sẽ cuộn thay vào đó. Cuộn nó bằng con lăn chuột hoặc trackpad; hai mép mờ dần ở nơi còn tab khác. Một nút ghi số lượng tab xuất hiện: nó mở **Tất cả tab**, danh sách mọi tab được nhóm theo việc chúng đang làm (**Đang chờ bạn**, **Đang chạy**, **Xong** và **Khác**). Nút có thêm dấu hiệu khi một tab bạn không nhìn thấy đang chờ bạn hoặc bị lỗi.

Bảng thanh menu của Zembil cũng liệt kê các tab của bạn. Bấm vào một tab để hiện Zembil ở tab đó.

## Sắp xếp lại và kéo ra

Kéo một tab dọc theo dải để di chuyển nó; các tab khác trượt sang bên. Nhấn <kbd>Esc</kbd> trong lúc kéo để đặt nó về chỗ cũ.

Kéo một tab xuống ra khỏi dải và nó trở thành một mảnh nhỏ đi theo con trỏ. Thả nó lên terminal để ghép với tab đang hiện thành một khung chia: [Chia khung và bố cục](/docs/splits/). Tab duy nhất thì không kéo ra được.

## Đổi tên tab

Bấm hai lần vào tiêu đề của tab, hoặc bấm chuột phải vào tab và chọn **Đổi tên…**. Nhập tên và nhấn <kbd>Return</kbd>; <kbd>Tab</kbd> hoặc bấm vào chỗ khác cũng giữ tên lại. <kbd>Esc</kbd> giữ nguyên tiêu đề cũ.

Tên được giữ cho đến khi bạn đóng tab, và tai thỏ, danh sách **Tất cả tab** cùng bảng thanh menu cũng dùng tên đó. Để quay về tiêu đề tự động, hãy xóa tên, hoặc chọn **Trở về tên tự động** trong menu của tab.

Tiêu đề tự động hiện gì (chương trình, thư mục, đường dẫn) là do bạn chọn: [Tiêu đề tab](/docs/themes/#tiêu-đề-tab).

## Tab cho biết gì

Bên trái mỗi tab có một ký hiệu nhỏ:

- **Ký hiệu của công cụ** khi một công cụ Zembil biết đang chạy trong tab: Claude Code, Codex, npm, cargo, docker, kubectl, ssh, git, vim và nhiều công cụ khác. Xem [Claude Code và các tác nhân khác](/docs/ai-agents/).
- **Một vòng tròn** khi một chương trình báo tiến độ (vòng tròn đầy dần) hoặc một tác nhân như Claude Code đang làm việc (vòng tròn xoay).
- **Một dấu hỏi** khi một chương trình đang chờ bạn, ví dụ một tác nhân đang xin phê duyệt. Chữ "chờ" hiện ở bên phải tab.
- **Một dấu tích** hoặc **một dấu chéo** khi lượt của một tác nhân hoặc một lệnh kết thúc tốt đẹp hoặc bị lỗi trong lúc bạn không xem tab đó. Một lệnh chỉ được tính nếu nó chạy ít nhất bằng **Thời gian tối thiểu** (Cài đặt → **Tai thỏ**, 10 giây nếu bạn không đổi). Ký hiệu biến mất khi bạn mở tab.

Một chấm ở bên phải nghĩa là một chương trình đã rung chuông hoặc gửi thông báo trong lúc bạn không xem tab đó. Tab có chia khung hiện một ký hiệu khung nhỏ cạnh tiêu đề, và các ký hiệu của tab phản ánh khung cấp bách nhất: khung đang chờ bạn đứng đầu, rồi đến khung bị lỗi, rồi đến khung đang làm việc.

Đặt con trỏ lên một tab để xem toàn bộ tiêu đề, thư mục và lệnh đang chạy trong đó. Khi có tác nhân chạy trong tab, dòng đầu tiên cũng nêu tên tác nhân.

## Tài nguyên

Một mặt đồng hồ nhỏ trên tab cho biết các chương trình của tab đang làm việc vất vả đến đâu. Đặt con trỏ lên mặt đồng hồ, hoặc bấm chuột phải vào tab và chọn **Tài nguyên…**, một thẻ sẽ mở ra với:

- CPU trong phút vừa qua dưới dạng một đường, và mức hiện tại bằng một con số lớn (**Rảnh** khi không có gì làm việc);
- bộ nhớ, đúng con số mà Giám sát hoạt động hiển thị;
- GPU, khi tab có dùng;
- số tiến trình, lệnh đang chạy và chạy từ khi nào, và các tiến trình dùng nhiều nhất;
- mỗi khung một dòng, khi tab có chia khung.

![Thẻ tài nguyên của một tab: CPU trong phút vừa qua, bộ nhớ, các tiến trình và tiến trình bận nhất](/img/docs/vi/resources-card.webp "Tài nguyên…")

Thẻ đóng lại khi con trỏ rời khỏi nó. Bấm vào mặt đồng hồ để giữ thẻ mở; bấm ra ngoài, bấm lại vào mặt đồng hồ hoặc nhấn <kbd>Esc</kbd> để đóng.

Mặt đồng hồ thường hiện ở tab bạn đang ở và tab dưới con trỏ. Tab nào có chương trình dùng khoảng trọn một nhân CPU, hoặc hơn 4 GB bộ nhớ, trong 10 giây sẽ có mặt đồng hồ màu hổ phách, dù nằm ở đâu trên dải. Nó chuyển lại màu xám khi mức dùng ở dưới 0,7 nhân và 3,2 GB trong 5 giây. Trên tab hẹp, mặt đồng hồ chỉ hiện khi có màu hổ phách, còn trên tab rất hẹp thì không hiện; khi đó hãy mở thẻ từ menu của tab.

Zembil chỉ đo khi bạn nhìn thấy bảng: cứ 5 giây một lần, và mỗi giây khi có thẻ đang mở. Các tiến trình chạy với quyền quản trị (`sudo`) không đo được; thẻ cho biết có bao nhiêu tiến trình như vậy. Thẻ không có nút dừng tiến trình.

## Đóng tab

| Phím | Đóng gì |
|---|---|
| <kbd>⌘</kbd><kbd>W</kbd> | Khung bạn đang ở; nếu là khung cuối, đóng cả tab |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Mọi tab khác |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | Các tab bên phải |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Các tab bên trái |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Tất cả tab |

Bạn cũng có thể bấm dấu **✕** hiện trên tab dưới con trỏ, bấm vào tab bằng nút giữa của chuột, hoặc dùng menu chuột phải của tab: **Đóng tab**, **Đóng các tab khác**, **Đóng các tab bên phải**, **Đóng các tab bên trái** và **Đóng tất cả tab**.

Nếu vẫn còn lệnh đang chạy trong thứ bạn định đóng, chưa có gì đóng cả. Một ghi chú ngắn nêu tên lệnh, ví dụ "“npm run dev” đang chạy. Để đóng, hãy nhấn lại ⌘W." Làm lại thao tác đó trong vài giây để vẫn đóng.

Khi bạn đóng tab cuối cùng, bảng thu lên, và một tab mới chờ sẵn cho lần sau.
