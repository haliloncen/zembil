---
title: Impostazioni
description: Apri le impostazioni, orientati al loro interno e portale su un altro Mac.
section: app
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/settingswindow.md; docs/v2/settings.md; preview/Sources/SettingsKit; preview/Sources/LoginItemKit; preview/Sources/LocaleKit.
Pictures: settings-general (how to make them: site/PICTURES.md).
-->

Le impostazioni di Zembil si aprono in una finestra tutta loro, con le sezioni in una barra laterale a sinistra. Non c’è un pulsante Salva: ogni modifica vale subito, e la vedi mentre la fai.

## Apri le impostazioni

- Premi <kbd>⌘</kbd><kbd>,</kbd> mentre il pannello è abbassato.
- Oppure fai clic sull’ingranaggio nella barra superiore del pannello.
- Oppure fai clic sull’elemento di Zembil nella barra dei menu e scegli **Impostazioni**.

La finestra delle impostazioni è indipendente: aprirla non fa scendere il pannello, e il pannello si nasconde e torna secondo le sue regole mentre la finestra resta aperta. La finestra si apre sullo schermo su cui stai lavorando, sulla sezione scelta l’ultima volta, e ricorda la sua dimensione. Zembil continua a non avere un’icona nel Dock: se la finestra finisce dietro altre app, l’ingranaggio, <kbd>⌘</kbd><kbd>,</kbd> o **Impostazioni** la riportano davanti.

Chiudila con il pulsante rosso, con <kbd>⌘</kbd><kbd>W</kbd> o con <kbd>Esc</kbd>. La finestra è chiara o scura come è impostato il tuo Mac; il colore d’accento dei controlli viene dal tema del terminale.

## Le sezioni

Fai clic su una sezione nella barra laterale, muoviti lì con le frecce, oppure premi da <kbd>⌘</kbd><kbd>1</kbd> a <kbd>⌘</kbd><kbd>9</kbd>:

| ⌘ | Sezione | Cosa contiene | Altro |
|---|---|---|---|
| ⌘1 | **Aspetto** | Tema, font, dimensione del testo, interlinea, titolo della scheda | [Temi e aspetto](/docs/themes/) |
| ⌘2 | **Pannello** | Posizione, dimensioni, angoli, sfondo, opacità | [Il pannello](/docs/panel/) |
| ⌘3 | **Tasti** | Il tasto globale e le abbreviazioni proprie dell’app | [Il tasto globale](/docs/global-key/), [Abbreviazioni da tastiera](/docs/shortcuts/) |
| ⌘4 | **Notch** | Cosa mostra l’isola, le mascotte | [Il notch e le mascotte](/docs/notch/) |
| ⌘5 | **Suoni** | Un suono per ogni evento, il volume | [Suoni](/docs/sounds/) |
| ⌘6 | **Link intelligenti** | Percorsi e link intelligenti, suggerimenti, ⌘-clic su una cartella, l’editor per ⌘O | [Percorsi e link intelligenti](/docs/smart-paths/) |
| ⌘7 | **Account Claude** | Cambio account, le card degli account, l’elemento nella barra dei menu, il cambio automatico e le sue regole | [Account Claude](/docs/claude-accounts/) |
| ⌘8 | **Generali** | Lingua, apertura al login | Qui sotto |
| ⌘9 | **Info** | Versione, aggiornamenti e ringraziamenti | [Aggiornamenti](/docs/updates/) |

In fondo alla barra laterale, visibili da ogni sezione: **Esporta** e **Importa** (vedi sotto) e **Tour**, che fa ripartire il tour.

> [!TIP]
> <kbd>Tab</kbd> passa da un controllo all’altro. Su un cursore, i tasti freccia lo spostano, un doppio clic lo riporta al valore iniziale e un clic sul suo numero ti permette di digitarne uno.

## Generali

![La sezione Generali della finestra delle impostazioni, con Lingua e Apri al login](/img/docs/it/settings-general.webp "Impostazioni → Generali")

