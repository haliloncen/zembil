---
title: Tabs
description: Tabs öffnen, verschieben, umbenennen und schließen und sehen, was in jedem läuft.
section: terminal
order: 2
---

## Einen Tab öffnen

Drück <kbd>⌘</kbd><kbd>T</kbd> oder klick auf **+** neben den Tabs. **Neuer Tab** steht auch im Kontextmenü eines Tabs und im Menüleisten-Panel von Zembil, das dabei auch Zembil einblendet.

Der neue Tab öffnet sich direkt hinter dem Tab, in dem du bist, im selben Ordner wie dessen Shell. Kennt Zembil diesen Ordner nicht, startet der Tab in deinem Benutzerordner.

![Eine Tableiste mit sechs Tabs, jeder mit einem kleinen Zeichen für das, was darin läuft, etwa ein Agent, ein Editor oder ein drehender Ring für einen Testlauf](/img/docs/tabs-strip.webp "Jeder Tab zeigt, was in ihm läuft.")

## Zwischen Tabs wechseln

| Tasten | Tab |
|---|---|
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | Der erste bis neunte Tab |
| <kbd>⌃</kbd><kbd>⇥</kbd> oder <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | Der nächste Tab |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> oder <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | Der vorige Tab |

Nächster und voriger Tab laufen im Kreis: Nach dem letzten Tab kommt der erste.

Tabs werden schmaler, je mehr du öffnest. Würden sie zu schmal, scrollt stattdessen die Leiste. Scroll sie mit dem Mausrad oder dem Trackpad; ihre Ränder blenden aus, wo noch weitere Tabs warten. Eine Taste mit der Anzahl der Tabs erscheint: Sie öffnet **Alle Tabs**, eine Liste aller Tabs, gruppiert danach, was sie gerade tun (**Wartet auf dich**, **Läuft**, **Fertig** und **Andere**). Die Taste bekommt ein Zeichen, wenn ein Tab, den du nicht siehst, auf dich wartet oder fehlgeschlagen ist.

Auch das Menüleisten-Panel von Zembil listet deine Tabs auf. Klick auf einen, um Zembil mit diesem Tab einzublenden.

## Umsortieren und herausziehen

Zieh einen Tab in der Leiste, um ihn zu verschieben; die anderen Tabs rücken beiseite. Drück während des Ziehens <kbd>Esc</kbd>, um ihn zurückzulegen.

Ziehst du einen Tab nach unten aus der Leiste, wird er zu einem kleinen Chip, der dem Zeiger folgt. Lass ihn auf dem Terminal los, und er verbindet sich als Teilung mit dem sichtbaren Tab: [Teilungen und Layouts](/docs/splits/). Ein einzelner Tab lässt sich nicht herausziehen.

## Einen Tab umbenennen

Doppelklick auf den Titel eines Tabs, oder Rechtsklick auf den Tab und **Umbenennen …** wählen. Tipp den Namen und drück <kbd>Return</kbd>; auch <kbd>Tab</kbd> oder ein Klick woandershin übernimmt ihn. <kbd>Esc</kbd> lässt den alten Titel stehen.

Der Name bleibt, bis du den Tab schließt, und auch die Notch, die Liste **Alle Tabs** und das Menüleisten-Panel verwenden ihn. Um zum automatischen Titel zurückzukehren, lösch den Namen oder wähle im Menü des Tabs **Automatischen Namen wiederherstellen**.

