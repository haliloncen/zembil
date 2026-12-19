---
title: Die globale Taste
description: Blende Zembil mit F1 aus jeder App ein und aus, oder wähle eine andere Taste.
section: start
order: 3
---

Zembil hat eine Taste, die überall funktioniert: <kbd>F1</kbd>. Drück sie in einer beliebigen App, und das Terminal-Panel fährt von oben über den Bildschirm. Drück sie noch einmal, und das Panel verschwindet.

## F1 drücken

<kbd>F1</kbd> blendet das Panel ein, wenn es ausgeblendet ist, und aus, wenn es zu sehen ist. Das klappt, egal welche App gerade vorn ist.

Die Taste braucht keine Berechtigung: Zembil fragt nicht nach Zugriff auf „Bedienungshilfen“ oder „Eingabeüberwachung“. Sie funktioniert auch, wenn eine andere App gerade ein Passwortfeld offen hat und macOS die Tastatur vor den meisten Apps verbirgt.

Das Menüleisten-Panel erinnert dich unter dem Namen Zembil an die Taste („**F1** blendet ein und aus“), und das klassische Menü zeigt sie hinter **Panel einblenden**, etwa „Panel einblenden (F1)“. Siehe [Die Menüleiste](/docs/menu-bar/).

> [!NOTE]
> Solange <kbd>F1</kbd> die Taste von Zembil ist, bekommt die App im Vordergrund sie nicht. Manche Apps nutzen <kbd>F1</kbd> für die Hilfe. Brauchst du sie dort, wähle unten eine andere Taste.

## F1 ändert stattdessen die Helligkeit

Auf vielen Mac-Tastaturen steuert die oberste Reihe Helligkeit, Lautstärke und so weiter, und die F-Tasten brauchen <kbd>fn</kbd>. Du hast zwei Möglichkeiten:

- Drück <kbd>fn</kbd><kbd>F1</kbd>. Auf neueren Tastaturen ist <kbd>fn</kbd> die Taste mit dem Globus.
- Oder lass die oberste Reihe F-Tasten senden: Systemeinstellungen → Tastatur → **Tastaturkurzbefehle …** → **Funktionstasten**, und schalte **Die Tasten F1, F2 usw. als Standard-Funktionstasten verwenden** ein.

Braucht dein Mac <kbd>fn</kbd>, steht das in den Einstellungen von Zembil unter der Taste: „Auf diesem Mac mit fn drücken“.

## Eine andere Taste wählen

1. Öffne die Einstellungen: <kbd>⌘</kbd><kbd>,</kbd>, während das Panel unten ist, oder **Einstellungen** im Menüleisten-Panel.
2. Geh zu **Kurzbefehle**.
3. Klick unter **Panel ein- und ausblenden** auf die große Taste („Zum Ändern klicken“).
4. Wenn „Neuen Kurzbefehl drücken“ erscheint, drück die gewünschten Tasten.

Die neue Taste funktioniert sofort und bleibt gespeichert.

![Der Bereich Kurzbefehle in den Einstellungen: die große Taste F1 unter Panel ein- und ausblenden, darunter die Liste der Kurzbefehle der App](/img/docs/de/settings-shortcuts.webp "Einstellungen → Kurzbefehle")

Welche Tasten du nutzen kannst:

- **F1 bis F20** gehen allein oder mit <kbd>⌘</kbd>, <kbd>⌥</kbd>, <kbd>⌃</kbd> oder <kbd>⇧</kbd>.
- **Jede andere Taste** braucht <kbd>⌘</kbd>, <kbd>⌥</kbd> oder <kbd>⌃</kbd>, zum Beispiel <kbd>⌃</kbd><kbd>⌥</kbd><kbd>Space</kbd>. Eine Taste wie ein Buchstabe oder <kbd>Space</kbd>, allein oder nur mit <kbd>⇧</kbd>, ließe sich sonst nirgends mehr tippen. Deshalb lehnt Zembil sie ab, zum Beispiel mit: „Leertaste geht nicht allein; füge ⌘, ⌥ oder ⌃ hinzu“.

Solange Zembil auf die neue Taste wartet, tut die alte nichts. Um ohne Änderung aufzuhören, drück <kbd>Esc</kbd>, klick auf **Abbrechen** oder noch einmal auf die große Taste.

