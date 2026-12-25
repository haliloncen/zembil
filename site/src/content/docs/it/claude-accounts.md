---
title: Account Claude
description: Tieni più account Claude, passa dall’uno all’altro e guarda quanto resta di ogni limite.
section: agents
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/accounts.md; preview/Sources/AccountKit; preview/Sources/AccountViewKit; preview/Sources/accounts-demo/main.swift.
Pictures: settings-accounts, accounts-list, accounts-history, accounts-menubar (how to make them: site/PICTURES.md).
Note on accounts-settings (feat/acct-settings, 2026-12-19): the account cards moved from the agents dashboard's Claude Code tab to the
settings window's Claude accounts section, right under Account switching; the agents dashboard shows no accounts any more. The old
`accounts-demo cards` picture (accounts-settings) matched no place in the app and is gone; settings-accounts (`settings-demo
--window-pictures`, <code>-dark-7-accounts) shows the section at the window's first size with the cards on top.
Checked against the code: SettingsModel (claudeAccounts off, accountsMenuBar on), AccountSettings (autoSwitch off, readEvery
180 s, choices 180/300/600/900), AutoSwitchRules (90 / 95 in 50-99, gain 10 in 0-30, pause 5 min in 0-30 min, readings 20 min
in 5-60 min, priority, return on), Account.inRotation (on), AccountViewKitStrings (every label), AccountMenu (rows, Auto-switch,
Show accounts…, Rules and order…), AppController+Accounts (Show accounts… and a click on the notch's accounts notice open Settings → Claude accounts),
AccountsSectionView .settingsWindow (Change order… from two accounts, opens the accounts panel), PanelListCard (right-click Rename,
empty name = default), AccountCardView (the settings window's cards: double-click rename, right-click Rename and Remove Account),
accounts.md (switch transaction, immediate even during a turn, sign-in in a scratch folder, claude-swap, accounts.json),
How long a login lasts: AccountViewKit/LoginLine.swift, AccountsLink.islandNotice, AccountMenu.rows; AccountKit Account.loginTime (soon = 3 days), AutoSwitchPolicy, AccountService (sayLoginEnds, finishSignIn);
the 30 days and "using Claude Code does not extend it": code.claude.com/docs/en/authentication and accounts.md, "The end of a login".
-->

Zembil può conservare gli accessi di più account Claude e far passare Claude Code dall’uno all’altro, a mano o da solo prima di un limite di utilizzo. Mostra quanto è stato usato del limite di 5 ore e di quello settimanale di ogni account, nella barra dei menu, nel notch e nella finestra delle impostazioni.

## Attivali

La funzione è disattivata in modo predefinito, e finché è disattivata Zembil non legge per lei nessun accesso, nessun file di Claude e nulla dalla rete.

Apri Impostazioni (<kbd>⌘</kbd><kbd>,</kbd>) → **Account Claude** e attiva **Cambio account**. Più in basso, dopo le card degli account, l’interruttore **Mostra nella barra dei menu** (attivo di default) dà agli account un elemento tutto loro nella barra dei menu.

Una volta attivata, gli account compaiono in tre posti:

- **L’elemento nella barra dei menu**: fai clic per il pannello degli account.
- **La finestra delle impostazioni**: in Impostazioni → **Account Claude**, subito sotto **Cambio account**, una card per ogni account, con **Salva accesso attuale** e **Accedi con un altro account** sotto. **Mostra nella barra dei menu** e la scheda **Cambio automatico** vengono dopo le card; scorri in basso per vederle. **Mostra account…** nel menu del notch apre questa sezione.
- **Il notch**: tieni il puntatore sull’isola e l’account attivo è in fondo al suo elenco. Fai clic su quella riga per un menu con tutti gli account, **Cambio automatico**, **Mostra account…** e **Regole e ordine…**.

![La sezione Account Claude della finestra delle impostazioni: Cambio account, una card per ciascuno dei tre account con il suo piano, l’utilizzo di 5 ore e settimanale e Nel cambio auto, poi Salva accesso attuale, Accedi con un altro account, Cambia l’ordine… e Mostra nella barra dei menu](/img/docs/en/settings-accounts.webp "Impostazioni → Account Claude")

## Aggiungi account

- **Salva accesso attuale** conserva l’account con cui Claude Code ha effettuato l’accesso in questo momento.
- **Accedi con un altro account** apre una nuova scheda che esegue l’accesso di Claude Code in una cartella temporanea separata, così il tuo accesso attuale non viene toccato. Zembil impedisce al browser di aprirsi da solo: apri il link che la scheda stampa nel browser in cui è collegato l’account che vuoi. Quando l’accesso termina, Zembil salva il nuovo account e rimuove la copia temporanea.

Se Claude Code ha effettuato l’accesso con un account che non hai salvato, il pannello lo dice e propone **Salva**.

Si può passare solo tra accessi Claude. Se Claude Code usa una chiave API, Zembil te lo dice e la lascia stare.

## Cambia account

Fai clic su **Passa** nella card di un account (nel pannello, prima apri la card), oppure scegli l’account nel menu del notch. Da quel momento Claude Code usa quell’account.

![Il pannello degli account: in alto l’account attivo con il suo utilizzo, poi quattro account in ordine di priorità, il primo aperto con i suoi dettagli](/img/docs/it/accounts-list.webp "Il pannello degli account")

Un cambio, manuale o automatico, avviene subito, anche mentre Claude sta rispondendo. Claude Code prende il nuovo account entro circa 30 secondi e va avanti; non serve riavviarlo.

Cosa fa un cambio, passo per passo:

1. Zembil controlla prima che l’account scelto possa ancora accedere, rinnovando il suo accesso presso Anthropic. Se Anthropic lo rifiuta, non cambia nulla e l’account mostra **Accedi di nuovo**.
2. Prende gli stessi lock che Claude Code usa per il suo accesso, così i due non scrivono mai nello stesso momento.
3. Salva l’accesso attuale nella copia di quell’account nel tuo portachiavi. Anche un accesso che non appartiene a nessun account salvato viene conservato, mai perso.
4. Mette l’accesso dell’account scelto dove Claude Code lo tiene e cambia solo la voce dell’account in `~/.claude.json`. Ogni altro byte di quel file resta com’era.
5. Rilegge entrambi. Se qualcosa non va, rimette l’accesso precedente.

Zembil non rinnova mai l’accesso dell’account attivo; lo fa Claude Code da solo, e due programmi che rinnovano lo stesso accesso si annullerebbero a vicenda.

Dopo un cambio, il notch dice **Ora in uso: …** per qualche secondo. Fai clic per aprire Impostazioni → **Account Claude**.

> [!NOTE]
> Se claude-swap è in esecuzione, Zembil non cambia affatto account e dice **claude-swap sta gestendo gli account**. Chiudi claude-swap per lasciare che Zembil cambi account.

## Cambio da solo

Attiva **Cambio automatico** nel pannello, nella scheda **Cambio automatico** di Impostazioni → **Account Claude** o nel menu del notch (è disattivato in modo predefinito). Quando l’account attivo raggiunge la sua soglia, Zembil passa all’account successivo che:

- ha **Usa nel cambio automatico** attivo (**Nel cambio auto** sulle card della finestra delle impostazioni; ogni account parte con questa opzione attiva),
- ha un accesso attivo, non scaduto,
- ha una lettura recente e
- ha chiaramente più margine dell’account attivo.

Le regole sono nella finestra delle impostazioni: Impostazioni → **Account Claude**, nella scheda **Cambio automatico**. **Regole ›** nel pannello degli account le apre lì. **Regole e ordine…** nel menu del notch e **Cambia l’ordine…** sotto le card della finestra delle impostazioni (con due account o più) aprono il pannello degli account, dove imposti anche l’ordine.

| Regola | Predefinito | Cosa fa |
|---|---|---|
| **Soglia 5 ore** | 90% | Lascia un account quando il suo utilizzo di 5 ore arriva a questo valore (dal 50 al 99%). |
| **Soglia settimanale** | 95% | Lascia un account quando il suo utilizzo settimanale arriva a questo valore (dal 50 al 99%). |
| **Account successivo** | **Per priorità** | **Per priorità** usa l’account più in alto nell’elenco che ha margine. **Più margine** usa l’account con più margine. |
| **Torna alla priorità** | Attivo | Quando un account più in alto si azzera e ha di nuovo margine, torna a quello. |

Sotto **Altro**:

| Regola | Predefinito | Cosa fa |
|---|---|---|
| **Guadagno minimo** | 10 punti | L’account successivo deve avere almeno questi punti di margine in più (da 0 a 30). |
| **Pausa tra i cambi** | 5 min | Almeno questo tempo tra due cambi automatici, a meno che un account non sia al limite (da nessuna pausa a 30 minuti). |
| **Le letture valgono** | 20 min | Una lettura più vecchia conta come sconosciuta finché l’account non viene riletto (da 5 a 60 minuti). |

Il pannello ti dice anche cosa succederebbe dopo, per esempio "Passerebbe a Personale al 95% della settimana". La scheda **Cambio automatico** nelle impostazioni dice lo stesso.

Alcune cose utili da sapere:

- **La priorità è l’ordine dell’elenco.** Trascina in alto o in basso la card di un account nel pannello per cambiarlo.
- **Una soglia conta solo per i limiti che un account ha.** Alcuni account non hanno il limite di 5 ore o quello settimanale; al posto di una barra mostrano **Nessun limite di 5 ore** o **Nessun limite settimanale**.
- **Il ritorno segue solo un cambio automatico, e solo con Per priorità.** Dopo che hai cambiato a mano, o hai fatto tu l’accesso a un altro account in Claude Code, Zembil ti lascia lì.
- **Quando tutti gli account sono al limite**, Zembil resta dov’è e lo dice nel notch, con il tempo che manca prima che il primo account abbia di nuovo margine.

### Quando un account non si può usare

Prima di cambiare, Zembil controlla l’accesso dell’account presso Anthropic, così il cambio automatico non porta mai Claude Code su un accesso che non funziona più.

- **L’accesso dell’account è scaduto:** Zembil passa subito all’account successivo adatto e te lo dice: "Ora in uso: Personal · Work richiede di accedere di nuovo".
- **Il controllo non riesce per un altro motivo**, come la mancanza di connessione o un server sovraccarico: Zembil riprova una volta con lo stesso account dopo due secondi, poi passa al successivo. A quell’account torna più tardi, all’inizio dopo 30 secondi e al massimo dopo 10 minuti.
- **L’accesso dell’account in uso scade o smette di funzionare:** Zembil lascia anche quell’account, senza aspettare che raggiunga una soglia. Quando tutti gli altri account sono oltre la loro soglia, prende quello con più margine che non è ancora al limite. Se esci tu con `/logout`, Zembil non cambia nulla.
- **Nessun altro account è utilizzabile:** Zembil resta dov’è e dice **Nessun altro account può essere usato**.

## Quanto dura un accesso

Un accesso Claude scade circa 30 giorni dopo che lo hai effettuato. Usare Claude Code non lo fa durare di più; serve accedere di nuovo ([Anthropic lo spiega qui](https://code.claude.com/docs/en/authentication#check-when-a-stored-login-ends)).

Per questo la card di ogni account, nella finestra delle impostazioni e nel pannello degli account, dice quanto dura ancora il suo accesso, per esempio **Accesso: scade tra 24 giorni**. Tieni il puntatore su questa riga per vedere la data. Claude può terminare l’accesso qualche giorno prima. Se un accesso non dice quando scade, la card dice **Accesso: scadenza ignota**; la data compare dopo il prossimo accesso.

- **Negli ultimi 3 giorni** la riga diventa un avviso con il pulsante **Rinnova accesso…**. (Nell’elenco del pannello, apri la card per vedere il pulsante.) Apre una nuova scheda con l’accesso per quell’account, proprio come **Accedi con un altro account**. Te lo dice anche il notch, una volta sola: **Accesso: scade tra 3 giorni**, con il nome dell’account. Non dice nulla di un account che non è in uso e ha **Usa nel cambio automatico** disattivato.
- **Puoi accedere di nuovo anche prima.** Fai clic con il tasto destro sulla card dell’account nella finestra delle impostazioni e scegli **Rinnova accesso…**. Se è l’account in uso, Zembil passa subito il nuovo accesso a Claude Code.
- **Quando un accesso è scaduto**, la card dice **Accesso scaduto** e mostra **Accedi di nuovo**. Non puoi passare a quell’account finché non accedi.

Quando l’accesso dell’account in uso scade, **Cambio automatico** passa a un account con un accesso ancora valido. Se nessun account può subentrare, il notch dice **Accesso scaduto; nessun altro account libero**. Se **Cambio automatico** è disattivato, dice **Accesso scaduto; deve accedere di nuovo**.

## Cronologia

Il pannello degli account tiene una cronologia di ciò che è successo ai tuoi account: dopo una notte di agenti al lavoro, vedi cosa ha fatto il cambio automatico. Fai clic sull’orologio alla fine della riga **Regole ›** nel pannello degli account; **Indietro** o <kbd>Esc</kbd> ti riporta agli account. Se non c’è nessun account salvato, l’orologio è in cima al pannello.

**Cronologia** elenca, dal più recente, sotto **Oggi**, **Ieri** e le date precedenti:

- ogni cambio, **Manuale** o **Automatico**, con il motivo (per esempio «limite di 5 ore al 95%») e l’uso di 5 ore e settimanale degli account in quel momento,
- i cambi non riusciti, e perché,
- gli accessi cambiati fuori da Zembil, come `/login` in un terminale (**Modifica fuori da Zembil**),
- gli account aggiunti o rimossi, gli accessi rifiutati e i momenti in cui ogni account era al limite.

![La pagina Cronologia del pannello degli account: cambi manuali e automatici sotto Oggi, Ieri e un giorno precedente, ognuno con l’ora, i due account, il motivo e l’uso in quel momento; in fondo, Conservata per 30 giorni, fino a 1000 voci e Cancella…](/img/docs/it/accounts-history.webp "Cronologia")

Le voci restano 30 giorni, fino a 1000; le più vecchie se ne vanno per prime. Si vedono le prime 100, e **Mostra precedenti** ne aggiunge altre 100. **Cancella…** in fondo alla pagina chiede conferma sulla pagina stessa, poi cancella tutta la cronologia.

## L’elemento nella barra dei menu

L’elemento degli account mostra una persona dentro un anello; la parte accesa dell’anello è l’utilizzo dell’account attivo. In **Nella barra dei menu** nel pannello scegli cosa compare accanto:

| Scelta | Cosa mostra l’elemento |
|---|---|
| **Auto** (predefinito) | Ciò che l’account ha: entrambi i valori impilati, oppure l’unico limite che ha |
| **5 h** | Il valore di 5 ore |
| **Settimana** | Il valore settimanale |
| **5 h + settimana** | Entrambi i valori, impilati |
| **Barre** | Una minuscola barra per ogni limite |
| **Icona** | Solo l’icona |

**Mostra il nome dell’account** mette il nome dell’account attivo prima dei valori; un account che non hai mai rinominato mostra lì le sue iniziali. L’elemento diventa ambra quando l’account attivo raggiunge la sua soglia, e rosso al 100% o quando il suo accesso è scaduto. Nel pannello l’utilizzo diventa ambra a 15 punti dalla soglia e corallo alla soglia.

![L’elemento degli account nella barra dei menu in tutti i suoi aspetti](/img/docs/it/accounts-menubar.webp "L’elemento nella barra dei menu")

Per nascondere l’elemento, disattiva **Mostra nella barra dei menu** in Impostazioni → **Account Claude**. Tutto resta raggiungibile dal notch e dalla finestra delle impostazioni. Anche **Nella barra dei menu** e **Mostra il nome dell’account** sono in quella sezione.

## Nomi

All’inizio un account prende il nome dal suo indirizzo e-mail, la parte prima della @. Per dargli un nome che riconosci, fai clic con il tasto destro sulla sua card nel pannello o nella finestra delle impostazioni e scegli **Rinomina** (oppure fai clic sulla matita accanto all’e-mail in una card aperta del pannello), oppure fai doppio clic sul suo nome in una card della finestra delle impostazioni. Digita il nome e premi <kbd>↩</kbd>. Un nome vuoto torna a quello predefinito.

Per rimuovere un account, fai clic con il tasto destro sulla sua card in Impostazioni → **Account Claude** e scegli **Rimuovi account**, poi **Rimuovi**. Insieme all’account se ne va anche la sua copia nel portachiavi.

## Quanto spesso Zembil legge i limiti

**Intervallo di lettura** nel pannello imposta quanto spesso viene letto l’utilizzo dell’account attivo: 3 (predefinito), 5, 10 o 15 minuti. Anthropic risponde a circa 30 richieste di utilizzo per account all’ora, quindi Zembil non legge mai più spesso di ogni 3 minuti. **Aggiorna** rilegge, ma non prima dello stesso intervallo. Gli account che non stai usando vengono letti meno spesso, a meno che il cambio automatico non abbia bisogno di una loro lettura recente.

Se Anthropic risponde "troppe richieste", Zembil aspetta di più da solo prima di chiedere di nuovo. Un account il cui accesso è scaduto mostra **Accedi di nuovo** e non viene letto finché non lo fai.

## Dove sono i dati

- **Accessi**: Zembil conserva le sue copie nel tuo portachiavi di login, un elemento tutto suo per ogni account salvato, e mai in un file proprio.
- **Tutto il resto** (nomi, e-mail, piani, le ultime letture, la scadenza di ogni accesso, l’ordine e lo stato delle regole) è in `~/Library/Application Support/Zembil/accounts.json`, leggibile solo da te. Non contiene né token né password.
- **La cronologia** è in `~/Library/Application Support/Zembil/accounts-history.json`, leggibile solo da te: nomi degli account, orari, percentuali e motivi. Non contiene né token né password.
- **I file di impostazioni** che esporti contengono l’interruttore e le regole, mai gli account.
- **Rete**: Zembil chiede ad Anthropic l’utilizzo e il piano di ogni account salvato e rinnova l’accesso di un account salvato quando lo legge o ci passa. Nient’altro.

Altro in [Privacy](/docs/privacy/).
