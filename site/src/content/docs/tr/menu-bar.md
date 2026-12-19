---
title: Menü çubuğu
description: "Menü çubuğundaki Zembil simgesi: paneli, menüsü ve hesaplar öğesi."
section: app
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/zembilpanel.md; preview/Sources/ZembilMenuKit (ZembilMenuStrings, ZembilStatusItem,
ZembilClassicMenu, ZembilMenuView.handleKey); preview/Sources/TerminalPreview (StatusMenu, AppController.perform);
preview/Sources/zembilmenu-demo/main.swift.
Pictures: menu-panel, menu-classic (how to make them: site/PICTURES.md).
-->

Zembil'in Dock'ta simgesi yoktur. Evi menü çubuğundaki yarasadır: bir tuşu hatırlamasanız bile her şeye oradan ulaşırsınız.

Simge her zaman yarasadır. Sekmelerinizin durumunu (uzun bir komut çalışıyor, bir ajan sizi bekliyor, bir derleme başarısız oldu) [çentik](/docs/notch/) gösterir; çentiği olmayan bir ekranda bunu menü çubuğunun ortasındaki küçük kapsül yapar.

## Zembil paneli

Simgeye tıklayın, ondan bir cam panel sarkar. Yukarıdan aşağıya:

- **Başlık**: Zembil'in adı ve sürümü, terminali açıp gizleyen tuş ("**F1** ile açılır ve gizlenir"). Sağdaki hoparlör Zembil'in [seslerini](/tr/docs/sounds/) kapatır ve açar. Ona tıklamak paneli kapatmaz.
- **Zembil’i aç** terminali aşağı indirir; terminal aşağıdayken düğmede **Zembil’i gizle** yazar.
- **Yeni sekme** yeni bir sekme açar ve Zembil'i gösterir. **Ayarlar** ayarlar penceresini açar. **Ajanlar** [ajan panosunu](/tr/docs/agents-dashboard/) en son seçtiğiniz sekmede açar.
- **Sekmeler**: açık her sekme, sağında "çalışıyor", "seni bekliyor", "bitti" ya da "başarısız" gibi durumuyla. Şu anki sekme kalın yazılır. Zembil'i o sekmede açmak için bir satıra tıklayın. Bir sekmenin meşgul [bölmeleri](/tr/docs/splits/) de varsa her biri sekmenin altında daha küçük kendi satırını alır. 8'den fazla satır olunca liste kaydırılır.
- **Claude hesapları**, bu özellik açıkken: etkin hesap ve kullanımı, örneğin "5 sa %64 · hafta %41". Hesaplar panelini açmak için tıklayın. Bkz. [Claude hesapları](/tr/docs/claude-accounts/).
- **En altta**: **Güncellemeleri Denetle…**, **Hakkında**, **Tur** (turu yeniden başlatır) ve **Çık**. **Hakkında**, ayarlar penceresinin Hakkında bölümünü açar.

![Menü çubuğu simgesinin altındaki Zembil paneli: Zembil’i aç, Yeni sekme, Ayarlar ve Ajanlar kutuları, durumlarıyla üç sekme, bir Claude hesabının kullanımı ve en altta Güncellemeleri Denetle…, Hakkında, Tur ve Çık](/img/docs/tr/menu-panel.webp "Zembil simgesine tıklayın.")

Bazen panelin üstü size daha fazlasını söyler:

- **Tuşla ilgili bir sorun**: "F1 ile açılır ve gizlenir" yerine turuncu bir uyarı çıkar, örneğin "F1 başka bir uygulamada kullanılıyor", yanında **F2 yap** ve **Kısayolu Değiştir…** ile. Bkz. [Genel kısayol](/tr/docs/global-key/#tuşu-başka-bir-uygulama-zaten-kullanıyorsa).
- Bekleyen **bir güncelleme** başlığın altında bir satır alır: **Yeniden Başlat** ile "Zembil 1.0.1 hazır" ya da otomatik kurulum kapalıysa **Güncellemeyi Gör** ile "Zembil 1.0.1 çıktı". Bkz. [Güncellemeler](/tr/docs/updates/).

Paneli kapatmak için simgeye yeniden tıklayın, başka bir yere tıklayın ya da <kbd>Esc</kbd>'ye basın. Terminal paneli olduğu yerde kalır: bu paneli açmak onu hiçbir zaman kendiliğinden aşağı indirmez.

## Panelde klavye

Panel açılır açılmaz klavyeyi alır; böylece onu faresiz kullanabilirsiniz:

| Tuşlar | Ne yapar |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Satırdan satıra geçer |
| <kbd>←</kbd> <kbd>→</kbd> | Üç kutu gibi bir satır boyunca ilerler |
| <kbd>⇥</kbd> ve <kbd>⇧</kbd><kbd>⇥</kbd> | Bütün öğeleri dolaşır |
| <kbd>Return</kbd> ya da <kbd>Space</kbd> | Seçer |
| <kbd>⌘</kbd><kbd>T</kbd> | Yeni sekme |
| <kbd>⌘</kbd><kbd>,</kbd> | Ayarlar |
| <kbd>⌘</kbd><kbd>Q</kbd> | Zembil'den çıkar |
| <kbd>Esc</kbd> | Paneli kapatır |

Panel kapanınca klavye bulunduğu yere geri döner. Paneli kapatmak için basılı tuttuğunuz bir tuş, örneğin <kbd>Esc</kbd>, arkadaki terminale ulaşmaz.

## Klasik menü

Aynı seçenekleri içeren sade bir menü için simgeye sağ tıklayın ya da Control tuşuyla tıklayın:

- Tuşuyla birlikte **Paneli aç** ya da **Paneli gizle**, örneğin "Paneli aç (F1)"
- **Ayarlar…**
- **Sesleri kapat** ya da **Sesleri aç**
- **Ajanları göster** (<kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd>)
- **Zembil Turu** ve **Zembil Hakkında**
- **Güncellemeleri Denetle…**
- **Zembil’den Çık**

Haberi olan sekmeler, yani çentiğin gösterdikleri, en üstte listelenir. Tuşla ilgili bir sorun ya da bekleyen bir güncelleme kendi satırını alır.

![Zembil simgesinin klasik menüsü: Paneli aç (F1), Ayarlar…, Ajanları göster, Zembil Turu, Zembil Hakkında ve Zembil’den Çık](/img/docs/tr/menu-classic.webp "Zembil simgesine sağ tıklayın.")

## Hesaplar öğesi

Claude hesaplarını açtığınızda (Ayarlar → **Claude hesapları** → **Hesap geçişi**) Zembil'in simgesinin yanında ikinci bir simge belirir. Claude Code'un şu an kullandığı Claude hesabının kullanımını gösterir; tıklamak hesaplar panelini açar. Gizlemek için aynı bölümdeki **Menü çubuğunda göster**'i kapatın; Zembil panelindeki hesaplar satırı hesaplar panelini yine açar. Onunla ilgili her şey [Claude hesapları](/tr/docs/claude-accounts/) sayfasında.
