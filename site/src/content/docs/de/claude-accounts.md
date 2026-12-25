---
title: Claude-Accounts
description: Behalte mehrere Claude-Accounts, wechsle zwischen ihnen und sieh, wie viel von jedem Limit übrig ist.
section: agents
order: 3
---

Zembil kann die Anmeldungen mehrerer Claude-Accounts behalten und Claude Code zwischen ihnen wechseln lassen, von Hand oder von selbst vor einem Nutzungslimit. Es zeigt, wie viel vom 5-Stunden- und vom Wochenlimit jedes Accounts verbraucht ist: in der Menüleiste, in der Notch und im Einstellungsfenster.

## Einschalten

Standardmäßig ist die Funktion aus, und solange sie aus ist, liest Zembil dafür keine Anmeldung, keine Claude-Datei und nichts aus dem Netz.

Öffne Einstellungen (<kbd>⌘</kbd><kbd>,</kbd>) → **Claude-Accounts** und schalte **Accountwechsel** ein. Weiter unten, nach den Karten der Accounts, gibt der Schalter **In der Menüleiste zeigen** (standardmäßig an) den Accounts ein eigenes Symbol in der Menüleiste.

Ist die Funktion an, erscheinen die Accounts an drei Stellen:

- **Das Menüleistensymbol**: Klick darauf für das Accounts-Panel.
- **Das Einstellungsfenster**: in Einstellungen → **Claude-Accounts**, direkt unter **Accountwechsel**, eine Karte für jeden Account, darunter **Aktuelle Anmeldung sichern** und **Weiteren Account anmelden**. **In der Menüleiste zeigen** und die Karte **Automatisch wechseln** folgen nach den Karten; scroll dafür nach unten. **Accounts anzeigen** im Menü der Notch öffnet diesen Bereich.
- **Die Notch**: Halte den Zeiger auf die Insel, und der aktive Account steht unten in ihrer Liste. Klick auf diese Zeile für ein Menü mit allen Accounts, **Automatisch wechseln**, **Accounts anzeigen** und **Regeln und Reihenfolge**.

![Der Bereich Claude-Accounts im Einstellungsfenster: Accountwechsel, eine Karte für jeden von drei Accounts mit Plan, 5-Stunden- und Wochennutzung und Für Auto-Wechsel, darunter Aktuelle Anmeldung sichern, Weiteren Account anmelden, Reihenfolge ändern… und In der Menüleiste zeigen](/img/docs/en/settings-accounts.webp "Einstellungen → Claude-Accounts")

## Accounts hinzufügen

- **Aktuelle Anmeldung sichern** behält den Account, bei dem Claude Code gerade angemeldet ist.
- **Weiteren Account anmelden** öffnet einen neuen Tab, der die Anmeldung von Claude Code in einem eigenen, vorübergehenden Ordner ausführt, damit deine aktuelle Anmeldung unberührt bleibt. Zembil verhindert, dass sich der Browser von selbst öffnet: Öffne den Link, den der Tab ausgibt, in dem Browser, in dem der gewünschte Account angemeldet ist. Ist die Anmeldung fertig, sichert Zembil den neuen Account und entfernt die vorübergehende Kopie.

Ist Claude Code bei einem Account angemeldet, den du nicht gesichert hast, sagt das Panel das und bietet **Sichern** an.

Nur Claude-Anmeldungen lassen sich wechseln. Nutzt Claude Code einen API-Schlüssel, sagt Zembil dir das und lässt ihn in Ruhe.

## Wechseln

Klick auf der Karte eines Accounts auf **Wechseln** (im Panel öffnest du die Karte zuerst) oder wähle den Account im Menü der Notch. Ab dann nutzt Claude Code diesen Account.

![Das Accounts-Panel: oben der aktive Account mit seiner Nutzung, darunter vier Accounts in der Reihenfolge ihrer Priorität, der erste aufgeklappt mit seinen Details](/img/docs/de/accounts-list.webp "Das Accounts-Panel")

