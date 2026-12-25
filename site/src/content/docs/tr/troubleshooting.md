---
title: Sorun giderme ve SSS
description: Bir şey beklediğiniz gibi çalışmadığında cevaplar.
section: help
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/hotkey.md; docs/v2/updates.md; docs/v2/agents.md; docs/v2/accounts.md; docs/v2/settings.md (login item); site: src/i18n/messages/en.json (faq).
-->

## F1 hiçbir şey yapmıyor

- **Klavyenizin üst sırası parlaklığı ve sesi ayarlıyor.** Birçok Mac'te öyledir. <kbd>fn</kbd><kbd>F1</kbd> tuşlarına basın ya da Sistem Ayarları → Klavye → Klavye Kısayolları… → İşlev Tuşları bölümünde **F1, F2 vb. tuşları standart işlev tuşları olarak kullan**'ı açın. Mac'iniz <kbd>fn</kbd> gerektiriyorsa Ayarlar → **Kısayol** bunu tuşun altında söyler: "Bu Mac'te fn ile birlikte basılır".
- **Zembil F2 kullanıyor.** Zembil'i ilk açtığınızda F1'i başka bir uygulama tutuyorsa Zembil onun yerine F2'yi aldı ve bunu söyledi: "Kısayol F2 oldu". <kbd>F2</kbd>'ye basın ya da Ayarlar → **Kısayol** bölümünden başka bir tuş seçin.
- **F1'i başka bir uygulama da kullanıyor.** Zembil o zaman çentikte, menü çubuğu panelinde ve Ayarlar → **Kısayol** bölümünde "F1 başka bir uygulamada kullanılıyor" der. F1 iki uygulamayı birden açabilir. **F2 yap**'a (F2 de alınmış değilse önerilir) ya da kendi tuşunuza basmak için **Kısayolu Değiştir…**'e tıklayın.
- **Sistem tuşu reddetti.** Zembil bir hata numarasıyla "F1 kaydedilemedi" der. Ayarlar → **Kısayol** bölümünden başka bir tuş seçin.
- **Zembil çalışmıyor.** Menü çubuğunda öğesini arayın. Orada değilse Zembil'i Uygulamalar klasöründen açın.

Bazı uygulamalar tuşları başka hiçbir uygulamanın göremeyeceği yollarla yakalar. F1 hâlâ hiçbir şey yapmıyorsa başka bir tuş seçin. Daha fazlası: [Genel kısayol](/tr/docs/global-key/).

## Panel yanlış ekrana iniyor

Panel, imlecin bulunduğu ekrana iner. Paneli gizleyin, imleci istediğiniz ekrana götürün ve yeniden <kbd>F1</kbd>'e basın.

## Başka bir yere tıklayınca panel kaybolmuyor

