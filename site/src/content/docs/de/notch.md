---
title: Die Notch und die Maskottchen
description: Was dir die Insel in der Notch sagt, und die Maskottchen, die dort wohnen.
section: look
order: 2
---

## Die Insel

Zembil macht die Notch deines Macs zu einer kleinen Statusanzeige, der **Insel**. Solange das Panel ausgeblendet ist, zeigt sie, was deine Tabs gerade tun:

- **Läuft**: Neben der Notch dreht sich ein Ring. Meldet das Programm seinen Fortschritt, füllt sich der Ring stattdessen, und die Insel zeigt den Prozentwert.
- **Wartet**: ein oranges Fragezeichen. Ein Agent wie Claude Code braucht deine Erlaubnis oder wartet auf deine Antwort.
- **Fertig**: ein grünes Häkchen, wenn ein Befehl oder ein Agent fertig ist.
- **Fehler**: ein rotes Kreuz, wenn er mit einem Fehler endet.

Ist ein Befehl fertig, schlägt er fehl oder fragt er etwas, öffnet sich für ein paar Sekunden eine kleine Karte unter der Notch und sagt, was passiert ist. Danach schrumpft sie wieder zum Zeichen, bis du das Ergebnis gesehen hast.

![Die Insel in ihren Formen: ein kleines Arbeitszeichen, eine Karte, die um Erlaubnis fragt, eine Karte für bestandene Tests, die Liste mit drei laufenden Tabs und dieselben Zustände in der Kapsel in der Menüleiste](/img/docs/de/island-tools.webp "Die Insel, ihre Karten und ihre Liste")

Solange das Panel unten ist, zeigt die Insel nichts: Die Tabs im Panel zeigen dieselben Neuigkeiten.

## Klicken und zeigen

- **Klick auf die Insel**, und das Panel kommt herunter; klick noch einmal, während das Panel unten ist, und es fährt hoch, genau wie mit der globalen Taste. Zeigt die Insel Neuigkeiten, öffnet der Klick das Panel auf diesem Tab.
- **Klick auf eine Karte** oder auf ihre Taste **Tab öffnen**, um direkt zu diesem Tab und Bereich zu gehen.
- **Halte den Zeiger auf die Insel**, um die Liste von allem zu sehen, was läuft, mit der Laufzeit oder dem Fortschritt. Klick auf eine Zeile, um zu ihrem Tab zu gehen.

Sind die [Claude-Accounts](/docs/claude-accounts/) eingeschaltet, zeigt eine Zeile unten in der Liste den aktiven Account und seine Nutzung. Klick darauf für das Accounts-Menü.

> [!NOTE]
> Die Insel beantwortet nie die Frage eines Agenten für dich. Die Karte eines wartenden Agenten bringt dich nur zu seinem Tab, wo du selbst antwortest.

## Ohne Notch

Auf einem Bildschirm ohne Notch setzt Zembil stattdessen eine kleine Glas-**Kapsel** in die Mitte der Menüleiste. Sie zeigt das Maskottchen, was läuft (zum Beispiel „Claude Code“ oder den Befehl), das Thema des Agenten oder den Ordner, wenn Platz ist, und die Laufzeit oder den Prozentwert. Karten und Liste wachsen aus ihr heraus, genau wie aus der Notch.

![Eine Kapsel in der Menüleiste: die Fledermaus, pnpm test läuft seit 42 Minuten im Ordner web, dazu der drehende Ring](/img/docs/capsules.webp "Die Kapsel auf einem Bildschirm ohne Notch")

Die Kapsel bleibt nahe der Mitte, damit sie die Menüs der App im Vordergrund nicht verdeckt. Auf einem schmaleren Bildschirm bleibt sie in ihrer kompakten Form: Maskottchen und Zeichen. Gibt es nichts zu melden, schließt sie sich; auf einem Mac ganz ohne Notch bleibt eine kleine Kapsel als Zuhause des Maskottchens. Willst du sie nicht, schalte **Ohne Notch in der Menüleiste anzeigen** in Einstellungen → **Notch** aus.

