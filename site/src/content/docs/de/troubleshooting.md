---
title: Fehlerbehebung und FAQ
description: Antworten, wenn etwas nicht wie erwartet funktioniert.
section: help
order: 2
---

## F1 tut nichts

- **Die oberste Tastenreihe steuert Helligkeit und Ton.** Auf vielen Macs ist das so. Drück <kbd>fn</kbd><kbd>F1</kbd> oder schalte **Die Tasten F1, F2 usw. als Standard-Funktionstasten verwenden** in Systemeinstellungen → Tastatur → Tastaturkurzbefehle … → Funktionstasten ein. Braucht dein Mac <kbd>fn</kbd>, steht das in Einstellungen → **Kurzbefehle** unter der Taste: „Auf diesem Mac mit fn drücken“.
- **Zembil verwendet F2.** Hatte schon eine andere App F1, als du Zembil zum ersten Mal geöffnet hast, hat Zembil stattdessen F2 genommen und das gesagt: „Zembil verwendet F2“. Drück <kbd>F2</kbd> oder wähle in Einstellungen → **Kurzbefehle** eine andere Taste.
- **Eine andere App nutzt F1 ebenfalls.** Zembil sagt dann „F1 wird von einer anderen App genutzt“ in der Notch, in seinem Menüleisten-Panel und in Einstellungen → **Kurzbefehle**. F1 öffnet dann vielleicht beide Apps zugleich. Klick auf **F2 verwenden** (angeboten, sofern F2 nicht auch belegt ist) oder auf **Kurzbefehl ändern …**, um eine eigene Taste zu drücken.
- **Das System hat die Taste abgelehnt.** Zembil sagt „F1 konnte nicht registriert werden“ mit einer Fehlernummer. Wähle in Einstellungen → **Kurzbefehle** eine andere Taste.
- **Zembil läuft nicht.** Such sein Symbol in der Menüleiste. Ist es nicht da, öffne Zembil aus deinem Ordner „Programme“.

Manche Apps fangen Tasten auf eine Art ab, die keine andere App sehen kann. Tut F1 dann immer noch nichts, wähle eine andere Taste. Mehr unter [Die globale Taste](/docs/global-key/).

## Das Panel kommt auf dem falschen Bildschirm herunter

Das Panel kommt auf dem Bildschirm herunter, auf dem der Zeiger ist. Blende es aus, bewege den Zeiger auf den gewünschten Bildschirm und drück wieder <kbd>F1</kbd>.

## Das Panel verschwindet nicht, wenn ich woanders klicke

