---
title: Güncellemeler
description: Zembil güncellemeleri nasıl denetler, nasıl kurar ve elle nasıl denetlersiniz.
section: app
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/updates.md; docs/v2/about.md; preview/Sources/UpdateKit; preview/Sources/AboutKit.
Pictures: menu-update, about-updates (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): Sparkle 2 with SUEnableAutomaticChecks, a one-day interval and SUAutomaticallyUpdate on (bundle.sh writes them),
so no first-run question; feed https://zembil.halil.works/appcast.xml, archives on GitHub Releases, EdDSA-signed; a scheduled find or a
finished download is a notice on the island (UpdateCoordinator.noticeSeconds = 60), never a window; "Check for Updates…" uses Sparkle's
own window; the menu bar panel row, the classic menu item "Restart to Install Zembil 1.0.1", About's "Restart Now"; restart and quit ask
first when commands run (AppController+Updates.confirmStoppingCommands); "Download and install automatically" is Sparkle's own setting,
so the settings file and its transfer do not carry it; agent and test runs get no updater at all.
-->

## Otomatik güncellemeler

Zembil günde bir kez yeni bir sürüm olup olmadığına bakar. Varsa arka planda indirir ve Zembil'den bir sonraki çıkışınızda kurar. Sizin bir şey yapmanız gerekmez; Zembil denetleyip denetleyemeyeceğini de sormaz.

Her güncelleme imzalıdır. Zembil hiçbir şeyi açmadan önce imzayı denetler ve uyuşmayan bir güncellemeyi reddeder. Sürüm listesi `zembil.halil.works` adresinden, güncellemenin kendisi projenin GitHub sürümlerinden gelir.

## Bir güncelleme hazır olduğunda

Bir güncelleme indiğinde çentik bunu bir dakika boyunca söyler: **Zembil 1.0.1 hazır** ve "Zembil’den çıkınca kurulur.", yanında iki düğmeyle: Sesler açıkken bildirim kendi sesini çalar: Submarine (bkz. [Sesler](/docs/sounds/)).

- **Yeniden Başlat** Zembil'den çıkar, güncellemeyi kurar ve Zembil'i yeniden açar.
- **Sürüm Notları** sürümün GitHub'daki sayfasını açar; böylece neyin değiştiğini görebilirsiniz.

Zembil Hakkında'yı açmak için bildirimin kendisine tıklayın. O anda panel aşağıdaysa bildirim, siz paneli kaldırana kadar bekler. Ayarlar penceresinin **Hakkında** bölümünde açılır.

Hemen yeniden başlatmanız gerekmez. Siz çıkana kadar güncelleme üç yerde bekler:

- Zembil menü çubuğu panelinde, **Yeniden Başlat** düğmeli bir satır olarak.
- Menü çubuğu simgesine sağ tıkladığınızda ya da Control tuşuyla tıkladığınızda açılan klasik menüde, **Zembil 1.0.1 Kurulumu için Yeniden Başlat** olarak.
- Zembil Hakkında'da, **Yeniden Başlat** ve "Zembil 1.0.1 çıkışta kurulacak" ile.

![Zembil 1.0.1 hazır satırı ve Yeniden Başlat düğmesiyle Zembil menü çubuğu paneli](/img/docs/tr/menu-update.webp "Bir güncelleme menü çubuğu panelinde bekliyor.")

**Yeniden Başlat**'ı seçtiğinizde sekmelerinizde hâlâ komutlar çalışıyorsa Zembil önce sorar: "2 komut hâlâ çalışıyor. Güncellemeyi kurmak için yeniden başlatmak onları durdurur." **Yine de Yeniden Başlat**'ı ya da bitmelerini beklemek için **Vazgeç**'i seçin.

Yeni sürüm ilk kez başladığında çentik, yeni sürüm numarasıyla birlikte **Zembil güncellendi** der.

## Elle denetleyin

**Güncellemeleri Denetle…**'yi seçin. Üç yerde bulunur:

- Zembil menü çubuğu panelinin en altında;
- menü çubuğu simgesinin klasik menüsünde;
- Zembil Hakkında'da, sürüm numarasının altında.

Elle denetleme, birçok Mac uygulamasının paylaştığı standart güncelleme penceresini kullanır: Zembil'in güncel olduğunu söyler ya da yeni sürümü ve notlarını gösterip kurmayı önerir. Bir güncelleme zaten çıkmanızı beklerken menü çubuğu paneli bu öğeyi göstermez: yerini **Yeniden Başlat** düğmeli satır alır.

Zembil Hakkında, Zembil'in en son ne zaman denetlediğini ("3 dk. önce denetlendi") ya da şu anda denetlediğini de söyler. Hakkında'yı menü çubuğu panelinin en altından, klasik menüdeki **Zembil Hakkında**'dan ya da ayarlar penceresinin kenar çubuğundaki **Hakkında**'dan açın.

![Zembil Hakkında: sürüm, son denetimin zamanıyla Güncellemeleri Denetle… ve Otomatik indir ve kur anahtarı](/img/docs/tr/about-updates.webp "Zembil Hakkında")

## Güncellemeleri kendiniz kurun

Ne zaman kuracağınızı kendiniz seçmek isterseniz Zembil Hakkında'da **Otomatik indir ve kur**'u kapatın. Zembil yine günde bir kez bakar, ama kendiliğinden hiçbir şey indirmez. Bir sürüm bulduğunda çentik **Zembil 1.0.1 çıktı** ve "Dilediğin zaman kur." der:

- **Güncellemeyi Gör**, sürüm notları ve kurma düğmesiyle güncelleme penceresini açar.
- **Sonra** bildirimi kaldırır. Hazır olduğunuzda kullanmanız için Zembil menü çubuğu paneli **Güncellemeyi Gör** düğmeli bir **Zembil 1.0.1 çıktı** satırını, klasik menü de aynı adlı bir öğeyi tutar.

Bu anahtar Zembil'in ayarlarına değil güncelleme sistemine aittir; bu yüzden ayarlar kenar çubuğunun altındaki **Dışa aktar**'ın kaydettiği dosya onu taşımaz.

## Homebrew

Zembil'i Homebrew ile kurduysanız yine burada anlatıldığı gibi kendini günceller. `brew upgrade`'in ona dokunmamasının nedeni budur; `brew upgrade --greedy` onu Homebrew üzerinden de günceller. İki yol da aynı imzalı uygulamayı kurar.
