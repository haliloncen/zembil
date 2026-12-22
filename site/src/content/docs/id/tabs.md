---
title: Tab
description: Buka, pindahkan, ganti nama, dan tutup tab, serta lihat apa yang berjalan di masing-masing.
section: terminal
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tabs.md; docs/v2/resources.md; docs/v2/tools.md; preview/Sources/PanelKit (tab strip); preview/Sources/ResourceKit; preview/Sources/TerminalPreview/AppController.swift (handleShortcut).
Pictures: tabs-strip, resources-card (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): newTab opens in the focused shell's folder (OSC 7) or home, right after the current tab (AppController+Tabs);
⌘1–⌘9 select tab 1–9; ⌃⇥/⇧⌘] and ⌃⇧⇥/⇧⌘[ wrap around; the tab menu (AppController+Menu); a ring only for OSC 9;4 progress or an agent's
"working" report, ✓/✕ only for commands that ran at least the notch's Minimum time while the tab was not seen (SessionKit/TabActivity);
close asks again for running commands (4 s for ⌘W and clicks, 5 s for key groups, 10 s for menu items); resource gauge rules and the
heavy gate (ResourceKit/ResourceUse.swift HeavyGate: 0.9 core or 4 GB for 10 s, below 0.7 core and 3.2 GB for 5 s); looks every 5 s while
the panel shows, every second with the card open, none while hidden.
-->

## Membuka tab

Tekan <kbd>⌘</kbd><kbd>T</kbd>, atau klik **+** di samping tab. **Tab Baru** juga ada di menu klik kanan sebuah tab dan di panel bar menu Zembil, yang sekaligus menampilkan Zembil.

Tab baru terbuka tepat setelah tab yang sedang kamu pakai, di folder yang sama dengan shell-nya. Jika Zembil tidak tahu folder itu, tab dimulai di folder rumahmu.

![Deretan tab dengan enam tab, masing-masing dengan tanda kecil untuk apa yang berjalan di dalamnya, seperti agen, editor, atau cincin berputar untuk uji yang sedang berjalan](/img/docs/tabs-strip.webp "Setiap tab menunjukkan apa yang berjalan di dalamnya.")

## Berpindah antartab

| Tombol | Tab |
|---|---|
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | Tab pertama sampai kesembilan |
| <kbd>⌃</kbd><kbd>⇥</kbd> atau <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | Tab berikutnya |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> atau <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | Tab sebelumnya |

Berikutnya dan sebelumnya berputar: setelah tab terakhir, kembali ke tab pertama.

Tab makin sempit saat kamu membuka lebih banyak. Saat tab akan menjadi terlalu sempit, deretannya bisa digulir. Gulir dengan roda mouse atau trackpad; tepinya memudar di sisi yang masih menyimpan tab lain. Sebuah tombol dengan jumlah tab muncul: tombol itu membuka **Semua Tab**, daftar setiap tab yang dikelompokkan menurut apa yang sedang dikerjakannya (**Menunggu Anda**, **Berjalan**, **Selesai**, dan **Lainnya**). Tombol itu diberi tanda saat tab yang tidak terlihat sedang menunggumu atau gagal.

Panel bar menu Zembil juga mencantumkan tab-tabmu. Klik salah satunya untuk menampilkan Zembil di tab itu.

## Menyusun ulang dan menyeret keluar

Seret tab di sepanjang deretan untuk memindahkannya; tab lain bergeser memberi tempat. Tekan <kbd>Esc</kbd> saat menyeret untuk mengembalikannya.

Seret tab ke bawah keluar dari deretan, dan tab itu menjadi keping kecil yang mengikuti penunjuk. Lepaskan di terminal untuk menggabungkannya dengan tab di layar sebagai split: [Split dan tata letak](/id/docs/splits/). Tab yang merupakan satu-satunya tab tidak bisa diseret keluar.

## Mengganti nama tab

Klik dua kali judul tab, atau klik kanan tab dan pilih **Ubah Nama…**. Ketik nama lalu tekan <kbd>Return</kbd>; <kbd>Tab</kbd> atau klik di tempat lain juga menyimpannya. <kbd>Esc</kbd> mempertahankan judul lama.

Nama itu bertahan sampai kamu menutup tab, dan notch, daftar **Semua Tab**, serta panel bar menu juga memakainya. Untuk kembali ke judul otomatis, kosongkan namanya, atau pilih **Kembalikan ke Nama Otomatis** di menu tab.

Apa yang ditampilkan judul otomatis (program, folder, jalur) bisa kamu pilih: [Judul tab](/id/docs/themes/#judul-tab).

## Yang ditunjukkan tab

Di sisi kiri setiap tab ada tanda kecil:

- **Tanda alat** selama alat yang dikenal Zembil berjalan di dalamnya: Claude Code, Codex, npm, cargo, docker, kubectl, ssh, git, vim, dan banyak lagi. Lihat [Claude Code dan agen lainnya](/id/docs/ai-agents/).
- **Cincin** selama program melaporkan kemajuannya (cincinnya terisi) atau agen seperti Claude Code sedang bekerja (cincinnya berputar).
- **Tanda tanya** saat program menunggumu, misalnya agen yang meminta persetujuan. Kata "menunggu" muncul di sisi kanan tab.
- **Tanda centang** atau **tanda silang** saat giliran agen atau sebuah perintah selesai dengan baik atau gagal ketika kamu tidak sedang melihat tab itu. Sebuah perintah hanya dihitung jika berjalan setidaknya selama **Waktu minimum** (Pengaturan → **Notch**, 10 detik kecuali kamu mengubahnya). Tanda itu hilang saat kamu membuka tabnya.

Titik di sisi kanan berarti sebuah program membunyikan bel atau mengirim pemberitahuan saat kamu tidak sedang melihat tab itu. Tab yang berisi split menampilkan tanda bagian kecil di samping judulnya, dan tanda-tandanya mewakili bagian yang paling mendesak: yang menunggumu didahulukan, lalu yang gagal, lalu yang sedang bekerja.

Arahkan penunjuk ke sebuah tab untuk melihat judul lengkapnya, foldernya, dan perintah yang berjalan di dalamnya. Jika ada agen yang berjalan di tab itu, baris pertamanya juga menyebut nama agennya.

## Sumber daya

Tombol putar kecil di tab menunjukkan seberapa keras program-programnya bekerja. Arahkan penunjuk ke tombol putar itu, atau klik kanan tab dan pilih **Sumber Daya…**, dan sebuah kartu terbuka berisi:

- CPU selama satu menit terakhir, sebagai garis, dan saat ini sebagai angka besar (**Diam** saat tidak ada yang bekerja);
- memori, angka yang sama dengan yang ditunjukkan Monitor Aktivitas;
- GPU, saat tab memakainya;
- jumlah proses, perintah yang berjalan dan sejak kapan, serta proses yang paling banyak memakai sumber daya;
- satu baris per bagian, saat tab berisi split.

![Kartu sumber daya sebuah tab: CPU selama satu menit terakhir, memori, proses, dan yang tersibuk di antaranya](/img/docs/id/resources-card.webp "Sumber Daya…")

Kartu tertutup saat penunjuk meninggalkannya. Klik tombol putar untuk membuatnya tetap terbuka; klik di luar, klik tombol putar lagi, atau tekan <kbd>Esc</kbd> untuk menutupnya.

Tombol putar biasanya tampil di tab yang sedang kamu pakai dan di tab di bawah penunjuk. Tab yang program-programnya memakai sekitar satu inti CPU penuh, atau lebih dari 4 GB memori, selama 10 detik mendapat tombol putar berwarna kuning tua, di mana pun letaknya di deretan. Warnanya kembali abu-abu setelah pemakaiannya bertahan di bawah 0,7 inti dan 3,2 GB selama 5 detik. Di tab yang sempit, tombol putar hanya tampil saat berwarna kuning tua, dan di tab yang sangat sempit tidak tampil sama sekali; buka kartunya dari menu tab.

Zembil hanya mengukur selama kamu bisa melihat panel: setiap 5 detik, dan setiap detik selama kartu terbuka. Proses yang berjalan sebagai administrator (`sudo`) tidak bisa diukur; kartu menyebutkan berapa jumlahnya. Kartu tidak punya tombol untuk menghentikan proses.

## Menutup tab

| Tombol | Yang ditutup |
|---|---|
| <kbd>⌘</kbd><kbd>W</kbd> | Bagian yang sedang kamu pakai; jika itu bagian terakhir, tabnya |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Semua tab lain |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | Tab di sebelah kanan |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Tab di sebelah kiri |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Semua tab |

Kamu juga bisa mengklik **✕** yang muncul pada tab di bawah penunjuk, mengklik tab dengan tombol tengah mouse, atau memakai menu klik kanan tab: **Tutup Tab**, **Tutup Tab Lain**, **Tutup Tab di Sebelah Kanan**, **Tutup Tab di Sebelah Kiri**, dan **Tutup Semua Tab**.

Jika sebuah perintah masih berjalan di yang akan kamu tutup, belum ada yang ditutup. Sebuah catatan singkat menyebut perintahnya, misalnya "“npm run dev” sedang berjalan. Untuk menutupnya, tekan ⌘W lagi." Lakukan hal yang sama lagi dalam beberapa detik untuk tetap menutupnya.

Saat kamu menutup tab terakhir, panel naik, dan tab baru menunggu untuk kali berikutnya.
