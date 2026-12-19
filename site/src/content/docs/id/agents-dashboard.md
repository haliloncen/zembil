---
title: Dasbor agen
description: "Lihat apa yang dikerjakan agen-agenmu: sesi, token, model, dan proyek, hari ini atau dari waktu ke waktu."
section: agents
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/agents.md; preview/Sources/AgentPanelKit; preview/Sources/AgentKit; preview/Sources/agents-demo/main.swift.
Pictures: agents-summary, agents-claude (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): AgentSnapshot.windowDays = 30 (docs/v2/agents.md still says 14); the ranges are "Today", "30 days" and
"All time" (AgentPanelKitStrings.days), the chart is "Last 30 days" with "New" under it; the By agent switch starts on 30 days and is not
stored (DashboardModel.range); the tab is stored (agentsTab); tabs = agents with a session in the 30 days or a process running;
PriceTable.standard (2026-11-03) prices Claude models only; active time = clock hours with an answer, capped at the session's span;
longest sessions = top 5 in the 30 days, 3 shown (DashboardContent LongestList prefix(3)); readers read the default places only (AgentPlaces: no CLAUDE_CONFIG_DIR, CODEX_HOME);
ClaudeCodeReader counts one line per message.id+requestId, skips forkedFrom lines and toolUseResult.usage, reads subagents/ and
subagents/workflows/; gone Claude Code files keep their numbers (AgentIndex.history); stats-cache.json is never read.
No Claude accounts in any tab since feat/acct-settings (2026-12-19): their cards are in Settings → Claude accounts (docs/v2/agents.md).
-->

## Membuka dasbor

Tekan <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd>, atau klik tombol grafik di kanan deretan tab. Di panel bar menu Zembil, dasbor ini adalah ubin **Agen**, dan di menu klasik ikon bar menu adalah **Tampilkan Agen**; keduanya juga menurunkan panel.

Dasbor terbuka sebagai bagian di sebelah kanan tab yang sedang kamu pakai, seperti split. Seret pembatasnya untuk memberinya ruang lebih atau kurang. Tutup dengan tombol atau tombol keyboard yang sama, dengan tanda tutup bagian, atau dengan <kbd>⌘</kbd><kbd>W</kbd> selama dasbor memegang fokus.

Pertama kali, Zembil membaca setiap file sesi yang ditemukannya dan menunjukkan kemajuannya ("Membaca 120 dari 2.848 file"). Setelah itu ia hanya membaca yang berubah, selama kamu bisa melihat dasbor, dan tidak membaca apa pun saat kamu tidak bisa melihatnya.

## Tab

Di bagian atas dasbor ada tab-tabnya sendiri: **Ringkasan**, lalu satu tab untuk setiap agen yang punya sesi dalam 30 hari terakhir atau sedang berjalan sekarang. Zembil mengenal Claude Code, Codex, OpenCode, Gemini CLI, dan Cursor. Titik kecil di tab agen berarti salah satu sesinya sedang berjalan saat ini.

Klik sebuah tab, atau, selama dasbor memegang fokus, pakai <kbd>←</kbd> dan <kbd>→</kbd> (<kbd>Home</kbd> dan <kbd>End</kbd> untuk yang pertama dan terakhir). Dasbor terbuka di tab yang terakhir kamu pilih.

## Ringkasan

Ringkasan menggabungkan semua agen.

![Tab Ringkasan di dasbor agen: total untuk hari ini, 30 hari, dan semua waktu, lalu agen-agen berdampingan](/img/docs/id/agents-summary.webp "Ringkasan")

Di bagian atas, sebuah tabel menampilkan **Hari Ini**, **30 hari**, dan **Semua waktu** berdampingan: **Token**, **Masukan**, **Keluaran**, **Dibaca dari cache**, **Ditulis ke cache**, **Hit cache**, **Sesi**, **Waktu aktif**, dan **Perkiraan** jika ada.

