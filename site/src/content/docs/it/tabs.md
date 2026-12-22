---
title: Schede
description: Apri, sposta, rinomina e chiudi le schede e guarda cosa gira in ognuna.
section: terminal
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tabs.md; docs/v2/resources.md; docs/v2/tools.md; preview/Sources/PanelKit (tab strip); preview/Sources/ResourceKit; preview/Sources/TerminalPreview/AppController.swift (handleShortcut).
Pictures: tabs-strip, resources-card (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): newTab opens in the focused shell's folder (OSC 7) or home, right after the current tab (AppController+Tabs);
⌘1–⌘9 select tab 1–9; ⌃⇥/⇧⌘] and ⌃⇧⇥/⇧⌘[ wrap around; the tab menu (AppController+Menu); a ring only for OSC 9;4 progress or an agent's
"working" report, ✓/✕ only for commands that ran at least the notch's Minimum time while the tab was not seen (SessionKit/TabActivity);
close asks again for running commands (4 s for ⌘W and clicks, 5 s for key groups, 10 s for menu items); resource gauge rules and the
heavy gate (ResourceKit/ResourceUse.swift HeavyGate: 0.9 core or 4 GB for 10 s, below 0.7 core and 3.2 GB for 5 s); looks every 5 s while
the panel shows, every second with the card open, none while hidden.
-->

## Apri una scheda

Premi <kbd>⌘</kbd><kbd>T</kbd> o fai clic su **+** accanto alle schede. **Nuova scheda** si trova anche nel menu contestuale di una scheda e nel pannello di Zembil nella barra dei menu, che mostra anche Zembil.

La nuova scheda si apre subito dopo quella in cui ti trovi, nella stessa cartella della sua shell. Quando Zembil non conosce quella cartella, la scheda parte dalla tua cartella Inizio.

![Una fila di sei schede, ognuna con un piccolo segno per ciò che gira al suo interno, come un agente, un editor o un anello che gira per un test in corso](/img/docs/tabs-strip.webp "Ogni scheda mostra cosa gira al suo interno.")

## Spostati tra le schede

| Tasti | Scheda |
|---|---|
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | Dalla prima alla nona scheda |
| <kbd>⌃</kbd><kbd>⇥</kbd> o <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | La scheda successiva |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> o <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | La scheda precedente |

Successiva e precedente girano in tondo: dopo l’ultima scheda viene la prima.

Le schede si restringono man mano che ne apri altre. Quando diventerebbero troppo strette, la fila scorre invece. Scorrila con la rotella del mouse o con il trackpad; i bordi sfumano dove ci sono altre schede. Compare un pulsante con il numero delle schede: apre **Tutte le schede**, un elenco di tutte le schede raggruppate per quello che stanno facendo (**In attesa di te**, **In esecuzione**, **Finito** e **Altro**). Il pulsante riceve un segno quando una scheda che non vedi ti aspetta o ha avuto un errore.

Anche il pannello di Zembil nella barra dei menu elenca le tue schede. Fai clic su una per mostrare Zembil su quella scheda.

## Riordina e trascina fuori

Trascina una scheda lungo la fila per spostarla; le altre schede si fanno da parte. Premi <kbd>Esc</kbd> durante il trascinamento per rimetterla a posto.

Trascina una scheda in basso, fuori dalla fila, e diventa un piccolo gettone che segue il puntatore. Rilasciala sul terminale per unirla alla scheda sullo schermo come divisione: [Divisioni e layout](/docs/splits/). Una scheda che è l’unica non può essere trascinata fuori.

## Rinomina una scheda

Fai doppio clic sul titolo di una scheda, oppure fai clic con il tasto destro sulla scheda e scegli **Rinomina…**. Digita il nome e premi <kbd>Return</kbd>; anche <kbd>Tab</kbd> o un clic altrove lo salvano. <kbd>Esc</kbd> lascia il titolo precedente.

Il nome resta finché non chiudi la scheda e lo usano anche il notch, l’elenco **Tutte le schede** e il pannello della barra dei menu. Per tornare al titolo automatico, cancella il nome oppure scegli **Ripristina nome automatico** nel menu della scheda.

Cosa mostra il titolo automatico (il programma, la cartella, il percorso) lo scegli tu: [Titolo della scheda](/docs/themes/#titolo-della-scheda).

## Cosa mostra una scheda

A sinistra di ogni scheda c’è un piccolo segno:

- **Il segno dello strumento** mentre al suo interno gira uno strumento che Zembil conosce: Claude Code, Codex, npm, cargo, docker, kubectl, ssh, git, vim e molti altri. Vedi [Claude Code e altri agenti](/docs/ai-agents/).
- **Un anello** mentre un programma segnala il suo avanzamento (l’anello si riempie) o un agente come Claude Code è al lavoro (l’anello gira).
- **Un punto interrogativo** quando un programma ti aspetta, per esempio un agente che chiede conferma. La parola "in attesa" compare a destra nella scheda.
- **Un segno di spunta** o **una croce** quando il turno di un agente o un comando è finito bene o con un errore mentre non guardavi la scheda. Un comando conta solo se è durato almeno la **Durata minima** (Impostazioni → **Notch**, 10 secondi se non la cambi). Il segno sparisce quando apri la scheda.

Un punto a destra significa che un programma ha suonato il campanello o inviato un avviso mentre non guardavi la scheda. Una scheda che contiene una divisione mostra un piccolo segno di riquadro accanto al titolo, e i suoi segni parlano per il riquadro più urgente: prima quello che ti aspetta, poi quello con un errore, poi quello al lavoro.

Tieni il puntatore su una scheda per vedere il titolo completo, la cartella e il comando che ci gira. Quando nella scheda gira un agente, la prima riga ne dice anche il nome.

## Risorse

Un piccolo indicatore su una scheda mostra quanto lavorano i suoi programmi. Tieni il puntatore sull’indicatore, oppure fai clic con il tasto destro sulla scheda e scegli **Risorse…**, e si apre una card con:

- la CPU dell’ultimo minuto come linea, e quella attuale come numero grande (**Inattivo** quando niente lavora);
- la memoria, lo stesso valore che mostra Monitoraggio Attività;
- la GPU, quando la scheda ne usa;
- il numero di processi, il comando in esecuzione e da quanto tempo, e i processi che consumano di più;
- una riga per riquadro, quando la scheda contiene una divisione.

![La card delle risorse di una scheda: CPU dell’ultimo minuto, memoria, processi e i più impegnati tra loro](/img/docs/it/resources-card.webp "Risorse…")

La card si chiude quando il puntatore la lascia. Fai clic sull’indicatore per tenerla aperta; fai clic fuori, di nuovo sull’indicatore o premi <kbd>Esc</kbd> per chiuderla.

L’indicatore di solito compare sulla scheda in cui ti trovi e su quella sotto il puntatore. Una scheda i cui programmi usano circa un intero core della CPU, o più di 4 GB di memoria, per 10 secondi riceve un indicatore ambra, ovunque si trovi nella fila. Torna grigio quando restano sotto 0,7 core e 3,2 GB per 5 secondi. Sulle schede strette l’indicatore compare solo quando è ambra, e su quelle molto strette per niente; in quel caso apri la card dal menu della scheda.

Zembil misura solo mentre vedi il pannello: ogni 5 secondi, e ogni secondo mentre una card è aperta. I processi che girano come amministratore (`sudo`) non si possono misurare; la card dice quanti sono. Non c’è un pulsante per fermare un processo.

## Chiudi le schede

| Tasti | Cosa si chiude |
|---|---|
| <kbd>⌘</kbd><kbd>W</kbd> | Il riquadro in cui ti trovi; con l’ultimo riquadro, la scheda |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Tutte le altre schede |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | Le schede a destra |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Le schede a sinistra |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Tutte le schede |

Puoi anche fare clic sulla **✕** che compare su una scheda sotto il puntatore, fare clic sulla scheda con il tasto centrale del mouse o usare il suo menu contestuale: **Chiudi scheda**, **Chiudi le altre schede**, **Chiudi le schede a destra**, **Chiudi le schede a sinistra** e **Chiudi tutte le schede**.

Se in ciò che chiudi gira ancora un comando, per ora non si chiude nulla. Una breve nota nomina il comando, per esempio "“npm run dev” è in esecuzione. Per chiuderlo, premi di nuovo ⌘W." Ripeti la stessa azione entro pochi secondi per chiuderlo comunque.

Quando chiudi l’ultima scheda, il pannello sale e una scheda nuova ti aspetta per la volta successiva.
