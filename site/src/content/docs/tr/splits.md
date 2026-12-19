---
title: Bölmeler ve yerleşimler
description: Bir sekmeyi bölmelere ayırın, bölmeler arasında geçin ve hazır bir yerleşim seçin.
section: terminal
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/split.md; preview/Sources/SplitKit; preview/Sources/SplitKit/SplitPreset.swift; preview/Sources/split-demo.
Pictures: split-layout (how to make them: site/PICTURES.md).
Checked against the code: AppController.handleShortcut (keys by position for ] [ =), AppController+Tabs (split/addPane in the
focused shell's folder, beep without room, closePane, mayClose 4 s, arrange, tab and pane drops, pane to the tab row),
AppController+Menu (Layout at the foot of the tab menu, ⌥⌘1-8 in order), ChromeView (split button, ⌥ turns it to Split Down),
SplitKitStrings (drop labels, preset names), split.md (20 × 4 minimum, 26 pt edge, magnet and ⌘, Esc puts back, double-click
divider, zoom map, handle and close mark, quiet bar).
-->

Bir sekme yan yana ya da üst üste birkaç terminal tutabilir. Her birine **bölme** denir. Yeni bölme, bulunduğunuz bölmenin klasöründe başlar.

![Üç bölmeye ayrılmış bir sekme: biri solda, ikisi sağda üst üste](/img/docs/split-layout.webp "Tek sekmede üç bölme.")

## Bölün

- <kbd>⌘</kbd><kbd>D</kbd> bulunduğunuz bölmeyi sağa böler.
- <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> aşağı böler.
- Panelin sağ üstündeki bölme düğmesi de aynısını yapar. Sağa bölmek için tıklayın; <kbd>⌥</kbd>'yi basılı tutarsanız **Aşağı böl**'e dönüşür.
- Bir sekmeyi, bölmeleriyle birlikte ekrandaki sekmeye katmak için terminalin üzerine sürükleyin. Aşağıdaki [Sürükle ve bırak](#sürükle-ve-bırak) bölümüne bakın.

Her bölme en az 20 sütun ve 4 satır tutar. Bir bölmeye daha yer yoksa Zembil bip sesi çıkarır ve hiçbir şey değişmez. Paneli büyütün ya da önce bir bölmeyi kapatın.

## Bölmeler arasında geçin

| Tuşlar | Ne yapar |
|---|---|
| <kbd>⌘</kbd><kbd>]</kbd> | Sonraki bölme |
| <kbd>⌘</kbd><kbd>[</kbd> | Önceki bölme |
| <kbd>⌥</kbd><kbd>⌘</kbd> ve bir ok | O yandaki bölme |

Bir bölmeye tıklayabilirsiniz de. Klavyenin bulunduğu bölmenin üst ortasında sade bir çubuk görünür.

> [!NOTE]
> Köşeli parantez tuşları yazdıkları karaktere göre değil, klavyedeki yerlerine göre çalışır. Türkçe Q klavyede bunlar <kbd>Ü</kbd> ve <kbd>Ğ</kbd> tuşlarıdır; yani <kbd>⌘</kbd><kbd>Ü</kbd> sonraki bölmedir. Ayarlar → **Kısayol** bu tuşları klavyenizde nasıl görünüyorlarsa öyle gösterir.

## Bölmeleri yeniden boyutlandırın

- İki bölme arasındaki çizgiyi sürükleyin. Çizgi ortaya ve aynı hizadaki diğer ayırıcılara hafifçe yapışır; bunu kapatmak için sürüklerken <kbd>⌘</kbd>'yi basılı tutun. Her şeyi geri almak için sürükleme sırasında <kbd>Esc</kbd>'ye basın.
- <kbd>⌃</kbd><kbd>⌘</kbd> ve bir ok, bulunduğunuz bölmenin kenarını taşır.
- Bir ayırıcının satırını ya da sütununu eşit paylaştırmak için üzerine çift tıklayın.
- <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> sekmedeki bütün bölmelere eşit yer verir.

Bir bölme en küçük boyutuna gelince yanındakini iter; ters yöne sürükleyince geri gelirler.

## Tek bölmeyi büyütün

<kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> bulunduğunuz bölmenin bütün sekmeyi doldurmasını sağlar. Diğerlerini geri getirmek için yeniden basın. Bir bölme büyütülmüşken imleci oynatınca sağ üstte yerleşimin küçük bir haritası belirir; geri dönmek için ona tıklayın.

Bir bölmenin tutamacına (aşağıda) çift tıklayabilirsiniz de.

## Tutamaç ve kapatma işareti

İmleci bir bölmenin üst ortasına götürünce küçük bir tutamaç, solunda da bir kapatma işareti belirir. Tek bölmeli bir sekmede ikisi de yoktur.

- O bölmeyi kapatmak için kapatma işaretine tıklayın.
- Bölmeyi taşımak için tutamacı sürükleyin.
- Bölmeyi büyütmek için tutamaca çift tıklayın.

<kbd>⌘</kbd><kbd>W</kbd> bulunduğunuz bölmeyi kapatır. Son bölmeyse sekme de onunla birlikte kapanır. Orada hâlâ bir komut çalışıyorsa Zembil önce sorar: yine de kapatmak için birkaç saniye içinde <kbd>⌘</kbd><kbd>W</kbd>'ye yeniden basın (ya da kapatma işaretine yeniden tıklayın).

## Sürükle ve bırak

Siz sürüklerken bir cam levha bölmenin ya da sekmenin nereye gideceğini gösterir; etiketi de ne olacağını söyler.

Terminalin üzerine **bir sekme sürüklerken**:

- Bir bölmenin yarısının üzerinde: **Sola böl**, **Sağa böl**, **Üste böl** ya da **Alta böl**.
- Bütün yerleşimin dış kenarı boyunca: **En sola böl**, **En sağa böl**, **En üste böl** ya da **En alta böl**.

Bıraktığınız sekme, kendi bölmeleriyle birlikte ekrandaki sekmeye katılır. Ekrandaki sekmeyi tutup kaldırdığınızda panel, ondan önce kullandığınız sekmeyi gösterir; böylece onun üzerine bırakabilirsiniz. Tek sekmeyi kendi üzerine sürüklerseniz yerinde kalır ve bıraktığınız yerde yeni bir kabuk açılır.

Tutamacından **bir bölme sürüklerken**:

- Başka bir bölmenin yarısının üzerinde: **Sola taşı**, **Sağa taşı**, **Üste taşı** ya da **Alta taşı**.
- Dış kenar boyunca: **En sola taşı**, **En sağa taşı**, **En üste taşı** ya da **En alta taşı**.
- Başka bir bölmenin ortasında: **Yer değiştir**.
- Sekme sırasının üzerinde: bölme kendi başına bir sekme olur. Bir sekmenin son bölmesi sekmeden bu yolla ayrılamaz.

Hiçbir şeyi değiştirmeyecek taşımalar ve yer olmayan bölmeler önerilmez. Başka bir yerde bırakırsanız bölme ya da sekme geri uçar.

## Hazır yerleşimler

Sekiz yerleşim, ekrandaki sekmeyi tek adımda sabit bir şekle sokar:

| Tuşlar | Yerleşim |
|---|---|
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>1</kbd> | 2 sütun |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>2</kbd> | 3 sütun |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>3</kbd> | 4 köşe |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>4</kbd> | 3 üstte, 3 altta |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>5</kbd> | Sol yarım, sağda 2 |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>6</kbd> | Sol yarım, sağda 3 |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>7</kbd> | Üst yarım, altta 2 |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>8</kbd> | Üst yarım, altta 3 |

Bir sekmeye sağ da tıklayabilirsiniz: **Yerleşim** resimleri menünün en altındadır. Adını ve tuşlarını görmek için imleci birinin üzerine götürün. Panelde yeri olmayan yerleşimler soluk görünür ve tuşları yalnız bip sesi çıkarır.

Bölmeleriniz yerleşimin yerlerini sırayla doldurur; boş yerlere yeni kabuklar gelir. Bölmeniz yerden fazlaysa son yer kalanlar arasında paylaştırılır. Yerleşim yalnız bir başlangıçtır: sonrasında her zamanki gibi sürükleyebilir, bölebilir ve kapatabilirsiniz.

Bir sekmeyi ya da bölmeyi sürüklerken bir **Hazır yerleşim** rafı belirir. Sekmeyi o yerleşime göre düzenlemek ve sürüklediğinizi o yere koymak için raftaki yerlerden birine bırakın.

## İlgili

- [Sekmeler](/tr/docs/tabs/)
- [Klavye kısayolları](/tr/docs/shortcuts/)
- [Ajan panosu](/tr/docs/agents-dashboard/), kabuklarınızın yanında kendi bölmesinde açılır.
