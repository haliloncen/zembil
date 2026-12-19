---
title: Split dan tata letak
description: Bagi tab menjadi beberapa bagian, berpindah di antaranya, dan pilih tata letak siap pakai.
section: terminal
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/split.md; preview/Sources/SplitKit; preview/Sources/SplitKit/SplitPreset.swift; preview/Sources/split-demo.
Pictures: split-layout (how to make them: site/PICTURES.md).
Checked against the code: AppController.handleShortcut (keys by position for ] [ =), AppController+Tabs (split/addPane in the
focused shell's folder, beep without room, closePane, mayClose 4 s, arrange, tab and pane drops, pane to the tab row),
AppController+Menu (Layout at the foot of the tab menu, ⌥⌘1-8 in order), ChromeView (split button, ⌥ turns it to Split Down),
SplitKitStrings (drop labels, preset names), split.md (20 × 4 minimum, 26 pt edge, magnet and ⌘, Esc puts back, double-click
divider, zoom map, handle and close mark, quiet bar).
-->

Satu tab bisa memuat beberapa terminal berdampingan atau bertumpuk. Masing-masing disebut **bagian**. Bagian baru dimulai di folder bagian yang sedang kamu pakai.

![Tab yang dibagi menjadi tiga bagian: satu di kiri, dua bertumpuk di kanan](/img/docs/split-layout.webp "Tiga bagian dalam satu tab.")

## Membagi

- <kbd>⌘</kbd><kbd>D</kbd> membagi bagian yang sedang kamu pakai ke kanan.
- <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> membaginya ke bawah.
- Tombol split di kanan atas panel melakukan hal yang sama. Klik untuk membagi ke kanan; tahan <kbd>⌥</kbd> dan tombol itu berubah menjadi **Bagi ke Bawah**.
- Seret tab ke terminal untuk menggabungkannya dengan tab di layar, lengkap dengan split-nya. Lihat [Seret dan lepas](#seret-dan-lepas) di bawah.

Setiap bagian setidaknya punya 20 kolom dan 4 baris. Jika tidak ada ruang untuk bagian lain, Zembil berbunyi bip dan tidak ada yang berubah. Perbesar panel, atau tutup satu bagian dulu.

## Berpindah antarbagian

| Tombol | Fungsinya |
|---|---|
| <kbd>⌘</kbd><kbd>]</kbd> | Bagian berikutnya |
| <kbd>⌘</kbd><kbd>[</kbd> | Bagian sebelumnya |
| <kbd>⌥</kbd><kbd>⌘</kbd> dan panah | Bagian di sisi itu |

Kamu juga bisa mengklik sebuah bagian. Bagian yang memegang keyboard menampilkan bilah samar di tengah atas.

> [!NOTE]
> Tombol kurung siku bekerja menurut letaknya di keyboard, bukan menurut karakter yang diketiknya. Pada keyboard Q Turki, tombolnya adalah <kbd>Ü</kbd> dan <kbd>Ğ</kbd>, jadi <kbd>⌘</kbd><kbd>Ü</kbd> adalah bagian berikutnya. Pengaturan → **Pintasan** menampilkan tombol-tombol ini sesuai keyboard-mu.

## Mengubah ukuran bagian

- Seret garis di antara dua bagian. Garis itu sedikit tertarik ke tengah dan ke pembatas lain yang segaris dengannya; tahan <kbd>⌘</kbd> saat menyeret untuk mematikannya. Tekan <kbd>Esc</kbd> selama menyeret untuk mengembalikan semuanya.
- <kbd>⌃</kbd><kbd>⌘</kbd> dan panah menggeser tepi bagian yang sedang kamu pakai.
- Klik dua kali sebuah pembatas untuk membagi baris atau kolomnya secara rata.
- <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> memberi setiap bagian di tab ruang yang sama.

Saat sebuah bagian mencapai ukuran terkecilnya, ia mendorong bagian berikutnya, dan keduanya kembali saat kamu menyeret ke arah sebaliknya.

## Memperbesar satu bagian

<kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> membuat bagian yang sedang kamu pakai mengisi seluruh tab. Tekan lagi untuk memunculkan bagian lainnya. Selama sebuah bagian diperbesar, peta kecil tata letaknya muncul di kanan atas saat kamu menggerakkan penunjuk; klik untuk kembali.

Kamu juga bisa mengklik dua kali pegangan bagian (lihat di bawah).

## Pegangan dan tanda tutup

Arahkan penunjuk ke tengah atas sebuah bagian, dan pegangan kecil muncul, dengan tanda tutup di sebelah kirinya. Tab yang hanya punya satu bagian tidak punya keduanya.

- Klik tanda tutup untuk menutup bagian itu.
- Seret pegangan untuk memindahkan bagian.
- Klik dua kali pegangan untuk memperbesar bagian.

<kbd>⌘</kbd><kbd>W</kbd> menutup bagian yang sedang kamu pakai. Jika itu bagian terakhir, tabnya ikut tertutup. Jika sebuah perintah masih berjalan di sana, Zembil bertanya dulu: tekan <kbd>⌘</kbd><kbd>W</kbd> lagi (atau klik tanda tutup lagi) dalam beberapa detik untuk tetap menutupnya.

## Seret dan lepas

Selama kamu menyeret, sebuah pelat kaca menunjukkan ke mana bagian atau tab akan pergi, dan labelnya menyebutkan apa yang akan terjadi.

**Menyeret tab** ke terminal:

- Di atas separuh sebuah bagian: **Bagi ke Kiri**, **Bagi ke Kanan**, **Bagi ke Atas**, atau **Bagi ke Bawah**.
- Di sepanjang tepi luar seluruh tata letak: **Bagi di Paling Kiri**, **Bagi di Paling Kanan**, **Bagi di Paling Atas**, atau **Bagi di Paling Bawah**.

Tab yang kamu lepaskan bergabung dengan tab di layar bersama bagian-bagiannya sendiri. Saat kamu mengangkat tab yang sedang tampil di layar, panel menampilkan tab yang kamu pakai sebelumnya, sehingga kamu bisa melepaskannya ke tab itu. Jika kamu menyeret satu-satunya tab ke dirinya sendiri, tab itu tetap, dan shell baru terbuka di tempat kamu melepaskannya.

**Menyeret bagian** lewat pegangannya:

- Di atas separuh bagian lain: **Pindah ke Kiri**, **Pindah ke Kanan**, **Pindah ke Atas**, atau **Pindah ke Bawah**.
- Di sepanjang tepi luar: **Ke Paling Kiri**, **Ke Paling Kanan**, **Ke Paling Atas**, atau **Ke Paling Bawah**.
- Di tengah bagian lain: **Tukar Posisi**.
- Ke baris tab: bagian itu menjadi tab tersendiri. Bagian terakhir sebuah tab tidak bisa keluar dengan cara ini.

Pemindahan yang tidak mengubah apa pun, dan split tanpa ruang, tidak ditawarkan. Lepaskan di tempat lain, dan bagian atau tab itu melayang kembali.

## Tata letak siap pakai

Delapan tata letak menyusun tab di layar ke bentuk tetap dalam satu langkah:

| Tombol | Tata letak |
|---|---|
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>1</kbd> | 2 kolom |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>2</kbd> | 3 kolom |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>3</kbd> | 4 kotak |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>4</kbd> | 3 atas, 3 bawah |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>5</kbd> | Kiri separuh, 2 di kanan |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>6</kbd> | Kiri separuh, 3 di kanan |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>7</kbd> | Atas separuh, 2 di bawah |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>8</kbd> | Atas separuh, 3 di bawah |

Kamu juga bisa mengklik kanan sebuah tab: gambar-gambar **Tata letak** ada di bagian bawah menunya. Arahkan penunjuk ke salah satunya untuk melihat nama dan tombolnya. Tata letak yang tidak muat di panel tampak redup, dan tombolnya hanya berbunyi bip.

Bagian-bagianmu mengisi tempat di tata letak secara berurutan, dan tempat yang kosong mendapat shell baru. Jika bagianmu lebih banyak daripada tempatnya, tempat terakhir dibagi untuk sisanya. Tata letak hanyalah titik awal: setelahnya kamu bisa menyeret, membagi, dan menutup seperti biasa.

Selama kamu menyeret tab atau bagian, sebuah rak **Tata letak siap pakai** muncul. Lepaskan di salah satu tempatnya untuk menyusun tab dalam tata letak itu, dengan yang kamu seret di tempat tersebut.

## Terkait

- [Tab](/id/docs/tabs/)
- [Pintasan keyboard](/id/docs/shortcuts/)
- [Dasbor agen](/id/docs/agents-dashboard/) terbuka sebagai bagian tersendiri di samping shell-mu.
