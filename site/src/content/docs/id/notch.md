---
title: Notch dan maskot
description: Apa yang diberitahukan pulau di notch, dan maskot-maskot yang tinggal di sana.
section: look
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/mascot.md; docs/v2/capsule.md; docs/v2/busy.md; docs/v2/bat.md; docs/v2/flame.md; docs/v2/zembil.md; docs/v2/play.md; docs/v2/stroll.md; preview/Sources/NotchKit; preview/Sources/SettingsKit (Notch section).
Pictures: mascot-cast, island-tools, capsules, mascot-menu, settings-notch (how to make them: site/PICTURES.md).
Checked against the code: NotchSection.swift (rows and order), SettingsModel (defaults: status on, hover on, capsule on,
minimum 10 s in 0-60, stays open 5 s in 0-15 with 0 = Off, place Below, motion Normal), Settings.swift (mascot defaults to
the bat), MascotKind.offered/title, MascotPerch.canHangBelow (bat only), NotchIsland (isPanelOpen draws nothing,
showsStatus off keeps only the mascot, minimumSeconds, cardSeconds, answersEnabled = false so no Yes/No), NotchKitStrings
(Open Tab, Take a Stroll, Play), AppController.setUpIsland (.open(nil) toggles the panel), stroll.md (Playful 4-10 min,
Normal 20-40 min, Calm never on its own; none with Reduce Motion or Low Power Mode), play.md (menu rows only when they
would work, none with Reduce Motion, closes after 8 s), capsule.md (810 pt rule, compact form, full screen).
-->

## Pulau

Zembil mengubah notch Mac-mu menjadi layar status kecil, yaitu **pulau**. Selama panel tersembunyi, pulau menunjukkan apa yang sedang dikerjakan tab-tabmu:

- **Berjalan**: cincin berputar di samping notch. Saat program melaporkan kemajuannya, cincin itu terisi dan pulau menampilkan persentasenya.
- **Menunggu**: tanda tanya oranye. Agen seperti Claude Code memerlukan persetujuanmu, atau menunggu jawabanmu.
- **Selesai**: centang hijau saat sebuah perintah atau agen selesai.
- **Gagal**: silang merah saat berakhir dengan kesalahan.

Saat sebuah perintah selesai, gagal, atau menanyakan sesuatu, kartu kecil terbuka di bawah notch selama beberapa detik dan menyebutkan apa yang terjadi. Lalu kartu itu menyusut kembali menjadi tanda sampai kamu melihat hasilnya.

![Pulau dalam berbagai bentuk: tanda kerja kecil, kartu yang meminta persetujuan, kartu untuk uji yang lulus, daftar tiga tab yang sedang berjalan, dan keadaan yang sama di kapsul bar menu](/img/docs/id/island-tools.webp "Pulau, kartu-kartunya, dan daftarnya")

Selama panel turun, pulau tidak menampilkan apa pun: tab-tab di panel sudah menunjukkan kabar yang sama.

## Klik dan arahkan

- **Klik pulau** dan panel turun; klik lagi saat panel sedang turun dan panel naik, persis seperti tombol global. Saat pulau menampilkan kabar, klik itu membuka panel di tab yang bersangkutan.
- **Klik kartu** atau tombol **Buka Tab** di atasnya untuk langsung ke tab dan bagian itu.
- **Arahkan penunjuk ke pulau** untuk melihat daftar semua yang sedang berjalan, dengan berapa lama masing-masing sudah berjalan atau sejauh mana kemajuannya. Klik sebuah baris untuk ke tabnya.

Saat [Akun Claude](/id/docs/claude-accounts/) menyala, satu baris di bagian bawah daftar menampilkan akun aktif dan pemakaiannya. Klik baris itu untuk membuka menu akun.

> [!NOTE]
> Pulau tidak pernah menjawab pertanyaan agen atas namamu. Kartu untuk agen yang menunggu hanya membawamu ke tabnya, tempat kamu menjawab sendiri.

## Tanpa notch

Di layar tanpa notch, Zembil menaruh **kapsul** kaca kecil di tengah bar menu sebagai gantinya. Kapsul itu menampilkan maskot, apa yang berjalan (misalnya "Claude Code" atau perintahnya), topik agen atau foldernya jika ada ruang, dan berapa lama sudah berjalan atau persentasenya. Kartu dan daftar muncul darinya, sama seperti dari notch.