Ein Wechsel, ob von Hand oder automatisch, geschieht sofort, auch während Claude antwortet. Claude Code übernimmt den neuen Account nach etwa 30 Sekunden und macht weiter; ein Neustart ist nicht nötig.

Was ein Wechsel Schritt für Schritt tut:

1. Zembil prüft zuerst, ob der gewählte Account sich noch anmelden kann, und erneuert dafür seine Anmeldung bei Anthropic. Lehnt Anthropic sie ab, ändert sich nichts, und beim Account steht **Erneut anmelden**.
2. Es nimmt dieselben Sperren, die Claude Code für seine Anmeldung nutzt, damit die beiden nie gleichzeitig schreiben.
3. Es sichert die aktuelle Anmeldung in die Kopie dieses Accounts in deinem Schlüsselbund. Auch eine Anmeldung, die zu keinem gesicherten Account gehört, bleibt erhalten, sie geht nie verloren.
4. Es legt die Anmeldung des gewählten Accounts dorthin, wo Claude Code sie aufbewahrt, und ändert in `~/.claude.json` nur den Account-Eintrag. Jedes andere Byte dieser Datei bleibt, wie es war.
5. Es liest beides zurück. Schlägt etwas fehl, stellt es die alte Anmeldung wieder her.

Zembil erneuert nie die Anmeldung des aktiven Accounts; das macht Claude Code selbst, und zwei Programme, die dieselbe Anmeldung erneuern, würden sich gegenseitig aushebeln.

Nach einem Wechsel sagt die Notch ein paar Sekunden lang **Zu … gewechselt**. Klick darauf, um Einstellungen → **Claude-Accounts** zu öffnen.

> [!NOTE]
> Läuft claude-swap, wechselt Zembil überhaupt nicht und sagt **claude-swap verwaltet die Accounts**. Beende claude-swap, damit Zembil wechseln kann.

## Von selbst wechseln

Schalte **Automatisch wechseln** im Panel, auf der Karte **Automatisch wechseln** in Einstellungen → **Claude-Accounts** oder im Menü der Notch ein (standardmäßig aus). Erreicht der aktive Account seine Grenze, wechselt Zembil zum nächsten Account, der:

- **Für Auto-Wechsel nutzen** eingeschaltet hat (**Für Auto-Wechsel** auf den Karten im Einstellungsfenster; bei jedem Account ist es anfangs an),
- angemeldet ist, mit einer Anmeldung, die nicht abgelaufen ist,
- eine frische Messung hat und
- deutlich mehr Reserve hat als der aktive Account.

Die Regeln stehen im Einstellungsfenster: Einstellungen → **Claude-Accounts**, auf der Karte **Automatisch wechseln**. **Regeln ›** im Accounts-Panel öffnet sie dort. **Regeln und Reihenfolge** im Menü der Notch und **Reihenfolge ändern…** unter den Karten im Einstellungsfenster (ab zwei Accounts) öffnen das Accounts-Panel, in dem du auch die Reihenfolge festlegst.

| Regel | Standard | Was sie tut |
|---|---|---|
| **5-Stunden-Grenze** | 90 % | Verlässt einen Account, wenn seine 5-Stunden-Nutzung diesen Wert erreicht (50 bis 99 %). |
| **Wochengrenze** | 95 % | Verlässt einen Account, wenn seine Wochennutzung diesen Wert erreicht (50 bis 99 %). |
| **Nächster Account** | **Nach Priorität** | **Nach Priorität** nimmt den obersten Account der Liste, der Reserve hat. **Meiste Reserve** nimmt den Account mit der meisten Reserve. |
| **Zur Priorität zurück** | Ein | Wird ein höherer Account zurückgesetzt und hat wieder Reserve, geht es zu ihm zurück. |

Unter **Mehr**:

| Regel | Standard | Was sie tut |
|---|---|---|
| **Mindestgewinn** | 10 Punkte | Der nächste Account braucht mindestens so viele Punkte mehr Reserve (0 bis 30). |
| **Pause zwischen Wechseln** | 5 Min. | Mindestens so lange zwischen zwei automatischen Wechseln, außer ein Account ist am Limit (keine bis 30 Minuten). |
| **Messungen gelten** | 20 Min. | Eine ältere Messung gilt als unbekannt, bis der Account neu gemessen ist (5 bis 60 Minuten). |

Das Panel sagt dir auch, was als Nächstes passieren würde, etwa „Wechselt bei 95 % der Woche zu Privat“. Die Karte **Automatisch wechseln** in den Einstellungen sagt dasselbe.

Ein paar Dinge, die du wissen solltest:

- **Die Priorität ist die Reihenfolge der Liste.** Zieh eine Account-Karte im Panel nach oben oder unten, um sie zu ändern.
- **Eine Grenze gilt nur für Limits, die ein Account hat.** Manche Accounts haben kein 5-Stunden- oder kein Wochenlimit; sie zeigen statt eines Balkens **Kein 5-Stunden-Limit** oder **Kein Wochenlimit**.
- **Zurück geht es nur nach einem automatischen Wechsel und nur mit Nach Priorität.** Wechselst du von Hand oder meldest du dich in Claude Code selbst bei einem anderen Account an, lässt Zembil dich dort.
- **Sind alle Accounts am Limit**, bleibt Zembil, wo es ist, und sagt das in der Notch, mit der Zeit, bis der erste Account wieder Reserve hat.

### Wenn ein Account nicht nutzbar ist

Vor jedem Wechsel prüft Zembil die Anmeldung des Accounts bei Anthropic. So landet Claude Code beim automatischen Wechseln nie bei einer Anmeldung, die nicht mehr funktioniert.

- **Die Anmeldung des Accounts ist abgelaufen:** Zembil geht direkt zum nächsten passenden Account weiter und sagt dir das: „Zu Personal gewechselt · Work muss sich erneut anmelden“.
- **Die Prüfung scheitert aus einem anderen Grund**, etwa weil die Verbindung fehlt oder der Server überlastet ist: Zembil versucht es nach zwei Sekunden noch einmal mit demselben Account und geht dann zum nächsten weiter. Später kommt es auf diesen Account zurück, zuerst nach 30 Sekunden, dann in längeren Abständen von höchstens 10 Minuten.
- **Die Anmeldung des aktiven Accounts läuft ab oder funktioniert nicht mehr:** Zembil verlässt auch diesen Account, ohne zu warten, bis er eine Grenze erreicht. Sind alle anderen Accounts über ihrer Grenze, nimmt es den mit der meisten Reserve, der noch nicht am Limit ist. Meldest du dich selbst mit `/logout` ab, ändert Zembil nichts.
- **Kein anderer Account ist nutzbar:** Zembil bleibt, wo es ist, und sagt **Kein anderer Account konnte verwendet werden**.

## Wie lange eine Anmeldung hält

