---
title: Kartu pratinjau
description: Lihat isi file tanpa meninggalkan terminal, dan lakukan suntingan cepat.
section: terminal
order: 5
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/smartcard.md ("Films and sounds", "PDF and web pages", "Markdown", "Every file in Finder"); preview/Sources/SmartCardKit; preview/Sources/MarkdownKit; preview/Sources/smart-demo/main.swift.
Pictures: smart-card (how to make them: site/PICTURES.md).
-->

Saat sebuah perintah atau agen mencetak nama file, kamu bisa melihat isinya tanpa meninggalkan terminal. Kartu pratinjau terbuka di dalam panel, di samping nama yang kamu klik. Kartu ini tidak pernah menutupi nama itu dan tidak pernah mengubah ukuran terminal.

## Membuka kartu

- <kbd>⌘</kbd>-klik file yang dicetak sebuah perintah: kode sumber, teks, Markdown, tabel, log. (Gambar dan PDF terbuka di Pratinjau, dan tautan web di browser.)
- Folder terbuka di Finder saat kamu <kbd>⌘</kbd>-klik. Untuk melihat isinya di kartu, <kbd>⌥</kbd><kbd>⌘</kbd>-klik folder itu. Atau atur **Command-klik folder** ke **Tampilkan pratinjau** di Pengaturan → **Tautan pintar**, dan <kbd>⌘</kbd>-klik biasa akan menampilkan kartu.
- <kbd>⌘</kbd>-klik kanan file atau folder lalu pilih **Lihat Cepat**. (Untuk gambar dan PDF, menu ini menawarkan **Buka di Pratinjau**.)
- <kbd>⌘</kbd><kbd>Y</kbd> mendaftar setiap jalur dan tautan di layar. Tekan <kbd>Space</kbd> untuk melihat yang dipilih di kartu.

![Kartu pratinjau di samping terminal, menampilkan file TypeScript dengan tombol Edit dan VS Code di kepalanya](/img/docs/id/smart-card.webp "Kartu pratinjau")

Cara jalur ditemukan dan diperiksa, serta petunjuk yang kamu lihat saat mengarahkan penunjuk ke jalur: [Jalur dan tautan pintar](/id/docs/smart-paths/).

## Yang ditampilkan kartu

| File | Di kartu |
|---|---|
| Kode dan teks | Teks dengan nomor baris, kode berwarna. Jika perintah menyebut sebuah baris (`app.ts:45`), baris itu ditandai. |
| Markdown | **Tampilan** menampilkannya dalam bentuk jadi, yang bisa kamu gulir dan pilih teksnya. **Sumber** menampilkan teksnya. File Markdown di atas 2 MB terbuka sebagai teks. |
| CSV dan TSV | **Tampilan** menampilkan tabel hingga 1.000 baris. **Sumber** menampilkan teksnya. |
| File di atas 12 MB | 5.000 baris terakhir, atau 5.000 baris di sekitar baris yang disebut. Hanya baca. |
| Gambar | Gambarnya, selebar kartu. |
| Video dan audio | Pemutar dengan tombol putar, waktu, bilah yang bisa diklik atau diseret, dan tombol bisukan. Tidak ada yang diputar sampai kamu menekan tombol putar. |
| PDF | Halaman-halamannya, yang bisa kamu gulir, perbesar, dan pilih teksnya. Tautan web terbuka di browser. PDF yang terkunci meminta kata sandinya. |
| Halaman web (HTML) | **Tampilan** menampilkan halamannya, lengkap dengan tombol, formulir, dan skrip yang berfungsi. **Sumber** menampilkan teksnya. |
| Dokumen Office dan file lain | Pratinjau dari Lihat Cepat macOS. |
| Folder | 12 entri terbaru dengan ukuran dan umurnya, lalu berapa banyak sisanya. File tersembunyi tidak ditampilkan. Klik dua kali sebuah entri untuk membukanya di kartu yang sama. |

Kartu memakai tema dan font terminalmu.

Beberapa pratinjau tidak digambar oleh Zembil, melainkan oleh ekstensi Lihat Cepat dari macOS atau dari aplikasi lain, misalnya untuk font, arsip, atau file 3D. Pratinjau ini tidak bisa digulir di kartu. Saat kamu mencobanya, kartu bertuliskan **Tidak bisa digulir di sini · Tampilkan di Finder**: klik **Tampilkan di Finder** di kepala kartu lalu buka filenya dari sana.

## Video dan audio