Solange eine App im Vollbildmodus die Menüleiste verbirgt, zeigt laufende Arbeit dort nichts; Fragen und Ergebnisse kommen trotzdem als eigene Karte.

Bei mehreren Bildschirmen wohnt das Maskottchen auf dem mit der Notch. Die Kapseln auf den anderen bekommen eine ruhigere Kopie davon, solange sie etwas zu melden haben.

## Die Maskottchen

Neben der Notch wohnt ein kleines Wesen, auch wenn nichts passiert. Wähle eines in Einstellungen → **Notch** → **Maskottchen**:

- **Fledermaus**: das Maskottchen aus dem App-Symbol und der Standard. Sie hängt in ihre Flügel gehüllt am Rand der Notch.
- **Tekir**: eine graue Tigerkatze, die in der Notch liegt, Pfoten und Schwanz über dem Rand.
- **Alev**: eine kleine lebendige Flamme, die höher brennt, je mehr zu tun ist.
- **Zembil**: der geflochtene Korb, nach dem die App benannt ist, an einem Seil heruntergelassen, die Augen lugen über den Rand.
- **Keins**: kein Maskottchen. Die Insel zeigt trotzdem ihre Zeichen und Karten.

![Fledermaus (unter und neben der Notch), Tekir, Alev und Zembil in jeder Stimmung: inaktiv, schläfrig, schlafend, beschäftigt, wartend, fertig und fehlgeschlagen](/img/docs/mascot-cast.webp "Fledermaus, Tekir, Alev und Zembil")

Jedes zeigt die Neuigkeiten der Insel auf seine Art, aber die Zeichen sind gemeinsam. So erkennst du eine Stimmung, egal wer gerade da ist:

| Stimmung | Zeichen | Fledermaus | Tekir | Alev | Zembil |
|---|---|---|---|---|---|
| Inaktiv | ruhig, klein | eingehüllt, Augen halb zu | Pfoten über dem Rand | eine kleine Flamme | hochgezogen |
| Beschäftigt | etwas zum Arbeiten | Echoringe | ein Wollknäuel | drei hohe Zungen | Brot und Lauch im Korb |
| Wartet | **ein** Glied hoch, schaut dich an | ein Flügel offen | eine Pfote hoch | eine Zunge hoch | mit einer Karte heruntergelassen |
| Fertig | **beide** hoch, lacht | beide Flügel | beide Pfoten | beide Zungen | lacht, ein Stern |
| Fehler | aus der Form | hängt an einem Fuß | platt, Ohren unten | ausgeblasen, Rauch | umgekippt |
| Schläft | Augen zu | in seinen Umhang gehüllt | Kopf unten | eine Glut | Lider zu |

Passiert ein paar Minuten lang nichts, döst das Maskottchen ein und schläft dann. Seine Augen folgen dem Zeiger, wenn er näher kommt, und ein Zeiger, der einen Moment in der Nähe bleibt, weckt es auf. Ein Klick lässt es hüpfen und öffnet dann das Panel wie ein Klick auf die Insel.

Das Maskottchen bleibt still, solange deine Bildschirme schlafen, der Bildschirm gesperrt ist oder eine App im Vollbildmodus die Menüleiste verbirgt.

### Unter oder neben der Notch

Die Fledermaus kann **Darunter** an der Notch hängen oder **Daneben** sitzen, im Platz links von der Kamera. Die anderen sitzen immer daneben. Eine hängende Fledermaus fliegt hoch, wenn der Zeiger näher kommt oder das Panel aufgeht, und kommt wieder herunter, wenn der Weg frei ist. Liegen die Tasten zum Schließen, Minimieren und Zoomen eines Fensters unter ihr, hängt sie etwas zur Seite oder bleibt oben, wenn kein Platz ist.

