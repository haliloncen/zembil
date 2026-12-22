---
title: Claude Code ve diğer ajanlar
description: Zembil Claude Code'u ve diğer kodlama ajanlarını nasıl görür ve size ihtiyaç duyduklarında bunu nasıl söyler.
section: agents
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tools.md; docs/v2/busy.md; preview/Sources/ToolKit; preview/Sources/NotchKit.
Pictures: tool-marks (how to make them: site/PICTURES.md).
-->

Claude Code'u, Codex'i ya da başka bir kodlama ajanını bir Zembil sekmesinde çalıştırın, paneli gizleyin ve başka bir işle uğraşın. Ajan çalışırken, işi bitince ve size ihtiyaç duyunca bunu sekme, çentik ve menü çubuğu size söyler.

## Kurulum yok

Ajana kurulacak ya da ayarlanacak hiçbir şey yoktur. Zembil bir ajanı sekmede zaten görebildiklerinden tanır:

- yazdığınız komut, `npx` ya da `pnpm dlx` üzerinden de olsa;
- bir takma ad (alias) ya da kabuk fonksiyonu başlattıysa, sekmede çalışan program;
- ajanın belirlediği pencere başlığı.

Ajanın ne yaptığı, terminale gönderdiği ilerleme bilgisinden ve bildirimlerden, bir de başlığındaki işaretlerden anlaşılır. Claude Code ayrıca durumunu doğrudan Zembil'e bildirir: terminale bu bildirimleri anlayıp anlamadığını sorar, Zembil de evet der.

Zembil bir sekmede çalışan programa bakarken yalnız programın adını ve ilk iki argümanını okur. Ajandan gelen metin, örneğin bir soru, düz metin olarak gösterilir.

## Hangi ajanlar

Zembil Claude Code, Codex, OpenCode, Cursor Agent, Gemini CLI, Aider, Copilot CLI, Amp ve Crush'ı tanır. Her biri sekmesinde küçük bir işaret alır. Claude Code, Codex, OpenCode, Cursor ve Gemini CLI'ın kendi işaretleri vardır; diğerleri ajanlar için ortak işareti paylaşır.

![Claude Code, Codex, Gemini CLI, OpenCode ve Cursor'ın işaretleri, koyu zemin üzerinde açık renk](/img/docs/tool-marks.webp "İşaretler yapımcıların logoları değil, Zembil'in kendi çizimleridir.")

Zembil günlük araçları da tanır ve onlara işaret verir: npm, pnpm, yarn, bun, deno, make, cargo, go, swift, gradle, pytest, vitest ve jest; docker, docker compose, podman, kubectl, helm, k9s ve terraform; git, lazygit ve tig; ssh ve mosh; vim, nvim, helix, nano, emacs, less, htop, btop ve top.

## Ne görürsünüz

Bir ajan her zaman şu durumlardan birindedir:

| Durum | Zembil ne der | Sekmede |
|---|---|---|
| Çalışıyor | Claude Code çalışıyor | Halka içinde dönen bir ışık |
| Sizi bekliyor | Claude Code onay bekliyor, soru soruyor, giriş bekliyor ya da seni bekliyor | Bir soru işareti ve **bekliyor** sözcüğü |
| Bitti | Claude Code bitirdi | Bir onay işareti |
| Hata | Claude Code hata verdi | Bir çarpı |
| Hazır | Claude Code hazır (açık, bir sonraki isteminizi bekliyor) | Ajanın işareti |

Durumu üç yerde görürsünüz:

- **Sekmede.** Sekme başlığı **Otomatik** olarak ayarlıysa (Ayarlar → **Görünüm**) sekmede ajanın işaretinin yanında oturumun konusu yazar, örneğin "Fix the login form". Claude Code bu konuyu konuşmanızdan kendisi çıkarır; oturuma `/rename` ile bir ad verirseniz onun yerine o ad görünür. Henüz bir konu yoksa sekmede "Claude Code" yazar.
- **Çentikte**, panel gizliyken. Ada ajanın işaretini ve ne yaptığını gösterir. Bir şeyler olan bütün sekmeleri görmek için imleci adanın üzerine getirin. Daha fazlası: [Çentik ve maskotlar](/tr/docs/notch/).
- **Menü çubuğunda.** Zembil'in menü çubuğu öğesi, size en çok ihtiyaç duyan sekmenin işaretini alır. Her sekmeyi yanında **çalışıyor**, **seni bekliyor** ya da **bitti** gibi durumuyla görmek için ona tıklayın.

## Bir ajan size ihtiyaç duyduğunda

Panel gizliyken bir ajan onay ister ya da size bir soru sorarsa:

1. Ada bir kart açar: ajanın işareti, neyi beklediği ve ajan gönderdiyse sorusu.
2. Kapatmadıysanız Zembil **Seni bekliyor** sesini çalar. Bkz. [Sesler](/tr/docs/sounds/).
3. Karttaki **Sekmeyi aç**'a tıklayın. Panel o sekmede aşağı iner; ajanın bölmesi cevabınıza hazırdır.

Kart, **Açık kalma** ayarındaki süre boyunca (Ayarlar → **Çentik**, başta 5 saniye) ve imleç üzerindeyken açık kalır, sonra çentiğe küçülür. **Açık kalma** **Kapalı** ise hiçbir kart kendiliğinden açılmaz. Ajan **En kısa süre**'den daha az çalışmış olsa bile bir soru her zaman çentiğe ulaşır (aşağıya bakın).

Cevabı, Zembil olmasa nasıl verecekseniz öyle, sekmenin kendisinde verirsiniz.

> [!NOTE]
> Bazı ajanlar yalnız terminal zilini çalarak ya da kendi ekranlarının içinde sorar. Zembil bu soruları okuyamaz; bu yüzden onların sekmesi **bekliyor** durumuna geçmez.

## Diğer uzun komutlar

Derlemeler, test koşuları ve dağıtımlar da aynı ilgiyi görür. Zembil'in kabuğu her komutun ne zaman başlayıp bittiğini ona söyler.

- Bir komut çalışırken sekmesinde dönen halka görünür. İlerlemesini bildiren bir program ise ilerledikçe halkayı doldurur.
- Bir süre çalışmış bir komut bitince ada, başarıyla mı bittiğini yoksa hata mı verdiğini ve ne kadar sürdüğünü gösterir.
- Test koşularında Zembil sonuçları koşunun kendi çıktısından sayar, örneğin "214 passed" ya da "3 failed". Bu jest, vitest, pytest, cargo, go, deno, bun, mocha, XCTest, Swift Testing ve gradle ile çalışır. Başarısız testi olan bir koşu, komut hatasız bitse bile başarısız sayılır.

**En kısa süre**'den (Ayarlar → **Çentik**, başta 10 saniye) kısa komutlar çentiğe hiç ulaşmaz; böylece hızlı bir `ls` sessiz kalır. Her komutu görmek için bunu 0 yapın.

Ajanlarınızın ne kadar token kullandığını görmek için [Ajan panosunu](/tr/docs/agents-dashboard/) açın.
