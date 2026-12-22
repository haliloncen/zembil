---
title: Abbreviazioni da tastiera
description: Tutti i tasti che Zembil conosce, in un unico posto.
section: app
order: 4
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: preview/Sources/TerminalPreview/AppController.swift (handleShortcut); preview/Sources/TerminalPreview/AppController+Settings.swift; preview/Sources/SplitKit/SplitPreset.swift; docs/v2/smart.md; docs/v2/smartcard.md; docs/v2/zembilpanel.md; docs/v2/hotkey.md.
Checked against the code: handleShortcut (every panel key; digits, brackets and = by position; ⌘O and ⌘Y pass through to
SmartKit), once() (a held key does not repeat; with the settings open ⌘W only closes them), AppController+Tabs (close
rules, 4 s / 5 s second press, new tab after the current one), ChromeView.handleKey (what Esc closes, arrows in the tab
list and position menu), TabNameField (Return/Tab keep, Esc cancels), AppController+Menu (tab menu, close keys shown),
smart.md (⌘ gestures), smartcard.md (card and ⌘Y list keys), zembilpanel.md (menu bar panel keys), agents.md (dashboard
← → Home End), accounts.md (accounts panel keys). No main menu (accessory app): ⌘Q only in the menu bar panel.
-->

I tasti di Zembil funzionano quando il pannello è abbassato e ha la tastiera. I tasti che Zembil non usa passano al terminale e al programma che ci gira, quindi i soliti tasti del terminale, come <kbd>⌘</kbd><kbd>C</kbd> e <kbd>⌘</kbd><kbd>V</kbd> per copiare e incollare, funzionano come ti aspetti.

Apertura, chiusura, divisione e layout non si ripetono se tieni premuti i tasti: <kbd>⌘</kbd><kbd>T</kbd> tenuto premuto apre una scheda, non dieci.

## Ovunque

| Tasti | Cosa fanno |
|---|---|
| <kbd>F1</kbd> | Mostra o nascondi Zembil, da qualsiasi app. È il tasto predefinito; puoi cambiarlo in Impostazioni → **Tasti** ([Il tasto globale](/docs/global-key/)). |

## Il pannello

| Tasti | Cosa fanno |
|---|---|
| <kbd>⌘</kbd><kbd>,</kbd> | Apri la finestra delle impostazioni o portala in primo piano |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd> | Apri la [dashboard degli agenti](/docs/agents-dashboard/) accanto ai tuoi riquadri o chiudila |
| <kbd>Esc</kbd> | Chiudi quello che Zembil ha aperto in primo piano: una card delle risorse fissata, l’elenco delle schede o il menu della posizione. Se di Zembil non c’è nulla di aperto, <kbd>Esc</kbd> va al terminale. |

## Schede

| Tasti | Cosa fanno |
|---|---|
| <kbd>⌘</kbd><kbd>T</kbd> | Nuova scheda, subito dopo quella attuale, nella cartella del riquadro in cui ti trovi |
| <kbd>⌘</kbd><kbd>W</kbd> | Chiudi il riquadro in cui ti trovi; con l’ultimo riquadro, la scheda. Nella dashboard degli agenti, chiudi la dashboard |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Chiudi le altre schede |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | Chiudi le schede a destra |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Chiudi le schede a sinistra |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Chiudi tutte le schede |
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | Vai alle schede da 1 a 9 |
| <kbd>⌃</kbd><kbd>⇥</kbd> o <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | Scheda successiva |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> o <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | Scheda precedente |
| <kbd>↩</kbd> o <kbd>⇥</kbd> | Mentre rinomini una scheda: salva il nome |
| <kbd>Esc</kbd> | Mentre rinomini una scheda: mantieni il nome precedente |

Se in ciò che chiudi gira ancora un comando, Zembil prima chiede e non chiude nulla. Premi di nuovo gli stessi tasti entro pochi secondi per chiuderlo comunque. Quando chiudi l’ultima scheda, il pannello sale e una scheda nuova ti aspetta per la volta successiva.

Nella finestra delle impostazioni, <kbd>⌘</kbd><kbd>W</kbd> o <kbd>Esc</kbd> chiude la finestra, e da <kbd>⌘</kbd><kbd>1</kbd> a <kbd>⌘</kbd><kbd>9</kbd> scelgono una sezione.