![Kapsul di bar menu: kelelawar, pnpm test berjalan di folder web selama 42 menit, dan cincin yang berputar](/img/docs/capsules.webp "Kapsul di layar tanpa notch")

Kapsul tetap di dekat tengah agar tidak menutupi menu aplikasi yang ada di depan. Di layar yang lebih sempit, kapsul memakai bentuk ringkasnya: maskot dan tanda. Saat tidak ada yang perlu dilaporkan, kapsul menutup; di Mac yang sama sekali tidak punya notch, kapsul kecil tetap ada sebagai rumah maskot. Jika kamu tidak menginginkannya, matikan **Tampilkan di bar menu tanpa notch** di Pengaturan → **Notch**.

Selama aplikasi layar penuh menyembunyikan bar menu, pekerjaan yang berjalan tidak ditampilkan di sana; pertanyaan dan hasil tetap datang sebagai kartu tersendiri.

Dengan beberapa layar, maskot tinggal di layar yang punya notch. Kapsul di layar lain mendapat salinannya yang lebih tenang selama ada sesuatu yang perlu dilaporkan.

## Maskot

Seekor makhluk kecil tinggal di samping notch, juga saat tidak ada yang terjadi. Pilih salah satunya di Pengaturan → **Notch** → **Maskot**:

- **Kelelawar**: maskot ikon aplikasi, dan bawaannya. Ia bergantung di tepi notch, terbungkus sayapnya.
- **Tekir**: kucing belang abu-abu yang berbaring di notch, kaki dan ekornya menjuntai di tepi.
- **Alev**: nyala api kecil yang hidup, makin tinggi apinya makin banyak kerjaan.
- **Zembil**: keranjang anyaman yang menjadi asal nama aplikasi ini, diturunkan dengan tali, matanya mengintip dari tepinya.
- **Tidak Ada**: tanpa maskot. Pulau tetap menampilkan tanda dan kartunya.

![Kelelawar (di bawah dan di samping notch), Tekir, Alev, dan Zembil dalam setiap suasana hati: diam, mengantuk, tidur, sibuk, menunggu, selesai, dan gagal](/img/docs/mascot-cast.webp "Kelelawar, Tekir, Alev, dan Zembil")

Masing-masing menampilkan kabar pulau dengan caranya sendiri, tetapi tandanya sama, jadi kamu bisa membaca suasana hatinya siapa pun yang ada di sana:

| Suasana hati | Tanda | Kelelawar | Tekir | Alev | Zembil |
|---|---|---|---|---|---|
| Diam | tenang, kecil | terbungkus, mata setengah terpejam | kaki di tepi | api kecil | ditarik ke atas |
| Sibuk | ada yang dikerjakan | cincin gema | gulungan benang wol | tiga lidah api tinggi | roti dan daun bawang di keranjang |
| Menunggu | **satu** anggota badan terangkat, menatapmu | satu sayap terbuka | satu kaki terangkat | satu lidah api terangkat | diturunkan dengan kartu |
| Selesai | **keduanya** terangkat, tertawa | kedua sayap | kedua kaki | kedua lidah api | tertawa, sebuah bintang |
| Gagal | berantakan | bergantung dengan satu kaki | tergeletak, telinga turun | padam, berasap | terguling |
| Tidur | mata terpejam | terbungkus jubahnya | kepala tertunduk | bara | kelopak tertutup |

Setelah beberapa menit tanpa kejadian apa pun, maskot mulai mengantuk, lalu tertidur. Matanya mengikuti penunjuk saat penunjuk mendekat, dan penunjuk yang diam di dekatnya sejenak akan membangunkannya. Satu klik membuatnya melompat, lalu membuka panel seperti klik pada pulau.

Maskot diam saja selama layarmu tidur, layar terkunci, atau aplikasi layar penuh menyembunyikan bar menu.

### Di bawah atau di samping notch

