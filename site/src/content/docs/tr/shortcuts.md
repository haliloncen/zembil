---
title: Klavye kısayolları
description: Zembil'in bildiği bütün tuşlar, tek bir yerde.
section: app
order: 4
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: preview/Sources/TerminalPreview/AppController.swift (handleShortcut); preview/Sources/TerminalPreview/AppController+Settings.swift; preview/Sources/SplitKit/SplitPreset.swift; docs/v2/smart.md; docs/v2/smartcard.md; docs/v2/zembilpanel.md; docs/v2/hotkey.md.
Checked against the code: handleShortcut (every panel key; digits, brackets and = by position; ⌘O and ⌘Y pass through to
SmartKit), once() (a held key does not repeat; with the settings open ⌘W only closes them), AppController+Tabs (close
rules, 4 s / 5 s second press, new tab after the current one), ChromeView.handleKey (what Esc closes, arrows in the tab
list and position menu), TabNameField (Return/Tab keep, Esc cancels), AppController+Menu (tab menu, close keys shown),
smart.md (⌘ gestures), smartcard.md (card and ⌘Y list keys), zembilpanel.md (menu bar panel keys), agents.md (dashboard
← → Home End), accounts.md (accounts panel keys). No main menu (accessory app): ⌘Q only in the menu bar panel.
-->

Zembil'in tuşları, panel aşağıdayken ve klavye ondayken çalışır. Zembil'in kullanmadığı tuşlar terminale ve içinde çalışan programa gider; bu yüzden kopyalayıp yapıştırmak için <kbd>⌘</kbd><kbd>C</kbd> ve <kbd>⌘</kbd><kbd>V</kbd> gibi alışılmış terminal tuşları beklediğiniz gibi çalışır.

Açma, kapatma, bölme ve yerleşimler, tuşları basılı tuttuğunuzda tekrarlanmaz: basılı tutulan <kbd>⌘</kbd><kbd>T</kbd> on değil, bir sekme açar.

## Her yerde

| Tuşlar | Ne yapar |
|---|---|
| <kbd>F1</kbd> | Zembil'i her uygulamadan açar ya da gizler. Bu varsayılandır; Ayarlar → **Kısayol** bölümünden değiştirebilirsiniz ([Genel kısayol](/tr/docs/global-key/)). |

## Panel

| Tuşlar | Ne yapar |
|---|---|
| <kbd>⌘</kbd><kbd>,</kbd> | Ayarlar penceresini açar ya da öne getirir |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd> | [Ajan panosunu](/tr/docs/agents-dashboard/) bölmelerinizin yanında açar ya da kapatır |
| <kbd>Esc</kbd> | Zembil'in üstte açık tuttuğunu kapatır: sabitlenmiş bir kaynak kartı, sekme listesi ya da konum menüsü. Zembil'e ait açık bir şey yoksa <kbd>Esc</kbd> terminale gider. |

## Sekmeler

| Tuşlar | Ne yapar |
|---|---|
| <kbd>⌘</kbd><kbd>T</kbd> | Şu anki sekmenin hemen sağında, bulunduğunuz bölmenin klasöründe yeni sekme |
| <kbd>⌘</kbd><kbd>W</kbd> | Bulunduğunuz bölmeyi, son bölmeyse sekmeyi kapatır. Ajan panosundaysanız panoyu kapatır |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Diğer sekmeleri kapatır |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | Sağdaki sekmeleri kapatır |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Soldaki sekmeleri kapatır |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Bütün sekmeleri kapatır |
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | 1'den 9'a kadar sekmeye gider |
| <kbd>⌃</kbd><kbd>⇥</kbd> ya da <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | Sonraki sekme |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> ya da <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | Önceki sekme |
| <kbd>↩</kbd> ya da <kbd>⇥</kbd> | Sekmeyi yeniden adlandırırken: adı saklar |
| <kbd>Esc</kbd> | Sekmeyi yeniden adlandırırken: eski adı bırakır |

Kapattığınız yerde hâlâ bir komut çalışıyorsa Zembil önce sorar ve hiçbir şeyi kapatmaz. Yine de kapatmak için birkaç saniye içinde aynı tuşlara yeniden basın. Son sekmeyi kapattığınızda panel yukarı çekilir ve bir dahaki sefere sizi yeni bir sekme bekler.

Ayarlar penceresinde <kbd>⌘</kbd><kbd>W</kbd> ya da <kbd>Esc</kbd> pencereyi kapatır, <kbd>⌘</kbd><kbd>1</kbd>–<kbd>⌘</kbd><kbd>9</kbd> bir bölüm seçer.

## Bölmeler

