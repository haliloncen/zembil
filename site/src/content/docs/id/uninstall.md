---
title: Menghapus instalan
description: Hapus Zembil dan, jika kamu mau, semua yang disimpannya.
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

## Keluar dari Zembil

Klik ikon Zembil di bar menu lalu pilih **Keluar** di bagian bawah panel, atau tekan <kbd>⌘</kbd><kbd>Q</kbd> selama panel itu terbuka. Kamu juga bisa mengklik kanan atau Control-klik ikonnya lalu memilih **Keluar dari Zembil**.

Zembil tidak punya menu aplikasi, jadi <kbd>⌘</kbd><kbd>Q</kbd> di panel terminal tidak membuatnya keluar.

Jika masih ada perintah yang berjalan di tab-tabmu, Zembil bertanya dulu, karena keluar akan menghentikannya. Pilih **Tetap Keluar**, atau **Batalkan** untuk membiarkannya selesai.

## Menghentikannya terbuka saat login

Jika kamu menyalakan **Buka saat masuk**, matikan di Pengaturan → **Umum** sebelum kamu menghapus aplikasinya. Jika aplikasinya sudah terhapus, buka Pengaturan Sistem → Umum → Item Masuk & Ekstensi lalu hapus Zembil di sana. **Buka Item Masuk…** di pengaturan Zembil membuka tempat yang sama.

## Menghapus aplikasi

Seret Zembil dari folder Aplikasi ke Tong Sampah.

Jika kamu memasangnya dengan Homebrew, jalankan ini sebagai gantinya:

```sh
brew uninstall --cask zembil
```

Dengan cara mana pun, pengaturanmu, indeks dasbor agen, akun Claude yang kamu simpan, dan tab-tabmu, beserta teks yang ditampilkannya saat kamu terakhir keluar, tetap ada di Mac-mu, jadi Zembil akan memakainya lagi jika kamu memasangnya kemudian. Agar tidak ada tab dan teks yang tertinggal, matikan **Pulihkan tab saat Zembil dibuka** di Pengaturan → **Umum** sebelum kamu keluar untuk terakhir kalinya.

## Menghapus semua yang disimpan Zembil

Homebrew juga bisa menghapus data Zembil:

```sh
brew uninstall --cask --zap zembil
```

Perintah ini memindahkan yang berikut ke Tong Sampah:

| Di mana | Apa |
|---|---|
| `~/Library/Application Support/Zembil` | Indeks dasbor agen, nama, alamat e-mail, pengaturan, dan riwayat akun Claude yang kamu simpan (tanpa login), serta tab-tabmu beserta teks yang ditampilkannya saat kamu terakhir keluar |
| `~/Library/Preferences/<bundle id>.plist` | Pengaturanmu |
| `~/Library/Caches/<bundle id>` dan `~/Library/HTTPStorages/<bundle id>` | Pembaruan yang diunduh dan yang disimpan oleh pemeriksaan pembaruan |
| `~/Library/Logs/Zembil` | Log kecil klikmu pada ikon bar menu Zembil (paling banyak dua file 64 KB), disimpan untuk membantu laporan bug |

`<bundle id>` adalah pengenal Zembil. Perintah ini menampilkannya (jika kamu sudah memindahkan Zembil ke Tong Sampah, tulis `~/.Trash/Zembil.app` alih-alih `/Applications/Zembil.app`):

```sh
plutil -extract CFBundleIdentifier raw /Applications/Zembil.app/Contents/Info.plist
```

Jika kamu tidak memakai Homebrew, pindahkan sendiri folder dan file yang sama ke Tong Sampah. Di Finder, pilih **Pergi → Pergi ke Folder…** lalu ketik jalurnya.

`--zap` tidak menghapus **login Claude yang kamu simpan**. Login itu ada di rantai kunci login-mu, bukan di file. Jika kamu ingin login itu hilang, hapus secara manual: lihat di bawah.

## Menghapus login Claude yang tersimpan

Saat kamu memakai [Akun Claude](/id/docs/claude-accounts/), Zembil menyimpan salinan login setiap akun tersimpan di rantai kuncimu, ditambah salinan login apa pun yang ditemukannya yang bukan milik akun tersimpan mana pun, agar tidak pernah kehilangan satu pun.

- **Selama Zembil masih terpasang:** di Pengaturan → **Akun Claude**, klik kanan kartu akunnya, pilih **Hapus Akun**, lalu **Hapus**. Salinannya di rantai kunci ikut terhapus.
- **Setelahnya:** buka Akses Rantai Kunci (cari dengan Spotlight), cari `works.halil.zembil.accounts`, lalu hapus item yang kamu temukan. Ini juga menghapus salinan login yang bukan milik akun tersimpan mana pun.

> [!NOTE]
> Menghapus Zembil tidak membuatmu keluar dari Claude Code. Claude Code tetap masuk dengan akun yang terakhir dipakainya.
