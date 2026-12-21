---
title: Jalur dan tautan pintar
description: Buka file, folder, dan tautan yang muncul di terminal dengan ⌘-klik.
section: terminal
order: 4
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/smart.md; docs/v2/smartcard.md (the ⌘Y list); preview/Sources/SmartKit (SmartKitStrings,
SmartRouter, SmartScope, Editors); preview/Sources/SettingsKit/Sections/GeneralSection.swift (SmartLinksRow, SmartChoiceRows).
Pictures: smart-list, settings-smart-links (how to make them: site/PICTURES.md).
-->

Perintah dan agen terus-menerus mencetak nama file, folder, dan alamat web. Di Zembil kamu bisa membukanya langsung dari tempatnya, dengan <kbd>⌘</kbd>. Tanpa <kbd>⌘</kbd>, tidak ada yang berubah: setiap klik dan tombol diteruskan ke program di terminal seperti sebelumnya.

## ⌘-klik jalur atau tautan

Tahan <kbd>⌘</kbd> dan gerakkan penunjuk ke atas sebuah jalur atau alamat web. Zembil memeriksa bahwa file atau folder itu benar-benar ada, lalu menandainya: diwarnai dengan garis bawah, penunjuk berubah menjadi tangan, dan keping kecil di ujung baris menampilkan jalur lengkapnya serta apa yang akan terjadi jika diklik. Teks yang hanya mirip jalur, atau file yang tidak ada, tidak ditandai.

Klik, sambil tetap menahan <kbd>⌘</kbd>:

