---
title: Suara
description: Suara singkat saat agen membutuhkanmu atau perintah panjang selesai, dan cara mengubah atau membisukannya.
section: look
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/sounds.md; preview/Sources/SoundKit (SoundEvent, SoundRouter, SoundCatalog);
preview/Sources/SettingsKit/Sections/SoundsPage.swift; SettingsKitStrings (Sounds); ZembilMenuKit (speaker).
Pictures: settings-sounds (how to make them: site/PICTURES.md).
-->

Zembil bisa memutar suara singkat saat sesuatu terjadi di tab yang tidak sedang kamu lihat: agen menanyakan sesuatu, build panjang selesai, uji gagal. Setiap suara terkait dengan kabar yang juga ditampilkan [notch](/id/docs/notch/), jadi kamu bisa berpaling dari layar dan tetap tahu kapan harus kembali.

## Kapan Zembil memutar suara

| Peristiwa | Kapan | Suara |
|---|---|---|
| **Menunggu Anda** | Agen meminta persetujuan atau jawaban | Glass |
| **Agen selesai** | Agen mengakhiri gilirannya | Hero |
| **Perintah panjang selesai** | Perintah yang berjalan setidaknya selama **Waktu minimum** notch (bawaannya 10 detik) selesai dengan baik | Bottle |
| **Kesalahan** | Perintah panjang seperti itu, atau agen, berakhir dengan kesalahan | Basso |
| **Bel terminal** | Program membunyikan bel atau mengirim pemberitahuan | Tink |
| **Akun beralih** | [Akun Claude](/id/docs/claude-accounts/) beralih dengan sendirinya | Purr, bawaannya mati |

Semuanya adalah suara pendek bawaan macOS. **Akun beralih** hanya tercantum selama Akun Claude menyala, dan hanya diputar untuk peralihan yang dilakukan Zembil sendiri (saat mencapai batas, atau kembali ke akun yang lebih tinggi dalam urutanmu), tidak pernah untuk peralihan yang kamu lakukan. Saat pembaruan siap, pemberitahuannya di notch memutar suaranya sendiri, Submarine, selama **Putar suara** menyala. Ia tidak punya baris di daftar, dan membisukan suara juga membungkamnya.

## Satu momen, satu suara

Zembil menjaga suaranya tetap tenang:

- **Hanya di tempat yang tidak sedang kamu lihat.** Jika tab itu ada di depanmu, Zembil tetap diam. Melihat berarti: panel sedang turun dan memegang keyboard, tab itu yang sedang tampil di layar, dan kamu berada di baris terbarunya, tidak sedang menggulir ke belakang.
- **Satu suara untuk serentetan kabar.** Kabar yang datang dalam setengah detik memutar satu suara, yang paling penting: **Menunggu Anda**, lalu **Kesalahan**, **Agen selesai**, **Perintah panjang selesai**, **Akun beralih**, dan **Bel terminal**. Enam build yang selesai bersamaan menghasilkan satu suara.
- **Tanpa pengulangan.** Kabar yang sama dari tab yang sama dalam 5 detik diputar sekali. Jarak antarsuara setidaknya 1,2 detik, dan peristiwa yang sama diputar paling banyak sekali setiap 4 detik. Jika agen kedua bertanya tak lama setelah yang pertama, kamu tetap mendengarnya, 4 detik setelah yang pertama.
- **Bel yang menyertai kabar tidak terdengar dua kali.** Banyak program membunyikan bel saat selesai atau bertanya. Bel dalam 2 detik dari kabar lain dari tab yang sama dianggap bagian darinya. Inilah sebabnya bel yang berdiri sendiri terdengar sekitar 2 detik terlambat.
- **Awal yang tenang.** Tidak ada yang diputar dalam 8 detik pertama setelah Zembil mulai, atau dalam 3 detik pertama tab atau bagian baru, jadi prompt pertama shell tidak dianggap kabar.

## Mengubah suara

Buka pengaturan dan pilih **Suara** di bilah samping (<kbd>⌘</kbd><kbd>5</kbd>). Kapsul **Suara** di kanan bawah gambar notch di **Notch** (bertuliskan **Nyala** atau **Mati**) juga membawamu ke sana. Bagian ini berisi:

- **Putar suara**: sakelar utama.
- **Volume**: seberapa keras, sebagai bagian dari volume Mac-mu sendiri. Bawaannya 60%. Zembil tidak pernah mengubah volume Mac-mu. Saat kamu melepas penggeser, kamu mendengar tingkat yang baru sekali.
- **Peristiwa**: satu baris per peristiwa, dengan tombol putar untuk mendengarnya, suara yang dipilih, dan sebuah sakelar.
- **Juga saat saya melihat**: memutar suara juga untuk tab yang ada di depanmu. Bawaannya mati.
- **Suara bawaan** di kanan atas: mengembalikan suara dan sakelar setiap peristiwa, volume, dan **Juga saat saya melihat** ke keadaan awal. Sakelar utama tetap seperti apa adanya.

Klik sebuah suara untuk memilih yang lain dari daftar: **Tanpa suara**, suara-suara macOS, dan **Suara Anda**. Memilih suara memutarnya sekali dan menyalakan peristiwanya; memilih **Tanpa suara** membiarkan sakelarnya seperti apa adanya.

![Bagian Suara di jendela pengaturan: Putar suara, Volume, dan setiap peristiwa dengan suara dan sakelarnya](/img/docs/id/settings-sounds.webp "Pengaturan → Suara")

## Suaramu sendiri

Taruh file suara di folder `Sounds` di Library-mu (`~/Library/Sounds`), atau di `/Library/Sounds` untuk semua pengguna Mac itu. File-file itu muncul di daftar di bawah **Suara Anda**. Zembil membaca file AIFF, WAV, CAF, MP3, M4A, SND, dan AU; Zembil mencantumkannya menurut nama dan memutarnya lewat macOS, tanpa menyalinnya.

Zembil membaca daftarnya saat kamu pertama kali membuka pengaturan. Suara yang kamu tambahkan selama Zembil berjalan baru muncul setelah kamu keluar lalu membuka Zembil lagi.

Jika suara yang kamu pilih kemudian hilang, peristiwanya memutar suara bawaannya, dan daftar menampilkan nama yang hilang itu dengan "Tidak ada di Mac ini".

## Membisukan

Klik ikon speaker di kanan atas [panel bar menu](/id/docs/menu-bar/) untuk membisukan semua suara sekaligus; klik lagi untuk mengaktifkannya kembali. Menu klasik (klik kanan ikon Zembil) punya pilihan yang sama: **Bisukan suara**, atau **Aktifkan suara** saat sedang dibisukan. Keduanya mematikan dan menyalakan **Putar suara**, dan membisukan juga menghentikan suara yang sedang diputar. Panel tetap terbuka, jadi kamu bisa melihat ikon speaker berubah.

> [!NOTE]
> Fokus dan Jangan Ganggu di macOS tidak membisukan suara Zembil. macOS tidak mengizinkan aplikasi seperti Zembil melihat apakah Fokus sedang aktif tanpa meminta izin tambahan. Pakai ikon speaker di panel bar menu sebagai gantinya.

Zembil memutar suaranya melalui keluaran yang dipilih di Pengaturan Sistem → Suara → **Keluaran**. Pilihan **Putar efek suara melalui** di sana tidak berlaku untuknya.
