# Maskot gezintisi

Maskot arada bir yerinden kalkar, menü çubuğunun alt kenarında (yarasa için: dalında) 8-20 saniyelik bir gezinti yapar ve evine döner: "Oyuncu" sık sık, "Normal" arada bir, "Sakin" kendiliğinden hiç; sağ tık menüsündeki "Gezintiye çık" ile her enerjide hemen. Yeni bir ayar yok. Her şey tıklamayı geçirir; gerçek imlece, klavyeye, odağa dokunulmaz.

### Sahip neden hiç görmedi (2026-12-18 sabahı)

Sahibin kaydı (kedi, Oyuncu, 07:36-08:16): 35 karardan 31'i "panel" (panel açıktı), 1'i "pointer", 1'i "pressed"; iki gezinti çıktı, ikisi de sahip başka bir yerdeyken: 07:53'te 17 s'lik "denge" (panel kapalıydı) ve 08:12'de 0,9 s sonra geri çağrılan "devriye" (bir sekmenin durumu değişti; o zaman her durum değişikliği gezintiyi bitiriyordu). İlk ret açılıştan 3,5 dakika sonra geldi, ilk gezinti 17 dakika sonra. O an ekranı uyanık tutan bir uygulama yoktu (`pmset -g assertions`: `PreventUserIdleDisplaySleep 0`); ama tarayıcıda bir video oynasaydı eski sunum işareti de bütün gün engelleyecekti. Normal'de hiç gezinti yoktu. Değişenler aşağıda: panel yalnız yarasayı tutar, sunum gerçek sunuma daraldı, yalnız haber geri çağırır, Normal de gezer, menüden hemen istenebilir, her ret nedeniyle kayda düşer.

## Ne zaman (`StrollPlanner`)