Di bawah **Per agen**, sebuah grafik menumpuk token setiap hari per agen, dengan warna masing-masing agen, dan setiap agen mendapat satu baris: tokennya dan bagiannya dari total, sesinya, token per sesi, hit cache, dan perkiraannya. Sakelar di samping judul memilih rentang yang dibandingkan baris-baris itu: **Hari Ini**, **30 hari** (posisi awalnya), atau **Semua waktu**. Klik sebuah baris, atau **Detail ›**, untuk membuka tab agen itu.

Di bawahnya ada sesi yang sedang berjalan sekarang, untuk setiap agen, dan perkiraannya.

## Satu agen

Tab sebuah agen menampilkan angka yang sama khusus untuk agen itu.

![Tab Claude Code di dasbor agen: token hari ini, hit cache, sesi yang berjalan sekarang, dan 30 hari terakhir](/img/docs/id/agents-claude.webp "Tab Claude Code")

- Tiga ubin: **Token hari ini** (dengan masukan baru dan keluaran di bawahnya), **Hit cache** (dengan yang ditulis ke cache hari ini), dan **Berjalan sekarang** (dengan jumlah sesi hari ini).
- Tabel yang sama untuk **Hari Ini**, **30 hari**, dan **Semua waktu**.
- **30 hari terakhir**: satu batang untuk setiap hari, batang hari ini diberi label **Hari Ini** jika katanya muat. Di bawahnya, **Baru** menampilkan dengan skalanya sendiri hanya masukan baru dan keluaran, yaitu token yang tidak berasal dari cache. Jumlahnya kecil dibanding total dan nyaris tak terlihat di grafik pertama.
- **Sesi berjalan**: masing-masing dengan foldernya, sudah berapa lama sejak dimulai, modelnya, dan tokennya hari ini.
- **Model** dan **Proyek**: token per model, dan per folder proyek.
- **Sesi terlama**: tiga sesi dalam 30 hari terakhir dengan waktu aktif terbanyak. Masing-masing menunjukkan waktu aktifnya dan berapa lama berlangsung dari awal hingga akhir.
- Perkiraannya.

Akun Claude yang kamu simpan tidak ada di dasbor: kartunya ada di Pengaturan → **Akun Claude**. Lihat [Akun Claude](/id/docs/claude-accounts/).

Tab Cursor lebih pendek. Cursor tidak menyimpan jumlah token di file-filenya, jadi tabnya menyebutkan hal itu dan menampilkan sesinya, waktu aktifnya, dan yang sedang berjalan sekarang, tanpa token atau perkiraan.

## Hari Ini, 30 hari, dan Semua waktu

- **Hari Ini** adalah hari ini menurut jam Mac-mu, sejak tengah malam.
- **30 hari** adalah hari ini dan 29 hari sebelumnya, yaitu hari-hari di grafik.
- **Semua waktu** adalah setiap sesi di file yang sudah dibaca Zembil, termasuk file Claude Code yang kini sudah tidak ada (lihat di bawah).

Sebuah sesi dihitung dalam suatu rentang jika punya jawaban dalam rentang itu. **Waktu aktif** menjumlahkan, untuk setiap sesi, jam-jam ketika modelnya menjawab, tetapi tidak pernah lebih dari waktu antara jawaban pertama dan terakhir sesi itu. Dua agen yang bekerja pada jam yang sama dihitung sebagai dua jam.

## Cara token dihitung

Setiap jawaban model membawa empat angka, dan Zembil menjumlahkannya:

| | Artinya |
|---|---|
| **Masukan** | Yang dikirim ke model sebagai data baru, bukan dari cache |
| **Keluaran** | Yang ditulis model |
| **Ditulis ke cache** | Masukan yang dimasukkan model ke cache prompt-nya |
| **Dibaca dari cache** | Masukan yang dibaca kembali model dari cache, yang biayanya jauh lebih murah |

