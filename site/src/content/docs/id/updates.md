---
title: Pembaruan
description: Cara Zembil memeriksa dan memasang pembaruan, dan cara memeriksanya secara manual.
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

## Pembaruan otomatis

Zembil mencari versi baru sekali sehari. Jika ada, Zembil mengunduhnya di latar belakang dan memasangnya saat kamu keluar dari Zembil berikutnya. Kamu tidak perlu melakukan apa pun, dan Zembil tidak menanyakan apakah ia boleh memeriksa.

Setiap pembaruan ditandatangani. Zembil memeriksa tanda tangannya sebelum membongkar apa pun, dan menolak pembaruan yang tidak cocok. Daftar versi berasal dari `zembil.halil.works`, sedangkan pembaruannya sendiri dari rilis GitHub proyek ini.

## Saat pembaruan siap

Saat pembaruan selesai diunduh, notch menyebutkannya selama satu menit: **Zembil 1.0.1 siap** dan "Dipasang saat Anda keluar.", dengan dua tombol: Selama suara menyala, pemberitahuan ini memutar suaranya sendiri, Submarine (lihat [Suara](/docs/sounds/)).

- **Mulai Ulang** keluar dari Zembil, memasang pembaruan, dan membuka Zembil lagi.
- **Catatan Rilis** membuka halaman rilis di GitHub, agar kamu bisa melihat apa yang berubah.

Klik pemberitahuannya untuk membuka Tentang Zembil. Jika panel sedang turun saat itu, pemberitahuan menunggu sampai kamu menyembunyikan panel. Ini terbuka di bagian **Tentang** pada jendela pengaturan.

Kamu tidak harus memulai ulang sekarang. Sampai kamu keluar, pembaruan menunggu di tiga tempat:

- Di panel bar menu Zembil, sebagai baris dengan **Mulai Ulang**.
- Di menu klasik, yang terbuka saat kamu mengklik kanan atau Control-klik ikon bar menu, sebagai **Mulai Ulang untuk Memasang Zembil 1.0.1**.
- Di Tentang Zembil, dengan **Mulai Ulang** dan "Zembil 1.0.1 dipasang saat Anda keluar".

![Panel bar menu Zembil dengan baris Zembil 1.0.1 siap dan tombol Mulai Ulang-nya](/img/docs/id/menu-update.webp "Pembaruan menunggu di panel bar menu.")

Jika masih ada perintah yang berjalan di tab-tabmu saat kamu memilih **Mulai Ulang**, Zembil bertanya dulu: "2 perintah masih berjalan. Memulai ulang untuk memasang pembaruan akan menghentikannya." Pilih **Tetap Mulai Ulang**, atau **Batalkan** untuk membiarkannya selesai.

Saat versi baru pertama kali berjalan, notch menampilkan **Zembil diperbarui**, dengan nomor versi barunya.

## Memeriksa secara manual

Pilih **Periksa Pembaruan…**. Pilihan ini ada di tiga tempat:

- bagian bawah panel bar menu Zembil;
- menu klasik ikon bar menu;
- Tentang Zembil, di bawah nomor versi.

Pemeriksaan manual memakai jendela pembaruan standar yang dipakai banyak aplikasi Mac: jendela itu memberitahumu bahwa Zembil sudah versi terbaru, atau menampilkan versi baru beserta catatannya dan menawarkan untuk memasangnya. Selama sebuah pembaruan sudah menunggu kamu keluar, panel bar menu tidak menampilkan item ini: baris dengan **Mulai Ulang** menggantikannya.

Tentang Zembil juga memberitahumu kapan Zembil terakhir memeriksa ("Diperiksa 3 mnt yang lalu") atau bahwa ia sedang memeriksa sekarang. Buka Tentang dari bagian bawah panel bar menu, dari **Tentang Zembil** di menu klasik, atau dari **Tentang** di bilah samping jendela pengaturan.

![Tentang Zembil: versi, Periksa Pembaruan… dengan waktu pemeriksaan terakhir, dan sakelar Unduh dan pasang otomatis](/img/docs/id/about-updates.webp "Tentang Zembil")

## Memasang pembaruan sendiri

Matikan **Unduh dan pasang otomatis** di Tentang Zembil jika kamu lebih suka memilih sendiri kapan memasangnya. Zembil tetap memeriksa sekali sehari, tetapi tidak mengunduh apa pun dengan sendirinya. Saat menemukan versi baru, notch menampilkan **Zembil 1.0.1 tersedia** dan "Pasang kapan saja.":

- **Lihat Pembaruan** membuka jendela pembaruan dengan catatan rilis dan tombol pasang.
- **Nanti** menyingkirkan pemberitahuan. Panel bar menu Zembil tetap menyimpan baris **Zembil 1.0.1 tersedia** dengan **Lihat Pembaruan**, dan menu klasik menyimpan item dengan nama yang sama, untuk saat kamu siap.

Sakelar ini milik sistem pembaruan, bukan milik pengaturan Zembil, jadi file yang disimpan **Ekspor** di bagian bawah bilah samping pengaturan tidak membawanya.

## Homebrew

Jika kamu memasang Zembil dengan Homebrew, Zembil tetap memperbarui dirinya sendiri seperti dijelaskan di sini. Itulah sebabnya `brew upgrade` tidak menyentuhnya; `brew upgrade --greedy` memperbaruinya lewat Homebrew juga. Kedua cara memasang aplikasi bertanda tangan yang sama.
