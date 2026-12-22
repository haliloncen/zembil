---
title: Intelligente Pfade und Links
description: Öffne Dateien, Ordner und Links aus dem Terminal mit ⌘-Klick.
section: terminal
order: 4
---

Befehle und Agenten geben ständig Dateinamen, Ordner und Webadressen aus. In Zembil öffnest du sie direkt dort, wo sie stehen, mit <kbd>⌘</kbd>. Ohne <kbd>⌘</kbd> ändert sich nichts: Jeder Klick und jede Taste geht wie bisher an das Programm im Terminal.

## ⌘-Klick auf einen Pfad oder Link

Halte <kbd>⌘</kbd> und bewege den Zeiger über einen Pfad oder eine Webadresse. Zembil prüft, ob die Datei oder der Ordner wirklich existiert, und markiert ihn dann: eine Tönung mit Unterstreichung, der Zeiger wird zur Hand, und ein kleiner Chip am Zeilenende zeigt den vollen Pfad und was ein Klick tun wird. Text, der nur wie ein Pfad aussieht, oder eine Datei, die es nicht gibt, bleibt unmarkiert.

Klick darauf, während du <kbd>⌘</kbd> weiter hältst:

| Was du anklickst | Was passiert |
|---|---|
| Ein Weblink (http oder https) | Er öffnet sich im Hintergrund in deinem Browser, du bleibst also im Terminal. |
| Ein Bild oder ein PDF | Es öffnet sich in Vorschau. |
| Ein Ordner | Er öffnet sich im Finder (das kannst du ändern, siehe [Ordner](#ordner)). |
| Jede andere Datei | Sie öffnet sich in der [Vorschaukarte](/docs/preview-card/), im Terminal. |
| Eine App, ein Programm oder ein Projektpaket wie `.xcodeproj` | Es wird nur im Finder gezeigt, nie ausgeführt. |
| Ein Link anderer Art | Zembil fragt zuerst: „Diesen Link öffnen?“, mit der Adresse und der App, die ihn öffnen würde. |

Auch ein Weblink fragt zuerst, wenn seine Adresse dich täuschen könnte: Er enthält einen Benutzernamen oder ein Passwort, sein Name nutzt ähnlich aussehende Buchstaben, oder der sichtbare Text nennt eine andere Website als die, die er öffnet.

Links, die Code ausführen können, etwa `javascript:` oder `smb:`, öffnen sich nie: Der Chip sagt „nicht geöffnet: Diese Art Link kann Code ausführen“.

Zembil findet Pfade in vielen Formen: mit Zeilennummer (`src/app.ts:12:3`), in Anführungszeichen oder Markdown, über zwei Zeilen umbrochen, `file://`-Adressen und die Pfade `a/` und `b/` eines git diff. Relative Pfade sucht es ab dem Ordner, in dem deine Shell ist, und ab dem Ordner des Programms, das darin läuft.

## Eine Datei im Editor öffnen

Halte <kbd>⌘</kbd> über eine Datei und drück <kbd>O</kbd> (<kbd>⌘</kbd><kbd>O</kbd>). Die Datei öffnet sich in deinem Editor an der Zeile, die das Terminal genannt hat.

Zembil kennt Visual Studio Code, Cursor, Zed, Sublime Text, Nova, BBEdit, Xcode und TextEdit. Es nimmt den, den du unter **Editor für ⌘O** in Einstellungen → **Smarte Links** gewählt hast; ist der nicht installiert, den ersten aus dieser Liste, der es ist. TextEdit öffnet die Datei, ohne zur Zeile zu springen.

Auf einem Link geht <kbd>⌘</kbd><kbd>O</kbd> wie gewohnt an das Programm im Terminal.

## Das Menü: ⌘-Rechtsklick

Halte <kbd>⌘</kbd> und klick mit rechts auf einen markierten Pfad oder Link für sein Menü. Was es anbietet, hängt davon ab, worauf du geklickt hast:

- **Eine Datei**: **Übersicht** (die Vorschaukarte), **In Visual Studio Code bei Zeile 12 öffnen** (mit dem Namen deines Editors und der Zeile, wenn das Terminal eine genannt hat), **Im Finder anzeigen**, **Pfad kopieren**
- **Ein Ordner**: **Übersicht**, **Im Finder öffnen**, **Neuer Tab hier**, **Pfad kopieren**
- **Ein Bild oder ein PDF**: **In Vorschau öffnen**, **Im Finder anzeigen**, **Pfad kopieren**
- **Eine App**: **Im Finder anzeigen**, **Pfad kopieren**
- **Ein Link**: **Im Browser öffnen**, **Link kopieren**

Hast du Text ausgewählt, steht **Kopieren** ganz oben. Wähle mit den Pfeilen und <kbd>Return</kbd>, schließ mit <kbd>Esc</kbd>. Ein einfacher Rechtsklick ohne <kbd>⌘</kbd> zeigt weiterhin das übliche Menü des Terminals.

## Alles auf dem Bildschirm: ⌘Y

<kbd>⌘</kbd><kbd>Y</kbd> listet am rechten Rand des Terminals unter **Auf dem Bildschirm** jede Datei, jeden Ordner und jeden Link auf dem Bildschirm. Dateien und Ordner, die in den letzten 10 Minuten geändert wurden, kommen zuerst unter **Gerade geändert**, dann **Andere**, dann **Links**.

- <kbd>↑</kbd> und <kbd>↓</kbd> bewegen dich durch die Liste.
- <kbd>Space</kbd> blendet neben der Liste eine Vorschau der gewählten Datei ein oder aus.
- <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> zeigt die gewählte Datei im Finder.
- <kbd>Return</kbd> tut das Naheliegende: Code- und Textdateien öffnen sich in deinem Editor, Bilder und PDFs in Vorschau, Links in deinem Browser, Ordner und andere Dateien werden im Finder gezeigt.
- <kbd>Esc</kbd> oder noch einmal <kbd>⌘</kbd><kbd>Y</kbd> schließt die Liste. Auch ein getippter Buchstabe schließt sie, und der Buchstabe geht an das Programm.

![Die Liste Auf dem Bildschirm am rechten Rand des Terminals mit den Dateien und Links, die auf dem Bildschirm gefunden wurden](/img/docs/de/smart-list.webp "Die ⌘Y-Liste")

## Über ssh und in anderen Programmen

Zembil prüft Pfade auf deinem Mac. Deshalb ist es vorsichtig, wo sie zu einem anderen Computer gehören könnten:

- **ssh, mosh, et, kubectl, docker, podman, orb und limactl**: Nur Weblinks werden markiert, und der Chip nennt das Programm, etwa „ssh · nur Links“. Pfade dort liegen auf dem anderen Rechner. Dasselbe gilt, wenn deine Shell meldet, dass ihr Ordner auf einem anderen Computer liegt.
- **tmux**: Nur vollständige Pfade (`/…` und `~/…`) werden markiert, weil Zembil nicht erkennen kann, in welchem Ordner ein tmux-Bereich ist.
- **Andere Programme im Vordergrund**, etwa vim oder psql: Pfade werden mit „lokal:“ im Chip markiert, als Erinnerung, dass sie auf diesem Mac gefunden wurden.

Ordner auf Netzlaufwerken werden nie geprüft, Pfade dort werden also nicht markiert. Eine langsame Festplatte hält das Terminal nie auf: Zembil gibt eine Prüfung auf, die zu lange dauert.

## Zeiger-Hinweise

Bleibt der Zeiger ohne <kbd>⌘</kbd> einen Moment auf einem Pfad oder Link, unterstreicht Zembil ihn gestrichelt. Die ersten Male zeigt es auch einen kleinen Tipp, etwa „⌘-Klick für eine Vorschau · ⌘O öffnet im Editor“ oder „⌘-Klick öffnet im Finder“. Nach den ersten fünf Tipps einer Art siehst du höchstens einen am Tag, und sobald du ⌘-Klick für diese Art genutzt hast, hört ihr Tipp auf. Sonst ändert sich nichts: Zeiger und Programm verhalten sich wie vorher.

Wie viel du siehst, wählst du in Einstellungen → **Smarte Links** → **Zeiger-Hinweise**:

- **Aus**: keine Hinweise.
- **Nur Linie**: die gestrichelte Linie, kein Tipp.
- **Linie und Tipp** (Standard).

## Ordner

Einstellungen → **Smarte Links** → **⌘-Klick auf Ordner** bestimmt, was ein ⌘-Klick auf einen Ordner tut:

- **Öffnet im Finder** (Standard): Der Ordner öffnet sich in einem Finder-Fenster. Um den Ordner stattdessen in der Vorschaukarte zu sehen, <kbd>⌥</kbd><kbd>⌘</kbd>-klick darauf.
- **Zeigt Vorschaukarte**: Der Inhalt des Ordners erscheint in der [Vorschaukarte](/docs/preview-card/), im Terminal.

Ein symbolischer Link auf einen Ordner, etwa `/tmp`, zählt als Ordner.

![Der Bereich Smarte Links in den Einstellungen mit eingeschalteten Intelligenten Pfaden und Links, Zeiger-Hinweisen, ⌘-Klick auf Ordner und dem Editor für ⌘O](/img/docs/de/settings-smart-links.webp "Einstellungen → Smarte Links")

## Ausschalten

Schalte **Intelligente Pfade und Links** in Einstellungen → **Smarte Links** aus. Das Terminal verhält sich dann genau wie ohne diese Funktion: <kbd>⌘</kbd> markiert nichts, <kbd>⌘</kbd><kbd>O</kbd> und <kbd>⌘</kbd><kbd>Y</kbd> gehen an das Programm, und es erscheinen keine Hinweise.
