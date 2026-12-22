---
title: Sekmeler
description: Sekmeleri açın, taşıyın, yeniden adlandırın, kapatın ve her birinde ne çalıştığını görün.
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

## Sekme açın

<kbd>⌘</kbd><kbd>T</kbd> tuşlarına basın ya da sekmelerin yanındaki **+** düğmesine tıklayın. **Yeni Sekme**, bir sekmenin sağ tık menüsünde ve Zembil'i de açan Zembil menü çubuğu panelinde de bulunur.

Yeni sekme, bulunduğunuz sekmenin hemen sağında, onun kabuğuyla aynı klasörde açılır. Zembil o klasörü bilmiyorsa sekme ev klasörünüzde başlar.

![Altı sekmeli bir sekme şeridi; her sekmede içinde ne çalıştığını gösteren küçük bir işaret var: bir ajan, bir editör ya da test çalışırken dönen bir halka](/img/docs/tabs-strip.webp "Her sekme içinde ne çalıştığını gösterir.")

## Sekmeler arasında geçin

| Tuşlar | Sekme |
|---|---|
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | Birinciden dokuzuncuya kadar sekmeler |
| <kbd>⌃</kbd><kbd>⇥</kbd> ya da <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | Sonraki sekme |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> ya da <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | Önceki sekme |

Sonraki ve önceki başa sarar: son sekmeden sonra ilk sekme gelir.

Sekme açtıkça sekmeler daralır. Fazla daralacakları noktada şerit kaydırılır hâle gelir. Fare tekerleğiyle ya da izleme yüzeyiyle kaydırın; başka sekmelerin beklediği kenarlar soluklaşır. Sekme sayısını gösteren bir düğme belirir: **Bütün sekmeler**'i açar, yani bütün sekmelerin ne yaptıklarına göre gruplanmış listesini (**Seni bekliyor**, **Çalışıyor**, **Bitti** ve **Diğer**). Göremediğiniz bir sekme sizi bekliyorsa ya da hata verdiyse düğmeye bir işaret gelir.

Zembil menü çubuğu paneli de sekmelerinizi listeler. Zembil'i o sekmede açmak için birine tıklayın.

## Sıralayın ve dışarı sürükleyin

Bir sekmeyi taşımak için şerit boyunca sürükleyin; diğer sekmeler kenara kayar. Sürüklerken <kbd>Esc</kbd>'ye basarsanız sekme yerine döner.

Bir sekmeyi şeritten aşağı sürüklerseniz imleci izleyen küçük bir çipe dönüşür. Ekrandaki sekmeye bölme olarak katılması için terminalin üzerine bırakın: [Bölmeler ve yerleşimler](/tr/docs/splits/). Tek sekme dışarı sürüklenemez.

## Sekmeyi yeniden adlandırın

Sekmenin başlığına çift tıklayın ya da sekmeye sağ tıklayıp **Adlandır…**'ı seçin. Adı yazıp <kbd>Return</kbd>'e basın; <kbd>Tab</kbd> ya da başka bir yere tıklamak da adı saklar. <kbd>Esc</kbd> eski başlığı bırakır.

Ad, sekmeyi kapatana kadar kalır; çentik, **Bütün sekmeler** listesi ve menü çubuğu paneli de onu kullanır. Otomatik başlığa dönmek için adı silin ya da sekmenin menüsünden **Otomatik Ada Dön**'ü seçin.

