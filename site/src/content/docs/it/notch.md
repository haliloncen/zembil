---
title: Il notch e le mascotte
description: Cosa ti dice l’isola nel notch e le mascotte che ci vivono.
section: look
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/mascot.md; docs/v2/capsule.md; docs/v2/busy.md; docs/v2/bat.md; docs/v2/flame.md; docs/v2/zembil.md; docs/v2/play.md; docs/v2/stroll.md; preview/Sources/NotchKit; preview/Sources/SettingsKit (Notch section).
Pictures: mascot-cast, island-tools, capsules, mascot-menu, settings-notch (how to make them: site/PICTURES.md).
Checked against the code: NotchSection.swift (rows and order), SettingsModel (defaults: status on, hover on, capsule on,
minimum 10 s in 0-60, stays open 5 s in 0-15 with 0 = Off, place Below, motion Normal), Settings.swift (mascot defaults to
the bat), MascotKind.offered/title, MascotPerch.canHangBelow (bat only), NotchIsland (isPanelOpen draws nothing,
showsStatus off keeps only the mascot, minimumSeconds, cardSeconds, answersEnabled = false so no Yes/No), NotchKitStrings
(Open Tab, Take a Stroll, Play), AppController.setUpIsland (.open(nil) toggles the panel), stroll.md (Playful 4-10 min,
Normal 20-40 min, Calm never on its own; none with Reduce Motion or Low Power Mode), play.md (menu rows only when they
would work, none with Reduce Motion, closes after 8 s), capsule.md (810 pt rule, compact form, full screen).
-->

## L’isola

Zembil trasforma il notch del tuo Mac in un piccolo display di stato, l’**isola**. Mentre il pannello è nascosto, mostra cosa stanno facendo le tue schede:

- **In esecuzione**: un anello gira accanto al notch. Quando il programma segnala il suo avanzamento, l’anello invece si riempie e l’isola mostra la percentuale.
- **In attesa**: un punto interrogativo arancione. Un agente come Claude Code ha bisogno della tua conferma o aspetta una tua risposta.
- **Finito**: una spunta verde quando un comando o un agente finisce.
- **Errore**: una croce rossa quando finisce con un errore.

Quando un comando finisce, fallisce o chiede qualcosa, sotto il notch si apre per qualche secondo una piccola card che dice cos’è successo. Poi si rimpicciolisce di nuovo nel segno finché non hai visto il risultato.

![L’isola nelle sue forme: un piccolo segno di lavoro in corso, una card che chiede conferma, una card per i test superati, l’elenco di tre schede in esecuzione e gli stessi stati nella capsula della barra dei menu](/img/docs/it/island-tools.webp "L’isola, le sue card e il suo elenco")

Mentre il pannello è abbassato, l’isola non mostra nulla: le schede nel pannello mostrano le stesse notizie.

## Clic e passaggio del puntatore

- **Fai clic sull’isola** e il pannello scende; fai di nuovo clic mentre il pannello è abbassato e il pannello sale, proprio come con il tasto globale. Quando l’isola mostra una notizia, il clic apre il pannello su quella scheda.
- **Fai clic su una card** o sul suo pulsante **Apri scheda** per andare dritto a quella scheda e a quel riquadro.
- **Tieni il puntatore sull’isola** per vedere l’elenco di tutto ciò che è in esecuzione, con da quanto tempo gira o a che punto è. Fai clic su una riga per andare alla sua scheda.

Quando gli [account Claude](/docs/claude-accounts/) sono attivi, una riga in fondo all’elenco mostra l’account attivo e il suo utilizzo. Fai clic su di essa per il menu degli account.

> [!NOTE]
> L’isola non risponde mai al posto tuo alla domanda di un agente. La card di un agente in attesa ti porta solo alla sua scheda, dove rispondi tu.

## Senza notch

Su uno schermo senza notch, Zembil mette invece una piccola **capsula** di vetro al centro della barra dei menu. Mostra la mascotte, cosa è in esecuzione (per esempio "Claude Code" o il comando), l’argomento dell’agente o la cartella quando c’è spazio, e da quanto tempo gira o la sua percentuale. Le card e l’elenco nascono da lei proprio come dal notch.

![Una capsula nella barra dei menu: il pipistrello, pnpm test in esecuzione nella cartella web da 42 minuti e l’anello che gira](/img/docs/capsules.webp "La capsula su uno schermo senza notch")

La capsula resta vicino al centro per non coprire i menu dell’app in primo piano. Su uno schermo più stretto mantiene la forma compatta: la mascotte e il segno. Quando non c’è nulla da segnalare si chiude; su un Mac senza alcun notch resta una piccola capsula come casa della mascotte. Se preferisci non averla, disattiva **Mostra nella barra dei menu senza notch** in Impostazioni → **Notch**.

Quando un’app a tutto schermo nasconde la barra dei menu, il lavoro in corso non viene mostrato lì; domande e risultati arrivano comunque come card a sé.

Con più schermi, la mascotte vive su quello con il notch. Le capsule sugli altri ne ricevono una copia più discreta finché hanno qualcosa da segnalare.

## Le mascotte

Accanto al notch vive una piccola creatura, anche quando non succede nulla. Scegline una in Impostazioni → **Notch** → **Mascotte**:

- **Pipistrello**: la mascotte dell’icona dell’app, e quella predefinita. Pende dal bordo del notch, avvolto nelle sue ali.
- **Tekir**: un gatto soriano grigio sdraiato nel notch, con zampe e coda oltre il bordo.
- **Alev**: una piccola fiamma viva che brucia più alta quanto più c’è da fare.
- **Zembil**: il cesto intrecciato da cui l’app prende il nome, calato con una corda, con gli occhi che sbirciano oltre il bordo.
- **Nessuna**: nessuna mascotte. L’isola mostra comunque i suoi segni e le sue card.

