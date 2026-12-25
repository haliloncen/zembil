---
title: Gỡ cài đặt
description: Gỡ Zembil và, nếu muốn, mọi thứ nó đã lưu.
section: help
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: preview/packaging/homebrew/zembil.rb (zap); docs/v2/accounts.md (keychain items); preview/Sources/LoginItemKit.
Checked in the code (v2-pack9): Quit in the menu bar panel's foot (⌘Q while that panel is open) and "Quit Zembil" in the classic menu;
running commands ask first ("Quitting Zembil stops what’s running.", Quit Anyway); the cask's zap removes Application Support/Zembil and
the Caches, HTTPStorages and Preferences entries of the bundle id and ~/Library/Logs/Zembil, but not the keychain items; Application Support/Zembil also
holds Session, the tabs to bring back and what they showed (RestoreKit/SessionStore.swift); keychain items use
the service and label works.halil.zembil.accounts (AccountVault.standardService, SystemKeychain); removing an account deletes its item;
Remove Account is only in the menu of a card in Settings → Claude accounts (AccountCardView; the dashboard's cards until feat/acct-settings), the accounts panel's card has Rename only (PanelListCard);
menubar.log is turned over at 64 KB into menubar.1.log (MenuBarTrace.fileLimit);
Open at login and Open Login Items… in Settings → General (LoginItemKit). The bundle id is filled in at release (@BUNDLE_ID@ in the cask),
so the page tells the reader how to read it rather than naming it.
-->

## Thoát Zembil

Bấm vào biểu tượng Zembil trên thanh menu và chọn **Thoát** ở chân bảng, hoặc nhấn <kbd>⌘</kbd><kbd>Q</kbd> khi bảng đó đang mở. Bạn cũng có thể bấm chuột phải hoặc giữ Control và bấm vào biểu tượng rồi chọn **Thoát Zembil**.

Zembil không có menu ứng dụng, nên <kbd>⌘</kbd><kbd>Q</kbd> trong bảng terminal không thoát được nó.

Nếu vẫn còn lệnh đang chạy trong các tab, Zembil hỏi trước, vì thoát sẽ dừng chúng. Chọn **Vẫn thoát**, hoặc **Hủy** để chúng chạy xong.

## Không cho nó mở khi đăng nhập

Nếu bạn đã bật **Mở khi đăng nhập**, hãy tắt nó trong Cài đặt → **Cài đặt chung** trước khi gỡ ứng dụng. Nếu ứng dụng đã bị gỡ, hãy mở Cài đặt hệ thống → Cài đặt chung → Mục đăng nhập & Tiện ích mở rộng và xóa Zembil ở đó. **Mở Mục đăng nhập…** trong Cài đặt của Zembil mở đúng nơi này.

## Gỡ ứng dụng

Kéo Zembil từ thư mục Ứng dụng vào Thùng rác.

Nếu bạn đã cài bằng Homebrew, hãy chạy lệnh này thay vào đó:

```sh
brew uninstall --cask zembil
```

Dù bằng cách nào, cài đặt của bạn, chỉ mục của bảng tác nhân, các tài khoản Claude đã lưu và các tab của bạn, cùng văn bản chúng hiện khi bạn thoát lần cuối, vẫn ở lại trên máy Mac, nên Zembil sẽ dùng lại chúng nếu sau này bạn cài lại. Để không để lại tab và văn bản nào, hãy tắt **Khôi phục các tab khi mở Zembil** trong Cài đặt → **Cài đặt chung** trước khi bạn thoát lần cuối.

## Xóa mọi thứ Zembil đã lưu

Homebrew cũng có thể xóa dữ liệu của Zembil:

```sh
brew uninstall --cask --zap zembil
```

Lệnh này chuyển những thứ sau vào Thùng rác:

| Ở đâu | Gì |
|---|---|
| `~/Library/Application Support/Zembil` | Chỉ mục của bảng tác nhân, tên, địa chỉ e-mail, cài đặt và lịch sử của các tài khoản Claude đã lưu (không có thông tin đăng nhập), và các tab của bạn cùng văn bản chúng hiện khi bạn thoát lần cuối |
| `~/Library/Preferences/<bundle id>.plist` | Cài đặt của bạn |
| `~/Library/Caches/<bundle id>` và `~/Library/HTTPStorages/<bundle id>` | Các bản cập nhật đã tải về và những gì việc kiểm tra cập nhật lưu lại |
| `~/Library/Logs/Zembil` | Một log nhỏ về các cú bấm của bạn vào biểu tượng của Zembil trên thanh menu (tối đa hai tệp 64 KB), được giữ để hỗ trợ báo lỗi |

`<bundle id>` là mã định danh của Zembil. Lệnh này cho bạn biết nó (nếu bạn đã chuyển Zembil vào Thùng rác, hãy viết `~/.Trash/Zembil.app` thay cho `/Applications/Zembil.app`):

```sh
plutil -extract CFBundleIdentifier raw /Applications/Zembil.app/Contents/Info.plist
```

Nếu bạn không dùng Homebrew, hãy tự chuyển các thư mục và tệp đó vào Thùng rác. Trong Finder, chọn **Đi → Đi tới Thư mục…** và nhập đường dẫn.

`--zap` không xóa **các thông tin đăng nhập Claude đã lưu**. Chúng nằm trong chuỗi khóa đăng nhập của bạn, không nằm trong tệp. Nếu muốn xóa, hãy tự xóa chúng: xem bên dưới.

## Xóa thông tin đăng nhập Claude đã lưu

Khi bạn dùng [Tài khoản Claude](/docs/claude-accounts/), Zembil giữ một bản sao thông tin đăng nhập của mỗi tài khoản đã lưu trong chuỗi khóa, cùng một bản sao của mọi thông tin đăng nhập nó tìm thấy mà không thuộc tài khoản đã lưu nào, để không bao giờ làm mất thông tin nào.

- **Khi Zembil vẫn còn được cài:** trong Cài đặt → **Tài khoản Claude**, bấm chuột phải vào thẻ của tài khoản, chọn **Xóa tài khoản**, rồi **Xóa**. Bản sao trong chuỗi khóa cũng bị xóa theo.
- **Sau khi gỡ:** mở Truy cập Chuỗi khóa (tìm bằng Spotlight), tìm `works.halil.zembil.accounts`, và xóa các mục tìm thấy. Việc này cũng xóa các bản sao thông tin đăng nhập không thuộc tài khoản đã lưu nào.

> [!NOTE]
> Gỡ Zembil không đăng xuất bạn khỏi Claude Code. Claude Code vẫn đăng nhập bằng tài khoản nó dùng lần cuối.