Eine Claude-Anmeldung läuft etwa 30 Tage nach dem Anmelden ab. Claude Code zu nutzen verlängert sie nicht; das geht nur, indem du dich erneut anmeldest ([Anthropic erklärt es hier](https://code.claude.com/docs/en/authentication#check-when-a-stored-login-ends)).

Deshalb steht auf der Karte jedes Accounts, im Einstellungsfenster und im Accounts-Panel, wie lange seine Anmeldung noch hält, zum Beispiel **Anmeldung: noch 24 Tage**. Halte den Zeiger auf diese Zeile, um das Datum zu sehen. Claude kann die Anmeldung ein paar Tage früher beenden. Sagt eine Anmeldung nicht, wann sie endet, steht auf der Karte **Anmeldung: Ende unbekannt**; das Datum erscheint nach der nächsten Anmeldung.

- **In den letzten 3 Tagen** wird die Zeile zur Warnung, mit der Taste **Anmeldung erneuern…**. (In der Liste des Panels öffnest du die Karte, um die Taste zu sehen.) Sie öffnet einen neuen Tab mit der Anmeldung für diesen Account, genau wie **Weiteren Account anmelden**. Auch die Notch sagt es dir, einmal: **Anmeldung: noch 3 Tage**, mit dem Namen des Accounts. Bei einem Account, der nicht aktiv ist und bei dem **Für Auto-Wechsel nutzen** aus ist, sagt sie nichts.
- **Du kannst dich auch früher anmelden.** Klick im Einstellungsfenster mit rechts auf die Karte des Accounts und wähle **Anmeldung erneuern…**. Ist es der aktive Account, gibt Zembil die neue Anmeldung sofort an Claude Code weiter.
- **Ist eine Anmeldung abgelaufen**, steht auf der Karte **Anmeldung abgelaufen**, dazu **Erneut anmelden**. Zu diesem Account kannst du erst wechseln, wenn du dich angemeldet hast.

Läuft die Anmeldung des aktiven Accounts ab, geht **Automatisch wechseln** zu einem Account, dessen Anmeldung noch gilt. Kann kein Account übernehmen, sagt die Notch **Anmeldung abgelaufen; kein anderer Account frei**. Ist **Automatisch wechseln** aus, sagt sie **Anmeldung abgelaufen; muss sich erneut anmelden**.

## Verlauf

Das Accounts-Panel führt einen Verlauf darüber, was mit deinen Accounts passiert ist: Hast du die Agenten über Nacht arbeiten lassen, siehst du am Morgen, was der automatische Wechsel getan hat. Klicke im Accounts-Panel auf die Uhr am Ende der Zeile **Regeln ›**; **Zurück** oder <kbd>Esc</kbd> bringt dich zu den Accounts zurück. Ist kein Account gespeichert, sitzt die Uhr oben im Panel.

**Verlauf** zeigt, das Neueste zuerst, unter **Heute**, **Gestern** und früheren Tagen:

- jeden Wechsel, **Manuell** oder **Automatisch**, mit seinem Grund (zum Beispiel „5-Stunden-Limit bei 95 %“) und der 5-Stunden- und Wochennutzung der Accounts in diesem Moment,
- Wechsel, die gescheitert sind, und warum,
- Anmeldungen, die sich außerhalb von Zembil geändert haben, etwa durch `/login` in einem Terminal (**Außerhalb von Zembil geändert**),
- hinzugefügte oder entfernte Accounts, abgelehnte Anmeldungen und die Zeiten, in denen jeder Account an seinem Limit war.

![Die Seite Verlauf im Accounts-Panel: Wechsel von Hand und automatische unter Heute, Gestern und einem früheren Tag, jeweils mit Uhrzeit, den beiden Accounts, dem Grund und der Nutzung in diesem Moment; unten 30 Tage aufbewahrt, höchstens 1000 Einträge und Löschen …](/img/docs/de/accounts-history.webp "Verlauf")

Einträge bleiben 30 Tage, höchstens 1000; die ältesten gehen zuerst. Die ersten 100 werden gezeigt, **Ältere zeigen** fügt 100 weitere hinzu. **Löschen …** unten auf der Seite fragt auf der Seite selbst nach und löscht dann den ganzen Verlauf.

## Das Menüleistensymbol

Das Symbol der Accounts zeigt eine Person in einem Ring; der leuchtende Teil des Rings ist die Nutzung des aktiven Accounts. Unter **Menüleiste zeigt** im Panel wählst du, was daneben steht:

| Wahl | Was das Symbol zeigt |
|---|---|
| **Auto** (Standard) | Was der Account hat: beide Werte übereinander oder das eine Limit, das er hat |
| **5 Std.** | Den 5-Stunden-Wert |
| **Woche** | Den Wochenwert |
| **5 Std. + Woche** | Beide Werte übereinander |
| **Balken** | Einen winzigen Balken pro Limit |
| **Symbol** | Nur das Symbol |

**Account-Namen zeigen** setzt den Namen des aktiven Accounts vor die Werte; ein Account, den du nie umbenannt hast, zeigt dort seine Initialen. Das Symbol wird bernsteinfarben, wenn der aktive Account seine Grenze erreicht, und rot bei 100 % oder wenn seine Anmeldung abgelaufen ist. Im Panel wird die Nutzung 15 Punkte vor der Grenze bernsteinfarben und an der Grenze korallenrot.

![Das Accounts-Symbol in der Menüleiste in jeder seiner Formen](/img/docs/de/accounts-menubar.webp "Das Menüleistensymbol")

Um das Symbol auszublenden, schalte **In der Menüleiste zeigen** in Einstellungen → **Claude-Accounts** aus. Alles bleibt über die Notch und das Einstellungsfenster erreichbar. **Menüleiste zeigt** und **Account-Namen zeigen** stehen ebenfalls dort.

## Namen

Anfangs heißt ein Account nach seiner E-Mail-Adresse, dem Teil vor dem @. Um ihm einen Namen zu geben, den du wiedererkennst, klick im Panel oder im Einstellungsfenster mit rechts auf seine Karte und wähle **Umbenennen** (oder klick in einer offenen Karte im Panel auf den Stift neben der E-Mail), oder doppelklick auf einer Karte im Einstellungsfenster auf seinen Namen. Tipp den Namen und drück <kbd>↩</kbd>. Ein leerer Name stellt den Standardnamen wieder her.

Um einen Account zu entfernen, klick in Einstellungen → **Claude-Accounts** mit rechts auf seine Karte und wähle **Account entfernen**, dann **Entfernen**. Seine Kopie in deinem Schlüsselbund wird mit entfernt.

## Wie oft Zembil die Limits misst

**Messintervall** im Panel legt fest, wie oft die Nutzung des aktiven Accounts gemessen wird: 3 (Standard), 5, 10 oder 15 Minuten. Anthropic beantwortet nur etwa 30 Nutzungsanfragen pro Account und Stunde, deshalb misst Zembil nie öfter als alle 3 Minuten. **Aktualisieren** misst erneut, aber nicht früher als nach demselben Intervall. Accounts, die du gerade nicht nutzt, werden seltener gemessen, außer der Auto-Wechsel braucht eine frische Messung von ihnen.

Antwortet Anthropic mit „zu viele Anfragen“, wartet Zembil von selbst länger, bevor es erneut fragt. Ein Account, dessen Anmeldung abgelaufen ist, zeigt **Erneut anmelden** und wird nicht gemessen, bis du das tust.

## Wo die Daten liegen

- **Anmeldungen**: Zembil bewahrt seine Kopien in deinem Anmeldeschlüsselbund auf, ein eigenes Objekt pro gesichertem Account, und nie in einer eigenen Datei.
- **Alles andere** (Namen, E-Mails, Pläne, die letzten Messungen, das Ende jeder Anmeldung, die Reihenfolge und der Zustand der Regeln) liegt in `~/Library/Application Support/Zembil/accounts.json`, nur für dich lesbar. Darin steht kein Token und kein Passwort.
- **Der Verlauf** liegt in `~/Library/Application Support/Zembil/accounts-history.json`, nur für dich lesbar: Account-Namen, Uhrzeiten, Prozente und Gründe. Darin steht kein Token und kein Passwort.
- **Einstellungsdateien**, die du exportierst, enthalten den Ein/Aus-Schalter und die Regeln, nie die Accounts.
- **Netzwerk**: Zembil fragt Anthropic nach Nutzung und Plan jedes gesicherten Accounts und erneuert die Anmeldung eines gesicherten Accounts, wenn es ihn misst oder zu ihm wechselt. Sonst nichts.

Mehr unter [Datenschutz](/docs/privacy/).
