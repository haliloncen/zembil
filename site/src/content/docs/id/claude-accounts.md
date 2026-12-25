---
title: Akun Claude
description: Simpan beberapa akun Claude, beralih di antaranya, dan lihat berapa sisa setiap batas.
section: agents
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/accounts.md; preview/Sources/AccountKit; preview/Sources/AccountViewKit; preview/Sources/accounts-demo/main.swift.
Pictures: settings-accounts, accounts-list, accounts-history, accounts-menubar (how to make them: site/PICTURES.md).
Note on accounts-settings (feat/acct-settings, 2026-12-19): the account cards moved from the agents dashboard's Claude Code tab to the
settings window's Claude accounts section, right under Account switching; the agents dashboard shows no accounts any more. The old
`accounts-demo cards` picture (accounts-settings) matched no place in the app and is gone; settings-accounts (`settings-demo
--window-pictures`, <code>-dark-7-accounts) shows the section at the window's first size with the cards on top.
Checked against the code: SettingsModel (claudeAccounts off, accountsMenuBar on), AccountSettings (autoSwitch off, readEvery
180 s, choices 180/300/600/900), AutoSwitchRules (90 / 95 in 50-99, gain 10 in 0-30, pause 5 min in 0-30 min, readings 20 min
in 5-60 min, priority, return on), Account.inRotation (on), AccountViewKitStrings (every label), AccountMenu (rows, Auto-switch,
Show accounts…, Rules and order…), AppController+Accounts (Show accounts… and a click on the notch's accounts notice open Settings → Claude accounts),
AccountsSectionView .settingsWindow (Change order… from two accounts, opens the accounts panel), PanelListCard (right-click Rename,
empty name = default), AccountCardView (the settings window's cards: double-click rename, right-click Rename and Remove Account),
accounts.md (switch transaction, immediate even during a turn, sign-in in a scratch folder, claude-swap, accounts.json),
How long a login lasts: AccountViewKit/LoginLine.swift, AccountsLink.islandNotice, AccountMenu.rows; AccountKit Account.loginTime (soon = 3 days), AutoSwitchPolicy, AccountService (sayLoginEnds, finishSignIn);
the 30 days and "using Claude Code does not extend it": code.claude.com/docs/en/authentication and accounts.md, "The end of a login".
-->

Zembil bisa menyimpan login beberapa akun Claude dan mengalihkan Claude Code di antaranya, secara manual atau dengan sendirinya sebelum batas pemakaian tercapai. Zembil menunjukkan berapa banyak batas 5 jam dan batas mingguan setiap akun yang sudah terpakai, di bar menu, di notch, dan di jendela pengaturan.

## Menyalakannya

Fitur ini mati secara bawaan, dan selama mati, Zembil tidak membaca login, file Claude, atau apa pun dari jaringan untuk fitur ini.

Buka Pengaturan (<kbd>⌘</kbd><kbd>,</kbd>) → **Akun Claude** dan nyalakan **Peralihan akun**. Lebih ke bawah, setelah kartu-kartu akun, sakelar **Tampilkan di bar menu** (menyala secara default) memberi akun-akun item sendiri di bar menu.

Setelah menyala, akun-akun muncul di tiga tempat:

- **Item bar menu**: klik untuk membuka panel akun.
- **Jendela pengaturan**: di Pengaturan → **Akun Claude**, tepat di bawah **Peralihan akun**, satu kartu untuk setiap akun, dengan **Simpan login saat ini** dan **Masuk ke akun lain** di bawahnya. **Tampilkan di bar menu** dan kartu **Beralih otomatis** ada setelah kartu-kartu itu; gulir ke bawah untuk melihatnya. **Tampilkan akun…** di menu notch membuka bagian ini.
- **Notch**: arahkan penunjuk ke pulau, dan akun aktif ada di bagian bawah daftarnya. Klik baris itu untuk membuka menu berisi setiap akun, **Beralih otomatis**, **Tampilkan akun…**, dan **Aturan dan urutan…**.

![Bagian Akun Claude di jendela pengaturan: Peralihan akun, satu kartu untuk masing-masing dari tiga akun dengan paketnya, pemakaian 5 jam dan mingguannya, serta Ikut beralih otomatis, lalu Simpan login saat ini, Masuk ke akun lain, Ubah urutan… dan Tampilkan di bar menu](/img/docs/en/settings-accounts.webp "Pengaturan → Akun Claude")

## Menambahkan akun

- **Simpan login saat ini** menyimpan akun yang sedang dipakai Claude Code untuk login saat ini.
- **Masuk ke akun lain** membuka tab baru yang menjalankan proses masuk Claude Code di folder sementara yang terpisah, jadi login-mu saat ini tidak tersentuh. Zembil mencegah browser terbuka dengan sendirinya: buka tautan yang dicetak tab itu di browser tempat akun yang kamu inginkan sudah masuk. Saat proses masuk selesai, Zembil menyimpan akun baru dan menghapus salinan sementaranya.

Jika Claude Code masuk dengan akun yang belum kamu simpan, panel menyebutkannya dan menawarkan **Simpan**.

Hanya login Claude yang bisa dialihkan. Jika Claude Code memakai kunci API, Zembil memberitahumu dan tidak menyentuhnya.

## Beralih

Klik **Alihkan** di kartu sebuah akun (di panel, buka kartunya dulu), atau pilih akun itu di menu notch. Sejak itu Claude Code memakai akun tersebut.

![Panel akun: akun aktif di atas dengan pemakaiannya, lalu empat akun menurut urutan prioritas, yang pertama terbuka dengan detailnya](/img/docs/id/accounts-list.webp "Panel akun")

Peralihan, manual maupun otomatis, terjadi seketika, bahkan saat Claude sedang menjawab. Claude Code mengambil akun baru dalam sekitar 30 detik dan melanjutkan; tidak perlu memulai ulang.

Yang dilakukan peralihan, langkah demi langkah:

1. Zembil memeriksa dulu apakah akun yang dipilih masih bisa masuk, dengan memperbarui login-nya di Anthropic. Jika Anthropic menolaknya, tidak ada yang berubah dan akun itu menampilkan **Masuk lagi**.
2. Zembil mengambil kunci yang sama yang dipakai Claude Code untuk login-nya, sehingga keduanya tidak pernah menulis pada saat yang sama.
3. Zembil menyimpan login saat ini ke salinan akun itu di rantai kuncimu. Login yang bukan milik akun tersimpan mana pun juga disimpan, tidak pernah hilang.
4. Zembil menaruh login akun yang dipilih di tempat Claude Code menyimpannya, dan hanya mengubah entri akun di `~/.claude.json`. Setiap byte lain di file itu tetap seperti semula.
5. Zembil membaca keduanya kembali. Jika ada yang gagal, ia mengembalikan login yang lama.

Zembil tidak pernah memperbarui login akun yang aktif; Claude Code melakukannya sendiri, dan dua program yang memperbarui login yang sama akan saling membatalkan.

Setelah peralihan, notch menampilkan **Beralih ke …** selama beberapa detik. Klik untuk membuka Pengaturan → **Akun Claude**.

> [!NOTE]
> Jika claude-swap sedang berjalan, Zembil sama sekali tidak beralih dan menampilkan **claude-swap sedang mengelola akun**. Keluar dari claude-swap agar Zembil dapat beralih.

## Beralih dengan sendirinya

Nyalakan **Beralih otomatis** di panel, di kartu **Beralih otomatis** di Pengaturan → **Akun Claude**, atau di menu notch (bawaannya mati). Saat akun aktif mencapai batasnya, Zembil beralih ke akun berikutnya yang:

- menyalakan **Ikut beralih otomatis** (di panel dan di kartu-kartu jendela pengaturan; setiap akun awalnya menyala),
- sudah masuk, dengan login yang belum kedaluwarsa,
- punya pembacaan yang masih baru, dan
- jelas punya ruang tersisa lebih banyak daripada akun aktif.

Aturannya ada di jendela pengaturan: Pengaturan → **Akun Claude**, di kartu **Beralih otomatis**. **Aturan ›** di panel akun membukanya di sana. **Aturan dan urutan…** di menu notch dan **Ubah urutan…** di bawah kartu-kartu di jendela pengaturan (jika ada dua akun atau lebih) membuka panel akun, tempat kamu juga mengatur urutannya.

| Aturan | Bawaan | Fungsinya |
|---|---|---|
| **Batas 5 jam** | 90% | Meninggalkan akun saat pemakaian 5 jamnya mencapai nilai ini (50 sampai 99%). |
| **Batas mingguan** | 95% | Meninggalkan akun saat pemakaian mingguannya mencapai nilai ini (50 sampai 99%). |
| **Akun berikutnya** | **Menurut prioritas** | **Menurut prioritas** memakai akun tertinggi di daftar yang masih punya ruang. **Paling longgar** memakai akun dengan ruang tersisa terbanyak. |
| **Kembali ke prioritas** | Nyala | Saat akun yang lebih tinggi direset dan punya ruang lagi, kembali ke akun itu. |

Di bawah **Lainnya**:

| Aturan | Bawaan | Fungsinya |
|---|---|---|
| **Selisih minimum** | 10 poin | Akun berikutnya perlu setidaknya sebanyak ini poin ruang lebih (0 sampai 30). |
| **Jeda antarperalihan** | 5 mnt | Setidaknya selama ini di antara dua peralihan otomatis, kecuali sebuah akun sudah mencapai batasnya (tanpa jeda sampai 30 menit). |
| **Pembacaan berlaku** | 20 mnt | Pembacaan yang lebih lama dianggap tidak diketahui sampai akun dibaca lagi (5 sampai 60 menit). |

Panel juga memberitahumu apa yang akan terjadi berikutnya, misalnya "Akan beralih ke Pribadi pada 95% dari minggu ini". Kartu **Beralih otomatis** di pengaturan juga menunjukkan hal yang sama.

Beberapa hal yang perlu diketahui:

- **Prioritas adalah urutan daftar.** Seret kartu akun ke atas atau ke bawah di panel untuk mengubahnya.
- **Batas hanya dihitung untuk jenis batas yang dimiliki akun.** Beberapa akun tidak punya batas 5 jam atau batas mingguan; akun itu menampilkan **Tanpa batas 5 jam** atau **Tanpa batas mingguan** sebagai ganti batang.
- **Kembali ke prioritas hanya mengikuti peralihan otomatis, dan hanya dengan Menurut prioritas.** Setelah kamu beralih secara manual, atau masuk sendiri ke akun lain di Claude Code, Zembil membiarkanmu di sana.
- **Saat semua akun sudah mencapai batasnya**, Zembil tetap di tempatnya dan menyebutkannya di notch, beserta berapa lama lagi sampai akun pertama punya ruang kembali.

### Saat sebuah akun tidak bisa digunakan

Sebelum beralih, Zembil memeriksa login akun itu di Anthropic. Jadi, peralihan otomatis tidak pernah memindahkan Claude Code ke login yang sudah tidak berfungsi.

- **Login akun itu sudah kedaluwarsa:** Zembil langsung melanjutkan ke akun berikutnya yang memenuhi syarat dan memberitahumu: "Beralih ke Personal · Work harus masuk lagi".
- **Pemeriksaan gagal karena alasan lain**, misalnya tidak ada koneksi atau server sedang sibuk: Zembil mencoba sekali lagi akun yang sama setelah dua detik, lalu melanjutkan ke akun berikutnya. Akun tadi dicoba lagi nanti, mula-mula setelah 30 detik dan paling lama setelah 10 menit.
- **Login akun yang sedang dipakai kedaluwarsa atau berhenti berfungsi:** Zembil juga meninggalkan akun itu, tanpa menunggu batas tercapai. Jika semua akun lain sudah melewati batas yang kamu atur, Zembil memilih akun dengan ruang tersisa terbanyak yang jatah pemakaiannya belum habis. Jika kamu sendiri yang keluar dengan `/logout`, Zembil tidak mengubah apa pun.
- **Tidak ada akun lain yang bisa dipakai:** Zembil tetap di tempatnya dan menampilkan **Tidak ada akun lain yang dapat digunakan**.

## Berapa lama login berlaku

Login Claude berakhir sekitar 30 hari setelah kamu masuk. Memakai Claude Code tidak memperpanjangnya; hanya masuk lagi yang memperpanjangnya ([Anthropic menjelaskannya di sini, dalam bahasa Inggris](https://code.claude.com/docs/en/authentication#check-when-a-stored-login-ends)).

Karena itu kartu setiap akun, di jendela pengaturan dan di panel akun, menunjukkan berapa lama lagi login-nya berlaku, misalnya **Login: sisa 24 hari**. Arahkan penunjuk ke baris ini untuk melihat tanggalnya. Claude bisa saja mengakhiri login beberapa hari lebih cepat dari itu. Jika tidak diketahui kapan sebuah login berakhir, kartu bertuliskan **Login: akhir tidak diketahui**; tanggalnya muncul setelah kamu masuk lagi.

- **Dalam 3 hari terakhir** baris itu berubah menjadi peringatan dengan tombol **Perbarui login…**. (Di daftar pada panel, buka kartunya untuk melihat tombol itu.) Tombol ini membuka tab baru untuk masuk ke akun tersebut, sama seperti **Masuk ke akun lain**. Notch juga memberitahumu, satu kali: **Login: sisa 3 hari**, beserta nama akunnya. Notch tidak memberi tahu soal akun yang tidak sedang dipakai dan yang setelan **Ikut beralih otomatis**-nya mati.
- **Kamu juga bisa masuk lebih awal.** Klik kanan kartu akun di jendela pengaturan lalu pilih **Perbarui login…**. Jika itu akun yang sedang dipakai, Zembil langsung menyerahkan login baru ke Claude Code.
- **Saat login sudah berakhir**, kartu bertuliskan **Login kedaluwarsa** dan menampilkan **Masuk lagi**. Kamu tidak bisa beralih ke akun itu sampai kamu masuk.

Saat login akun yang sedang dipakai berakhir, **Beralih otomatis** pindah ke akun yang login-nya masih berlaku. Jika tidak ada akun yang bisa menggantikan, notch bertuliskan **Login kedaluwarsa; tidak ada akun lain**. Jika **Beralih otomatis** mati, tulisannya **Login kedaluwarsa; harus masuk lagi**.

## Riwayat

Panel akun menyimpan riwayat apa saja yang terjadi pada akunmu: setelah semalaman agen bekerja, kamu bisa melihat apa yang dilakukan beralih otomatis. Klik jam di ujung baris **Aturan ›** di panel akun; **Kembali** atau <kbd>Esc</kbd> membawamu kembali ke akun. Jika belum ada akun yang disimpan, jam itu ada di bagian atas panel.

**Riwayat** menampilkan, dari yang terbaru, di bawah **Hari ini**, **Kemarin**, dan tanggal-tanggal sebelumnya:

- setiap peralihan, **Manual** atau **Otomatis**, beserta alasannya (misalnya “batas 5 jam di 95%”) dan pemakaian 5 jam dan mingguan akun-akun pada saat itu,
- peralihan yang gagal, beserta alasannya,
- login yang berubah di luar Zembil, misalnya `/login` di terminal (**Diubah di luar Zembil**),
- akun yang ditambahkan atau dihapus, login yang ditolak, dan saat-saat semua akun mencapai batasnya.

![Halaman Riwayat di panel akun: peralihan manual dan otomatis di bawah Hari ini, Kemarin, dan satu hari sebelumnya, masing-masing dengan jam, kedua akun, alasan, dan pemakaian saat itu; di bawah, Disimpan 30 hari, maksimal 1000 entri dan Hapus…](/img/docs/id/accounts-history.webp "Riwayat")

Entri disimpan 30 hari, maksimal 1000; yang tertua hilang lebih dulu. 100 entri pertama ditampilkan, dan **Tampilkan yang lebih lama** menambah 100 lagi. **Hapus…** di bagian bawah halaman bertanya dulu di halaman itu sendiri, lalu menghapus seluruh riwayat.

## Item bar menu

Item akun menampilkan sosok orang di dalam cincin; bagian cincin yang menyala adalah pemakaian akun aktif. Di bawah **Bar menu menampilkan** di panel, kamu memilih apa yang muncul di sampingnya:

| Pilihan | Yang ditampilkan item |
|---|---|
| **Otomatis** (bawaan) | Sesuai yang dimiliki akun: kedua angka bertumpuk, atau satu batas yang dimilikinya |
| **5 j** | Angka 5 jam |
| **Minggu** | Angka mingguan |
| **5 j + minggu** | Kedua angka, bertumpuk |
| **Batang** | Batang kecil untuk setiap batas |
| **Ikon** | Ikonnya saja |

**Tampilkan nama akun** menaruh nama akun aktif sebelum angka-angkanya; akun yang tidak pernah kamu ganti namanya menampilkan inisialnya di sana. Item berubah kuning tua saat akun aktif mencapai batasnya, dan merah pada 100% atau saat login-nya sudah kedaluwarsa. Di panel, pemakaian berubah kuning tua dalam 15 poin dari batas dan merah koral saat mencapai batas.

![Item akun di bar menu dalam setiap tampilannya](/img/docs/id/accounts-menubar.webp "Item bar menu")

Untuk menyembunyikan item ini, matikan **Tampilkan di bar menu** di Pengaturan → **Akun Claude**. Semuanya tetap bisa dijangkau dari notch dan jendela pengaturan. **Bar menu menampilkan** dan **Tampilkan nama akun** juga ada di bagian itu.

## Nama

Awalnya sebuah akun dinamai menurut alamat e-mailnya, yaitu bagian sebelum @. Untuk memberinya nama yang mudah kamu kenali, klik kanan kartunya di panel atau di jendela pengaturan dan pilih **Ubah Nama** (atau klik pensil di samping e-mail di kartu yang terbuka di panel), atau klik dua kali namanya di kartu di jendela pengaturan. Ketik nama lalu tekan <kbd>↩</kbd>. Nama kosong kembali ke bawaannya.

Untuk menghapus akun, klik kanan kartunya di Pengaturan → **Akun Claude** dan pilih **Hapus Akun**, lalu **Hapus**. Salinannya di rantai kuncimu ikut terhapus.

## Seberapa sering Zembil membaca batas

**Interval pembacaan** di panel mengatur seberapa sering pemakaian akun aktif dibaca: 3 (bawaan), 5, 10, atau 15 menit. Anthropic hanya menjawab sekitar 30 permintaan pemakaian per akun per jam, jadi Zembil tidak pernah membaca lebih sering dari setiap 3 menit. **Segarkan** membaca lagi, tetapi tidak lebih cepat dari interval yang sama. Akun yang tidak sedang kamu pakai dibaca lebih jarang, kecuali beralih otomatis membutuhkan pembacaan baru darinya.

Jika Anthropic menjawab "too many requests", Zembil dengan sendirinya menunggu lebih lama sebelum bertanya lagi. Akun yang login-nya sudah kedaluwarsa menampilkan **Masuk lagi** dan tidak dibaca sampai kamu melakukannya.

## Tempat data disimpan

- **Login**: Zembil menyimpan salinannya di rantai kunci login-mu, satu item miliknya sendiri per akun tersimpan, dan tidak pernah di file miliknya sendiri.
- **Semua yang lain** (nama, e-mail, paket, pembacaan terakhir, kapan setiap login berakhir, urutan, dan keadaan aturan) ada di `~/Library/Application Support/Zembil/accounts.json`, yang hanya bisa dibaca olehmu. File ini tidak berisi token atau kata sandi.
- **Riwayat** ada di `~/Library/Application Support/Zembil/accounts-history.json`, yang hanya bisa dibaca olehmu: nama akun, waktu, persentase, dan alasan. File ini tidak berisi token atau kata sandi.
- **File pengaturan** yang kamu ekspor membawa sakelar nyala/mati dan aturannya, tidak pernah akunnya.
- **Jaringan**: Zembil bertanya kepada Anthropic tentang pemakaian dan paket setiap akun tersimpan, dan memperbarui login akun tersimpan saat membacanya atau beralih ke akun itu. Tidak ada yang lain.

Selengkapnya di [Privasi](/id/docs/privacy/).
