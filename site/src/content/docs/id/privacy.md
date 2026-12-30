---
title: Privasi
description: Apa yang dibaca Zembil, apa yang disimpannya, dan apa yang keluar dari Mac-mu.
section: help
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/agents.md (what is read, the index); docs/v2/accounts.md (storage, keychain, usage
endpoint, sign-in); docs/v2/updates.md (appcast, Sparkle); docs/v2/zembilpanel.md (menubar.log); preview/bundle/Info.plist
(usage descriptions, no SUEnableSystemProfiling); preview/packaging/homebrew/zembil.rb (zap paths);
preview/Sources/TerminalPreview/Log.swift; HotKeyKit/GlobalHotKey.swift; PtyKit/ZshIntegration.swift; docs/v2/tabs.md ("Restoring tabs");
RestoreKit (SessionStore, SavedOutput, SessionKeeper); TerminalPreview/AppController+Restore.swift; AccountKit/Model/Account.swift
(what accounts.json holds); SmartCardKit (FileKind: the first 8 KB; PageBody, MarkdownPage); GhosttyTerminalFixed TerminalFileStaging (dragged pictures);
SmartKit/CopyQuestion.swift and docs/v2/paste.md, "Programs and the clipboard".
Site: src/components/sections/Privacy.astro.
-->

Zembil adalah terminal, jadi ia melihat apa yang kamu ketik dan apa yang dicetak perintah-perintahmu. Semua itu tetap di Mac-mu. Halaman ini mencantumkan semua yang dibaca, disimpan, dan dikirim Zembil.

## Tanpa pelacakan

Zembil tidak punya analitik, telemetri, unggahan laporan crash, iklan, atau pendaftaran. Zembil tidak menghitung cara kamu memakainya, dan tidak mengirim apa yang terjadi di terminalmu ke mana pun.

## Tanpa izin khusus

Zembil tidak meminta akses Aksesibilitas, Pemantauan Input, atau Perekaman Layar. [Tombol global](/id/docs/global-key/) berfungsi tanpa semua itu.

Perintah yang kamu jalankan di Zembil berjalan sebagai bagian dari Zembil. Jadi saat sebuah perintah ingin mengakses folder Desktop, Dokumen, atau Unduhan, disk jaringan atau disk lepas-pasang, jaringan lokal, kamera, mikrofon, atau aplikasi lain, macOS bertanya atas nama Zembil, misalnya "Perintah yang Anda jalankan di terminal ingin mengakses folder Desktop Anda." Apa yang kamu izinkan di sana berlaku untuk perintah yang kamu jalankan di Zembil.

## Yang dikirim lewat jaringan

Hanya tiga hal, dan dua yang terakhir hanya jika kamu memintanya.

**Pembaruan.** Sekali sehari Zembil bertanya kepada `zembil.halil.works` apakah ada versi yang lebih baru. Permintaan itu memberi tahu server versi Zembil yang kamu pakai; profil sistem opsional yang bisa dikirim pembaru (Sparkle) dimatikan. Versi baru diunduh dari rilis Zembil di GitHub, dan Zembil memeriksa tanda tangannya sebelum membongkarnya. Kamu bisa memilih untuk memasang pembaruan sendiri: lihat [Pembaruan](/id/docs/updates/).

**Akun Claude**, hanya selama kamu menyalakannya di Pengaturan → **Akun Claude**. Zembil lalu bertanya kepada Anthropic, dengan login milik setiap akun tersimpan:

- `api.anthropic.com` untuk batas pemakaian dan paket setiap akun,
- `platform.claude.com` untuk memperbarui login akun tersimpan yang tidak sedang dipakai, saat pemakaiannya dibaca atau sebelum Zembil beralih ke akun itu.

Zembil tidak pernah memperbarui login yang sedang dipakai Claude Code; Claude Code melakukannya sendiri. Dengan Akun Claude mati, Zembil tidak membaca login apa pun dan tidak mengirim apa pun ke Anthropic. Lihat [Akun Claude](/id/docs/claude-accounts/).

