---
title: Il tasto globale
description: Mostra e nascondi Zembil da qualsiasi app con F1, oppure scegli un altro tasto.
section: start
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/hotkey.md; preview/Sources/HotKeyKit (GlobalHotKey, HotKeyCombo, HotKeyCapture,
HotKeyLaunch, HotKeyKitStrings); preview/Sources/SettingsKit/Sections/ShortcutSection.swift; TerminalPreview/AppController+HotKey.swift.
Pictures: settings-shortcuts (how to make them: site/PICTURES.md).
-->

Zembil ha un tasto che funziona ovunque: <kbd>F1</kbd>. Premilo in qualsiasi app e il pannello del terminale scende dall’alto dello schermo. Premilo di nuovo e il pannello sparisce.

## Premi F1

<kbd>F1</kbd> mostra il pannello se è nascosto e lo nasconde se è visibile. Funziona qualunque sia l’app in primo piano.

Il tasto non richiede permessi: Zembil non chiede l’accesso ad Accessibilità o a Monitoraggio input. Continua a funzionare anche quando un’altra app ha un campo password aperto, cioè quando macOS nasconde la tastiera alla maggior parte delle app.

Il pannello nella barra dei menu ti ricorda il tasto sotto il nome di Zembil ("**F1** mostra e nasconde") e il menu classico lo mostra dopo **Mostra pannello**, come in "Mostra pannello (F1)". Vedi [La barra dei menu](/docs/menu-bar/).

> [!NOTE]
> Finché <kbd>F1</kbd> è il tasto di Zembil, l’app in primo piano non lo riceve. Alcune app usano <kbd>F1</kbd> per l’Aiuto. Se lì ti serve, scegli un altro tasto come spiegato più sotto.

## F1 cambia invece la luminosità

Su molte tastiere Mac la fila superiore regola luminosità, volume e così via, e i tasti F richiedono <kbd>fn</kbd>. Puoi fare in uno di questi due modi:

- Premi <kbd>fn</kbd><kbd>F1</kbd>. Sulle tastiere più recenti <kbd>fn</kbd> è il tasto con il globo.
- Oppure fai in modo che la fila superiore invii i tasti F: Impostazioni di Sistema → Tastiera → **Abbreviazioni da tastiera…** → **Tasti funzione** e attiva **Usa i tasti F1, F2 e così via come tasti funzione standard**.

Quando il tuo Mac richiede <kbd>fn</kbd>, le impostazioni di Zembil lo dicono sotto il tasto: "Su questo Mac, premilo con fn".

## Scegli un altro tasto

1. Apri le impostazioni: <kbd>⌘</kbd><kbd>,</kbd> mentre il pannello è abbassato, oppure **Impostazioni** nel pannello della barra dei menu.
2. Vai a **Tasti**.
3. Sotto **Mostra e nascondi il pannello**, fai clic sul tasto grande ("Fai clic per modificare").
4. Quando compare "Premi la nuova abbreviazione", premi i tasti che vuoi.

Il nuovo tasto funziona subito e viene salvato.

![La sezione Tasti delle impostazioni: il tasto grande F1 sotto Mostra e nascondi il pannello e, più in basso, l’elenco delle abbreviazioni proprie dell’app](/img/docs/it/settings-shortcuts.webp "Impostazioni → Tasti")

Quali tasti puoi usare:

- **Da F1 a F20** funzionano da soli o con <kbd>⌘</kbd>, <kbd>⌥</kbd>, <kbd>⌃</kbd> o <kbd>⇧</kbd>.
- **Qualsiasi altro tasto** richiede <kbd>⌘</kbd>, <kbd>⌥</kbd> o <kbd>⌃</kbd>, per esempio <kbd>⌃</kbd><kbd>⌥</kbd><kbd>Space</kbd>. Un tasto come una lettera o <kbd>Space</kbd>, da solo o solo con <kbd>⇧</kbd>, impedirebbe di digitare quel tasto ovunque, quindi Zembil lo rifiuta, per esempio: "Spazio da solo non funziona; aggiungi ⌘, ⌥ o ⌃".

