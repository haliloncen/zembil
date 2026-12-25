---
title: Bảng
description: Bảng thả xuống ở đâu, lớn cỡ nào và cách di chuyển, đổi kích thước bảng.
section: terminal
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2.md (panel); preview/Sources/PanelKit; preview/Sources/SettingsKit (Panel section).
Pictures: settings-panel (how to make them: site/PICTURES.md).
-->

Bảng là cửa sổ của Zembil: một tấm kính thả ra từ đỉnh màn hình, bên trong là các tab của bạn. Nó nổi trên các cửa sổ khác, ở mọi Space, kể cả trên ứng dụng đang toàn màn hình.

## Hiện và ẩn

- Nhấn <kbd>F1</kbd> trong bất kỳ ứng dụng nào. Nhấn lại để ẩn bảng. Để dùng phím khác, xem [Phím toàn cục](/docs/global-key/).
- Hoặc bấm vào mục của Zembil trên thanh menu rồi bấm **Hiện Zembil** (**Ẩn Zembil** khi bảng đang thả xuống). Bấm chuột phải vào mục đó sẽ mở menu cổ điển, có **Hiện bảng** và **Ẩn bảng**.

Bảng ở lại cho đến khi bạn ẩn nó. Bấm vào ứng dụng khác không làm bảng ẩn đi, và một cú bấm bên cạnh bảng sẽ đến cửa sổ bên dưới.

Nếu bạn muốn bảng tránh đi khi bạn chuyển sang làm việc khác, hãy mở Cài đặt → **Bảng** và chọn bảng sẽ làm gì **Khi chuyển sang ứng dụng khác**:

- **Giữ mở** (ban đầu): bảng ở nguyên chỗ của nó.
- **Để lộ một cạnh**: bảng trượt sang mép bên của màn hình và để lại một dải hẹp ở đó. Bấm vào dải này hoặc nhấn <kbd>F1</kbd>, bảng sẽ trở lại đúng như bạn đã để, sẵn sàng cho bạn gõ. Trên dải này không thể đọc được bất kỳ nội dung nào trong terminal của bạn. Trên ứng dụng đang toàn màn hình thì không có dải nào ở lại.
- **Ẩn**: bảng biến mất hoàn toàn, và <kbd>F1</kbd> đưa bảng trở lại đúng như bạn đã để.

Spotlight, hộp hỏi mật khẩu và các cửa sổ của chính Zembil không làm bảng tránh đi, và bạn vẫn có thể kéo tệp từ ứng dụng khác vào bảng. Khi bạn tự ẩn bảng, không có dải nào ở lại.

Hiện bảng không làm Zembil thành ứng dụng đang hoạt động. Bảng nhận bàn phím, nhưng ứng dụng bạn đang làm việc vẫn ở phía trước và giữ thanh menu của nó.

Nếu bạn đóng tab cuối cùng, bảng biến mất theo. Một tab mới sẽ chờ sẵn vào lần tới bảng thả xuống.

## Màn hình nào

Bảng thả xuống trên màn hình có con trỏ. Để chuyển bảng sang màn hình khác, hãy ẩn bảng, đưa con trỏ sang đó và nhấn lại <kbd>F1</kbd>.

Kích thước được lưu theo tỉ lệ của màn hình, nên cùng một cài đặt vừa với cả màn hình laptop lẫn màn hình lớn.

## Trên, Giữa hoặc Toàn bộ

Bảng có ba vị trí. Mỗi vị trí nhớ kích thước riêng của nó.

| Vị trí | Nằm ở đâu | Kích thước ban đầu |
|---|---|---|
| **Trên** | Treo dưới thanh menu | Hết chiều rộng, khoảng hai phần ba chiều cao |
| **Giữa** | Ở giữa màn hình | 72% chiều rộng, 70% chiều cao |
| **Toàn bộ** | Phủ kín màn hình dưới thanh menu | Toàn bộ |

Để chuyển, bấm nút vị trí trên thanh trên cùng của bảng (gợi ý của nó là **Vị trí và kích thước**). Ba màn hình nhỏ hiện ra: bấm vào một cái, hoặc di chuyển giữa chúng bằng <kbd>←</kbd> và <kbd>→</kbd>. <kbd>Return</kbd> hoặc <kbd>Esc</kbd> đóng chúng lại. Bảng lướt đến chỗ mới.

Bạn cũng có thể chọn vị trí trong Cài đặt → **Bảng**.

## Di chuyển và đổi kích thước bằng tay

Bảng có thể nằm ở bất kỳ đâu trên màn hình, với bất kỳ kích thước nào. Hãy di chuyển bảng hoặc kéo một cạnh, và nó sẽ giữ nguyên như lúc bạn buông tay, kể cả sau khi bạn ẩn bảng hoặc thoát Zembil. Để quay lại, chọn **Trên**, **Giữa** hoặc **Toàn bộ**: các vị trí này luôn đưa bảng về đúng chỗ và kích thước của chúng, dù bạn đã chỉnh gì bằng tay.

