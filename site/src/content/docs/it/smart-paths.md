---
title: Percorsi e link intelligenti
description: Apri con ⌘-clic i file, le cartelle e i link che compaiono nel terminale.
section: terminal
order: 4
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/smart.md; docs/v2/smartcard.md (the ⌘Y list); preview/Sources/SmartKit (SmartKitStrings,
SmartRouter, SmartScope, Editors); preview/Sources/SettingsKit/Sections/GeneralSection.swift (SmartLinksRow, SmartChoiceRows).
Pictures: smart-list, settings-smart-links (how to make them: site/PICTURES.md).
-->

Comandi e agenti stampano di continuo nomi di file, cartelle e indirizzi web. In Zembil puoi aprirli lì dove sono, con <kbd>⌘</kbd>. Senza <kbd>⌘</kbd> non cambia nulla: ogni clic e ogni tasto vanno al programma nel terminale come prima.

## ⌘-clic su un percorso o un link

Tieni premuto <kbd>⌘</kbd> e passa con il puntatore su un percorso o un indirizzo web. Zembil controlla che il file o la cartella esista davvero e poi lo evidenzia: una tinta con una sottolineatura, il puntatore diventa una mano e una piccola etichetta alla fine della riga mostra il percorso completo e cosa farà un clic. Il testo che sembra soltanto un percorso, o un file che non c’è, resta senza evidenziazione.

Fai clic, sempre tenendo premuto <kbd>⌘</kbd>:

| Su cosa fai clic | Cosa succede |
|---|---|
| Un link web (http o https) | Si apre nel browser in background, così resti nel terminale. |
| Un’immagine o un PDF | Si apre in Anteprima. |
| Una cartella | Si apre nel Finder (puoi cambiarlo, vedi [Cartelle](#cartelle)). |
| Qualsiasi altro file | Si apre nell’[anteprima](/docs/preview-card/), dentro il terminale. |
| Un’app, un programma o un pacchetto di progetto come `.xcodeproj` | Viene solo mostrato nel Finder, mai eseguito. |
| Un link di altro tipo | Zembil prima chiede: "Aprire questo link?", con l’indirizzo e l’app che lo aprirebbe. |

Anche un link web chiede prima se il suo indirizzo potrebbe ingannarti: contiene un nome utente o una password, il suo nome usa lettere che si somigliano, oppure il testo che vedi nomina un sito diverso da quello che apre.

I link che possono eseguire codice, come `javascript:` o `smb:`, non si aprono mai: l’etichetta dice "non aperto: questo tipo di link può eseguire codice".

Zembil trova percorsi in molte forme: con un numero di riga (`src/app.ts:12:3`), tra virgolette o in Markdown, spezzati su due righe, indirizzi `file://` e i percorsi `a/` e `b/` di un git diff. I percorsi relativi vengono cercati a partire dalla cartella in cui si trova la shell e dalla cartella del programma che ci gira.

## Apri un file nel tuo editor

Tieni premuto <kbd>⌘</kbd> su un file e premi <kbd>O</kbd> (<kbd>⌘</kbd><kbd>O</kbd>). Il file si apre nel tuo editor alla riga indicata dal terminale.

Zembil conosce Visual Studio Code, Cursor, Zed, Sublime Text, Nova, BBEdit, Xcode e TextEdit. Usa quello che hai scelto in **Editor per ⌘O** in Impostazioni → **Link intelligenti**; se quello non è installato, il primo di questo elenco che lo è. TextEdit apre il file senza andare alla riga.

Su un link, <kbd>⌘</kbd><kbd>O</kbd> va al programma nel terminale come al solito.

## Il menu: ⌘-clic destro

Tieni premuto <kbd>⌘</kbd> e fai clic con il tasto destro su un percorso o un link evidenziato per il suo menu. Cosa offre dipende da cosa hai cliccato:

- **Un file**: **Quick Look** (l’anteprima), **Apri in Visual Studio Code alla riga 12** (con il nome del tuo editor, e la riga quando il terminale ne indicava una), **Mostra nel Finder**, **Copia percorso**
- **Una cartella**: **Quick Look**, **Apri nel Finder**, **Nuova scheda qui**, **Copia percorso**
- **Un’immagine o un PDF**: **Apri in Anteprima**, **Mostra nel Finder**, **Copia percorso**
- **Un’app**: **Mostra nel Finder**, **Copia percorso**
- **Un link**: **Apri nel browser**, **Copia link**

Se hai selezionato del testo, **Copia** viene per primo. Usa le frecce e <kbd>Return</kbd> per scegliere, <kbd>Esc</kbd> per chiudere. Un semplice clic destro, senza <kbd>⌘</kbd>, mostra ancora il menu abituale del terminale.

## Tutto ciò che è sullo schermo: ⌘Y

<kbd>⌘</kbd><kbd>Y</kbd> elenca sul bordo destro del terminale, sotto **Sullo schermo**, tutti i file, le cartelle e i link presenti sullo schermo. I file e le cartelle modificati negli ultimi 10 minuti vengono per primi sotto **Appena modificati**, poi **Altro**, poi **Link**.

- <kbd>↑</kbd> e <kbd>↓</kbd> scorrono l’elenco.
- <kbd>Space</kbd> mostra o nasconde l’anteprima del file scelto accanto all’elenco.
- <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> mostra il file scelto nel Finder.
- <kbd>Return</kbd> fa l’azione principale: i file di codice e di testo si aprono nel tuo editor, le immagini e i PDF in Anteprima, i link nel browser, e le cartelle e gli altri file vengono mostrati nel Finder.
- <kbd>Esc</kbd> o di nuovo <kbd>⌘</kbd><kbd>Y</kbd> chiudono l’elenco. Anche digitare una lettera lo chiude, e la lettera va al programma.

![L’elenco Sullo schermo sul bordo destro del terminale, con i file e i link trovati sullo schermo](/img/docs/it/smart-list.webp "L’elenco di ⌘Y")

## Con ssh e in altri programmi

Zembil controlla i percorsi sul tuo Mac, quindi è prudente dove potrebbero appartenere a un altro computer:

- **ssh, mosh, et, kubectl, docker, podman, orb e limactl**: vengono evidenziati solo i link web e l’etichetta nomina il programma, per esempio "ssh · solo link". Lì i percorsi sono sull’altra macchina. Lo stesso vale quando la tua shell dice che la sua cartella è su un altro computer.
- **tmux**: vengono evidenziati solo i percorsi completi (`/…` e `~/…`), perché Zembil non può sapere in quale cartella si trova un riquadro di tmux.
- **Altri programmi in primo piano**, come vim o psql: i percorsi vengono evidenziati con "locale:" nell’etichetta, per ricordarti che sono stati trovati su questo Mac.

Le cartelle sulle unità di rete non vengono mai controllate, quindi i percorsi lì non vengono evidenziati. Un disco lento non blocca mai il terminale: Zembil rinuncia a un controllo che richiede troppo tempo.

## Suggerimenti al passaggio del puntatore

Quando il puntatore resta per un momento su un percorso o un link senza <kbd>⌘</kbd>, Zembil lo sottolinea con una linea tratteggiata. Le prime volte mostra anche un piccolo suggerimento, come "⌘-clic per l’anteprima · ⌘O apre nel tuo editor" o "⌘-clic per aprire nel Finder". Dopo i primi cinque suggerimenti di un tipo ne vedi al massimo uno al giorno, e quando hai usato ⌘-clic su quel tipo, il suo suggerimento smette di comparire. Nient’altro cambia: il puntatore e il programma si comportano come prima.

Scegli quanto vedere in Impostazioni → **Link intelligenti** → **Al passaggio**:

- **Off**: nessun suggerimento.
- **Solo sottolineato**: la linea tratteggiata, senza suggerimento.
- **Sottolineato e aiuto** (predefinito).

## Cartelle

Impostazioni → **Link intelligenti** → **⌘-clic su cartella** decide cosa fa un ⌘-clic su una cartella:

- **Apre nel Finder** (predefinito): la cartella si apre in una finestra del Finder. Per vedere invece la cartella nell’anteprima, fai <kbd>⌥</kbd><kbd>⌘</kbd>-clic su di essa.
- **Mostra l’anteprima**: il contenuto della cartella compare nell’[anteprima](/docs/preview-card/), dentro il terminale.

Un link simbolico a una cartella, come `/tmp`, conta come cartella.

![La sezione Link intelligenti delle impostazioni, con Percorsi e link intelligenti attivo, Al passaggio, ⌘-clic su cartella ed Editor per ⌘O](/img/docs/it/settings-smart-links.webp "Impostazioni → Link intelligenti")

## Disattivali

Disattiva **Percorsi e link intelligenti** in Impostazioni → **Link intelligenti**. Il terminale si comporta allora esattamente come farebbe senza questa funzione: <kbd>⌘</kbd> non evidenzia nulla, <kbd>⌘</kbd><kbd>O</kbd> e <kbd>⌘</kbd><kbd>Y</kbd> vanno al programma e non compaiono suggerimenti.
