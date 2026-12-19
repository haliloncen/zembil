---
title: Sesler
description: Bir ajan size ihtiyaç duyduğunda ya da uzun bir komut bittiğinde çalan kısa sesler; bunları nasıl değiştirir ya da susturursunuz.
section: look
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/sounds.md; preview/Sources/SoundKit (SoundEvent, SoundRouter, SoundCatalog);
preview/Sources/SettingsKit/Sections/SoundsPage.swift; SettingsKitStrings (Sounds); ZembilMenuKit (speaker).
Pictures: settings-sounds (how to make them: site/PICTURES.md).
-->

Zembil, bakmadığınız bir sekmede bir şey olduğunda kısa bir ses çalabilir: bir ajan size bir şey sorar, uzun bir derleme biter, bir test koşusu başarısız olur. Her ses, [çentiğin](/tr/docs/notch/) de gösterdiği bir habere aittir; böylece gözünüzü ekrandan ayırsanız bile ne zaman döneceğinizi bilirsiniz.

## Zembil ne zaman ses çalar

| Olay | Ne zaman | Ses |
|---|---|---|
| **Seni bekliyor** | Bir ajan onay ya da cevap istediğinde | Glass |
| **Ajan bitirdi** | Bir ajan turunu bitirdiğinde | Hero |
| **Uzun komut bitti** | En az çentiğin **En kısa süre**'si (varsayılan 10 saniye) kadar çalışan bir komut başarıyla bittiğinde | Bottle |
| **Hata** | Böyle uzun bir komut ya da bir ajan hatayla bittiğinde | Basso |
| **Terminal zili** | Bir program zil çaldığında ya da bildirim gönderdiğinde | Tink |
| **Hesap değişti** | [Claude hesapları](/tr/docs/claude-accounts/) kendiliğinden değiştiğinde | Purr, varsayılan olarak kapalı |

Hepsi macOS'un kendi kısa sesleridir. **Hesap değişti** yalnız Claude hesapları açıkken listelenir ve yalnız Zembil'in kendiliğinden yaptığı bir geçişte (bir sınırda ya da sıranızda daha üstteki bir hesaba dönerken) çalar, sizin yaptığınız bir geçişte asla. Bir güncelleme hazır olduğunda, çentikteki bildirimi **Ses çal** açıkken kendi sesini çalar: Submarine. Listede satırı yoktur; sesleri kapatmak onu da susturur.

## Bir an, bir ses

Zembil sesleri sakin tutar:

- **Yalnız bakmadığınız yerde.** Sekme önünüzdeyse sessiz kalır. Bakmak şu demektir: panel aşağıda ve klavye onda, sekme ekrandaki sekme ve siz geriye kaydırmış değil, en yeni satırındasınız.
- **Bir yığın için bir ses.** Yarım saniye içinde gelen haberler tek bir ses çalar, en önemlisini: **Seni bekliyor**, sonra **Hata**, **Ajan bitirdi**, **Uzun komut bitti**, **Hesap değişti** ve **Terminal zili**. Birlikte biten altı derleme tek bir ses çıkarır.
- **Tekrar yok.** Aynı sekmeden 5 saniye içinde gelen aynı haber bir kez çalar. Sesler arasında en az 1,2 saniye olur ve aynı olay en fazla 4 saniyede bir çalar. İlk ajandan kısa süre sonra ikinci bir ajan sorarsa onu da duyarsınız, ilkinden 4 saniye sonra.
- **Bir habere ait zil iki kez duyulmaz.** Birçok program bitirdiğinde ya da bir şey sorduğunda zil çalar. Aynı sekmeden gelen başka bir haberden sonraki 2 saniye içinde çalan zil, o haberin parçası sayılır. Tek başına bir zilin yaklaşık 2 saniye geç duyulmasının nedeni budur.
- **Sessiz bir başlangıç.** Zembil başladıktan sonraki ilk 8 saniyede ve yeni bir sekmenin ya da bölmenin ilk 3 saniyesinde hiçbir şey çalmaz; böylece bir kabuğun ilk istemi haber sayılmaz.

## Sesleri değiştirin

Ayarları açıp kenar çubuğunda **Sesler**'i seçin (<kbd>⌘</kbd><kbd>5</kbd>). **Çentik** bölümünde çentik resminin sağ altındaki **Sesler** kapsülü (üzerinde **Açık** ya da **Kapalı** yazar) de oraya götürür. Bölümde şunlar var:

- **Ses çal**: ana anahtar.
- **Ses düzeyi**: ne kadar yüksek, Mac'inizin kendi ses düzeyinin bir parçası olarak. Varsayılan %60'tır. Zembil Mac'inizin ses düzeyini hiçbir zaman değiştirmez. Sürgüyü bıraktığınızda yeni düzeyi bir kez duyarsınız.
- **Olaylar**: her olay için bir satır; dinlemek için bir çal düğmesi, seçili ses ve bir anahtar.
- **Baktığım sekmede de**: önünüzdeki sekme için de ses çalar. Varsayılan olarak kapalıdır.
- Sağ üstteki **Varsayılan sesler**: her olayın sesini ve anahtarını, ses düzeyini ve **Baktığım sekmede de**'yi ilk hâllerine döndürür. Ana anahtar olduğu gibi kalır.

Listeden başka bir ses seçmek için bir sese tıklayın: **Ses yok**, macOS sesleri ve **Senin seslerin**. Bir ses seçmek onu bir kez çalar ve olayı açar; **Ses yok**'u seçmek anahtarı olduğu gibi bırakır.

![Ayarlar penceresinin Sesler bölümü: Ses çal, Ses düzeyi ve sesi ve anahtarıyla her olay](/img/docs/tr/settings-sounds.webp "Ayarlar → Sesler")

## Kendi sesleriniz

Ses dosyalarını Kitaplık'ınızdaki `Sounds` klasörüne (`~/Library/Sounds`) ya da Mac'teki herkes için `/Library/Sounds` klasörüne koyun. Listelerde **Senin seslerin** altında görünürler. Zembil AIFF, WAV, CAF, MP3, M4A, SND ve AU dosyalarını okur; onları adlarıyla listeler ve kopyalamadan macOS ile çalar.

Zembil listeyi ayarları ilk açtığınızda okur. Zembil çalışırken eklediğiniz bir ses, Zembil'den çıkıp onu yeniden açtığınızda görünür.

Seçtiğiniz bir ses sonradan silinirse olay bunun yerine varsayılan sesini çalar; liste de eksik adı "Bu Mac'te yok" ile gösterir.

## Susturun

Bütün sesleri bir kerede susturmak için [menü çubuğu panelinin](/tr/docs/menu-bar/) sağ üstündeki hoparlöre tıklayın; geri getirmek için yeniden tıklayın. Klasik menüde (Zembil simgesine sağ tıklayın) aynı seçenek vardır: **Sesleri kapat**, susturulmuşken de **Sesleri aç**. İkisi de **Ses çal**'ı kapatıp açar; susturmak çalmakta olan bir sesi de durdurur. Panel açık kalır; hoparlörün değiştiğini görürsünüz.

> [!NOTE]
> macOS Odak ve Rahatsız Etme modları Zembil'in seslerini susturmaz. macOS, Zembil gibi bir uygulamanın ek izin istemeden bir Odak'ın açık olup olmadığını görmesine izin vermez. Bunun yerine menü çubuğu panelindeki hoparlörü kullanın.

Zembil seslerini Sistem Ayarları → Ses → **Çıkış** bölümünde seçili aygıttan çalar. Oradaki **Ses efektlerini şuradan çal** seçeneği bu sesler için geçerli değildir.
