---
title: Tombol global
description: Tampilkan dan sembunyikan Zembil dari aplikasi mana pun dengan F1, atau pilih tombol lain.
section: start
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/hotkey.md; preview/Sources/HotKeyKit (GlobalHotKey, HotKeyCombo, HotKeyCapture,
HotKeyLaunch, HotKeyKitStrings); preview/Sources/SettingsKit/Sections/ShortcutSection.swift; TerminalPreview/AppController+HotKey.swift.
Pictures: settings-shortcuts (how to make them: site/PICTURES.md).
-->

Zembil punya satu tombol yang berfungsi di mana saja: <kbd>F1</kbd>. Tekan di aplikasi apa pun, dan panel terminal turun dari atas layar. Tekan lagi, dan panel menghilang.

## Tekan F1

<kbd>F1</kbd> menampilkan panel jika sedang tersembunyi dan menyembunyikannya jika sedang tampil. Tombol ini berfungsi apa pun aplikasi yang ada di depan.

Tombol ini tidak butuh izin: Zembil tidak meminta akses Aksesibilitas atau Pemantauan Input. Tombol ini juga tetap berfungsi saat aplikasi lain sedang membuka kolom kata sandi, ketika macOS menyembunyikan keyboard dari sebagian besar aplikasi.

Panel bar menu mengingatkanmu akan tombol ini di bawah nama Zembil ("**F1** menampilkan dan menyembunyikan"), dan menu klasik menampilkannya setelah **Tampilkan Panel**, seperti "Tampilkan Panel (F1)". Lihat [Bar menu](/id/docs/menu-bar/).

> [!NOTE]
> Selama <kbd>F1</kbd> menjadi tombol Zembil, aplikasi yang ada di depan tidak menerimanya. Beberapa aplikasi memakai <kbd>F1</kbd> untuk Bantuan. Jika kamu membutuhkannya di sana, pilih tombol lain (lihat di bawah).

## F1 malah mengubah kecerahan

Di banyak keyboard Mac, baris atas mengatur kecerahan, volume, dan sebagainya, dan tombol F perlu ditekan bersama <kbd>fn</kbd>. Kamu bisa melakukan salah satu dari ini:

- Tekan <kbd>fn</kbd><kbd>F1</kbd>. Di keyboard yang lebih baru, <kbd>fn</kbd> adalah tombol bergambar bola dunia.
- Atau buat baris atas mengirim tombol F: Pengaturan Sistem → Papan Ketik → **Pintasan Papan Ketik…** → **Tombol Fungsi**, lalu nyalakan **Gunakan tombol F1, F2, dll. sebagai tombol fungsi standar**.

Jika Mac-mu memerlukan <kbd>fn</kbd>, pengaturan Zembil menyebutkannya di bawah tombol: "Di Mac ini, tekan bersama fn".

## Memilih tombol lain

1. Buka pengaturan: <kbd>⌘</kbd><kbd>,</kbd> saat panel sedang turun, atau **Pengaturan** di panel bar menu.
2. Buka **Pintasan**.
3. Di bawah **Tampilkan dan sembunyikan panel**, klik tombol besar ("Klik untuk mengubah").
4. Saat tertulis "Tekan pintasan baru", tekan tombol yang kamu inginkan.

Tombol baru langsung berfungsi dan disimpan.

![Bagian Pintasan di pengaturan: tombol F1 besar di bawah Tampilkan dan sembunyikan panel, dan di bawahnya daftar pintasan milik aplikasi](/img/docs/id/settings-shortcuts.webp "Pengaturan → Pintasan")

Tombol yang bisa kamu pakai:

- **F1 sampai F20** bisa dipakai sendiri, atau bersama <kbd>⌘</kbd>, <kbd>⌥</kbd>, <kbd>⌃</kbd>, atau <kbd>⇧</kbd>.
- **Tombol lainnya** perlu <kbd>⌘</kbd>, <kbd>⌥</kbd>, atau <kbd>⌃</kbd>, misalnya <kbd>⌃</kbd><kbd>⌥</kbd><kbd>Space</kbd>. Tombol seperti huruf atau <kbd>Space</kbd>, sendirian atau hanya dengan <kbd>⇧</kbd>, akan membuat tombol itu tidak bisa dipakai mengetik di mana pun, jadi Zembil menolaknya, misalnya: "Spasi tidak bisa sendiri; tambahkan ⌘, ⌥, atau ⌃".

