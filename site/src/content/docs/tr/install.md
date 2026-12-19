---
title: Zembil'i kurun
description: Zembil'i GitHub'dan ya da Homebrew ile indirin ve ilk kez açın.
section: start
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/updates.md (DMG, Homebrew cask, signing and notarization); preview/packaging/homebrew/zembil.rb; preview/scripts/release.sh.
Checked in the code (v2-pack9): LSMinimumSystemVersion 26.0 and LSUIElement in preview/bundle/Info.plist; the DMG holds the app and a link to
Applications (release.sh); cask auto_updates true; first ordinary launch shows the panel and the tour's welcome (AppController+Tour);
reopening shows the panel (applicationShouldHandleReopen); one copy per user (UpdateKit/OneCopy); global key through RegisterEventHotKey
(no permission); folder and device questions come from the NS…UsageDescription texts in Info.plist.
-->

## Neye ihtiyacınız var

Apple çipli, macOS 26 ya da sonrası olan bir Mac. Zembil ücretsiz ve açık kaynaklıdır.

## Disk görüntüsünü indirin

1. `Zembil-<version>.dmg` dosyasını [GitHub Releases](https://github.com/haliloncen/zembil/releases/latest) sayfasından indirin.
2. Açın ve penceresindeki Zembil'i Applications (Uygulamalar) klasörünün üzerine sürükleyin.
3. Disk görüntüsünü çıkarın.

Zembil bir Developer ID ile imzalı ve Apple tarafından onaylanmıştır (notarized), bu yüzden diğer Mac uygulamaları gibi açılır. İlk açışınızda macOS, internetten indirilen bir uygulamayı açmak isteyip istemediğinizi sorabilir: **Aç**'ı seçin.

## Homebrew ile kurun

```sh
brew install --cask haliloncen/tap/zembil
```

Homebrew aynı disk görüntüsünü GitHub'dan indirir ve Zembil'i Uygulamalar klasörüne koyar.

> [!NOTE]
> Zembil kendini güncellediği için `brew upgrade`, `--greedy` eklemediğiniz sürece ona dokunmaz. Bkz. [Güncellemeler](/tr/docs/updates/).

## Zembil'i açın

Zembil'i Uygulamalar klasöründen ya da Spotlight ile açın. İlk seferde panel ekranın üstünden aşağı iner ve kısa bir tur başlar: [İlk açılış ve tur](/tr/docs/first-launch/).

Bundan sonra paneli açıp gizlemek için <kbd>F1</kbd> tuşuna basın. Klavyenizin üst sırası parlaklığı ve sesi ayarlıyorsa <kbd>fn</kbd><kbd>F1</kbd> tuşlarına basın ya da başka bir tuş seçin: [Genel kısayol](/tr/docs/global-key/).

Aynı anda yalnız bir Zembil çalışır. Çalışırken yeniden açarsanız panel aşağı iner.

## Zembil nerede durur

Zembil'in Dock'ta simgesi ve uygulama değiştiricide penceresi yoktur. Menü çubuğunda durur; oradaki yarasaya tıklayınca Zembil'in menü çubuğu paneli açılır. Bir de çentikte durur; çentik sekmelerinizin ne yaptığını gösterir. Bkz. [Menü çubuğu](/tr/docs/menu-bar/) ve [Çentik ve maskotlar](/tr/docs/notch/).

## İzinler

Zembil özel bir izin istemez. Genel kısayol, Erişilebilirlik ya da Girdi İzleme izni olmadan çalışır ve bir parola alanı klavyeyi tutarken de çalışmaya devam eder.

Zembil'de çalıştırdığınız bir komut Masaüstü, Belgeler ya da İndirilenler klasörünüze, çıkarılabilir ya da ağ diskine, yerel ağınıza, mikrofona, kameraya erişmek ya da başka bir uygulamayı denetlemek isterse macOS size Zembil adıyla sorar, çünkü komut Zembil'in içinde çalışır. Soru "Terminalde çalıştırdığın bir komut … erişmek istiyor" diye başlar. Her terminalde olduğu gibi verdiğiniz cevap, Zembil'de çalıştırdığınız bütün komutlar için geçerlidir.

## Girişte başlatma

Ayarlar → **Genel** bölümünde **Girişte aç**'ı açana kadar Zembil, oturum açtığınızda kendiliğinden başlamaz. Bkz. [Ayarlar](/tr/docs/settings/).
