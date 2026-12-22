---
title: Tai thỏ và các linh vật
description: Đảo trên tai thỏ cho bạn biết gì, và các linh vật sống ở đó.
section: look
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/mascot.md; docs/v2/capsule.md; docs/v2/busy.md; docs/v2/bat.md; docs/v2/flame.md; docs/v2/zembil.md; docs/v2/play.md; docs/v2/stroll.md; preview/Sources/NotchKit; preview/Sources/SettingsKit (Notch section).
Pictures: mascot-cast, island-tools, capsules, mascot-menu, settings-notch (how to make them: site/PICTURES.md).
Checked against the code: NotchSection.swift (rows and order), SettingsModel (defaults: status on, hover on, capsule on,
minimum 10 s in 0-60, stays open 5 s in 0-15 with 0 = Off, place Below, motion Normal), Settings.swift (mascot defaults to
the bat), MascotKind.offered/title, MascotPerch.canHangBelow (bat only), NotchIsland (isPanelOpen draws nothing,
showsStatus off keeps only the mascot, minimumSeconds, cardSeconds, answersEnabled = false so no Yes/No), NotchKitStrings
(Open Tab, Take a Stroll, Play), AppController.setUpIsland (.open(nil) toggles the panel), stroll.md (Playful 4-10 min,
Normal 20-40 min, Calm never on its own; none with Reduce Motion or Low Power Mode), play.md (menu rows only when they
would work, none with Reduce Motion, closes after 8 s), capsule.md (810 pt rule, compact form, full screen).
-->

## Đảo

Zembil biến tai thỏ của máy Mac thành một màn hình trạng thái nhỏ, gọi là **đảo**. Khi bảng đang ẩn, đảo cho biết các tab của bạn đang làm gì:

- **Đang chạy**: một vòng tròn xoay cạnh tai thỏ. Khi chương trình báo tiến độ, vòng tròn đầy dần thay vì xoay và đảo hiện phần trăm.
- **Đang chờ**: một dấu hỏi màu cam. Một tác nhân như Claude Code cần bạn phê duyệt, hoặc đang chờ câu trả lời của bạn.
- **Xong**: một dấu tích xanh lá khi một lệnh hoặc một tác nhân kết thúc.
- **Lỗi**: một dấu chéo đỏ khi nó kết thúc với lỗi.

Khi một lệnh kết thúc, bị lỗi hoặc hỏi điều gì đó, một thẻ nhỏ mở ra dưới tai thỏ trong vài giây và cho biết chuyện gì đã xảy ra. Sau đó nó thu lại thành ký hiệu cho đến khi bạn xem kết quả.

![Đảo ở các dạng: một ký hiệu nhỏ đang làm việc, một thẻ xin phê duyệt, một thẻ báo kiểm thử đạt, danh sách ba tab đang chạy, và các trạng thái tương tự trong viên nang trên thanh menu](/img/docs/vi/island-tools.webp "Đảo, các thẻ và danh sách của nó")

Khi bảng đang thả xuống, đảo không hiện gì: các tab trong bảng đã cho biết cùng tin tức đó.

## Bấm và di chuột

- **Bấm vào đảo** và bảng thả xuống; bấm lại khi bảng đang thả xuống và bảng thu lên, y như phím toàn cục. Khi đảo có tin, cú bấm mở bảng ở đúng tab đó.
- **Bấm vào một thẻ** hoặc nút **Mở tab** trên thẻ để đi thẳng đến tab và khung đó.
- **Đặt con trỏ lên đảo** để xem danh sách mọi thứ đang chạy, kèm thời gian mỗi thứ đã chạy hoặc tiến độ của nó. Bấm vào một dòng để đến tab của nó.

Khi [Tài khoản Claude](/docs/claude-accounts/) đang bật, một dòng ở cuối danh sách hiện tài khoản đang dùng và mức dùng của nó. Bấm vào để mở menu tài khoản.

> [!NOTE]
> Đảo không bao giờ trả lời câu hỏi của tác nhân thay bạn. Thẻ của tác nhân đang chờ chỉ đưa bạn đến tab của nó, nơi bạn tự trả lời.

## Khi không có tai thỏ

Trên màn hình không có tai thỏ, Zembil đặt một **viên nang** nhỏ bằng kính ở giữa thanh menu. Nó hiện linh vật, thứ đang chạy (ví dụ "Claude Code" hoặc lệnh), chủ đề của tác nhân hoặc thư mục khi đủ chỗ, và thời gian đã chạy hoặc phần trăm. Các thẻ và danh sách mọc ra từ viên nang y như từ tai thỏ.