Mentre Zembil aspetta il nuovo tasto, quello vecchio non fa nulla. Per fermarti senza cambiare nulla, premi <kbd>Esc</kbd>, fai clic su **Annulla** o fai di nuovo clic sul tasto grande.

Se hai scelto un altro tasto, **Usa F1** sopra il tasto grande ti riporta a quello predefinito.

Se macOS rifiuta un tasto, Zembil lo dice sotto il tasto, per esempio "Impossibile registrare ⌃⌥Spazio (errore -50). Prova un altro tasto.", e continua ad aspettarne un altro.

L’elenco sotto **Nell’app** mostra le altre abbreviazioni di Zembil. Quelle non si possono cambiare; le trovi tutte in [Abbreviazioni da tastiera](/docs/shortcuts/).

## Quando un’altra app usa già il tasto

macOS permette a due app di prendere lo stesso tasto. Una pressione può allora aprire entrambe le app, oppure solo l’altra. Per questo, prima di prendere il suo tasto, Zembil controlla se un’altra app lo usa già.

Se è così, Zembil prende comunque il tasto, così continua a funzionare dove può, e te lo dice:

- **Nel notch**, per 30 secondi: "F1 è usato da un’altra app", con **Usa F2** e **Cambia abbreviazione…**. Un clic sulla card apre le impostazioni dei tasti.
- **In Impostazioni → Tasti**: la stessa frase in arancione sotto il tasto, con gli stessi due pulsanti.
- **Nel pannello della barra dei menu**: un avviso al posto di "F1 mostra e nasconde", con gli stessi due pulsanti. Il menu classico mostra "F1 è usato da un’altra app; scegli un’altra abbreviazione…".

I pulsanti:

- **Usa F2** passa subito a <kbd>F2</kbd> e lo mantiene. Zembil lo propone solo finché non risulta che un’altra app usi <kbd>F2</kbd>.
- **Cambia abbreviazione…** apre Impostazioni → Tasti e aspetta un nuovo tasto.

Finché il tasto è condiviso, Zembil non lo mostra nei suoi menu e nel notch, perché potrebbe non fare quello che promette. Quando l’altra app si chiude, Zembil richiede di nuovo il tasto. Se ora è libero, gli avvisi spariscono e il tasto torna nei menu.

Se il notch non può mostrare l’avviso (hai disattivato **Mostra lo stato quando il pannello è nascosto** in Impostazioni → **Notch**, oppure il tuo schermo non ha il notch e la capsula nella barra dei menu è disattivata), il pannello lo dice una volta in cima al terminale la prossima volta che scende.

> [!NOTE]
> Zembil vede solo le app che prendono il tasto come abbreviazione nel modo consueto. Non vede un’app che osserva la tastiera in altri modi e non può sapere se la fila superiore della tastiera è impostata per regolare la luminosità (vedi sopra). Se il tasto apre anche qualcos’altro e Zembil non dice nulla, scegli un altro tasto in Impostazioni → Tasti.

## Quando Zembil parte con F2

La prima volta che Zembil si avvia, prova <kbd>F1</kbd>. Se un’altra app ha già <kbd>F1</kbd>, Zembil prende invece <kbd>F2</kbd>, lo mantiene e lo dice una volta nel notch: "Zembil usa F2" e "Un’altra app usa F1", con **Cambia abbreviazione…**. Se anche <kbd>F2</kbd> è occupato, Zembil resta su <kbd>F1</kbd>, condiviso, e propone solo **Cambia abbreviazione…**.

Le prime build di anteprima di Zembil usavano <kbd>F2</kbd>. Il primo avvio di una build con <kbd>F1</kbd> sposta un <kbd>F2</kbd> semplice su <kbd>F1</kbd>, una sola volta. Qualsiasi altro tasto che hai scelto resta com’è. Se rivuoi <kbd>F2</kbd>, sceglilo nelle impostazioni: lo spostamento non avviene più. Se in quel momento un’altra app usa <kbd>F1</kbd>, Zembil resta su <kbd>F2</kbd> e dice "Zembil resta su F2".
