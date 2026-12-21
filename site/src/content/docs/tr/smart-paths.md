---
title: Akıllı yollar ve bağlantılar
description: Terminalde görünen dosyaları, klasörleri ve bağlantıları ⌘ ile tıklayarak açın.
section: terminal
order: 4
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/smart.md; docs/v2/smartcard.md (the ⌘Y list); preview/Sources/SmartKit (SmartKitStrings,
SmartRouter, SmartScope, Editors); preview/Sources/SettingsKit/Sections/GeneralSection.swift (SmartLinksRow, SmartChoiceRows).
Pictures: smart-list, settings-smart-links (how to make them: site/PICTURES.md).
-->

Komutlar ve ajanlar durmadan dosya adları, klasörler ve web adresleri yazar. Zembil'de bunları bulundukları yerde, <kbd>⌘</kbd> ile açabilirsiniz. <kbd>⌘</kbd> olmadan hiçbir şey değişmez: her tıklama ve tuş eskisi gibi terminaldeki programa gider.

## Bir yola ya da bağlantıya ⌘ ile tıklayın

<kbd>⌘</kbd>'yi basılı tutup imleci bir yolun ya da web adresinin üzerine getirin. Zembil dosyanın ya da klasörün gerçekten var olduğunu denetler ve sonra onu işaretler: altı çizili bir renk tonu belirir, imleç ele dönüşür ve satırın sonundaki küçük bir çip tam yolu ve tıklamanın ne yapacağını gösterir. Yalnız yola benzeyen metin ya da orada olmayan bir dosya işaretlenmez.

<kbd>⌘</kbd>'yi bırakmadan tıklayın:

| Neye tıklıyorsunuz | Ne olur |
|---|---|
| Bir web bağlantısı (http ya da https) | Tarayıcınızda arka planda açılır; siz terminalde kalırsınız. |
| Bir resim ya da PDF | Önizleme'de açılır. |
| Bir klasör | Finder'da açılır (bunu değiştirebilirsiniz, bkz. [Klasörler](#klasörler)). |
| Başka bir dosya | Terminalin içinde, [önizleme kartında](/tr/docs/preview-card/) açılır. |
| Bir uygulama, bir program ya da `.xcodeproj` gibi bir proje paketi | Yalnız Finder'da gösterilir, asla çalıştırılmaz. |
| Başka türden bir bağlantı | Zembil önce sorar: "Bu bağlantı açılsın mı?", adresi ve onu açacak uygulamayı göstererek. |

Bir web bağlantısı, adresi sizi yanıltabilecekse de önce sorar: içinde bir kullanıcı adı ya da parola varsa, adında birbirine benzeyen harfler kullanılıyorsa ya da gördüğünüz metin açılacak siteden başka bir siteyi gösteriyorsa.

`javascript:` ya da `smb:` gibi kod çalıştırabilen bağlantılar asla açılmaz: çip "açılmadı: bu tür bağlantı kod çalıştırabilir" der.

Zembil yolları pek çok biçimde bulur: satır numarasıyla (`src/app.ts:12:3`), tırnak ya da Markdown içinde, iki satıra bölünmüş, `file://` adresleri ve bir git diff'inin `a/` ve `b/` yolları. Göreli yollar kabuğunuzun bulunduğu klasörden ve içinde çalışan programın klasöründen aranır.

## Dosyayı editörünüzde açın

<kbd>⌘</kbd>'yi bir dosyanın üzerinde basılı tutup <kbd>O</kbd>'ya basın (<kbd>⌘</kbd><kbd>O</kbd>). Dosya editörünüzde, terminalin söylediği satırda açılır.

Zembil Visual Studio Code, Cursor, Zed, Sublime Text, Nova, BBEdit, Xcode ve TextEdit'i tanır. Ayarlar → **Akıllı bağlantılar** bölümündeki **⌘O için editör** altında seçtiğinizi kullanır; o kurulu değilse bu listede kurulu olan ilkini. TextEdit dosyayı açar ama satıra gitmez.

Bir bağlantının üzerindeyken <kbd>⌘</kbd><kbd>O</kbd> her zamanki gibi terminaldeki programa gider.

## Menü: ⌘ ile sağ tık

Menüsünü açmak için <kbd>⌘</kbd>'yi basılı tutup işaretli bir yola ya da bağlantıya sağ tıklayın. Neler sunduğu, neye tıkladığınıza bağlıdır:

- **Bir dosya**: **Hızlı Bakış** (önizleme kartı), **Visual Studio Code ile 12. satırda aç** (editörünüzün adıyla; terminal bir satır söylediyse o satırla), **Finder’da göster**, **Yolu kopyala**
- **Bir klasör**: **Hızlı Bakış**, **Finder'da aç**, **Burada yeni sekme**, **Yolu kopyala**
- **Bir resim ya da PDF**: **Önizleme’de aç**, **Finder’da göster**, **Yolu kopyala**
- **Bir uygulama**: **Finder’da göster**, **Yolu kopyala**
- **Bir bağlantı**: **Tarayıcıda aç**, **Bağlantıyı kopyala**

