---
title: Temalar ve görünüm
description: 40 temadan birini, bir yazı tipini ve sekmelerinizin nasıl adlandırılacağını seçin.
section: look
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/settings.md (Appearance); preview/Sources/SettingsKit/Model/ThemeCatalog.swift; preview/Sources/SettingsKit (Appearance section).
Pictures: settings-appearance (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): 40 themes, 28 dark and 12 light (ThemeCatalog + ThemeCatalog+More; dark = background luminance ≤ 0.4);
the closed gallery shows 8 dark and 4 light, a chosen theme from further down takes the last place of its group; default Wombat;
Palette.readable lifts colour 8 to 4:1 and the others to 3:1 (colour 0 stays); font list = installed fixed-pitch families, made once
when the settings are first opened (lazy settingsView); Size 11–20 pt (14), Line spacing 1.1–1.8 (1.4); tab titles SessionKit/TabTitle;
Background, Opacity, Corners and Text contrast are in the Panel section (PanelSection.swift): Blurred by default, Opacity 50–100 % (80 %),
Corners 14–34 pt (26), contrast warning below 7:1 (Contrast.comfortable); Reduce Transparency makes the sheet opaque (SheetView.effectiveMode).
-->

## Tema seçin

Ayarları açın (<kbd>⌘</kbd><kbd>,</kbd>, sekme şeridinin sağındaki dişli ya da Zembil menü çubuğu panelindeki **Ayarlar**) ve **Görünüm** bölümüne gidin. Her tema küçük, canlı bir terminaldir; birine tıkladığınızda bütün sekmeler onu hemen alır. Varsayılan tema Wombat'tır.

![Ayarlar → Görünüm: tema galerisi, ardından yazı tipi, boyutu, satır aralığı ve Sekme başlığı](/img/docs/tr/settings-appearance.webp "Ayarlar → Görünüm")

Galeri önce on iki tema gösterir: **Koyu** altında sekiz koyu, **Açık** altında dört açık tema. **Daha fazla tema** 40 temanın hepsini gösterir, **Daha az tema** on ikiye döner. Daha aşağıdan bir tema seçtiyseniz o tema on ikinin arasında bir yer tutar; böylece seçiminizi her zaman görürsünüz.

| | Temalar |
|---|---|
| Koyu, ilk sekiz | Wombat, Grafit, Nord, Gruvbox Dark, Tokyo Night, Catppuccin Mocha, Rosé Pine, Dracula |
| Koyu, Daha fazla tema altında | One Dark, Monokai Pro, GitHub Dark, Solarized Dark, Night Owl, Kanagawa, Everforest, Ayu Dark, Catppuccin Macchiato, Catppuccin Frappé, Rosé Pine Moon, Tokyo Night Storm, Monokai, Ayu Mirage, Material Ocean, SynthWave ’84, Cobalt2, Snazzy, Nightfox, Vesper |
| Açık, ilk dört | Gün, Kâğıt, Gruvbox Light, Buz |
| Açık, Daha fazla tema altında | Catppuccin Latte, GitHub Light, One Light, Solarized Light, Rosé Pine Dawn, Tokyo Night Day, Ayu Light, Everforest Light |

Grafit, Gün, Kâğıt ve Buz Zembil'in kendi temalarıdır. Diğerleri, yapımcılarının verdiği adları taşır.

## Açık ve koyu

Tema, terminalin renklerinden fazlasını belirler. Açık bir temayla bütün panel açık renge döner: sekme şeridi, sekme menüleri, ajan panosu ve önizleme kartı. Denetimlerin vurgu rengi temanın kendi mavisidir, yani o da temayla birlikte değişir. Zembil menü çubuğu paneli istisnadır: menü çubuğu gibi macOS'un kendi açık ya da koyu görünümünü izler. Ayarlar penceresi de öyle: macOS nasıl ayarlıysa açık ya da koyudur; temadan yalnız denetimlerinin vurgu rengini alır.

Programlar yan notları çoğu zaman bazı temaların neredeyse görünmez kıldığı soluk bir renkle yazar. Zembil bu renkleri okuyabileceğiniz kadar açar, temanın geri kalanını yapımcısının çizdiği gibi bırakır.

## Yazı tipi

**Yazı** altında yazı tipleri, her biri kendi harfleriyle yazılmış olarak bir cam merceğin altından geçer. Onları sürükleyin, kaydırın, ok tuşlarını kullanın ya da bir karta tıklayın; mercekte duran yazı tipi kullandığınız yazı tipidir. Liste, Mac'inizde kurulu eş aralıklı (monospaced) yazı tiplerini içerir. Zembil listeyi ayarları ilk açışınızda okur; bu yüzden sonradan kurduğunuz bir yazı tipi, Zembil'den çıkıp onu yeniden açtığınızda görünür.

| Sürgü | Aralık | Varsayılan |
|---|---|---|
| **Punto** | 11 ile 20 pt arası | 14 pt |
| **Satır aralığı** | Yazı boyutunun 1,1 ile 1,8 katı | 1,4 |

Bir sürgüyü sürükleyin ya da sayısına tıklayıp bir değer yazın. Varsayılana dönmek için sürgüye çift tıklayın.

## Sekme başlığı

**Sekme başlığı** altında, bir sekmeye kendiniz ad vermediğinizde ona ne deneceğini seçersiniz. Başlığın sağındaki örnek, seçiminizi içinde `claude` çalışan bir sekmede gösterir.

| Seçenek | Sekme şunu gösterir |
|---|---|
| **Otomatik** (varsayılan) | Ajan çalışıyorsa oturumunun konusunu, başka bir şey çalışıyorsa onu, kendi başlığıyla ya da komutuyla; hiçbir şey çalışmıyorsa klasörü |
| **Klasör** | Klasörün adını |
| **Yol** | Klasörün yolunu; yer azsa soldan kısaltılmış olarak |
| **Program** | Komutu ve klasörü, örneğin `pnpm dev · web`; hiçbir şey çalışmıyorsa yalnız klasörü |

İki sekme aynı başlığı alacaksa Zembil onları ayırmak için klasör yolunun bir kısmını ekler. Bir sekmeye sizin verdiğiniz ad her zaman önce gelir: [Sekmeyi yeniden adlandırın](/tr/docs/tabs/#sekmeyi-yeniden-adlandırın).

## Arka plan ve opaklık

Masaüstünüzün panelden ne kadar görüneceği **Görünüm**'de değil, Ayarlar → **Panel** bölümünde ayarlanır: **Arka plan** (**Cam**, **Bulanık** ya da **Opak**) ve **Opaklık**, altlarında da **Metin kontrastı**. Bkz. [Arka plan ve opaklık](/tr/docs/panel/#arka-plan-ve-opaklık).

Koyu bir masaüstünün üstünde açık bir tema ya da tersi, panel çok şey gösterdiğinde metni okumayı zorlaştırabilir. O zaman **Metin kontrastı** sizi uyarır.

> [!TIP]
> Sistem Ayarları → Erişilebilirlik → Ekran bölümünde Saydamlığı Azalt'ı açarsanız orada ne seçerseniz seçin panel opak olur.
