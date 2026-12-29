---
title: Privacy
description: Cosa legge Zembil, cosa conserva e cosa esce dal tuo Mac.
section: help
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/agents.md (what is read, the index); docs/v2/accounts.md (storage, keychain, usage
endpoint, sign-in); docs/v2/updates.md (appcast, Sparkle); docs/v2/zembilpanel.md (menubar.log); preview/bundle/Info.plist
(usage descriptions, no SUEnableSystemProfiling); preview/packaging/homebrew/zembil.rb (zap paths);
preview/Sources/TerminalPreview/Log.swift; HotKeyKit/GlobalHotKey.swift; PtyKit/ZshIntegration.swift; docs/v2/tabs.md ("Restoring tabs");
RestoreKit (SessionStore, SavedOutput, SessionKeeper); TerminalPreview/AppController+Restore.swift; AccountKit/Model/Account.swift
(what accounts.json holds); SmartCardKit (FileKind: the first 8 KB; PageBody, MarkdownPage); GhosttyTerminalFixed TerminalFileStaging (dragged pictures);
SmartKit/CopyQuestion.swift and docs/v2/paste.md, "Programs and the clipboard".
Site: src/components/sections/Privacy.astro.
-->

Zembil è un terminale, quindi vede quello che digiti e quello che stampano i tuoi comandi. Tutto questo resta sul tuo Mac. Questa pagina elenca tutto ciò che Zembil legge, conserva e invia.

## Nessun tracciamento

Zembil non ha analytics, telemetria, invio di crash, pubblicità né registrazione. Non conta come lo usi e non invia da nessuna parte ciò che succede nel tuo terminale.

## Nessun permesso speciale

Zembil non chiede l’accesso ad Accessibilità, Monitoraggio input o Registrazione schermo. Il [tasto globale](/docs/global-key/) funziona senza.

I comandi che esegui in Zembil girano come parte di Zembil. Quindi quando un comando vuole accedere alle cartelle Scrivania, Documenti o Download, a un disco di rete o rimovibile, alla rete locale, alla fotocamera, al microfono o a un’altra app, macOS chiede a nome di Zembil, per esempio "Un comando che hai eseguito nel terminale vuole accedere alla cartella Scrivania." Ciò che autorizzi lì vale per i comandi che esegui in Zembil.

## Cosa passa sulla rete

Solo tre cose, e le ultime due solo se lo chiedi tu.

**Aggiornamenti.** Una volta al giorno Zembil chiede a `zembil.halil.works` se c’è una versione più recente. La richiesta dice al server quale versione di Zembil hai; il profilo di sistema facoltativo che il sistema di aggiornamento (Sparkle) può inviare è disattivato. Una nuova versione viene scaricata dalle release di Zembil su GitHub, e Zembil ne controlla la firma prima di estrarla. Puoi scegliere di installare tu gli aggiornamenti: vedi [Aggiornamenti](/docs/updates/).

**Account Claude**, solo se li hai attivati in Impostazioni → **Account Claude**. In quel caso Zembil interroga Anthropic, con l’accesso di ogni account salvato:

- `api.anthropic.com` per i limiti di utilizzo e il piano di ogni account,
- `platform.claude.com` per rinnovare l’accesso di un account salvato non in uso, quando ne viene letto l’utilizzo o prima che Zembil ci passi.

Zembil non rinnova mai l’accesso che Claude Code sta usando; lo fa Claude Code da solo. Con gli account Claude disattivati, Zembil non legge nessun accesso e non invia nulla ad Anthropic. Vedi [Account Claude](/docs/claude-accounts/).

**Pagine web e file Markdown nell’anteprima**, solo dopo che hai fatto clic su **Carica**. Un file HTML o Markdown che apri nell’[anteprima](/docs/preview-card/) non può collegarsi a internet da solo. Quando rimanda a internet, l’anteprima lo dice, e **Carica** permette solo a questa pagina di scaricare ciò che chiede, finché non chiudi l’anteprima; un file Markdown scarica solo le sue immagini.

Tutto il resto che vedi in Zembil, come il notch, la dashboard e il resto dell’anteprima, viene creato sul tuo Mac.

## Cosa legge Zembil sul tuo Mac

