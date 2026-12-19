---
title: Cài Zembil
description: Tải Zembil từ GitHub hoặc qua Homebrew, rồi mở nó lần đầu.
section: start
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/updates.md (DMG, Homebrew cask, signing and notarization); preview/packaging/homebrew/zembil.rb; preview/scripts/release.sh.
Checked in the code (v2-pack9): LSMinimumSystemVersion 26.0 and LSUIElement in preview/bundle/Info.plist; the DMG holds the app and a link to
Applications (release.sh); cask auto_updates true; first ordinary launch shows the panel and the tour's welcome (AppController+Tour);
reopening shows the panel (applicationShouldHandleReopen); one copy per user (UpdateKit/OneCopy); global key through RegisterEventHotKey
(no permission); folder and device questions come from the NS…UsageDescription texts in Info.plist.
-->

## Bạn cần gì

Một máy Mac dùng chip Apple, chạy macOS 26 trở lên. Zembil miễn phí và mã nguồn mở.

## Tải ảnh đĩa

1. Tải `Zembil-<version>.dmg` từ [GitHub Releases](https://github.com/haliloncen/zembil/releases/latest).
2. Mở tệp và kéo Zembil vào thư mục Ứng dụng trong cửa sổ của nó.
3. Đẩy ảnh đĩa ra.

Zembil được ký bằng Developer ID và được Apple công chứng (notarize), nên nó mở như mọi ứng dụng Mac khác. Lần đầu bạn mở, macOS có thể hỏi bạn có muốn mở một ứng dụng tải từ internet không: chọn **Mở**.

## Cài bằng Homebrew

```sh
brew install --cask haliloncen/tap/zembil
```

Homebrew tải cùng ảnh đĩa đó từ GitHub và đặt Zembil vào thư mục Ứng dụng.

> [!NOTE]
> Zembil tự cập nhật, nên `brew upgrade` không đụng đến nó trừ khi bạn thêm `--greedy`. Xem [Cập nhật](/docs/updates/).

## Mở Zembil

Mở Zembil từ thư mục Ứng dụng hoặc bằng Spotlight. Lần đầu tiên, bảng thả xuống từ đỉnh màn hình và một chuyến tham quan ngắn bắt đầu: [Lần mở đầu tiên và chuyến tham quan](/docs/first-launch/).

Từ đó trở đi, nhấn <kbd>F1</kbd> để hiện và ẩn bảng. Nếu hàng phím trên cùng của bàn phím đang điều khiển độ sáng và âm lượng, hãy nhấn <kbd>fn</kbd><kbd>F1</kbd>, hoặc chọn một phím khác: [Phím toàn cục](/docs/global-key/).

Mỗi lúc chỉ có một bản Zembil chạy. Mở lại Zembil khi nó đang chạy sẽ thả bảng xuống.

## Zembil nằm ở đâu

Zembil không có biểu tượng trên Dock và không có cửa sổ trong trình chuyển ứng dụng. Nó nằm trên thanh menu, nơi một cú bấm vào chú dơi sẽ mở bảng thanh menu của Zembil, và ở tai thỏ, nơi cho biết các tab của bạn đang làm gì. Xem [Thanh menu](/docs/menu-bar/) và [Tai thỏ và các linh vật](/docs/notch/).

## Quyền truy cập

Zembil không xin quyền đặc biệt nào. Phím toàn cục hoạt động mà không cần quyền Trợ năng hay Giám sát đầu vào, và vẫn hoạt động khi một ô mật khẩu đang giữ bàn phím.

Khi một lệnh bạn chạy trong Zembil muốn truy cập thư mục Màn hình nền, Tài liệu hay Tải về, một ổ đĩa rời hoặc ổ mạng, mạng cục bộ, micrô, camera, hoặc muốn điều khiển một ứng dụng khác, macOS sẽ hỏi bạn và nêu tên Zembil, vì lệnh đó chạy bên trong Zembil. Câu hỏi có nội dung "Một lệnh bạn chạy trong terminal muốn truy cập…". Như mọi terminal khác, câu trả lời của bạn áp dụng cho mọi lệnh bạn chạy trong Zembil.

## Mở khi đăng nhập

Zembil không tự khởi động khi bạn đăng nhập cho đến khi bạn bật **Mở khi đăng nhập** trong Cài đặt → **Cài đặt chung**. Xem [Cài đặt](/docs/settings/).