![Một viên nang trên thanh menu: chú dơi, pnpm test đang chạy trong thư mục web được 42 phút, và vòng tròn xoay](/img/docs/capsules.webp "Viên nang trên màn hình không có tai thỏ")

Viên nang ở gần giữa để không che các menu của ứng dụng phía trước. Trên màn hình hẹp hơn, nó giữ dạng gọn: chỉ linh vật và ký hiệu. Khi không có gì để báo, nó đóng lại; trên máy Mac không có tai thỏ nào, một viên nang nhỏ vẫn ở lại làm nhà cho linh vật. Nếu không muốn có nó, hãy tắt **Hiện trên thanh menu khi không có tai thỏ** trong Cài đặt → **Tai thỏ**.

Khi một ứng dụng toàn màn hình ẩn thanh menu, việc đang chạy không hiện gì ở đó; câu hỏi và kết quả vẫn đến dưới dạng một thẻ riêng.

Khi có nhiều màn hình, linh vật sống trên màn hình có tai thỏ. Viên nang trên các màn hình khác có một bản sao trầm lặng hơn của nó khi có gì đó để báo.

## Các linh vật

Một sinh vật nhỏ sống cạnh tai thỏ, kể cả khi không có gì xảy ra. Chọn một con trong Cài đặt → **Tai thỏ** → **Linh vật**:

- **Dơi**: linh vật của biểu tượng ứng dụng, và là mặc định. Nó treo mình ở mép tai thỏ, quấn trong đôi cánh.
- **Tekir**: một chú mèo mướp xám nằm trong tai thỏ, chân và đuôi thò qua mép.
- **Alev**: một ngọn lửa nhỏ biết sống, càng nhiều việc càng cháy cao.
- **Zembil**: chiếc giỏ đan mà ứng dụng được đặt tên theo, được thả xuống bằng sợi dây, đôi mắt ló qua miệng giỏ.
- **Không có**: không có linh vật. Đảo vẫn hiện ký hiệu và thẻ.

![Dơi (dưới và cạnh tai thỏ), Tekir, Alev và Zembil ở mỗi tâm trạng: rảnh, lơ mơ, đang ngủ, bận, đang chờ, xong và lỗi](/img/docs/mascot-cast.webp "Dơi, Tekir, Alev và Zembil")

Mỗi con báo tin của đảo theo cách riêng, nhưng các dấu hiệu là chung, nên ai ở đó bạn cũng đọc được tâm trạng:

| Tâm trạng | Dấu hiệu | Dơi | Tekir | Alev | Zembil |
|---|---|---|---|---|---|
| Rảnh | bình thản, nhỏ | quấn cánh, mắt lim dim | chân thò qua mép | ngọn lửa thấp | kéo lên |
| Bận | có thứ để làm | các vòng sóng âm | một cuộn len | ba lưỡi lửa cao | bánh mì và tỏi tây trong giỏ |
| Đang chờ | giơ **một** chi lên, nhìn bạn | mở một cánh | giơ một chân | một lưỡi lửa vươn lên | thả xuống kèm một thẻ |
| Xong | giơ **cả hai**, cười | cả hai cánh | cả hai chân | cả hai lưỡi lửa | cười, một ngôi sao |
| Lỗi | méo mó | treo bằng một chân | nằm bẹp, tai cụp | tắt phụt, bốc khói | lật nghiêng |
| Đang ngủ | nhắm mắt | quấn trong áo choàng | gục đầu | một hòn than | mí mắt khép |

Sau vài phút không có gì xảy ra, linh vật ngủ gà ngủ gật, rồi ngủ hẳn. Mắt nó dõi theo con trỏ khi con trỏ đến gần, và con trỏ ở gần một lúc sẽ đánh thức nó. Một cú bấm khiến nó nhảy lên, rồi mở bảng như khi bấm vào đảo.

Linh vật đứng yên khi màn hình của bạn ngủ, màn hình bị khóa, hoặc một ứng dụng toàn màn hình ẩn thanh menu.

### Dưới hoặc cạnh tai thỏ