- **Di chuyển**: kéo phần trống của thanh trên cùng, bên cạnh các tab hoặc ngay bên dưới chúng. Ở giữa màn hình, bảng khẽ bắt dính lại, nhờ vậy dễ căn giữa. Bảng rộng bằng màn hình chỉ di chuyển lên xuống được, còn **Toàn bộ** thì không có chỗ để di chuyển: hãy thu nhỏ bảng trước.
- **Đổi kích thước**: kéo bất kỳ cạnh hoặc góc nào. Một giọt kính nhỏ cho biết chỗ bạn có thể nắm. Bên bạn kéo sẽ di chuyển, bên đối diện đứng yên. Giữ <kbd>⌥</kbd> để di chuyển cả hai bên cùng lúc.
- Chiều cao thay đổi theo từng dòng chữ trọn vẹn, nên không có dòng nào bị cắt đôi. Trong lúc bạn đổi kích thước, một ô số cho biết vừa được bao nhiêu cột và dòng.
- Bảng nhỏ nhất là 28% màn hình theo mỗi chiều, và không bao giờ ít hơn 40 cột × 6 dòng. Lớn nhất là toàn bộ màn hình dưới thanh menu, trừ phần của Dock nếu Dock luôn hiển thị.
- Bấm hai lần vào cạnh trên hoặc cạnh dưới để chuyển sang **Toàn bộ**. Bấm hai lần lần nữa để đưa bảng trở lại như trước.

## Cài đặt → Bảng

Nhấn <kbd>⌘</kbd><kbd>,</kbd> và chọn **Bảng**. Mọi thứ thay đổi ngay trước mắt bạn.

![Mục Bảng trong Cài đặt: một màn hình thu nhỏ có bảng trên đó, lựa chọn Trên, Giữa và Toàn bộ, các thanh trượt Chiều rộng, Chiều cao và Góc, ba kiểu nền và thanh trượt Độ đục](/img/docs/vi/settings-panel.webp "Cài đặt → Bảng")

- **Vị trí và kích thước** là bản thu nhỏ màn hình của bạn với bảng trên đó. Cạnh chú thích, bạn thấy vừa được bao nhiêu cột và dòng. Kéo bảng thu nhỏ để di chuyển bảng thật, hoặc kéo các cạnh và góc của bảng thu nhỏ để đổi kích thước.
- **Vị trí** đưa bảng về **Trên**, **Giữa** hoặc **Toàn bộ**. Không vị trí nào được chọn khi bảng đang nằm ở chỗ bạn tự đặt bằng tay.
- **Chiều rộng** và **Chiều cao** cho biết kích thước tính bằng point trên màn hình này. Chúng cũng thay đổi kích thước của vị trí đang chọn. Chúng hơi hút về nửa kích thước, toàn bộ kích thước và kích thước ban đầu của vị trí.
- **Góc** đặt độ bo tròn của các góc bảng, từ 14 đến 34 pt (ban đầu là 26).
- **Khi chuyển sang ứng dụng khác** (ban đầu là **Giữ mở**): xem [Hiện và ẩn](#hiện-và-ẩn) ở trên.

> [!TIP]
> Bấm hai lần vào thanh trượt để đưa nó về giá trị ban đầu. Bấm vào con số bên cạnh để nhập giá trị.

## Nền và độ đục

**Nền** quyết định những gì hiện xuyên qua bảng:

- **Kính**: kính trong. Màn hình nền hiện xuyên qua.
- **Nhòe** (mặc định): màn hình nền hiện xuyên qua, bị làm nhòe.
- **Đục**: màu riêng của chủ đề. Không có gì hiện xuyên qua.

**Độ đục** đặt mức nền của chủ đề phủ lên lớp kính hay lớp nhòe, từ 50% đến 100% (ban đầu là 80%). Giá trị thấp hơn cho màn hình nền lộ ra nhiều hơn. Với **Đục** thì không có gì để chỉnh, nên thanh trượt biến mất.

**Độ tương phản văn bản** cho biết chữ dễ đọc đến đâu khi phía sau là màn hình nền khó nhất: màu trắng sau chủ đề tối, màu đen sau chủ đề sáng. Dưới 7:1, nó có biểu tượng cảnh báo. Hãy tăng **Độ đục** hoặc chọn **Đục** để chữ dễ đọc hơn.

Chủ đề, phông chữ và cỡ chữ nằm trong Cài đặt → **Giao diện**: xem [Chủ đề và giao diện](/docs/themes/).
