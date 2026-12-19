---
title: Töne
description: Kurze Töne, wenn ein Agent dich braucht oder ein langer Befehl endet, und wie du sie änderst oder stummschaltest.
section: look
order: 3
---

Zembil kann einen kurzen Ton abspielen, wenn in einem Tab, auf den du nicht schaust, etwas passiert: Ein Agent fragt dich etwas, ein langer Build endet, ein Testlauf schlägt fehl. Jeder Ton gehört zu einer Neuigkeit, die auch die [Notch](/docs/notch/) zeigt. So kannst du vom Bildschirm wegschauen und weißt trotzdem, wann du zurückkommen solltest.

## Wann Zembil einen Ton abspielt

| Ereignis | Wann | Ton |
|---|---|---|
| **Wartet auf dich** | Ein Agent fragt um Erlaubnis oder wartet auf eine Antwort | Glass |
| **Agent fertig** | Ein Agent beendet seine Antwort | Hero |
| **Langer Befehl beendet** | Ein Befehl, der mindestens die **Mindestdauer** der Notch lief (standardmäßig 10 Sekunden), endet erfolgreich | Bottle |
| **Fehler** | So ein langer Befehl oder ein Agent endet mit einem Fehler | Basso |
| **Terminalglocke** | Ein Programm läutet die Glocke oder schickt eine Mitteilung | Tink |
| **Account gewechselt** | Die [Claude-Accounts](/docs/claude-accounts/) haben von selbst gewechselt | Purr, standardmäßig aus |

Alle sind die eigenen kurzen Töne von macOS. **Account gewechselt** steht nur in der Liste, solange die Claude-Accounts eingeschaltet sind, und spielt nur bei einem Wechsel, den Zembil von selbst gemacht hat (an einem Limit oder zurück zu einem Account weiter oben in deiner Reihenfolge), nie bei einem, den du gemacht hast. Ist ein Update bereit, spielt sein Hinweis in der Notch einen eigenen Ton, Submarine, solange **Töne abspielen** an ist. Er hat keine Zeile in der Liste, und Stummschalten bringt auch ihn zum Schweigen.

## Ein Moment, ein Ton

Zembil hält die Töne ruhig:

- **Nur, wo du nicht hinschaust.** Ist der Tab vor dir, bleibt es still. Hinschauen heißt: Das Panel ist unten und hat die Tastatur, der Tab ist der sichtbare, und du bist bei seiner neuesten Zeile, nicht zurückgescrollt.
- **Ein Ton für eine Häufung.** Neuigkeiten innerhalb einer halben Sekunde spielen einen Ton, den wichtigsten: **Wartet auf dich**, dann **Fehler**, **Agent fertig**, **Langer Befehl beendet**, **Account gewechselt** und **Terminalglocke**. Sechs Builds, die zusammen fertig werden, ergeben einen Ton.
- **Keine Wiederholungen.** Dieselbe Neuigkeit aus demselben Tab innerhalb von 5 Sekunden spielt einmal. Zwischen Tönen liegen mindestens 1,2 Sekunden, und dasselbe Ereignis spielt höchstens alle 4 Sekunden. Fragt kurz nach dem ersten ein zweiter Agent, hörst du ihn trotzdem, 4 Sekunden nach dem ersten.
- **Eine Glocke, die zu einer Neuigkeit gehört, hörst du nicht doppelt.** Viele Programme läuten die Glocke, wenn sie fertig sind oder etwas fragen. Eine Glocke innerhalb von 2 Sekunden nach einer anderen Neuigkeit aus demselben Tab gilt als Teil davon. Deshalb klingt eine Glocke allein etwa 2 Sekunden später.
- **Ein ruhiger Start.** In den ersten 8 Sekunden nach dem Start von Zembil und in den ersten 3 Sekunden eines neuen Tabs oder Bereichs spielt nichts, damit der erste Prompt einer Shell keine Neuigkeit ist.

## Töne ändern

Öffne die Einstellungen und wähl in der Seitenleiste **Töne** (<kbd>⌘</kbd><kbd>5</kbd>). Auch die Kapsel **Töne** unten rechts im Notch-Bild unter **Notch** (darauf steht **Ein** oder **Aus**) führt dorthin. Der Bereich enthält:

- **Töne abspielen**: der Hauptschalter.
- **Lautstärke**: wie laut, als Anteil der Lautstärke deines Macs. Standard ist 60 %. Zembil ändert nie die Lautstärke deines Macs. Lässt du den Regler los, hörst du die neue Stufe einmal.
- **Ereignisse**: eine Zeile pro Ereignis, mit einer Wiedergabetaste zum Anhören, dem gewählten Ton und einem Schalter.
- **Auch wenn ich hinsehe**: spielt Töne auch für den Tab vor dir. Standardmäßig aus.
- **Standardtöne** oben rechts: setzt Ton und Schalter jedes Ereignisses, die Lautstärke und **Auch wenn ich hinsehe** auf den Anfangszustand zurück. Der Hauptschalter bleibt, wie er ist.

Klick auf einen Ton, um einen anderen aus der Liste zu wählen: **Kein Ton**, die macOS-Töne und **Eigene Töne**. Wählst du einen Ton, spielt er einmal und das Ereignis wird eingeschaltet; **Kein Ton** lässt den Schalter, wie er ist.

![Der Bereich Töne im Einstellungsfenster: Töne abspielen, Lautstärke und jedes Ereignis mit seinem Ton und seinem Schalter](/img/docs/de/settings-sounds.webp "Einstellungen → Töne")

## Eigene Töne

Leg Tondateien in den Ordner `Sounds` deiner Library (`~/Library/Sounds`) oder in `/Library/Sounds` für alle auf dem Mac. Sie erscheinen in den Listen unter **Eigene Töne**. Zembil liest AIFF-, WAV-, CAF-, MP3-, M4A-, SND- und AU-Dateien; es listet sie nach Namen und spielt sie mit macOS ab, ohne sie zu kopieren.

Zembil liest die Liste beim ersten Öffnen der Einstellungen. Ein Ton, den du hinzufügst, während Zembil läuft, erscheint, nachdem du Zembil beendet und wieder geöffnet hast.

Ist ein gewählter Ton später weg, spielt das Ereignis stattdessen seinen Standardton, und die Liste zeigt den fehlenden Namen mit „Nicht auf diesem Mac“.

## Stummschalten

Klick oben rechts im [Menüleisten-Panel](/docs/menu-bar/) auf den Lautsprecher, um alle Töne auf einmal stummzuschalten; klick noch einmal, um sie zurückzuholen. Das klassische Menü (Rechtsklick auf das Zembil-Symbol) hat dieselbe Wahl: **Töne ausschalten** oder, wenn sie stumm sind, **Töne einschalten**. Beides schaltet **Töne abspielen** aus und ein, und das Stummschalten stoppt auch einen Ton, der gerade spielt. Das Panel bleibt dabei offen, du siehst den Lautsprecher wechseln.

> [!NOTE]
> Fokus und „Nicht stören“ von macOS bringen die Töne von Zembil nicht zum Schweigen. macOS lässt eine App wie Zembil nicht ohne zusätzliche Berechtigung sehen, ob ein Fokus aktiv ist. Nutze stattdessen den Lautsprecher im Menüleisten-Panel.

Zembil spielt seine Töne über die Ausgabe, die in Systemeinstellungen → Ton → **Ausgabe** gewählt ist. Die Wahl **Toneffekte wiedergeben über** dort gilt für sie nicht.
