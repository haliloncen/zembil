---
title: Cập nhật
description: Cách Zembil kiểm tra và cài bản cập nhật, và cách tự kiểm tra.
section: app
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/updates.md; docs/v2/about.md; preview/Sources/UpdateKit; preview/Sources/AboutKit.
Pictures: menu-update, about-updates (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): Sparkle 2 with SUEnableAutomaticChecks, a one-day interval and SUAutomaticallyUpdate on (bundle.sh writes them),
so no first-run question; feed https://zembil.halil.works/appcast.xml, archives on GitHub Releases, EdDSA-signed; a scheduled find or a
finished download is a notice on the island (UpdateCoordinator.noticeSeconds = 60), never a window; "Check for Updates…" uses Sparkle's
own window; the menu bar panel row, the classic menu item "Restart to Install Zembil 1.0.1", About's "Restart Now"; restart and quit ask
first when commands run (AppController+Updates.confirmStoppingCommands); "Download and install automatically" is Sparkle's own setting,
so the settings file and its transfer do not carry it; agent and test runs get no updater at all.
-->

## Cập nhật tự động

Zembil tìm phiên bản mới mỗi ngày một lần. Khi có, nó tải về ở chế độ nền và cài vào lần tới bạn thoát Zembil. Bạn không phải làm gì cả, và Zembil không hỏi bạn có cho phép nó kiểm tra hay không.

Mọi bản cập nhật đều được ký. Zembil kiểm tra chữ ký trước khi giải nén bất cứ thứ gì, và từ chối bản cập nhật không khớp. Danh sách phiên bản đến từ `zembil.halil.works`, còn bản cập nhật đến từ trang phát hành trên GitHub của dự án.

## Khi bản cập nhật đã sẵn sàng

Khi một bản cập nhật đã tải xong, tai thỏ báo trong một phút: **Zembil 1.0.1 đã sẵn sàng** và "Sẽ cài khi bạn thoát.", kèm hai nút: Khi âm thanh đang bật, thông báo phát một âm riêng, Submarine (xem [Âm thanh](/docs/sounds/)).

- **Khởi động lại** thoát Zembil, cài bản cập nhật rồi mở lại Zembil.
- **Ghi chú phát hành** mở trang phát hành trên GitHub, để bạn xem những gì đã thay đổi.

Bấm vào chính thông báo để mở Giới thiệu về Zembil. Nếu lúc đó bảng đang thả xuống, thông báo chờ đến khi bạn cất bảng đi. Nó mở ở mục **Giới thiệu** trong cửa sổ Cài đặt.

Bạn không phải khởi động lại ngay. Cho đến khi bạn thoát, bản cập nhật chờ ở ba nơi:

- Trong bảng thanh menu của Zembil, thành một dòng có **Khởi động lại**.
- Trong menu cổ điển, mở ra khi bạn bấm chuột phải hoặc giữ Control và bấm vào biểu tượng trên thanh menu, thành mục **Khởi động lại để cài Zembil 1.0.1**.
- Trong Giới thiệu về Zembil, với **Khởi động lại** và "Zembil 1.0.1 sẽ được cài khi bạn thoát".

![Bảng thanh menu của Zembil với dòng Zembil 1.0.1 đã sẵn sàng và nút Khởi động lại](/img/docs/vi/menu-update.webp "Bản cập nhật chờ trong bảng thanh menu.")

Nếu vẫn còn lệnh đang chạy trong các tab khi bạn chọn **Khởi động lại**, Zembil hỏi trước: "2 lệnh vẫn đang chạy. Khởi động lại để cài bản cập nhật sẽ dừng chúng." Chọn **Vẫn khởi động lại**, hoặc **Hủy** để chúng chạy xong.

Lần đầu phiên bản mới khởi động, tai thỏ báo **Đã cập nhật Zembil**, kèm số phiên bản mới.

## Tự kiểm tra

Chọn **Kiểm tra bản cập nhật…**. Mục này có ở ba nơi:

- chân bảng thanh menu của Zembil;
- menu cổ điển của biểu tượng trên thanh menu;
- Giới thiệu về Zembil, dưới số phiên bản.

Việc kiểm tra thủ công dùng cửa sổ cập nhật tiêu chuẩn mà nhiều ứng dụng Mac dùng chung: nó báo Zembil đã là bản mới nhất, hoặc hiện phiên bản mới cùng ghi chú và đề nghị cài đặt. Khi đã có một bản cập nhật chờ bạn thoát, bảng thanh menu bỏ mục này đi: dòng có **Khởi động lại** thế chỗ cho nó.

Giới thiệu về Zembil cũng cho biết lần cuối Zembil kiểm tra là khi nào ("Đã kiểm tra 3 phút trước") hoặc nó đang kiểm tra. Mở Giới thiệu từ chân bảng thanh menu, từ **Giới thiệu về Zembil** trong menu cổ điển, hoặc từ **Giới thiệu** trong thanh bên của cửa sổ Cài đặt.

![Giới thiệu về Zembil: phiên bản, Kiểm tra bản cập nhật… kèm thời điểm kiểm tra gần nhất, và công tắc Tự động tải về và cài đặt](/img/docs/vi/about-updates.webp "Giới thiệu về Zembil")

## Tự cài bản cập nhật

Tắt **Tự động tải về và cài đặt** trong Giới thiệu về Zembil nếu bạn muốn tự chọn lúc cài. Zembil vẫn tìm mỗi ngày một lần, nhưng không tự tải gì về. Khi tìm thấy một phiên bản, tai thỏ báo **Đã có Zembil 1.0.1** và "Cài khi bạn muốn.":

- **Xem bản cập nhật** mở cửa sổ cập nhật với ghi chú phát hành và nút cài đặt.
- **Để sau** cất thông báo đi. Bảng thanh menu của Zembil giữ một dòng **Đã có Zembil 1.0.1** với **Xem bản cập nhật**, còn menu cổ điển giữ một mục cùng tên, cho đến khi bạn sẵn sàng.

Công tắc này thuộc về hệ thống cập nhật, không thuộc cài đặt của Zembil, nên tệp mà nút **Xuất** ở cuối thanh bên của Cài đặt lưu ra không mang theo nó.

## Homebrew

Nếu bạn cài Zembil bằng Homebrew, nó vẫn tự cập nhật như mô tả ở đây. Đó là lý do `brew upgrade` không đụng đến nó; `brew upgrade --greedy` cũng cập nhật nó qua Homebrew. Cả hai cách đều cài cùng một ứng dụng đã được ký.
