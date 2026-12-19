---
title: La barra dei menu
description: "L’icona di Zembil nella barra dei menu: il suo pannello, il suo menu e l’elemento degli account."
section: app
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/zembilpanel.md; preview/Sources/ZembilMenuKit (ZembilMenuStrings, ZembilStatusItem,
ZembilClassicMenu, ZembilMenuView.handleKey); preview/Sources/TerminalPreview (StatusMenu, AppController.perform);
preview/Sources/zembilmenu-demo/main.swift.
Pictures: menu-panel, menu-classic (how to make them: site/PICTURES.md).
-->

Zembil non ha un’icona nel Dock. La sua casa è il pipistrello nella barra dei menu: da lì raggiungi tutto, anche quando non ricordi un tasto.

L’icona è sempre il pipistrello. Come stanno andando le tue schede (un comando lungo in corso, un agente che ti aspetta, una build fallita) lo mostra il [notch](/docs/notch/), oppure, su uno schermo senza notch, la piccola capsula al centro della barra dei menu.

## Il pannello di Zembil

Fai clic sull’icona e un pannello di vetro scende da lì. Dall’alto:

- **L’intestazione**: il nome e la versione di Zembil e il tasto che mostra e nasconde il terminale ("**F1** mostra e nasconde"). L’altoparlante a destra disattiva e riattiva i [suoni](/docs/sounds/) di Zembil. Quando lo clicchi, il pannello resta aperto.
- **Mostra Zembil** fa scendere il terminale; quando è abbassato, il pulsante dice **Nascondi Zembil**.
- **Nuova scheda** apre una nuova scheda e mostra Zembil. **Impostazioni** apre la finestra delle impostazioni. **Agenti** apre la [dashboard degli agenti](/docs/agents-dashboard/), sulla scheda che hai scelto l’ultima volta.
- **Schede**: ogni scheda aperta con il suo stato a destra, come "in esecuzione", "ti aspetta", "finito" o "errore". La scheda attuale è in grassetto. Fai clic su una riga per mostrare Zembil su quella scheda. Se una scheda ha [riquadri divisi](/docs/splits/) anch’essi impegnati, ognuno riceve una riga più piccola sotto la scheda. Con più di 8 righe, l’elenco scorre.
- **Account Claude**, quando questa funzione è attiva: l’account attivo con il suo utilizzo, come "5 h 64% · settimana 41%". Fai clic per aprire il pannello degli account. Vedi [Account Claude](/docs/claude-accounts/).
- **In fondo**: **Controlla aggiornamenti…**, **Info**, **Tour** (fa ripartire il tour) ed **Esci**. **Info** apre la sezione Info della finestra delle impostazioni.

![Il pannello di Zembil sotto l’icona nella barra dei menu: Mostra Zembil, i riquadri Nuova scheda, Impostazioni e Agenti, tre schede con i loro stati, l’utilizzo di un account Claude e, in fondo, Controlla aggiornamenti…, Info, Tour ed Esci](/img/docs/it/menu-panel.webp "Fai clic sull’icona di Zembil.")

A volte la parte alta del pannello ti dice di più:

- **Un problema con il tasto**: un avviso arancione prende il posto di "F1 mostra e nasconde", come "F1 è usato da un’altra app", con **Usa F2** e **Cambia abbreviazione…**. Vedi [Il tasto globale](/docs/global-key/#quando-unaltra-app-usa-già-il-tasto).
- **Un aggiornamento** in attesa riceve una riga sotto l’intestazione: "Zembil 1.0.1 è pronto" con **Riavvia ora** oppure, quando l’installazione automatica è disattivata, "Zembil 1.0.1 è disponibile" con **Vedi aggiornamento**. Vedi [Aggiornamenti](/docs/updates/).

Fai di nuovo clic sull’icona, fai clic in qualsiasi altro punto o premi <kbd>Esc</kbd> per chiudere il pannello. Il pannello del terminale resta dov’era: aprire questo pannello non lo fa mai scendere da solo.

## La tastiera nel pannello

Il pannello prende la tastiera appena si apre, quindi puoi usarlo senza il mouse:

| Tasti | Cosa fanno |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Passa da una riga all’altra |
| <kbd>←</kbd> <kbd>→</kbd> | Spostati lungo una riga, come i tre riquadri |
| <kbd>⇥</kbd> e <kbd>⇧</kbd><kbd>⇥</kbd> | Passa su ogni elemento |
| <kbd>Return</kbd> o <kbd>Space</kbd> | Scegli |
| <kbd>⌘</kbd><kbd>T</kbd> | Nuova scheda |
| <kbd>⌘</kbd><kbd>,</kbd> | Impostazioni |
| <kbd>⌘</kbd><kbd>Q</kbd> | Esci da Zembil |
| <kbd>Esc</kbd> | Chiudi il pannello |

Quando il pannello si chiude, la tastiera torna dov’era. Un tasto che tieni premuto per chiudere il pannello, come <kbd>Esc</kbd>, non arriva al terminale che c’è dietro.

## Il menu classico

Fai clic con il tasto destro sull’icona, o Ctrl-clic, per un menu semplice con le stesse scelte:

- **Mostra pannello** o **Nascondi pannello**, con il tasto dopo, come in "Mostra pannello (F1)"
- **Impostazioni…**
- **Disattiva suoni** o **Attiva suoni**
- **Mostra agenti** (<kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd>)
- **Tour di Zembil** e **Informazioni su Zembil**
- **Controlla aggiornamenti…**
- **Esci da Zembil**

In cima sono elencate le schede con notizie, le stesse che mostra il notch. Un problema con il tasto o un aggiornamento in attesa riceve una riga a sé.

![Il menu classico dell’icona di Zembil: Mostra pannello (F1), Impostazioni…, Mostra agenti, Tour di Zembil, Informazioni su Zembil ed Esci da Zembil](/img/docs/it/menu-classic.webp "Fai clic con il tasto destro sull’icona di Zembil.")

## L’elemento degli account

Quando attivi gli account Claude (Impostazioni → **Account Claude** → **Cambio account**), accanto a quella di Zembil compare una seconda icona. Mostra l’utilizzo dell’account Claude che Claude Code usa in quel momento, e un clic apre il pannello degli account. Per nasconderla, disattiva **Mostra nella barra dei menu** nella stessa sezione; la riga degli account nel pannello di Zembil apre comunque il pannello degli account. Trovi tutto in [Account Claude](/docs/claude-accounts/).
