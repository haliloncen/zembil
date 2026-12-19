---
title: İlk açılış ve tur
description: Zembil'i ilk kez açtığınızda ne olur ve kısa tur size neleri gösterir.
section: start
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tour.md; preview/Sources/TourKit; preview/Sources/tour-demo/main.swift.
Pictures: tour-first (how to make them: site/PICTURES.md).
Checked against the code: TourStrings.swift (every label), TourGuide.Timing (1 s settle, 3 s / 6 s idle, 8 s aside doubling
to 60 s, 3 h Later), TourTask.isOffered (the island task only with a notch or the capsule), AppController+Tour.swift
(bottom right, bottom left beside the settings, 14 pt inset), TourDirector.launch(atLogin:), StatusMenu (Zembil Tour),
ZembilMenuStrings.tour and SettingsKitStrings.tour ("Tour"). main.swift: accessory app, no Dock icon.
-->

## Zembil'i ilk kez açtığınızda

Zembil menü çubuğunda yaşar. Dock'ta simgesi ve sıradan bir penceresi yoktur: terminal, ekranın üstünden aşağı inen bir paneldir.

İlk açışınızda panel bir kereliğine kendiliğinden aşağı iner ve sağ alt köşesinde küçük bir cam not belirir: **Zembil’e hoş geldin**. Bu not, turun başlangıcıdır.

![Panelin sağ alt köşesinde turun ilk notu: Zembil’e hoş geldin, paneli gizlemek için F1'e bas; solunda asılı duran yarasa ve bir sıra nokta](/img/docs/tr/tour-first.webp "Tur, Zembil'i açıp gizleyen tuşla başlar.")

Bundan sonra Zembil size karışmaz. Oturum açılırken başladığında panel aşağı inmez ve not çıkmaz; tur, paneli kendiniz açana kadar bekler. Zembil'in Mac'inizle birlikte başlamasını istiyorsanız Ayarlar → **Genel** bölümünde **Girişte aç**'ı açın.

> [!TIP]
> <kbd>F1</kbd> paneli açar ve gizler. Zembil ilk kez başlarken F1'i başka bir uygulama kullanıyorsa Zembil onun yerine <kbd>F2</kbd>'yi alır ve bunu size söyler. Tuşu değiştirmek için bkz. [Genel kısayol](/tr/docs/global-key/).

## Tur

Tur, yaptırarak öğretir. Her not sizden küçük bir şey ister ve bu, nota tıkladığınızda değil, uygulamada gerçekten yaptığınızda işaretlenir. Ardından kısa bir "Güzel." ya da "Harika." gelir; hazır olduğunuzda sıradaki not çıkar. Bir sıra nokta ne kadar ilerlediğinizi gösterir.

| Not | Ne yapmalı |
|---|---|
| **Gizle ve geri getir** (ilk seferde **Zembil’e hoş geldin**) | Paneli gizlemek için genel kısayola (<kbd>F1</kbd>) basın, sonra yeniden basın. |
| **Yeni sekme aç** | <kbd>⌘</kbd><kbd>T</kbd> tuşlarına basın ya da sekmelerin yanındaki **+** düğmesine tıklayın. |
| **Sekmeyi taşı** | Bir sekmeyi sıra boyunca sola ya da sağa sürükleyin. |
| **Görünümü böl** | Bir sekmeyi terminalin sağ kenarına sürükleyin ya da <kbd>⌘</kbd><kbd>D</kbd> tuşlarına basın. |
| **Yer aç** | İki bölme arasındaki çizgiyi ya da panelin alt kenarını sürükleyin. |
| **Sekmeye ad ver** | Bir sekmeye çift tıklayın ve bir ad yazın. |
| **Sekme ne harcıyor?** | İmleci bir sekmedeki küçük göstergenin üzerinde bekletin. |
| **Çentik göz kulak olur** | Paneli gizleyin, sonra çentikteki adaya tıklayın. |
| **Ayarları aç** | <kbd>⌘</kbd><kbd>,</kbd> tuşlarına basın ya da dişli simgesine tıklayın. |
| **Bir tema seç** | Ayarlarda herhangi bir tema seçin. |
| **Ötekilerle tanış** | Başka bir maskot seçin ya da maskotu daha hareketli yapın. |

Çentikli bir Mac'te toplam on bir görev vardır. Ekranlarınızın hiçbirinde çentik yoksa ada görevinin adı **Menü çubuğu göz kulak olur** olur ve sizden menü çubuğunun ortasındaki kapsüle tıklamanızı ister. Bu kapsülü kapattıysanız görev atlanır. Ada hakkında daha fazlası: [Çentik ve maskotlar](/tr/docs/notch/).

Bir görevi notu gelmeden yaparsanız tur onu sessizce işaretler ve atlar. Her şey bitince son not **Hazırsın** der; **Kapat**'a tıklayın ya da çalışmaya devam edin.

## Tur asla yolunuza çıkmaz

- Not klavyeyi hiçbir zaman almaz ve yazdığınızın üstünü örtmez.
- Bir kabuğa yazmaya başladığınız ya da bir komut başladığı anda çekilir; bir komut çalışırken not gelmez. Kısa bir sessizlikten sonra geri gelir: ilk seferde yaklaşık 8 saniye, her çekilişte biraz daha uzun, en fazla bir dakika.
- Ayarlar kendi penceresinde açıldığı için not yerinde, panelin sağ altında kalır.
- Notlar yalnız panel aşağıdayken görünür. İlerlemeniz saklanır; Zembil'den çıksanız bile tur kaldığı yerden devam eder.

## Sonra ve Bir daha gösterme

Sonuncusu dışında her notta iki düğme vardır:

- **Sonra** turu üç saatliğine ya da Zembil yeniden başlayana kadar gizler.
- **Bir daha gösterme** turu tamamen bitirir. Yine de kendiniz geri getirebilirsiniz (aşağıda).

## Turu yeniden alın

Şunlardan herhangi biri sıradaki notu hemen getirir:

- Ayarlar kenar çubuğunun altındaki **Tur**.
- Zembil'in menü çubuğu panelinin alt kısmındaki **Tur** (menü çubuğundaki Zembil simgesine tıklayın).
- Zembil simgesine sağ tıkladığınızda ya da Control tuşuyla tıkladığınızda açılan menüdeki **Zembil Turu**.

Bütün görevleri bitirdiyseniz tur baştan başlar.
