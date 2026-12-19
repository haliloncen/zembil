---
title: Rozdělení a rozvržení
description: Rozdělte panel na podokna, přecházejte mezi nimi a vyberte si hotové rozvržení.
section: terminal
order: 3
---

Panel může obsahovat několik terminálů vedle sebe nebo nad sebou. Každý z nich je **podokno**. Nové podokno začíná ve složce podokna, ve kterém jste byli.

![Panel rozdělený na tři podokna: jedno vlevo, dvě nad sebou vpravo](/img/docs/split-layout.webp "Tři podokna v jednom panelu.")

## Rozdělení

- <kbd>⌘</kbd><kbd>D</kbd> rozdělí podokno, ve kterém jste, doprava.
- <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> ho rozdělí dolů.
- Totéž dělá tlačítko rozdělení vpravo nahoře v okně. Kliknutím rozdělíte doprava; když podržíte <kbd>⌥</kbd>, změní se na **Rozdělit dolů**.
- Přetáhněte panel na terminál a připojí se k zobrazenému panelu i se všemi svými rozděleními. Viz [Přetahování](#přetahování) níže.

Každé podokno si ponechá aspoň 20 sloupců a 4 řádky. Když už na další není místo, Zembil pípne a nic se nezmění. Zvětšete okno, nebo nejdřív nějaké podokno zavřete.

## Přecházení mezi podokny

| Klávesy | Co dělají |
|---|---|
| <kbd>⌘</kbd><kbd>]</kbd> | Další podokno |
| <kbd>⌘</kbd><kbd>[</kbd> | Předchozí podokno |
| <kbd>⌥</kbd><kbd>⌘</kbd> a šipka | Podokno na té straně |

Na podokno můžete také kliknout. Podokno, které má klávesnici, má nahoře uprostřed nenápadný proužek.

> [!NOTE]
> Klávesy se závorkami fungují podle svého místa na klávesnici, ne podle znaku, který píšou. Na české klávesnici jsou to <kbd>ú</kbd> a <kbd>)</kbd>, takže <kbd>⌘</kbd><kbd>)</kbd> je další podokno. Nastavení → **Zkratky** ukazuje tyto klávesy tak, jak jsou na vaší klávesnici.

## Změna velikosti podoken

- Přetáhněte čáru mezi dvěma podokny. Lehce se přichytává ke středu a k dalším oddělovačům v jedné linii; chcete-li to vypnout, držte při tažení <kbd>⌘</kbd>. Stisknutím <kbd>Esc</kbd> během tažení vrátíte vše zpět.
- <kbd>⌃</kbd><kbd>⌘</kbd> a šipka posune okraj podokna, ve kterém jste.
- Dvojitým kliknutím na oddělovač rovnoměrně rozdělíte jeho řádek nebo sloupec.
- <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> dá všem podoknům panelu stejně místa.

Když podokno dosáhne nejmenší velikosti, posune to další a vrátí se, když budete táhnout opačně.

## Zvětšení jednoho podokna

<kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> nechá podokno, ve kterém jste, vyplnit celý panel. Dalším stisknutím vrátíte ostatní. Když je podokno zvětšené, při pohybu ukazatele se vpravo nahoře objeví malá mapa rozvržení; kliknutím na ni se vrátíte.

Podokno můžete zvětšit také dvojitým kliknutím na jeho úchyt (viz níže).

## Úchyt a značka zavření

Najeďte ukazatelem nahoru doprostřed podokna a objeví se malý úchyt a vlevo od něj značka zavření. Panel s jediným podoknem nemá ani jedno.

- Kliknutím na značku zavření podokno zavřete.
- Tažením úchytu podokno přesunete.
- Dvojitým kliknutím na úchyt podokno zvětšíte.

<kbd>⌘</kbd><kbd>W</kbd> zavře podokno, ve kterém jste. Když je to poslední podokno, zavře se s ním i panel. Pokud v něm ještě běží příkaz, Zembil se nejdřív zeptá: chcete-li ho přesto zavřít, stiskněte během několika sekund znovu <kbd>⌘</kbd><kbd>W</kbd> (nebo znovu klikněte na značku zavření).

## Přetahování

Během tažení skleněná deska ukazuje, kam podokno nebo panel půjde, a její popisek říká, co se stane.

**Přetažení panelu** na terminál:

- Nad polovinu podokna: **Rozdělit vlevo**, **Rozdělit vpravo**, **Rozdělit nahoru** nebo **Rozdělit dolů**.
- Podél vnějšího okraje celého rozvržení: **Rozdělit úplně vlevo**, **Rozdělit úplně vpravo**, **Rozdělit úplně nahoře** nebo **Rozdělit úplně dole**.

Puštěný panel se připojí k zobrazenému panelu i se svými podokny. Když vezmete panel, který je zobrazený, okno ukáže panel, který jste používali před ním, abyste ho mohli pustit na něj. Když jediný panel přetáhnete sám na sebe, zůstane, a tam, kam jste ho pustili, se otevře nový shell.

**Přetažení podokna** za jeho úchyt:

- Nad polovinu jiného podokna: **Přesunout vlevo**, **Přesunout vpravo**, **Přesunout nahoru** nebo **Přesunout dolů**.
- Podél vnějšího okraje: **Úplně vlevo**, **Úplně vpravo**, **Úplně nahoru** nebo **Úplně dolů**.
- Nad střed jiného podokna: **Prohodit**.
- Na řadu panelů: z podokna se stane samostatný panel. Poslední podokno panelu ho takto opustit nemůže.

Přesuny, které by nic nezměnily, a rozdělení bez místa se nenabízejí. Když pustíte jinde, podokno nebo panel odletí zpět.

## Hotová rozvržení

Osm rozvržení uspořádá zobrazený panel do pevného tvaru jedním krokem:

| Klávesy | Rozvržení |
|---|---|
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>1</kbd> | 2 sloupce |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>2</kbd> | 3 sloupce |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>3</kbd> | 4 čtvrtiny |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>4</kbd> | 3 nahoře, 3 dole |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>5</kbd> | Půlka vlevo, 2 vpravo |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>6</kbd> | Půlka vlevo, 3 vpravo |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>7</kbd> | Půlka nahoře, 2 dole |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>8</kbd> | Půlka nahoře, 3 dole |

Můžete také kliknout na panel pravým tlačítkem: obrázky **Rozvržení** jsou dole v jeho nabídce. Najeďte na jeden a uvidíte jeho název a klávesy. Rozvržení, pro která v okně není místo, jsou ztlumená a jejich klávesy jen pípnou.

Vaše podokna zaplní místa rozvržení popořadě a do prázdných míst přijdou nové shelly. Pokud máte víc podoken než míst, o poslední místo se podělí zbytek. Rozvržení je jen výchozí bod: potom můžete jako obvykle táhnout, rozdělovat a zavírat.

Když táhnete panel nebo podokno, objeví se police **Předvolená rozvržení**. Pusťte na jedno z jejích míst a panel se uspořádá do toho rozvržení, s tím, co jste táhli, na tomto místě.

## Související

- [Panely](/docs/tabs/)
- [Klávesové zkratky](/docs/shortcuts/)
- [Přehled agentů](/docs/agents-dashboard/) se otevírá jako samostatné podokno vedle vašich shellů.
