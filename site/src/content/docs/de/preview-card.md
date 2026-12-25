---
title: Die Vorschaukarte
description: Schau in eine Datei, ohne das Terminal zu verlassen, und nimm eine schnelle Änderung vor.
section: terminal
order: 5
---

Gibt ein Befehl oder ein Agent den Namen einer Datei aus, kannst du hineinschauen, ohne das Terminal zu verlassen. Die Vorschaukarte öffnet sich im Panel, neben dem Namen, den du angeklickt hast. Sie verdeckt diesen Namen nie und ändert nie die Größe des Terminals.

## Die Karte öffnen

- <kbd>⌘</kbd>-Klick auf eine Datei, die ein Befehl ausgegeben hat: Quellcode, Text, Markdown, eine Tabelle, ein Log. (Bilder und PDFs öffnen sich stattdessen in Vorschau, Weblinks in deinem Browser.)
- Ein Ordner öffnet sich bei <kbd>⌘</kbd>-Klick im Finder. Um seinen Inhalt in der Karte zu sehen, <kbd>⌥</kbd><kbd>⌘</kbd>-klick darauf. Oder stell **⌘-Klick auf Ordner** in Einstellungen → **Smarte Links** auf **Zeigt Vorschaukarte**, dann zeigt ein einfacher <kbd>⌘</kbd>-Klick die Karte.
- <kbd>⌘</kbd>-Rechtsklick auf eine Datei oder einen Ordner und **Übersicht** wählen. (Bei Bildern und PDFs bietet dieses Menü stattdessen **In Vorschau öffnen** an.)
- <kbd>⌘</kbd><kbd>Y</kbd> listet alle Pfade und Links auf dem Bildschirm. Drück <kbd>Space</kbd>, um den gewählten in der Karte zu sehen.

![Die Vorschaukarte neben dem Terminal mit einer TypeScript-Datei und den Tasten Bearbeiten und VS Code in ihrer Kopfzeile](/img/docs/de/smart-card.webp "Die Vorschaukarte")

Wie Pfade gefunden und geprüft werden und welche Hinweise du siehst, wenn du auf einen zeigst: [Intelligente Pfade und Links](/docs/smart-paths/).

## Was die Karte zeigt

| Datei | In der Karte |
|---|---|
| Code und Text | Der Text mit Zeilennummern, Code in Farbe. Hat der Befehl eine Zeile genannt (`app.ts:45`), ist diese Zeile markiert. |
| Markdown | **Ansicht** zeigt es gerendert, zum Scrollen und Auswählen von Text. **Quelltext** zeigt den Text. Eine Markdown-Datei über 2 MB öffnet sich als Text. |
| CSV und TSV | **Ansicht** zeigt eine Tabelle mit bis zu 1.000 Zeilen. **Quelltext** zeigt den Text. |
| Dateien über 12 MB | Die letzten 5.000 Zeilen oder die 5.000 Zeilen um die genannte Zeile. Nur lesen. |
| Bilder | Das Bild, in der Breite der Karte. |
| Video und Audio | Ein Player mit Wiedergabetaste, Zeitanzeige, einer Leiste zum Klicken oder Ziehen und Stummschaltung. Nichts wird abgespielt, bevor du die Wiedergabe startest. |
| PDF | Die Seiten, zum Scrollen, Zoomen und Auswählen von Text. Weblinks öffnen sich in deinem Browser. Ein geschütztes PDF fragt nach seinem Passwort. |
| Webseiten (HTML) | **Ansicht** zeigt die Seite, und ihre Knöpfe, Formulare und Skripte funktionieren. **Quelltext** zeigt den Text. |
| Office-Dokumente und andere Dateien | Eine Vorschau aus der Übersicht von macOS. |
| Ordner | Die 12 neuesten Einträge mit Größe und Alter, dann wie viele es noch gibt. Unsichtbare Dateien werden weggelassen. Doppelklick auf einen Eintrag öffnet ihn in derselben Karte. |

Die Karte trägt das Theme und die Schrift deines Terminals.

Manche Vorschauen entstehen außerhalb von Zembil, in einer Übersicht-Erweiterung von macOS oder einer anderen App, etwa für Schriften, Archive oder 3D-Dateien. Sie lassen sich in der Karte nicht scrollen. Versuchst du es, sagt die Karte **Scrollen geht hier nicht · Im Finder anzeigen**: Klick in der Kopfzeile der Karte auf **Im Finder anzeigen** und öffne die Datei von dort.

## Video und Audio

Klick auf die Wiedergabetaste oder ins Bild, um abzuspielen, und noch einmal, um anzuhalten. Sobald die Karte die Tasten hat, startet und pausiert <kbd>Space</kbd> die Wiedergabe, <kbd>←</kbd> und <kbd>→</kbd> springen 5 Sekunden zurück und vor, und <kbd>M</kbd> schaltet stumm.