Das ist Absicht: Das Panel bleibt unten, bis du es ausblendest, damit du einen Befehl im Blick behalten kannst, während du in einer anderen App arbeitest. Drück wieder <kbd>F1</kbd> oder klick im Menüleisten-Panel auf **Zembil ausblenden**. Soll das Panel lieber von selbst zur Seite gehen, siehe [Ein- und ausblenden](/docs/panel/#ein--und-ausblenden).

Das Panel verschwindet auch, wenn du seinen letzten Tab schließt. Beim nächsten Herunterkommen wartet ein frischer Tab.

## Der Text ist vor meinem Schreibtisch schwer lesbar

Öffne Einstellungen → **Panel**. Erhöhe **Deckkraft** oder stell **Hintergrund** auf **Deckend**. **Textkontrast** darunter zeigt, wie gut lesbar der Text ist; unter 7:1 erscheint ein Warnzeichen. Siehe [Das Panel](/docs/panel/).

## Die Notch zeigt nichts

- **Das Panel ist unten.** Die Insel zeigt, was deine Tabs tun, solange das Panel ausgeblendet ist. Ist das Panel unten, zeigen das stattdessen die Tabs.
- **Der Status ist ausgeschaltet.** Schalte **Status bei ausgeblendetem Panel zeigen** in Einstellungen → **Notch** ein.
- **Der Befehl war kurz.** Befehle, die kürzer als die **Mindestdauer** sind (anfangs 10 Sekunden), erreichen die Notch nie. Senke sie in Einstellungen → **Notch**, bis auf 0.
- **Karten sind ausgeschaltet.** Steht **Anzeigedauer** auf **Aus**, öffnet sich keine Karte von selbst: Das Ergebnis erscheint kurz in ein paar Worten neben der Notch. Zeig auf die Insel, um mehr zu sehen.
- **Dein Bildschirm hat keine Notch.** Zembil zeigt stattdessen eine kleine Kapsel in der Menüleiste, solange **Ohne Notch in der Menüleiste anzeigen** eingeschaltet ist.

Mehr unter [Die Notch und die Maskottchen](/docs/notch/).

## Ein Agent wird nicht erkannt

Zembil kennt die Agenten, die unter [Claude Code und andere Agenten](/docs/ai-agents/) stehen. Es erkennt sie an dem Befehl, den du getippt hast, an dem Programm, das im Tab läuft, und am Fenstertitel, den der Agent setzt. Manches verbirgt einen Agenten:

- **Ein eigenes Skript startet ihn.** Zembil sieht das Skript, nicht den Agenten. Es kann ihn trotzdem am Fenstertitel erkennen, den der Agent setzt, und Claude Code an seinen eigenen Meldungen.
- **Er läuft in tmux oder screen oder über ssh auf einem anderen Computer.** Zembil sieht im Tab tmux, screen oder ssh, der Agent wird also vielleicht nicht erkannt.
- **Er steht nicht auf der Liste.** Zembil zeigt trotzdem, wann sein Befehl startet, wie lange er läuft und wie er endet.

Zeigt der Tab den Agenten, springt aber nie auf **wartet**: Manche Agenten fragen nur, indem sie die Terminalglocke läuten, oder in ihrem eigenen Bildschirm, und diese Fragen kann Zembil nicht lesen.

## Die Zahlen in der Übersicht wirken falsch

Die Token-Summe in der [Agentenübersicht](/docs/agents-dashboard/) von Zembil weicht meist von den Stats in `/usage` von Claude Code ab. Beide haben recht, nur über verschiedene Dinge:

- **Claude Code zählt eine Antwort mehr als einmal.** Seine Dateien enthalten eine Zeile für jeden Teil einer Antwort (etwas Text, ein Tool-Aufruf), und jede Zeile wiederholt die Zahlen der Antwort. Seine Stats addieren jede Zeile: in unseren Messungen etwa das 2,3-Fache der echten Antworten. Zembil zählt jede Antwort einmal.
- **Claude Code lässt Workflow-Agenten weg.** Zembil zählt auch die Agenten, die Workflows starten.
- **Claude Code löscht alte Transkripte, nach 30 Tagen, sofern du das nicht geändert hast, aber seine Stats behalten ihre Summen.** Zembil zählt, was es in den Dateien auf deinem Mac findet. Es behält die Zahlen von Dateien, die Claude Code später löscht, aber Tage, die gelöscht wurden, bevor Zembil sie zum ersten Mal gelesen hat, fehlen in seinem **Gesamt**.

Zwei Dinge noch:

- Die Kosten sind eine Schätzung zu den Listenpreisen der API. Abos werden nicht berücksichtigt.
- Cursor speichert keine Tokenzahlen lokal, deshalb zeigt Zembil nur seine Sitzungen und die aktive Zeit.

## Zembil öffnet sich nicht bei der Anmeldung

- Prüfe, ob **Bei der Anmeldung öffnen** in Einstellungen → **Allgemein** eingeschaltet ist.
- Steht dort **Wartet auf deine Erlaubnis in den Systemeinstellungen.**, klick auf **Anmeldeobjekte öffnen …** und erlaube Zembil dort.
- Bei der Anmeldung startet Zembil leise: Kein Panel kommt herunter, nur sein Symbol erscheint in der Menüleiste. Drück <kbd>F1</kbd>, um das Panel herunterzuholen.
- macOS öffnet die Kopie von Zembil, in der du den Schalter eingeschaltet hast. Nutzt du jetzt eine andere Kopie, schalte den Schalter darin aus und wieder ein.

Mehr unter [Einstellungen](/docs/settings/).

## Das Update wird nicht installiert

Zembil sucht einmal am Tag nach einer neuen Version, lädt sie im Hintergrund und installiert sie, wenn du Zembil beendest. Das Update wartet also, bis du beendest:

- Die Notch sagt „Zembil 1.0.1 ist bereit“ (mit der Nummer der neuen Version). Klick auf **Neu starten**, um es jetzt zu installieren. Laufen Befehle, fragt Zembil zuerst, weil ein Neustart sie stoppt.
- Solange das Panel unten ist, ist die Insel verborgen; die Meldung kommt, wenn du das Panel ausblendest. Auch das Menüleisten-Panel von Zembil zeigt das Update, mit **Neu starten**.
- Ist **Automatisch laden und installieren** aus (unter **Über**), sagt die Notch „Zembil 1.0.1 ist verfügbar“ mit **Update ansehen** und **Später**.

Um von Hand zu suchen, klick im Menüleisten-Panel von Zembil oder unter **Über** auf **Nach Updates suchen …**.

Hast du Zembil mit Homebrew installiert, aktualisiert es sich trotzdem selbst. `brew upgrade` lässt es in Ruhe. Mehr unter [Updates](/docs/updates/).

## Ist Zembil kostenlos?

Ja. Zembil ist Open Source unter der Lizenz Apache 2.0. Der Name Zembil, das Symbol und die Maskottchen fallen nicht unter diese Lizenz.

## Warum ist es nicht im Mac App Store?

Ein Terminal muss deine echte Shell starten, und die Sandbox des App Store erlaubt das nicht. Zembil kommt stattdessen von GitHub, signiert mit einer Developer ID und von Apple notarisiert, und öffnet sich deshalb wie jede andere Mac-App.