**Token** adalah jumlah keempatnya. **Hit cache** adalah bagian dari seluruh masukan yang berasal dari cache.

Setiap jawaban dihitung sekali. Claude Code menulis sebuah jawaban ke filenya sekali untuk setiap bagiannya (teks, pemanggilan alat, pemanggilan alat lain), dan setiap baris membawa angka yang sama; Zembil menghitung jawabannya, bukan barisnya. Baris yang disalin Claude Code ke sesi fork tidak dihitung lagi, begitu pula total yang dilaporkan subagen ke induknya, karena file subagen itu sendiri sudah dihitung. Subagen dan agen workflow punya file sendiri, dan file itu dihitung.

Untuk Codex, yang menghitung bagian cache di dalam masukannya, Zembil mengeluarkan bagian cache tersebut, sehingga keempat angka itu berarti sama untuk setiap agen.

## Mengapa angkanya berbeda dari statistik Claude Code sendiri

Tab Stats di `/usage` Claude Code dan dasbor Zembil menghitung dengan cara berbeda, jadi totalnya jarang sama. Zembil membaca file sesi di Mac-mu dan menghitung setiap jawaban sekali. Stats Claude Code:

- **Menghitung setiap jawaban beberapa kali.** Stats menjumlahkan setiap baris tempat sebuah jawaban ditulis, satu per bagian. Pada pengukuran yang dilakukan, hasilnya sekitar 2,3 kali jumlah jawaban yang sebenarnya.
- **Tidak menyertakan agen workflow.** Zembil menghitungnya.
- **Menyimpan hari-hari yang filenya sudah hilang.** Claude Code menghapus file sesi setelah 30 hari kecuali kamu mengubah pengaturan `cleanupPeriodDays`-nya, dan menyimpan totalnya di Stats. Zembil menyimpan angka dari setiap file Claude Code yang sudah dibacanya, jadi **Semua waktu**-nya tidak menyusut saat file-file itu hilang. Namun Zembil tidak bisa menghitung file yang dihapus sebelum sempat dibacanya, jadi hari-hari sebelum kamu memasang Zembil mungkin tidak ada.

## Perkiraan

Perkiraan adalah berapa biaya token-token itu menurut harga daftar API model-modelnya, dari tabel harga yang tanggalnya tercantum di catatan di bawahnya ("Harga daftar API per 3 Nov 2026"). Penulisan ke cache dihargai 1,25 kali harga masukan jika disimpan selama 5 menit dan 2 kali jika disimpan selama satu jam.

Ini bukan tagihanmu. Langganan seperti Claude Pro atau Max ditagih dengan cara lain, dan harga bisa berubah. Tabelnya hanya berisi model Claude: token model lain tetap dihitung, dan catatannya menyebutkan berapa banyak yang tidak punya harga yang diketahui.

## Yang dibaca Zembil

Zembil membaca file milik agen di tempat biasanya, dan tidak ada yang lain:

| Agen | File |
|---|---|
| Claude Code | `~/.claude/projects` |
| Codex | `~/.codex/sessions` |
| OpenCode | `~/.local/share/opencode` |
| Gemini CLI | `~/.gemini/tmp` |
| Cursor | `~/.cursor/chats` |

Dari file-file itu Zembil hanya mengambil angka, waktu, nama model, id sesi, dan nama folder. Zembil tidak pernah menyimpan atau menampilkan teks pesanmu, dan sebuah proyek hanya ditampilkan dengan nama foldernya. Sesi yang disimpan di tempat lain, seperti profil Claude Code di folder lain (`CLAUDE_CONFIG_DIR`), tidak dihitung.

Zembil menyimpan indeks angka-angka ini di `~/Library/Application Support/Zembil/agents-index.plist`, agar tidak perlu membaca semuanya lagi setiap kali mulai. Selengkapnya di [Privasi](/id/docs/privacy/).
