---
title: Pemecahan masalah dan FAQ
description: Jawaban saat sesuatu tidak berjalan seperti yang kamu harapkan.
section: help
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/hotkey.md; docs/v2/updates.md; docs/v2/agents.md; docs/v2/accounts.md; docs/v2/settings.md (login item); site: src/i18n/messages/en.json (faq).
-->

## F1 tidak melakukan apa-apa

- **Baris atas keyboard-mu mengatur kecerahan dan suara.** Di banyak Mac memang begitu. Tekan <kbd>fn</kbd><kbd>F1</kbd>, atau nyalakan **Gunakan tombol F1, F2, dll. sebagai tombol fungsi standar** di Pengaturan Sistem → Papan Ketik → Pintasan Papan Ketik… → Tombol Fungsi. Jika Mac-mu memerlukan <kbd>fn</kbd>, Pengaturan → **Pintasan** menyebutkannya di bawah tombol: "Di Mac ini, tekan bersama fn".
- **Zembil memakai F2.** Jika aplikasi lain sudah memegang F1 saat kamu pertama kali membuka Zembil, Zembil mengambil F2 sebagai gantinya dan menyebutkannya: "Zembil memakai F2". Tekan <kbd>F2</kbd>, atau pilih tombol lain di Pengaturan → **Pintasan**.
- **Aplikasi lain juga memakai F1.** Zembil lalu menampilkan "F1 dipakai oleh app lain" di notch, di panel bar menunya, dan di Pengaturan → **Pintasan**. F1 mungkin membuka kedua aplikasi sekaligus. Klik **Pakai F2** (ditawarkan kecuali F2 juga sudah dipakai), atau **Ubah Pintasan…** untuk menekan tombol pilihanmu sendiri.
- **Sistem menolak tombolnya.** Zembil menampilkan "F1 tidak dapat didaftarkan" dengan nomor kesalahan. Pilih tombol lain di Pengaturan → **Pintasan**.
- **Zembil tidak sedang berjalan.** Cari itemnya di bar menu. Jika tidak ada, buka Zembil dari folder Aplikasi.

Beberapa aplikasi menangkap tombol dengan cara yang tidak bisa dilihat aplikasi lain. Jika F1 tetap tidak melakukan apa-apa, pilih tombol lain. Selengkapnya di [Tombol global](/id/docs/global-key/).

## Panel turun di layar yang salah

Panel turun di layar tempat penunjuk berada. Sembunyikan panel, pindahkan penunjuk ke layar yang kamu inginkan, lalu tekan <kbd>F1</kbd> lagi.

## Panel tidak hilang saat saya mengklik di tempat lain