| Tuşlar | Ne yapar |
|---|---|
| <kbd>⌘</kbd><kbd>D</kbd> | Sağa böler |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> | Aşağı böler |
| <kbd>⌘</kbd><kbd>]</kbd> | Sonraki bölme |
| <kbd>⌘</kbd><kbd>[</kbd> | Önceki bölme |
| <kbd>⌥</kbd><kbd>⌘</kbd> ve bir ok | O yandaki bölmeye gider |
| <kbd>⌃</kbd><kbd>⌘</kbd> ve bir ok | Bulunduğunuz bölmenin kenarını taşır |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> | Bölmeyi sekmeyi dolduracak kadar büyütür ya da diğerlerini geri getirir |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> | Bütün bölmelere eşit yer verir |
| <kbd>Esc</kbd> | Bir ayırıcıyı sürüklerken: her şeyi geri alır |

## Yerleşimler

| Tuşlar | Yerleşim |
|---|---|
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>1</kbd> | 2 sütun |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>2</kbd> | 3 sütun |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>3</kbd> | 4 köşe |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>4</kbd> | 3 üstte, 3 altta |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>5</kbd> | Sol yarım, sağda 2 |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>6</kbd> | Sol yarım, sağda 3 |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>7</kbd> | Üst yarım, altta 2 |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>8</kbd> | Üst yarım, altta 3 |

Bölmeler ve yerleşimler hakkında daha fazlası: [Bölmeler ve yerleşimler](/tr/docs/splits/).

## Yollar, bağlantılar ve önizleme kartı

Bunlar Ayarlar → **Akıllı bağlantılar** bölümünde **Akıllı yollar ve bağlantılar** açıkken çalışır (varsayılan olarak açıktır). <kbd>⌘</kbd> olmadan her tıklama ve tuş her zamanki gibi programa gider. Daha fazlası: [Yollar ve bağlantılar](/tr/docs/smart-paths/) ve [Önizleme kartı](/tr/docs/preview-card/).

| Tuşlar | Ne yapar |
|---|---|
| <kbd>⌘</kbd>'yi basılı tutmak | İmlecin altındaki yolu ya da bağlantıyı işaretler |
| <kbd>⌘</kbd> ile tıklamak | Onu açar: web bağlantısını tarayıcınızda, resmi ya da PDF'i Önizleme'de, klasörü Finder'da, diğer dosyaları önizleme kartında |
| <kbd>⌘</kbd> ile sağ tıklamak | Zembil'in onun için menüsü (Hızlı Bakış, Finder’da göster, Yolu kopyala ve diğerleri) |
| <kbd>⌥</kbd><kbd>⌘</kbd> ile tıklamak | ⌘ ile tıklama klasörleri Finder'da açarken, klasörün önizleme kartı |
| <kbd>⌘</kbd><kbd>O</kbd> | İmlecin altındaki dosyayı editörünüzde, ilgili satırda açar |
| <kbd>⌘</kbd><kbd>Y</kbd> | Ekrandaki bütün yolları ve bağlantıları listeler; listeyi kapatmak için yeniden basın |

Önizleme kartında, içine tıkladıktan sonra:

| Tuşlar | Ne yapar |
|---|---|
| <kbd>Space</kbd> ya da <kbd>Esc</kbd> | Kartı kapatır (video ya da seste <kbd>Space</kbd> oynatır ve duraklatır) |
| <kbd>Space</kbd>, <kbd>←</kbd> <kbd>→</kbd>, <kbd>M</kbd> | Video ya da seste: oynatır ve duraklatır, 5 saniye sarar, sesi kapatır |
| <kbd>↑</kbd> <kbd>↓</kbd>, <kbd>Page Up</kbd> <kbd>Page Down</kbd>, <kbd>Home</kbd> <kbd>End</kbd> | Kaydırır |
| <kbd>⌘</kbd><kbd>F</kbd> | Arar |
| <kbd>⌥</kbd><kbd>Z</kbd> | Uzun satırları kaydır ya da kaydırma |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Kopyalar, tümünü seçer |
| <kbd>⌘</kbd><kbd>O</kbd> | Dosyayı editörünüzde açar |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Dosyayı Finder'da gösterir |
| <kbd>⌘</kbd><kbd>W</kbd> | Kartı kapatır (her şeyden önce) |
| <kbd>⌘</kbd><kbd>S</kbd> | Düzenlerken kaydeder |
| <kbd>⌘</kbd><kbd>Z</kbd>, <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> | Düzenlerken geri alır, yineler |
| <kbd>Esc</kbd> | Düzenlemeyi bitirir (kaydedilmemiş bir şey varsa Zembil önce sorar) |

Kartın içine tıklayana kadar kart hiçbir tuşu almaz: <kbd>Space</kbd>, <kbd>Esc</kbd> ve harfler yine programa gider. Tuşlar karta geçince <kbd>↩</kbd> ve harfler kartı kapatır ve programa iletilir.

<kbd>⌘</kbd><kbd>Y</kbd> listesinde:

| Tuşlar | Ne yapar |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Bir satır seçer |
| <kbd>Space</kbd> | O satırın önizlemesini gösterir ya da gizler |
| <kbd>↩</kbd> | Onu açar |
| <kbd>Esc</kbd> | Listeyi kapatır |

## Menüler ve paneller

| Nerede | Tuşlar |
|---|---|
| Sekme listesi (**Bütün sekmeler**; sekmelerin hepsi sığmadığında sekmelerin yanındaki sekme sayısı) | Seçmek için <kbd>↑</kbd> <kbd>↓</kbd>, oraya gitmek için <kbd>↩</kbd>, kapatmak için <kbd>Esc</kbd> |
| Konum menüsü (dişlinin solundaki düğme) | Seçmek için <kbd>←</kbd> <kbd>→</kbd>, kapatmak için <kbd>↩</kbd> ya da <kbd>Esc</kbd> |
| Ajan panosu, klavye ondayken (önce ona tıklayın) | Sekmeleri arasında <kbd>←</kbd> <kbd>→</kbd>, ilki ve sonuncusu için <kbd>Home</kbd> ve <kbd>End</kbd> |
| Zembil'in [menü çubuğu paneli](/tr/docs/menu-bar/) | Gezinmek için oklar, her şeyin arasında <kbd>⇥</kbd> ve <kbd>⇧</kbd><kbd>⇥</kbd>, seçmek için <kbd>↩</kbd> ya da <kbd>Space</kbd>, kapatmak için <kbd>Esc</kbd>; <kbd>⌘</kbd><kbd>T</kbd> yeni sekme, <kbd>⌘</kbd><kbd>,</kbd> ayarlar, <kbd>⌘</kbd><kbd>Q</kbd> Zembil'den çıkış |
| [Claude hesapları](/tr/docs/claude-accounts/) paneli | Hesaplar arasında <kbd>↑</kbd> <kbd>↓</kbd>, bir kartı açmak ya da kapatmak için <kbd>↩</kbd> ya da <kbd>Space</kbd>, <kbd>→</kbd> açar ve <kbd>←</kbd> kapatır, denetimler arasında <kbd>⇥</kbd>, geri dönmek ya da kapatmak için <kbd>Esc</kbd> |

Zembil'in uygulama menüsü yoktur. Çıkmak için menü çubuğu panelindeki **Çık**'ı kullanın (orada <kbd>⌘</kbd><kbd>Q</kbd> çalışır) ya da Zembil simgesine sağ tıkladığınızda açılan menüden **Zembil’den Çık**'ı seçin. Hâlâ çalışan komutlar varsa Zembil önce sorar.

## Fareyle

| Bunu yapın | Ne olur |
|---|---|
| Bir sekmeye çift tıklayın | Yeniden adlandırılır |
| Bir sekmeye sağ tıklayın | Sekmenin menüsü açılır, en altında hazır yerleşimlerle |
| Bir sekmeye orta tıklayın | Kapanır |
| Bölme düğmesine <kbd>⌥</kbd> ile tıklayın | Sağa değil aşağı böler |
| Bir ayırıcıya çift tıklayın | Satırını ya da sütununu eşit paylaştırır |
| Bir bölmenin tutamacına çift tıklayın | Bölmeyi büyütür |

## İngilizce dışındaki klavyeler

Sayı tuşları, köşeli parantez tuşları ve <kbd>=</kbd> yazdıkları karaktere göre değil, klavyedeki yerlerine göre çalışır; bu yüzden her düzende çalışırlar. Türkçe Q klavyede <kbd>]</kbd> ve <kbd>[</kbd>, <kbd>Ü</kbd> ve <kbd>Ğ</kbd> tuşlarıdır: <kbd>⌘</kbd><kbd>Ü</kbd> sonraki bölme, <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Ü</kbd> sonraki sekmedir.

Harfler yazdıklarına göre çalışır: <kbd>⌘</kbd><kbd>T</kbd>, sizin düzeninizde T yazan tuştur.

Ayarlar → **Kısayol** ana tuşları listeler; köşeli parantez tuşlarını ve <kbd>=</kbd>'i klavyenizde nasıl görünüyorlarsa öyle gösterir.
