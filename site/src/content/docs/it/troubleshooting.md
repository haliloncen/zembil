---
title: Risoluzione dei problemi e FAQ
description: Risposte per quando qualcosa non funziona come ti aspetti.
section: help
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/hotkey.md; docs/v2/updates.md; docs/v2/agents.md; docs/v2/accounts.md; docs/v2/settings.md (login item); site: src/i18n/messages/en.json (faq).
-->

## F1 non fa nulla

- **La fila superiore della tastiera regola luminosità e suono.** Su molti Mac è così. Premi <kbd>fn</kbd><kbd>F1</kbd>, oppure attiva **Usa i tasti F1, F2 e così via come tasti funzione standard** in Impostazioni di Sistema → Tastiera → Abbreviazioni da tastiera… → Tasti funzione. Quando il tuo Mac richiede <kbd>fn</kbd>, Impostazioni → **Tasti** lo dice sotto il tasto: "Su questo Mac, premilo con fn".
- **Zembil usa F2.** Se un’altra app aveva già F1 quando hai aperto Zembil per la prima volta, Zembil ha preso invece F2 e te l’ha detto: "Zembil usa F2". Premi <kbd>F2</kbd> o scegli un altro tasto in Impostazioni → **Tasti**.
- **Anche un’altra app usa F1.** In quel caso Zembil dice "F1 è usato da un’altra app" nel notch, nel suo pannello della barra dei menu e in Impostazioni → **Tasti**. F1 potrebbe aprire entrambe le app insieme. Fai clic su **Usa F2** (proposto a meno che anche F2 non sia occupato) o su **Cambia abbreviazione…** per premere un tasto a tua scelta.
- **Il sistema ha rifiutato il tasto.** Zembil dice "Impossibile registrare F1" con un numero di errore. Scegli un altro tasto in Impostazioni → **Tasti**.
- **Zembil non è in esecuzione.** Cerca il suo elemento nella barra dei menu. Se non c’è, apri Zembil dalla cartella Applicazioni.

Alcune app intercettano i tasti in modi che nessun’altra app può vedere. Se F1 continua a non fare nulla, scegli un altro tasto. Altro in [Il tasto globale](/docs/global-key/).

## Il pannello scende sullo schermo sbagliato

Il pannello scende sullo schermo in cui si trova il puntatore. Nascondilo, porta il puntatore sullo schermo che vuoi e premi di nuovo <kbd>F1</kbd>.

## Il pannello non sparisce quando faccio clic altrove