Dơi có thể treo **Dưới** tai thỏ hoặc ngồi **Cạnh** nó, ở khoảng trống bên trái camera. Các linh vật khác luôn ngồi cạnh. Dơi đang treo sẽ thu lên khi con trỏ đến gần hoặc bảng mở ra, và thả xuống lại khi đường đã thông. Khi các nút đóng, thu nhỏ và phóng to của một cửa sổ nằm bên dưới nó, nó treo lệch sang một bên một chút, hoặc ở yên phía trên nếu không đủ chỗ.

## Chơi với linh vật

Bấm chuột phải (hoặc giữ Control và bấm) vào linh vật để mở menu nhỏ của nó. Với dơi đang treo, hãy bấm chuột phải vào tai thỏ nơi nó treo.

- **Đi dạo**: nó đi một vòng ngắn dọc thanh menu rồi quay về.
- **Chơi**: nó bắt đầu chơi với con trỏ của bạn ngay.

![Menu của linh vật với Đi dạo và Chơi](/img/docs/vi/mascot-menu.webp "Bấm chuột phải vào linh vật.")

Một dòng chỉ xuất hiện khi việc đó làm được ngay lúc ấy. Ví dụ, dơi không đi dạo hay chơi khi bảng đang thả xuống, vì nó treo đúng chỗ bảng thả xuống. Khi bật Giảm chuyển động, menu không mở. Menu tự đóng sau vài giây nếu bạn không chọn gì.

Linh vật cũng tự làm những việc này:

- **Đi dạo**: với chuyển động **Tinh nghịch** cứ 4 đến 10 phút một lần, với **Bình thường** thỉnh thoảng (cứ 20 đến 40 phút), với **Điềm tĩnh** thì không bao giờ tự đi. Không bao giờ đi khi ở Chế độ nguồn điện thấp hoặc khi bật Giảm chuyển động, và không đi khi bạn đang trình chiếu.
- **Chơi**: nếu bạn giữ con trỏ quanh linh vật, lúc đầu nó nhìn, rồi khó chịu, trốn đi, và cuối cùng chơi với con trỏ. Khi đã chơi đủ, nó để con trỏ yên trong một hai phút.

Không việc nào trong số này đụng đến con trỏ thật của bạn: Zembil không bao giờ di chuyển, ẩn hay làm chậm nó. Một chuyến đi dạo kết thúc ngay khi đảo có tin, một menu mở ra hoặc bảng thả xuống, và chuyến đi dạo nó tự đi cũng kết thúc khi con trỏ của bạn hướng về thanh menu.

## Cài đặt tai thỏ

Cài đặt → **Tai thỏ**:

![Mục Tai thỏ trong Cài đặt](/img/docs/vi/settings-notch.webp "Cài đặt → Tai thỏ")

- **Bản xem trước** ở trên cùng cho thấy tai thỏ trông thế nào với các lựa chọn của bạn. Chọn **Rảnh**, **Đang chạy**, **Đang chờ**, **Xong** hoặc **Lỗi** bên dưới để xem từng trạng thái.
- **Linh vật**: Dơi, Tekir, Alev, Zembil hoặc Không có.
- **Vị trí**: **Dưới** hoặc **Cạnh** (chỉ với dơi).
- **Chuyển động**: **Điềm tĩnh**, **Bình thường** (mặc định) hoặc **Tinh nghịch**. Linh vật cử động và đi dạo thường xuyên đến đâu. Không hiện khi chọn **Không có**.
- **Hiện trạng thái khi bảng đang ẩn** (bật): ký hiệu, thẻ và danh sách của đảo. Tắt đi thì đảo chỉ giữ lại linh vật.
- **Hiện chi tiết khi di chuột** (bật): đặt con trỏ lên đảo sẽ mở các thẻ và danh sách của nó.
- **Hiện trên thanh menu khi không có tai thỏ** (bật): viên nang trên những màn hình không có tai thỏ.
- **Thời gian tối thiểu** (10 giây, từ 0 đến 60): việc nào ngắn hơn khoảng này sẽ không bao giờ hiện trên đảo. Câu hỏi thì luôn hiện. Ở mức 0, mọi thứ hiện ngay.
- **Thời gian mở** (5 giây, từ 0 đến 15): thẻ tự mở trong bao lâu. Ở mức **Tắt**, thẻ không bao giờ tự mở; hãy di chuột hoặc bấm để xem.

Nút **Âm thanh** ở góc dưới bên phải bản xem trước mở các âm thanh mà đảo có thể phát: [Âm thanh](/docs/sounds/).
