---
title: Suoni
description: Brevi suoni quando un agente ha bisogno di te o un comando lungo finisce, e come cambiarli o disattivarli.
section: look
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/sounds.md; preview/Sources/SoundKit (SoundEvent, SoundRouter, SoundCatalog);
preview/Sources/SettingsKit/Sections/SoundsPage.swift; SettingsKitStrings (Sounds); ZembilMenuKit (speaker).
Pictures: settings-sounds (how to make them: site/PICTURES.md).
-->

Zembil può riprodurre un breve suono quando succede qualcosa in una scheda che non stai guardando: un agente ti chiede qualcosa, una build lunga finisce, un test fallisce. Ogni suono corrisponde a una notizia che mostra anche il [notch](/docs/notch/), così puoi distogliere lo sguardo dallo schermo e sapere comunque quando tornare.

## Quando Zembil riproduce un suono

| Evento | Quando | Suono |
|---|---|---|
| **In attesa di te** | Un agente chiede conferma o una risposta | Glass |
| **Agente terminato** | Un agente termina il suo turno | Hero |
| **Comando lungo completato** | Un comando durato almeno la **Durata minima** del notch (10 secondi in modo predefinito) finisce bene | Bottle |
| **Errore** | Un comando lungo di questo tipo, o un agente, finisce con un errore | Basso |
| **Campanello del terminale** | Un programma suona il campanello o invia un avviso | Tink |
| **Account cambiato** | Gli [account Claude](/docs/claude-accounts/) sono cambiati da soli | Purr, disattivato in modo predefinito |

Sono tutti brevi suoni di macOS. **Account cambiato** compare nell’elenco solo quando gli account Claude sono attivi, e suona solo per un cambio che Zembil ha fatto da solo (a un limite, o per tornare a un account più in alto nel tuo ordine), mai per uno fatto da te. Quando un aggiornamento è pronto, il suo avviso nel notch suona con un suono tutto suo, Submarine, finché **Riproduci suoni** è attivo. Non ha una riga nell’elenco, e disattivare i suoni silenzia anche lui.

## Un momento, un suono

Zembil mantiene i suoni discreti:

- **Solo dove non stai guardando.** Se la scheda è davanti a te, resta in silenzio. Guardare significa: il pannello è abbassato e ha la tastiera, la scheda è quella sullo schermo e sei all’ultima riga, non più indietro nello scorrimento.
- **Un suono per una raffica.** Le notizie che arrivano entro mezzo secondo fanno un solo suono, il più importante: **In attesa di te**, poi **Errore**, **Agente terminato**, **Comando lungo completato**, **Account cambiato** e **Campanello del terminale**. Sei build che finiscono insieme fanno un solo suono.
- **Niente ripetizioni.** La stessa notizia dalla stessa scheda entro 5 secondi suona una volta. Tra un suono e l’altro passano almeno 1,2 secondi e lo stesso evento suona al massimo una volta ogni 4 secondi. Quando un secondo agente chiede qualcosa poco dopo il primo, lo senti comunque, 4 secondi dopo il primo.
- **Un campanello che fa parte di una notizia non si sente due volte.** Molti programmi suonano il campanello quando finiscono o chiedono qualcosa. Un campanello entro 2 secondi da un’altra notizia della stessa scheda viene considerato parte di essa. Per questo un campanello da solo suona con circa 2 secondi di ritardo.
- **Un avvio silenzioso.** Non suona nulla nei primi 8 secondi dopo l’avvio di Zembil o nei primi 3 secondi di una nuova scheda o di un nuovo riquadro, così il primo prompt di una shell non è una notizia.

## Cambia i suoni

Apri le impostazioni e scegli **Suoni** nella barra laterale (<kbd>⌘</kbd><kbd>5</kbd>). Ci porta anche la capsula **Suoni** in basso a destra dell’immagine del notch in **Notch** (dice **On** o **Off**). La sezione contiene:

- **Riproduci suoni**: l’interruttore principale.
- **Volume**: quanto forte, come parte del volume del tuo Mac. Il valore predefinito è 60%. Zembil non cambia mai il volume del Mac. Quando lasci il cursore, senti una volta il nuovo livello.
- **Eventi**: una riga per evento, con un pulsante di riproduzione per ascoltarlo, il suono scelto e un interruttore.
- **Anche quando guardo**: riproduce i suoni anche per la scheda che hai davanti. Disattivato in modo predefinito.
- **Suoni predefiniti** in alto a destra: riporta il suono e l’interruttore di ogni evento, il volume e **Anche quando guardo** come erano all’inizio. L’interruttore principale resta com’è.

Fai clic su un suono per sceglierne un altro dall’elenco: **Nessun suono**, i suoni di macOS e **I tuoi suoni**. Scegliere un suono lo riproduce una volta e attiva l’evento; scegliere **Nessun suono** lascia l’interruttore com’è.

![La sezione Suoni della finestra delle impostazioni: Riproduci suoni, Volume e ogni evento con il suo suono e il suo interruttore](/img/docs/it/settings-sounds.webp "Impostazioni → Suoni")

## I tuoi suoni

Metti i file audio nella cartella `Sounds` della tua Libreria (`~/Library/Sounds`), oppure in `/Library/Sounds` per tutti gli utenti del Mac. Compaiono negli elenchi sotto **I tuoi suoni**. Zembil legge file AIFF, WAV, CAF, MP3, M4A, SND e AU; li elenca per nome e li riproduce con macOS, senza copiarli.

Zembil legge l’elenco la prima volta che apri le impostazioni. Un suono che aggiungi mentre Zembil è in esecuzione compare dopo che sei uscito da Zembil e lo hai riaperto.

Se un suono che avevi scelto in seguito non c’è più, l’evento riproduce al suo posto il suono predefinito e l’elenco mostra il nome mancante con "Non su questo Mac".

## Disattiva i suoni

Fai clic sull’altoparlante in alto a destra nel [pannello della barra dei menu](/docs/menu-bar/) per disattivare tutti i suoni in una volta; fai di nuovo clic per riattivarli. Il menu classico (clic con il tasto destro sull’icona di Zembil) offre la stessa scelta: **Disattiva suoni**, oppure **Attiva suoni** quando sono disattivati. Entrambi disattivano e attivano **Riproduci suoni**, e la disattivazione ferma anche un suono in riproduzione. Il pannello resta aperto, così vedi cambiare l’altoparlante.

> [!NOTE]
> Full immersion e Non disturbare di macOS non silenziano i suoni di Zembil. macOS non permette a un’app come Zembil di vedere se una modalità Full immersion è attiva senza chiedere un permesso in più. Usa invece l’altoparlante nel pannello della barra dei menu.

Zembil riproduce i suoni attraverso l’uscita scelta in Impostazioni di Sistema → Suono → **Uscita**. L’opzione **Riproduci effetti sonori tramite** che trovi lì non si applica a loro.
