---
title: Panel
description: Panel nereye iner, ne kadar büyüktür, nasıl taşınır ve boyutlandırılır.
section: terminal
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2.md (panel); preview/Sources/PanelKit; preview/Sources/SettingsKit (Panel section).
Pictures: settings-panel (how to make them: site/PICTURES.md).
-->

Panel, Zembil'in penceresidir: sekmelerinizi taşıyan ve ekranın üstünden aşağı inen bir cam levha. Diğer pencerelerinizin üstünde, her Space'te, tam ekrandaki uygulamaların üstünde bile durur.

## Açın ve gizleyin

- Herhangi bir uygulamada <kbd>F1</kbd> tuşuna basın. Paneli gizlemek için yeniden basın. Başka bir tuş kullanmak için bkz. [Genel kısayol](/tr/docs/global-key/).
- Ya da menü çubuğundaki Zembil öğesine tıklayıp **Zembil’i aç**'a tıklayın (panel aşağıdayken **Zembil’i gizle**). Öğeye sağ tıklamak, **Paneli aç** ve **Paneli gizle** seçeneklerinin bulunduğu klasik menüyü açar.

Panel, siz gizleyene kadar aşağıda kalır. Başka bir uygulamaya tıklamak onu gizlemez; panelin yanına yapılan bir tıklama da alttaki pencereye gider.

Başka bir yerde çalışmaya geçtiğinizde panelin yolunuzdan çekilmesini isterseniz Ayarlar → **Panel** bölümünü açın ve **Başka uygulamaya geçince** ne yapacağını seçin:

- **Açık kalsın** (başta seçili olan): panel olduğu yerde kalır.
- **Ucu görünsün**: panel ekranın kenarına kayar ve ince bir ucu orada kalır. Uca tıkladığınızda ya da <kbd>F1</kbd> tuşuna bastığınızda panel bıraktığınız gibi geri gelir; hemen yazmaya başlayabilirsiniz. Uçta terminalinizden hiçbir şey okunmaz. Tam ekrandaki bir uygulamanın üstünde uç kalmaz.
- **Gizlensin**: panel tamamen gider; <kbd>F1</kbd> onu bıraktığınız gibi geri getirir.

Spotlight, parola pencereleri ve Zembil'in kendi pencereleri paneli göndermez; başka bir uygulamadan panele dosya da sürükleyebilirsiniz. Paneli siz gizlediğinizde uç kalmaz.

Paneli açmak Zembil'i etkin uygulama yapmaz. Panel klavyeyi alır, ama çalıştığınız uygulama önde kalır ve menü çubuğu onun olmaya devam eder.

Son sekmeyi kapatırsanız panel de onunla birlikte kaybolur. Bir sonraki inişinde sizi yeni bir sekme bekler.

## Hangi ekran

Panel, imlecin bulunduğu ekrana iner. Başka bir ekrana taşımak için paneli gizleyin, imleci oraya götürün ve yeniden <kbd>F1</kbd> tuşuna basın.

Boyutlar ekranın bir oranı olarak saklanır; böylece aynı ayar hem dizüstü ekranına hem büyük bir monitöre uyar.

## Üst, Orta ya da Tam

Panelin üç konumu vardır. Her biri kendi boyutunu hatırlar.

| Konum | Nerede durur | İlk boyut |
|---|---|---|
| **Üst** | Menü çubuğunun altından sarkar | Tam genişlik, yüksekliğin yaklaşık üçte ikisi |
| **Orta** | Ekranın ortasında | Genişliğin %72'si, yüksekliğin %70'i |
| **Tam** | Menü çubuğunun altındaki ekranı doldurur | Tamamı |

Konumu değiştirmek için panelin üst çubuğundaki konum düğmesine tıklayın (ipucu **Konum ve boyut** der). Üç küçük ekran açılır: birine tıklayın ya da <kbd>←</kbd> ve <kbd>→</kbd> ile aralarında gezinin. <kbd>Return</kbd> ya da <kbd>Esc</kbd> onları kapatır. Panel yeni yerine kayarak geçer.

Konumu Ayarlar → **Panel** bölümünden de seçebilirsiniz.

## Elle taşıyın ve boyutlandırın

Panel ekranın her yerinde, her boyutta durabilir. Paneli taşıyın ya da bir kenarını çekin: gizleseniz de Zembil'den çıksanız da bıraktığınız gibi kalır. Geri dönmek için **Üst**, **Orta** ya da **Tam**'ı seçin; elle ne yapmış olursanız olun, paneli her zaman kendi yerine ve boyutuna getirirler.