Otomatik başlığın neyi göstereceği (program, klasör, yol) sizin seçiminizdir: [Sekme başlığı](/tr/docs/themes/#sekme-başlığı).

## Sekme neyi gösterir

Her sekmenin solunda küçük bir işaret vardır:

- İçinde Zembil'in tanıdığı bir araç çalışırken **aracın işareti**: Claude Code, Codex, npm, cargo, docker, kubectl, ssh, git, vim ve daha birçoğu. Bkz. [Claude Code ve diğer ajanlar](/tr/docs/ai-agents/).
- Bir program ilerlemesini bildirirken (halka dolar) ya da Claude Code gibi bir ajan çalışırken (halka döner) **bir halka**.
- Bir program sizi beklerken, örneğin bir ajan onay isterken **bir soru işareti**. Sekmenin sağında "bekliyor" yazar.
- Siz sekmeye bakmıyorken bir ajanın turu ya da bir komut başarıyla bittiyse **bir onay işareti**, başarısız olduysa **bir çarpı**. Bir komut yalnız en az **En kısa süre** kadar çalıştıysa sayılır (Ayarlar → **Çentik**; siz değiştirmedikçe 10 saniye). İşaret, sekmeyi açınca kaybolur.

Sağdaki bir nokta, siz sekmeye bakmıyorken bir programın zil çaldığını ya da bir bildirim gönderdiğini gösterir. Bölmeli bir sekme, başlığının yanında küçük bir bölme işareti gösterir; işaretleri en acil bölmesini anlatır: önce sizi bekleyen, sonra hata veren, sonra çalışan.

Bir sekmenin tam başlığını, klasörünü ve içinde çalışan komutu görmek için imleci üzerinde bekletin. Sekmede bir ajan çalışıyorsa ilk satırda ajanın adı da yazar.

## Kaynaklar

Bir sekmedeki küçük gösterge, programlarının ne kadar yoğun çalıştığını gösterir. İmleci göstergenin üzerinde bekletin ya da sekmeye sağ tıklayıp **Kaynaklar…**'ı seçin; şunları içeren bir kart açılır:

- son bir dakikanın CPU kullanımı çizgi olarak, şu anki değer büyük bir sayı olarak (hiçbir şey çalışmıyorsa **Boşta**);
- bellek, Etkinlik Monitörü'nün gösterdiği değerin aynısı;
- sekme GPU kullanıyorsa GPU;
- süreç sayısı, çalışan komut ve ne zamandan beri çalıştığı, en çok kaynak kullanan süreçler;
- sekmede bölme varsa her bölme için bir satır.

![Bir sekmenin kaynak kartı: son bir dakikanın CPU kullanımı, bellek, süreçler ve en yoğun olanları](/img/docs/tr/resources-card.webp "Kaynaklar…")

İmleç kartın üzerinden ayrılınca kart kapanır. Açık tutmak için göstergeye tıklayın; kapatmak için dışarı tıklayın, göstergeye yeniden tıklayın ya da <kbd>Esc</kbd>'ye basın.

Gösterge genellikle bulunduğunuz sekmede ve imlecin altındaki sekmede görünür. Programları 10 saniye boyunca yaklaşık bir CPU çekirdeğinin tamamını ya da 4 GB'tan fazla bellek kullanan bir sekmenin göstergesi, şeritte nerede olursa olsun kehribar rengine döner. Programlar 5 saniye boyunca bir çekirdeğin 0,7'sinin ve 3,2 GB'ın altında kalınca yeniden griye döner. Dar sekmelerde gösterge yalnız kehribar renkteyken, çok dar sekmelerde hiç görünmez; o zaman kartı sekmenin menüsünden açın.

Zembil yalnız paneli görebildiğiniz sürece ölçer: 5 saniyede bir, kart açıkken saniyede bir. Yönetici olarak (`sudo`) çalışan süreçler ölçülemez; kart bunlardan kaç tane olduğunu söyler. Kartta bir süreci durduran düğme yoktur.

## Sekmeleri kapatın

| Tuşlar | Ne kapanır |
|---|---|
| <kbd>⌘</kbd><kbd>W</kbd> | Bulunduğunuz bölme; son bölmeyse sekme |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Diğer bütün sekmeler |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | Sağdaki sekmeler |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Soldaki sekmeler |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Bütün sekmeler |

İmlecin altındaki sekmede beliren **✕**'e de tıklayabilir, sekmeye farenin orta tuşuyla tıklayabilir ya da sekmenin sağ tık menüsünü kullanabilirsiniz: **Sekmeyi Kapat**, **Diğer Sekmeleri Kapat**, **Sağdaki Sekmeleri Kapat**, **Soldaki Sekmeleri Kapat** ve **Tüm Sekmeleri Kapat**.

Kapattığınız yerde hâlâ bir komut çalışıyorsa henüz hiçbir şey kapanmaz. Kısa bir not komutu söyler, örneğin "“npm run dev” çalışıyor. Kapatmak için ⌘W’ye yeniden bas." Yine de kapatmak için birkaç saniye içinde aynı şeyi yeniden yapın.

Son sekmeyi kapattığınızda panel yukarı çekilir ve bir dahaki sefere sizi yeni bir sekme bekler.