Bu bilerek böyle: panel siz gizleyene kadar aşağıda kalır; böylece başka bir uygulamada çalışırken bir komutu izleyebilirsiniz. Yeniden <kbd>F1</kbd>'e basın ya da menü çubuğu panelinde **Zembil’i gizle**'ye tıklayın. Panelin kendiliğinden kenara çekilmesini isterseniz bkz. [Açın ve gizleyin](/tr/docs/panel/#açın-ve-gizleyin).

Panel, son sekmesini kapattığınızda da kaybolur. Bir sonraki inişinde sizi yeni bir sekme bekler.

## Masaüstümün üzerinde metni okumak zor

Ayarlar → **Panel** bölümünü açın. **Opaklık**'ı artırın ya da **Arka plan**'ı **Opak** yapın. Altlarındaki **Metin kontrastı**, metnin ne kadar okunaklı olduğunu gösterir; 7:1'in altında bir uyarı işareti çıkar. Bkz. [Panel](/tr/docs/panel/).

## Çentik hiçbir şey göstermiyor

- **Panel aşağıda.** Ada, sekmelerinizin ne yaptığını panel gizliyken gösterir. Panel aşağıdayken bunu sekmeler gösterir.
- **Durum kapalı.** Ayarlar → **Çentik** bölümünde **Panel gizliyken durumu göster**'i açın.
- **Komut kısaydı.** **En kısa süre**'den (başta 10 saniye) kısa komutlar çentiğe hiç ulaşmaz. Ayarlar → **Çentik** bölümünden 0'a kadar düşürün.
- **Kartlar kapalı.** **Açık kalma** **Kapalı**'dayken hiçbir kart kendiliğinden açılmaz: sonuç bir anlığına çentiğin yanında birkaç sözcükle görünür. Daha fazlasını görmek için imleci adanın üzerine getirin.
- **Ekranınızda çentik yok.** **Çentiksiz ekranda menü çubuğunda göster** açıkken Zembil bunun yerine menü çubuğunda küçük bir kapsül gösterir.

Daha fazlası: [Çentik ve maskotlar](/tr/docs/notch/).

## Bir ajan tanınmıyor

Zembil, [Claude Code ve diğer ajanlar](/tr/docs/ai-agents/) sayfasında listelenen ajanları tanır. Onları yazdığınız komuttan, sekmede çalışan programdan ve ajanın belirlediği pencere başlığından tanır. Bazı şeyler bir ajanı gizler:

- **Onu sizin bir betiğiniz başlatıyor.** Zembil ajanı değil betiği görür. Yine de ajanın belirlediği pencere başlığından, Claude Code'u da kendi bildirimlerinden anlayabilir.
- **tmux ya da screen içinde ya da ssh üzerinden başka bir bilgisayarda çalışıyor.** Zembil sekmede tmux, screen ya da ssh görür; bu yüzden ajan tanınmayabilir.
- **Listede yok.** Zembil yine de komutunun ne zaman başladığını, ne kadar çalıştığını ve nasıl bittiğini gösterir.

Sekme ajanı gösteriyor ama hiçbir zaman **bekliyor** durumuna geçmiyorsa: bazı ajanlar yalnız terminal zilini çalarak ya da kendi ekranlarının içinde sorar ve Zembil bu soruları okuyamaz.

## Panodaki sayılar yanlış görünüyor

Zembil'in [ajan panosundaki](/tr/docs/agents-dashboard/) token toplamı genellikle Claude Code'un `/usage` komutundaki Stats'tan farklıdır. İkisi de farklı şeyler hakkında haklıdır:

- **Claude Code bir cevabı birden çok kez sayar.** Dosyaları bir cevabın her parçası (biraz metin, bir araç çağrısı) için bir satır tutar ve her satır cevabın sayılarını tekrarlar. Stats'ı her satırı toplar: bizim ölçümlerimizde gerçek cevapların yaklaşık 2,3 katı. Zembil her cevabı bir kez sayar.
- **Claude Code workflow ajanlarını dışarıda bırakır.** Zembil workflow'ların başlattığı ajanları da sayar.
- **Claude Code eski kayıtları, siz değiştirmediyseniz 30 gün sonra siler, ama Stats'ı toplamlarını saklar.** Zembil Mac'inizdeki dosyalarda bulduğunu sayar. Claude Code'un sonradan sildiği dosyaların sayılarını saklar, ama Zembil onları ilk kez okumadan önce silinen günler **Tüm zamanlar**'da yer almaz.

Bilmeniz gereken iki şey daha:

- Maliyet, API liste fiyatlarıyla yapılmış bir tahmindir. Abonelikler hesaba katılmaz.
- Cursor diskte token sayısı tutmaz; bu yüzden Zembil yalnız oturumlarını ve etkin süresini gösterir.

## Zembil girişte açılmıyor

- Ayarlar → **Genel** bölümünde **Girişte aç**'ın açık olduğunu denetleyin.
- **Sistem Ayarları’nda onayını bekliyor.** yazıyorsa **Giriş Öğeleri’ni aç…**'a tıklayın ve orada Zembil'e izin verin.
- Oturum açılırken Zembil sessizce başlar: panel inmez, menü çubuğunda yalnız öğesi görünür. Paneli indirmek için <kbd>F1</kbd>'e basın.
- macOS, anahtarı açtığınız Zembil kopyasını açar. Şimdi başka bir kopya kullanıyorsanız anahtarı o kopyada kapatıp yeniden açın.

Daha fazlası: [Ayarlar](/tr/docs/settings/).

## Güncelleme kurulmuyor

Zembil günde bir kez yeni bir sürüme bakar, onu arka planda indirir ve Zembil'den çıktığınızda kurar. Yani güncelleme siz çıkana kadar bekler:

- Çentik "Zembil 1.0.1 hazır" der (yeni sürümün numarasıyla). Hemen kurmak için **Yeniden Başlat**'a tıklayın. Çalışan komutlar varsa Zembil önce sorar, çünkü yeniden başlatmak onları durdurur.
- Panel aşağıdayken ada gizlidir; bildirim, siz paneli gizlediğinizde gelir. Zembil'in menü çubuğu paneli de güncellemeyi **Yeniden Başlat** ile gösterir.
- **Otomatik indir ve kur** kapalıysa (**Hakkında**'da), çentik **Güncellemeyi Gör** ve **Sonra** ile "Zembil 1.0.1 çıktı" der.

Elle denetlemek için Zembil'in menü çubuğu panelinde ya da **Hakkında**'da **Güncellemeleri Denetle…**'ye tıklayın.

Zembil'i Homebrew ile kurduysanız yine kendini günceller. `brew upgrade` ona dokunmaz. Daha fazlası: [Güncellemeler](/tr/docs/updates/).

## Zembil ücretsiz mi?

Evet. Zembil, Apache 2.0 lisansıyla açık kaynaklıdır. Zembil adı, simgesi ve maskotları bu lisansa dahil değildir.

## Neden Mac App Store'da değil?

Bir terminalin gerçek kabuğunuzu başlatması gerekir ve App Store'un korumalı alanı (sandbox) buna izin vermez. Zembil bunun yerine GitHub'dan gelir; bir Developer ID ile imzalı ve Apple tarafından onaylanmıştır (notarized), bu yüzden diğer Mac uygulamaları gibi açılır.