Kelelawar bisa bergantung di **Bawah** notch atau duduk di **Samping**-nya, di ruang sebelah kiri kamera. Yang lain selalu duduk di sampingnya. Kelelawar yang bergantung naik saat penunjuk mendekat atau panel terbuka, dan turun lagi saat jalannya kosong. Saat tombol tutup, perkecil, dan perbesar sebuah jendela ada di bawahnya, ia bergantung sedikit ke samping, atau tetap di atas jika tidak ada ruang.

## Bermain dengan maskot

Klik kanan (atau Control-klik) maskot untuk membuka menu kecilnya. Untuk kelelawar yang bergantung, klik kanan notch tempat ia bergantung.

- **Jalan-jalan**: ia berjalan-jalan sebentar di sepanjang bar menu lalu kembali.
- **Bermain**: ia langsung memulai permainan dengan penunjukmu.

![Menu maskot dengan Jalan-jalan dan Bermain](/img/docs/id/mascot-menu.webp "Klik kanan maskot.")

Sebuah baris hanya muncul jika bisa dijalankan saat itu. Misalnya, kelelawar tidak jalan-jalan atau bermain selama panel turun, karena ia bergantung di tempat panel turun. Dengan Kurangi Gerakan menyala, menu tidak terbuka. Menu tertutup sendiri setelah beberapa detik jika kamu tidak memilih apa pun.

Maskot juga melakukan hal-hal ini dengan sendirinya:

- **Jalan-jalan**: dengan gerak **Lincah** setiap 4 sampai 10 menit, dengan **Normal** sesekali (setiap 20 sampai 40 menit), dengan **Tenang** tidak pernah dengan sendirinya. Tidak pernah dalam Mode Daya Rendah atau dengan Kurangi Gerakan, dan tidak selama kamu sedang presentasi.
- **Permainan**: jika penunjuk terus berada di sekitar maskot, ia mula-mula melihat, lalu merasa terganggu, bersembunyi, dan akhirnya bermain dengan penunjuk. Saat sudah puas, ia membiarkan penunjuk selama satu atau dua menit.

Semua ini tidak menyentuh penunjukmu yang sebenarnya: Zembil tidak pernah menggerakkan, menyembunyikan, atau memperlambatnya. Jalan-jalan langsung berakhir saat pulau punya kabar, sebuah menu terbuka, atau panel turun, dan jalan-jalan yang dimulai sendiri juga berakhir saat penunjukmu menuju bar menu.

## Pengaturan notch

Pengaturan → **Notch**:

![Bagian Notch di pengaturan](/img/docs/id/settings-notch.webp "Pengaturan → Notch")

- **Pratinjau** di bagian atas menunjukkan notch sesuai pilihanmu. Pilih **Diam**, **Berjalan**, **Menunggu**, **Selesai**, atau **Gagal** di bawahnya untuk melihat setiap keadaan.
- **Maskot**: Kelelawar, Tekir, Alev, Zembil, atau Tidak Ada.
- **Posisi**: **Bawah** atau **Samping** (hanya kelelawar).
- **Gerak**: **Tenang**, **Normal** (bawaan), atau **Lincah**. Seberapa sering maskot bergerak dan jalan-jalan. Tidak tampil jika memilih **Tidak Ada**.
- **Tampilkan status saat panel tersembunyi** (menyala): tanda, kartu, dan daftar pulau. Matikan, dan pulau hanya menyisakan maskot.
- **Tampilkan detail saat diarahkan** (menyala): mengarahkan penunjuk ke pulau membuka kartu dan daftarnya.
- **Tampilkan di bar menu tanpa notch** (menyala): kapsul di layar tanpa notch.
- **Waktu minimum** (10 dtk, dari 0 sampai 60): pekerjaan yang lebih singkat dari ini tidak pernah muncul di pulau. Pertanyaan selalu muncul. Pada 0, semuanya langsung tampil.
- **Tetap terbuka** (5 dtk, dari 0 sampai 15): berapa lama kartu tetap terbuka dengan sendirinya. Pada **Mati**, kartu tidak pernah terbuka sendiri; arahkan penunjuk atau klik untuk melihatnya.

Tombol **Suara** di kanan bawah pratinjau membuka suara-suara yang bisa diputar pulau: [Suara](/id/docs/sounds/).
