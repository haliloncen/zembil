---
title: Memasang Zembil
description: Unduh Zembil dari GitHub atau lewat Homebrew, lalu buka untuk pertama kali.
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

## Yang kamu butuhkan

Mac dengan chip Apple dan macOS 26 atau yang lebih baru. Zembil gratis dan open source.

## Mengunduh image disk

1. Unduh `Zembil-<version>.dmg` dari [GitHub Releases](https://github.com/haliloncen/zembil/releases/latest).
2. Buka, lalu seret Zembil ke folder Aplikasi di jendelanya.
3. Keluarkan image disk.

Zembil ditandatangani dengan Developer ID dan dinotarisasi oleh Apple, jadi ia terbuka seperti aplikasi Mac lainnya. Saat pertama kali kamu membukanya, macOS mungkin bertanya apakah kamu ingin membuka aplikasi yang diunduh dari internet: pilih **Buka**.

## Memasang dengan Homebrew

```sh
brew install --cask haliloncen/tap/zembil
```

Homebrew mengunduh image disk yang sama dari GitHub dan menaruh Zembil di Aplikasi.

> [!NOTE]
> Zembil memperbarui dirinya sendiri, jadi `brew upgrade` tidak menyentuhnya kecuali kamu menambahkan `--greedy`. Lihat [Pembaruan](/id/docs/updates/).

## Membuka Zembil

Buka Zembil dari Aplikasi atau lewat Spotlight. Pada kali pertama, panel turun dari atas layar dan tur singkat dimulai: [Pembukaan pertama dan tur](/id/docs/first-launch/).

Sejak itu, tekan <kbd>F1</kbd> untuk menampilkan dan menyembunyikan panel. Jika baris atas keyboard-mu mengatur kecerahan dan volume, tekan <kbd>fn</kbd><kbd>F1</kbd>, atau pilih tombol lain: [Tombol global](/id/docs/global-key/).

Hanya satu salinan Zembil yang berjalan dalam satu waktu. Membukanya lagi saat sedang berjalan akan menurunkan panel.

## Tempat tinggal Zembil

Zembil tidak punya ikon Dock dan tidak punya jendela di pengalih aplikasi. Ia tinggal di bar menu, tempat satu klik pada kelelawar membuka panel bar menu Zembil, dan di notch, yang menunjukkan apa yang sedang dikerjakan tab-tabmu. Lihat [Bar menu](/id/docs/menu-bar/) dan [Notch dan maskot](/id/docs/notch/).

## Izin

Zembil tidak meminta izin khusus apa pun. Tombol global berfungsi tanpa akses Aksesibilitas atau Pemantauan Input, dan tetap berfungsi saat kolom kata sandi sedang memegang keyboard.

Saat perintah yang kamu jalankan di Zembil ingin mengakses folder Desktop, Dokumen, atau Unduhan, disk lepas-pasang atau disk jaringan, jaringan lokal, mikrofon, kamera, atau ingin mengendalikan aplikasi lain, macOS akan bertanya kepadamu dengan menyebut Zembil, karena perintah itu berjalan di dalamnya. Pertanyaannya berbunyi "Perintah yang Anda jalankan di terminal ingin mengakses…". Seperti di terminal mana pun, jawabanmu berlaku untuk setiap perintah yang kamu jalankan di Zembil.

## Mulai saat login

Zembil tidak berjalan sendiri saat kamu masuk ke Mac sampai kamu menyalakan **Buka saat masuk** di Pengaturan → **Umum**. Lihat [Pengaturan](/id/docs/settings/).
