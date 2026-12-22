---
title: Il pannello
description: Dove scende il pannello, quanto è grande e come ridimensionarlo.
section: terminal
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2.md (panel); preview/Sources/PanelKit; preview/Sources/SettingsKit (Panel section).
Pictures: settings-panel (how to make them: site/PICTURES.md).
-->

Il pannello è la finestra di Zembil: una lastra di vetro che scende dall’alto dello schermo con dentro le tue schede. Fluttua sopra le altre finestre, in ogni Spazio, anche sopra le app a tutto schermo.

## Mostra e nascondi

- Premi <kbd>F1</kbd> in qualsiasi app. Premilo di nuovo per nascondere il pannello. Per usare un altro tasto, vedi [Il tasto globale](/docs/global-key/).
- Oppure fai clic sull’elemento di Zembil nella barra dei menu e poi su **Mostra Zembil** (**Nascondi Zembil** quando il pannello è abbassato). Un clic con il tasto destro sull’elemento apre il menu classico, con **Mostra pannello** e **Nascondi pannello**.

Il pannello resta abbassato finché non lo nascondi. Un clic su un’altra app non lo nasconde, e un clic accanto al pannello va alla finestra sottostante.

Mostrare il pannello non rende Zembil l’app attiva. Il pannello prende la tastiera, ma l’app in cui stavi lavorando resta in primo piano e mantiene la sua barra dei menu.

Se chiudi l’ultima scheda, il pannello sparisce con lei. La prossima volta che scende, trovi una scheda nuova ad aspettarti.

## Su quale schermo

Il pannello scende sullo schermo in cui si trova il puntatore. Per spostarlo su un altro schermo, nascondilo, porta lì il puntatore e premi di nuovo <kbd>F1</kbd>.

Le dimensioni vengono salvate come porzione dello schermo, quindi la stessa impostazione va bene sia per lo schermo di un portatile sia per un monitor grande.

## Alto, Centro o Intero

Il pannello ha tre posizioni. Ognuna ricorda le proprie dimensioni e il proprio posto.

| Posizione | Dove si trova | Dimensioni iniziali |
|---|---|---|
| **Alto** | Appeso sotto la barra dei menu | Tutta la larghezza, circa due terzi dell’altezza |
| **Centro** | Al centro dello schermo | 72% della larghezza, 70% dell’altezza |
| **Intero** | Riempie lo schermo sotto la barra dei menu | Tutto lo spazio |

Per cambiare, fai clic sul pulsante della posizione nella barra superiore del pannello (il suggerimento dice **Posizione e dimensioni**). Si aprono tre piccoli schermi: fai clic su uno o spostati tra loro con <kbd>←</kbd> e <kbd>→</kbd>. <kbd>Return</kbd> o <kbd>Esc</kbd> li chiudono. Il pannello scivola nella nuova posizione.

Puoi scegliere la posizione anche in Impostazioni → **Pannello**.

## Ridimensiona a mano

Porta il puntatore sul bordo sinistro o destro, sul bordo inferiore o su un angolo inferiore. Una piccola goccia di vetro mostra dove puoi afferrare. Trascinala.

- Si muove il lato che trascini, l’altro resta dov’è: il pannello può quindi stare a sinistra o a destra dello schermo. Al centro dello schermo si aggancia, così è facile centrarlo. Tieni premuto <kbd>⌥</kbd> per muovere i due lati insieme. In **Centro** il bordo superiore e quello inferiore si muovono sempre insieme.
- L’altezza cambia per righe di testo intere, così nessuna riga viene tagliata a metà.
- Mentre trascini, un indicatore mostra quante colonne e righe ci stanno.
- Il pannello più piccolo è il 28% dello schermo in ogni direzione e mai meno di 40 colonne × 6 righe. Il più grande è l’intero schermo sotto la barra dei menu, senza il Dock se è sempre visibile.
- Trascina il bordo inferiore di **Intero** e diventa **Alto**, con la stessa larghezza.
- Fai doppio clic sul bordo inferiore per passare a **Intero**. Fai di nuovo doppio clic per tornare ad **Alto**.

## Impostazioni → Pannello

Premi <kbd>⌘</kbd><kbd>,</kbd> e scegli **Pannello**. Tutto cambia subito, sotto i tuoi occhi.

![La sezione Pannello delle impostazioni: uno schermo in miniatura con il pannello, la scelta tra Alto, Centro e Intero, i cursori Larghezza, Altezza e Angoli, i tre sfondi e il cursore Opacità](/img/docs/it/settings-panel.webp "Impostazioni → Pannello")

- **Posizione e dimensioni** è una miniatura del tuo schermo con sopra il pannello. Accanto alla didascalia vedi quante colonne e righe ci stanno. Trascina i bordi del pannello in miniatura per ridimensionarlo, oppure trascina il pannello in alto o in basso per spostarlo tra **Alto**, **Centro** e **Intero**.
- **Posizione** passa tra **Alto**, **Centro** e **Intero**.
- **Larghezza** e **Altezza** mostrano le dimensioni in punti su questo schermo. Tendono leggermente verso metà dimensione, dimensione piena e la dimensione iniziale della posizione.
- **Angoli** imposta quanto sono arrotondati gli angoli del pannello, da 14 a 34 pt (26 all’inizio).

> [!TIP]
> Fai doppio clic su un cursore per riportarlo al valore iniziale. Fai clic sul numero accanto per digitare un valore.

## Sfondo e opacità

**Sfondo** decide cosa si vede attraverso il pannello:

- **Vetro**: vetro trasparente. Si vede la scrivania.
- **Sfocato** (predefinito): si vede la scrivania, sfocata.
- **Opaco**: il colore proprio del tema. Non si vede nulla attraverso.

**Opacità** imposta quanto lo sfondo del tema copre il vetro o la sfocatura, dal 50% al 100% (80% all’inizio). Valori più bassi lasciano passare più scrivania. Con **Opaco** non c’è nulla da impostare, quindi il cursore sparisce.

**Contrasto del testo** ti dice quanto è leggibile il testo con dietro la scrivania più difficile: bianco dietro un tema scuro, nero dietro uno chiaro. Sotto 7:1 compare un segnale di avviso. Alza **Opacità** o scegli **Opaco** per rendere il testo più leggibile.

Tema, font e dimensione del testo sono in Impostazioni → **Aspetto**: vedi [Temi e aspetto](/docs/themes/).