Hast du eine andere Taste gewählt, bringt dich **F1 verwenden** über der großen Taste zur Standardtaste zurück.

Lehnt macOS eine Taste ab, sagt Zembil das unter der Taste, zum Beispiel „⌃⌥Leertaste konnte nicht registriert werden (Fehler -50). Versuche eine andere Taste.“, und wartet weiter auf eine andere.

Die Liste unter **In der App** zeigt die übrigen Kurzbefehle von Zembil. Die kannst du nicht ändern; alle stehen unter [Tastaturkurzbefehle](/docs/shortcuts/).

## Wenn eine andere App die Taste schon nutzt

macOS lässt zwei Apps dieselbe Taste belegen. Ein Druck öffnet dann vielleicht beide Apps oder nur die andere. Bevor Zembil seine Taste belegt, prüft es deshalb, ob eine andere App sie schon hat.

Ist das so, belegt Zembil die Taste trotzdem, damit sie funktioniert, wo es geht, und sagt dir Bescheid:

- **An der Notch**, 30 Sekunden lang: „F1 wird von einer anderen App genutzt“, mit **F2 verwenden** und **Kurzbefehl ändern …**. Ein Klick auf die Karte öffnet die Kurzbefehl-Einstellungen.
- **In Einstellungen → Kurzbefehle**: derselbe Satz in Orange unter der Taste, mit denselben zwei Tasten.
- **Im Menüleisten-Panel**: eine Warnung anstelle von „F1 blendet ein und aus“, mit denselben zwei Tasten. Im klassischen Menü steht „F1 wird von einer anderen App genutzt. Anderen Kurzbefehl wählen …“.

Die Tasten:

- **F2 verwenden** wechselt sofort zu <kbd>F2</kbd> und behält sie. Zembil bietet das nur an, solange keine andere App bekanntermaßen <kbd>F2</kbd> belegt.
- **Kurzbefehl ändern …** öffnet Einstellungen → Kurzbefehle und wartet auf eine neue Taste.

Solange die Taste geteilt ist, lässt Zembil sie in seinen Menüs und an der Notch weg, weil sie vielleicht nicht tut, was dort steht. Wird die andere App beendet, fragt Zembil die Taste erneut an. Ist sie jetzt frei, verschwinden die Warnungen und die Taste taucht wieder in den Menüs auf.

Kann die Notch die Warnung nicht zeigen (du hast **Status bei ausgeblendetem Panel zeigen** in Einstellungen → **Notch** ausgeschaltet, oder dein Bildschirm hat keine Notch und die Menüleisten-Kapsel ist aus), sagt es das Panel einmal oben im Terminal, wenn es das nächste Mal herunterkommt.

> [!NOTE]
> Zembil sieht nur Apps, die die Taste auf die übliche Art als Kurzbefehl belegen. Eine App, die die Tastatur auf anderem Weg beobachtet, sieht es nicht, und es merkt auch nicht, wenn die oberste Tastenreihe die Helligkeit steuert (siehe oben). Öffnet die Taste noch etwas anderes und Zembil sagt nichts, wähle in Einstellungen → Kurzbefehle eine andere Taste.

## Wenn Zembil mit F2 startet

Beim allerersten Start versucht Zembil <kbd>F1</kbd>. Hat schon eine andere App <kbd>F1</kbd>, nimmt Zembil stattdessen <kbd>F2</kbd>, behält sie und sagt es einmal an der Notch: „Zembil verwendet F2“ und „Eine andere App nutzt F1“, mit **Kurzbefehl ändern …**. Ist auch <kbd>F2</kbd> belegt, bleibt Zembil geteilt bei <kbd>F1</kbd> und bietet nur **Kurzbefehl ändern …** an.

Frühe Vorabversionen von Zembil nutzten <kbd>F2</kbd>. Der erste Start einer Version mit <kbd>F1</kbd> stellt ein einfaches <kbd>F2</kbd> einmalig auf <kbd>F1</kbd> um. Jede andere Taste, die du gewählt hast, bleibt, wie sie ist. Willst du <kbd>F2</kbd> zurück, wähle sie in den Einstellungen: Die Umstellung läuft nie wieder. Belegt in diesem Moment eine andere App <kbd>F1</kbd>, bleibt Zembil bei <kbd>F2</kbd> und sagt „Zembil bleibt bei F2“.