**Halaman web dan file Markdown di kartu pratinjau**, hanya setelah kamu mengklik **Muat**. File HTML atau Markdown yang kamu buka di [kartu pratinjau](/id/docs/preview-card/) tidak bisa mengakses internet dengan sendirinya. Jika file itu merujuk ke internet, kartu memberitahumu, dan **Muat** mengizinkan halaman yang satu ini mengambil apa yang dimintanya sampai kamu menutup kartu; file Markdown hanya mengambil gambar-gambarnya.

Semua hal lain yang kamu lihat di Zembil, seperti notch, dasbor, dan bagian lain dari kartu pratinjau, dibuat di Mac-mu.

## Yang dibaca Zembil di Mac-mu

- **Apa yang berjalan di terminal**, untuk menampilkannya dan untuk mengetahui apa yang sedang dikerjakan sebuah tab: teksnya, perintah yang berjalan, foldernya, dan kapan perintah itu berakhir. Zembil memulai zsh dengan integrasi kecil miliknya sendiri yang melaporkan hal-hal ini; file zsh-mu sendiri dibaca seperti biasa dan tidak diubah. Tidak ada yang dicatat di log. Semua ini ditulis ke disk hanya untuk memulihkan tab-tabmu saat Zembil dibuka lagi: lihat “Tab-tabmu dan yang ditampilkannya” di bawah.
- **File sesi agen**, untuk [dasbor agen](/id/docs/agents-dashboard/), dan hanya selama dasbor tampil di layar: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`), dan Cursor Agent (`~/.cursor/chats`). Zembil hanya mengambil angka dari file-file itu: token, waktu, nama model, id sesi, dan folder proyek. Zembil melewati teks percakapanmu: teks itu tidak pernah didekode, disimpan, atau ditampilkan.
- **Daftar proses yang berjalan**, untuk menunjukkan sesi agen mana yang sedang berjalan dan apa yang dipakai perintah sebuah tab (CPU, memori).
- **File dan folder yang muncul di terminal**, saat kamu mengarahkan penunjuk ke sana: apakah ada dan jenisnya apa, serta, untuk daftar <kbd>⌘</kbd><kbd>Y</kbd>, kapan terakhir berubah dan paling banyak 8 KB pertamanya, untuk membedakan teks dari file lain. Sisa isi file hanya dibaca saat kamu membukanya di [kartu pratinjau](/id/docs/preview-card/), dan untuk halaman web atau file Markdown juga apa yang dipakainya: file di folder halaman itu, atau gambar yang disebut teksnya. Lihat [Jalur dan tautan pintar](/id/docs/smart-paths/).
- **Dengan Akun Claude menyala**: login Claude Code di rantai kuncimu (atau di `~/.claude/.credentials.json`, jika Claude Code menyimpannya di sana) dan akun yang dipakainya untuk masuk di `~/.claude.json`, untuk menyimpan akun dan, saat beralih atau saat ada login baru, untuk mengubahnya.

## Papan klipmu

Yang kamu salin sendiri, dengan memilih teks atau dengan <kbd>⌘</kbd><kbd>C</kbd>, langsung masuk ke papan klip. Program di terminal hanya bisa meminta, termasuk program di komputer lain lewat ssh, seperti yang dilakukan vim, tmux, dan Claude Code: Zembil menampilkan teksnya dengan pertanyaan **Salin teks ini?**, dan tidak ada yang disalin sampai kamu mengeklik **Salin**. Tidak ada program yang bisa membaca papan klipmu lewat Zembil.

## Yang disimpan Zembil

| Apa | Di mana |
|---|---|
| Pengaturanmu | `~/Library/Preferences/works.halil.zembil.plist` |
| Dengan **Pulihkan tab saat Zembil dibuka** menyala (awalnya menyala): tab-tabmu dan, sejak Zembil ditutup sampai dibuka lagi, teks yang ditampilkannya. Selengkapnya di bawah | `~/Library/Application Support/Zembil/Session` |
| Indeks dasbor: sejauh mana setiap file agen sudah dibaca dan angka-angkanya, tidak pernah teks | `~/Library/Application Support/Zembil/agents-index.plist` |
| Dengan Akun Claude menyala: nama, alamat e-mail, id dari Anthropic untuk akun dan organisasinya, nama organisasi, paket, pembacaan pemakaian, kapan setiap login berakhir, dan urutan akun. Setelah login baru, juga tanda pendek satu arah dari login yang sebelumnya dipakai Claude Code; tidak ada login yang bisa dibuat dari tanda itu. File ini tidak pernah berisi login | `~/Library/Application Support/Zembil/accounts.json` |
| Dengan Akun Claude menyala: riwayat akun (peralihan beserta waktu, alasan, dan persentase), tidak pernah login | `~/Library/Application Support/Zembil/accounts-history.json` |
| Dengan Akun Claude menyala: login akun-akun tersimpanmu, dan salinan login yang ditemukan Zembil yang bukan milik akun tersimpan mana pun | Rantai kunci login-mu, satu item per login di bawah `works.halil.zembil.accounts` |
| Klik pada ikon bar menu, untuk menemukan masalah bar menu: waktu, posisi di layar, dan apa yang diputuskan Zembil, tidak pernah judul tab, jalur, akun, atau teks yang diketik | `~/Library/Logs/Zembil/menubar.log`, paling besar 64 KB ditambah satu file lama |
| Salinan gambar yang kamu seret ke terminal dari aplikasi lain, seperti browser, agar program di terminal bisa membukanya | `ghostty-paste` di folder sementaramu; salinan yang lebih lama dari sehari dihapus saat kamu menyeret gambar lagi |
| Pembaruan yang diunduh sampai dipasang | `~/Library/Caches/works.halil.zembil` |
| File kosong yang mencegah salinan kedua Zembil berjalan | `~/Library/Application Support/Zembil/running.lock` |

macOS mungkin juga menyimpan cache web kecil untuk pemeriksaan pembaruan di `~/Library/HTTPStorages/works.halil.zembil`. Zembil menulis beberapa baris tentang dirinya sendiri ke log sistem macOS, seperti kapan ia mulai dan tombol global mana yang diambilnya, tidak pernah apa yang terjadi di shell.

### Tab-tabmu dan yang ditampilkannya

**Pulihkan tab saat Zembil dibuka** di Pengaturan → **Umum** awalnya menyala. Selama menyala, Zembil menyimpan di `~/Library/Application Support/Zembil/Session`:

- **Tab-tabmu**: urutan dan split-nya, folder setiap bagian, nama yang kamu berikan pada tab, dan di bagian mana Claude Code sedang berjalan. Zembil menulisnya sesaat setelah ada yang berubah dan saat kamu keluar.
- **Yang ditampilkan bagian-bagiannya**: saat Zembil ditutup, teks setiap bagian, dengan warnanya dan apa yang masih bisa kamu gulir ke atas. Paling banyak 10.000 baris terakhir (4 MB) per bagian dan 32 MB seluruhnya. Layar program layar penuh, seperti vim, tidak disertakan.

Teks ini bisa berisi apa saja yang dicetak perintah-perintahmu, termasuk kata sandi atau kunci. File-filenya tidak dienkripsi, tetapi hanya akun penggunamu yang bisa membacanya, dan folder ini tidak ikut dalam cadangan Time Machine.

Saat dibuka lagi, Zembil menampilkan kembali teksnya dan menghapus file-file ini. Daftar tab tetap ada selama sakelarnya menyala.

Agar tidak ada yang disimpan, matikan sakelarnya: Zembil langsung menghapus tab dan teksnya. Pertanyaan yang muncul saat kamu keluar sementara masih ada perintah berjalan juga punya sakelar yang sama.

Untuk menghapus semua yang disimpan Zembil, lihat [Menghapus instalan](/id/docs/uninstall/).

## Situs web ini

Situs ini tidak memakai cookie, pelacak, atau font web, dan tidak memuat apa pun dari server lain. Di tempat situs menampilkan video, pemutar YouTube dimuat dari `youtube-nocookie.com` hanya saat kamu menekan Putar.
