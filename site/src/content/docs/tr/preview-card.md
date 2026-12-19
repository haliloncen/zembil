---
title: Önizleme kartı
description: Bir dosyaya terminalden ayrılmadan bakın ve hızlıca düzenleyin.
section: terminal
order: 5
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/smartcard.md; preview/Sources/SmartCardKit; preview/Sources/smart-demo/main.swift.
Pictures: smart-card (how to make them: site/PICTURES.md).
-->

Bir komut ya da ajan bir dosyanın adını yazdığında, terminalden ayrılmadan dosyanın içine bakabilirsiniz. Önizleme kartı panelin içinde, tıkladığınız adın yanında açılır. O adın üstünü hiçbir zaman örtmez ve terminalin boyutunu hiçbir zaman değiştirmez.

## Kartı açın

- Bir komutun yazdığı dosyaya <kbd>⌘</kbd> ile tıklayın: kaynak kod, metin, Markdown, tablo, günlük. (Resimler ve PDF'ler bunun yerine Önizleme'de, web bağlantıları tarayıcınızda açılır.)
- Bir klasöre <kbd>⌘</kbd> ile tıkladığınızda klasör Finder'da açılır. İçinde ne olduğunu kartta görmek için ona <kbd>⌥</kbd><kbd>⌘</kbd> ile tıklayın. Ya da Ayarlar → **Akıllı bağlantılar** bölümünde **Klasöre ⌘-tık**'ı **Önizleme kartını gösterir** yapın; o zaman düz bir <kbd>⌘</kbd> tıklaması kartı gösterir.
- Bir dosyaya ya da klasöre <kbd>⌘</kbd> ile sağ tıklayıp **Hızlı Bakış**'ı seçin. (Resimler ve PDF'ler için bu menü bunun yerine **Önizleme’de aç**'ı sunar.)
- <kbd>⌘</kbd><kbd>Y</kbd> ekrandaki bütün yolları ve bağlantıları listeler. Seçili olanı kartta görmek için <kbd>Space</kbd>'e basın.

![Terminalin yanında, başlığında Düzenle ve VS Code düğmeleri olan, bir TypeScript dosyasını gösteren önizleme kartı](/img/docs/tr/smart-card.webp "Önizleme kartı")

Yolların nasıl bulunup denetlendiği ve birinin üzerine geldiğinizde gördüğünüz ipuçları: [Akıllı yollar ve bağlantılar](/tr/docs/smart-paths/).

## Kart neyi gösterir

| Dosya | Kartta |
|---|---|
| Kod ve metin | Satır numaralarıyla metin, kod renkli. Komut bir satır söylediyse (`app.ts:45`) o satır işaretlenir. |
| Markdown, CSV ve TSV | **Görünüm** onu işlenmiş olarak gösterir (CSV ve TSV, en fazla 1.000 satırlık bir tablo olarak). **Kaynak** metni gösterir. |
| 12 MB'tan büyük dosyalar | Son 5.000 satır ya da söylenen satırın çevresindeki 5.000 satır. Salt okunur. |
| Resimler | Resim, kartın genişliğinde. |
| PDF, ses, video ve diğer dosyalar | macOS Hızlı Bakış'tan bir önizleme. |
| Klasörler | Boyutları ve yaşlarıyla en yeni 12 öğe, ardından kaç öğe daha olduğu. Gizli dosyalar gösterilmez. Bir öğeyi aynı kartta açmak için ona çift tıklayın. |

Kart, terminalinizin temasını ve yazı tipini kullanır.

## Boyut, satır kaydırma ve konum

- **Genişlik**: metin ya da kod gösteren kart, dosyanın en uzun satırlarının istediği kadar geniş açılır; en fazla terminalin yaklaşık dörtte üçü kadar. Resimler, klasörler ve tablolar kendi boyutlarını korur.
- **Uzun satırlar**: başlıktaki satır başı oklu yuvarlak düğme ya da kart tuşları aldıktan sonra <kbd>⌥</kbd><kbd>Z</kbd>, satır kaydırmayı kapatıp açar. Kaydırma kapalıyken uzun satırlar bölünmez, yana kaydırarak okursunuz. Zembil seçiminizi sonraki kart için hatırlar.
- **Boyut**: kartı herhangi bir kenarından ya da köşesinden sürükleyin. Boyutunu değiştirdiğiniz metin ya da kod kartı, Zembil'den çıkana kadar sonraki kartlarda da o boyutta açılır.
- **Konum**: kartı taşımak için başlığından (düğmelerinden değil) sürükleyin. Açık kaldığı sürece orada durur; sonraki kart yine adının yanına yerleşir.

## Yazdıklarınız terminalde kalır

Siz tıklayana kadar kart hiçbir tuşu almaz. O zamana kadar yazdığınız her şey eskisi gibi terminaldeki programa gider ve kartın başlığında **Tuşlar terminalde** yazar. Bu yüzden kart, Claude Code'un ya da kabuğunuzun beklediği bir tuşu asla almaz.