## Mit einem Maskottchen spielen

Klick mit rechts (oder mit Control) auf das Maskottchen für sein kleines Menü. Bei der hängenden Fledermaus klickst du mit rechts auf die Notch, an der sie hängt.

- **Spazieren gehen**: Es macht einen kurzen Spaziergang über die Menüleiste und kommt zurück.
- **Spielen**: Es beginnt sofort ein Spiel mit deinem Zeiger.

![Das Menü des Maskottchens mit Spazieren gehen und Spielen](/img/docs/de/mascot-menu.webp "Rechtsklick auf ein Maskottchen.")

Eine Zeile erscheint nur, wenn sie in diesem Moment funktioniert. Die Fledermaus geht zum Beispiel nicht spazieren und spielt nicht, solange das Panel unten ist, weil sie dort hängt, wo das Panel herunterkommt. Mit „Bewegung reduzieren“ öffnet sich das Menü nicht. Wählst du nichts, schließt es sich nach ein paar Sekunden von selbst.

Das Maskottchen tut diese Dinge auch von sich aus:

- **Spaziergänge**: mit der Bewegung **Verspielt** alle 4 bis 10 Minuten, mit **Normal** ab und zu (alle 20 bis 40 Minuten), mit **Ruhig** nie von selbst. Nie im Stromsparmodus oder mit „Bewegung reduzieren“, und nicht, während du präsentierst.
- **Spiele**: Bleibt dein Zeiger in der Nähe des Maskottchens, schaut es erst, wird dann genervt, versteckt sich und spielt am Ende mit dem Zeiger. Hat es genug, lässt es den Zeiger ein, zwei Minuten in Ruhe.

Nichts davon berührt deinen echten Zeiger: Zembil bewegt, versteckt oder bremst ihn nie. Ein Spaziergang endet sofort, wenn die Insel Neuigkeiten hat, ein Menü aufgeht oder das Panel herunterkommt, und einer, den es von selbst begonnen hat, endet auch, wenn dein Zeiger zur Menüleiste wandert.

## Notch-Einstellungen

Einstellungen → **Notch**:

![Der Bereich Notch in den Einstellungen](/img/docs/de/settings-notch.webp "Einstellungen → Notch")

- **Die Vorschau** oben zeigt die Notch so, wie sie mit deiner Wahl aussieht. Wähle darunter **Inaktiv**, **Läuft**, **Wartet**, **Fertig** oder **Fehler**, um jeden Zustand zu sehen.
- **Maskottchen**: Fledermaus, Tekir, Alev, Zembil oder Keins.
- **Position**: **Darunter** oder **Daneben** (nur die Fledermaus).
- **Bewegung**: **Ruhig**, **Normal** (Standard) oder **Verspielt**. Wie oft sich das Maskottchen bewegt und spazieren geht. Wird bei **Keins** nicht angezeigt.
- **Status bei ausgeblendetem Panel zeigen** (ein): die Zeichen, Karten und die Liste der Insel. Schaltest du es aus, behält die Insel nur das Maskottchen.
- **Details beim Zeigen einblenden** (ein): Hältst du den Zeiger auf die Insel, öffnen sich ihre Karten und die Liste.
- **Ohne Notch in der Menüleiste anzeigen** (ein): die Kapsel auf Bildschirmen ohne Notch.
- **Mindestdauer** (10 s, von 0 bis 60): Kürzere Arbeit erscheint nie auf der Insel. Fragen schon. Bei 0 erscheint alles sofort.
- **Anzeigedauer** (5 s, von 0 bis 15): wie lange eine Karte von selbst offen bleibt. Bei **Aus** öffnen sich Karten nie von selbst; zeig auf die Insel oder klick, um sie zu sehen.

Die Taste **Töne** unten rechts in der Vorschau öffnet die Töne, die die Insel abspielen kann: [Töne](/docs/sounds/).
