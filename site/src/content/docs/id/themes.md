---
title: Tema dan tampilan
description: Pilih salah satu dari 40 tema, sebuah font, dan nama untuk tab-tabmu.
section: look
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/settings.md (Appearance); preview/Sources/SettingsKit/Model/ThemeCatalog.swift; preview/Sources/SettingsKit (Appearance section).
Pictures: settings-appearance (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): 40 themes, 28 dark and 12 light (ThemeCatalog + ThemeCatalog+More; dark = background luminance ≤ 0.4);
the closed gallery shows 8 dark and 4 light, a chosen theme from further down takes the last place of its group; default Wombat;
Palette.readable lifts colour 8 to 4:1 and the others to 3:1 (colour 0 stays); font list = installed fixed-pitch families, made once
when the settings are first opened (lazy settingsView); Size 11–20 pt (14), Line spacing 1.1–1.8 (1.4); tab titles SessionKit/TabTitle;
Background, Opacity, Corners and Text contrast are in the Panel section (PanelSection.swift): Blurred by default, Opacity 50–100 % (80 %),
Corners 14–34 pt (26), contrast warning below 7:1 (Contrast.comfortable); Reduce Transparency makes the sheet opaque (SheetView.effectiveMode).
-->

## Memilih tema

Buka pengaturan (<kbd>⌘</kbd><kbd>,</kbd>, ikon roda gigi di kanan deretan tab, atau **Pengaturan** di panel bar menu Zembil) lalu buka **Tampilan**. Setiap tema adalah terminal hidup yang kecil; klik salah satunya, dan semua tab langsung memakainya. Wombat adalah bawaannya.

![Pengaturan → Tampilan: galeri tema, lalu font, ukurannya, spasi baris, dan Judul tab](/img/docs/id/settings-appearance.webp "Pengaturan → Tampilan")

Galeri menampilkan dua belas tema lebih dulu: delapan tema gelap di bawah **Gelap** dan empat tema terang di bawah **Terang**. **Tema Lainnya** menampilkan ke-40 tema, **Lebih Sedikit** kembali ke dua belas. Jika kamu memilih tema dari bagian bawah daftar, tema itu tetap mendapat tempat di antara yang dua belas, sehingga pilihanmu selalu terlihat.

| | Tema |
|---|---|
| Gelap, delapan pertama | Wombat, Grafit, Nord, Gruvbox Dark, Tokyo Night, Catppuccin Mocha, Rosé Pine, Dracula |
| Gelap, di bawah Tema Lainnya | One Dark, Monokai Pro, GitHub Dark, Solarized Dark, Night Owl, Kanagawa, Everforest, Ayu Dark, Catppuccin Macchiato, Catppuccin Frappé, Rosé Pine Moon, Tokyo Night Storm, Monokai, Ayu Mirage, Material Ocean, SynthWave ’84, Cobalt2, Snazzy, Nightfox, Vesper |
| Terang, empat pertama | Gün, Kâğıt, Gruvbox Light, Buz |
| Terang, di bawah Tema Lainnya | Catppuccin Latte, GitHub Light, One Light, Solarized Light, Rosé Pine Dawn, Tokyo Night Day, Ayu Light, Everforest Light |

Grafit, Gün, Kâğıt, dan Buz adalah tema milik Zembil sendiri; namanya adalah kata Turki untuk grafit, siang, kertas, dan es. Tema lainnya memakai nama yang diberikan pembuatnya.

## Terang dan gelap

Tema menentukan lebih dari sekadar warna terminal. Dengan tema terang, seluruh panel menjadi terang: deretan tab, menu tab, dasbor agen, dan kartu pratinjau. Warna aksen kontrol adalah biru milik tema itu sendiri, jadi ikut berubah bersama tema. Pengecualiannya panel bar menu Zembil: panel itu mengikuti tampilan terang atau gelap macOS, seperti bar menu. Begitu juga jendela pengaturan: tampil terang atau gelap sesuai pengaturan macOS, dan hanya warna aksen kontrolnya yang berasal dari tema.

Program sering menulis catatan samping dengan warna pudar yang pada beberapa tema nyaris tak terlihat. Zembil menaikkan warna-warna itu secukupnya agar bisa dibaca, dan membiarkan sisa tema seperti yang digambar pembuatnya.

## Font

Di bawah **Teks**, font-font melintas di bawah lensa kaca, masing-masing ditulis dengan hurufnya sendiri. Seret, gulir, pakai tombol panah, atau klik sebuah kartu; font yang berhenti di dalam lensa adalah font yang kamu pakai. Daftarnya berisi font monospace yang terpasang di Mac-mu. Zembil membacanya saat pertama kali kamu membuka pengaturan, jadi font yang kamu pasang belakangan baru muncul setelah kamu keluar dari Zembil dan membukanya lagi.

| Penggeser | Rentang | Bawaan |
|---|---|---|
| **Ukuran** | 11 sampai 20 pt | 14 pt |
| **Spasi baris** | 1,1 sampai 1,8 kali ukuran font | 1,4 |

Seret penggeser, atau klik angkanya dan ketik nilai. Klik dua kali penggeser untuk kembali ke bawaannya.

## Judul tab

Di bawah **Judul tab** kamu memilih nama tab saat kamu belum menamainya sendiri. Contoh di kanan keterangannya menunjukkan pilihan itu pada tab tempat `claude` berjalan.

| Pilihan | Yang ditampilkan tab |
|---|---|
| **Otomatis** (bawaan) | Topik sesi agen, atau hal lain yang berjalan di dalamnya, menurut judulnya sendiri atau perintahnya; foldernya saat tidak ada yang berjalan |
| **Folder** | Nama folder |
| **Jalur** | Jalur folder, dipendekkan dari kiri saat ruangnya sempit |
| **Program** | Perintah dan foldernya, seperti `pnpm dev · web`; hanya foldernya saat tidak ada yang berjalan |

Jika dua tab akan mendapat judul yang sama, Zembil menambahkan sebagian jalur folder agar keduanya bisa dibedakan. Nama yang kamu berikan sendiri pada tab selalu menang: [Mengganti nama tab](/id/docs/tabs/#mengganti-nama-tab).

## Latar dan opasitas

Seberapa banyak desktop yang terlihat menembus panel tidak diatur di **Tampilan**, melainkan di Pengaturan → **Panel**: **Latar** (**Kaca**, **Buram**, atau **Pekat**) dan **Opasitas**, dengan **Kontras teks** di bawahnya. Lihat [Latar dan opasitas](/id/docs/panel/#latar-dan-opasitas).

Tema terang di atas desktop gelap, atau sebaliknya, bisa membuat teks sulit dibaca saat panel membiarkan banyak hal terlihat menembus. **Kontras teks** akan memperingatkanmu.

> [!TIP]
> Jika kamu menyalakan Kurangi Transparansi di Pengaturan Sistem → Aksesibilitas → Layar, panel akan pekat apa pun pilihanmu di sana.
