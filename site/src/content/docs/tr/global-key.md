---
title: Genel kısayol
description: Zembil'i her uygulamadan F1 ile açıp gizleyin ya da başka bir tuş seçin.
section: start
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/hotkey.md; preview/Sources/HotKeyKit (GlobalHotKey, HotKeyCombo, HotKeyCapture,
HotKeyLaunch, HotKeyKitStrings); preview/Sources/SettingsKit/Sections/ShortcutSection.swift; TerminalPreview/AppController+HotKey.swift.
Pictures: settings-shortcuts (how to make them: site/PICTURES.md).
-->

Zembil'in her yerde çalışan bir tuşu vardır: <kbd>F1</kbd>. Hangi uygulamada olursanız olun ona bastığınızda terminal paneli ekranın üstünden aşağı iner. Yeniden basınca panel kaybolur.

## F1'e basın

<kbd>F1</kbd>, panel gizliyse açar, açıksa gizler. Önde hangi uygulama olursa olsun çalışır.

Bu tuş için izin gerekmez: Zembil Erişilebilirlik ya da Girdi İzleme izni istemez. Başka bir uygulamada bir parola alanı açıkken de, yani macOS klavyeyi çoğu uygulamadan gizlerken de çalışmaya devam eder.

Menü çubuğu paneli, tuşu Zembil adının altında hatırlatır ("**F1** ile açılır ve gizlenir"); klasik menü de onu **Paneli aç**'tan sonra gösterir: "Paneli aç (F1)". Bkz. [Menü çubuğu](/tr/docs/menu-bar/).

> [!NOTE]
> <kbd>F1</kbd> Zembil'in tuşuyken öndeki uygulama bu tuşu almaz. Bazı uygulamalar <kbd>F1</kbd>'i Yardım için kullanır. Orada ona ihtiyacınız varsa aşağıdan başka bir tuş seçin.

## F1 parlaklığı değiştiriyor

Birçok Mac klavyesinde üst sıra parlaklığı, ses düzeyini ve benzerlerini ayarlar; F tuşları için <kbd>fn</kbd> gerekir. İkisinden birini yapabilirsiniz:

- <kbd>fn</kbd><kbd>F1</kbd> tuşlarına basın. Yeni klavyelerde <kbd>fn</kbd>, üzerinde dünya simgesi olan tuştur.
- Ya da üst sıranın F tuşu göndermesini sağlayın: Sistem Ayarları → Klavye → **Klavye Kısayolları…** → **İşlev Tuşları**'na gidin ve **F1, F2 vb. tuşları standart işlev tuşları olarak kullan**'ı açın.

Mac'iniz <kbd>fn</kbd> gerektiriyorsa Zembil'in ayarları bunu tuşun altında söyler: "Bu Mac'te fn ile birlikte basılır".

## Başka bir tuş seçin

1. Ayarları açın: panel aşağıdayken <kbd>⌘</kbd><kbd>,</kbd> ya da menü çubuğu panelindeki **Ayarlar**.
2. **Kısayol** bölümüne gidin.
3. **Paneli aç ve kapat** başlığının altındaki büyük tuşa tıklayın ("Değiştirmek için tıkla").
4. "Yeni kısayola bas" yazınca istediğiniz tuşlara basın.

Yeni tuş hemen çalışır ve saklanır.

![Ayarların Kısayol bölümü: Paneli aç ve kapat altındaki büyük F1 tuşu ve altında uygulamanın kendi kısayollarının listesi](/img/docs/tr/settings-shortcuts.webp "Ayarlar → Kısayol")

Hangi tuşları kullanabilirsiniz:

- **F1–F20** tek başına ya da <kbd>⌘</kbd>, <kbd>⌥</kbd>, <kbd>⌃</kbd> veya <kbd>⇧</kbd> ile çalışır.
- **Diğer tuşlar** <kbd>⌘</kbd>, <kbd>⌥</kbd> ya da <kbd>⌃</kbd> ister, örneğin <kbd>⌃</kbd><kbd>⌥</kbd><kbd>Space</kbd>. Bir harf ya da <kbd>Space</kbd> gibi bir tuş, tek başına ya da yalnız <kbd>⇧</kbd> ile, o tuşun her yerde yazılmasını engellerdi; bu yüzden Zembil onu kabul etmez, örneğin: "Space tek başına olmaz; ⌘, ⌥ ya da ⌃ ekle".

Zembil yeni tuşu beklerken eski tuş hiçbir şey yapmaz. Değiştirmeden vazgeçmek için <kbd>Esc</kbd>'ye basın, **Vazgeç**'e tıklayın ya da büyük tuşa yeniden tıklayın.