Ein Video läuft nie im Verborgenen weiter. Blendest du das Panel aus, pausiert es, und wenn das Panel zurückkommt, steht es an derselben Stelle. Schließt du die Karte oder wechselst du zu einem anderen Tab, stoppt es.

Formate, die macOS nicht abspielen kann, etwa WebM und MKV, zeigen stattdessen eine Vorschau aus der Übersicht.

## Markdown

Markdown-Dateien stellt Zembil selbst dar. Der Text scrollt mit dem Mausrad und dem Trackpad und, sobald die Karte die Tasten hat, mit den Tasten weiter unten.

- **Bilder** auf deinem Mac, die der Text nennt, erscheinen an ihrer Stelle. Bei Bildern aus dem Internet sagt die Karte **Diese Seite lädt Inhalte aus dem Internet**; bis du auf **Laden** klickst, siehst du stattdessen ihre Beschreibungen.
- **Links** zu Webadressen öffnen sich in deinem Browser. Ein Link zu einer anderen Datei auf deiner Festplatte öffnet sich in der Karte.
- **Codeblöcke**, die ihre Sprache nennen, sind in Farbe. Diagramme, etwa Mermaid, und Formeln werden nicht gezeichnet: Du siehst ihren Code.
- **Text suchen** mit <kbd>⌘</kbd><kbd>F</kbd> geht im **Quelltext**.

## Webseiten

Eine HTML-Datei von deiner Festplatte funktioniert in der Karte wie im Browser: Du kannst ihre Knöpfe drücken, ihre Formulare ausfüllen und ihre Videos abspielen. Hat der Befehl eine Zeile genannt (`index.html:42`), öffnet sich die Karte an dieser Zeile im **Quelltext**.

- **Nichts kommt von selbst aus dem Internet.** Verweist eine Seite auf das Internet, sagt die Karte **Diese Seite lädt Inhalte aus dem Internet** und lädt nichts, bis du auf **Laden** klickst. Eine Seite kann nur die Dateien in ihrem eigenen Ordner lesen.
- **Links** zu Webadressen öffnen sich in deinem Browser. Ein Link zu einer anderen Datei auf deiner Festplatte öffnet sich in der Karte.
- **Tasten**: Klick in die Seite, und sie bekommt die Tasten, damit du in ihre Felder tippen kannst. <kbd>Esc</kbd> schließt die Karte.

## Größe, Zeilenumbruch und Ort

- **Breite**: Eine Karte mit Text oder Code öffnet sich so breit, wie die längsten Zeilen der Datei es brauchen, höchstens etwa drei Viertel des Terminals. Bilder, Ordner und Tabellen behalten ihre eigene Größe.
- **Lange Zeilen**: Der runde Knopf mit dem Zeilenumbruch-Pfeil im Kopf, oder <kbd>⌥</kbd><kbd>Z</kbd>, sobald die Karte die Tasten hat, schaltet den Zeilenumbruch aus und ein. Ohne Umbruch bleiben lange Zeilen ganz, und du scrollst seitwärts. Zembil merkt sich deine Wahl für die nächste Karte.
- **Größe**: Zieh an einer beliebigen Kante oder Ecke der Karte. Eine Text- oder Code-Karte, deren Größe du geändert hast, behält diese Größe für die nächsten, bis du Zembil beendest.
- **Ort**: Zieh die Karte an ihrem Kopf (nicht an den Knöpfen), um sie zu verschieben. Dort bleibt sie, solange sie offen ist; die nächste Karte steht wieder neben ihrem Namen.

## Tippen bleibt im Terminal

Die Karte nimmt keine Tasten, bis du sie anklickst. Bis dahin geht alles, was du tippst, wie bisher an das Programm im Terminal, und die Kopfzeile der Karte sagt **Tasten im Terminal**. Eine Karte nimmt also nie eine Taste, auf die Claude Code oder deine Shell gewartet hat.

Klick auf die Karte, und ihre Kopfzeile sagt **Leertaste · Esc schließt**, bei Video und Audio **Leertaste spielt ab · Esc schließt**. (Eine schmale Karte hat für diese Worte keinen Platz.) Jetzt gehören die Tasten der Karte. Solange du nicht bearbeitest, tun sie Folgendes:

| Tasten | Was sie tun |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> <kbd>Page Up</kbd> <kbd>Page Down</kbd> <kbd>Home</kbd> <kbd>End</kbd> | Scrollen |
| <kbd>⌘</kbd><kbd>F</kbd> | Text in der Datei suchen |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Kopieren, alles auswählen |
| <kbd>⌥</kbd><kbd>Z</kbd> | Lange Zeilen umbrechen oder nicht |
| <kbd>⌘</kbd><kbd>O</kbd> | Die Datei in deinem Editor öffnen |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Die Datei im Finder anzeigen |
| <kbd>Space</kbd> oder <kbd>Esc</kbd> | Karte schließen (bei Video und Audio startet und pausiert <kbd>Space</kbd> die Wiedergabe) |
| <kbd>Return</kbd> oder ein Buchstabe | Karte schließen und die Taste an das Programm weitergeben |
| <kbd>⌘</kbd><kbd>W</kbd> | Karte schließen (nicht den Tab) |

## Woanders öffnen

Die Tasten in der Kopfzeile der Karte hängen von der Datei ab:

- **VS Code** (<kbd>⌘</kbd><kbd>O</kbd>) öffnet die Datei in deinem Editor an der Zeile. Die Taste behält diesen Namen, öffnet aber den Editor, der unter **Editor für ⌘O** in Einstellungen → **Smarte Links** gewählt ist.
- **In Vorschau öffnen** für Bilder und PDFs.
- **Im Browser öffnen** für Webseiten.
- **Im Finder anzeigen** (<kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd>) für jede Datei und jeden Ordner: eine Taste mit diesen Worten oder der runde Knopf mit dem Ordner neben **✕**.
- **✕** schließt die Karte.

In einer schmalen Karte zeigen die Tasten Symbole statt Worte. Halte den Zeiger auf eine Taste, um zu lesen, was sie tut.

## Bearbeiten und sichern

Für eine schnelle Korrektur brauchst du keinen Editor:

1. Klick auf **Bearbeiten** oder doppelklick auf eine Zeile. Der Cursor springt in diese Zeile.
2. Tipp. Ein Punkt neben dem Dateinamen bedeutet, dass es nicht gesicherte Änderungen gibt.
3. Drück <kbd>⌘</kbd><kbd>S</kbd> oder klick auf **Sichern**.

<kbd>⌘</kbd><kbd>Z</kbd> widerruft und <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> wiederholt. Nichts wird gesichert, bis du <kbd>⌘</kbd><kbd>S</kbd> drückst. <kbd>Esc</kbd> beendet das Bearbeiten und fragt zuerst, wenn etwas nicht gesichert ist.

Dateien über 12 MB kannst du nur lesen.

## Wenn ein Agent die Datei ändert

Agenten schreiben oft in die Datei, die du gerade ansiehst. Die Karte hält Schritt:

- **Keine nicht gesicherten Änderungen:** Die Karte folgt der Datei auf der Festplatte und lässt die erste geänderte Zeile kurz aufleuchten (**Aktualisiert · Zeile 12**).
- **Nicht gesicherte Änderungen:** Die Karte sagt **Extern geändert** und bietet **Neu laden** an. „Neu laden“ lädt die neue Version, und <kbd>⌘</kbd><kbd>Z</kbd> holt deine eigenen Änderungen zurück, wenn du sie willst.
- **Du drückst trotzdem auf Sichern:** Zembil überschreibt die neuere Datei nicht. Die Karte sagt **Nicht gesichert: neuere Version vorhanden**. Lade neu und nimm deine Änderung dann noch einmal vor.
- **Die Datei wurde gelöscht oder verschoben:** Die Karte sagt **Die Datei existiert nicht mehr**.

Gerendertes Markdown, eine Webseite, ein PDF oder ein Video zeigt nach einer Änderung die neue Version und bleibt an derselben Stelle.

Dateien über 12 MB werden nicht verfolgt. Öffne die Karte erneut, um neue Zeilen zu sehen.

## Die Karte schließen

- Hat die Karte die Tasten, drück <kbd>Esc</kbd> oder <kbd>⌘</kbd><kbd>W</kbd>. (Bevor du die Karte anklickst, schließt <kbd>⌘</kbd><kbd>W</kbd> wie gewohnt den Bereich.)
- Klick auf **✕**.
- Klick irgendwo ins Terminal außerhalb der Karte. Dieser Klick schließt nur die Karte; das Programm bekommt ihn nicht.

Hast du nicht gesicherte Änderungen, fragt die Karte zuerst: **Nicht gesicherte Änderungen**, mit **Sichern**, **Verwerfen** und **Abbrechen**. <kbd>Return</kbd> sichert, <kbd>Esc</kbd> bricht ab. Dasselbe fragt Zembil, bevor du den Bereich oder Tab schließt, aus dem die Datei kam, und bevor du beendest.

Das Ausblenden des Panels behält die Karte und deine Änderungen. Sie sind wieder da, wenn das Panel herunterkommt, und ein Video, das gerade lief, ist pausiert.
