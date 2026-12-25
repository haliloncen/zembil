---
title: L’anteprima
description: Guarda un file senza lasciare il terminale e fai una modifica veloce.
section: terminal
order: 5
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/smartcard.md ("Films and sounds", "PDF and web pages", "Markdown", "Every file in Finder"); preview/Sources/SmartCardKit; preview/Sources/MarkdownKit; preview/Sources/smart-demo/main.swift.
Pictures: smart-card (how to make them: site/PICTURES.md).
-->

Quando un comando o un agente stampa il nome di un file, puoi guardarci dentro senza lasciare il terminale. L’anteprima si apre dentro il pannello, accanto al nome su cui hai fatto clic. Non copre mai quel nome e non cambia mai le dimensioni del terminale.

## Apri l’anteprima

- Fai <kbd>⌘</kbd>-clic su un file stampato da un comando: codice sorgente, testo, Markdown, una tabella, un log. (Le immagini e i PDF si aprono invece in Anteprima di macOS, e i link web nel browser.)
- Una cartella si apre nel Finder quando fai <kbd>⌘</kbd>-clic su di essa. Per vederne il contenuto nell’anteprima, fai <kbd>⌥</kbd><kbd>⌘</kbd>-clic. Oppure imposta **⌘-clic su cartella** su **Mostra l’anteprima** in Impostazioni → **Link intelligenti**, e un semplice <kbd>⌘</kbd>-clic mostra l’anteprima.
- Fai <kbd>⌘</kbd>-clic destro su un file o una cartella e scegli **Quick Look**. (Per immagini e PDF questo menu offre invece **Apri in Anteprima**.)
- <kbd>⌘</kbd><kbd>Y</kbd> elenca tutti i percorsi e i link sullo schermo. Premi <kbd>Space</kbd> per vedere quello scelto nell’anteprima.

![L’anteprima accanto al terminale, con un file TypeScript e i pulsanti Modifica e VS Code nella sua intestazione](/img/docs/it/smart-card.webp "L’anteprima")

Come vengono trovati e controllati i percorsi, e i suggerimenti che vedi quando punti su uno: [Percorsi e link intelligenti](/docs/smart-paths/).

## Cosa mostra l’anteprima

| File | Nell’anteprima |
|---|---|
| Codice e testo | Il testo con i numeri di riga, il codice a colori. Quando il comando indicava una riga (`app.ts:45`), quella riga è evidenziata. |
| Markdown | **Vista** lo mostra formattato, da scorrere e con il testo selezionabile. **Sorgente** mostra il testo. Un file Markdown oltre 2 MB si apre come testo. |
| CSV e TSV | **Vista** mostra una tabella fino a 1.000 righe. **Sorgente** mostra il testo. |
| File oltre 12 MB | Le ultime 5.000 righe, oppure le 5.000 righe intorno alla riga indicata. In sola lettura. |
| Immagini | L’immagine, alla larghezza dell’anteprima. |
| Video e audio | Un lettore con il pulsante di riproduzione, il tempo, una barra per spostarsi con un clic o trascinando, e il pulsante per togliere l’audio. Non parte nulla finché non avvii tu la riproduzione. |
| PDF | Le pagine, da scorrere e ingrandire, con il testo selezionabile. I link web si aprono nel browser. Un PDF protetto chiede la sua password. |
| Pagine web (HTML) | **Vista** mostra la pagina, con pulsanti, moduli e script funzionanti. **Sorgente** mostra il testo. |
| Documenti Office e altri file | Un’anteprima di Quick Look di macOS. |
| Cartelle | Le 12 voci più recenti con dimensione ed età, poi quante altre ce ne sono. I file nascosti vengono esclusi. Fai doppio clic su una voce per aprirla nella stessa anteprima. |

L’anteprima usa il tema e il font del tuo terminale.

Alcune anteprime vengono disegnate fuori da Zembil, da un’estensione Quick Look di macOS o di un’altra app, per esempio per font, archivi o file 3D. Qui non si possono scorrere. Se ci provi, l’anteprima dice **Qui non si può scorrere · Mostra nel Finder**: fai clic su **Mostra nel Finder** nell’intestazione dell’anteprima e apri il file da lì.

## Video e audio

