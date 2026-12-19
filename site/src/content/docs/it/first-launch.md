---
title: Primo avvio e tour
description: Cosa succede la prima volta che apri Zembil e come il breve tour ti fa fare un giro.
section: start
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tour.md; preview/Sources/TourKit; preview/Sources/tour-demo/main.swift.
Pictures: tour-first (how to make them: site/PICTURES.md).
Checked against the code: TourStrings.swift (every label), TourGuide.Timing (1 s settle, 3 s / 6 s idle, 8 s aside doubling
to 60 s, 3 h Later), TourTask.isOffered (the island task only with a notch or the capsule), AppController+Tour.swift
(bottom right, bottom left beside the settings, 14 pt inset), TourDirector.launch(atLogin:), StatusMenu (Zembil Tour),
ZembilMenuStrings.tour and SettingsKitStrings.tour ("Tour"). main.swift: accessory app, no Dock icon.
-->

## La prima volta che apri Zembil

Zembil vive nella barra dei menu. Non ha un’icona nel Dock né una finestra normale: il terminale è un pannello che scende dall’alto dello schermo.

La prima volta che lo apri, il pannello scende da solo, una volta sola, e una piccola nota di vetro nel suo angolo in basso a destra dice **Ti diamo il benvenuto in Zembil**. Quella nota è l’inizio del tour.

![La prima nota del tour nell’angolo in basso a destra del pannello: Ti diamo il benvenuto in Zembil, premi F1 per nascondere il pannello, con il pipistrello appeso a sinistra e una fila di puntini](/img/docs/it/tour-first.webp "Il tour inizia dal tasto che mostra e nasconde Zembil.")

Dopo di che, Zembil non ti disturba. Quando si apre al login, il pannello non scende e non compare nessuna nota: il tour aspetta che tu apra il pannello. Se vuoi che Zembil parta insieme al Mac, attiva **Apri al login** in Impostazioni → **Generali**.

> [!TIP]
> <kbd>F1</kbd> mostra e nasconde il pannello. Se al primo avvio di Zembil un’altra app usa già F1, Zembil prende <kbd>F2</kbd> e te lo dice. Per cambiare tasto, vedi [Il tasto globale](/docs/global-key/).

## Il tour

Il tour insegna facendo. Ogni nota ti chiede una piccola cosa e viene spuntata quando la fai davvero nell’app, non quando fai clic sulla nota. Segue un breve "Bene." o "Ottimo lavoro." e la nota successiva arriva quando sei pronto. Una fila di puntini mostra a che punto sei.

| Nota | Cosa fare |
|---|---|
| **Nascondi e richiama** (la primissima volta, **Ti diamo il benvenuto in Zembil**) | Premi il tasto globale (<kbd>F1</kbd>) per nascondere il pannello, poi premilo di nuovo. |
| **Nuova scheda** | Premi <kbd>⌘</kbd><kbd>T</kbd> o fai clic su **+** accanto alle schede. |
| **Sposta una scheda** | Trascina una scheda a sinistra o a destra lungo la fila. |
| **Dividi la vista** | Trascina una scheda sul bordo destro del terminale o premi <kbd>⌘</kbd><kbd>D</kbd>. |
| **Fai spazio** | Trascina la linea tra due riquadri o il bordo inferiore del pannello. |
| **Dai un nome a una scheda** | Fai doppio clic su una scheda e digita un nome. |
| **Quanto consuma una scheda?** | Tieni il puntatore sul piccolo indicatore di una scheda. |
| **Il notch fa da sentinella** | Nascondi il pannello, poi fai clic sull’isola nel notch. |
| **Apri le impostazioni** | Premi <kbd>⌘</kbd><kbd>,</kbd> o fai clic sull’ingranaggio. |
| **Scegli un tema** | Scegli un tema qualsiasi nelle impostazioni. |
| **Conosci gli altri** | Scegli un’altra mascotte o rendila più vivace. |

Sono undici compiti su un Mac con il notch. Se nessuno dei tuoi schermi ha il notch, il compito dell’isola si chiama **La barra dei menu fa da sentinella** e ti chiede invece di fare clic sulla capsula al centro della barra dei menu. Se hai disattivato quella capsula, il compito viene saltato. Altro sull’isola: [Il notch e le mascotte](/docs/notch/).

Se fai un compito prima che arrivi la sua nota, il tour lo spunta in silenzio e lo salta. Quando hai fatto tutto, un’ultima nota dice **Tutto pronto**: fai clic su **Chiudi** o continua semplicemente a lavorare.

## Il tour non ti intralcia mai

- La nota non prende mai la tastiera e non copre mai quello che scrivi.
- Se ne va appena scrivi in una shell o parte un comando, e nessuna nota arriva mentre un comando è in esecuzione. Torna dopo un momento di calma: circa 8 secondi la prima volta, di più ogni volta che ha dovuto andarsene, fino a un minuto.
- Le impostazioni si aprono in una finestra loro, quindi la nota resta dov’è, in basso a destra nel pannello.
- Le note compaiono solo quando il pannello è abbassato. I tuoi progressi vengono salvati, quindi il tour riprende da dove l’hai lasciato, anche dopo che sei uscito da Zembil.

## Più tardi e Non mostrare più

Ogni nota tranne l’ultima ha due pulsanti:

- **Più tardi** nasconde il tour per tre ore o fino al prossimo avvio di Zembil.
- **Non mostrare più** lo chiude per sempre. Puoi comunque riaprirlo tu (vedi sotto).

## Rifai il tour

Ognuna di queste voci mostra subito la nota successiva:

- **Tour** in fondo alla barra laterale delle impostazioni.
- **Tour** nel piè di pagina del pannello di Zembil nella barra dei menu (fai clic sull’icona di Zembil nella barra dei menu).
- **Tour di Zembil** nel menu che ottieni facendo clic con il tasto destro o Ctrl-clic sull’icona di Zembil.

Se avevi completato tutti i compiti, il tour ricomincia dall’inizio.