- Oyuncu: iki gezinti arası 4-10 dakika, her seferinde yeniden çekilir; açılıştan ya da Oyuncu'ya geçişten sonra ilki 1,5-4 dakika. Aynı gezinti üst üste gelmez.
- Normal: 20-40 dakikada bir (saatte 1,5-3; testte 21 günde ölçülür), açılıştan ya da Normal'e geçişten sonra ilki 3-6 dakika. Karar (2026-12-18, sahip "hiç gezindiğini görmedim" deyince, önerilenle): Oyuncu'nun dörtte biri kadar sık; bir iş gününde birkaç kez görülsün, ama Normal'in "arada bir" sözünü bozmasın. Sakin kendiliğinden hiç gezmez.
- Menüden istenince (`MascotStroll.request`, `StrollPlanner.pick`): hemen, planlayıcının seçtiği gibi (nadir olan dahil); Sakin'de ve Düşük Güç'te de, Hareketi Azalt'ta hiç. Satır yalnız yaratık o an çıkabilecekse görünür ve istek yalnız o zaman kabul edilir (`requestRefusal`): duraklatılmamış (tam ekran, ekranlar uyuyor, oturum kapalı, menü çubuğu gizli), çentiğe çekilmemiş, dışarıda değil, soru, hata, kart görünmüyor, görünür; yarasa için panel kapalı. Denetim (2026-12-18): önceden istek her koşulu atlıyordu, yarasa çekilmişken ya da panel açıkken de çıkabiliyordu. Menü açıkken yarasa imleçten çekilmez. İstenen gezintide imlecin çubuğa yakın olması eve çağırmaz (imleç onu isteyen imleç); açık bir menü, haber ve panel yine çağırır. Kendi başına bir sonraki, evine döndükten sonra bir tam ara sonra.
- Kimse yoksa seyrekleşir: 90 s girdi yoksa aralık uzamaya başlar (en çok 4 katı), 30 dakika girdi yoksa hiç çıkmaz.
- Uyurken ya da uyuklarken: kimse yoksa (son girdi 90 s'den eski) çıkmaz. Biri Mac'te çalışıyorsa vakti gelen gezinti onu uyandırır (`Refusal.sleepy`, kayıtta `stroll: not now (sleepy, wakes it)`) ve bir sonraki bakışta (20-45 s sonra) gider. Neden (denetim, 2026-12-18): maskotun uyku saati yalnız terminali, paneli, tıkı ve yakındaki imleci sayar; Normal'de 202 s'de uyuklar, 270 s'de uyur. Başka uygulamalarda çalışan biri onu hemen hep uyur bulur ve 20-40 dakikalık gezinti hiç gelmezdi. Test (`CompanyTests.anHourInOtherApps`, gerçek beyin ve planlayıcı, Normal, bir saat, terminalde hiçbir şey yok, imleç hiç yakına gelmiyor, girdi sürekli): 8 tohumda 2-3 gezinti; bu kural olmadan 0 (bir tohumda 1).
- Ayrı bir zamanlayıcı yok: yalnız evdeki maskotun beyni kendi bir sonraki hareketi için uyandığında sorulur (`MascotView.onWake`). Vakti gelmemişse tek bir karşılaştırma yapılır.
- Koşullar uymazsa 20-45 s sonra, beynin bir sonraki randevusunda yeniden bakar. Vakti gelmiş her ret kayda nedeni ve yeniden bakma zamanıyla düşer (`stroll: not now (panel), again in 31 s or later`; sunumda hangi işaret: `presenting: full screen com.apple.Keynote`), yer bulunamazsa `no place for …`. Açılışta ve enerji değişince: `stroll: on (energy playful), every 4-10 min, first in 143 s` ya da `stroll: off (Reduce Motion)`.
- Nadir gösteri: ilk kez açılıştan 1-4 saat sonra mümkün, sonra en az 12 saat arayla, her gezintide 1/30 olasılıkla; sürekli kullanımda günde ~1 (testte 21 günde 20-30 arası).
- Düşük Güç Modu ve Hareketi Azalt'ta hiç gezmez.

## Ne zaman asla

Çıkmadan önce hepsi bakılır: imleç çubuğun alt kenarının 200 pt'den uzağında ve en az 8 s yakınına gelmemiş (açık panelin içinde, çubuğun 28 pt'den aşağısında çalışan imleç uzakta sayılır, aşağıda) (imleci oyunla ve yarasanın tünek izleyicisiyle paylaşılan `PointerWatch`'tan duyar; çubuğun yeri maskot bağlanırken hesaplanır, böylece ilk karar da son 8 s'yi bilir; o arada kimse dinlemediyse son imleç hareketinden beri geçen süre); fare düğmesi basılı değil; açık menü yok (açılır menü düzeyinde başka bir uygulamanın penceresi); soru, hata, kart ya da liste görünmüyor; yarasa için panel kapalı (yalnız yarasa: evinde muhafazanın altında asılı, panelin indiği yerde yürürdü; kulaktaki yaratıklar panelin üstünde, menü çubuğunda yürür ve bütün gün panelde çalışan biri onları ancak böyle görür); maskot evde ve görünür (tam ekran, ekran uyku, oturum kapalı, menü çubuğu gizli değil); son zamanlarda çizime fazla harcamamış (beynin bütçesi); sunum yok.

