---
title: Pintasan keyboard
description: Semua tombol yang dikenal Zembil, di satu tempat.
section: app
order: 4
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: preview/Sources/TerminalPreview/AppController.swift (handleShortcut); preview/Sources/TerminalPreview/AppController+Settings.swift; preview/Sources/SplitKit/SplitPreset.swift; docs/v2/smart.md; docs/v2/smartcard.md; docs/v2/zembilpanel.md; docs/v2/hotkey.md.
Checked against the code: handleShortcut (every panel key; digits, brackets and = by position; ⌘O and ⌘Y pass through to
SmartKit), once() (a held key does not repeat; with the settings open ⌘W only closes them), AppController+Tabs (close
rules, 4 s / 5 s second press, new tab after the current one), ChromeView.handleKey (what Esc closes, arrows in the tab
list and position menu), TabNameField (Return/Tab keep, Esc cancels), AppController+Menu (tab menu, close keys shown),
smart.md (⌘ gestures), smartcard.md (card and ⌘Y list keys), zembilpanel.md (menu bar panel keys), agents.md (dashboard
← → Home End), accounts.md (accounts panel keys). No main menu (accessory app): ⌘Q only in the menu bar panel.
-->

Tombol-tombol Zembil berfungsi saat panel sedang turun dan memegang keyboard. Tombol yang tidak dipakai Zembil diteruskan ke terminal dan program yang berjalan di dalamnya, jadi tombol terminal yang biasa, seperti <kbd>⌘</kbd><kbd>C</kbd> dan <kbd>⌘</kbd><kbd>V</kbd> untuk salin dan tempel, bekerja seperti yang kamu harapkan.

Membuka, menutup, membagi, dan tata letak tidak berulang saat kamu menahan tombolnya: <kbd>⌘</kbd><kbd>T</kbd> yang ditahan membuka satu tab, bukan sepuluh.

## Di mana saja

| Tombol | Fungsinya |
|---|---|
| <kbd>F1</kbd> | Menampilkan atau menyembunyikan Zembil, dari aplikasi mana pun. Ini bawaannya; kamu bisa mengubahnya di Pengaturan → **Pintasan** ([Tombol global](/id/docs/global-key/)). |

## Panel

| Tombol | Fungsinya |
|---|---|
| <kbd>⌘</kbd><kbd>,</kbd> | Membuka jendela pengaturan, atau membawanya ke depan |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd> | Membuka [dasbor agen](/id/docs/agents-dashboard/) di samping bagian-bagianmu, atau menutupnya |
| <kbd>Esc</kbd> | Menutup apa pun milik Zembil yang terbuka di atas: kartu sumber daya yang disematkan, daftar tab, atau menu posisi. Jika tidak ada milik Zembil yang terbuka, <kbd>Esc</kbd> diteruskan ke terminal. |

## Tab

| Tombol | Fungsinya |
|---|---|
| <kbd>⌘</kbd><kbd>T</kbd> | Tab baru, tepat setelah tab saat ini, di folder bagian yang sedang kamu pakai |
| <kbd>⌘</kbd><kbd>W</kbd> | Menutup bagian yang sedang kamu pakai; jika itu bagian terakhir, tabnya. Di dasbor agen, menutup dasbor |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Menutup tab lain |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | Menutup tab di sebelah kanan |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Menutup tab di sebelah kiri |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Menutup semua tab |
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | Ke tab 1 sampai 9 |
| <kbd>⌃</kbd><kbd>⇥</kbd> atau <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | Tab berikutnya |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> atau <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | Tab sebelumnya |
| <kbd>↩</kbd> atau <kbd>⇥</kbd> | Saat mengganti nama tab: menyimpan nama |
| <kbd>Esc</kbd> | Saat mengganti nama tab: mempertahankan nama lama |

Jika sebuah perintah masih berjalan di yang akan kamu tutup, Zembil bertanya dulu dan tidak menutup apa pun. Tekan tombol yang sama lagi dalam beberapa detik untuk tetap menutupnya. Saat kamu menutup tab terakhir, panel naik dan tab baru menunggu untuk kali berikutnya.

Di jendela pengaturan, <kbd>⌘</kbd><kbd>W</kbd> atau <kbd>Esc</kbd> menutup jendela, dan <kbd>⌘</kbd><kbd>1</kbd> sampai <kbd>⌘</kbd><kbd>9</kbd> memilih bagian.

