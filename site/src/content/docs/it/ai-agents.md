---
title: Claude Code e altri agenti
description: Come Zembil riconosce Claude Code e gli altri agenti di programmazione e ti avvisa quando hanno bisogno di te.
section: agents
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tools.md; docs/v2/busy.md; preview/Sources/ToolKit; preview/Sources/NotchKit.
Pictures: tool-marks (how to make them: site/PICTURES.md).
-->

Avvia Claude Code, Codex o un altro agente di programmazione in una scheda di Zembil, nascondi il pannello e dedicati ad altro. La scheda, il notch e la barra dei menu ti dicono quando l’agente sta lavorando, quando ha finito e quando ha bisogno di te.

## Nessuna configurazione

Non c’è nulla da installare nell’agente e nulla da configurare. Zembil riconosce un agente da ciò che vede già nella scheda:

- il comando che hai digitato, anche tramite `npx` o `pnpm dlx`;
- il programma che gira nella scheda, quando l’ha avviato un alias o una funzione della shell;
- il titolo della finestra impostato dall’agente.

Cosa sta facendo l’agente lo dicono l’avanzamento e le notifiche che invia al terminale e i segnali nel suo titolo. Claude Code segnala anche il suo stato direttamente a Zembil: chiede al terminale se capisce questi messaggi, e Zembil risponde di sì.

Quando Zembil guarda il programma che gira in una scheda, legge solo il nome del programma e i suoi primi due argomenti. Il testo che arriva dall’agente, come una domanda, viene mostrato come testo semplice.

## Quali agenti

Zembil conosce Claude Code, Codex, OpenCode, Cursor Agent, Gemini CLI, Aider, Copilot CLI, Amp e Crush. Ognuno riceve un piccolo segno sulla sua scheda. Claude Code, Codex, OpenCode, Cursor e Gemini CLI hanno un segno proprio; gli altri condividono il segno degli agenti.

![I segni di Claude Code, Codex, Gemini CLI, OpenCode e Cursor, chiari su scuro](/img/docs/tool-marks.webp "I segni sono disegni di Zembil, non i loghi dei produttori.")

Zembil conosce anche gli strumenti di tutti i giorni e dà loro un segno: npm, pnpm, yarn, bun, deno, make, cargo, go, swift, gradle, pytest, vitest e jest; docker, docker compose, podman, kubectl, helm, k9s e terraform; git, lazygit e tig; ssh e mosh; vim, nvim, helix, nano, emacs, less, htop, btop e top.

## Cosa vedi

Un agente è sempre in uno di questi stati:

| Stato | Cosa dice Zembil | Sulla scheda |
|---|---|---|
| Al lavoro | Claude Code è al lavoro | Una luce che gira in un anello |
| In attesa di te | Claude Code chiede conferma, ha una domanda, attende l’accesso o ti sta aspettando | Un punto interrogativo e la parola **in attesa** |
| Finito | Claude Code ha finito | Un segno di spunta |
| Errore | Claude Code ha riscontrato un errore | Una croce |
| Pronto | Claude Code è pronto (aperto, in attesa del tuo prossimo prompt) | Il segno dell’agente |

Vedi lo stato in tre posti:

- **Sulla scheda.** Con il titolo della scheda impostato su **Automatico** (Impostazioni → **Aspetto**), la scheda dice di cosa si occupa la sessione, per esempio "Fix the login form", accanto al segno dell’agente. Claude Code ricava da solo questo argomento dalla conversazione; se dai un nome alla sessione con `/rename`, al suo posto compare quello. Finché non c’è un argomento, la scheda dice "Claude Code".
- **Nel notch**, mentre il pannello è nascosto. L’isola mostra il segno dell’agente e cosa sta facendo. Punta sull’isola per vedere tutte le schede in cui succede qualcosa. Altro in [Il notch e le mascotte](/docs/notch/).
- **Nella barra dei menu.** L’elemento di Zembil nella barra dei menu prende il segno della scheda che ha più bisogno di te. Fai clic per vedere ogni scheda con il suo stato accanto, come **in esecuzione**, **ti aspetta** o **finito**.

## Quando un agente ha bisogno di te

Quando un agente chiede conferma o ti fa una domanda mentre il pannello è nascosto:

1. L’isola apre una card: il segno dell’agente, cosa sta aspettando e la sua domanda, se l’agente ne ha inviata una.
2. Zembil riproduce il suono **In attesa di te**, a meno che tu non l’abbia disattivato. Vedi [Suoni](/docs/sounds/).
3. Fai clic su **Apri scheda** nella card. Il pannello scende su quella scheda, con il riquadro dell’agente pronto per la tua risposta.

La card resta aperta per il tempo impostato in **Resta aperto** (Impostazioni → **Notch**, 5 secondi all’inizio) e finché il puntatore ci sta sopra, poi si ritira nel notch. Con **Resta aperto** su **Off**, nessuna card si apre da sola. Una domanda arriva sempre al notch, anche quando l’agente ha lavorato meno della **Durata minima** (vedi sotto).

Rispondi nella scheda stessa, come faresti senza Zembil.

> [!NOTE]
> Alcuni agenti chiedono qualcosa solo suonando il campanello del terminale o dentro la propria schermata. Zembil non può leggere quelle domande, quindi la loro scheda non passa a **in attesa**.

## Altri comandi lunghi

Build, test e deploy ricevono la stessa attenzione. La shell di Zembil gli dice quando ogni comando inizia e finisce.

- Mentre un comando è in esecuzione, la sua scheda mostra l’anello che gira. Un programma che segnala il suo avanzamento riempie invece l’anello man mano.
- Quando finisce un comando durato un po’, l’isola mostra se è andato a buon fine o è fallito e quanto è durato.
- Per i test Zembil conta i risultati dall’output del test stesso, come "214 passed" o "3 failed". Funziona con jest, vitest, pytest, cargo, go, deno, bun, mocha, XCTest, Swift Testing e gradle. Un test con dei fallimenti conta come fallito, anche quando il comando è terminato senza errori.

I comandi più brevi della **Durata minima** (Impostazioni → **Notch**, 10 secondi all’inizio) non arrivano mai al notch, così un rapido `ls` resta silenzioso. Impostala a 0 per vedere tutti i comandi.

Per vedere quanti token hanno usato i tuoi agenti, apri [La dashboard degli agenti](/docs/agents-dashboard/).
