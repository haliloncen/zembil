---
title: Ajan panosu
description: "Ajanlarınızın ne yaptığını görün: oturumlar, tokenlar, modeller ve projeler, bugün ya da zaman içinde."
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

## Panoyu açın

<kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd> tuşlarına basın ya da sekme şeridinin sağındaki grafik düğmesine tıklayın. Zembil menü çubuğu panelinde bu **Ajanlar** kutusudur, menü çubuğu simgesinin klasik menüsünde **Ajanları göster**; ikisi de paneli de aşağı indirir.

Pano, bulunduğunuz sekmenin sağında bir bölme olarak açılır, tıpkı bir bölünme gibi. Ona daha çok ya da daha az yer vermek için ayırıcıyı sürükleyin. Aynı tuşla ya da düğmeyle, bölmenin kapatma işaretiyle ya da odak oradayken <kbd>⌘</kbd><kbd>W</kbd> ile kapatın.

İlk seferde Zembil bulduğu bütün oturum dosyalarını okur ve ilerlemesini gösterir ("120 / 2.848 dosya okunuyor"). Sonrasında yalnız değişenleri, siz panoyu görebildiğiniz sürece okur; göremediğiniz sürece hiçbir şey okumaz.

## Sekmeler

Panonun üstünde kendi sekmeleri vardır: **Özet**, ardından son 30 günde bir oturumu olan ya da şu anda çalışan her ajan için bir sekme. Zembil Claude Code, Codex, OpenCode, Gemini CLI ve Cursor'ı tanır. Bir ajanın sekmesindeki küçük nokta, oturumlarından birinin şu anda çalıştığını gösterir.

Bir sekmeye tıklayın ya da odak panodayken <kbd>←</kbd> ve <kbd>→</kbd> tuşlarını kullanın (ilki ve sonuncusu için <kbd>Home</kbd> ve <kbd>End</kbd>). Pano, en son seçtiğiniz sekmede açılır.

## Özet

Özet bütün ajanları bir araya getirir.

![Ajan panosunun Özet sekmesi: bugün, 30 gün ve tüm zamanlar için toplamlar, ardından yan yana ajanlar](/img/docs/tr/agents-summary.webp "Özet")

En üstte bir tablo **Bugün**, **30 gün** ve **Tüm zamanlar** sütunlarını yan yana verir: **Token**, **Girdi**, **Çıktı**, **Önbellek okuma**, **Önbellek yazma**, **Önbellek isabeti**, **Oturum**, **Etkin süre** ve varsa **Tahmin**.

**Ajanlara göre** altında bir grafik her günün tokenlarını ajanlara göre, ajanların renkleriyle üst üste dizer; her ajan da bir satır alır: tokenları ve toplamdaki payı, oturumları, oturum başına token, önbellek isabeti ve tahmini. Başlığın yanındaki anahtar, satırların hangi dönemi karşılaştıracağını seçer: **Bugün**, **30 gün** (başlangıçtaki) ya da **Tüm zamanlar**. O ajanın sekmesini açmak için bir satıra ya da **Ayrıntılar ›**'a tıklayın.

Altında, bütün ajanlar için şu anda çalışan oturumlar ve tahmin gelir.

## Tek bir ajan

Bir ajanın sekmesi aynı sayıları yalnız o ajan için gösterir.

![Ajan panosunun Claude Code sekmesi: bugünkü tokenlar, önbellek isabeti, şu an çalışan oturumlar ve son 30 gün](/img/docs/tr/agents-claude.webp "Claude Code sekmesi")

- Üç kutu: **Bugünkü token** (altında yeni girdi ve çıktı), **Önbellek isabeti** (bugün önbelleğe yazılanla) ve **Şu an çalışan** (bugünkü oturum sayısıyla).
- Aynı **Bugün**, **30 gün** ve **Tüm zamanlar** tablosu.
- **Son 30 gün**: her gün için bir çubuk; sözcük sığıyorsa bugününki **Bugün** diye etiketlenir. Altında **Yeni**, kendi ölçeğinde yalnız yeni girdiyi ve çıktıyı, yani önbellekten gelmeyen tokenları gösterir. Bunlar toplamın küçük bir parçasıdır ve ilk grafikte neredeyse görünmezlerdi.
- **Çalışan oturumlar**: her biri klasörü, ne kadar önce başladığı, modeli ve bugünkü tokenlarıyla.
- **Modeller** ve **Projeler**: model başına ve proje klasörü başına tokenlar.
- **En uzun oturumlar**: son 30 günün en çok etkin süresi olan üç oturumu. Her biri etkin süresini ve baştan sona ne kadar sürdüğünü gösterir.
- Tahmin.

Kayıtlı Claude hesaplarınız panoda yer almaz: kartları Ayarlar → **Claude hesapları** bölümündedir. Bkz. [Claude hesapları](/tr/docs/claude-accounts/).

Cursor'ın sekmesi daha kısadır. Cursor dosyalarında token sayısı tutmaz; bu yüzden sekmesi bunu söyler ve tokenlar ya da tahmin olmadan oturumlarını, etkin sürelerini ve şu anda çalışanları gösterir.

