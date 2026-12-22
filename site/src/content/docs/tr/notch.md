---
title: Çentik ve maskotlar
description: Çentikteki adanın size ne söylediği ve orada yaşayan maskotlar.
section: look
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/mascot.md; docs/v2/capsule.md; docs/v2/busy.md; docs/v2/bat.md; docs/v2/flame.md; docs/v2/zembil.md; docs/v2/play.md; docs/v2/stroll.md; preview/Sources/NotchKit; preview/Sources/SettingsKit (Notch section).
Pictures: mascot-cast, island-tools, capsules, mascot-menu, settings-notch (how to make them: site/PICTURES.md).
Checked against the code: NotchSection.swift (rows and order), SettingsModel (defaults: status on, hover on, capsule on,
minimum 10 s in 0-60, stays open 5 s in 0-15 with 0 = Off, place Below, motion Normal), Settings.swift (mascot defaults to
the bat), MascotKind.offered/title, MascotPerch.canHangBelow (bat only), NotchIsland (isPanelOpen draws nothing,
showsStatus off keeps only the mascot, minimumSeconds, cardSeconds, answersEnabled = false so no Yes/No), NotchKitStrings
(Open Tab, Take a Stroll, Play), AppController.setUpIsland (.open(nil) toggles the panel), stroll.md (Playful 4-10 min,
Normal 20-40 min, Calm never on its own; none with Reduce Motion or Low Power Mode), play.md (menu rows only when they
would work, none with Reduce Motion, closes after 8 s), capsule.md (810 pt rule, compact form, full screen).
-->

## Ada

Zembil, Mac'inizin çentiğini küçük bir durum ekranına, **adaya** dönüştürür. Panel gizliyken ada, sekmelerinizin ne yaptığını gösterir:

- **Çalışıyor**: çentiğin yanında bir halka döner. Program ilerlemesini bildirirse halka bunun yerine dolar ve ada yüzdeyi gösterir.
- **Bekliyor**: turuncu bir soru işareti. Claude Code gibi bir ajan onayınızı istiyor ya da cevabınızı bekliyor.
- **Bitti**: bir komut ya da ajan bitince yeşil bir onay işareti.
- **Hata**: bir hatayla bitince kırmızı bir çarpı.

Bir komut bittiğinde, hata verdiğinde ya da bir şey sorduğunda çentiğin altında birkaç saniyeliğine küçük bir kart açılır ve ne olduğunu söyler. Sonra, siz sonucu görene kadar yeniden işarete küçülür.

![Adanın biçimleri: küçük bir çalışma işareti, onay isteyen bir kart, geçen testler için bir kart, çalışan üç sekmenin listesi ve menü çubuğu kapsülünde aynı durumlar](/img/docs/tr/island-tools.webp "Ada, kartları ve listesi")

Panel aşağıdayken ada hiçbir şey göstermez: paneldeki sekmeler aynı haberleri gösterir.

## Tıklama ve üzerine gelme

- **Adaya tıklayın**, panel aşağı iner; panel aşağıdayken yeniden tıklayın, panel yukarı çekilir, tıpkı genel kısayol gibi. Ada bir haber gösteriyorsa tıklama paneli o sekmede açar.
- O sekmeye ve bölmeye doğrudan gitmek için **bir karta** ya da üzerindeki **Sekmeyi aç** düğmesine tıklayın.
- Çalışan her şeyin listesini, her birinin ne zamandan beri çalıştığı ya da ne kadar ilerlediğiyle birlikte görmek için **imleci adanın üzerinde bekletin**. Bir satırın sekmesine gitmek için ona tıklayın.

[Claude hesapları](/tr/docs/claude-accounts/) açıkken listenin altındaki bir satır etkin hesabı ve kullanımını gösterir. Hesaplar menüsü için ona tıklayın.

> [!NOTE]
> Ada bir ajanın sorusunu asla sizin yerinize cevaplamaz. Bekleyen bir ajanın kartı sizi yalnız onun sekmesine götürür; cevabı orada kendiniz verirsiniz.

## Çentik yoksa