## Split

| Tombol | Fungsinya |
|---|---|
| <kbd>⌘</kbd><kbd>D</kbd> | Membagi ke kanan |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> | Membagi ke bawah |
| <kbd>⌘</kbd><kbd>]</kbd> | Bagian berikutnya |
| <kbd>⌘</kbd><kbd>[</kbd> | Bagian sebelumnya |
| <kbd>⌥</kbd><kbd>⌘</kbd> dan panah | Ke bagian di sisi itu |
| <kbd>⌃</kbd><kbd>⌘</kbd> dan panah | Menggeser tepi bagian yang sedang kamu pakai |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> | Memperbesar bagian hingga mengisi tab, atau memunculkan bagian lainnya |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> | Memberi setiap bagian ruang yang sama |
| <kbd>Esc</kbd> | Saat menyeret pembatas: mengembalikan semuanya |

## Tata letak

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

Selengkapnya tentang bagian dan tata letak: [Split dan tata letak](/id/docs/splits/).

## Jalur, tautan, dan kartu pratinjau

Tombol-tombol ini berfungsi selama **Jalur dan tautan pintar** menyala di Pengaturan → **Tautan pintar** (bawaannya menyala). Tanpa <kbd>⌘</kbd>, setiap klik dan tombol diteruskan ke program seperti biasa. Selengkapnya: [Jalur dan tautan pintar](/id/docs/smart-paths/) dan [Kartu pratinjau](/id/docs/preview-card/).

| Tombol | Fungsinya |
|---|---|
| Tahan <kbd>⌘</kbd> | Menandai jalur atau tautan di bawah penunjuk |
| <kbd>⌘</kbd>-klik | Membukanya: tautan web di browser, gambar atau PDF di Pratinjau, folder di Finder, file lain di kartu pratinjau |
| <kbd>⌘</kbd>-klik kanan | Menu Zembil untuknya (Lihat Cepat, Tampilkan di Finder, Salin Jalur, dan lainnya) |
| <kbd>⌥</kbd><kbd>⌘</kbd>-klik | Kartu pratinjau sebuah folder, selama ⌘-klik membuka folder di Finder |
| <kbd>⌘</kbd><kbd>O</kbd> | Membuka file di bawah penunjuk di editormu, pada barisnya |
| <kbd>⌘</kbd><kbd>Y</kbd> | Mendaftar setiap jalur dan tautan di layar; tekan lagi untuk menutup daftar |

Di kartu pratinjau, setelah kamu mengkliknya:

| Tombol | Fungsinya |
|---|---|
| <kbd>Space</kbd> atau <kbd>Esc</kbd> | Menutup kartu (untuk video atau audio, <kbd>Space</kbd> memutar dan menjeda) |
| <kbd>Space</kbd>, <kbd>←</kbd> <kbd>→</kbd>, <kbd>M</kbd> | Untuk video atau audio: memutar dan menjeda, mundur atau maju 5 detik, membisukan |
| <kbd>↑</kbd> <kbd>↓</kbd>, <kbd>Page Up</kbd> <kbd>Page Down</kbd>, <kbd>Home</kbd> <kbd>End</kbd> | Menggulir |
| <kbd>⌘</kbd><kbd>F</kbd> | Mencari |
| <kbd>⌥</kbd><kbd>Z</kbd> | Lipat baris panjang atau tidak |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Menyalin, memilih semua |
| <kbd>⌘</kbd><kbd>O</kbd> | Membuka file di editormu |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Menampilkan file di Finder |
| <kbd>⌘</kbd><kbd>W</kbd> | Menutup kartu (sebelum yang lain) |
| <kbd>⌘</kbd><kbd>S</kbd> | Menyimpan, saat mengedit |
| <kbd>⌘</kbd><kbd>Z</kbd>, <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> | Mengurungkan, mengulangi, saat mengedit |
| <kbd>Esc</kbd> | Berhenti mengedit (Zembil bertanya dulu jika ada yang belum disimpan) |

Sampai kamu mengklik kartunya, kartu itu tidak mengambil tombol apa pun: <kbd>Space</kbd>, <kbd>Esc</kbd>, dan huruf tetap diteruskan ke program. Setelah kartu memegang tombol, <kbd>↩</kbd> dan huruf menutupnya lalu diteruskan ke program.

Di daftar <kbd>⌘</kbd><kbd>Y</kbd>:

| Tombol | Fungsinya |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Memilih baris |
| <kbd>Space</kbd> | Menampilkan atau menyembunyikan pratinjau baris itu |
| <kbd>↩</kbd> | Membukanya |
| <kbd>Esc</kbd> | Menutup daftar |

## Menu dan panel

| Tempat | Tombol |
|---|---|
| Daftar tab (**Semua Tab**, jumlah tab di samping tab saat tidak semuanya muat) | <kbd>↑</kbd> <kbd>↓</kbd> untuk memilih, <kbd>↩</kbd> untuk ke sana, <kbd>Esc</kbd> untuk menutup |
| Menu posisi (tombol di kiri ikon roda gigi) | <kbd>←</kbd> <kbd>→</kbd> untuk memilih, <kbd>↩</kbd> atau <kbd>Esc</kbd> untuk menutup |
| Dasbor agen, setelah memegang keyboard (klik dulu) | <kbd>←</kbd> <kbd>→</kbd> di antara tab-tabnya, <kbd>Home</kbd> dan <kbd>End</kbd> untuk yang pertama dan terakhir |
| [Panel bar menu](/id/docs/menu-bar/) Zembil | Panah untuk berpindah, <kbd>⇥</kbd> dan <kbd>⇧</kbd><kbd>⇥</kbd> melewati semuanya, <kbd>↩</kbd> atau <kbd>Space</kbd> untuk memilih, <kbd>Esc</kbd> untuk menutup; <kbd>⌘</kbd><kbd>T</kbd> tab baru, <kbd>⌘</kbd><kbd>,</kbd> pengaturan, <kbd>⌘</kbd><kbd>Q</kbd> keluar dari Zembil |
| Panel [Akun Claude](/id/docs/claude-accounts/) | <kbd>↑</kbd> <kbd>↓</kbd> di antara akun, <kbd>↩</kbd> atau <kbd>Space</kbd> untuk membuka atau menutup kartu, <kbd>→</kbd> membukanya dan <kbd>←</kbd> menutupnya, <kbd>⇥</kbd> melewati kontrol, <kbd>Esc</kbd> untuk kembali atau menutup |

Zembil tidak punya menu aplikasi. Untuk keluar, pakai **Keluar** di panel bar menunya (<kbd>⌘</kbd><kbd>Q</kbd> berfungsi di sana), atau pilih **Keluar dari Zembil** di menu yang muncul saat kamu mengklik kanan ikon Zembil. Jika masih ada perintah yang berjalan, Zembil bertanya dulu.

## Dengan mouse

| Lakukan ini | Yang terjadi |
|---|---|
| Klik dua kali tab | Mengganti namanya |
| Klik kanan tab | Menu tab, dengan tata letak siap pakai di bagian bawahnya |
| Klik tengah tab | Menutupnya |
| <kbd>⌥</kbd>-klik tombol split | Membagi ke bawah, bukan ke kanan |
| Klik dua kali pembatas | Membagi baris atau kolomnya secara rata |
| Klik dua kali pegangan bagian | Memperbesar bagian itu |

## Keyboard selain bahasa Inggris

Tombol angka, tombol kurung siku, dan <kbd>=</kbd> bekerja menurut letaknya di keyboard, bukan menurut karakter yang diketiknya, jadi semuanya berfungsi di setiap tata letak keyboard. Pada keyboard Q Turki, <kbd>]</kbd> dan <kbd>[</kbd> adalah tombol <kbd>Ü</kbd> dan <kbd>Ğ</kbd>: <kbd>⌘</kbd><kbd>Ü</kbd> adalah bagian berikutnya dan <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Ü</kbd> tab berikutnya.

Huruf bekerja menurut apa yang diketiknya: <kbd>⌘</kbd><kbd>T</kbd> adalah tombol yang mengetik T di tata letak keyboard-mu.

Pengaturan → **Pintasan** mencantumkan tombol-tombol utama, dengan tombol kurung siku dan <kbd>=</kbd> sesuai keyboard-mu.
