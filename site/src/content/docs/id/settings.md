---
title: Pengaturan
description: Buka pengaturan, kenali isinya, dan pindahkan ke Mac lain.
section: app
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/settingswindow.md; docs/v2/settings.md; preview/Sources/SettingsKit; preview/Sources/LoginItemKit; preview/Sources/LocaleKit.
Pictures: settings-general (how to make them: site/PICTURES.md).
-->

Pengaturan Zembil terbuka di jendelanya sendiri, dengan bagian-bagiannya di bilah samping kiri. Tidak ada tombol Simpan: setiap perubahan langsung berlaku, dan Anda melihatnya saat membuatnya.

## Membuka pengaturan

- Tekan <kbd>⌘</kbd><kbd>,</kbd> saat panel sedang turun.
- Atau klik ikon roda gigi di bilah atas panel.
- Atau klik item Zembil di bar menu lalu pilih **Pengaturan**.

Jendela pengaturan berdiri sendiri: membukanya tidak menurunkan panel, dan panel bersembunyi serta muncul lagi menurut aturannya sendiri selama jendela tetap terbuka. Jendela terbuka di layar tempat Anda bekerja, pada bagian yang terakhir Anda pilih, dan mengingat ukurannya. Zembil tetap tidak punya ikon Dock; jika jendela tertutup app lain, roda gigi, <kbd>⌘</kbd><kbd>,</kbd>, atau **Pengaturan** membawanya ke depan lagi.

Tutup dengan tombol merahnya, <kbd>⌘</kbd><kbd>W</kbd>, atau <kbd>Esc</kbd>. Jendela tampil terang atau gelap sesuai pengaturan Mac Anda; warna aksen kontrolnya berasal dari tema terminal Anda.

## Bagian

Klik bagian di bilah samping, bergerak di sana dengan tombol panah, atau tekan <kbd>⌘</kbd><kbd>1</kbd> sampai <kbd>⌘</kbd><kbd>9</kbd>:

| ⌘ | Bagian | Isinya | Selengkapnya |
|---|---|---|---|
| ⌘1 | **Tampilan** | Tema, font, ukuran teks, spasi baris, judul tab | [Tema dan tampilan](/id/docs/themes/) |
| ⌘2 | **Panel** | Posisi, ukuran, sudut, latar, opasitas | [Panel](/id/docs/panel/) |
| ⌘3 | **Pintasan** | Tombol global, dan pintasan milik aplikasi | [Tombol global](/id/docs/global-key/), [Pintasan keyboard](/id/docs/shortcuts/) |
| ⌘4 | **Notch** | Apa yang ditampilkan pulau, maskot | [Notch dan maskot](/id/docs/notch/) |
| ⌘5 | **Suara** | Suara untuk setiap peristiwa, volume | [Suara](/docs/sounds/) |
| ⌘6 | **Tautan pintar** | Jalur dan tautan pintar, petunjuk, ⌘-klik pada folder, editor untuk ⌘O | [Jalur dan tautan pintar](/docs/smart-paths/) |
| ⌘7 | **Akun Claude** | Peralihan akun, kartu akun, item bar menu, peralihan otomatis dan aturannya | [Akun Claude](/docs/claude-accounts/) |
| ⌘8 | **Umum** | Bahasa, buka saat masuk | Di bawah |
| ⌘9 | **Tentang** | Versi, pembaruan, dan ucapan terima kasih | [Pembaruan](/docs/updates/) |

Di bagian bawah bilah samping, terlihat dari setiap bagian: **Ekspor** dan **Impor** (lihat di bawah), serta **Tur**, yang memulai tur lagi.

> [!TIP]
> <kbd>Tab</kbd> berpindah di antara kontrol. Pada penggeser, tombol panah menggesernya, klik dua kali mengembalikannya ke nilai awal, dan klik pada angkanya memungkinkanmu mengetik nilai.

## Umum

![Bagian Umum di jendela pengaturan, dengan Bahasa dan Buka saat masuk](/img/docs/id/settings-general.webp "Pengaturan → Umum")

