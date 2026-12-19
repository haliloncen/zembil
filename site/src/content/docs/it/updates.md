---
title: Aggiornamenti
description: Come Zembil cerca gli aggiornamenti, come li installa e come controllare a mano.
section: app
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/updates.md; docs/v2/about.md; preview/Sources/UpdateKit; preview/Sources/AboutKit.
Pictures: menu-update, about-updates (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): Sparkle 2 with SUEnableAutomaticChecks, a one-day interval and SUAutomaticallyUpdate on (bundle.sh writes them),
so no first-run question; feed https://zembil.halil.works/appcast.xml, archives on GitHub Releases, EdDSA-signed; a scheduled find or a
finished download is a notice on the island (UpdateCoordinator.noticeSeconds = 60), never a window; "Check for Updates…" uses Sparkle's
own window; the menu bar panel row, the classic menu item "Restart to Install Zembil 1.0.1", About's "Restart Now"; restart and quit ask
first when commands run (AppController+Updates.confirmStoppingCommands); "Download and install automatically" is Sparkle's own setting,
so the settings file and its transfer do not carry it; agent and test runs get no updater at all.
-->

## Aggiornamenti automatici

Zembil cerca una nuova versione una volta al giorno. Quando c’è, la scarica in background e la installa la prossima volta che esci da Zembil. Non devi fare nulla, e Zembil non ti chiede il permesso di controllare.

Ogni aggiornamento è firmato. Zembil controlla la firma prima di estrarre qualsiasi cosa e rifiuta un aggiornamento che non corrisponde. L’elenco delle versioni arriva da `zembil.halil.works`, l’aggiornamento vero e proprio dalle release GitHub del progetto.

## Quando un aggiornamento è pronto

Quando un aggiornamento è stato scaricato, il notch lo dice per un minuto: **Zembil 1.0.1 è pronto** e "Si installa all’uscita.", con due pulsanti: Con i suoni attivi, l’avviso suona con un suono tutto suo, Submarine (vedi [Suoni](/docs/sounds/)).

- **Riavvia ora** chiude Zembil, installa l’aggiornamento e riapre Zembil.
- **Note di rilascio** apre la pagina della release su GitHub, così puoi vedere cosa è cambiato.

Fai clic sull’avviso stesso per aprire Informazioni su Zembil. Se in quel momento il pannello è abbassato, l’avviso aspetta che tu lo metta via. Si apre nella sezione **Info** della finestra delle impostazioni.

Non devi riavviare subito. Finché non esci, l’aggiornamento ti aspetta in tre posti:

- Nel pannello di Zembil nella barra dei menu, come riga con **Riavvia ora**.
- Nel menu classico, che si apre con un clic destro o un Ctrl-clic sull’icona nella barra dei menu, come **Riavvia per installare Zembil 1.0.1**.
- In Informazioni su Zembil, con **Riavvia ora** e "Zembil 1.0.1 si installerà all’uscita".

![Il pannello di Zembil nella barra dei menu con la riga Zembil 1.0.1 è pronto e il suo pulsante Riavvia ora](/img/docs/it/menu-update.webp "Un aggiornamento ti aspetta nel pannello della barra dei menu.")

Se quando scegli **Riavvia ora** nelle tue schede girano ancora dei comandi, Zembil prima chiede: "2 comandi sono ancora in esecuzione. Riavviare per installare l’aggiornamento li interromperà." Scegli **Riavvia comunque**, oppure **Annulla** per lasciarli finire.

La prima volta che si avvia la nuova versione, il notch dice **Zembil aggiornato**, con il nuovo numero di versione.

## Controlla a mano

Scegli **Controlla aggiornamenti…**. Lo trovi in tre posti:

- in fondo al pannello di Zembil nella barra dei menu;
- nel menu classico dell’icona nella barra dei menu;
- in Informazioni su Zembil, sotto il numero di versione.

Un controllo manuale usa la finestra di aggiornamento standard condivisa da molte app per Mac: ti dice che Zembil è aggiornato, oppure mostra la nuova versione con le sue note e ti propone di installarla. Mentre un aggiornamento aspetta già che tu esca, il pannello della barra dei menu non mostra la voce: al suo posto c’è la riga con **Riavvia ora**.

Informazioni su Zembil ti dice anche quando Zembil ha controllato l’ultima volta ("Controllato 3 min fa") o che sta controllando adesso. Apri Informazioni dal fondo del pannello della barra dei menu, da **Informazioni su Zembil** nel menu classico o da **Info** nella barra laterale della finestra delle impostazioni.

![Informazioni su Zembil: la versione, Controlla aggiornamenti… con l’ora dell’ultimo controllo e l’interruttore Scarica e installa automaticamente](/img/docs/it/about-updates.webp "Informazioni su Zembil")

## Installa gli aggiornamenti tu

Disattiva **Scarica e installa automaticamente** in Informazioni su Zembil se preferisci scegliere tu quando installare. Zembil cerca comunque una volta al giorno, ma non scarica nulla da solo. Quando trova una versione, il notch dice **Zembil 1.0.1 è disponibile** e "Installala quando vuoi.":

- **Vedi aggiornamento** apre la finestra di aggiornamento con le note di rilascio e il pulsante di installazione.
- **Più tardi** mette via l’avviso. Il pannello di Zembil nella barra dei menu mantiene una riga **Zembil 1.0.1 è disponibile** con **Vedi aggiornamento**, e il menu classico una voce con lo stesso nome, per quando sei pronto.

Questo interruttore appartiene al sistema di aggiornamento, non alle impostazioni di Zembil, quindi il file che salva **Esporta** in fondo alla barra laterale delle impostazioni non lo contiene.

## Homebrew

Se hai installato Zembil con Homebrew, si aggiorna comunque da solo come descritto qui. Per questo `brew upgrade` lo lascia stare; `brew upgrade --greedy` lo aggiorna anche tramite Homebrew. Entrambi i modi installano la stessa app firmata.
