---
title: La dashboard degli agenti
description: "Guarda cosa hanno fatto i tuoi agenti: sessioni, token, modelli e progetti, oggi o nel tempo."
section: agents
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/agents.md; preview/Sources/AgentPanelKit; preview/Sources/AgentKit; preview/Sources/agents-demo/main.swift.
Pictures: agents-summary, agents-claude (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): AgentSnapshot.windowDays = 30 (docs/v2/agents.md still says 14); the ranges are "Today", "30 days" and
"All time" (AgentPanelKitStrings.days), the chart is "Last 30 days" with "New" under it; the By agent switch starts on 30 days and is not
stored (DashboardModel.range); the tab is stored (agentsTab); tabs = agents with a session in the 30 days or a process running;
PriceTable.standard (2026-11-03) prices Claude models only; active time = clock hours with an answer, capped at the session's span;
longest sessions = top 5 in the 30 days, 3 shown (DashboardContent LongestList prefix(3)); readers read the default places only (AgentPlaces: no CLAUDE_CONFIG_DIR, CODEX_HOME);
ClaudeCodeReader counts one line per message.id+requestId, skips forkedFrom lines and toolUseResult.usage, reads subagents/ and
subagents/workflows/; gone Claude Code files keep their numbers (AgentIndex.history); stats-cache.json is never read.
No Claude accounts in any tab since feat/acct-settings (2026-12-19): their cards are in Settings → Claude accounts (docs/v2/agents.md).
-->

## Apri la dashboard

Premi <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd> o fai clic sul pulsante del grafico a destra della fila delle schede. Nel pannello di Zembil nella barra dei menu è il riquadro **Agenti**, nel menu classico dell’icona nella barra dei menu è **Mostra agenti**; entrambi fanno anche scendere il pannello.

La dashboard si apre come riquadro a destra della scheda in cui ti trovi, come una divisione. Trascina il divisore per darle più o meno spazio. Chiudila con lo stesso tasto o pulsante, con il segno di chiusura del riquadro, oppure con <kbd>⌘</kbd><kbd>W</kbd> quando ha il focus.

La prima volta Zembil legge tutti i file di sessione che trova e ne mostra l’avanzamento ("Lettura di 120 di 2.848 file"). Dopo legge solo ciò che è cambiato, mentre vedi la dashboard, e nulla quando non la vedi.

## Schede

In cima alla dashboard ci sono le sue schede: **Riepilogo**, poi una per ogni agente che ha una sessione negli ultimi 30 giorni o è in esecuzione adesso. Zembil conosce Claude Code, Codex, OpenCode, Gemini CLI e Cursor. Un piccolo punto sulla scheda di un agente indica che una delle sue sessioni è in esecuzione proprio ora.

Fai clic su una scheda oppure, quando la dashboard ha il focus, usa <kbd>←</kbd> e <kbd>→</kbd> (<kbd>Home</kbd> e <kbd>End</kbd> per la prima e l’ultima). La dashboard si apre sulla scheda che hai scelto l’ultima volta.

## Riepilogo

Il Riepilogo mette insieme tutti gli agenti.

![La scheda Riepilogo della dashboard degli agenti: i totali di oggi, di 30 giorni e da sempre, poi gli agenti fianco a fianco](/img/docs/it/agents-summary.webp "Riepilogo")

In alto, una tabella mette fianco a fianco **Oggi**, **30 giorni** e **Da sempre**: **Token**, **Input**, **Output**, **Letture dalla cache**, **Scritture nella cache**, **Cache hit**, **Sessioni**, **Tempo di attività** e la **Stima** quando c’è.

Sotto **Per agente** un grafico impila i token di ogni giorno per agente, con i colori degli agenti, e ogni agente ha una riga: i suoi token e la sua quota sul totale, le sue sessioni, i token per sessione, i cache hit e la sua stima. Il selettore accanto al titolo sceglie quale periodo confrontano le righe: **Oggi**, **30 giorni** (da cui parte) o **Da sempre**. Fai clic su una riga, o su **Dettagli ›**, per aprire la scheda di quell’agente.

Più in basso trovi le sessioni in esecuzione ora, per ogni agente, e la stima.

## Un agente

La scheda di un agente mostra gli stessi numeri solo per quell’agente.

![La scheda Claude Code della dashboard degli agenti: token di oggi, cache hit, sessioni in esecuzione ora e gli ultimi 30 giorni](/img/docs/it/agents-claude.webp "La scheda Claude Code")

- Tre riquadri: **Token oggi** (con sotto l’input nuovo e l’output), **Cache hit** (con ciò che è stato scritto nella cache oggi) e **In esecuzione ora** (con il numero di sessioni di oggi).
- La stessa tabella di **Oggi**, **30 giorni** e **Da sempre**.
- **Ultimi 30 giorni**: una barra per ogni giorno, quella di oggi con l’etichetta **Oggi** dove la parola ci sta. Sotto, **Nuovi** mostra su una scala propria solo l’input nuovo e l’output, cioè i token che non sono arrivati dalla cache. Sono una piccola parte del totale e nel primo grafico quasi non si vedrebbero.
- **Sessioni in esecuzione**: ognuna con la sua cartella, da quanto è iniziata, il suo modello e i suoi token di oggi.
- **Modelli** e **Progetti**: i token per modello e per cartella di progetto.
- **Sessioni più lunghe**: le tre sessioni degli ultimi 30 giorni con più tempo di attività. Ognuna mostra il suo tempo di attività e quanto è durata dall’inizio alla fine.
- La stima.

