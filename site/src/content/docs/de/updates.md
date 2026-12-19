---
title: Updates
description: Wie Zembil nach Updates sucht, sie installiert und wie du von Hand suchst.
section: app
order: 3
---

## Automatische Updates

Zembil sucht einmal am Tag nach einer neuen Version. Gibt es eine, lädt es sie im Hintergrund und installiert sie, wenn du Zembil das nächste Mal beendest. Du musst nichts tun, und Zembil fragt dich nicht, ob es suchen darf.

Jedes Update ist signiert. Zembil prüft die Signatur, bevor es irgendetwas entpackt, und lehnt ein Update ab, das nicht passt. Die Liste der Versionen kommt von `zembil.halil.works`, das Update selbst aus den GitHub-Releases des Projekts.

## Wenn ein Update bereit ist

Ist ein Update geladen, sagt die Notch das eine Minute lang: **Zembil 1.0.1 ist bereit** und „Wird beim Beenden installiert.“, mit zwei Tasten: Sind die Töne an, spielt der Hinweis einen eigenen Ton, Submarine (siehe [Töne](/docs/sounds/)).

- **Neu starten** beendet Zembil, installiert das Update und öffnet Zembil wieder.
- **Versionshinweise** öffnet die Seite der Version auf GitHub, damit du siehst, was sich geändert hat.

Ein Klick auf die Meldung selbst öffnet „Über Zembil“. Ist das Panel in diesem Moment unten, wartet die Meldung, bis du es wegräumst. Es öffnet sich im Bereich **Über** des Einstellungsfensters.

Du musst nicht sofort neu starten. Bis du Zembil beendest, wartet das Update an drei Stellen:

- Im Menüleisten-Panel von Zembil, als Zeile mit **Neu starten**.
- Im klassischen Menü, das per Rechtsklick oder Control-Klick auf das Menüleistensymbol aufgeht, als **Neu starten und Zembil 1.0.1 installieren**.
- In „Über Zembil“, mit **Neu starten** und „Zembil 1.0.1 wird beim Beenden installiert“.

![Das Menüleisten-Panel von Zembil mit der Zeile Zembil 1.0.1 ist bereit und ihrer Taste Neu starten](/img/docs/de/menu-update.webp "Ein Update wartet im Menüleisten-Panel.")

Laufen noch Befehle in deinen Tabs, wenn du **Neu starten** wählst, fragt Zembil zuerst: „2 Befehle laufen noch. Ein Neustart für das Update beendet sie.“ Wähle **Trotzdem neu starten** oder **Abbrechen**, damit sie fertig werden.

Beim ersten Start der neuen Version sagt die Notch **Zembil aktualisiert**, mit der neuen Versionsnummer.

## Von Hand suchen

Wähle **Nach Updates suchen …**. Das steht an drei Stellen:

- unten im Menüleisten-Panel von Zembil;
- im klassischen Menü des Menüleistensymbols;
- in „Über Zembil“, unter der Versionsnummer.

Eine Suche von Hand nutzt das übliche Update-Fenster, das viele Mac-Apps teilen: Es sagt dir, dass Zembil aktuell ist, oder zeigt die neue Version und ihre Hinweise und bietet an, sie zu installieren. Wartet schon ein Update darauf, dass du beendest, lässt das Menüleisten-Panel den Eintrag weg: Die Zeile mit **Neu starten** steht an seiner Stelle.

„Über Zembil“ sagt dir auch, wann Zembil zuletzt gesucht hat („Geprüft vor 3 Min.“) oder dass es gerade sucht. Öffne „Über“ unten im Menüleisten-Panel, über **Über Zembil** im klassischen Menü oder über **Über** in der Seitenleiste des Einstellungsfensters.

![Über Zembil: die Version, Nach Updates suchen … mit dem Zeitpunkt der letzten Suche und der Schalter Automatisch laden und installieren](/img/docs/de/about-updates.webp "Über Zembil")

## Updates selbst installieren

Schalte **Automatisch laden und installieren** in „Über Zembil“ aus, wenn du lieber selbst wählst, wann installiert wird. Zembil sucht weiter einmal am Tag, lädt aber nichts von selbst. Findet es eine Version, sagt die Notch **Zembil 1.0.1 ist verfügbar** und „Installiere es, wann du willst.“:

- **Update ansehen** öffnet das Update-Fenster mit den Versionshinweisen und der Installationstaste.
- **Später** räumt die Meldung weg. Das Menüleisten-Panel von Zembil behält eine Zeile **Zembil 1.0.1 ist verfügbar** mit **Update ansehen**, und das klassische Menü einen gleichnamigen Eintrag, für wenn du so weit bist.

Dieser Schalter gehört zum Update-System, nicht zu den Einstellungen von Zembil. Die Datei, die **Exportieren** unten in der Seitenleiste der Einstellungen sichert, enthält ihn deshalb nicht.

## Homebrew

Hast du Zembil mit Homebrew installiert, aktualisiert es sich trotzdem selbst wie hier beschrieben. Deshalb lässt `brew upgrade` es in Ruhe; `brew upgrade --greedy` aktualisiert es auch über Homebrew. Beide Wege installieren dieselbe signierte App.
