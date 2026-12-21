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
preview/Sources/TerminalPreview/Log.swift; HotKeyKit/GlobalHotKey.swift; PtyKit/ZshIntegration.swift.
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
- `platform.claude.com` per rinnovare l’accesso di un account salvato non in uso, quando ne viene letto l’utilizzo o ci passi.

Zembil non rinnova mai l’accesso che Claude Code sta usando; lo fa Claude Code da solo. Con gli account Claude disattivati, Zembil non legge nessun accesso e non invia nulla ad Anthropic. Vedi [Account Claude](/docs/claude-accounts/).

**Pagine web nell’anteprima**, solo dopo che hai fatto clic su **Carica**. Un file HTML che apri nell’[anteprima](/docs/preview-card/) non può collegarsi a internet da solo. Quando rimanda a internet, l’anteprima lo dice, e **Carica** permette solo a questa pagina di scaricare ciò che chiede, finché non chiudi l’anteprima.

Tutto il resto che vedi in Zembil, come il notch, la dashboard e il resto dell’anteprima, viene creato sul tuo Mac.

## Cosa legge Zembil sul tuo Mac

- **Ciò che gira nel terminale**, per mostrarlo e per sapere cosa sta facendo una scheda: il testo, il comando in esecuzione, la sua cartella e quando finisce. Zembil avvia zsh con una piccola integrazione propria che segnala queste cose; i tuoi file di zsh vengono letti come al solito e non vengono modificati. Niente di tutto questo viene scritto sul disco o registrato in un log.
- **I file di sessione degli agenti**, per la [dashboard degli agenti](/docs/agents-dashboard/), e solo mentre la dashboard è sullo schermo: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`) e Cursor Agent (`~/.cursor/chats`). Zembil ne estrae solo numeri: token, orari, nomi dei modelli, id delle sessioni e cartelle dei progetti. Salta il testo delle tue conversazioni: non viene mai decodificato, salvato né mostrato.
- **L’elenco dei processi in esecuzione**, per mostrare quali sessioni di agenti sono attive adesso e quante risorse usano i comandi di una scheda (CPU, memoria).
- **File e cartelle che compaiono nel terminale**, quando ci punti sopra: se esistono e di che tipo sono, e per l’elenco di <kbd>⌘</kbd><kbd>Y</kbd> quando sono stati modificati l’ultima volta. Il contenuto di un file viene letto solo quando lo apri nell’[anteprima](/docs/preview-card/). Vedi [Percorsi e link intelligenti](/docs/smart-paths/).
- **Con gli account Claude attivi**: l’accesso di Claude Code nel tuo portachiavi (o in `~/.claude/.credentials.json`, se Claude Code lo tiene lì) e l’account con cui ha effettuato l’accesso in `~/.claude.json`, per salvare gli account e, quando cambi, per modificarli.

## Cosa conserva Zembil

| Cosa | Dove |
|---|---|
| Le tue impostazioni | `~/Library/Preferences/works.halil.zembil.plist` |
| L’indice della dashboard: fin dove è stato letto ogni file degli agenti e i suoi numeri, mai testo | `~/Library/Application Support/Zembil/agents-index.plist` |
| Con gli account Claude attivi: nomi, indirizzi e-mail, piani, letture dell’utilizzo e l’ordine degli account, mai un accesso | `~/Library/Application Support/Zembil/accounts.json` |
| Con gli account Claude attivi: la cronologia degli account (cambi con orario, motivo e percentuali), mai un accesso | `~/Library/Application Support/Zembil/accounts-history.json` |
| Con gli account Claude attivi: gli accessi dei tuoi account salvati | Il tuo portachiavi di login, un elemento per account sotto `works.halil.zembil.accounts` |
| I clic sulle icone nella barra dei menu, per individuare problemi della barra dei menu: orari, posizioni sullo schermo e cosa ha deciso Zembil, mai il titolo di una scheda, un percorso, un account o testo digitato | `~/Library/Logs/Zembil/menubar.log`, al massimo 64 KB e un file più vecchio |
| Gli aggiornamenti scaricati, finché non vengono installati | `~/Library/Caches/works.halil.zembil` |
| Un file vuoto che impedisce l’avvio di una seconda copia di Zembil | `~/Library/Application Support/Zembil/running.lock` |

macOS può conservare anche una piccola cache web per il controllo degli aggiornamenti in `~/Library/HTTPStorages/works.halil.zembil`. Zembil scrive nel log di sistema di macOS qualche riga su se stesso, come quando si avvia e quale tasto globale ha preso, mai ciò che succede in una shell.

Per rimuovere tutto, vedi [Disinstallazione](/docs/uninstall/).

## Questo sito

Questo sito non ha cookie, tracker né web font, e non carica nulla da altri server. Dove il sito mostra un video, il player di YouTube viene caricato da `youtube-nocookie.com` solo quando premi Play.
