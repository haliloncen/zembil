---
title: Teilungen und Layouts
description: Teil einen Tab in Bereiche, wechsle zwischen ihnen und wähle ein fertiges Layout.
section: terminal
order: 3
---

Ein Tab kann mehrere Terminals nebeneinander oder übereinander enthalten. Jedes davon ist ein **Bereich**. Ein neuer Bereich startet im Ordner des Bereichs, in dem du warst.

![Ein in drei Bereiche geteilter Tab: einer links, zwei übereinander rechts](/img/docs/split-layout.webp "Drei Bereiche in einem Tab.")

## Teilen

- <kbd>⌘</kbd><kbd>D</kbd> teilt den Bereich, in dem du bist, nach rechts.
- <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> teilt ihn nach unten.
- Die Teilen-Taste oben rechts im Panel macht dasselbe. Ein Klick teilt nach rechts; hältst du <kbd>⌥</kbd>, wird daraus **Nach unten teilen**.
- Zieh einen Tab auf das Terminal, um ihn samt seinen Teilungen mit dem sichtbaren Tab zu verbinden. Siehe [Ziehen und ablegen](#ziehen-und-ablegen) unten.

Jeder Bereich behält mindestens 20 Spalten und 4 Zeilen. Ist für einen weiteren kein Platz, piept Zembil und nichts ändert sich. Mach das Panel größer oder schließ zuerst einen Bereich.

## Zwischen Bereichen wechseln

| Tasten | Was sie tun |
|---|---|
| <kbd>⌘</kbd><kbd>]</kbd> | Nächster Bereich |
| <kbd>⌘</kbd><kbd>[</kbd> | Voriger Bereich |
| <kbd>⌥</kbd><kbd>⌘</kbd> und ein Pfeil | Der Bereich auf dieser Seite |

Du kannst auch auf einen Bereich klicken. Der Bereich mit der Tastatur zeigt oben in der Mitte einen dezenten Balken.

> [!NOTE]
> Die Klammertasten wirken nach ihrer Lage auf der Tastatur, nicht nach dem Zeichen, das sie tippen. Auf einer deutschen Tastatur sind das <kbd>Ü</kbd> und <kbd>+</kbd>, also ist <kbd>⌘</kbd><kbd>+</kbd> der nächste Bereich. Einstellungen → **Kurzbefehle** zeigt diese Tasten so, wie sie auf deiner Tastatur heißen.

## Bereichsgröße ändern

- Zieh die Linie zwischen zwei Bereichen. Sie rastet leicht in der Mitte und an anderen Trennlinien auf gleicher Höhe ein; halte beim Ziehen <kbd>⌘</kbd>, um das abzuschalten. Drück während des Ziehens <kbd>Esc</kbd>, um alles zurückzusetzen.
- <kbd>⌃</kbd><kbd>⌘</kbd> und ein Pfeil verschiebt den Rand des Bereichs, in dem du bist.
- Ein Doppelklick auf eine Trennlinie verteilt ihre Zeile oder Spalte gleichmäßig.
- <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> gibt jedem Bereich des Tabs gleich viel Platz.

Erreicht ein Bereich seine kleinste Größe, schiebt er den nächsten mit, und beide kommen zurück, wenn du in die andere Richtung ziehst.

## Einen Bereich vergrößern

<kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> lässt den Bereich, in dem du bist, den ganzen Tab füllen. Drück die Tasten noch einmal, um die anderen zurückzuholen. Solange ein Bereich vergrößert ist, erscheint oben rechts eine kleine Karte des Layouts, wenn du den Zeiger bewegst; klick darauf, um zurückzukehren.

Du kannst auch auf den Griff eines Bereichs doppelklicken (siehe unten).

## Der Griff und das Schließzeichen

Bewegst du den Zeiger oben in die Mitte eines Bereichs, erscheint ein kleiner Griff, links davon ein Schließzeichen. Ein Tab mit nur einem Bereich hat beides nicht.

- Klick auf das Schließzeichen, um diesen Bereich zu schließen.
- Zieh am Griff, um den Bereich zu verschieben.
- Doppelklick auf den Griff, um den Bereich zu vergrößern.

<kbd>⌘</kbd><kbd>W</kbd> schließt den Bereich, in dem du bist. Ist es der letzte Bereich, schließt sich der Tab mit. Läuft dort noch ein Befehl, fragt Zembil zuerst: Drück innerhalb weniger Sekunden noch einmal <kbd>⌘</kbd><kbd>W</kbd> (oder klick noch einmal auf das Schließzeichen), um trotzdem zu schließen.

## Ziehen und ablegen

Während du ziehst, zeigt eine Glasplatte, wohin der Bereich oder Tab kommt, und ihre Beschriftung sagt, was passieren wird.

**Einen Tab ziehen** auf das Terminal:

- Über eine Hälfte eines Bereichs: **Nach links teilen**, **Nach rechts teilen**, **Nach oben teilen** oder **Nach unten teilen**.
- Am äußeren Rand des ganzen Layouts: **Ganz links teilen**, **Ganz rechts teilen**, **Ganz oben teilen** oder **Ganz unten teilen**.

Der abgelegte Tab verbindet sich mit seinen eigenen Bereichen mit dem sichtbaren Tab. Nimmst du den sichtbaren Tab auf, zeigt das Panel den Tab, den du davor benutzt hast, damit du darauf ablegen kannst. Ziehst du den einzigen Tab auf sich selbst, bleibt er, und dort, wo du ihn abgelegt hast, öffnet sich eine neue Shell.

**Einen Bereich ziehen** an seinem Griff:

- Über die Hälfte eines anderen Bereichs: **Nach links**, **Nach rechts**, **Nach oben** oder **Nach unten**.
- Am äußeren Rand: **Ganz nach links**, **Ganz nach rechts**, **Ganz nach oben** oder **Ganz nach unten**.
- Über die Mitte eines anderen Bereichs: **Tauschen**.
- Auf die Tableiste: Der Bereich wird zu einem eigenen Tab. Der letzte Bereich eines Tabs kann ihn so nicht verlassen.

Verschiebungen, die nichts ändern würden, und Teilungen ohne Platz werden nicht angeboten. Lässt du woanders los, fliegt der Bereich oder Tab zurück.

## Fertige Layouts

Acht Layouts bringen den sichtbaren Tab in einem Schritt in eine feste Form:

| Tasten | Layout |
|---|---|
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>1</kbd> | 2 Spalten |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>2</kbd> | 3 Spalten |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>3</kbd> | 4 Viertel |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>4</kbd> | 3 oben, 3 unten |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>5</kbd> | Linke Hälfte, 2 rechts |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>6</kbd> | Linke Hälfte, 3 rechts |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>7</kbd> | Obere Hälfte, 2 unten |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>8</kbd> | Obere Hälfte, 3 unten |

Du kannst auch mit rechts auf einen Tab klicken: Die Bilder unter **Layout** stehen unten in seinem Menü. Zeig auf eines, um seinen Namen und seine Tasten zu sehen. Layouts, für die im Panel kein Platz ist, sind abgeblendet, und ihre Tasten piepen nur.

Deine Bereiche füllen die Plätze des Layouts der Reihe nach, leere Plätze bekommen neue Shells. Hast du mehr Bereiche als Plätze, teilen sich die übrigen den letzten Platz. Ein Layout ist nur ein Ausgangspunkt: Danach kannst du wie gewohnt ziehen, teilen und schließen.

Während du einen Tab oder Bereich ziehst, erscheint eine Ablage mit **Layoutvorlagen**. Leg auf einem ihrer Plätze ab, um den Tab in diesem Layout anzuordnen, mit dem Gezogenen an diesem Platz.

## Siehe auch

- [Tabs](/docs/tabs/)
- [Tastaturkurzbefehle](/docs/shortcuts/)
- Die [Agentenübersicht](/docs/agents-dashboard/) öffnet sich als eigener Bereich neben deinen Shells.