Seçili bir metin varsa en başta **Kopyala** gelir. Seçmek için okları ve <kbd>Return</kbd>'ü, kapatmak için <kbd>Esc</kbd>'yi kullanın. <kbd>⌘</kbd> olmadan yapılan düz bir sağ tık yine terminalin her zamanki menüsünü gösterir.

## Ekrandaki her şey: ⌘Y

<kbd>⌘</kbd><kbd>Y</kbd> ekrandaki bütün dosyaları, klasörleri ve bağlantıları terminalin sağ kenarında, **Ekranda** başlığı altında listeler. Son 10 dakikada değişen dosya ve klasörler **Az önce değişen** altında en başta gelir, ardından **Diğer**, sonra **Bağlantılar**.

- <kbd>↑</kbd> ve <kbd>↓</kbd> listede gezinir.
- <kbd>Space</kbd> seçili dosyanın önizlemesini listenin yanında gösterir ya da gizler.
- <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> seçili dosyayı Finder'da gösterir.
- <kbd>Return</kbd> onun için asıl işi yapar: kod ve metin dosyaları editörünüzde, resimler ve PDF'ler Önizleme'de, bağlantılar tarayıcınızda açılır; klasörler ve diğer dosyalar Finder'da gösterilir.
- <kbd>Esc</kbd> ya da yeniden <kbd>⌘</kbd><kbd>Y</kbd> listeyi kapatır. Bir harf yazmak da kapatır ve harf programa gider.

![Terminalin sağ kenarında, ekranda bulunan dosya ve bağlantıları listeleyen Ekranda listesi](/img/docs/tr/smart-list.webp "⌘Y listesi")

## ssh üzerinden ve diğer programlarda

Zembil yolları Mac'inizde denetler; bu yüzden yolların başka bir bilgisayara ait olabileceği yerlerde dikkatlidir:

- **ssh, mosh, et, kubectl, docker, podman, orb ve limactl**: yalnız web bağlantıları işaretlenir ve çip programın adını söyler, örneğin "ssh · yalnız bağlantılar". Oradaki yollar öbür makinededir. Kabuğunuz klasörünün başka bir bilgisayarda olduğunu söylediğinde de aynısı geçerlidir.
- **tmux**: yalnız tam yollar (`/…` ve `~/…`) işaretlenir, çünkü Zembil bir tmux bölmesinin hangi klasörde olduğunu bilemez.
- **Önde başka programlar varken**, örneğin vim ya da psql: yollar, bu Mac'te bulunduklarını hatırlatmak için çipte "yerel:" ile işaretlenir.

Ağ sürücülerindeki klasörler hiçbir zaman denetlenmez; bu yüzden oradaki yollar işaretlenmez. Yavaş bir disk terminali hiçbir zaman bekletmez: Zembil çok uzun süren bir bakıştan vazgeçer.

## Üzerine gelince ipuçları

İmleç <kbd>⌘</kbd> olmadan bir yolun ya da bağlantının üzerinde biraz durunca Zembil onun altını kesik çizgiyle çizer. İlk birkaç seferde "Önizlemek için ⌘ ile tıkla · ⌘O editöründe açar" ya da "Finder'da açmak için ⌘ ile tıkla" gibi küçük bir ipucu da gösterir. Bir türün ilk beş ipucundan sonra günde en fazla bir ipucu görürsünüz; o türde ⌘ ile tıklamayı bir kez kullandığınızda ipucu durur. Başka hiçbir şey değişmez: imleç ve program eskisi gibi davranır.

Ne kadarını göreceğinizi Ayarlar → **Akıllı bağlantılar** → **Üzerine gelince** altında seçin:

- **Kapalı**: ipucu yok.
- **Yalnız alt çizgi**: kesik çizgi var, ipucu yok.
- **Alt çizgi ve ipucu** (varsayılan).

## Klasörler

Ayarlar → **Akıllı bağlantılar** → **Klasöre ⌘-tık**, bir klasöre ⌘ ile tıklamanın ne yapacağını belirler:

- **Finder'da açar** (varsayılan): klasör bir Finder penceresinde açılır. Klasörü bunun yerine önizleme kartında görmek için ona <kbd>⌥</kbd><kbd>⌘</kbd> ile tıklayın.
- **Önizleme kartını gösterir**: klasörün içeriği terminalin içinde, [önizleme kartında](/tr/docs/preview-card/) görünür.

`/tmp` gibi bir klasöre giden sembolik bağlantı da klasör sayılır.

![Ayarların Akıllı bağlantılar bölümü: Akıllı yollar ve bağlantılar açık, Üzerine gelince, Klasöre ⌘-tık ve ⌘O için editör](/img/docs/tr/settings-smart-links.webp "Ayarlar → Akıllı bağlantılar")

## Kapatın

Ayarlar → **Akıllı bağlantılar** bölümünde **Akıllı yollar ve bağlantılar**'ı kapatın. Terminal o zaman bu özellik hiç yokmuş gibi davranır: <kbd>⌘</kbd> hiçbir şeyi işaretlemez, <kbd>⌘</kbd><kbd>O</kbd> ve <kbd>⌘</kbd><kbd>Y</kbd> programa gider ve ipucu görünmez.