Sunum işareti (`StrollPresence`, izin istemeyen, herkese açık; yalnız gezinti vakti gelince bakılır): ekran yansıtılıyor (`CGDisplayIsInMirrorSet`); ya da ekranı uyanık tutan bir uygulama (`IOPMCopyAssertionsByProcess`: `PreventUserIdleDisplaySleep`, `NoDisplaySleepAssertion`; yardımcı süreç içinde bulunduğu `.app` sayılır) ya **önde ve bir penceresi ekranın tamamını, menü çubuğu dahil, kaplıyor** (slayt gösterisi, tam ekran film, tam ekran görüşme ya da paylaşım) ya da **ekranı yalnız sunarken, paylaşılan bir ekranı gösterirken ya da kaydederken uyanık tutan uygulamalardan biri** (`presenters`: Keynote, PowerPoint, Ekran Paylaşma, OBS, Loom, CleanShot, ekran görüntüsü arayüzü). Görüşme ve sohbet uygulamaları (`callers`: FaceTime, Zoom, Teams, Webex (`Cisco-Systems.Spark` dahil), Slack, Discord) her görüşmede, huddle'da, ses kanalında ya da klipte ekranı uyanık tutar; tek başına bu sunum sayılmaz, yalnız ilk iki işaretle sayılır. Denetim (2026-12-18, 09:03 ve 09:06): sahibin Mac'inde Slack 8 dakikadır bir `NoDisplaySleepAssertion` tutuyordu ve eski liste bütün gezintileri "presenting: com.tinyspeck.slackmacgap" diye reddedecekti. Arka sekmede video oynatan tarayıcı, önde ama normal pencerede olan tarayıcı sunum sayılmaz (2026-12-18'e dek her uyanık tutma sayılıyordu). Görülmeyen (bilinen eksik): tarayıcıdan ya da bir görüşme uygulamasından normal pencerede yapılan ekran paylaşımı ve listedekiler dışındaki kaydediciler; Ekran Kaydı izni olmadan bunu bir görüşmeden ayıran herkese açık bir işaret yok.

Dışarıdayken her adımda: imleç çubuğun alt kenarına 110 pt yaklaşırsa (gezinti şeridinin 260 pt yanına kadar) ya da yaratığın 130 pt yakınına gelirse (açık panelin içinde çalışan imleç için yalnız çubuğa 28 pt ya da yaratığa 60 pt yaklaşınca); saniyede iki kez bakılan açık bir menü; yeni bir haber (soru, hata, iş bitti; bir işin başlaması ya da durması değil), panelin açılması: hemen eve, kendi yoluyla. Tam ekran (menü çubuğu gizlenince), ekran uyurken ve oturum kapanınca anında evde: onu artık kimse görmüyor, dönüş yolu da gösterilmez. 45 s'yi geçen bir gezinti ne olursa olsun biter.

## Nerede (`StrollTrack`)

Çubukta ne olduğu Erişilebilirlik izni olmadan bilinemez (durum simgeleri bu macOS'ta pencere listesinde de yok); kalabalık bir çubukta durum simgeleri kameranın hemen sağına kadar gelir. Kural: her şeyin önünden bir an geçebilir, ama yalnız evinde durur:

- kendi kulağında (ev, ±8 pt),
- yarasa ayrıca muhafazanın altında (orada çubuğun hiçbir şeyi yok).

Kameranın sağında yalnız geçer: muhafazadan çıkıp 14 pt boşluktan sonraki en çok 50 pt'lik dönüş şeridinde (sağ kulak varsa onun da sağında) döner ve geri gelir; orada yaptığı hiçbir şey bir saniyeyi bulmaz. Bakınma, yıkanma, oturma, dans, top ve havai fişek evde olur. Kulağın solunda (uygulama menüleri) en çok 40 pt kadar gider, durmaz. Bir saniyeden uzun her eylem durma yerinde olur; kameranın sağında hiç durma yeri olmadığı da testte denetlenir. Sağda en çok kameradan 190 pt öteye gider.

Karar (2026-12-18, denetimin "durum simgelerinin önünde durabilir" bulgusu üzerine; sahip uyurken önerilen seçenekle): eskiden kameranın sağındaki 50 pt'lik şerit de bir durma yeriydi, yarasanın dev dönüşü de muhafazanın sağ ucunun ötesindeydi. Şimdi şerit yalnız dönüş yeri, dev dönüş muhafazanın uzak ucunun altında. Kamera muhafazasının pikseli yok: içinden tünel gibi geçer, içerideyken hiç çizilmez ve hızlı geçer. Yarasa kameranın alt kenarında yaşar: dalı muhafazanın altı ve iki yanında 34 pt; altında pencere düğmesi olan yerde durmaz. Çentiksiz ekranda kapsülünün ±90 pt yakınında kalır ve yalnız evinde durur.

## Kim ne yapar (`StrollBook`)

| Yaratık | Gezintiler | Nadir |
|---|---|---|
| Tekir (`CatWalker`) | tünel (yürür, kameranın içinden geçer, sağda döner, evde bakınıp yıkanır), devriye (sola, sonra tırıs sağa, evde oturur), kuyruk (kuyruğunu kovalar, başı döner), denge (tünelden gidip gelir, kendi kulağının kenarında süzülerek yürür, gerinir), gerinme | çark: kendini top yapıp çubuk boyunca yuvarlanır |
| Yarasa (`BatStroller`) | tırmanma (baş aşağı el el, gövde her uzanıştan sonra sallanır), takla (kendi döngüsü, iki kez), süzülme (kanat açık bir uçtan öbürüne), uçuş | dev dönüş: muhafazanın uzak ucunun altında dalın etrafında iki tam tur (tepede kenarın arkasında kalır), sonra bırakıp uçarak eve |
| Alev (`FlameHopper`) | sekme (her zıplamadan önce çömelir, inişte ezilir; inişlerden 2-3'ü yerde sönen kıvılcım bırakır), göz atma (menülere ve kameranın içine), dans | havai fişek: başından iki fişek, çubukta söğüt gibi açılıp yağar |
| Zembil (`BasketSwinger`) | sallanma (ip üstte kayar, sepet kendi salınımıyla zamanlanmış itişle sarkaç gibi gider), top (küçük top atar, yakalar), fırıl (giderken döner) | pazar: balkondan sarkıtılan sepet gibi çubuğun altına iner, ekmek ve pırasayla çıkar |

Aceleyle dönüş: kedi koşar (kameranın içine girince görünmez), yarasa doğrudan uçar, alev olduğu yerde söner ve evinde yeniden yanar, zembil ekranın üst kenarının arkasına çekilir ve evinde iner. Her biri 1,5 s içinde görünmez ya da evde (testte her anından denenir).

## Maliyet

- Gezinti dışında hiçbir şey çalışmaz: pencere yok, saat yok, kendi izleyicisi yok. İmleci oyunun ve tüneğin zaten dinlediği ortak `PointerWatch`'tan duyar ve kendine ayrı bir bakış hızı istemez; yalnız gezinti açıkken (Oyuncu, Düşük Güç ve Hareketi Azalt kapalı) dinler.
- Dışarıdayken kendi tıklama geçiren penceresi ve kendi ekran saati: yürürken 30 adım/s, yalnız zıplama, uçuş, top, takla ve koşuda 60; muhafazanın içindeyken hiç çizmez. Çizilen adımlar beynin aynı bütçesinden düşülür.
- Ölçüm (sürüm derlemesi, `ps -o time=`, 18 s'lik pencereler, gezintili/gezintisiz sırası değişen çiftler): bkz. aşağıdaki tablo.

| Çift (sıra) | Yaratık, gezinti | Bizim süreç: gezintili / gezintisiz pencere | WindowServer: gezintili / gezintisiz |
|---|---|---|---|
| AB | Tekir, tünel | 0,07 / 0,00 s | 2,77 / 1,42 s |
| BA | Tekir, tünel | 0,03 / 0,05 s | 1,23 / 1,89 s |
| AB | Alev, havai fişek (60 adım/s) | 0,08 / 0,00 s | 3,10 / 0,47 s |
| BA | Alev, havai fişek | 0,05 / 0,07 s | 1,50 / 2,12 s |
| AB | Yarasa, dev dönüş | 0,09 / 0,01 s | 3,33 / 0,93 s |
| AB | Zembil, pazar | 0,05 / 0,00 s | 2,60 / 0,68 s |

Bu ölçümler durma şeridi kaldırılmadan önce alındı; gidilen yol aynı (şeride kadar gidip geri), yalnız eylemler artık evde, o yüzden maliyet değişmez. İlk pencere uygulamanın açılışının kuyruğunu da taşıyor (BA'da gezintisiz pencere daha pahalı çıkıyor); WindowServer'ın zemini sahibin o anki kullanımıyla 18 s'de 0,5-1,9 s arasında oynuyor. En kötü okumayla bile: bir gezinti bizim süreçte ≤ 0,09 s (3 dakikalık ortalamada ≤ %0,05 çekirdek; sınır %0,5), WindowServer'da ≤ 3,3 s (≤ %1,9; sınır %3). Çiftlerin ortalamasıyla WindowServer'a ek yük gezinti başına ~0,4 s (Tekir) - ~1,0 s (Alev), yani %0,2-0,6. Gezintiler arasında en az 4 dakika olduğundan 3 dakikalık bir pencereye en çok bir gezinti düşer.

## Deneme

```
mascot-demo --kind cat --energy playful --script "2:pointer 0 400|4:stroll tunnel|20:strollinfo|30:quit"
mascot-demo ... "stroll tunnel fast"     # üç kat hızlı
mascot-demo ... "stroll list"            # yaratığın gezintileri, sonuncusu nadir olan
mascot-demo --stroll out.png --kind bat --outing giant [--fps 12] [--follow 90 | --view X,Y,W,H] [--hurry S] [--unit 3]
```

```
ctl mascot rightclick          # yaratığın menüsü (taklit imleç üstünde); ctl mascot menu stroll|play; ctl mascot menuinfo
ctl <hedef> mascot menuinfo|rightclick|menuclose   # uygulamanın ajan koşusunda (pack7): menüyü açar, ne sunduğunu yazar, seçmeden kapatır; gezinti ya da oyun başlatmaz
```

`pointer 0 400` sahte imleci çentiğin 400 pt altına koyar; yoksa gerçek imleç çubuğa yakınsa gezinti hemen eve döner. Şeritler ekran dışında çizilir, muhafaza siyah bir kapakla gösterilir, tümüyle gizli kareler atlanır.

Paneldeki imleç (`StrollGuard.inPanel`, 2026-12-18, denetimin "panel artık kulaktaki yaratığı tutmuyor; sıradaki engel paneldeki imleç olur" bulgusu üzerine): sahibin paneli çubuğun hemen altına iner ve sahip onun içinde çalışır. Panelin içinde, çubuğun alt kenarından en az 28 pt aşağıdaki imleç çubuğa yakın sayılmaz: gezintiyi reddetmez, "son 8 s'de yakındı" saatini kurmaz, dışarıdaki yaratığı yalnız 60 pt'den yakınsa eve çağırır. Panelin üst 28 pt'si çubuk sayılır: çubuğa çıkan imleç oradan geçer. Panelin yeri uygulamadan gelir (`NotchIsland.panelFrame`; verilmezse eski kural). 28 ve 60 pt tahmin.

Testler: `StrollTests` (planlama: enerjiye göre ara ve ilk gezinti, enerji değişince yeni hız, menüden istenen, Normal'in üç haftası; panelin yalnız yarasayı tutması, yalnız haberin geri çağırması; `StrollPresenceTests`: arka plandaki film sunum değil, görüşme ve sohbet uygulaması tek başına sunum değil, tam ekran önde ve sunan ya da kaydeden uygulama sunum; `MascotReachTests`: menüden istenen gezintinin koşulları, paneldeki imleç, uyuyanı uyandıran gezinti; koşullar, durma yerleri: kulakta yalnız ev, yarasada yalnız muhafazanın altı, kameranın sağında hiç durma yeri yok, sağ kulaklı adada da; her gezintinin süresi ve sürekliliği 30 ve 60 kare/s'de, her andan aceleyle dönüş, kedinin yerdeki patilerinin hiç kaymaması, eve aynı pozla dönüş).
