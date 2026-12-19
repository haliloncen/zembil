---
title: Ayarlar
description: Ayarları açın, içlerinde yolunuzu bulun ve onları başka bir Mac'e taşıyın.
section: app
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/settingswindow.md; docs/v2/settings.md; preview/Sources/SettingsKit; preview/Sources/LoginItemKit; preview/Sources/LocaleKit.
Pictures: settings-general (how to make them: site/PICTURES.md).
-->

Zembil'in ayarları kendi penceresinde açılır; bölümler soldaki kenar çubuğundadır. Kaydet düğmesi yoktur: her değişiklik anında geçerli olur ve yaparken sonucunu görürsünüz.

## Ayarları açın

- Panel aşağıdayken <kbd>⌘</kbd><kbd>,</kbd> tuşlarına basın.
- Ya da panelin üst çubuğundaki dişliye tıklayın.
- Ya da menü çubuğundaki Zembil öğesine tıklayıp **Ayarlar**'ı seçin.

Ayarlar penceresi bağımsızdır: açılması paneli indirmez, pencere açıkken panel kendi kurallarıyla gizlenip geri gelir. Pencere o an çalıştığınız ekranda, en son seçtiğiniz bölümle açılır ve boyutunu hatırlar. Zembil'in hâlâ Dock simgesi yoktur; pencere başka uygulamaların arkasında kaldığında dişli, <kbd>⌘</kbd><kbd>,</kbd> ya da **Ayarlar** onu yeniden öne getirir.

Pencereyi kırmızı düğmesiyle, <kbd>⌘</kbd><kbd>W</kbd> ya da <kbd>Esc</kbd> ile kapatın. Pencere Mac'iniz nasıl ayarlıysa öyle açık ya da koyu görünür; denetimlerin vurgu rengi terminal temanızdan gelir.

## Bölümler

Kenar çubuğunda bir bölüme tıklayın, orada ok tuşlarıyla gezinin ya da <kbd>⌘</kbd><kbd>1</kbd>–<kbd>⌘</kbd><kbd>9</kbd> tuşlarına basın:

| ⌘ | Bölüm | İçinde ne var | Daha fazlası |
|---|---|---|---|
| ⌘1 | **Görünüm** | Tema, yazı tipi, yazı boyutu, satır aralığı, sekme başlığı | [Temalar ve görünüm](/tr/docs/themes/) |
| ⌘2 | **Panel** | Konum, boyut, köşeler, arka plan, opaklık | [Panel](/tr/docs/panel/) |
| ⌘3 | **Kısayol** | Genel kısayol ve uygulamanın kendi kısayolları | [Genel kısayol](/tr/docs/global-key/), [Klavye kısayolları](/tr/docs/shortcuts/) |
| ⌘4 | **Çentik** | Adanın gösterdikleri, maskotlar | [Çentik ve maskotlar](/tr/docs/notch/) |
| ⌘5 | **Sesler** | Her olayın sesi, ses düzeyi | [Sesler](/docs/sounds/) |
| ⌘6 | **Akıllı bağlantılar** | Akıllı yollar ve bağlantılar, ipuçları, klasöre ⌘-tıklama, ⌘O düzenleyicisi | [Akıllı yollar ve bağlantılar](/docs/smart-paths/) |
| ⌘7 | **Claude hesapları** | Hesap geçişi, hesap kartları, menü çubuğu öğesi, otomatik geçiş ve kuralları | [Claude hesapları](/docs/claude-accounts/) |
| ⌘8 | **Genel** | Dil, girişte başlatma | Aşağıda |
| ⌘9 | **Hakkında** | Sürüm, güncellemeler ve teşekkürler | [Güncellemeler](/docs/updates/) |

Kenar çubuğunun altında, her bölümden görünür: **Dışa aktar** ve **İçe aktar** (aşağıda) ile turu yeniden başlatan **Tur**.

> [!TIP]
> <kbd>Tab</kbd> denetimler arasında gezinir. Bir sürgüde ok tuşları onu kaydırır, çift tıklama ilk değerine döndürür, sayısına tıklamak da değer yazmanızı sağlar.

## Genel

![Ayarlar penceresinin Genel bölümü: Dil ve Girişte aç](/img/docs/tr/settings-general.webp "Ayarlar → Genel")