È voluto: il pannello resta abbassato finché non lo nascondi, così puoi tenere d’occhio un comando mentre lavori in un’altra app. Premi di nuovo <kbd>F1</kbd> o fai clic su **Nascondi Zembil** nel pannello della barra dei menu. Se preferisci che si faccia da parte da solo, vedi [Mostra e nascondi](/docs/panel/#mostra-e-nascondi).

Il pannello sparisce anche quando chiudi la sua ultima scheda. La prossima volta che scende, trovi una scheda nuova ad aspettarti.

## Il testo si legge male sopra la mia scrivania

Apri Impostazioni → **Pannello**. Alza **Opacità** o imposta **Sfondo** su **Opaco**. **Contrasto del testo**, sotto, mostra quanto è leggibile il testo; sotto 7:1 compare un segnale di avviso. Vedi [Il pannello](/docs/panel/).

## Il notch non mostra nulla

- **Il pannello è abbassato.** L’isola mostra cosa fanno le tue schede mentre il pannello è nascosto. Quando il pannello è abbassato, lo mostrano invece le schede.
- **Lo stato è disattivato.** Attiva **Mostra lo stato quando il pannello è nascosto** in Impostazioni → **Notch**.
- **Il comando era breve.** I comandi più brevi della **Durata minima** (10 secondi all’inizio) non arrivano mai al notch. Abbassala in Impostazioni → **Notch**, fino a 0.
- **Le card sono disattivate.** Con **Resta aperto** su **Off**, nessuna card si apre da sola: il risultato compare per un momento in poche parole accanto al notch. Punta sull’isola per vedere di più.
- **Il tuo schermo non ha il notch.** Zembil mostra invece una piccola capsula nella barra dei menu, finché **Mostra nella barra dei menu senza notch** è attivo.

Altro in [Il notch e le mascotte](/docs/notch/).

## Un agente non viene riconosciuto

Zembil conosce gli agenti elencati in [Claude Code e altri agenti](/docs/ai-agents/). Li riconosce dal comando che hai digitato, dal programma che gira nella scheda e dal titolo della finestra impostato dall’agente. Alcune cose nascondono un agente:

- **Lo avvia un tuo script.** Zembil vede lo script, non l’agente. Può comunque riconoscerlo dal titolo della finestra che l’agente imposta, e Claude Code dai suoi messaggi.
- **Gira dentro tmux o screen, oppure su un altro computer tramite ssh.** Zembil vede tmux, screen o ssh nella scheda, quindi l’agente potrebbe non essere riconosciuto.
- **Non è nell’elenco.** Zembil mostra comunque quando parte il suo comando, quanto dura e come finisce.

Se la scheda mostra l’agente ma non passa mai a **in attesa**: alcuni agenti chiedono qualcosa solo suonando il campanello del terminale o dentro la propria schermata, e Zembil non può leggere quelle domande.

## I numeri della dashboard sembrano sbagliati

Il totale dei token nella [dashboard degli agenti](/docs/agents-dashboard/) di Zembil di solito è diverso dalle Stats di `/usage` di Claude Code. Entrambi hanno ragione, ma su cose diverse:

- **Claude Code conta una risposta più di una volta.** I suoi file hanno una riga per ogni parte di una risposta (un po’ di testo, una chiamata a uno strumento), e ogni riga ripete i numeri della risposta. Le sue Stats sommano ogni riga: nelle nostre misure circa 2,3 volte le risposte reali. Zembil conta ogni risposta una volta.
- **Claude Code esclude gli agenti dei workflow.** Zembil conta anche gli agenti avviati dai workflow.
- **Claude Code elimina le vecchie trascrizioni, dopo 30 giorni se non hai cambiato questa impostazione, ma le sue Stats mantengono i loro totali.** Zembil conta ciò che trova nei file sul tuo Mac. Mantiene i numeri dei file che Claude Code elimina in seguito, ma i giorni eliminati prima che Zembil li leggesse per la prima volta non sono nel suo **Da sempre**.

Altre due cose da sapere:

- Il costo è una stima ai prezzi di listino dell’API. Gli abbonamenti non vengono considerati.
- Cursor non salva il numero di token sul disco, quindi Zembil mostra solo le sue sessioni e il tempo di attività.

## Zembil non si apre al login

- Controlla che **Apri al login** sia attivo in Impostazioni → **Generali**.
- Se dice **In attesa della tua approvazione in Impostazioni di Sistema.**, fai clic su **Apri Elementi login…** e autorizza lì Zembil.
- Al login Zembil si avvia in silenzio: nessun pannello scende, compare solo il suo elemento nella barra dei menu. Premi <kbd>F1</kbd> per far scendere il pannello.
- macOS apre la copia di Zembil in cui hai attivato l’interruttore. Se ora usi un’altra copia, disattiva e riattiva l’interruttore in quella.

Altro in [Impostazioni](/docs/settings/).

## L’aggiornamento non si installa

Zembil cerca una nuova versione una volta al giorno, la scarica in background e la installa quando esci da Zembil. Quindi l’aggiornamento aspetta che tu esca:

- Il notch dice "Zembil 1.0.1 è pronto" (con il numero della nuova versione). Fai clic su **Riavvia ora** per installarlo subito. Se ci sono comandi in esecuzione, Zembil prima chiede, perché il riavvio li interrompe.
- Mentre il pannello è abbassato, l’isola è nascosta; l’avviso arriva quando nascondi il pannello. Anche il pannello di Zembil nella barra dei menu mostra l’aggiornamento, con **Riavvia ora**.
- Se **Scarica e installa automaticamente** è disattivato (in **Info**), il notch dice "Zembil 1.0.1 è disponibile" con **Vedi aggiornamento** e **Più tardi**.

Per controllare a mano, fai clic su **Controlla aggiornamenti…** nel pannello di Zembil nella barra dei menu o in **Info**.

Se hai installato Zembil con Homebrew, si aggiorna comunque da solo. `brew upgrade` lo lascia stare. Altro in [Aggiornamenti](/docs/updates/).

## Zembil è gratuito?

Sì. Zembil è open source con licenza Apache 2.0. Il nome Zembil, l’icona e le mascotte non sono coperti dalla licenza.

## Perché non è nel Mac App Store?

Un terminale deve avviare la tua vera shell, e la sandbox dell’App Store non lo permette. Zembil arriva invece da GitHub, firmato con un Developer ID e notarizzato da Apple, quindi si apre come qualsiasi altra app per Mac.
