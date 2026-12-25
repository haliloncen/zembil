---
title: Önizleme kartı
description: Bir dosyaya terminalden ayrılmadan bakın ve hızlıca düzenleyin.
section: terminal
order: 5
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/smartcard.md ("Films and sounds", "PDF and web pages", "Markdown", "Every file in Finder"); preview/Sources/SmartCardKit; preview/Sources/MarkdownKit; preview/Sources/smart-demo/main.swift.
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
| Markdown | **Görünüm** onu işlenmiş olarak gösterir; kaydırabilir ve metin seçebilirsiniz. **Kaynak** metni gösterir. 2 MB'tan büyük bir Markdown dosyası metin olarak açılır. |
| CSV ve TSV | **Görünüm** en fazla 1.000 satırlık bir tablo gösterir. **Kaynak** metni gösterir. |
| 12 MB'tan büyük dosyalar | Son 5.000 satır ya da söylenen satırın çevresindeki 5.000 satır. Salt okunur. |
| Resimler | Resim, kartın genişliğinde. |
| Video ve ses | Oynat düğmesi, süre, tıklayabileceğiniz ya da sürükleyebileceğiniz bir zaman çubuğu ve sessize alma düğmesi olan bir oynatıcı. Siz oynat düğmesine basana kadar hiçbir şey oynamaz. |
| PDF | Sayfalar; kaydırabilir, yakınlaştırabilir ve metin seçebilirsiniz. Web bağlantıları tarayıcınızda açılır. PDF kilitliyse kart parolasını sorar. |
| Web sayfaları (HTML) | **Görünüm** sayfayı gösterir; düğmeleri, formları ve betikleri çalışır. **Kaynak** metni gösterir. |
| Office belgeleri ve diğer dosyalar | macOS Hızlı Bakış'tan bir önizleme. |
| Klasörler | Boyutları ve yaşlarıyla en yeni 12 öğe, ardından kaç öğe daha olduğu. Gizli dosyalar gösterilmez. Bir öğeyi aynı kartta açmak için ona çift tıklayın. |

Kart, terminalinizin temasını ve yazı tipini kullanır.

Bazı önizlemeleri Zembil değil, macOS'un ya da başka bir uygulamanın Hızlı Bakış eklentisi çizer; örneğin yazı tiplerinde, arşivlerde ya da 3B dosyalarda. Bunlar kartta kaydırılamaz. Kaydırmayı denediğinizde kart **Burada kaydırılamıyor · Finder’da göster** der: kartın başlığındaki **Finder’da göster**'e tıklayın ve dosyayı oradan açın.

## Video ve ses

Oynatmak için oynat düğmesine ya da görüntüye tıklayın, duraklatmak için yeniden tıklayın. Tuşlar karta geçince <kbd>Space</kbd> oynatır ve duraklatır, <kbd>←</kbd> ve <kbd>→</kbd> 5 saniye geri ve ileri sarar, <kbd>M</kbd> sesi kapatır.

Bir video siz görmezken asla oynamaz. Paneli gizlediğinizde duraklar, panel geri geldiğinde kaldığı yerdedir. Kartı kapatmak ya da başka bir sekmeye geçmek videoyu durdurur.

WebM ve MKV gibi macOS'un oynatamadığı biçimlerde bunun yerine bir Hızlı Bakış önizlemesi görünür.

## Markdown

Markdown dosyalarını Zembil kendisi çizer. Metin fare tekerleğiyle ve izleme dörtgeniyle, tuşlar karta geçince de aşağıdaki tuşlarla kayar.

- Metinde adı geçen ve Mac'inizde duran **resimler** yerlerinde görünür. İnternetteki resimler için kart **Bu sayfa internetten içerik yüklüyor** der; siz **Yükle**'ye tıklayana kadar resimlerin yerinde açıklamalarını görürsünüz.
- Web adreslerine giden **bağlantılar** tarayıcınızda açılır. Diskinizdeki başka bir dosyaya giden bağlantı kartta açılır.
- Dilini belirten **kod blokları** renklidir. Mermaid gibi diyagramlar ve formüller çizilmez, kodlarını görürsünüz.
- <kbd>⌘</kbd><kbd>F</kbd> ile **metin aramak** için **Kaynak**'a geçin.

## Web sayfaları

Diskinizdeki bir HTML dosyası kartta tarayıcıdaki gibi çalışır: düğmelerine basabilir, formlarını doldurabilir, videolarını oynatabilirsiniz. Komut bir satır söylediyse (`index.html:42`) kart **Kaynak** görünümünde o satırda açılır.

- **İnternetten kendiliğinden hiçbir şey yüklenmez.** Sayfa internetten bir şey istiyorsa kart **Bu sayfa internetten içerik yüklüyor** der ve siz **Yükle**'ye tıklayana kadar hiçbir şey yüklemez. Bir sayfa yalnız kendi klasöründeki dosyaları okuyabilir.
- Web adreslerine giden **bağlantılar** tarayıcınızda açılır. Diskinizdeki başka bir dosyaya giden bağlantı kartta açılır.
- **Tuşlar**: sayfanın içine tıklayınca tuşlar sayfaya geçer; böylece alanlarına yazabilirsiniz. <kbd>Esc</kbd> kartı kapatır.