Çentiği olmayan bir ekranda Zembil bunun yerine menü çubuğunun ortasına küçük bir cam **kapsül** koyar. Kapsül maskotu, çalışanı (örneğin "Claude Code" ya da komut), yer varsa ajanın konusunu veya klasörü ve ne zamandan beri çalıştığını ya da yüzdesini gösterir. Kartlar ve liste, çentikte olduğu gibi kapsülden büyüyerek açılır.

![Menü çubuğunda bir kapsül: yarasa, web klasöründe 42 dakikadır çalışan pnpm test ve dönen halka](/img/docs/capsules.webp "Çentiksiz bir ekranda kapsül")

Kapsül, öndeki uygulamanın menülerini örtmemek için ortaya yakın durur. Daha dar bir ekranda küçük biçiminde kalır: maskot ve işaret. Bildirecek bir şey yoksa kapanır; hiç çentiği olmayan bir Mac'te küçük bir kapsül maskotun evi olarak kalır. İstemiyorsanız Ayarlar → **Çentik** bölümünde **Çentiksiz ekranda menü çubuğunda göster**'i kapatın.

Tam ekrandaki bir uygulama menü çubuğunu gizlerken çalışan işler orada görünmez; sorular ve sonuçlar yine kendi kartlarıyla gelir.

Birden çok ekranınız varsa maskot çentikli olanda yaşar. Diğer ekranlardaki kapsüller, bildirecek bir şeyleri oldukça onun daha sakin bir kopyasını alır.

## Maskotlar

Çentiğin yanında, hiçbir şey olmazken de küçük bir yaratık yaşar. Ayarlar → **Çentik** → **Maskot** altından birini seçin:

- **Yarasa**: uygulama simgesindeki maskot ve varsayılan. Kanatlarına sarılmış hâlde çentiğin kenarından sarkar.
- **Tekir**: çentikte yatan, patileri ve kuyruğu kenardan sarkan gri bir tekir.
- **Alev**: yapılacak iş arttıkça daha yükseğe yanan küçük, canlı bir alev.
- **Zembil**: uygulamaya adını veren, ipe bağlı aşağı sarkıtılmış, gözleri kenarından bakan örgü sepet.
- **Yok**: maskot yok. Ada yine işaretlerini ve kartlarını gösterir.

![Yarasa (çentiğin altında ve yanında), Tekir, Alev ve Zembil her hâlde: boşta, uykulu, uykuda, meşgul, bekliyor, bitti ve hata](/img/docs/mascot-cast.webp "Yarasa, Tekir, Alev ve Zembil")

Her biri adanın haberlerini kendi yoluyla gösterir, ama işaretler ortaktır; böylece kim olursa olsun hâlini okuyabilirsiniz:

| Hâl | İşaret | Yarasa | Tekir | Alev | Zembil |
|---|---|---|---|---|---|
| Boşta | sakin, küçük | sarınmış, gözleri yarı kapalı | patileri kenardan sarkık | alçak bir alev | yukarı çekilmiş |
| Meşgul | uğraşacak bir şey | yankı halkaları | bir yumak yün | üç uzun dil | sepette ekmek ve pırasa |
| Bekliyor | **bir** uzvu yukarıda, size bakar | bir kanadı açık | bir patisi yukarıda | bir dili yukarıda | bir kartla aşağı sarkıtılmış |
| Bitti | **ikisi** yukarıda, gülüyor | iki kanadı | iki patisi | iki dili | gülüyor, bir yıldız |
| Hata | biçimi bozuk | tek ayağından sarkıyor | yayvan, kulakları düşük | sönmüş, duman | devrilmiş |
| Uykuda | gözleri kapalı | pelerinine sarınmış | başı yerde | bir kor | kapakları kapalı |

Birkaç dakika hiçbir şey olmayınca maskot uyuklar, sonra uyur. İmleç yaklaşınca gözleri onu izler; bir süre yakınında kalan imleç onu uyandırır. Bir tıklama onu zıplatır, sonra da adaya yapılan bir tıklama gibi paneli açar.

Ekranlarınız uyurken, ekran kilitliyken ya da tam ekrandaki bir uygulama menü çubuğunu gizlerken maskot kıpırdamaz.

### Çentiğin altında ya da yanında