- **Dil**: **Sistem** Mac'inizin dilini izler; ya da Zembil'in 20 dilinden birini seçin. Yeni dil, Zembil bir sonraki açılışında görünür: Zembil kendiliğinden hiçbir zaman yeniden başlamaz, çünkü çıkmak sekmelerinizde çalışan komutları durdururdu.
- **Girişte aç**: Mac'inizde oturum açtığınızda Zembil'i başlatır. Aşağıya bakın.

Güncelleme seçenekleri burada değil, **Hakkında**'dadır: bkz. [Güncellemeler](/tr/docs/updates/).

## Girişte aç

**Girişte aç**'ı açarsanız Zembil, Mac'inizde oturum açtığınızda başlar. Sessizce başlar: ekrana hiçbir şey gelmez, öğesi menü çubuğunda bekler ve <kbd>F1</kbd> her zamanki gibi çalışır. Anahtar, siz açana kadar kapalıdır.

Anahtar, Zembil'in kendi ayarını değil macOS'un söylediğini gösterir. Zembil'i Sistem Ayarları'ndaki giriş öğelerinden kaldırırsanız anahtar burada da kapanır.

Bazen macOS önce bir giriş öğesine izin vermenizi ister. O zaman anahtar açık kalır ve **Sistem Ayarları’nda onayını bekliyor.** der. **Giriş Öğeleri’ni aç…**'a tıklayın ve açılan listede Zembil'e izin verin. macOS onayı bildirir bildirmez satır kaybolur.

macOS değişikliği reddederse uyarı işaretli bir satır **Zembil, Giriş Öğeleri’ne eklenemedi.** ya da **Zembil, Giriş Öğeleri’nden çıkarılamadı.** der. Anahtarı yeniden deneyin.

## Ayarlarınızı başka bir Mac'e taşıyın

Bütün ayarlarınız, başka bir Mac'e götürebileceğiniz ya da yedek olarak saklayabileceğiniz küçük bir dosyaya sığar.

**Dışa aktarma:**

1. Ayarlar kenar çubuğunun altındaki **Dışa aktar**'a tıklayın.
2. Dosyanın nereye kaydedileceğini seçin. Zembil bugünün tarihini taşıyan bir ad önerir, örneğin `Zembil Ayarları 2026-12-18.json`.

**İçe aktarma:**

1. Öbür Mac'te **İçe aktar**'a tıklayıp dosyayı seçin. Ya da dosyayı Finder'dan ayarların üzerine sürükleyin: kenar parlar ve altta **Ayar dosyasını bırak** yazar.
2. Dosyayı okumak henüz hiçbir şeyi değiştirmez. Bir kart, dosyanın neyi değiştireceğini (örneğin **Tema** Wombat → Nord) ve bu Mac'te kullanılamayacak her şeyi gösterir.
3. Dosyanın ayarlarını almak için **Uygula**'ya, her şeyi olduğu gibi bırakmak için **Vazgeç**'e tıklayın. Ayarları kapatmak da vazgeçmek demektir.

**Uygula**'dan sonra kart kaç ayarın değiştiğini söyler ve **Geri al** 20 saniye kalır. **Geri al** yalnız dosyanın değiştirdiklerini geri koyar: sonradan elle değiştirdiğiniz bir ayar, onu bıraktığınız yerde kalır.

Dosya ayarlarınızı içerir, sizinle ilgili hiçbir şeyi değil: klasör yok, sekme adı yok, Mac'inizin adı yok.

> [!NOTE]
> Öbür Mac'te dosyanın andığı bir şey yoksa o ayar olduğu gibi kalır ve kart bunu söyler. Örneğin orada kurulu olmayan bir yazı tipi, o Mac'te bulunmayan bir ses ya da sistemin Zembil'e vermediği bir genel kısayol.

Zembil yalnız kendi ayar dosyalarını okur. Ayar dosyası olmayan ("Bu bir Zembil ayar dosyası değil.") ya da 1 MB'tan büyük bir dosyayı reddeder. Zembil'in daha yeni bir sürümünden gelen bir dosya da çalışır: bu sürümün bildiği ayarlar okunur, gerisi atlanır.

## Neler taşınmaz

Bazı şeyler tek bir Mac'e aittir ve orada kalır:

- **Dil**
- **Girişte aç**
- Kayıtlı Claude hesaplarınız ve sıraları. Otomatik geçiş kuralları gibi hesap ayarlarının kendisi ise taşınır.
- **Hakkında**'daki güncelleme seçenekleri
