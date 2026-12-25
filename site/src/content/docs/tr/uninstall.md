---
title: Kaldırma
description: Zembil'i ve isterseniz sakladığı her şeyi kaldırın.
section: help
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: preview/packaging/homebrew/zembil.rb (zap); docs/v2/accounts.md (keychain items); preview/Sources/LoginItemKit.
Checked in the code (v2-pack9): Quit in the menu bar panel's foot (⌘Q while that panel is open) and "Quit Zembil" in the classic menu;
running commands ask first ("Quitting Zembil stops what’s running.", Quit Anyway); the cask's zap removes Application Support/Zembil and
the Caches, HTTPStorages and Preferences entries of the bundle id and ~/Library/Logs/Zembil, but not the keychain items; Application Support/Zembil also
holds Session, the tabs to bring back and what they showed (RestoreKit/SessionStore.swift); keychain items use
the service and label works.halil.zembil.accounts (AccountVault.standardService, SystemKeychain); removing an account deletes its item;
Remove Account is only in the menu of a card in Settings → Claude accounts (AccountCardView; the dashboard's cards until feat/acct-settings), the accounts panel's card has Rename only (PanelListCard);
menubar.log is turned over at 64 KB into menubar.1.log (MenuBarTrace.fileLimit);
Open at login and Open Login Items… in Settings → General (LoginItemKit). The bundle id is filled in at release (@BUNDLE_ID@ in the cask),
so the page tells the reader how to read it rather than naming it.
-->

## Zembil'den çıkın

Menü çubuğundaki Zembil simgesine tıklayın ve panelin en altındaki **Çık**'ı seçin ya da o panel açıkken <kbd>⌘</kbd><kbd>Q</kbd> tuşlarına basın. Simgeye sağ tıklayıp ya da Control tuşuyla tıklayıp **Zembil’den Çık**'ı da seçebilirsiniz.

Zembil'in uygulama menüsü yoktur; bu yüzden terminal panelinde <kbd>⌘</kbd><kbd>Q</kbd> ondan çıkmaz.

Sekmelerinizde hâlâ komutlar çalışıyorsa Zembil önce sorar, çünkü çıkmak onları durdurur. **Yine de Çık**'ı ya da bitmelerini beklemek için **Vazgeç**'i seçin.

## Girişte açılmasını durdurun

**Girişte aç**'ı açtıysanız uygulamayı kaldırmadan önce Ayarlar → **Genel** bölümünden kapatın. Uygulama zaten gittiyse Sistem Ayarları → Genel → Giriş Öğeleri ve Uzantılar'ı açın ve Zembil'i orada kaldırın. Zembil'in ayarlarındaki **Giriş Öğeleri’ni aç…** aynı yeri açar.

## Uygulamayı kaldırın

Zembil'i Uygulamalar klasöründen Çöp Sepeti'ne sürükleyin.

Homebrew ile kurduysanız bunun yerine şunu çalıştırın:

```sh
brew uninstall --cask zembil
```

İki durumda da ayarlarınız, ajan panosunun dizini, kayıtlı Claude hesaplarınız ve sekmeleriniz, son çıkışınızda gösterdikleri metinle birlikte Mac'inizde kalır; böylece Zembil'i sonra yeniden kurarsanız onları yeniden bulur. Geride sekme ve metin kalmasın istiyorsanız, son kez çıkmadan önce Ayarlar → **Genel** bölümünde **Zembil açılınca sekmeleri geri getir**'i kapatın.

## Zembil'in sakladığı her şeyi kaldırın

Homebrew Zembil'in verilerini de kaldırabilir:

```sh
brew uninstall --cask --zap zembil
```

Bu, şunları Çöp Sepeti'ne taşır:

| Nerede | Ne |
|---|---|
| `~/Library/Application Support/Zembil` | Ajan panosunun dizini, kayıtlı Claude hesaplarınızın adları, e-posta adresleri, ayarları ve geçmişi (girişler değil) ve son çıkışınızda gösterdikleri metinle birlikte sekmeleriniz |
| `~/Library/Preferences/<bundle id>.plist` | Ayarlarınız |
| `~/Library/Caches/<bundle id>` ve `~/Library/HTTPStorages/<bundle id>` | İndirilmiş güncellemeler ve güncelleme denetimlerinin sakladıkları |
| `~/Library/Logs/Zembil` | Zembil'in menü çubuğu simgelerine yaptığınız tıklamaların, hata raporlarına yardım etmek için tutulan küçük bir günlüğü (en fazla iki tane 64 KB'lık dosya) |

`<bundle id>`, Zembil'in tanımlayıcısıdır. Şu komut onu gösterir (Zembil'i zaten Çöp Sepeti'ne taşıdıysanız `/Applications/Zembil.app` yerine `~/.Trash/Zembil.app` yazın):

```sh
plutil -extract CFBundleIdentifier raw /Applications/Zembil.app/Contents/Info.plist
```

Homebrew kullanmadıysanız aynı klasörleri ve dosyaları Çöp Sepeti'ne kendiniz taşıyın. Finder'da **Git → Klasöre Git…**'i seçin ve yolu yazın.

`--zap` **kayıtlı Claude girişlerinizi** dışarıda bırakır. Bunlar bir dosyada değil, giriş anahtar zincirinizdedir. Gitmelerini istiyorsanız elle kaldırın: aşağıya bakın.

## Kayıtlı Claude girişlerini kaldırın

[Claude hesaplarını](/tr/docs/claude-accounts/) kullandığınızda Zembil, kayıtlı her hesabın girişinin bir kopyasını anahtar zincirinizde tutar; hiçbirini kaybetmemek için kayıtlı hiçbir hesaba ait olmayan, bulduğu girişlerin de birer kopyasını tutar.

- **Zembil hâlâ kuruluyken:** Ayarlar → **Claude hesapları** bölümünde hesabın kartına sağ tıklayın, **Hesabı kaldır**'ı, sonra **Kaldır**'ı seçin. Anahtar zincirindeki kopyası da gider.
- **Sonrasında:** Anahtar Zinciri Erişimi'ni açın (Spotlight ile bulun), `works.halil.zembil.accounts` için arama yapın ve bulduğunuz öğeleri silin. Bu, kayıtlı hiçbir hesaba ait olmayan girişlerin kopyalarını da kaldırır.

> [!NOTE]
> Zembil'i kaldırmak Claude Code'daki oturumunuzu kapatmaz. Claude Code, en son kullandığı hesapla giriş yapmış olarak kalır.
