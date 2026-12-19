---
title: Chia khung và bố cục
description: Chia một tab thành nhiều khung, di chuyển giữa chúng và chọn một bố cục có sẵn.
section: terminal
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/split.md; preview/Sources/SplitKit; preview/Sources/SplitKit/SplitPreset.swift; preview/Sources/split-demo.
Pictures: split-layout (how to make them: site/PICTURES.md).
Checked against the code: AppController.handleShortcut (keys by position for ] [ =), AppController+Tabs (split/addPane in the
focused shell's folder, beep without room, closePane, mayClose 4 s, arrange, tab and pane drops, pane to the tab row),
AppController+Menu (Layout at the foot of the tab menu, ⌥⌘1-8 in order), ChromeView (split button, ⌥ turns it to Split Down),
SplitKitStrings (drop labels, preset names), split.md (20 × 4 minimum, 26 pt edge, magnet and ⌘, Esc puts back, double-click
divider, zoom map, handle and close mark, quiet bar).
-->

Một tab có thể chứa nhiều terminal nằm cạnh nhau hoặc chồng lên nhau. Mỗi terminal là một **khung**. Khung mới bắt đầu trong thư mục của khung bạn đang ở.

![Một tab được chia thành ba khung: một bên trái, hai khung xếp chồng bên phải](/img/docs/split-layout.webp "Ba khung trong một tab.")

## Chia

- <kbd>⌘</kbd><kbd>D</kbd> chia khung bạn đang ở sang phải.
- <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> chia nó xuống dưới.
- Nút chia ở góc trên bên phải của bảng cũng làm điều tương tự. Bấm để chia sang phải; giữ <kbd>⌥</kbd> và nó chuyển thành **Chia xuống**.
- Kéo một tab lên terminal để ghép nó vào tab đang hiện, kèm mọi khung của nó. Xem [Kéo và thả](#kéo-và-thả) bên dưới.

Mỗi khung luôn có ít nhất 20 cột và 4 dòng. Khi không còn chỗ cho khung mới, Zembil phát tiếng bíp và không có gì thay đổi. Hãy làm bảng lớn hơn, hoặc đóng bớt một khung trước.

## Di chuyển giữa các khung

| Phím | Tác dụng |
|---|---|
| <kbd>⌘</kbd><kbd>]</kbd> | Khung tiếp theo |
| <kbd>⌘</kbd><kbd>[</kbd> | Khung trước đó |
| <kbd>⌥</kbd><kbd>⌘</kbd> và một phím mũi tên | Khung ở phía đó |

Bạn cũng có thể bấm vào một khung. Khung đang nhận bàn phím có một thanh nhạt ở giữa phía trên.

> [!NOTE]
> Các phím ngoặc vuông hoạt động theo vị trí của chúng trên bàn phím, không theo ký tự chúng gõ ra. Trên bàn phím Q tiếng Thổ Nhĩ Kỳ, đó là <kbd>Ü</kbd> và <kbd>Ğ</kbd>, nên <kbd>⌘</kbd><kbd>Ü</kbd> là khung tiếp theo. Cài đặt → **Phím tắt** hiển thị các phím này đúng như trên bàn phím của bạn.

## Đổi kích thước khung

- Kéo đường phân cách giữa hai khung. Nó hơi hút về điểm giữa và về các đường phân cách khác thẳng hàng với nó; giữ <kbd>⌘</kbd> trong lúc kéo để tắt việc này. Nhấn <kbd>Esc</kbd> trong lúc kéo để đưa mọi thứ về như cũ.
- <kbd>⌃</kbd><kbd>⌘</kbd> và một phím mũi tên di chuyển cạnh của khung bạn đang ở.
- Bấm hai lần vào một đường phân cách để chia đều hàng hoặc cột của nó.
- <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> cho mọi khung trong tab diện tích bằng nhau.

Khi một khung đạt kích thước nhỏ nhất, nó đẩy khung kế tiếp đi theo, và chúng trở lại khi bạn kéo ngược chiều.

## Phóng to một khung

<kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> cho khung bạn đang ở phủ kín cả tab. Nhấn lại để đưa các khung khác trở lại. Khi một khung đang phóng to, một bản đồ nhỏ của bố cục hiện ở góc trên bên phải khi bạn di chuyển con trỏ; bấm vào nó để quay lại.

Bạn cũng có thể bấm hai lần vào tay nắm của khung (xem bên dưới).

## Tay nắm và dấu đóng

Đưa con trỏ lên giữa phía trên của một khung và một tay nắm nhỏ xuất hiện, bên trái nó là một dấu đóng. Tab chỉ có một khung thì không có cả hai.

- Bấm dấu đóng để đóng khung đó.
- Kéo tay nắm để di chuyển khung.
- Bấm hai lần vào tay nắm để phóng to khung.

<kbd>⌘</kbd><kbd>W</kbd> đóng khung bạn đang ở. Khi đó là khung cuối cùng, tab đóng theo. Nếu vẫn còn lệnh đang chạy ở đó, Zembil hỏi trước: nhấn lại <kbd>⌘</kbd><kbd>W</kbd> (hoặc bấm lại dấu đóng) trong vài giây để vẫn đóng.

## Kéo và thả

Trong lúc bạn kéo, một tấm kính cho biết khung hoặc tab sẽ đến đâu, và nhãn của nó nói điều gì sẽ xảy ra.

**Kéo một tab** lên terminal:

- Lên một nửa của một khung: **Chia sang trái**, **Chia sang phải**, **Chia lên** hoặc **Chia xuống**.
- Dọc theo mép ngoài của cả bố cục: **Chia ở trái cùng**, **Chia ở phải cùng**, **Chia ở trên cùng** hoặc **Chia ở dưới cùng**.

Tab bạn thả xuống ghép vào tab đang hiện cùng với các khung của nó. Khi bạn nhấc chính tab đang hiện lên, bảng hiện tab bạn dùng trước đó, để bạn có thể thả lên tab đó. Nếu bạn kéo tab duy nhất lên chính nó, tab ở nguyên, và một shell mới mở ra ở chỗ bạn thả.

**Kéo một khung** bằng tay nắm của nó:

- Lên một nửa của khung khác: **Chuyển sang trái**, **Chuyển sang phải**, **Chuyển lên trên** hoặc **Chuyển xuống dưới**.
- Dọc theo mép ngoài: **Chuyển sang trái cùng**, **Chuyển sang phải cùng**, **Chuyển lên trên cùng** hoặc **Chuyển xuống dưới cùng**.
- Lên giữa một khung khác: **Đổi chỗ**.
- Lên hàng tab: khung trở thành một tab riêng. Khung cuối cùng của một tab không thể rời tab theo cách này.

Những thao tác di chuyển không thay đổi gì, và những lần chia không đủ chỗ, sẽ không được đưa ra. Thả ở bất kỳ chỗ nào khác và khung hoặc tab bay về chỗ cũ.

## Bố cục có sẵn

Tám bố cục sắp xếp tab đang hiện thành một hình dạng cố định chỉ trong một bước:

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

Bạn cũng có thể bấm chuột phải vào một tab: các hình **Bố cục** nằm ở cuối menu của nó. Trỏ vào một hình để xem tên và phím của nó. Những bố cục không đủ chỗ trong bảng bị làm mờ, và phím của chúng chỉ phát tiếng bíp.

Các khung của bạn lần lượt lấp vào các vị trí của bố cục, và vị trí trống nhận shell mới. Nếu bạn có nhiều khung hơn số vị trí, vị trí cuối cùng được chia cho các khung còn lại. Bố cục chỉ là điểm khởi đầu: sau đó bạn có thể kéo, chia và đóng như thường.

Trong lúc bạn kéo một tab hoặc một khung, một kệ **Bố cục có sẵn** xuất hiện. Thả lên một vị trí của nó để sắp xếp tab theo bố cục đó, với thứ bạn đang kéo nằm ở vị trí đó.

## Liên quan

- [Tab](/docs/tabs/)
- [Phím tắt bàn phím](/docs/shortcuts/)
- [Bảng tác nhân](/docs/agents-dashboard/) mở thành một khung riêng bên cạnh các shell của bạn.