I tuoi account Claude salvati non sono nella dashboard: le loro card sono in Impostazioni → **Account Claude**. Vedi [Account Claude](/docs/claude-accounts/).

La scheda di Cursor è più breve. Cursor non salva il numero di token nei suoi file, quindi la sua scheda lo dice e mostra le sue sessioni, il loro tempo di attività e quelle in esecuzione ora, senza token né stima.

## Oggi, 30 giorni e Da sempre

- **Oggi** è il giorno di oggi secondo l’orologio del tuo Mac, dalla mezzanotte.
- **30 giorni** sono oggi e i 29 giorni precedenti, i giorni del grafico.
- **Da sempre** sono tutte le sessioni nei file che Zembil ha letto, compresi i file di Claude Code che ora non ci sono più (vedi sotto).

Una sessione conta in un periodo quando ha una risposta in quel periodo. **Tempo di attività** somma, per ogni sessione, le ore in cui il suo modello ha risposto, ma mai più del tempo tra la prima e l’ultima risposta della sessione. Due agenti al lavoro nella stessa ora contano come due ore.

## Come vengono contati i token

Ogni risposta di un modello porta con sé quattro numeri, e Zembil li somma:

| | Cos’è |
|---|---|
| **Input** | Ciò che è stato inviato al modello come nuovo, non dalla cache |
| **Output** | Ciò che il modello ha scritto |
| **Scritture nella cache** | Input che il modello ha messo nella sua cache dei prompt |
| **Letture dalla cache** | Input che il modello ha riletto dalla cache, e che costa molto meno |

**Token** è la somma dei quattro. **Cache hit** è la quota di tutto l’input arrivata dalla cache.

Ogni risposta conta una volta. Claude Code scrive una risposta nel suo file una volta per ogni sua parte (testo, una chiamata a uno strumento, un’altra chiamata), ogni riga con gli stessi numeri; Zembil conta la risposta, non le righe. Le righe che Claude Code copia in una sessione derivata (fork) non vengono contate di nuovo, e nemmeno il totale che un subagente riporta al suo genitore, perché viene contato il file del subagente stesso. I subagenti e gli agenti dei workflow hanno i propri file, e vengono contati.

Per Codex, che conta la parte in cache dentro l’input, Zembil toglie la parte in cache, così i quattro numeri significano la stessa cosa per ogni agente.

## Perché i numeri differiscono dalle statistiche di Claude Code

La scheda Stats di `/usage` di Claude Code e la dashboard di Zembil contano in modo diverso, quindi i loro totali coincidono raramente. Zembil legge i file di sessione sul tuo Mac e conta ogni risposta una volta. Le Stats di Claude Code:

- **Contano ogni risposta più volte.** Sommano ogni riga su cui è stata scritta una risposta, una per parte. Dove è stato misurato, si arrivava a circa 2,3 volte il numero reale di risposte.
- **Escludono gli agenti dei workflow.** Zembil li conta.
- **Mantengono i giorni i cui file non ci sono più.** Claude Code elimina i file di sessione dopo 30 giorni, a meno che tu non cambi la sua impostazione `cleanupPeriodDays`, e mantiene i loro totali nelle sue Stats. Zembil mantiene i numeri di ogni file di Claude Code che ha letto, quindi il suo **Da sempre** non si riduce quando i file spariscono. Ma non può contare i file eliminati prima che li abbia mai letti, quindi potrebbero mancare i giorni di prima che installassi Zembil.

## La stima

La stima è quanto costerebbero i token ai prezzi di listino API dei modelli, secondo una tabella dei prezzi la cui data è indicata nella nota sotto ("Prezzi di listino API del 3 nov 2026"). Le scritture nella cache hanno un prezzo pari a 1,25 volte quello dell’input quando vengono conservate per 5 minuti e a 2 volte quando vengono conservate per un’ora.

Non è la tua fattura. Gli abbonamenti come Claude Pro o Max vengono fatturati in modo diverso, e i prezzi cambiano. La tabella contiene solo i modelli Claude: i token degli altri modelli vengono contati, e la nota dice quanti non hanno un prezzo noto.

## Cosa legge Zembil

Zembil legge i file degli agenti nelle loro posizioni abituali, e nient’altro:

| Agente | File |
|---|---|
| Claude Code | `~/.claude/projects` |
| Codex | `~/.codex/sessions` |
| OpenCode | `~/.local/share/opencode` |
| Gemini CLI | `~/.gemini/tmp` |
| Cursor | `~/.cursor/chats` |

Da questi file Zembil prende solo numeri, orari, nomi dei modelli, id delle sessioni e nomi delle cartelle. Non conserva né mostra mai il testo dei tuoi messaggi, e un progetto compare solo con il nome della sua cartella. Le sessioni conservate altrove, come un profilo di Claude Code in un’altra cartella (`CLAUDE_CONFIG_DIR`), non vengono contate.

Zembil conserva il suo indice di questi numeri in `~/Library/Application Support/Zembil/agents-index.plist`, così non deve rileggere tutto a ogni avvio. Altro in [Privacy](/docs/privacy/).