## Divisioni

| Tasti | Cosa fanno |
|---|---|
| <kbd>⌘</kbd><kbd>D</kbd> | Dividi a destra |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> | Dividi in basso |
| <kbd>⌘</kbd><kbd>]</kbd> | Riquadro successivo |
| <kbd>⌘</kbd><kbd>[</kbd> | Riquadro precedente |
| <kbd>⌥</kbd><kbd>⌘</kbd> e una freccia | Vai al riquadro da quel lato |
| <kbd>⌃</kbd><kbd>⌘</kbd> e una freccia | Sposta il bordo del riquadro in cui ti trovi |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> | Ingrandisci il riquadro a tutta la scheda o fai tornare gli altri |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> | Dai lo stesso spazio a ogni riquadro |
| <kbd>Esc</kbd> | Mentre trascini un divisore: rimetti tutto com’era |

## Layout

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

Altro su riquadri e layout: [Divisioni e layout](/docs/splits/).

## Percorsi, link e anteprima

Funzionano finché **Percorsi e link intelligenti** è attivo in Impostazioni → **Link intelligenti** (lo è in modo predefinito). Senza <kbd>⌘</kbd>, ogni clic e ogni tasto vanno al programma come al solito. Altro: [Percorsi e link](/docs/smart-paths/) e [L’anteprima](/docs/preview-card/).

| Tasti | Cosa fanno |
|---|---|
| Tieni premuto <kbd>⌘</kbd> | Evidenzia il percorso o il link sotto il puntatore |
| <kbd>⌘</kbd>-clic | Aprilo: un link web nel browser, un’immagine o un PDF in Anteprima, una cartella nel Finder, qualsiasi altro file nell’anteprima |
| <kbd>⌘</kbd>-clic destro | Il menu di Zembil per quell’elemento (Quick Look, Mostra nel Finder, Copia percorso e altro) |
| <kbd>⌥</kbd><kbd>⌘</kbd>-clic | L’anteprima di una cartella, quando ⌘-clic apre le cartelle nel Finder |
| <kbd>⌘</kbd><kbd>O</kbd> | Apri il file sotto il puntatore nel tuo editor, alla sua riga |
| <kbd>⌘</kbd><kbd>Y</kbd> | Elenca tutti i percorsi e i link sullo schermo; premi di nuovo per chiudere l’elenco |

Nell’anteprima, dopo averci fatto clic dentro:

| Tasti | Cosa fanno |
|---|---|
| <kbd>Space</kbd> o <kbd>Esc</kbd> | Chiudi l’anteprima (con un video o un audio, <kbd>Space</kbd> avvia e mette in pausa) |
| <kbd>Space</kbd>, <kbd>←</kbd> <kbd>→</kbd>, <kbd>M</kbd> | Con un video o un audio: avvia e metti in pausa, vai indietro o avanti di 5 secondi, togli l’audio |
| <kbd>↑</kbd> <kbd>↓</kbd>, <kbd>Page Up</kbd> <kbd>Page Down</kbd>, <kbd>Home</kbd> <kbd>End</kbd> | Scorri |
| <kbd>⌘</kbd><kbd>F</kbd> | Cerca |
| <kbd>⌥</kbd><kbd>Z</kbd> | Mandare a capo le righe lunghe o no |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Copia, seleziona tutto |
| <kbd>⌘</kbd><kbd>O</kbd> | Apri il file nel tuo editor |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Mostra il file nel Finder |
| <kbd>⌘</kbd><kbd>W</kbd> | Chiudi l’anteprima (prima di qualsiasi altra cosa) |
| <kbd>⌘</kbd><kbd>S</kbd> | Salva, mentre modifichi |
| <kbd>⌘</kbd><kbd>Z</kbd>, <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> | Annulla, ripeti, mentre modifichi |
| <kbd>Esc</kbd> | Smetti di modificare (Zembil prima chiede se qualcosa non è salvato) |

Finché non fai clic dentro l’anteprima, non riceve nessun tasto: <kbd>Space</kbd>, <kbd>Esc</kbd> e le lettere vanno ancora al programma. Quando ha i tasti, <kbd>↩</kbd> e le lettere la chiudono e passano al programma.

Nell’elenco di <kbd>⌘</kbd><kbd>Y</kbd>:

| Tasti | Cosa fanno |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Scegli una riga |
| <kbd>Space</kbd> | Mostra o nascondi l’anteprima di quella riga |
| <kbd>↩</kbd> | Aprila |
| <kbd>Esc</kbd> | Chiudi l’elenco |

## Menu e pannelli

| Dove | Tasti |
|---|---|
| L’elenco delle schede (**Tutte le schede**, il numero di schede accanto alle schede quando non ci stanno tutte) | <kbd>↑</kbd> <kbd>↓</kbd> per scegliere, <kbd>↩</kbd> per andarci, <kbd>Esc</kbd> per chiudere |
| Il menu della posizione (il pulsante a sinistra dell’ingranaggio) | <kbd>←</kbd> <kbd>→</kbd> per scegliere, <kbd>↩</kbd> o <kbd>Esc</kbd> per chiudere |
| La dashboard degli agenti, quando ha la tastiera (prima fai clic su di essa) | <kbd>←</kbd> <kbd>→</kbd> tra le sue schede, <kbd>Home</kbd> e <kbd>End</kbd> per la prima e l’ultima |
| Il [pannello di Zembil nella barra dei menu](/docs/menu-bar/) | Frecce per muoverti, <kbd>⇥</kbd> e <kbd>⇧</kbd><kbd>⇥</kbd> per passare su tutto, <kbd>↩</kbd> o <kbd>Space</kbd> per scegliere, <kbd>Esc</kbd> per chiudere; <kbd>⌘</kbd><kbd>T</kbd> nuova scheda, <kbd>⌘</kbd><kbd>,</kbd> impostazioni, <kbd>⌘</kbd><kbd>Q</kbd> esci da Zembil |
| Il pannello degli [account Claude](/docs/claude-accounts/) | <kbd>↑</kbd> <kbd>↓</kbd> tra gli account, <kbd>↩</kbd> o <kbd>Space</kbd> per aprire o chiudere una scheda, <kbd>→</kbd> la apre e <kbd>←</kbd> la chiude, <kbd>⇥</kbd> per passare sui controlli, <kbd>Esc</kbd> per tornare indietro o chiudere |

Zembil non ha un menu dell’app. Per uscire, usa **Esci** nel suo pannello della barra dei menu (lì funziona <kbd>⌘</kbd><kbd>Q</kbd>), oppure scegli **Esci da Zembil** nel menu che ottieni facendo clic con il tasto destro sull’icona di Zembil. Se ci sono ancora comandi in esecuzione, Zembil prima chiede.

## Con il mouse

| Cosa fai | Cosa succede |
|---|---|
| Doppio clic su una scheda | La rinomini |
| Clic destro su una scheda | Il menu della scheda, con i layout già pronti in fondo |
| Clic centrale su una scheda | La chiudi |
| <kbd>⌥</kbd>-clic sul pulsante di divisione | Divide in basso invece che a destra |
| Doppio clic su un divisore | Divide equamente la sua riga o colonna |
| Doppio clic sulla maniglia di un riquadro | Ingrandisce il riquadro |

## Tastiere diverse dall’inglese

I tasti numerici, le parentesi quadre e <kbd>=</kbd> funzionano in base alla loro posizione sulla tastiera, non al carattere che scrivono, quindi funzionano con ogni layout. Su una tastiera italiana, <kbd>]</kbd> e <kbd>[</kbd> sono i tasti <kbd>+</kbd> ed <kbd>è</kbd>: <kbd>⌘</kbd><kbd>+</kbd> è il riquadro successivo e <kbd>⇧</kbd><kbd>⌘</kbd><kbd>+</kbd> la scheda successiva.

Le lettere funzionano in base a ciò che scrivono: <kbd>⌘</kbd><kbd>T</kbd> è il tasto che scrive T nel tuo layout.

Impostazioni → **Tasti** elenca i tasti principali, con le parentesi quadre e <kbd>=</kbd> come sono sulla tua tastiera.
