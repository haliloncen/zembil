---
title: Claude Code dan agen lainnya
description: Cara Zembil melihat Claude Code dan agen pemrograman lain, dan memberitahumu saat mereka membutuhkanmu.
section: agents
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tools.md; docs/v2/busy.md; preview/Sources/ToolKit; preview/Sources/NotchKit.
Pictures: tool-marks (how to make them: site/PICTURES.md).
-->

Jalankan Claude Code, Codex, atau agen pemrograman lain di tab Zembil, sembunyikan panel, lalu kerjakan hal lain. Tab, notch, dan bar menu memberitahumu saat agen sedang bekerja, saat ia selesai, dan saat ia membutuhkanmu.

## Tanpa penyiapan

Tidak ada yang perlu dipasang di agen dan tidak ada yang perlu dikonfigurasi. Zembil mengenali agen dari apa yang sudah bisa dilihatnya di tab:

- perintah yang kamu ketik, juga lewat `npx` atau `pnpm dlx`;
- program yang berjalan di tab, jika alias atau fungsi shell yang memulainya;
- judul jendela yang diatur agen.

Apa yang sedang dikerjakan agen diketahui dari kemajuan dan pemberitahuan yang dikirimnya ke terminal, dan dari tanda-tanda di judulnya. Claude Code juga melaporkan keadaannya langsung ke Zembil: ia bertanya kepada terminal apakah terminal memahami laporan ini, dan Zembil menjawab ya.

Saat Zembil melihat program yang berjalan di sebuah tab, ia hanya membaca nama program dan dua argumen pertamanya. Teks yang berasal dari agen, seperti pertanyaan, ditampilkan sebagai teks biasa.

## Agen mana saja

Zembil mengenal Claude Code, Codex, OpenCode, Cursor Agent, Gemini CLI, Aider, Copilot CLI, Amp, dan Crush. Masing-masing mendapat tanda kecil di tabnya. Claude Code, Codex, OpenCode, Cursor, dan Gemini CLI punya tanda sendiri; yang lain berbagi tanda untuk agen.

![Tanda Claude Code, Codex, Gemini CLI, OpenCode, dan Cursor, terang di atas gelap](/img/docs/tool-marks.webp "Tanda-tanda ini gambar buatan Zembil sendiri, bukan logo pembuatnya.")

Zembil juga mengenal alat sehari-hari dan memberinya tanda: npm, pnpm, yarn, bun, deno, make, cargo, go, swift, gradle, pytest, vitest, dan jest; docker, docker compose, podman, kubectl, helm, k9s, dan terraform; git, lazygit, dan tig; ssh dan mosh; vim, nvim, helix, nano, emacs, less, htop, btop, dan top.

## Yang kamu lihat

Agen selalu berada dalam salah satu keadaan ini:

| Keadaan | Yang dikatakan Zembil | Di tab |
|---|---|---|
| Bekerja | Claude Code sedang bekerja | Cahaya yang berputar dalam cincin |
| Menunggumu | Claude Code perlu persetujuan, punya pertanyaan, perlu Anda masuk, atau menunggu Anda | Tanda tanya, dan kata **menunggu** |
| Selesai | Claude Code selesai | Tanda centang |
| Kesalahan | Claude Code mengalami kesalahan | Tanda silang |
| Siap | Claude Code siap (terbuka, menunggu prompt-mu berikutnya) | Tanda agen |

Kamu melihat keadaannya di tiga tempat:

- **Di tab.** Dengan judul tab diatur ke **Otomatis** (Pengaturan → **Tampilan**), tab menampilkan topik sesinya, misalnya "Fix the login form", di samping tanda agen. Claude Code menemukan topik ini sendiri dari percakapanmu; nama yang kamu berikan pada sesi dengan `/rename` menggantikannya. Selama belum ada topik, tab bertuliskan "Claude Code".
- **Di notch**, selama panel tersembunyi. Pulau menampilkan tanda agen dan apa yang sedang dikerjakannya. Arahkan penunjuk ke pulau untuk melihat setiap tab yang sedang ada kegiatan. Selengkapnya di [Notch dan maskot](/id/docs/notch/).
- **Di bar menu.** Item bar menu Zembil memakai tanda tab yang paling membutuhkanmu. Klik untuk melihat setiap tab dengan keadaannya di sampingnya, seperti **berjalan**, **menunggu Anda**, atau **selesai**.

## Saat agen membutuhkanmu

Saat agen meminta persetujuan atau mengajukan pertanyaan selama panel tersembunyi:

1. Pulau membuka kartu: tanda agen, apa yang ditunggunya, dan pertanyaannya jika agen mengirimkannya.
2. Zembil memutar suara **Menunggu Anda**, kecuali kamu mematikannya. Lihat [Suara](/id/docs/sounds/).
3. Klik **Buka Tab** di kartu. Panel turun di tab itu, dengan bagian agen siap untuk jawabanmu.

Kartu tetap terbuka selama waktu yang diatur di **Tetap terbuka** (Pengaturan → **Notch**, awalnya 5 detik) dan selama penunjuk ada di atasnya, lalu menyusut ke dalam notch. Dengan **Tetap terbuka** diatur ke **Mati**, tidak ada kartu yang terbuka sendiri. Pertanyaan selalu sampai ke notch, bahkan saat agen bekerja kurang dari **Waktu minimum** (lihat di bawah).

Kamu menjawab di tab itu sendiri, seperti yang kamu lakukan tanpa Zembil.

> [!NOTE]
> Beberapa agen bertanya hanya dengan membunyikan bel terminal atau di dalam layarnya sendiri. Zembil tidak bisa membaca pertanyaan seperti itu, jadi tabnya tidak berubah menjadi **menunggu**.

## Perintah panjang lainnya

Build, uji, dan deployment mendapat perhatian yang sama. Shell Zembil memberitahunya kapan setiap perintah mulai dan berakhir.

- Selama perintah berjalan, tabnya menampilkan cincin yang berputar. Program yang melaporkan kemajuannya mengisi cincin itu seiring berjalannya.
- Saat perintah yang sudah berjalan cukup lama berakhir, pulau menunjukkan apakah perintah itu selesai atau gagal dan berapa lama waktunya.
- Untuk uji, Zembil menghitung hasilnya dari keluaran uji itu sendiri, seperti "214 passed" atau "3 failed". Ini berfungsi dengan jest, vitest, pytest, cargo, go, deno, bun, mocha, XCTest, Swift Testing, dan gradle. Uji dengan tes yang gagal dihitung sebagai gagal, bahkan jika perintahnya berakhir tanpa kesalahan.

Perintah yang lebih singkat dari **Waktu minimum** (Pengaturan → **Notch**, awalnya 10 detik) tidak pernah sampai ke notch, jadi `ls` yang cepat tetap diam. Atur ke 0 untuk melihat setiap perintah.

Untuk melihat berapa token yang dipakai agen-agenmu, buka [Dasbor agen](/id/docs/agents-dashboard/).