Karta tıklayınca başlığında **Space · Esc kapatır** yazar. (Dar bir kartta bu sözcüklere yer yoktur.) Artık tuşlar kartındır. Düzenleme yapmıyorken tuşlar şunu yapar:

| Tuşlar | Ne yapar |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> <kbd>Page Up</kbd> <kbd>Page Down</kbd> <kbd>Home</kbd> <kbd>End</kbd> | Kaydırır |
| <kbd>⌘</kbd><kbd>F</kbd> | Dosyada metin arar |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Kopyalar, tümünü seçer |
| <kbd>⌥</kbd><kbd>Z</kbd> | Uzun satırları kaydır ya da kaydırma |
| <kbd>⌘</kbd><kbd>O</kbd> | Dosyayı editörünüzde açar |
| <kbd>Space</kbd> ya da <kbd>Esc</kbd> | Kartı kapatır |
| <kbd>Return</kbd> ya da bir harf | Kartı kapatır ve tuşu programa iletir |
| <kbd>⌘</kbd><kbd>W</kbd> | Kartı kapatır (sekmeyi değil) |

## Başka bir yerde açın

Kartın başlığındaki düğmeler dosyaya göre değişir:

- **VS Code** (<kbd>⌘</kbd><kbd>O</kbd>) dosyayı editörünüzde, ilgili satırda açar. Düğme bu adı korur, ama Ayarlar → **Akıllı bağlantılar** bölümündeki **⌘O için editör** altında seçilen editörü açar.
- Resimler ve PDF'ler için **Önizleme’de aç**.
- Klasörler, ses, video ve metin olmayan diğer dosyalar için **Finder’da göster**.
- **✕** kartı kapatır.

## Düzenleyin ve kaydedin

Hızlı bir düzeltme için editöre ihtiyacınız yok:

1. **Düzenle**'ye tıklayın ya da bir satıra çift tıklayın. İmleç o satıra gider.
2. Yazın. Dosya adının yanındaki nokta, kaydedilmemiş değişiklikler olduğunu gösterir.
3. <kbd>⌘</kbd><kbd>S</kbd> tuşlarına basın ya da **Kaydet**'e tıklayın.

<kbd>⌘</kbd><kbd>Z</kbd> geri alır, <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> yineler. <kbd>⌘</kbd><kbd>S</kbd>'ye basana kadar hiçbir şey kaydedilmez. <kbd>Esc</kbd> düzenlemeyi bitirir; kaydedilmemiş bir şey varsa önce sorar.

12 MB'tan büyük dosyalar salt okunurdur.

## Bir ajan dosyayı değiştirdiğinde

Ajanlar çoğu zaman baktığınız dosyaya yazar. Kart buna ayak uydurur:

- **Kaydedilmemiş değişiklik yoksa:** kart diskteki dosyayı izler ve değişen ilk satırı kısa bir an parlatır (**Güncellendi · satır 12**).
- **Kaydedilmemiş değişiklikler varsa:** kart **Diskte değişti** der ve **Yeniden yükle**'yi sunar. Yeniden yükleme yeni sürümü yükler; isterseniz <kbd>⌘</kbd><kbd>Z</kbd> kendi düzenlemelerinizi geri getirir.
- **Yine de Kaydet'e basarsanız:** Zembil daha yeni dosyanın üzerine yazmaz. Kart **Kaydedilmedi: diskte daha yeni sürüm var** der. Yeniden yükleyin, sonra değişikliğinizi yeniden yapın.
- **Dosya silindiyse ya da taşındıysa:** kart **Dosya artık yok** der.

12 MB'tan büyük dosyalar izlenmez. Yeni satırları görmek için kartı yeniden açın.

## Kartı kapatın

- Tuşlar karttayken <kbd>Space</kbd>, <kbd>Esc</kbd> ya da <kbd>⌘</kbd><kbd>W</kbd>'ye basın. (Karta tıklamadan önce <kbd>⌘</kbd><kbd>W</kbd> her zamanki gibi bölmeyi kapatır.)
- **✕**'e tıklayın.
- Terminalde kartın dışında herhangi bir yere tıklayın. Bu tıklama yalnız kartı kapatır; program onu almaz.

Kaydedilmemiş değişiklikleriniz varsa kart önce sorar: **Kaydedilmemiş değişiklikler**, yanında **Kaydet**, **Değişikliği at** ve **Vazgeç** düğmeleriyle. <kbd>Return</kbd> kaydeder, <kbd>Esc</kbd> vazgeçer. Zembil, dosyanın geldiği bölmeyi ya da sekmeyi kapatmadan önce ve uygulamadan çıkmadan önce de aynı şeyi sorar.

Paneli gizlemek kartı ve düzenlemelerinizi korur. Panel aşağı inince yerlerindedirler.
