---
title: Claude hesapları
description: Birden çok Claude hesabı tutun, aralarında geçin ve her sınırdan ne kadar kaldığını görün.
section: agents
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/accounts.md; preview/Sources/AccountKit; preview/Sources/AccountViewKit; preview/Sources/accounts-demo/main.swift.
Pictures: settings-accounts, accounts-list, accounts-history, accounts-menubar (how to make them: site/PICTURES.md).
Note on accounts-settings (feat/acct-settings, 2026-12-19): the account cards moved from the agents dashboard's Claude Code tab to the
settings window's Claude accounts section, right under Account switching; the agents dashboard shows no accounts any more. The old
`accounts-demo cards` picture (accounts-settings) matched no place in the app and is gone; settings-accounts (`settings-demo
--window-pictures`, <code>-dark-7-accounts) shows the section at the window's first size with the cards on top.
Checked against the code: SettingsModel (claudeAccounts off, accountsMenuBar on), AccountSettings (autoSwitch off, readEvery
180 s, choices 180/300/600/900), AutoSwitchRules (90 / 95 in 50-99, gain 10 in 0-30, pause 5 min in 0-30 min, readings 20 min
in 5-60 min, priority, return on), Account.inRotation (on), AccountViewKitStrings (every label), AccountMenu (rows, Auto-switch,
Show accounts…, Rules and order…), AppController+Accounts (Show accounts… and a click on the notch's accounts notice open Settings → Claude accounts),
AccountsSectionView .settingsWindow (Change order… from two accounts, opens the accounts panel), PanelListCard (right-click Rename,
empty name = default), AccountCardView (the settings window's cards: double-click rename, right-click Rename and Remove Account),
accounts.md (switch transaction, immediate even during a turn, sign-in in a scratch folder, claude-swap, accounts.json),
How long a login lasts: AccountViewKit/LoginLine.swift, AccountsLink.islandNotice, AccountMenu.rows; AccountKit Account.loginTime (soon = 3 days), AutoSwitchPolicy, AccountService (sayLoginEnds, finishSignIn);
the 30 days and "using Claude Code does not extend it": code.claude.com/docs/en/authentication and accounts.md, "The end of a login".
-->

Zembil birden çok Claude hesabının girişini tutabilir ve Claude Code'u bunlar arasında, elle ya da bir kullanım sınırına gelmeden kendiliğinden geçirebilir. Her hesabın 5 saatlik ve haftalık sınırının ne kadarının kullanıldığını menü çubuğunda, çentikte ve ayarlar penceresinde gösterir.

## Açın

Varsayılan olarak kapalıdır; kapalıyken Zembil bunun için hiçbir girişi, hiçbir Claude dosyasını okumaz ve ağa hiçbir şey sormaz.

Ayarlar'ı (<kbd>⌘</kbd><kbd>,</kbd>) açıp **Claude hesapları** bölümünde **Hesap geçişi**'ni açın. Daha aşağıda, hesap kartlarından sonra gelen **Menü çubuğunda göster** anahtarı (varsayılan olarak açık) hesaplara menü çubuğunda kendi öğesini verir.

Açıldıktan sonra hesaplar üç yerde görünür:

- **Menü çubuğu öğesi**: hesaplar paneli için ona tıklayın.
- **Ayarlar penceresi**: Ayarlar → **Claude hesapları** bölümünde, **Hesap geçişi**'nin hemen altında her hesap için bir kart, altlarında da **Şu anki girişi kaydet** ve **Başka bir hesapla giriş yap**. **Menü çubuğunda göster** ve **Otomatik geçiş** kartı kartlardan sonra gelir; onlar için aşağı kaydırın. Çentiğin menüsündeki **Hesapları göster…** bu bölümü açar.
- **Çentik**: imleci adanın üzerinde bekletin; etkin hesap listenin en altındadır. Bütün hesapları, **Otomatik geçiş**, **Hesapları göster…** ve **Kurallar ve sıra…** seçeneklerini içeren bir menü için o satıra tıklayın.

![Ayarlar penceresinin Claude hesapları bölümü: Hesap geçişi, üç hesabın her biri için planını, 5 saatlik ve haftalık kullanımını ve Otomatik geçişe dahil anahtarını gösteren bir kart, ardından Şu anki girişi kaydet, Başka bir hesapla giriş yap, Sırayı değiştir… ve Menü çubuğunda göster](/img/docs/en/settings-accounts.webp "Ayarlar → Claude hesapları")

## Hesap ekleyin

- **Şu anki girişi kaydet**, Claude Code'un şu anda giriş yapmış olduğu hesabı saklar.
- **Başka bir hesapla giriş yap**, Claude Code'un girişini ayrı, geçici bir klasörde çalıştıran yeni bir sekme açar; böylece şu anki girişinize dokunulmaz. Zembil tarayıcının kendiliğinden açılmasını engeller: sekmenin yazdığı bağlantıyı, istediğiniz hesabın açık olduğu tarayıcıda açın. Giriş bitince Zembil yeni hesabı kaydeder ve geçici kopyayı siler.

Claude Code, kaydetmediğiniz bir hesapla giriş yapmışsa panel bunu söyler ve **Kaydet**'i önerir.

Yalnız Claude girişleri arasında geçilebilir. Claude Code bir API anahtarı kullanıyorsa Zembil bunu size söyler ve ona dokunmaz.

## Geçin

Bir hesabın kartındaki **Geç**'e tıklayın (panelde önce kartı açın) ya da hesabı çentiğin menüsünden seçin. O andan itibaren Claude Code o hesabı kullanır.

![Hesaplar paneli: en üstte kullanımıyla etkin hesap, ardından öncelik sırasıyla dört hesap; ilki ayrıntılarıyla açık](/img/docs/tr/accounts-list.webp "Hesaplar paneli")

Geçiş, elle de olsa otomatik de olsa hemen yapılır; Claude cevap verirken bile. Claude Code yeni hesabı yaklaşık 30 saniye içinde alır ve kaldığı yerden devam eder; yeniden başlatmanız gerekmez.

Bir geçiş adım adım ne yapar:

1. Zembil önce seçilen hesabın girişini Anthropic'te yeniler; böylece girişin hâlâ geçerli olduğunu denetler. Anthropic girişi reddederse hiçbir şey değişmez ve hesapta **Yeniden giriş yap** görünür.
2. Claude Code'un girişi için kullandığı kilitlerin aynısını alır; böylece ikisi asla aynı anda yazmaz.
3. Şu anki girişi anahtar zincirinizdeki o hesabın kopyasına kaydeder. Kayıtlı hiçbir hesaba ait olmayan bir giriş de saklanır, asla kaybolmaz.
4. Seçilen hesabın girişini Claude Code'un onu tuttuğu yere koyar ve `~/.claude.json` içinde yalnız hesap kaydını değiştirir. O dosyanın diğer her baytı olduğu gibi kalır.
5. İkisini de geri okur. Bir şey ters giderse eski girişi yerine koyar.

Zembil etkin hesabın girişini hiçbir zaman yenilemez; bunu Claude Code kendisi yapar, aynı girişi yenileyen iki program birbirinin işini bozardı.

Bir geçişten sonra çentik birkaç saniyeliğine **… hesabına geçildi** der. Ayarlar → **Claude hesapları**'nı açmak için ona tıklayın.

> [!NOTE]
> claude-swap çalışıyorsa Zembil hiç geçiş yapmaz ve **Hesapları claude-swap yönetiyor** der. Zembil'in geçiş yapabilmesi için claude-swap'tan çıkın.

## Kendiliğinden geçiş

Panelde, Ayarlar → **Claude hesapları** bölümündeki **Otomatik geçiş** kartında ya da çentiğin menüsünde **Otomatik geçiş**'i açın (varsayılan olarak kapalıdır). Etkin hesap sınırına gelince Zembil şu koşulları sağlayan sıradaki hesaba geçer:

- **Otomatik geçişte kullan** açık olan (ayarlar penceresindeki kartlarda **Otomatik geçişe dahil**; her hesapta başta açıktır),
- girişi açık olan ve süresi bitmemiş olan,
- yeni bir ölçümü olan ve
- etkin hesaptan açıkça daha fazla boşluğu kalan.

Kurallar ayarlar penceresindedir: Ayarlar → **Claude hesapları**, **Otomatik geçiş** kartında. Hesaplar panelindeki **Kurallar ›** onları orada açar. Çentiğin menüsündeki **Kurallar ve sıra…** ile ayarlar penceresinde kartların altındaki **Sırayı değiştir…** (iki ya da daha çok hesap varken), sırayı da belirlediğiniz hesaplar panelini açar.

| Kural | Varsayılan | Ne yapar |
|---|---|---|
| **5 saatlik sınır** | %90 | Bir hesabın 5 saatlik kullanımı buraya gelince ondan çıkar (%50 ile %99 arası). |
| **Haftalık sınır** | %95 | Bir hesabın haftalık kullanımı buraya gelince ondan çıkar (%50 ile %99 arası). |
| **Sıradaki hesap** | **Önceliğe göre** | **Önceliğe göre**, listede boşluğu olan en üstteki hesabı kullanır. **En çok boşluk**, en çok boşluğu kalan hesabı kullanır. |
| **Önceliğe geri dön** | Açık | Üstteki bir hesap sıfırlanıp yeniden boşluk açınca ona döner. |

**Daha fazla** altında:

| Kural | Varsayılan | Ne yapar |
|---|---|---|
| **En az kazanç** | 10 puan | Sıradaki hesabın en az bu kadar puan daha fazla boşluğu olmalı (0 ile 30 arası). |
| **Geçişler arası bekleme** | 5 dk | Bir hesap sınırında değilse iki otomatik geçiş arasında en az bu kadar süre olur (hiç ile 30 dakika arası). |
| **Ölçüm geçerliliği** | 20 dk | Daha eski bir ölçüm, hesap yeniden ölçülene kadar bilinmiyor sayılır (5 ile 60 dakika arası). |

Panel bundan sonra ne olacağını da söyler, örneğin "Haftada %95 olunca Kişisel hesabına geçer". Ayarlardaki **Otomatik geçiş** kartı da aynısını söyler.

Bilmeye değer birkaç şey:

- **Öncelik, listenin sırasıdır.** Değiştirmek için panelde bir hesap kartını yukarı ya da aşağı sürükleyin.
- **Her sınır yalnız o sınırı olan hesaplar için geçerlidir.** Bazı hesapların 5 saatlik ya da haftalık sınırı yoktur; bunlar çubuk yerine **5 saatlik sınır yok** ya da **Haftalık sınır yok** gösterir.
- **Geri dönüş yalnız otomatik bir geçişi izler, o da yalnız Önceliğe göre seçiliyken.** Elle geçtikten ya da Claude Code'da kendiniz başka bir hesaba giriş yaptıktan sonra Zembil sizi orada bırakır.
- **Bütün hesaplar sınırdayken** Zembil olduğu yerde kalır ve bunu çentikte, ilk hesabın ne kadar sonra yeniden boşluk açacağıyla birlikte söyler.

### Bir hesap kullanılamadığında

Zembil geçmeden önce hesabın girişini Anthropic'te denetler; böylece otomatik geçiş, Claude Code'u artık çalışmayan bir girişe asla geçirmez.

- **Hesabın girişi geçerliliğini yitirdiyse:** Zembil hemen uygun olan sıradaki hesaba geçer ve bunu size söyler: "Personal hesabına geçildi · Work için yeniden giriş gerekiyor".
- **Denetim başka bir nedenle yapılamazsa**, örneğin bağlantı yoksa ya da sunucu yoğunsa: Zembil aynı hesabı iki saniye sonra bir kez daha dener, sonra sıradakine geçer. O hesabı daha sonra yeniden dener: önce 30 saniye sonra, ardından giderek daha uzun aralarla, en çok 10 dakika.
- **Kullanılan hesabın girişi sona ererse ya da çalışmaz olursa:** Zembil bir sınıra gelmeyi beklemeden o hesaptan da çıkar. Diğer hesapların hepsi sınırını aşmışsa, henüz %100'e gelmemiş olanlardan en çok boşluğu kalana geçer. `/logout` ile kendiniz çıkış yaparsanız Zembil hiçbir şeyi değiştirmez.
- **Kullanılabilecek başka hesap yoksa:** Zembil olduğu yerde kalır ve **Başka hiçbir hesap kullanılamadı** der.

## Bir giriş ne kadar sürer

Bir Claude girişi, giriş yaptıktan yaklaşık 30 gün sonra sona erer. Claude Code'u kullanmak bu süreyi uzatmaz; yalnız yeniden giriş yapmak uzatır ([Anthropic burada anlatıyor](https://code.claude.com/docs/en/authentication#check-when-a-stored-login-ends)).

Bu yüzden her hesabın kartı, hem ayarlar penceresinde hem hesaplar panelinde, girişin daha ne kadar süreceğini söyler, örneğin **Giriş: 24 gün kaldı**. Tarihi görmek için imleci bu satırın üzerinde bekletin. Claude girişi bu tarihten birkaç gün önce de bitirebilir. Bir girişin ne zaman biteceği belli değilse kartta **Girişin bitişi bilinmiyor** yazar; tarih bir sonraki girişten sonra görünür.

- **Son 3 günde** satır bir uyarıya dönüşür ve **Girişi yenile…** düğmesi çıkar. (Panelin listesinde düğmeyi görmek için kartı açın.) Düğme, tıpkı **Başka bir hesapla giriş yap** gibi, o hesabın girişini yeni bir sekmede açar. Çentik de bir kez haber verir: hesabın adıyla birlikte **Giriş: 3 gün kaldı**. Kullanmadığınız ve **Otomatik geçişte kullan** seçeneği kapalı olan bir hesap için haber vermez.
- **Daha erken de giriş yapabilirsiniz.** Ayarlar penceresinde hesabın kartına sağ tıklayıp **Girişi yenile…**'yi seçin. Bu, kullandığınız hesapsa Zembil yeni girişi Claude Code'a hemen verir.
- **Bir giriş sona erince** kartta **Giriş sona erdi** yazar ve **Yeniden giriş yap** görünür. Giriş yapana kadar o hesaba geçemezsiniz.

Kullanılan hesabın girişi sona erince **Otomatik geçiş**, girişi süren bir hesaba geçer. Geçilebilecek hesap yoksa çentik **Giriş sona erdi; geçilecek başka hesap yok** der. **Otomatik geçiş** kapalıysa **Giriş sona erdi; yeniden giriş gerekiyor** der.

## Geçmiş

Hesaplar paneli, hesaplarınızda olup bitenlerin geçmişini tutar; ajanları gece çalışır bıraktıysanız sabah otomatik geçişin ne yaptığını görürsünüz. Hesaplar panelinde **Kurallar ›** satırının sonundaki saate tıklayın; **Geri** ya da <kbd>Esc</kbd> hesaplara döner. Kayıtlı hesap yokken saat, panelin en üstündedir.

**Geçmiş**, en yenisi en üstte olmak üzere **Bugün**, **Dün** ve önceki tarihlerin altında şunları listeler:

- her geçiş, **Elle** ya da **Otomatik**, nedeniyle (ör. “5 saatlik sınır: %95”) ve hesapların o anki 5 saatlik ve haftalık kullanımıyla,
- yapılamayan geçişler ve nedenleri,
- Zembil dışında değişen girişler, ör. bir terminalde `/login` (**Zembil dışında değişti**),
- eklenen ya da kaldırılan hesaplar, reddedilen girişler ve bütün hesapların sınırda olduğu anlar.

![Hesaplar panelinin Geçmiş sayfası: Bugün, Dün ve daha önceki bir günün altında elle ve otomatik geçişler; her birinde saat, iki hesap, geçişin nedeni ve o anki kullanım; altta 30 gün, en çok 1000 kayıt saklanır ve Temizle…](/img/docs/tr/accounts-history.webp "Geçmiş")

Kayıtlar 30 gün saklanır, en çok 1000 tane; önce en eskiler silinir. İlk 100 kayıt görünür, **Daha eskileri göster** 100 tane daha ekler. Sayfanın altındaki **Temizle…** önce sayfanın kendisinde sorar, sonra bütün geçmişi siler.

## Menü çubuğu öğesi

Hesapların öğesi bir halkanın içinde bir kişi gösterir; halkanın yanan kısmı etkin hesabın kullanımıdır. Panelde **Menü çubuğunda** altında yanına neyin geleceğini seçersiniz:

| Seçenek | Öğe neyi gösterir |
|---|---|
| **Otomatik** (varsayılan) | Hesapta ne varsa: iki değer üst üste ya da hesabın tek sınırı |
| **5 sa** | 5 saatlik değer |
| **Hafta** | Haftalık değer |
| **5 sa + hafta** | İki değer, üst üste |
| **Çubuklar** | Her sınır için küçük bir çubuk |
| **Simge** | Yalnız simge |

**Hesap adını göster**, etkin hesabın adını değerlerin önüne koyar; hiç yeniden adlandırmadığınız bir hesap orada baş harflerini gösterir. Etkin hesap sınırına gelince öğe kehribar rengine, %100'de ya da girişi sona erince kırmızıya döner. Panelde kullanım, sınıra 15 puan kalınca kehribar, sınırda mercan rengine döner.

![Menü çubuğundaki hesaplar öğesinin bütün görünümleri](/img/docs/tr/accounts-menubar.webp "Menü çubuğu öğesi")

Öğeyi gizlemek için Ayarlar → **Claude hesapları** bölümünde **Menü çubuğunda göster**'i kapatın. Her şeye çentikten ve ayarlar penceresinden ulaşılabilir. **Menü çubuğunda** ve **Hesap adını göster** de o bölümdedir.

## Adlar

Başta bir hesap, e-posta adresinin @ işaretinden önceki kısmıyla adlandırılır. Tanıyacağınız bir ad vermek için paneldeki ya da ayarlar penceresindeki kartına sağ tıklayıp **Yeniden adlandır**'ı seçin (ya da panelde açık bir kartta e-postanın yanındaki kaleme tıklayın) veya ayarlar penceresindeki kartında adına çift tıklayın. Adı yazıp <kbd>↩</kbd>'ye basın. Boş bir ad varsayılana döner.

Bir hesabı kaldırmak için Ayarlar → **Claude hesapları** bölümündeki kartına sağ tıklayıp **Hesabı kaldır**'ı, sonra **Kaldır**'ı seçin. Anahtar zincirinizdeki kopyası da onunla birlikte gider.

## Zembil sınırları ne sıklıkla okur

Paneldeki **Ölçüm sıklığı**, etkin hesabın kullanımının ne sıklıkla okunacağını ayarlar: 3 (varsayılan), 5, 10 ya da 15 dakika. Anthropic hesap başına saatte yalnızca yaklaşık 30 kullanım isteğine yanıt verir; bu yüzden Zembil hiçbir zaman 3 dakikadan sık okumaz. **Yenile** yeniden okur, ama aynı aralıktan daha erken değil. Kullanmadığınız hesaplar, otomatik geçiş onların yeni bir ölçümüne ihtiyaç duymadıkça daha seyrek okunur.

Anthropic "çok fazla istek" (too many requests) cevabı verirse Zembil yeniden sormadan önce kendiliğinden daha uzun bekler. Girişinin süresi dolmuş bir hesap **Yeniden giriş yap** gösterir ve siz giriş yapana kadar okunmaz.

## Veriler nerede

- **Girişler**: Zembil kopyalarını giriş anahtar zincirinizde, kayıtlı her hesap için kendine ait bir öğe olarak tutar; hiçbir zaman kendi dosyasında tutmaz.
- **Geri kalan her şey** (adlar, e-postalar, planlar, son ölçümler, her girişin ne zaman biteceği, sıra ve kuralların durumu) `~/Library/Application Support/Zembil/accounts.json` içindedir ve yalnız sizin tarafınızdan okunabilir. Token ya da parola içermez.
- **Geçmiş** `~/Library/Application Support/Zembil/accounts-history.json` içindedir ve yalnız sizin tarafınızdan okunabilir: hesap adları, saatler, yüzdeler ve nedenler. Token ya da parola içermez.
- Dışa aktardığınız **ayar dosyaları** açma/kapama anahtarını ve kuralları taşır, hesapları asla.
- **Ağ**: Zembil Anthropic'ten kayıtlı her hesabın kullanımını ve planını ister, kayıtlı bir hesabın girişini de onu okurken ya da ona geçerken yeniler. Başka hiçbir şey yapmaz.

Daha fazlası: [Gizlilik](/tr/docs/privacy/).