- **Bahasa**: **Sistem** mengikuti bahasa Mac-mu, atau pilih salah satu dari 20 bahasa Zembil. Bahasa baru tampil saat Zembil dibuka berikutnya: Zembil tidak pernah memulai ulang dengan sendirinya, karena keluar akan menghentikan perintah yang berjalan di tab-tabmu.
- **Buka saat masuk**: memulai Zembil saat kamu masuk ke Mac. Lihat di bawah.

Pilihan pembaruan tidak ada di sini, melainkan di **Tentang**: lihat [Pembaruan](/id/docs/updates/).

## Buka saat masuk

Nyalakan **Buka saat masuk**, dan Zembil mulai saat kamu masuk ke Mac. Ia mulai dengan tenang: tidak ada yang muncul di layar, itemnya menunggu di bar menu, dan <kbd>F1</kbd> berfungsi seperti biasa. Sakelar ini mati sampai kamu menyalakannya.

Sakelar ini menampilkan apa yang dikatakan macOS, bukan pengaturan milik Zembil sendiri. Jika kamu menghapus Zembil dari item masuk di Pengaturan Sistem, sakelarnya juga ikut mati di sini.

Kadang macOS ingin kamu mengizinkan item masuk lebih dulu. Maka sakelar tetap menyala dan bertuliskan **Menunggu persetujuan Anda di Pengaturan Sistem.** Klik **Buka Item Masuk…** lalu izinkan Zembil di daftar yang terbuka. Baris itu hilang begitu macOS melaporkan persetujuannya.

Jika macOS menolak perubahan, sebuah baris dengan tanda peringatan bertuliskan **Tidak dapat menambahkan Zembil ke Item Masuk.** atau **Tidak dapat menghapus Zembil dari Item Masuk.** Coba sakelarnya lagi.

## Memindahkan pengaturan ke Mac lain

Semua pengaturanmu muat dalam satu file kecil yang bisa kamu bawa ke Mac lain, atau simpan sebagai cadangan.

**Ekspor:**

1. Klik **Ekspor** di bagian bawah bilah samping pengaturan.
2. Pilih tempat menyimpan file. Zembil menyarankan nama dengan tanggal hari ini, seperti `Pengaturan Zembil 2026-12-18.json`.

**Impor:**

1. Di Mac lain, klik **Impor** dan pilih filenya. Atau seret file dari Finder ke pengaturan: tepinya menyala dan bagian bawahnya bertuliskan **Lepaskan file pengaturan**.
2. Membaca file belum mengubah apa pun. Sebuah kartu menunjukkan apa yang akan diubah file itu, seperti **Tema** Wombat → Nord, dan apa saja yang tidak bisa dipakai di Mac ini.
3. Klik **Terapkan** untuk memakai pengaturan dari file, atau **Batalkan** untuk membiarkan semuanya seperti semula. Menutup pengaturan juga membatalkan.

Setelah **Terapkan**, kartu menyebutkan berapa pengaturan yang berubah, dan **Urungkan** tetap tersedia selama 20 detik. **Urungkan** hanya mengembalikan apa yang diubah file itu: pengaturan yang kamu ubah sendiri setelahnya tetap seperti yang kamu atur.

File itu berisi pengaturanmu dan tidak ada apa pun tentang dirimu: tidak ada folder, nama tab, atau nama Mac-mu.

> [!NOTE]
> Jika Mac lain tidak punya sesuatu yang disebut di file, pengaturan itu tetap seperti semula dan kartu menyebutkannya. Misalnya font yang tidak terpasang di sana, suara yang tidak ada di Mac itu, atau tombol global yang tidak diberikan sistem kepada Zembil.

Zembil hanya membaca file pengaturannya sendiri. Zembil menolak file yang bukan file pengaturannya ("Ini bukan file pengaturan Zembil.") atau yang lebih besar dari 1 MB. File dari versi Zembil yang lebih baru juga bisa dipakai: pengaturan yang dikenal versi ini dibaca, dan sisanya dilewati.

## Yang tidak ikut pindah

Beberapa hal milik satu Mac saja dan tetap di sana:

- **Bahasa**
- **Buka saat masuk**
- Akun Claude yang kamu simpan dan urutannya. Pengaturan akunnya sendiri, seperti aturan beralih otomatis, ikut pindah.
- Pilihan pembaruan di **Tentang**
