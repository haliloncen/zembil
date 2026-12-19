---
title: Bar menu
description: "Ikon Zembil di bar menu: panelnya, menunya, dan item akun."
section: app
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/zembilpanel.md; preview/Sources/ZembilMenuKit (ZembilMenuStrings, ZembilStatusItem,
ZembilClassicMenu, ZembilMenuView.handleKey); preview/Sources/TerminalPreview (StatusMenu, AppController.perform);
preview/Sources/zembilmenu-demo/main.swift.
Pictures: menu-panel, menu-classic (how to make them: site/PICTURES.md).
-->

Zembil tidak punya ikon Dock. Rumahnya adalah kelelawar di bar menu: dari sana kamu bisa menjangkau semuanya, bahkan saat kamu lupa tombolnya.

Ikonnya selalu kelelawar. Keadaan tab-tabmu (perintah panjang sedang berjalan, agen menunggumu, build gagal) ditampilkan oleh [notch](/docs/notch/), atau di layar tanpa notch oleh kapsul kecil di tengah bar menu.

## Panel Zembil

Klik ikonnya, dan sebuah panel kaca menggantung darinya. Dari atas:

- **Kepala panel**: nama dan versi Zembil, dan tombol yang menampilkan dan menyembunyikan terminal ("**F1** menampilkan dan menyembunyikan"). Ikon speaker di kanan membisukan dan mengaktifkan kembali [suara](/id/docs/sounds/) Zembil. Panel tetap terbuka saat kamu mengekliknya.
- **Tampilkan Zembil** menurunkan terminal; selama terminal turun, tombolnya bertuliskan **Sembunyikan Zembil**.
- **Tab Baru** membuka tab baru dan menampilkan Zembil. **Pengaturan** membuka jendela pengaturan. **Agen** membuka [dasbor agen](/id/docs/agents-dashboard/), di tab yang terakhir kamu pilih.
- **Tab**: setiap tab yang terbuka dengan keadaannya di kanan, seperti "berjalan", "menunggu Anda", "selesai", atau "gagal". Tab saat ini dicetak tebal. Klik sebuah baris untuk menampilkan Zembil di tab itu. Jika sebuah tab punya [bagian split](/id/docs/splits/) yang juga sibuk, masing-masing mendapat baris lebih kecil sendiri di bawah tab itu. Dengan lebih dari 8 baris, daftarnya bisa digulir.
- **Akun Claude**, selama fitur itu menyala: akun aktif dengan pemakaiannya, seperti "5 j 64% · minggu 41%". Klik untuk membuka panel akun. Lihat [Akun Claude](/id/docs/claude-accounts/).
- **Di bagian bawah**: **Periksa Pembaruan…**, **Tentang**, **Tur** (memulai tur lagi), dan **Keluar**. **Tentang** membuka bagian Tentang di jendela pengaturan.

![Panel Zembil di bawah ikon bar menu: Tampilkan Zembil, ubin Tab Baru, Pengaturan, dan Agen, tiga tab dengan keadaannya, pemakaian akun Claude, serta Periksa Pembaruan…, Tentang, Tur, dan Keluar di bagian bawah](/img/docs/id/menu-panel.webp "Klik ikon Zembil.")

Kadang bagian atas panel memberitahumu lebih banyak:

- **Masalah dengan tombol**: peringatan oranye menggantikan "F1 menampilkan dan menyembunyikan", seperti "F1 dipakai oleh app lain", dengan **Pakai F2** dan **Ubah Pintasan…**. Lihat [Tombol global](/id/docs/global-key/#jika-aplikasi-lain-sudah-memakai-tombolnya).
- **Pembaruan** yang menunggu mendapat baris di bawah kepala panel: "Zembil 1.0.1 siap" dengan **Mulai Ulang**, atau, jika pemasangan otomatis dimatikan, "Zembil 1.0.1 tersedia" dengan **Lihat Pembaruan**. Lihat [Pembaruan](/id/docs/updates/).

Klik ikonnya lagi, klik di tempat lain, atau tekan <kbd>Esc</kbd> untuk menutup panel. Panel terminal tetap di tempatnya: membuka panel ini tidak pernah menurunkannya dengan sendirinya.

## Keyboard di panel

Panel mengambil keyboard begitu terbuka, jadi kamu bisa memakainya tanpa mouse:

| Tombol | Fungsinya |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Berpindah dari baris ke baris |
| <kbd>←</kbd> <kbd>→</kbd> | Berpindah di sepanjang baris, seperti ketiga ubin |
| <kbd>⇥</kbd> dan <kbd>⇧</kbd><kbd>⇥</kbd> | Melewati setiap item |
| <kbd>Return</kbd> atau <kbd>Space</kbd> | Memilih |
| <kbd>⌘</kbd><kbd>T</kbd> | Tab baru |
| <kbd>⌘</kbd><kbd>,</kbd> | Pengaturan |
| <kbd>⌘</kbd><kbd>Q</kbd> | Keluar dari Zembil |
| <kbd>Esc</kbd> | Menutup panel |

Saat panel tertutup, keyboard kembali ke tempat semula. Tombol yang kamu tahan untuk menutup panel, seperti <kbd>Esc</kbd>, tidak sampai ke terminal di belakangnya.

## Menu klasik

Klik kanan ikonnya, atau Control-klik, untuk membuka menu biasa dengan pilihan yang sama:

- **Tampilkan Panel** atau **Sembunyikan Panel**, dengan tombolnya di belakang, seperti "Tampilkan Panel (F1)"
- **Pengaturan…**
- **Bisukan suara** atau **Aktifkan suara**
- **Tampilkan Agen** (<kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd>)
- **Tur Zembil** dan **Tentang Zembil**
- **Periksa Pembaruan…**
- **Keluar dari Zembil**

Tab yang punya kabar, sama dengan yang ditampilkan notch, tercantum di bagian atas. Masalah dengan tombol atau pembaruan yang menunggu mendapat baris tersendiri.

![Menu klasik ikon Zembil: Tampilkan Panel (F1), Pengaturan…, Tampilkan Agen, Tur Zembil, Tentang Zembil, dan Keluar dari Zembil](/img/docs/id/menu-classic.webp "Klik kanan ikon Zembil.")

## Item akun

Saat kamu menyalakan Akun Claude (Pengaturan → **Akun Claude** → **Peralihan akun**), ikon kedua muncul di samping ikon Zembil. Ikon ini menampilkan pemakaian akun Claude yang sedang dipakai Claude Code, dan satu klik membuka panel akun. Untuk menyembunyikannya, matikan **Tampilkan di bar menu** di bagian yang sama; baris akun di panel Zembil tetap membuka panel akun. Semua tentangnya ada di [Akun Claude](/id/docs/claude-accounts/).