![Pipistrello (sotto e accanto al notch), Tekir, Alev e Zembil in ogni stato d’animo: inattivo, assonnato, addormentato, al lavoro, in attesa, finito ed errore](/img/docs/mascot-cast.webp "Pipistrello, Tekir, Alev e Zembil")

Ognuna mostra le notizie dell’isola a modo suo, ma i segnali sono comuni, così leggi lo stato d’animo chiunque ci sia:

| Stato d’animo | Segnale | Pipistrello | Tekir | Alev | Zembil |
|---|---|---|---|---|---|
| Inattivo | calmo, piccolo | avvolto, occhi socchiusi | zampe oltre il bordo | una fiamma bassa | tirato su |
| Al lavoro | qualcosa con cui lavorare | anelli d’eco | un gomitolo di lana | tre lingue alte | pane e porro nel cesto |
| In attesa | **un** arto alzato, ti guarda | un’ala aperta | una zampa alzata | una lingua alzata | calato con una card |
| Finito | **entrambi** alzati, ride | entrambe le ali | entrambe le zampe | entrambe le lingue | ride, una stella |
| Errore | fuori forma | appeso per un piede | spiaccicato, orecchie basse | spento, fumo | rovesciato |
| Addormentato | occhi chiusi | avvolto nel mantello | testa giù | una brace | palpebre chiuse |

Dopo qualche minuto senza che succeda nulla, la mascotte si appisola e poi si addormenta. I suoi occhi seguono il puntatore quando si avvicina, e un puntatore che resta vicino per un momento la sveglia. Un clic la fa saltellare e poi apre il pannello come un clic sull’isola.

La mascotte resta ferma mentre gli schermi sono in stop, lo schermo è bloccato o un’app a tutto schermo nasconde la barra dei menu.

### Sotto o accanto al notch

Il pipistrello può pendere **Sotto** il notch o stare **Accanto**, nello spazio a sinistra della fotocamera. Gli altri stanno sempre accanto. Un pipistrello appeso sale quando il puntatore si avvicina o il pannello si apre e ridiscende quando la via è libera. Quando sotto di lui ci sono i pulsanti chiudi, riduci a icona e zoom di una finestra, pende un po’ di lato, oppure resta su se non c’è spazio.

## Gioca con una mascotte

Fai clic con il tasto destro (o Ctrl-clic) sulla mascotte per il suo piccolo menu. Per il pipistrello appeso, fai clic con il tasto destro sul notch da cui pende.

- **Fai una passeggiata**: fa una breve passeggiata lungo la barra dei menu e torna.
- **Gioca**: inizia subito un gioco con il tuo puntatore.

![Il menu della mascotte con Fai una passeggiata e Gioca](/img/docs/it/mascot-menu.webp "Fai clic con il tasto destro su una mascotte.")

Una voce compare solo quando in quel momento può funzionare. Per esempio, il pipistrello non passeggia e non gioca mentre il pannello è abbassato, perché pende proprio dove scende il pannello. Con Riduci movimento attivo, il menu non si apre. Si chiude da solo dopo qualche secondo se non scegli nulla.

La mascotte fa queste cose anche da sola:

- **Passeggiate**: con il movimento **Giocoso** ogni 4–10 minuti, con **Normale** ogni tanto (ogni 20–40 minuti), con **Calmo** mai da sola. Mai in modalità Risparmio energetico o con Riduci movimento, e non mentre fai una presentazione.
- **Giochi**: se tieni il puntatore vicino alla mascotte, prima guarda, poi si infastidisce, si nasconde e alla fine gioca con il puntatore. Quando ne ha abbastanza, lascia in pace il puntatore per un minuto o due.

Niente di tutto questo tocca il tuo vero puntatore: Zembil non lo sposta, non lo nasconde e non lo rallenta mai. Una passeggiata finisce subito quando l’isola ha una notizia, si apre un menu o scende il pannello, e una passeggiata partita da sola finisce anche quando il puntatore si dirige verso la barra dei menu.

## Impostazioni del notch

Impostazioni → **Notch**:

![La sezione Notch delle impostazioni](/img/docs/it/settings-notch.webp "Impostazioni → Notch")

- **L’anteprima** in alto mostra il notch come appare con le tue scelte. Scegli **Inattivo**, **In esecuzione**, **In attesa**, **Finito** o **Errore** sotto di essa per vedere ogni stato.
- **Mascotte**: Pipistrello, Tekir, Alev, Zembil o Nessuna.
- **Posizione**: **Sotto** o **Accanto** (solo il pipistrello).
- **Movimento**: **Calmo**, **Normale** (predefinito) o **Giocoso**. Quanto spesso la mascotte si muove e passeggia. Non compare con **Nessuna**.
- **Mostra lo stato quando il pannello è nascosto** (attivo): i segni, le card e l’elenco dell’isola. Disattivalo e l’isola tiene solo la mascotte.
- **Mostra dettagli al passaggio del puntatore** (attivo): tenere il puntatore sull’isola apre le sue card e l’elenco.
- **Mostra nella barra dei menu senza notch** (attivo): la capsula sugli schermi senza notch.
- **Durata minima** (10 s, da 0 a 60): il lavoro più breve di così non compare mai sull’isola. Le domande compaiono sempre. A 0 tutto compare subito.
- **Resta aperto** (5 s, da 0 a 15): per quanto tempo una card resta aperta da sola. Con **Off** le card non si aprono mai da sole; passa sopra con il puntatore o fai clic per vederle.

Il pulsante **Suoni** in basso a destra dell’anteprima apre i suoni che l’isola può riprodurre: [Suoni](/docs/sounds/).
