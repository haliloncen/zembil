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
preview/Sources/TerminalPreview/Log.swift; HotKeyKit/GlobalHotKey.swift; PtyKit/ZshIntegration.swift.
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
- `platform.claude.com` untuk memperbarui login akun tersimpan yang tidak sedang dipakai, saat pemakaiannya dibaca atau kamu beralih ke akun itu.

Zembil tidak pernah memperbarui login yang sedang dipakai Claude Code; Claude Code melakukannya sendiri. Dengan Akun Claude mati, Zembil tidak membaca login apa pun dan tidak mengirim apa pun ke Anthropic. Lihat [Akun Claude](/id/docs/claude-accounts/).

**Halaman web di kartu pratinjau**, hanya setelah kamu mengklik **Muat**. File HTML yang kamu buka di [kartu pratinjau](/id/docs/preview-card/) tidak bisa mengakses internet dengan sendirinya. Jika file itu merujuk ke internet, kartu memberitahumu, dan **Muat** mengizinkan halaman yang satu ini mengambil apa yang dimintanya sampai kamu menutup kartu.

Semua hal lain yang kamu lihat di Zembil, seperti notch, dasbor, dan bagian lain dari kartu pratinjau, dibuat di Mac-mu.

## Yang dibaca Zembil di Mac-mu

- **Apa yang berjalan di terminal**, untuk menampilkannya dan untuk mengetahui apa yang sedang dikerjakan sebuah tab: teksnya, perintah yang berjalan, foldernya, dan kapan perintah itu berakhir. Zembil memulai zsh dengan integrasi kecil miliknya sendiri yang melaporkan hal-hal ini; file zsh-mu sendiri dibaca seperti biasa dan tidak diubah. Tidak ada yang ditulis ke disk atau dicatat di log.
- **File sesi agen**, untuk [dasbor agen](/id/docs/agents-dashboard/), dan hanya selama dasbor tampil di layar: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`), dan Cursor Agent (`~/.cursor/chats`). Zembil hanya mengambil angka dari file-file itu: token, waktu, nama model, id sesi, dan folder proyek. Zembil melewati teks percakapanmu: teks itu tidak pernah didekode, disimpan, atau ditampilkan.
- **Daftar proses yang berjalan**, untuk menunjukkan sesi agen mana yang sedang berjalan dan apa yang dipakai perintah sebuah tab (CPU, memori).
- **File dan folder yang muncul di terminal**, saat kamu mengarahkan penunjuk ke sana: apakah ada dan jenisnya apa, serta, untuk daftar <kbd>⌘</kbd><kbd>Y</kbd>, kapan terakhir berubah. Isi file hanya dibaca saat kamu membukanya di [kartu pratinjau](/id/docs/preview-card/). Lihat [Jalur dan tautan pintar](/id/docs/smart-paths/).
- **Dengan Akun Claude menyala**: login Claude Code di rantai kuncimu (atau di `~/.claude/.credentials.json`, jika Claude Code menyimpannya di sana) dan akun yang dipakainya untuk masuk di `~/.claude.json`, untuk menyimpan akun dan, saat kamu beralih, untuk mengubahnya.

## Yang disimpan Zembil

| Apa | Di mana |
|---|---|
| Pengaturanmu | `~/Library/Preferences/works.halil.zembil.plist` |
| Indeks dasbor: sejauh mana setiap file agen sudah dibaca dan angka-angkanya, tidak pernah teks | `~/Library/Application Support/Zembil/agents-index.plist` |
| Dengan Akun Claude menyala: nama, alamat e-mail, paket, pembacaan pemakaian, dan urutan akun, tidak pernah login | `~/Library/Application Support/Zembil/accounts.json` |
| Dengan Akun Claude menyala: riwayat akun (peralihan beserta waktu, alasan, dan persentase), tidak pernah login | `~/Library/Application Support/Zembil/accounts-history.json` |
| Dengan Akun Claude menyala: login akun-akun tersimpanmu | Rantai kunci login-mu, satu item per akun di bawah `works.halil.zembil.accounts` |
| Klik pada ikon bar menu, untuk menemukan masalah bar menu: waktu, posisi di layar, dan apa yang diputuskan Zembil, tidak pernah judul tab, jalur, akun, atau teks yang diketik | `~/Library/Logs/Zembil/menubar.log`, paling besar 64 KB ditambah satu file lama |
| Pembaruan yang diunduh sampai dipasang | `~/Library/Caches/works.halil.zembil` |
| File kosong yang mencegah salinan kedua Zembil berjalan | `~/Library/Application Support/Zembil/running.lock` |

macOS mungkin juga menyimpan cache web kecil untuk pemeriksaan pembaruan di `~/Library/HTTPStorages/works.halil.zembil`. Zembil menulis beberapa baris tentang dirinya sendiri ke log sistem macOS, seperti kapan ia mulai dan tombol global mana yang diambilnya, tidak pernah apa yang terjadi di shell.

Untuk menghapus semuanya, lihat [Menghapus instalan](/id/docs/uninstall/).

## Situs web ini

Situs ini tidak memakai cookie, pelacak, atau font web, dan tidak memuat apa pun dari server lain. Di tempat situs menampilkan video, pemutar YouTube dimuat dari `youtube-nocookie.com` hanya saat kamu menekan Putar.