Klik tombol putar atau gambarnya untuk memutar, dan klik lagi untuk menjeda. Setelah kartu memegang tombol, <kbd>Space</kbd> memutar dan menjeda, <kbd>←</kbd> dan <kbd>→</kbd> mundur dan maju 5 detik, dan <kbd>M</kbd> membisukan.

Video tidak pernah diputar saat tidak terlihat. Saat kamu menyembunyikan panel, video dijeda, dan posisinya masih sama saat panel kembali. Menutup kartu menghentikannya, begitu juga pindah ke tab lain.

Format yang tidak bisa diputar macOS, seperti WebM dan MKV, menampilkan pratinjau Lihat Cepat sebagai gantinya.

## Markdown

Zembil menggambar file Markdown sendiri. Teksnya bisa digulir dengan roda mouse dan trackpad dan, setelah kartu memegang tombol, dengan tombol-tombol di bawah.

- **Gambar** di Mac-mu yang disebut teks tampil di tempatnya. Untuk gambar di internet, kartu bertuliskan **Halaman ini memuat konten dari internet**; sampai kamu mengklik **Muat**, yang kamu lihat adalah deskripsinya.
- **Tautan** ke alamat web terbuka di browser. Tautan ke file lain di disk-mu terbuka di kartu.
- **Blok kode** yang menyebut bahasanya tampil berwarna. Diagram, seperti Mermaid, dan rumus tidak digambar: kamu melihat kodenya.
- **Mencari teks** dengan <kbd>⌘</kbd><kbd>F</kbd> berfungsi di **Sumber**.

## Halaman web

File HTML dari disk-mu berfungsi di kartu seperti di browser: kamu bisa menekan tombolnya, mengisi formulirnya, dan memutar videonya. Jika perintah menyebut sebuah baris (`index.html:42`), kartu terbuka pada baris itu di **Sumber**.

- **Tidak ada yang diambil dari internet dengan sendirinya.** Jika sebuah halaman merujuk ke internet, kartu bertuliskan **Halaman ini memuat konten dari internet** dan tidak memuat apa pun sampai kamu mengklik **Muat**. Halaman hanya bisa membaca file di foldernya sendiri.
- **Tautan** ke alamat web terbuka di browser. Tautan ke file lain di disk-mu terbuka di kartu.
- **Tombol keyboard**: klik di dalam halaman dan halaman itu menerima ketikanmu, jadi kamu bisa mengisi kolom-kolomnya. <kbd>Esc</kbd> menutup kartu.

## Ukuran, pelipatan baris, dan posisi

- **Lebar**: kartu berisi teks atau kode terbuka selebar yang dibutuhkan baris terpanjang file, sampai sekitar tiga perempat terminal. Gambar, folder, dan tabel tetap memakai ukurannya sendiri.
- **Baris panjang**: tombol bulat dengan panah return di kepala kartu, atau <kbd>⌥</kbd><kbd>Z</kbd> setelah kartu memegang tombol, mematikan dan menyalakan pelipatan baris. Tanpa pelipatan, baris panjang tetap utuh dan kamu menggulir ke samping. Zembil mengingat pilihanmu untuk kartu berikutnya.
- **Ukuran**: seret tepi atau sudut mana pun dari kartu. Kartu teks atau kode yang ukurannya kamu ubah memakai ukuran itu untuk kartu-kartu berikutnya sampai kamu keluar dari Zembil.
- **Posisi**: seret kartu dari kepalanya (bukan dari tombolnya) untuk memindahkannya. Kartu tetap di sana selama terbuka; kartu berikutnya ditempatkan lagi di samping namanya.

## Ketikan tetap di terminal

Kartu tidak mengambil tombol apa pun sampai kamu mengkliknya. Sampai saat itu, semua yang kamu ketik diteruskan ke program di terminal seperti sebelumnya, dan kepala kartu bertuliskan **Tombol ke terminal**. Jadi kartu tidak pernah mengambil tombol yang sedang ditunggu Claude Code atau shell-mu.

Klik kartunya, dan kepalanya bertuliskan **Spasi · Esc menutup**, atau **Spasi memutar · Esc menutup** untuk video atau audio. (Kartu yang sempit tidak punya ruang untuk tulisan ini.) Sekarang tombol-tombol menjadi milik kartu. Selama kamu tidak sedang mengedit, fungsinya begini:

| Tombol | Fungsinya |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> <kbd>Page Up</kbd> <kbd>Page Down</kbd> <kbd>Home</kbd> <kbd>End</kbd> | Menggulir |
| <kbd>⌘</kbd><kbd>F</kbd> | Mencari teks di file |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Menyalin, memilih semua |
| <kbd>⌥</kbd><kbd>Z</kbd> | Lipat baris panjang atau tidak |
| <kbd>⌘</kbd><kbd>O</kbd> | Membuka file di editormu |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Menampilkan file di Finder |
| <kbd>Space</kbd> atau <kbd>Esc</kbd> | Menutup kartu (untuk video atau audio, <kbd>Space</kbd> memutar dan menjeda) |
| <kbd>Return</kbd> atau huruf | Menutup kartu dan meneruskan tombolnya ke program |
| <kbd>⌘</kbd><kbd>W</kbd> | Menutup kartu (bukan tabnya) |

## Membukanya di tempat lain

Tombol di kepala kartu tergantung pada filenya:

- **VS Code** (<kbd>⌘</kbd><kbd>O</kbd>) membuka file di editormu, pada barisnya. Tombol ini tetap bernama begitu, tetapi yang dibuka adalah editor yang dipilih di **Editor untuk ⌘O** di Pengaturan → **Tautan pintar**.
- **Buka di Pratinjau** untuk gambar dan PDF.
- **Buka di Browser** untuk halaman web.
- **Tampilkan di Finder** (<kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd>) untuk setiap file dan folder: tombol dengan tulisan ini, atau tombol folder bulat di samping **✕**.
- **✕** menutup kartu.

Di kartu yang sempit, tombol-tombol menampilkan simbol, bukan tulisan. Arahkan penunjuk ke salah satunya untuk membaca fungsinya.

## Mengedit dan menyimpan

Untuk perbaikan cepat kamu tidak butuh editor:

1. Klik **Edit**, atau klik dua kali sebuah baris. Kursor pindah ke baris itu.
2. Mengetiklah. Titik di samping nama file berarti ada perubahan yang belum disimpan.
3. Tekan <kbd>⌘</kbd><kbd>S</kbd> atau klik **Simpan**.

<kbd>⌘</kbd><kbd>Z</kbd> mengurungkan dan <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> mengulangi. Tidak ada yang disimpan sampai kamu menekan <kbd>⌘</kbd><kbd>S</kbd>. <kbd>Esc</kbd> menghentikan pengeditan, dan bertanya dulu jika ada yang belum disimpan.

File di atas 12 MB hanya bisa dibaca.

## Saat agen mengubah file

Agen sering menulis ke file yang sedang kamu lihat. Kartu ikut menyesuaikan:

- **Tanpa perubahan yang belum disimpan:** kartu mengikuti file di disk dan menyorot sekilas baris pertama yang berubah (**Diperbarui · baris 12**).
- **Ada perubahan yang belum disimpan:** kartu bertuliskan **Berubah di disk** dan menawarkan **Muat Ulang**. Muat Ulang memuat versi baru, dan <kbd>⌘</kbd><kbd>Z</kbd> mengembalikan suntinganmu sendiri jika kamu menginginkannya.
- **Kamu tetap menekan Simpan:** Zembil tidak menimpa file yang lebih baru. Kartu bertuliskan **Tidak disimpan: ada versi lebih baru di disk**. Muat ulang, lalu lakukan perubahanmu lagi.
- **File dihapus atau dipindahkan:** kartu bertuliskan **File sudah tidak ada**.

Markdown dalam bentuk jadi, halaman web, PDF, atau video yang berubah menampilkan versi barunya dan tetap di posisi yang sama.

File di atas 12 MB tidak diikuti. Buka kartunya lagi untuk melihat baris baru.

## Menutup kartu

- Setelah kartu memegang tombol, tekan <kbd>Esc</kbd> atau <kbd>⌘</kbd><kbd>W</kbd>. (Sebelum kamu mengklik kartu, <kbd>⌘</kbd><kbd>W</kbd> menutup bagian seperti biasa.)
- Klik **✕**.
- Klik di mana saja di terminal di luar kartu. Klik itu hanya menutup kartu; programnya tidak menerimanya.

Jika ada perubahan yang belum disimpan, kartu bertanya dulu: **Perubahan belum disimpan**, dengan **Simpan**, **Buang**, dan **Batalkan**. <kbd>Return</kbd> menyimpan, <kbd>Esc</kbd> membatalkan. Zembil menanyakan hal yang sama sebelum kamu menutup bagian atau tab asal file itu, dan sebelum kamu keluar.

Menyembunyikan panel mempertahankan kartu dan suntinganmu. Keduanya kembali saat panel turun, dan video yang tadi diputar dalam keadaan dijeda.