Itu disengaja: panel tetap turun sampai kamu menyembunyikannya, agar kamu bisa memantau sebuah perintah sambil bekerja di aplikasi lain. Tekan <kbd>F1</kbd> lagi, atau klik **Sembunyikan Zembil** di panel bar menu. Jika kamu ingin panel menyingkir sendiri, lihat [Menampilkan dan menyembunyikan](/id/docs/panel/#menampilkan-dan-menyembunyikan).

Panel juga hilang saat kamu menutup tab terakhirnya. Tab baru sudah menunggu saat panel turun berikutnya.

## Teks sulit dibaca di atas desktop saya

Buka Pengaturan → **Panel**. Naikkan **Opasitas**, atau atur **Latar** ke **Pekat**. **Kontras teks** di bawahnya menunjukkan seberapa mudah teks dibaca; di bawah 7:1 muncul tanda peringatan. Lihat [Panel](/id/docs/panel/).

## Notch tidak menampilkan apa-apa

- **Panel sedang turun.** Pulau menunjukkan apa yang dikerjakan tab-tabmu selama panel tersembunyi. Selama panel turun, tab-tabnya sendiri yang menunjukkannya.
- **Status dimatikan.** Nyalakan **Tampilkan status saat panel tersembunyi** di Pengaturan → **Notch**.
- **Perintahnya singkat.** Perintah yang lebih singkat dari **Waktu minimum** (awalnya 10 detik) tidak pernah sampai ke notch. Turunkan nilainya di Pengaturan → **Notch**, hingga 0.
- **Kartu dimatikan.** Dengan **Tetap terbuka** diatur ke **Mati**, tidak ada kartu yang terbuka sendiri: hasilnya tampil dalam beberapa kata di samping notch sesaat. Arahkan penunjuk ke pulau untuk melihat lebih banyak.
- **Layarmu tidak punya notch.** Zembil menampilkan kapsul kecil di bar menu sebagai gantinya, selama **Tampilkan di bar menu tanpa notch** menyala.

Selengkapnya di [Notch dan maskot](/id/docs/notch/).

## Agen tidak dikenali

Zembil mengenal agen-agen yang tercantum di [Claude Code dan agen lainnya](/id/docs/ai-agents/). Zembil mengenalinya dari perintah yang kamu ketik, program yang berjalan di tab, dan judul jendela yang diatur agen. Beberapa hal bisa menyembunyikan agen:

- **Skrip milikmu yang memulainya.** Zembil melihat skripnya, bukan agennya. Zembil tetap bisa mengenalinya dari judul jendela yang diatur agen, dan Claude Code dari laporannya sendiri.
- **Agen berjalan di dalam tmux atau screen, atau di komputer lain lewat ssh.** Zembil melihat tmux, screen, atau ssh di tab, jadi agennya mungkin tidak dikenali.
- **Agen itu tidak ada di daftar.** Zembil tetap menunjukkan kapan perintahnya mulai, berapa lama berjalan, dan bagaimana berakhirnya.

Jika tab menampilkan agennya tetapi tidak pernah berubah menjadi **menunggu**: beberapa agen bertanya hanya dengan membunyikan bel terminal atau di dalam layarnya sendiri, dan Zembil tidak bisa membaca pertanyaan seperti itu.

## Angka di dasbor tampak salah

Total token di [dasbor agen](/id/docs/agents-dashboard/) Zembil biasanya berbeda dari Stats di `/usage` Claude Code. Keduanya benar tentang hal yang berbeda:

- **Claude Code menghitung satu jawaban lebih dari sekali.** File-filenya menyimpan satu baris untuk setiap bagian jawaban (sedikit teks, satu pemanggilan alat), dan setiap baris mengulang angka jawaban itu. Stats-nya menjumlahkan setiap baris: menurut pengukuran kami sekitar 2,3 kali jumlah jawaban yang sebenarnya. Zembil menghitung setiap jawaban sekali.
- **Claude Code tidak menyertakan agen workflow.** Zembil juga menghitung agen yang dimulai oleh workflow.
- **Claude Code menghapus transkrip lama, setelah 30 hari kecuali kamu mengubahnya, tetapi Stats-nya tetap menyimpan totalnya.** Zembil menghitung apa yang ditemukannya di file-file di Mac-mu. Zembil menyimpan angka dari file yang kemudian dihapus Claude Code, tetapi hari-hari yang dihapus sebelum Zembil pertama kali membacanya tidak ada di **Semua waktu**-nya.

Dua hal lagi yang perlu diketahui:

- Biayanya adalah perkiraan menurut harga daftar API. Langganan tidak diperhitungkan.
- Cursor tidak menyimpan jumlah token di disk, jadi Zembil hanya menampilkan sesinya dan waktu aktifnya.

## Zembil tidak terbuka saat login

- Pastikan **Buka saat masuk** menyala di Pengaturan → **Umum**.
- Jika tertulis **Menunggu persetujuan Anda di Pengaturan Sistem.**, klik **Buka Item Masuk…** lalu izinkan Zembil di sana.
- Saat login, Zembil mulai dengan tenang: tidak ada panel yang turun, hanya itemnya yang muncul di bar menu. Tekan <kbd>F1</kbd> untuk menurunkan panel.
- macOS membuka salinan Zembil tempat kamu menyalakan sakelarnya. Jika sekarang kamu memakai salinan lain, matikan lalu nyalakan lagi sakelarnya di salinan itu.

Selengkapnya di [Pengaturan](/id/docs/settings/).

## Pembaruan tidak terpasang

Zembil mencari versi baru sekali sehari, mengunduhnya di latar belakang, dan memasangnya saat kamu keluar dari Zembil. Jadi pembaruan menunggu sampai kamu keluar:

- Notch menampilkan "Zembil 1.0.1 siap" (dengan nomor versi baru). Klik **Mulai Ulang** untuk memasangnya sekarang. Jika ada perintah yang berjalan, Zembil bertanya dulu, karena memulai ulang akan menghentikannya.
- Selama panel turun, pulau tersembunyi; pemberitahuannya datang saat kamu menyembunyikan panel. Panel bar menu Zembil juga menampilkan pembaruan itu, dengan **Mulai Ulang**.
- Jika **Unduh dan pasang otomatis** dimatikan (di **Tentang**), notch menampilkan "Zembil 1.0.1 tersedia" dengan **Lihat Pembaruan** dan **Nanti**.

Untuk memeriksa secara manual, klik **Periksa Pembaruan…** di panel bar menu Zembil atau di **Tentang**.

Jika kamu memasang Zembil dengan Homebrew, Zembil tetap memperbarui dirinya sendiri. `brew upgrade` tidak menyentuhnya. Selengkapnya di [Pembaruan](/id/docs/updates/).

## Apakah Zembil gratis?

Ya. Zembil adalah open source dengan lisensi Apache 2.0. Nama Zembil, ikon, dan maskotnya tidak tercakup dalam lisensi itu.

## Mengapa tidak ada di Mac App Store?

Terminal harus menjalankan shell aslimu, dan sandbox App Store tidak mengizinkannya. Karena itu Zembil hadir dari GitHub, ditandatangani dengan Developer ID dan dinotarisasi oleh Apple, sehingga terbuka seperti aplikasi Mac lainnya.