| Yang kamu klik | Yang terjadi |
|---|---|
| Tautan web (http atau https) | Terbuka di browser di latar belakang, jadi kamu tetap di terminal. |
| Gambar atau PDF | Terbuka di Pratinjau. |
| Folder | Terbuka di Finder (bisa kamu ubah, lihat [Folder](#folder)). |
| File lainnya | Terbuka di [kartu pratinjau](/id/docs/preview-card/), di dalam terminal. |
| Aplikasi, program, atau bundel proyek seperti `.xcodeproj` | Hanya ditampilkan di Finder, tidak pernah dijalankan. |
| Tautan jenis lain | Zembil bertanya dulu: "Buka tautan ini?", dengan alamatnya dan aplikasi yang akan membukanya. |

Tautan web juga bertanya dulu jika alamatnya bisa menipumu: berisi nama pengguna atau kata sandi, namanya memakai huruf yang mirip huruf lain, atau teks yang kamu lihat menyebut situs yang berbeda dari yang akan dibuka.

Tautan yang bisa menjalankan kode, seperti `javascript:` atau `smb:`, tidak pernah dibuka: kepingnya bertuliskan "tidak dibuka: tautan jenis ini dapat menjalankan kode".

Zembil menemukan jalur dalam banyak bentuk: dengan nomor baris (`src/app.ts:12:3`), di dalam tanda kutip atau Markdown, terpotong di dua baris, alamat `file://`, dan jalur `a/` dan `b/` dari git diff. Jalur relatif dicari dari folder tempat shell-mu berada, dan dari folder program yang berjalan di dalamnya.

## Membuka file di editormu

Tahan <kbd>⌘</kbd> di atas sebuah file lalu tekan <kbd>O</kbd> (<kbd>⌘</kbd><kbd>O</kbd>). File terbuka di editormu pada baris yang disebut terminal.

Zembil mengenal Visual Studio Code, Cursor, Zed, Sublime Text, Nova, BBEdit, Xcode, dan TextEdit. Zembil memakai yang kamu pilih di **Editor untuk ⌘O** di Pengaturan → **Tautan pintar**; jika editor itu tidak terpasang, yang pertama dari daftar ini yang terpasang. TextEdit membuka file tanpa melompat ke barisnya.

Pada tautan, <kbd>⌘</kbd><kbd>O</kbd> diteruskan ke program di terminal seperti biasa.

## Menu: ⌘-klik kanan

Tahan <kbd>⌘</kbd> dan klik kanan jalur atau tautan yang ditandai untuk membuka menunya. Isinya tergantung pada apa yang kamu klik:

- **File**: **Lihat Cepat** (kartu pratinjau), **Buka di Visual Studio Code pada baris 12** (dengan nama editormu, dan barisnya jika terminal menyebut satu), **Tampilkan di Finder**, **Salin Jalur**
- **Folder**: **Lihat Cepat**, **Buka di Finder**, **Tab Baru di Sini**, **Salin Jalur**
- **Gambar atau PDF**: **Buka di Pratinjau**, **Tampilkan di Finder**, **Salin Jalur**
- **Aplikasi**: **Tampilkan di Finder**, **Salin Jalur**
- **Tautan**: **Buka di Browser**, **Salin Tautan**

Jika kamu sudah memilih teks, **Salin** muncul paling atas. Pakai panah dan <kbd>Return</kbd> untuk memilih, <kbd>Esc</kbd> untuk menutup. Klik kanan biasa, tanpa <kbd>⌘</kbd>, tetap menampilkan menu terminal yang biasa.

## Semua yang ada di layar: ⌘Y

<kbd>⌘</kbd><kbd>Y</kbd> mendaftar setiap file, folder, dan tautan di layar di tepi kanan terminal, di bawah **Di layar**. File dan folder yang berubah dalam 10 menit terakhir muncul lebih dulu di bawah **Baru berubah**, lalu **Lainnya**, lalu **Tautan**.

- <kbd>↑</kbd> dan <kbd>↓</kbd> berpindah di dalam daftar.
- <kbd>Space</kbd> menampilkan atau menyembunyikan pratinjau file yang dipilih di samping daftar.
- <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> menampilkan file yang dipilih di Finder.
- <kbd>Return</kbd> melakukan tindakan utamanya: file kode dan teks terbuka di editormu, gambar dan PDF di Pratinjau, tautan di browser, sedangkan folder dan file lainnya ditampilkan di Finder.
- <kbd>Esc</kbd> atau <kbd>⌘</kbd><kbd>Y</kbd> sekali lagi menutup daftar. Mengetik huruf juga menutupnya, dan hurufnya diteruskan ke program.

![Daftar Di layar di tepi kanan terminal, berisi file dan tautan yang ditemukan di layar](/img/docs/id/smart-list.webp "Daftar ⌘Y")

## Lewat ssh dan di program lain

Zembil memeriksa jalur di Mac-mu, jadi ia berhati-hati jika jalur itu mungkin milik komputer lain:

- **ssh, mosh, et, kubectl, docker, podman, orb, dan limactl**: hanya tautan web yang ditandai, dan kepingnya menyebut nama programnya, misalnya "ssh · hanya tautan". Jalur di sana ada di mesin lain. Hal yang sama berlaku saat shell-mu menyatakan foldernya ada di komputer lain.
- **tmux**: hanya jalur lengkap (`/…` dan `~/…`) yang ditandai, karena Zembil tidak bisa tahu folder mana yang dipakai sebuah bagian tmux.
- **Program lain di depan**, seperti vim atau psql: jalur ditandai dengan "lokal:" di kepingnya, sebagai pengingat bahwa jalur itu ditemukan di Mac ini.

Folder di drive jaringan tidak pernah diperiksa, jadi jalur di sana tidak ditandai. Disk yang lambat tidak pernah menahan terminal: Zembil menyerah pada pemeriksaan yang terlalu lama.

## Petunjuk saat diarahkan

Saat penunjuk berhenti sejenak di atas jalur atau tautan tanpa <kbd>⌘</kbd>, Zembil memberinya garis bawah putus-putus. Pada beberapa kali pertama, Zembil juga menampilkan petunjuk kecil, seperti "Command-klik untuk pratinjau · ⌘O membuka di editor Anda" atau "Command-klik untuk membuka di Finder". Setelah lima petunjuk pertama dari satu jenis, kamu melihat paling banyak satu per hari, dan begitu kamu sudah memakai ⌘-klik pada jenis itu, petunjuknya berhenti. Selain itu tidak ada yang berubah: penunjuk dan program berperilaku seperti sebelumnya.

Pilih seberapa banyak yang kamu lihat di Pengaturan → **Tautan pintar** → **Petunjuk**:

- **Mati**: tanpa petunjuk.
- **Garis saja**: garis putus-putus, tanpa petunjuk.
- **Garis dan petunjuk** (bawaan).

## Folder

Pengaturan → **Tautan pintar** → **Command-klik folder** menentukan apa yang dilakukan ⌘-klik pada folder:

- **Buka di Finder** (bawaan): folder terbuka di jendela Finder. Untuk melihat folder di kartu pratinjau, <kbd>⌥</kbd><kbd>⌘</kbd>-klik folder itu.
- **Tampilkan pratinjau**: isi folder ditampilkan di [kartu pratinjau](/id/docs/preview-card/), di dalam terminal.

Tautan simbolis ke folder, seperti `/tmp`, dihitung sebagai folder.

![Bagian Tautan pintar di pengaturan, dengan Jalur dan tautan pintar menyala, Petunjuk, Command-klik folder, dan Editor untuk ⌘O](/img/docs/id/settings-smart-links.webp "Pengaturan → Tautan pintar")

## Mematikannya

Matikan **Jalur dan tautan pintar** di Pengaturan → **Tautan pintar**. Terminal lalu berperilaku persis seperti tanpa fitur ini: <kbd>⌘</kbd> tidak menandai apa pun, <kbd>⌘</kbd><kbd>O</kbd> dan <kbd>⌘</kbd><kbd>Y</kbd> diteruskan ke program, dan tidak ada petunjuk yang tampil.
