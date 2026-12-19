---
title: Divisioni e layout
description: Dividi una scheda in riquadri, spostati tra loro e scegli un layout già pronto.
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

Una scheda può contenere più terminali affiancati o uno sopra l’altro. Ognuno è un **riquadro**. Un nuovo riquadro parte dalla cartella del riquadro in cui ti trovavi.

![Una scheda divisa in tre riquadri: uno a sinistra, due impilati a destra](/img/docs/split-layout.webp "Tre riquadri in una scheda.")

## Dividi

- <kbd>⌘</kbd><kbd>D</kbd> divide a destra il riquadro in cui ti trovi.
- <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> lo divide in basso.
- Il pulsante di divisione in alto a destra nel pannello fa lo stesso. Fai clic per dividere a destra; tieni premuto <kbd>⌥</kbd> e diventa **Dividi in basso**.
- Trascina una scheda sul terminale per unirla alla scheda sullo schermo, divisioni comprese. Vedi [Trascina e rilascia](#trascina-e-rilascia) più sotto.

Ogni riquadro mantiene almeno 20 colonne e 4 righe. Quando non c’è spazio per un altro, Zembil emette un bip e non cambia nulla. Ingrandisci il pannello o chiudi prima un riquadro.

## Spostati tra i riquadri

| Tasti | Cosa fanno |
|---|---|
| <kbd>⌘</kbd><kbd>]</kbd> | Riquadro successivo |
| <kbd>⌘</kbd><kbd>[</kbd> | Riquadro precedente |
| <kbd>⌥</kbd><kbd>⌘</kbd> e una freccia | Il riquadro da quel lato |

Puoi anche fare clic su un riquadro. Il riquadro che ha la tastiera mostra una barretta discreta in alto al centro.

> [!NOTE]
> I tasti delle parentesi quadre funzionano in base alla loro posizione sulla tastiera, non al carattere che scrivono. Su una tastiera italiana sono <kbd>+</kbd> ed <kbd>è</kbd>, quindi <kbd>⌘</kbd><kbd>+</kbd> è il riquadro successivo. Impostazioni → **Tasti** mostra questi tasti come sono sulla tua tastiera.

## Ridimensiona i riquadri

- Trascina la linea tra due riquadri. Si aggancia leggermente al centro e agli altri divisori allineati; tieni premuto <kbd>⌘</kbd> mentre trascini per disattivare l’aggancio. Premi <kbd>Esc</kbd> durante il trascinamento per rimettere tutto com’era.
- <kbd>⌃</kbd><kbd>⌘</kbd> e una freccia spostano il bordo del riquadro in cui ti trovi.
- Fai doppio clic su un divisore per dividere equamente la sua riga o colonna.
- <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> dà lo stesso spazio a ogni riquadro della scheda.

Quando un riquadro raggiunge la dimensione minima, spinge avanti quello successivo, e tornano indietro quando trascini dall’altra parte.

## Ingrandisci un riquadro

<kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> fa riempire l’intera scheda al riquadro in cui ti trovi. Premilo di nuovo per far tornare gli altri. Mentre un riquadro è ingrandito, quando muovi il puntatore compare in alto a destra una piccola mappa del layout; fai clic per tornare indietro.

Puoi anche fare doppio clic sulla maniglia di un riquadro (vedi sotto).

## La maniglia e il segno di chiusura

Porta il puntatore in alto al centro di un riquadro e compare una piccola maniglia, con un segno di chiusura alla sua sinistra. Una scheda con un solo riquadro non ha né l’una né l’altro.

- Fai clic sul segno di chiusura per chiudere quel riquadro.
- Trascina la maniglia per spostare il riquadro.
- Fai doppio clic sulla maniglia per ingrandire il riquadro.

<kbd>⌘</kbd><kbd>W</kbd> chiude il riquadro in cui ti trovi. Quando è l’ultimo riquadro, si chiude anche la scheda. Se lì gira ancora un comando, Zembil prima chiede: premi di nuovo <kbd>⌘</kbd><kbd>W</kbd> (o fai di nuovo clic sul segno di chiusura) entro pochi secondi per chiuderlo comunque.

## Trascina e rilascia

Mentre trascini, una lastra di vetro mostra dove andrà il riquadro o la scheda, e la sua etichetta dice cosa succederà.

**Trascinando una scheda** sul terminale:

- Sopra una metà di un riquadro: **Dividi a sinistra**, **Dividi a destra**, **Dividi in alto** o **Dividi in basso**.
- Lungo il bordo esterno dell’intero layout: **Dividi tutto a sinistra**, **Dividi tutto a destra**, **Dividi in cima** o **Dividi in fondo**.

La scheda che rilasci si unisce alla scheda sullo schermo con i suoi riquadri. Quando prendi la scheda che è sullo schermo, il pannello mostra la scheda che usavi prima, così puoi rilasciarla su quella. Se trascini l’unica scheda su se stessa, resta lì e si apre una nuova shell dove l’hai rilasciata.

**Trascinando un riquadro** per la sua maniglia:

- Sopra la metà di un altro riquadro: **Sposta a sinistra**, **Sposta a destra**, **Sposta su** o **Sposta giù**.
- Lungo il bordo esterno: **Sposta tutto a sinistra**, **Sposta tutto a destra**, **Sposta in cima** o **Sposta in fondo**.
- Sopra il centro di un altro riquadro: **Scambia**.
- Sulla fila delle schede: il riquadro diventa una scheda a sé. L’ultimo riquadro di una scheda non può lasciarla in questo modo.

Gli spostamenti che non cambierebbero nulla e le divisioni senza spazio non vengono proposti. Rilascia in qualsiasi altro punto e il riquadro o la scheda tornano al loro posto.

## Layout già pronti

Otto layout danno alla scheda sullo schermo una forma fissa in un solo passaggio:

| Tasti | Layout |
|---|---|
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>1</kbd> | 2 colonne |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>2</kbd> | 3 colonne |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>3</kbd> | 4 quarti |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>4</kbd> | 3 sopra, 3 sotto |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>5</kbd> | Metà sinistra, 2 a destra |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>6</kbd> | Metà sinistra, 3 a destra |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>7</kbd> | Metà superiore, 2 sotto |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>8</kbd> | Metà superiore, 3 sotto |

Puoi anche fare clic con il tasto destro su una scheda: le immagini di **Layout** si trovano in fondo al suo menu. Punta su una per vederne nome e tasti. I layout per cui non c’è spazio nel pannello sono attenuati e i loro tasti emettono solo un bip.

I tuoi riquadri riempiono in ordine i posti del layout e i posti vuoti ricevono nuove shell. Se hai più riquadri che posti, l’ultimo posto viene condiviso tra quelli rimasti. Un layout è solo un punto di partenza: dopo puoi trascinare, dividere e chiudere come al solito.

Mentre trascini una scheda o un riquadro, compare una mensola di **Layout predefiniti**. Rilascia su uno dei suoi posti per disporre la scheda in quel layout, con ciò che hai trascinato in quel posto.

## Vedi anche

- [Schede](/docs/tabs/)
- [Abbreviazioni da tastiera](/docs/shortcuts/)
- La [dashboard degli agenti](/docs/agents-dashboard/) si apre come riquadro a sé accanto alle tue shell.
