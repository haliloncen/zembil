---
title: Khắc phục sự cố và câu hỏi thường gặp
description: Câu trả lời khi có gì đó không chạy như bạn nghĩ.
section: help
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/hotkey.md; docs/v2/updates.md; docs/v2/agents.md; docs/v2/accounts.md; docs/v2/settings.md (login item); site: src/i18n/messages/en.json (faq).
-->

## Nhấn F1 không có tác dụng

- **Hàng phím trên cùng của bàn phím đang điều khiển độ sáng và âm thanh.** Trên nhiều máy Mac là như vậy. Nhấn <kbd>fn</kbd><kbd>F1</kbd>, hoặc bật **Sử dụng các phím F1, F2, v.v. làm phím chức năng tiêu chuẩn** trong Cài đặt hệ thống → Bàn phím → Phím tắt bàn phím… → Phím chức năng. Khi máy Mac của bạn cần <kbd>fn</kbd>, Cài đặt → **Phím tắt** ghi rõ dưới phím: "Trên máy Mac này, hãy nhấn cùng fn".
- **Zembil dùng F2.** Nếu lúc bạn mở Zembil lần đầu đã có ứng dụng khác giữ F1, Zembil đã lấy F2 và báo cho bạn: "Zembil dùng F2". Nhấn <kbd>F2</kbd>, hoặc chọn phím khác trong Cài đặt → **Phím tắt**.
- **Một ứng dụng khác cũng dùng F1.** Khi đó Zembil báo "F1 đang được ứng dụng khác dùng" ở tai thỏ, trong bảng thanh menu và trong Cài đặt → **Phím tắt**. F1 có thể mở cả hai ứng dụng cùng lúc. Bấm **Dùng F2** (có sẵn trừ khi F2 cũng đã bị lấy), hoặc **Đổi phím tắt…** để nhấn một phím của riêng bạn.
- **Hệ thống đã từ chối phím.** Zembil báo "Không thể đăng ký F1" kèm một mã lỗi. Chọn phím khác trong Cài đặt → **Phím tắt**.
- **Zembil không chạy.** Tìm mục của nó trên thanh menu. Nếu không thấy, hãy mở Zembil từ thư mục Ứng dụng.

Một số ứng dụng bắt phím theo cách mà không ứng dụng nào khác thấy được. Nếu F1 vẫn không có tác dụng, hãy chọn phím khác. Xem thêm ở [Phím toàn cục](/docs/global-key/).

## Bảng thả xuống sai màn hình

Bảng thả xuống trên màn hình có con trỏ. Hãy ẩn bảng, đưa con trỏ sang màn hình bạn muốn, rồi nhấn lại <kbd>F1</kbd>.

## Bảng không biến mất khi tôi bấm chỗ khác

