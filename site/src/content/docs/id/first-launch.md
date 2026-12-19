---
title: Pembukaan pertama dan tur
description: Apa yang terjadi saat kamu pertama kali membuka Zembil, dan bagaimana tur singkat mengajakmu berkeliling.
section: start
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tour.md; preview/Sources/TourKit; preview/Sources/tour-demo/main.swift.
Pictures: tour-first (how to make them: site/PICTURES.md).
Checked against the code: TourStrings.swift (every label), TourGuide.Timing (1 s settle, 3 s / 6 s idle, 8 s aside doubling
to 60 s, 3 h Later), TourTask.isOffered (the island task only with a notch or the capsule), AppController+Tour.swift
(bottom right, bottom left beside the settings, 14 pt inset), TourDirector.launch(atLogin:), StatusMenu (Zembil Tour),
ZembilMenuStrings.tour and SettingsKitStrings.tour ("Tour"). main.swift: accessory app, no Dock icon.
-->

## Saat pertama kali membuka Zembil

Zembil tinggal di bar menu. Ia tidak punya ikon Dock dan tidak punya jendela biasa: terminalnya adalah panel yang turun dari atas layar.

Saat pertama kali kamu membukanya, panel turun dengan sendirinya, sekali saja, dan sebuah catatan kaca kecil di sudut kanan bawahnya bertuliskan **Selamat Datang di Zembil**. Catatan itu adalah awal tur.

![Catatan pertama tur di sudut kanan bawah panel: Selamat Datang di Zembil, tekan F1 untuk menyembunyikan panel, dengan kelelawar bergantung di sebelah kirinya dan sederet titik](/img/docs/id/tour-first.webp "Tur dimulai dengan tombol yang menampilkan dan menyembunyikan Zembil.")

Setelah itu, Zembil tidak mengganggumu. Saat dibuka ketika login, panel tidak turun dan tidak ada catatan yang muncul; tur menunggu sampai kamu sendiri membuka panel. Jika kamu ingin Zembil ikut berjalan saat Mac menyala, nyalakan **Buka saat masuk** di Pengaturan → **Umum**.

> [!TIP]
> <kbd>F1</kbd> menampilkan dan menyembunyikan panel. Jika aplikasi lain sudah memakai F1 saat Zembil pertama kali berjalan, Zembil mengambil <kbd>F2</kbd> sebagai gantinya dan memberitahumu. Untuk mengganti tombolnya, lihat [Tombol global](/id/docs/global-key/).

## Tur

Tur mengajar sambil praktik. Setiap catatan meminta satu hal kecil, dan catatan itu dicentang saat kamu benar-benar melakukannya di aplikasi, bukan saat kamu mengklik catatannya. Lalu muncul "Bagus." atau "Hebat.", dan catatan berikutnya datang saat kamu siap. Sederet titik menunjukkan sejauh mana kemajuanmu.

| Catatan | Yang perlu dilakukan |
|---|---|
| **Sembunyikan dan munculkan** (pada kali paling pertama, **Selamat Datang di Zembil**) | Tekan tombol global (<kbd>F1</kbd>) untuk menyembunyikan panel, lalu tekan lagi. |
| **Buka tab baru** | Tekan <kbd>⌘</kbd><kbd>T</kbd>, atau klik **+** di samping tab. |
| **Pindahkan tab** | Seret tab ke kiri atau ke kanan di sepanjang barisnya. |
| **Bagi tampilan** | Seret tab ke tepi kanan terminal, atau tekan <kbd>⌘</kbd><kbd>D</kbd>. |
| **Beri ruang** | Seret garis di antara dua bagian, atau tepi bawah panel. |
| **Beri nama tab** | Klik dua kali tab, lalu ketik nama. |
| **Berapa beban sebuah tab?** | Arahkan penunjuk ke tombol putar kecil di tab. |
| **Notch ikut memantau** | Sembunyikan panel, lalu klik pulau di notch. |
| **Buka pengaturan** | Tekan <kbd>⌘</kbd><kbd>,</kbd> atau klik ikon roda gigi. |
| **Pilih tema** | Pilih tema apa saja di pengaturan. |
| **Kenali yang lain** | Pilih maskot lain, atau buat ia lebih lincah. |

Itu sebelas tugas di Mac dengan notch. Jika tidak ada satu pun layarmu yang punya notch, tugas pulau bernama **Bar menu ikut memantau** dan memintamu mengklik kapsul di tengah bar menu. Jika kapsul itu kamu matikan, tugas ini dilewati. Selengkapnya tentang pulau: [Notch dan maskot](/id/docs/notch/).

Jika kamu mengerjakan suatu tugas sebelum catatannya muncul, tur mencentangnya diam-diam dan melewatinya. Setelah semuanya selesai, catatan terakhir bertuliskan **Semua siap**; klik **Tutup**, atau lanjutkan saja pekerjaanmu.

## Tur tidak pernah menghalangimu

- Catatan tidak pernah mengambil keyboard dan tidak pernah menutupi apa yang kamu ketik.
- Catatan langsung pergi begitu kamu mengetik di shell atau sebuah perintah mulai, dan tidak ada catatan yang datang selama perintah berjalan. Ia kembali setelah suasana tenang sejenak: sekitar 8 detik pada kali pertama, lebih lama setiap kali ia harus pergi, paling lama satu menit.
- Pengaturan terbuka di jendelanya sendiri, jadi catatan tetap di tempatnya, di kanan bawah panel.
- Catatan hanya muncul saat panel sedang turun. Kemajuanmu disimpan, jadi tur melanjutkan dari tempat kamu berhenti, bahkan setelah kamu keluar dari Zembil.

## Nanti dan Jangan tampilkan lagi

Setiap catatan, kecuali yang terakhir, punya dua tombol:

- **Nanti** menyembunyikan tur selama tiga jam, atau sampai Zembil dibuka lagi.
- **Jangan tampilkan lagi** mengakhirinya untuk seterusnya. Kamu tetap bisa memunculkannya sendiri (lihat di bawah).

## Mengikuti tur lagi

Salah satu dari ini langsung memunculkan catatan berikutnya:

- **Tur** di bagian bawah bilah samping pengaturan.
- **Tur** di bagian bawah panel bar menu Zembil (klik ikon Zembil di bar menu).
- **Tur Zembil** di menu yang muncul saat kamu mengklik kanan atau Control-klik ikon Zembil.

Jika kamu sudah menyelesaikan semua tugas, tur dimulai lagi dari awal.