- **Taşıma**: üst çubuğun boş yerinden, sekmelerin yanından ya da hemen altından tutup sürükleyin. Panel ekranın ortasına gelince hafifçe yapışır, bu da ortalamayı kolaylaştırır. Ekran kadar geniş bir panel yalnız yukarı ve aşağı gider, **Tam**'ın ise gidecek yeri yoktur: önce paneli küçültün.
- **Boyutlandırma**: herhangi bir kenarı ya da köşeyi sürükleyin. Küçük bir cam damlası nereden tutabileceğinizi gösterir. Sürüklediğiniz kenar hareket eder, karşısındaki yerinde kalır. İkisini birden hareket ettirmek için <kbd>⌥</kbd> tuşunu basılı tutun.
- Yükseklik tam metin satırları kadar değişir, böylece hiçbir satır yarıdan kesilmez. Siz boyutlandırırken bir gösterge kaç sütun ve satırın sığdığını gösterir.
- En küçük panel her yönde ekranın %28'idir ve hiçbir zaman 40 sütun × 6 satırdan küçük olmaz. En büyüğü, menü çubuğunun altındaki ekranın tamamıdır; Dock hep görünüyorsa onun yeri hariçtir.
- **Tam**'a geçmek için üst ya da alt kenara çift tıklayın. Panelin önceki haline dönmek için yeniden çift tıklayın.

## Ayarlar → Panel

<kbd>⌘</kbd><kbd>,</kbd> tuşlarına basın ve **Panel**'i seçin. Siz izlerken her şey anında değişir.

![Ayarların Panel bölümü: üzerinde panel olan küçük bir ekran, Üst, Orta ve Tam seçimi, Genişlik, Yükseklik ve Köşe sürgüleri, üç arka plan ve Opaklık sürgüsü](/img/docs/tr/settings-panel.webp "Ayarlar → Panel")

- **Konum ve boyut**, üzerinde panel olan küçük bir ekran kopyasıdır. Başlığın yanında kaç sütun ve satırın sığdığını görürsünüz. Gerçek paneli taşımak için küçük paneli, boyutunu değiştirmek için onun kenarlarını ve köşelerini sürükleyin.
- **Konum**, paneli **Üst**, **Orta** ya da **Tam** düzenine getirir. Panel elle bıraktığınız yerde dururken hiçbiri seçili değildir.
- **Genişlik** ve **Yükseklik** boyutu bu ekrandaki punto (pt) cinsinden gösterir. Seçili konumun boyutunu da buradan değiştirirsiniz. Hafifçe yarım boyuta, tam boyuta ve konumun ilk boyutuna doğru çekerler.
- **Köşe**, panelin köşelerinin ne kadar yuvarlak olduğunu 14 ile 34 pt arasında ayarlar (başta 26).
- **Başka uygulamaya geçince** (başta **Açık kalsın**): yukarıdaki [Açın ve gizleyin](#açın-ve-gizleyin) bölümüne bakın.

> [!TIP]
> Bir sürgüyü ilk değerine döndürmek için üzerine çift tıklayın. Değer yazmak için yanındaki sayıya tıklayın.

## Arka plan ve opaklık

**Arka plan**, panelin içinden neyin görüneceğini belirler:

- **Cam**: berrak cam. Masaüstü içinden görünür.
- **Bulanık** (varsayılan): masaüstü bulanık görünür.
- **Opak**: temanın kendi rengi. İçinden hiçbir şey görünmez.

**Opaklık**, temanın arka planının camı ya da bulanıklığı ne kadar örttüğünü %50 ile %100 arasında ayarlar (başta %80). Düşük değerler masaüstünü daha çok gösterir. **Opak**'ta ayarlanacak bir şey olmadığı için sürgü kaybolur.

**Metin kontrastı**, arkada en zor masaüstü varken metnin ne kadar okunaklı olduğunu söyler: koyu bir temanın arkasında beyaz, açık bir temanın arkasında siyah. 7:1'in altında bir uyarı işareti çıkar. Metni daha kolay okumak için **Opaklık**'ı artırın ya da **Opak**'ı seçin.

Tema, yazı tipi ve yazı boyutu Ayarlar → **Görünüm** bölümündedir: bkz. [Temalar ve görünüm](/tr/docs/themes/).