Fai clic sul pulsante di riproduzione o sull’immagine per avviare la riproduzione, e di nuovo per metterla in pausa. Quando l’anteprima ha i tasti, <kbd>Space</kbd> avvia e mette in pausa, <kbd>←</kbd> e <kbd>→</kbd> vanno indietro e avanti di 5 secondi e <kbd>M</kbd> toglie l’audio.

Un video non va mai avanti quando non lo vedi. Quando nascondi il pannello si mette in pausa, e lo ritrovi allo stesso punto quando il pannello torna. Se chiudi l’anteprima si ferma, e così anche se passi a un’altra scheda.

I formati che macOS non sa riprodurre, come WebM e MKV, mostrano invece un’anteprima di Quick Look.

## Markdown

I file Markdown li disegna Zembil stesso. Il testo scorre con la rotella del mouse e il trackpad e, quando l’anteprima ha i tasti, con i tasti indicati più sotto.

- **Le immagini** sul tuo Mac indicate nel testo compaiono al loro posto. Per le immagini su internet l’anteprima dice **Questa pagina carica contenuti da internet**; finché non fai clic su **Carica**, al loro posto vedi le descrizioni.
- **I link** a indirizzi web si aprono nel browser. Un link a un altro file sul tuo disco si apre nell’anteprima.
- **I blocchi di codice** che indicano il loro linguaggio sono a colori. I diagrammi, come Mermaid, e le formule non vengono disegnati: ne vedi il codice.
- **La ricerca di testo** con <kbd>⌘</kbd><kbd>F</kbd> funziona in **Sorgente**.

## Pagine web

Un file HTML sul tuo disco funziona nell’anteprima come in un browser: puoi premere i suoi pulsanti, compilare i suoi moduli e riprodurre i suoi video. Quando il comando indicava una riga (`index.html:42`), l’anteprima si apre a quella riga in **Sorgente**.

- **Niente da internet senza il tuo consenso.** Quando una pagina rimanda a internet, l’anteprima dice **Questa pagina carica contenuti da internet** e non carica nulla finché non fai clic su **Carica**. Una pagina può leggere solo i file della propria cartella.
- **I link** a indirizzi web si aprono nel browser. Un link a un altro file sul tuo disco si apre nell’anteprima.
- **Tasti**: fai clic nella pagina e i tasti passano a lei, così puoi scrivere nei suoi campi. <kbd>Esc</kbd> chiude l’anteprima.

## Dimensione, a capo e posizione

- **Larghezza**: una scheda con testo o codice si apre larga quanto serve alle righe più lunghe del file, fino a circa tre quarti del terminale. Immagini, cartelle e tabelle mantengono la loro dimensione.
- **Righe lunghe**: il pulsante tondo con la freccia di a capo nell’intestazione, oppure <kbd>⌥</kbd><kbd>Z</kbd> quando la scheda ha la tastiera, disattiva e riattiva l’a capo automatico. Senza a capo, le righe lunghe restano intere e scorri in orizzontale. Zembil ricorda la scelta per la scheda successiva.
- **Dimensione**: trascina un bordo o un angolo qualsiasi della scheda. Una scheda di testo o codice che hai ridimensionato mantiene quella dimensione per le successive finché non esci da Zembil.
- **Posizione**: trascina la scheda dalla sua intestazione (non dai pulsanti) per spostarla. Resta lì finché è aperta; la scheda successiva torna accanto al suo nome.

## La digitazione resta nel terminale

L’anteprima non riceve tasti finché non ci fai clic. Fino ad allora tutto ciò che digiti va al programma nel terminale, come prima, e l’intestazione dell’anteprima dice **Tasti al terminale**. Così un’anteprima non prende mai un tasto che Claude Code o la tua shell stavano aspettando.

Fai clic sull’anteprima e la sua intestazione dice **Spazio · Esc chiude**, oppure **Spazio riproduce · Esc chiude** con un video o un audio. (Un’anteprima stretta non ha spazio per queste parole.) Ora i tasti sono dell’anteprima. Finché non stai modificando, fanno questo:

| Tasti | Cosa fanno |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> <kbd>Page Up</kbd> <kbd>Page Down</kbd> <kbd>Home</kbd> <kbd>End</kbd> | Scorri |
| <kbd>⌘</kbd><kbd>F</kbd> | Cerca testo nel file |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Copia, seleziona tutto |
| <kbd>⌥</kbd><kbd>Z</kbd> | Mandare a capo le righe lunghe o no |
| <kbd>⌘</kbd><kbd>O</kbd> | Apri il file nel tuo editor |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Mostra il file nel Finder |
| <kbd>Space</kbd> o <kbd>Esc</kbd> | Chiudi l’anteprima (con un video o un audio, <kbd>Space</kbd> avvia e mette in pausa) |
| <kbd>Return</kbd> o una lettera | Chiudi l’anteprima e passa il tasto al programma |
| <kbd>⌘</kbd><kbd>W</kbd> | Chiudi l’anteprima (non la scheda) |

## Aprilo altrove

I pulsanti nell’intestazione dell’anteprima dipendono dal file:

- **VS Code** (<kbd>⌘</kbd><kbd>O</kbd>) apre il file nel tuo editor, alla riga. Il pulsante mantiene questo nome, ma apre l’editor scelto in **Editor per ⌘O** in Impostazioni → **Link intelligenti**.
- **Apri in Anteprima** per immagini e PDF.
- **Apri nel browser** per le pagine web.
- **Mostra nel Finder** (<kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd>) per tutti i file e le cartelle: un pulsante con queste parole, oppure il pulsante tondo con la cartella accanto a **✕**.
- **✕** chiude l’anteprima.

In un’anteprima stretta i pulsanti mostrano simboli al posto delle parole. Tieni il puntatore su un pulsante per leggere cosa fa.

## Modifica e salva

Per una correzione veloce non ti serve un editor:

1. Fai clic su **Modifica** o fai doppio clic su una riga. Il cursore va a quella riga.
2. Scrivi. Un punto accanto al nome del file indica che ci sono modifiche non salvate.
3. Premi <kbd>⌘</kbd><kbd>S</kbd> o fai clic su **Salva**.

<kbd>⌘</kbd><kbd>Z</kbd> annulla e <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> ripete. Non viene salvato nulla finché non premi <kbd>⌘</kbd><kbd>S</kbd>. <kbd>Esc</kbd> interrompe la modifica e prima chiede, se qualcosa non è salvato.

I file oltre 12 MB sono in sola lettura.

## Quando un agente cambia il file

Gli agenti scrivono spesso nel file che stai guardando. L’anteprima tiene il passo:

- **Nessuna modifica non salvata:** l’anteprima segue il file sul disco ed evidenzia per un attimo la prima riga cambiata (**Aggiornato · riga 12**).
- **Modifiche non salvate:** l’anteprima dice **Modificato sul disco** e offre **Ricarica**. Ricarica carica la nuova versione, e <kbd>⌘</kbd><kbd>Z</kbd> riporta le tue modifiche se le vuoi.
- **Premi comunque Salva:** Zembil non sovrascrive il file più recente. L’anteprima dice **Non salvato: sul disco c’è una versione più recente**. Ricarica, poi rifai la tua modifica.
- **Il file è stato eliminato o spostato:** l’anteprima dice **Il file non c’è più**.

Un file Markdown formattato, una pagina web, un PDF o un video che è cambiato mostra la nuova versione e resta allo stesso punto.

I file oltre 12 MB non vengono seguiti. Riapri l’anteprima per vedere le nuove righe.

## Chiudi l’anteprima

- Quando l’anteprima ha i tasti, premi <kbd>Esc</kbd> o <kbd>⌘</kbd><kbd>W</kbd>. (Prima che tu faccia clic sull’anteprima, <kbd>⌘</kbd><kbd>W</kbd> chiude il riquadro, come al solito.)
- Fai clic su **✕**.
- Fai clic in qualsiasi punto del terminale fuori dall’anteprima. Quel clic chiude solo l’anteprima; il programma non lo riceve.

Se hai modifiche non salvate, l’anteprima prima chiede: **Modifiche non salvate**, con **Salva**, **Scarta** e **Annulla**. <kbd>Return</kbd> salva, <kbd>Esc</kbd> annulla. Zembil chiede lo stesso prima che tu chiuda il riquadro o la scheda da cui veniva il file, e prima di uscire.

Nascondere il pannello mantiene l’anteprima e le tue modifiche. Tornano quando il pannello scende, e un video che era in riproduzione è in pausa.