Yarasa çentiğin **Altında** sarkabilir ya da **Yanında**, kameranın solundaki boşlukta durabilir. Diğerleri hep yanında durur. Sarkan yarasa, imleç yaklaşınca ya da panel açılınca yukarı çıkar, yol açılınca yeniden aşağı iner. Bir pencerenin kapat, küçült ve büyüt düğmeleri altında kalıyorsa biraz yana kayarak sarkar, yer yoksa yukarıda kalır.

## Maskotla oynayın

Küçük menüsü için maskota sağ tıklayın (ya da Control tuşuyla tıklayın). Sarkan yarasa için, sarktığı çentiğe sağ tıklayın.

- **Gezintiye çık**: menü çubuğu boyunca kısa bir yürüyüşe çıkar ve geri gelir.
- **Oyna**: imlecinizle hemen bir oyuna başlar.

![Gezintiye çık ve Oyna seçenekleriyle maskotun menüsü](/img/docs/tr/mascot-menu.webp "Bir maskota sağ tıklayın.")

Bir satır yalnız o anda işe yarayacaksa görünür. Örneğin panel aşağıdayken yarasa gezintiye çıkmaz ve oynamaz, çünkü panelin indiği yerde sarkar. Hareketi Azalt açıksa menü açılmaz. Hiçbir şey seçmezseniz birkaç saniye sonra kendiliğinden kapanır.

Maskot bunları kendiliğinden de yapar:

- **Gezintiler**: **Oyuncu** harekette 4 ile 10 dakikada bir, **Normal**'de ara sıra (20 ile 40 dakikada bir), **Sakin**'de kendiliğinden hiçbir zaman. Düşük Güç Modu'nda, Hareketi Azalt açıkken ve sunum yaparken hiçbir zaman.
- **Oyunlar**: imleci maskotun çevresinde tutarsanız önce bakar, sonra rahatsız olur, saklanır, sonunda da imleçle oynar. Yeterince oynayınca bir iki dakika imlece dokunmaz.

Bunların hiçbiri gerçek imlecinize dokunmaz: Zembil imleci hiçbir zaman taşımaz, gizlemez ya da yavaşlatmaz. Ada bir haber aldığında, bir menü açıldığında ya da panel indiğinde gezinti hemen biter; maskotun kendiliğinden çıktığı bir gezinti, imleciniz menü çubuğuna yöneldiğinde de biter.

## Çentik ayarları

Ayarlar → **Çentik**:

![Ayarların Çentik bölümü](/img/docs/tr/settings-notch.webp "Ayarlar → Çentik")

- En üstteki **önizleme**, çentiği seçimlerinizle nasıl görünüyorsa öyle gösterir. Her durumu görmek için altındaki **Boşta**, **Çalışıyor**, **Onay**, **Bitti** ya da **Hata**'yı seçin.
- **Maskot**: Yarasa, Tekir, Alev, Zembil ya da Yok.
- **Yeri**: **Altında** ya da **Yanında** (yalnız yarasa).
- **Hareket**: **Sakin**, **Normal** (varsayılan) ya da **Oyuncu**. Maskotun ne sıklıkla hareket edip gezintiye çıkacağı. **Yok** seçiliyken görünmez.
- **Panel gizliyken durumu göster** (açık): adanın işaretleri, kartları ve listesi. Kapatırsanız adada yalnız maskot kalır.
- **Üzerine gelince ayrıntıyı aç** (açık): imleci adanın üzerinde bekletmek kartlarını ve listeyi açar.
- **Çentiksiz ekranda menü çubuğunda göster** (açık): çentiği olmayan ekranlarda kapsül.
- **En kısa süre** (10 sn, 0 ile 60 arası): bundan kısa süren işler adada hiç görünmez. Sorular her zaman görünür. 0'da her şey hemen görünür.
- **Açık kalma** (5 sn, 0 ile 15 arası): bir kartın kendiliğinden ne kadar açık kalacağı. **Kapalı**'da kartlar hiçbir zaman kendiliğinden açılmaz; görmek için üzerine gelin ya da tıklayın.

Önizlemenin sağ altındaki **Sesler** düğmesi, adanın çalabileceği sesleri açar: [Sesler](/tr/docs/sounds/).