## Boyut, satır kaydırma ve konum

- **Genişlik**: metin ya da kod gösteren kart, dosyanın en uzun satırlarının istediği kadar geniş açılır; en fazla terminalin yaklaşık dörtte üçü kadar. Resimler, klasörler ve tablolar kendi boyutlarını korur.
- **Uzun satırlar**: başlıktaki satır başı oklu yuvarlak düğme ya da kart tuşları aldıktan sonra <kbd>⌥</kbd><kbd>Z</kbd>, satır kaydırmayı kapatıp açar. Kaydırma kapalıyken uzun satırlar bölünmez, yana kaydırarak okursunuz. Zembil seçiminizi sonraki kart için hatırlar.
- **Boyut**: kartı herhangi bir kenarından ya da köşesinden sürükleyin. Boyutunu değiştirdiğiniz metin ya da kod kartı, Zembil'den çıkana kadar sonraki kartlarda da o boyutta açılır.
- **Konum**: kartı taşımak için başlığından (düğmelerinden değil) sürükleyin. Açık kaldığı sürece orada durur; sonraki kart yine adının yanına yerleşir.

## Yazdıklarınız terminalde kalır

Siz tıklayana kadar kart hiçbir tuşu almaz. O zamana kadar yazdığınız her şey eskisi gibi terminaldeki programa gider ve kartın başlığında **Tuşlar terminalde** yazar. Bu yüzden kart, Claude Code'un ya da kabuğunuzun beklediği bir tuşu asla almaz.

Karta tıklayınca başlığında **Space · Esc kapatır**, video ya da seste ise **Space oynatır · Esc kapatır** yazar. (Dar bir kartta bu sözcüklere yer yoktur.) Artık tuşlar kartındır. Düzenleme yapmıyorken tuşlar şunu yapar:

| Tuşlar | Ne yapar |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> <kbd>Page Up</kbd> <kbd>Page Down</kbd> <kbd>Home</kbd> <kbd>End</kbd> | Kaydırır |
| <kbd>⌘</kbd><kbd>F</kbd> | Dosyada metin arar |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Kopyalar, tümünü seçer |
| <kbd>⌥</kbd><kbd>Z</kbd> | Uzun satırları kaydır ya da kaydırma |
| <kbd>⌘</kbd><kbd>O</kbd> | Dosyayı editörünüzde açar |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Dosyayı Finder'da gösterir |
| <kbd>Space</kbd> ya da <kbd>Esc</kbd> | Kartı kapatır (video ya da seste <kbd>Space</kbd> oynatır ve duraklatır) |
| <kbd>Return</kbd> ya da bir harf | Kartı kapatır ve tuşu programa iletir |
| <kbd>⌘</kbd><kbd>W</kbd> | Kartı kapatır (sekmeyi değil) |

## Başka bir yerde açın

Kartın başlığındaki düğmeler dosyaya göre değişir:

- **VS Code** (<kbd>⌘</kbd><kbd>O</kbd>) dosyayı editörünüzde, ilgili satırda açar. Düğme bu adı korur, ama Ayarlar → **Akıllı bağlantılar** bölümündeki **⌘O için editör** altında seçilen editörü açar.
- Resimler ve PDF'ler için **Önizleme’de aç**.
- Web sayfaları için **Tarayıcıda aç**.
- Her dosya ve klasör için **Finder’da göster** (<kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd>): bu sözcüklerin yazdığı bir düğme ya da **✕** işaretinin yanındaki yuvarlak klasör düğmesi.
- **✕** kartı kapatır.

Dar bir kartta düğmelerde sözcükler yerine simgeler görünür. Bir düğmenin ne yaptığını okumak için imleci üzerinde bekletin.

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

İşlenmiş Markdown, web sayfası, PDF ya da video değişince yeni hali görünür ve aynı yerde kalır.

12 MB'tan büyük dosyalar izlenmez. Yeni satırları görmek için kartı yeniden açın.

## Kartı kapatın

- Tuşlar karttayken <kbd>Esc</kbd> ya da <kbd>⌘</kbd><kbd>W</kbd>'ye basın. (Karta tıklamadan önce <kbd>⌘</kbd><kbd>W</kbd> her zamanki gibi bölmeyi kapatır.)
- **✕**'e tıklayın.
- Terminalde kartın dışında herhangi bir yere tıklayın. Bu tıklama yalnız kartı kapatır; program onu almaz.

Kaydedilmemiş değişiklikleriniz varsa kart önce sorar: **Kaydedilmemiş değişiklikler**, yanında **Kaydet**, **Değişikliği at** ve **Vazgeç** düğmeleriyle. <kbd>Return</kbd> kaydeder, <kbd>Esc</kbd> vazgeçer. Zembil, dosyanın geldiği bölmeyi ya da sekmeyi kapatmadan önce ve uygulamadan çıkmadan önce de aynı şeyi sorar.

Paneli gizlemek kartı ve düzenlemelerinizi korur. Panel aşağı inince yerlerindedirler; oynayan bir video ise duraklatılmış olur.