## Bugün, 30 gün ve Tüm zamanlar

- **Bugün**, Mac'inizin saatine göre gece yarısından beri olan bugündür.
- **30 gün**, bugün ve ondan önceki 29 gündür; yani grafiğin günleri.
- **Tüm zamanlar**, Zembil'in okuduğu dosyalardaki bütün oturumlardır; artık var olmayan Claude Code dosyaları da buna dahildir (aşağıya bakın).

Bir oturum, o dönemde bir cevabı varsa o dönemde sayılır. **Etkin süre**, her oturum için modelinin cevap verdiği saatleri toplar, ama hiçbir zaman oturumun ilk cevabından son cevabına kadar geçen süreden fazlasını değil. Aynı saatte çalışan iki ajan iki saat sayılır.

## Tokenlar nasıl sayılır

Bir modelin her cevabı dört sayı taşır ve Zembil bunları toplar:

| | Nedir |
|---|---|
| **Girdi** | Modele önbellekten değil, yeni gönderilen |
| **Çıktı** | Modelin yazdığı |
| **Önbellek yazma** | Modelin istem önbelleğine koyduğu girdi |
| **Önbellek okuma** | Modelin önbellekten geri okuduğu, çok daha ucuza gelen girdi |

**Token** dördünün toplamıdır. **Önbellek isabeti**, bütün girdinin önbellekten gelen payıdır.

Her cevap bir kez sayılır. Claude Code bir cevabı her parçası (metin, bir araç çağrısı, bir araç çağrısı daha) için dosyasına bir kez yazar ve her satırda aynı sayılar bulunur; Zembil satırları değil cevabı sayar. Claude Code'un çatallanmış bir oturuma kopyaladığı satırlar yeniden sayılmaz; bir alt ajanın üst ajanına bildirdiği toplam da sayılmaz, çünkü alt ajanın kendi dosyası sayılır. Alt ajanların ve workflow ajanlarının kendi dosyaları vardır ve bunlar sayılır.

Önbellekten gelen kısmı girdisinin içinde sayan Codex için Zembil bu kısmı ayırır; böylece dört sayı her ajan için aynı anlama gelir.

## Sayılar neden Claude Code'un kendi istatistiklerinden farklı

Claude Code'un `/usage` komutundaki Stats sekmesi ile Zembil'in panosu farklı sayar; bu yüzden toplamları nadiren tutar. Zembil Mac'inizdeki oturum dosyalarını okur ve her cevabı bir kez sayar. Claude Code'un Stats'ı ise:

- **Her cevabı birkaç kez sayar.** Bir cevabın yazıldığı her satırı, her parça için bir tane, toplar. Ölçüldüğü yerde bu, gerçek cevap sayısının yaklaşık 2,3 katına çıktı.
- **Workflow ajanlarını dışarıda bırakır.** Zembil onları sayar.
- **Dosyaları silinmiş günleri saklar.** Claude Code, `cleanupPeriodDays` ayarını değiştirmediyseniz oturum dosyalarını 30 gün sonra siler ve toplamlarını Stats'ta saklar. Zembil okuduğu her Claude Code dosyasının sayılarını saklar; bu yüzden dosyalar gidince **Tüm zamanlar** küçülmez. Ama hiç okumadan önce silinmiş dosyaları sayamaz; bu yüzden Zembil'i kurmadan önceki günler eksik olabilir.

## Tahmin

Tahmin, tokenların modellerin API liste fiyatlarıyla ne tutacağıdır; tarihi altındaki notta yazan bir fiyat tablosuna dayanır ("3 Kas 2026 tarihli API liste fiyatları"). Önbellek yazmaları 5 dakika saklandığında girdi fiyatının 1,25 katı, bir saat saklandığında 2 katı olarak fiyatlanır.

Bu sizin faturanız değildir. Claude Pro ya da Max gibi abonelikler farklı faturalandırılır ve fiyatlar değişir. Tablo yalnız Claude modellerini içerir: diğer modellerin tokenları sayılır ve not, kaç tanesinin bilinen bir fiyatı olmadığını söyler.

## Zembil neyi okur

Zembil ajanların kendi dosyalarını her zamanki yerlerinde okur, başka hiçbir şeyi değil:

| Ajan | Dosyalar |
|---|---|
| Claude Code | `~/.claude/projects` |
| Codex | `~/.codex/sessions` |
| OpenCode | `~/.local/share/opencode` |
| Gemini CLI | `~/.gemini/tmp` |
| Cursor | `~/.cursor/chats` |

Zembil bu dosyalardan yalnız sayıları, zamanları, model adlarını, oturum kimliklerini ve klasör adlarını alır. Mesajlarınızın metnini hiçbir zaman saklamaz ya da göstermez; bir proje yalnız klasörünün adıyla görünür. Başka bir yerde tutulan oturumlar, örneğin başka bir klasördeki bir Claude Code profili (`CLAUDE_CONFIG_DIR`), sayılmaz.

Zembil bu sayıların dizinini `~/Library/Application Support/Zembil/agents-index.plist` içinde tutar; böylece her açılışta her şeyi yeniden okumaz. Daha fazlası: [Gizlilik](/tr/docs/privacy/).