Đó là cố ý: bảng ở lại cho đến khi bạn ẩn nó, để bạn có thể theo dõi một lệnh trong lúc làm việc ở ứng dụng khác. Nhấn lại <kbd>F1</kbd>, hoặc bấm **Ẩn Zembil** trong bảng thanh menu. Nếu bạn muốn bảng tự tránh sang bên, xem [Hiện và ẩn](/docs/panel/#hiện-và-ẩn).

Bảng cũng biến mất khi bạn đóng tab cuối cùng của nó. Một tab mới sẽ chờ sẵn vào lần tới bảng thả xuống.

## Chữ khó đọc trên màn hình nền

Mở Cài đặt → **Bảng**. Tăng **Độ đục**, hoặc đặt **Nền** thành **Đục**. **Độ tương phản văn bản** bên dưới cho biết chữ dễ đọc đến đâu; dưới 7:1 nó có biểu tượng cảnh báo. Xem [Bảng](/docs/panel/).

## Tai thỏ không hiện gì

- **Bảng đang thả xuống.** Đảo cho biết các tab đang làm gì khi bảng đang ẩn. Khi bảng đang thả xuống, chính các tab hiển thị điều đó.
- **Trạng thái đang tắt.** Bật **Hiện trạng thái khi bảng đang ẩn** trong Cài đặt → **Tai thỏ**.
- **Lệnh quá ngắn.** Các lệnh ngắn hơn **Thời gian tối thiểu** (ban đầu là 10 giây) không bao giờ đến tai thỏ. Hạ nó xuống trong Cài đặt → **Tai thỏ**, thấp nhất là 0.
- **Thẻ đang tắt.** Khi **Thời gian mở** là **Tắt**, không có thẻ nào tự mở: kết quả hiện vài chữ cạnh tai thỏ trong giây lát. Trỏ vào đảo để xem thêm.
- **Màn hình của bạn không có tai thỏ.** Khi đó Zembil hiện một viên nang nhỏ trên thanh menu, miễn là **Hiện trên thanh menu khi không có tai thỏ** đang bật.

Xem thêm ở [Tai thỏ và các linh vật](/docs/notch/).

## Một tác nhân không được nhận ra

Zembil biết các tác nhân được liệt kê ở [Claude Code và các tác nhân khác](/docs/ai-agents/). Nó nhận ra chúng từ lệnh bạn đã gõ, chương trình đang chạy trong tab, và tiêu đề cửa sổ mà tác nhân đặt. Một số điều có thể che mất tác nhân:

- **Một script của bạn khởi động nó.** Zembil thấy script, không thấy tác nhân. Nó vẫn có thể nhận ra qua tiêu đề cửa sổ mà tác nhân đặt, và nhận ra Claude Code qua báo cáo riêng của nó.
- **Nó chạy trong tmux hoặc screen, hoặc trên máy tính khác qua ssh.** Zembil thấy tmux, screen hoặc ssh trong tab, nên tác nhân có thể không được nhận ra.
- **Nó không có trong danh sách.** Zembil vẫn cho biết khi nào lệnh của nó bắt đầu, chạy bao lâu và kết thúc ra sao.

Nếu tab hiện tác nhân nhưng không bao giờ chuyển sang **chờ**: một số tác nhân chỉ hỏi bằng cách rung chuông terminal hoặc ngay trong màn hình riêng của chúng, và Zembil không đọc được những câu hỏi đó.

## Số liệu trên bảng tác nhân có vẻ sai

Tổng token trong [bảng tác nhân](/docs/agents-dashboard/) của Zembil thường khác với phần Stats trong `/usage` của Claude Code. Cả hai đều đúng, nhưng về những điều khác nhau:

- **Claude Code đếm một câu trả lời nhiều lần.** Tệp của nó có một dòng cho mỗi phần của câu trả lời (một đoạn văn bản, một lần gọi công cụ), và mỗi dòng lặp lại các con số của câu trả lời. Stats của nó cộng mọi dòng: theo đo đạc của chúng tôi, khoảng 2,3 lần số câu trả lời thật. Zembil đếm mỗi câu trả lời một lần.
- **Claude Code bỏ qua tác nhân workflow.** Zembil cũng đếm cả các tác nhân mà workflow khởi động.
- **Claude Code xóa bản ghi cũ sau 30 ngày, trừ khi bạn đã đổi điều đó, nhưng Stats của nó vẫn giữ tổng số.** Zembil đếm những gì nó tìm thấy trong các tệp trên máy Mac của bạn. Nó giữ con số của các tệp mà Claude Code xóa sau này, nhưng những ngày đã bị xóa trước khi Zembil đọc lần đầu thì không có trong **Toàn thời gian** của nó.

Thêm hai điều nên biết:

- Chi phí là ước tính theo giá niêm yết của API. Các gói đăng ký không được tính đến.
- Cursor không lưu số token trên ổ đĩa, nên Zembil chỉ hiện các phiên và thời gian hoạt động của nó.

## Zembil không mở khi đăng nhập

- Kiểm tra xem **Mở khi đăng nhập** đã bật trong Cài đặt → **Cài đặt chung** chưa.
- Nếu nó ghi **Đang chờ bạn chấp thuận trong Cài đặt hệ thống.**, hãy bấm **Mở Mục đăng nhập…** và cho phép Zembil ở đó.
- Khi đăng nhập, Zembil khởi động lặng lẽ: không có bảng nào thả xuống, chỉ có mục của nó xuất hiện trên thanh menu. Nhấn <kbd>F1</kbd> để thả bảng xuống.
- macOS mở bản Zembil mà bạn đã bật công tắc. Nếu giờ bạn dùng một bản khác, hãy tắt rồi bật lại công tắc trong bản đó.

Xem thêm ở [Cài đặt](/docs/settings/).

## Bản cập nhật không được cài

Zembil tìm phiên bản mới mỗi ngày một lần, tải về ở chế độ nền, và cài khi bạn thoát Zembil. Vì vậy bản cập nhật chờ đến khi bạn thoát:

- Tai thỏ báo "Zembil 1.0.1 đã sẵn sàng" (kèm số của phiên bản mới). Bấm **Khởi động lại** để cài ngay. Nếu có lệnh đang chạy, Zembil hỏi trước, vì khởi động lại sẽ dừng chúng.
- Khi bảng đang thả xuống, đảo bị ẩn; thông báo đến khi bạn ẩn bảng. Bảng thanh menu của Zembil cũng hiện bản cập nhật, kèm **Khởi động lại**.
- Nếu **Tự động tải về và cài đặt** đang tắt (trong **Giới thiệu**), tai thỏ báo "Đã có Zembil 1.0.1" kèm **Xem bản cập nhật** và **Để sau**.

Để tự kiểm tra, bấm **Kiểm tra bản cập nhật…** trong bảng thanh menu của Zembil hoặc trong **Giới thiệu**.

Nếu bạn cài Zembil bằng Homebrew, nó vẫn tự cập nhật. `brew upgrade` không đụng đến nó. Xem thêm ở [Cập nhật](/docs/updates/).

## Zembil có miễn phí không?

Có. Zembil là mã nguồn mở theo giấy phép Apache 2.0. Tên Zembil, biểu tượng và các linh vật không thuộc phạm vi giấy phép này.

## Sao nó không có trên Mac App Store?

Một terminal phải khởi động được shell thật của bạn, và sandbox của App Store không cho phép điều đó. Thay vào đó, Zembil được phát hành trên GitHub, ký bằng Developer ID và được Apple công chứng, nên nó mở như mọi ứng dụng Mac khác.