- **Ciò che gira nel terminale**, per mostrarlo e per sapere cosa sta facendo una scheda: il testo, il comando in esecuzione, la sua cartella e quando finisce. Zembil avvia zsh con una piccola integrazione propria che segnala queste cose; i tuoi file di zsh vengono letti come al solito e non vengono modificati. Niente di tutto questo viene registrato in un log. Viene scritto sul disco solo per riaprire le tue schede la volta dopo: vedi "Le tue schede e cosa mostravano" più sotto.
- **I file di sessione degli agenti**, per la [dashboard degli agenti](/docs/agents-dashboard/), e solo mentre la dashboard è sullo schermo: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`) e Cursor Agent (`~/.cursor/chats`). Zembil ne estrae solo numeri: token, orari, nomi dei modelli, id delle sessioni e cartelle dei progetti. Salta il testo delle tue conversazioni: non viene mai decodificato, salvato né mostrato.
- **L’elenco dei processi in esecuzione**, per mostrare quali sessioni di agenti sono attive adesso e quante risorse usano i comandi di una scheda (CPU, memoria).
- **File e cartelle che compaiono nel terminale**, quando ci punti sopra: se esistono e di che tipo sono, e per l’elenco di <kbd>⌘</kbd><kbd>Y</kbd> quando sono stati modificati l’ultima volta e al massimo i loro primi 8 KB, per distinguere il testo dagli altri file. Il resto di un file viene letto solo quando lo apri nell’[anteprima](/docs/preview-card/) e, con una pagina web o un file Markdown, viene letto anche ciò che usa: i file nella cartella della pagina, o le immagini indicate nel testo. Vedi [Percorsi e link intelligenti](/docs/smart-paths/).
- **Con gli account Claude attivi**: l’accesso di Claude Code nel tuo portachiavi (o in `~/.claude/.credentials.json`, se Claude Code lo tiene lì) e l’account con cui ha effettuato l’accesso in `~/.claude.json`, per salvare gli account e, a un cambio o a un nuovo accesso, per modificarli.

## I tuoi appunti

Quello che copi tu, selezionando del testo o con <kbd>⌘</kbd><kbd>C</kbd>, va subito negli appunti. Un programma nel terminale può solo chiederlo, anche uno su un altro computer via ssh, come fanno vim, tmux e Claude Code: Zembil ti mostra il testo con la domanda **Copiare questo testo?** e non viene copiato nulla finché non fai clic su **Copia**. Nessun programma può leggere i tuoi appunti attraverso Zembil.

## Cosa conserva Zembil

| Cosa | Dove |
|---|---|
| Le tue impostazioni | `~/Library/Preferences/works.halil.zembil.plist` |
| Con **Riapri le schede all’apertura di Zembil** attivo (all’inizio lo è): le tue schede e, da quando Zembil si chiude a quando si riapre, il testo che mostravano. Altri dettagli più sotto | `~/Library/Application Support/Zembil/Session` |
| L’indice della dashboard: fin dove è stato letto ogni file degli agenti e i suoi numeri, mai testo | `~/Library/Application Support/Zembil/agents-index.plist` |
| Con gli account Claude attivi: nomi, indirizzi e-mail, gli id di Anthropic dell’account e della sua organizzazione, il nome dell’organizzazione, piani, letture dell’utilizzo, la scadenza di ogni accesso e l’ordine degli account. Dopo un nuovo accesso anche una breve impronta a senso unico dell’accesso che Claude Code aveva prima; da questa non si può ricavare nessun accesso. Il file non contiene mai un accesso | `~/Library/Application Support/Zembil/accounts.json` |
| Con gli account Claude attivi: la cronologia degli account (cambi con orario, motivo e percentuali), mai un accesso | `~/Library/Application Support/Zembil/accounts-history.json` |
| Con gli account Claude attivi: gli accessi dei tuoi account salvati e le copie degli accessi trovati da Zembil che non appartenevano a nessun account salvato | Il tuo portachiavi di login, un elemento per accesso sotto `works.halil.zembil.accounts` |
| I clic sulle icone nella barra dei menu, per individuare problemi della barra dei menu: orari, posizioni sullo schermo e cosa ha deciso Zembil, mai il titolo di una scheda, un percorso, un account o testo digitato | `~/Library/Logs/Zembil/menubar.log`, al massimo 64 KB e un file più vecchio |
| Una copia di un’immagine che trascini nel terminale da un’altra app, come un browser, perché il programma nel terminale possa aprirla | `ghostty-paste` nella tua cartella temporanea; le copie più vecchie di un giorno spariscono la prossima volta che trascini un’immagine |
| Gli aggiornamenti scaricati, finché non vengono installati | `~/Library/Caches/works.halil.zembil` |
| Un file vuoto che impedisce l’avvio di una seconda copia di Zembil | `~/Library/Application Support/Zembil/running.lock` |

macOS può conservare anche una piccola cache web per il controllo degli aggiornamenti in `~/Library/HTTPStorages/works.halil.zembil`. Zembil scrive nel log di sistema di macOS qualche riga su se stesso, come quando si avvia e quale tasto globale ha preso, mai ciò che succede in una shell.

### Le tue schede e cosa mostravano

**Riapri le schede all’apertura di Zembil** in Impostazioni → **Generali** all’inizio è attivo. Finché è attivo, Zembil conserva in `~/Library/Application Support/Zembil/Session`:

- **Le tue schede**: il loro ordine e le divisioni, la cartella di ogni riquadro, i nomi che hai dato alle schede e in quali riquadri era in esecuzione Claude Code. Zembil lo scrive poco dopo ogni cambiamento e quando si chiude.
- **Cosa mostravano i tuoi riquadri**: quando Zembil si chiude, il testo di ogni riquadro, con i suoi colori e tutto ciò che potevi rivedere scorrendo indietro. Sono al massimo le ultime 10.000 righe (4 MB) di un riquadro e 32 MB in tutto. La schermata di un programma che occupa tutto il riquadro, come vim, viene esclusa.

Questo testo può contenere qualsiasi cosa abbiano stampato i tuoi comandi, anche una password o una chiave. I file non sono cifrati, ma può leggerli solo il tuo account utente, e la cartella resta fuori dai backup di Time Machine.

Quando si riapre, Zembil mostra di nuovo il testo ed elimina questi file. L’elenco delle schede resta finché l’interruttore è attivo.

Per non conservare niente di tutto questo, disattiva l’interruttore: Zembil elimina subito le schede e il testo. C’è lo stesso interruttore anche nella domanda che Zembil ti fa quando esci mentre dei comandi sono in esecuzione.

Per rimuovere tutto ciò che Zembil conserva, vedi [Disinstallazione](/docs/uninstall/).

## Questo sito

Questo sito non ha cookie, tracker né web font, e non carica nulla da altri server. Dove il sito mostra un video, il player di YouTube viene caricato da `youtube-nocookie.com` solo quando premi Play.