Selama Zembil menunggu tombol baru, tombol lama tidak melakukan apa-apa. Untuk berhenti tanpa perubahan, tekan <kbd>Esc</kbd>, klik **Batalkan**, atau klik lagi tombol besarnya.

Jika kamu sudah memilih tombol lain, **Pakai F1** di atas tombol besar membawamu kembali ke bawaan.

Jika macOS menolak suatu tombol, Zembil menyebutkannya di bawah tombol, misalnya "⌃⌥Spasi tidak dapat didaftarkan (kesalahan -50). Coba tombol lain.", dan tetap menunggu tombol lain.

Daftar di bawah **Di app** menampilkan pintasan Zembil lainnya. Pintasan itu tidak bisa diubah; semuanya ada di [Pintasan keyboard](/id/docs/shortcuts/).

## Jika aplikasi lain sudah memakai tombolnya

macOS membiarkan dua aplikasi mengambil tombol yang sama. Satu tekanan lalu bisa membuka kedua aplikasi, atau hanya aplikasi yang lain. Karena itu, sebelum mengambil tombolnya, Zembil memeriksa apakah aplikasi lain sudah memegangnya.

Jika ada, Zembil tetap mengambil tombol itu, agar tetap berfungsi sebisa mungkin, dan memberitahumu:

- **Di notch**, selama 30 detik: "F1 dipakai oleh app lain", dengan **Pakai F2** dan **Ubah Pintasan…**. Klik kartunya untuk membuka pengaturan pintasan.
- **Di Pengaturan → Pintasan**: kalimat yang sama berwarna oranye di bawah tombol, dengan dua tombol yang sama.
- **Di panel bar menu**: peringatan menggantikan "F1 menampilkan dan menyembunyikan", dengan dua tombol yang sama. Menu klasik menampilkan "F1 dipakai oleh app lain; pilih pintasan lain…".

Tombol-tombolnya:

- **Pakai F2** langsung beralih ke <kbd>F2</kbd> dan menyimpannya. Zembil hanya menawarkannya selama tidak ada aplikasi lain yang diketahui memegang <kbd>F2</kbd>.
- **Ubah Pintasan…** membuka Pengaturan → Pintasan dan menunggu tombol baru.

Selama tombol dipakai bersama, Zembil tidak menampilkannya di menu dan di notch, karena tombol itu mungkin tidak melakukan apa yang tertulis. Saat aplikasi lain itu ditutup, Zembil meminta tombol itu lagi. Jika kini bebas, peringatannya hilang dan tombol itu kembali muncul di menu.

Jika notch tidak bisa menampilkan peringatan (kamu mematikan **Tampilkan status saat panel tersembunyi** di Pengaturan → **Notch**, atau layarmu tidak punya notch dan kapsul bar menu dimatikan), panel menyebutkannya sekali di bagian atas terminal saat panel turun berikutnya.

> [!NOTE]
> Zembil hanya bisa melihat aplikasi yang mengambil tombol sebagai pintasan dengan cara biasa. Zembil tidak bisa melihat aplikasi yang memantau keyboard dengan cara lain, dan tidak bisa tahu kapan baris atas keyboard-mu diatur untuk mengubah kecerahan (lihat di atas). Jika tombolnya juga membuka hal lain dan Zembil tidak berkata apa-apa, pilih tombol lain di Pengaturan → Pintasan.

## Jika Zembil mulai dengan F2

Saat pertama kali berjalan, Zembil mencoba <kbd>F1</kbd>. Jika aplikasi lain sudah memegang <kbd>F1</kbd>, Zembil mengambil <kbd>F2</kbd> sebagai gantinya, menyimpannya, dan menyebutkannya sekali di notch: "Zembil memakai F2" dan "App lain memakai F1", dengan **Ubah Pintasan…**. Jika <kbd>F2</kbd> juga sudah dipakai, Zembil tetap di <kbd>F1</kbd>, dipakai bersama, dan hanya menawarkan **Ubah Pintasan…**.

Build pratinjau awal Zembil memakai <kbd>F2</kbd>. Pembukaan pertama build yang memakai <kbd>F1</kbd> memindahkan <kbd>F2</kbd> polos ke <kbd>F1</kbd>, sekali saja. Tombol lain yang kamu pilih tetap seperti semula. Jika kamu ingin <kbd>F2</kbd> kembali, pilih di pengaturan: pemindahan itu tidak akan berjalan lagi. Jika aplikasi lain memegang <kbd>F1</kbd> pada saat itu, Zembil tetap di <kbd>F2</kbd> dan menulis "Zembil tetap memakai F2".