Was der automatische Titel zeigt (das Programm, den Ordner, den Pfad), entscheidest du: [Tabtitel](/docs/themes/#tabtitel).

## Was ein Tab zeigt

Links in jedem Tab steht ein kleines Zeichen:

- **Das Zeichen des Tools**, solange darin ein Tool läuft, das Zembil kennt: Claude Code, Codex, npm, cargo, docker, kubectl, ssh, git, vim und viele mehr. Siehe [Claude Code und andere Agenten](/docs/ai-agents/).
- **Ein Ring**, solange ein Programm seinen Fortschritt meldet (der Ring füllt sich) oder ein Agent wie Claude Code arbeitet (der Ring dreht sich).
- **Ein Fragezeichen**, wenn ein Programm auf dich wartet, etwa ein Agent, der um Erlaubnis fragt. Rechts im Tab steht dann „wartet“.
- **Ein Häkchen** oder **ein Kreuz**, wenn eine Antwort eines Agenten oder ein Befehl erfolgreich oder mit Fehler endete, während du nicht auf den Tab geschaut hast. Ein Befehl zählt nur, wenn er mindestens die **Mindestdauer** lief (Einstellungen → **Notch**, 10 Sekunden, solange du nichts änderst). Das Zeichen verschwindet, wenn du den Tab öffnest.

Ein Punkt rechts bedeutet, dass ein Programm die Glocke geläutet oder eine Mitteilung geschickt hat, während du nicht auf den Tab geschaut hast. Ein geteilter Tab zeigt neben seinem Titel ein kleines Bereichszeichen, und seine Zeichen stehen für seinen dringendsten Bereich: Zuerst kommt einer, der auf dich wartet, dann einer, der fehlgeschlagen ist, dann einer, der arbeitet.

Halte den Zeiger auf einen Tab, um seinen ganzen Titel, seinen Ordner und den darin laufenden Befehl zu sehen. Läuft im Tab ein Agent, nennt die erste Zeile auch den Agenten.

## Ressourcen

Eine kleine Anzeige auf einem Tab zeigt, wie hart seine Programme arbeiten. Halte den Zeiger auf die Anzeige oder klick mit rechts auf den Tab und wähle **Ressourcen …**, und eine Karte öffnet sich mit:

- CPU der letzten Minute als Linie und jetzt als große Zahl (**Inaktiv**, wenn nichts arbeitet);
- Speicher, derselbe Wert, den die Aktivitätsanzeige zeigt;
- GPU, wenn der Tab welche nutzt;
- die Anzahl der Prozesse, der laufende Befehl und seit wann, und die Prozesse, die am meisten verbrauchen;
- eine Zeile pro Bereich, wenn der Tab geteilt ist.

![Die Ressourcenkarte eines Tabs: CPU der letzten Minute, Speicher, Prozesse und die fleißigsten davon](/img/docs/de/resources-card.webp "Ressourcen …")

Die Karte schließt sich, wenn der Zeiger sie verlässt. Klick auf die Anzeige, damit sie offen bleibt; klick daneben, noch einmal auf die Anzeige oder drück <kbd>Esc</kbd>, um sie zu schließen.

Die Anzeige erscheint meist auf dem Tab, in dem du bist, und auf dem Tab unter dem Zeiger. Nutzen die Programme eines Tabs 10 Sekunden lang etwa einen ganzen CPU-Kern oder mehr als 4 GB Speicher, wird seine Anzeige bernsteinfarben, egal wo er in der Leiste steht. Sie wird wieder grau, sobald sie 5 Sekunden lang unter 0,7 Kernen und 3,2 GB bleiben. Auf schmalen Tabs erscheint die Anzeige nur, wenn sie bernsteinfarben ist, auf sehr schmalen gar nicht; öffne die Karte dann über das Menü des Tabs.

Zembil misst nur, solange du das Panel siehst: alle 5 Sekunden und jede Sekunde, solange eine Karte offen ist. Prozesse, die als Administrator laufen (`sudo`), lassen sich nicht messen; die Karte sagt, wie viele es sind. Die Karte hat keine Taste, um einen Prozess zu beenden.

## Tabs schließen

| Tasten | Was sich schließt |
|---|---|
| <kbd>⌘</kbd><kbd>W</kbd> | Der Bereich, in dem du bist; beim letzten Bereich der Tab |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Alle anderen Tabs |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | Die Tabs rechts |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Die Tabs links |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Alle Tabs |

Du kannst auch auf das **✕** klicken, das auf einem Tab unter dem Zeiger erscheint, mit der mittleren Maustaste auf den Tab klicken oder das Kontextmenü des Tabs nutzen: **Tab schließen**, **Andere Tabs schließen**, **Tabs rechts schließen**, **Tabs links schließen** und **Alle Tabs schließen**.

Läuft in dem, was du schließt, noch ein Befehl, schließt sich vorerst nichts. Eine kurze Notiz nennt den Befehl, zum Beispiel „‚npm run dev‘ läuft. Zum Schließen drücke erneut ⌘W.“ Wiederhol dasselbe innerhalb weniger Sekunden, um trotzdem zu schließen.

Schließt du den letzten Tab, fährt das Panel hoch, und beim nächsten Mal wartet ein frischer Tab.