- **Lingua**: **Sistema** segue la lingua del tuo Mac, oppure scegli una delle 20 lingue di Zembil. La nuova lingua compare alla prossima apertura di Zembil: Zembil non si riavvia mai da solo, perché uscire fermerebbe i comandi in esecuzione nelle tue schede.
- **Apri al login**: avvia Zembil quando fai il login sul Mac. Vedi sotto.

Le scelte sugli aggiornamenti non sono qui ma in **Info**: vedi [Aggiornamenti](/docs/updates/).

## Apri al login

Attiva **Apri al login** e Zembil si avvia quando fai il login sul Mac. Si avvia in silenzio: sullo schermo non compare nulla, il suo elemento aspetta nella barra dei menu e <kbd>F1</kbd> funziona come al solito. L’interruttore è disattivato finché non lo attivi.

L’interruttore mostra quello che dice macOS, non un’impostazione di Zembil. Se rimuovi Zembil dagli elementi login in Impostazioni di Sistema, anche l’interruttore si disattiva.

A volte macOS vuole che tu autorizzi prima un elemento login. In quel caso l’interruttore resta attivo e dice **In attesa della tua approvazione in Impostazioni di Sistema.** Fai clic su **Apri Elementi login…** e autorizza Zembil nell’elenco che si apre. La riga sparisce appena macOS segnala l’approvazione.

Se macOS rifiuta la modifica, una riga con un segnale di avviso dice **Impossibile aggiungere Zembil agli elementi login.** oppure **Impossibile rimuovere Zembil dagli elementi login.** Riprova con l’interruttore.

## Porta le impostazioni su un altro Mac

Tutte le tue impostazioni stanno in un piccolo file che puoi portare su un altro Mac o tenere come backup.

**Esporta:**

1. Fai clic su **Esporta** in fondo alla barra laterale delle impostazioni.
2. Scegli dove salvare il file. Zembil propone un nome con la data di oggi, come `Impostazioni Zembil 2026-12-18.json`.

**Importa:**

1. Sull’altro Mac, fai clic su **Importa** e scegli il file. Oppure trascina il file dal Finder sulle impostazioni: il bordo si illumina e in fondo compare **Rilascia il file delle impostazioni**.
2. Leggere il file per ora non cambia nulla. Una card mostra cosa cambierebbe il file, come **Tema** Wombat → Nord, e tutto ciò che non si può usare su questo Mac.
3. Fai clic su **Applica** per prendere le impostazioni del file, oppure su **Annulla** per lasciare tutto com’è. Anche chiudere le impostazioni annulla.

Dopo **Applica**, la card dice quante impostazioni sono cambiate e **Annulla** resta disponibile per 20 secondi. **Annulla** ripristina solo ciò che il file ha cambiato: un’impostazione che hai modificato a mano dopo resta dove l’hai messa.

Il file contiene le tue impostazioni e nulla su di te: niente cartelle, niente nomi di schede, niente nome del tuo Mac.

> [!NOTE]
> Quando sull’altro Mac manca qualcosa che il file nomina, quell’impostazione resta com’è e la card lo dice. Per esempio un font che lì non è installato, un suono che non c’è su quel Mac o un tasto globale che il sistema non concede a Zembil.

Zembil legge solo i propri file di impostazioni. Rifiuta un file che non lo è ("Questo non è un file di impostazioni di Zembil.") o che supera 1 MB. Funziona anche un file di una versione più recente di Zembil: vengono lette le impostazioni che questa versione conosce e le altre vengono saltate.

## Cosa non viaggia

Alcune cose appartengono a un solo Mac e restano lì:

- **Lingua**
- **Apri al login**
- I tuoi account Claude salvati e il loro ordine. Le impostazioni degli account in sé, come le regole del cambio automatico, invece viaggiano.
- Le scelte sugli aggiornamenti in **Info**
