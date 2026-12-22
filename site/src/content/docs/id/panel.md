---
title: Panel
description: Di mana panel turun, seberapa besar ukurannya, dan cara mengubah ukurannya.
section: terminal
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2.md (panel); preview/Sources/PanelKit; preview/Sources/SettingsKit (Panel section).
Pictures: settings-panel (how to make them: site/PICTURES.md).
-->

Panel adalah jendela Zembil: selembar kaca yang turun dari atas layar berisi tab-tabmu. Panel melayang di atas jendela lain, di setiap Space, juga di atas aplikasi layar penuh.

## Menampilkan dan menyembunyikan

- Tekan <kbd>F1</kbd> di aplikasi mana pun. Tekan lagi untuk menyembunyikan panel. Untuk memakai tombol lain, lihat [Tombol global](/id/docs/global-key/).
- Atau klik item Zembil di bar menu, lalu klik **Tampilkan Zembil** (**Sembunyikan Zembil** saat panel sedang turun). Klik kanan pada item itu membuka menu klasik, dengan **Tampilkan Panel** dan **Sembunyikan Panel**.

Panel tetap turun sampai kamu menyembunyikannya. Mengklik aplikasi lain tidak menyembunyikannya, dan klik di samping panel diteruskan ke jendela di bawahnya.

Menampilkan panel tidak menjadikan Zembil aplikasi aktif. Panel mengambil keyboard, tetapi aplikasi yang sedang kamu pakai tetap di depan dan tetap memegang bar menunya.

Jika kamu menutup tab terakhir, panel ikut menghilang. Tab baru sudah menunggu saat panel turun berikutnya.

## Layar yang mana

Panel turun di layar tempat penunjuk berada. Untuk memindahkannya ke layar lain, sembunyikan panel, pindahkan penunjuk ke sana, lalu tekan <kbd>F1</kbd> lagi.

Ukuran disimpan sebagai bagian dari layar, jadi pengaturan yang sama pas di layar laptop maupun monitor besar.

## Atas, Tengah, atau Penuh

Panel punya tiga posisi. Masing-masing mengingat ukuran dan tempatnya sendiri.

| Posisi | Letaknya | Ukuran awal |
|---|---|---|
| **Atas** | Menggantung di bawah bar menu | Selebar layar, sekitar dua pertiga tinggi |
| **Tengah** | Di tengah layar | 72% lebar, 70% tinggi |
| **Penuh** | Mengisi layar di bawah bar menu | Seluruhnya |

Untuk beralih, klik tombol posisi di bilah atas panel (keterangannya **Posisi dan Ukuran**). Tiga layar kecil terbuka: klik salah satunya, atau berpindah di antaranya dengan <kbd>←</kbd> dan <kbd>→</kbd>. <kbd>Return</kbd> atau <kbd>Esc</kbd> menutupnya. Panel meluncur ke tempat barunya.

Kamu juga bisa memilih posisi di Pengaturan → **Panel**.

## Mengubah ukuran dengan tangan

Arahkan penunjuk ke tepi kiri atau kanan, tepi bawah, atau sudut bawah. Setetes kecil kaca menunjukkan tempat yang bisa kamu pegang. Seret.

- Sisi yang kamu seret bergerak dan sisi lainnya tetap di tempat, jadi panel bisa berada di kiri atau kanan layar. Di tengah layar panel menempel, sehingga mudah diletakkan di tengah. Tahan <kbd>⌥</kbd> untuk menggerakkan kedua sisi sekaligus. Pada **Tengah**, sisi atas dan bawah selalu bergerak bersama.
- Tinggi berubah per baris teks utuh, jadi tidak ada baris yang terpotong setengah.
- Selama kamu menyeret, sebuah angka menunjukkan berapa kolom dan baris yang muat.
- Panel terkecil adalah 28% layar di setiap arah, dan tidak pernah kurang dari 40 kolom × 6 baris. Yang terbesar adalah seluruh layar di bawah bar menu, tanpa Dock jika Dock selalu terlihat.
- Seret tepi bawah **Penuh**, dan panel menjadi **Atas** dengan lebar yang sama.
- Klik dua kali tepi bawah untuk beralih ke **Penuh**. Klik dua kali lagi untuk kembali ke **Atas**.

## Pengaturan → Panel

Tekan <kbd>⌘</kbd><kbd>,</kbd> dan pilih **Panel**. Semuanya langsung berubah di depan matamu.

![Bagian Panel di pengaturan: miniatur layar dengan panel di atasnya, pilihan Atas, Tengah, dan Penuh, penggeser Lebar, Tinggi, dan Sudut, tiga latar, dan penggeser Opasitas](/img/docs/id/settings-panel.webp "Pengaturan → Panel")

- **Posisi dan ukuran** adalah miniatur layarmu dengan panel di atasnya. Di samping keterangannya kamu melihat berapa kolom dan baris yang muat. Seret tepi panel miniatur untuk mengubah ukurannya, atau seret panelnya ke atas atau ke bawah untuk memindahkannya di antara **Atas**, **Tengah**, dan **Penuh**.
- **Posisi** beralih di antara **Atas**, **Tengah**, dan **Penuh**.
- **Lebar** dan **Tinggi** menunjukkan ukuran dalam poin di layar ini. Keduanya sedikit tertarik ke setengah ukuran, ukuran penuh, dan ukuran awal posisi tersebut.
- **Sudut** mengatur seberapa bulat sudut panel, dari 14 sampai 34 pt (awalnya 26).

> [!TIP]
> Klik dua kali penggeser untuk mengembalikannya ke nilai awal. Klik angka di sampingnya untuk mengetik nilai.

## Latar dan opasitas

**Latar** menentukan apa yang terlihat menembus panel:

- **Kaca**: kaca bening. Desktop terlihat menembusnya.
- **Buram** (bawaan): desktop terlihat menembusnya, dalam keadaan buram.
- **Pekat**: warna tema itu sendiri. Tidak ada yang terlihat menembus.

**Opasitas** mengatur seberapa banyak latar tema menutupi kaca atau efek buram, dari 50% sampai 100% (awalnya 80%). Nilai yang lebih rendah membiarkan lebih banyak desktop terlihat. Dengan **Pekat** tidak ada yang perlu diatur, jadi penggesernya hilang.

**Kontras teks** memberi tahu seberapa mudah teks dibaca dengan desktop tersulit di belakangnya: putih di belakang tema gelap, hitam di belakang tema terang. Di bawah 7:1 muncul tanda peringatan. Naikkan **Opasitas** atau pilih **Pekat** agar teks lebih mudah dibaca.

Tema, font, dan ukuran teks ada di Pengaturan → **Tampilan**: lihat [Tema dan tampilan](/id/docs/themes/).