Başka bir tuş seçtiyseniz büyük tuşun üstündeki **F1 yap** sizi varsayılana döndürür.

macOS bir tuşu reddederse Zembil bunu tuşun altında söyler, örneğin "⌃⌥Space kaydedilemedi (hata -50). Başka bir tuş dene." ve başka bir tuş beklemeye devam eder.

**Uygulamada** başlığının altındaki liste Zembil'in diğer kısayollarını gösterir. Bunları değiştiremezsiniz; hepsi [Klavye kısayolları](/tr/docs/shortcuts/) sayfasında.

## Tuşu başka bir uygulama zaten kullanıyorsa

macOS iki uygulamanın aynı tuşu almasına izin verir. O zaman bir basış iki uygulamayı birden ya da yalnız diğerini açabilir. Bu yüzden Zembil tuşunu almadan önce başka bir uygulamanın onu tutup tutmadığına bakar.

Tutuyorsa Zembil tuşu yine de alır (böylece elinden geldiğince çalışır) ve bunu size söyler:

- **Çentikte**, 30 saniye boyunca: "F1 başka bir uygulamada kullanılıyor", yanında **F2 yap** ve **Kısayolu Değiştir…** düğmeleriyle. Karta tıklamak kısayol ayarlarını açar.
- **Ayarlar → Kısayol bölümünde**: aynı cümle tuşun altında turuncu renkte, aynı iki düğmeyle.
- **Menü çubuğu panelinde**: "F1 ile açılır ve gizlenir" yerine bir uyarı, aynı iki düğmeyle. Klasik menüde "F1 başka bir uygulamada kullanılıyor; başka bir kısayol seç…" yazar.

Düğmeler:

- **F2 yap** hemen <kbd>F2</kbd>'ye geçer ve onu saklar. Zembil bunu yalnız <kbd>F2</kbd>'yi tutan başka bir uygulama bilinmiyorken önerir.
- **Kısayolu Değiştir…** Ayarlar → Kısayol bölümünü açar ve yeni bir tuş bekler.

Tuş paylaşılırken Zembil onu menülerinde ve çentikte göstermez, çünkü söylediğini yapmayabilir. Diğer uygulama kapanınca Zembil tuşu yeniden ister. Tuş artık boştaysa uyarılar kaybolur ve tuş menülere geri gelir.

Çentik uyarıyı gösteremiyorsa (Ayarlar → **Çentik** bölümünde **Panel gizliyken durumu göster**'i kapattıysanız ya da ekranınızda çentik yoksa ve menü çubuğu kapsülü kapalıysa) panel bir sonraki inişinde bunu terminalin üstünde bir kez söyler.

> [!NOTE]
> Zembil yalnız tuşu her zamanki yoldan kısayol olarak alan uygulamaları görebilir. Klavyeyi başka yollarla izleyen bir uygulamayı göremez, klavyenizin üst sırasının parlaklığı ayarlayacak biçimde kurulu olduğunu da anlayamaz (yukarıya bakın). Tuş başka bir şeyi de açıyorsa ve Zembil bir şey söylemiyorsa Ayarlar → Kısayol bölümünden başka bir tuş seçin.

## Zembil F2 ile başladığında

Zembil ilk kez başlarken <kbd>F1</kbd>'i dener. <kbd>F1</kbd> başka bir uygulamadaysa Zembil onun yerine <kbd>F2</kbd>'yi alır, saklar ve çentikte bir kez söyler: "Kısayol F2 oldu" ve "F1 başka bir uygulamada", yanında **Kısayolu Değiştir…** ile. <kbd>F2</kbd> de alınmışsa Zembil paylaşılan <kbd>F1</kbd>'de kalır ve yalnız **Kısayolu Değiştir…**'i önerir.

Zembil'in ilk önizleme sürümleri <kbd>F2</kbd> kullanıyordu. <kbd>F1</kbd> kullanan bir sürümün ilk açılışı, tek başına <kbd>F2</kbd>'yi bir kereliğine <kbd>F1</kbd>'e taşır. Seçtiğiniz başka tuşlar olduğu gibi kalır. <kbd>F2</kbd>'yi geri istiyorsanız ayarlardan seçin: taşıma bir daha çalışmaz. O anda <kbd>F1</kbd>'i başka bir uygulama tutuyorsa Zembil <kbd>F2</kbd>'de kalır ve "Kısayol F2 olarak kaldı" der.
