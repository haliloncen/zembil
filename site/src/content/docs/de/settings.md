---
title: Einstellungen
description: Öffne die Einstellungen, finde dich darin zurecht und nimm sie auf einen anderen Mac mit.
section: app
order: 2
---

Die Einstellungen von Zembil öffnen sich in einem eigenen Fenster, mit den Bereichen in einer Seitenleiste links. Es gibt keinen Sichern-Knopf: Jede Änderung wirkt sofort, und du siehst sie, während du sie machst.

## Die Einstellungen öffnen

- Drück <kbd>⌘</kbd><kbd>,</kbd>, während das Panel unten ist.
- Oder klick auf das Zahnrad in der oberen Leiste des Panels.
- Oder klick auf das Symbol von Zembil in der Menüleiste und wähle **Einstellungen**.

Das Einstellungsfenster steht für sich: Es holt das Panel nicht herunter, und das Panel verschwindet und kommt nach seinen eigenen Regeln, während das Fenster offen bleibt. Das Fenster öffnet sich auf dem Bildschirm, an dem du gerade arbeitest, mit dem zuletzt gewählten Bereich, und behält seine Größe. Zembil hat weiterhin kein Dock-Symbol; liegt das Fenster hinter anderen Apps, holen es das Zahnrad, <kbd>⌘</kbd><kbd>,</kbd> oder **Einstellungen** wieder nach vorn.

Schließ es mit dem roten Knopf, mit <kbd>⌘</kbd><kbd>W</kbd> oder <kbd>Esc</kbd>. Das Fenster ist hell oder dunkel, wie dein Mac eingestellt ist; die Akzentfarbe der Bedienelemente kommt aus deinem Terminal-Theme.

## Die Bereiche

Klick auf einen Bereich in der Seitenleiste, wechsle dort mit den Pfeiltasten oder drück <kbd>⌘</kbd><kbd>1</kbd> bis <kbd>⌘</kbd><kbd>9</kbd>:

| ⌘ | Bereich | Was drin ist | Mehr |
|---|---|---|---|
| ⌘1 | **Darstellung** | Theme, Schrift, Textgröße, Zeilenabstand, Tabtitel | [Themes und Darstellung](/docs/themes/) |
| ⌘2 | **Panel** | Position, Größe, Ecken, Hintergrund, Deckkraft | [Das Panel](/docs/panel/) |
| ⌘3 | **Kurzbefehle** | Die globale Taste und die Kurzbefehle der App | [Die globale Taste](/docs/global-key/), [Tastaturkurzbefehle](/docs/shortcuts/) |
| ⌘4 | **Notch** | Was die Insel zeigt, die Maskottchen | [Die Notch und die Maskottchen](/docs/notch/) |
| ⌘5 | **Töne** | Ein Ton für jedes Ereignis, die Lautstärke | [Töne](/docs/sounds/) |
| ⌘6 | **Smarte Links** | Intelligente Pfade und Links, Hinweise, ⌘-Klick auf einen Ordner, der Editor für ⌘O | [Intelligente Pfade und Links](/docs/smart-paths/) |
| ⌘7 | **Claude-Accounts** | Accountwechsel, die Account-Karten, das Menüleistenobjekt, automatischer Wechsel und seine Regeln | [Claude-Accounts](/docs/claude-accounts/) |
| ⌘8 | **Allgemein** | Sprache, Start bei der Anmeldung | Unten |
| ⌘9 | **Über** | Version, Updates und Danksagungen | [Updates](/docs/updates/) |

Unten in der Seitenleiste, aus jedem Bereich sichtbar: **Exportieren** und **Importieren** (siehe unten) sowie **Tour**, die die Tour neu startet.

> [!TIP]
> <kbd>Tab</kbd> springt zwischen den Bedienelementen. Auf einem Regler bewegen ihn die Pfeiltasten, ein Doppelklick setzt ihn auf seinen Anfangswert zurück, und ein Klick auf seine Zahl lässt dich einen Wert eintippen.

## Allgemein

![Der Bereich Allgemein im Einstellungsfenster mit Sprache und Bei der Anmeldung öffnen](/img/docs/de/settings-general.webp "Einstellungen → Allgemein")

- **Sprache**: **System** folgt der Sprache deines Macs, oder du wählst eine der 20 Sprachen von Zembil. Die neue Sprache erscheint, wenn Zembil das nächste Mal startet: Zembil startet nie von selbst neu, weil das Beenden die Befehle in deinen Tabs stoppen würde.
- **Bei der Anmeldung öffnen**: Zembil starten, wenn du dich an deinem Mac anmeldest. Siehe unten.

Die Update-Optionen stehen nicht hier, sondern unter **Über**: siehe [Updates](/docs/updates/).

## Bei der Anmeldung öffnen

Schalte **Bei der Anmeldung öffnen** ein, und Zembil startet, wenn du dich an deinem Mac anmeldest. Es startet leise: Nichts erscheint auf dem Bildschirm, sein Symbol wartet in der Menüleiste, und <kbd>F1</kbd> funktioniert wie gewohnt. Der Schalter ist aus, bis du ihn einschaltest.

Der Schalter zeigt, was macOS sagt, keine eigene Einstellung von Zembil. Entfernst du Zembil in den Systemeinstellungen aus den Anmeldeobjekten, geht der Schalter auch hier aus.

Manchmal will macOS, dass du ein Anmeldeobjekt erst erlaubst. Dann bleibt der Schalter an und sagt **Wartet auf deine Erlaubnis in den Systemeinstellungen.** Klick auf **Anmeldeobjekte öffnen …** und erlaube Zembil in der Liste, die aufgeht. Die Zeile verschwindet, sobald macOS die Erlaubnis meldet.

Lehnt macOS die Änderung ab, sagt eine Zeile mit Warnzeichen **Hinzufügen zu den Anmeldeobjekten fehlgeschlagen.** oder **Entfernen aus den Anmeldeobjekten fehlgeschlagen.** Versuch es noch einmal mit dem Schalter.

## Einstellungen auf einen anderen Mac mitnehmen

Alle deine Einstellungen passen in eine kleine Datei, die du auf einen anderen Mac mitnehmen oder als Sicherung behalten kannst.

**Exportieren:**

1. Klick unten in der Seitenleiste der Einstellungen auf **Exportieren**.
2. Wähle, wo die Datei gesichert wird. Zembil schlägt einen Namen mit dem heutigen Datum vor, etwa `Zembil-Einstellungen 2026-12-18.json`.

**Importieren:**

1. Klick auf dem anderen Mac auf **Importieren** und wähle die Datei. Oder zieh die Datei aus dem Finder auf die Einstellungen: Der Rand leuchtet auf, und unten steht **Einstellungsdatei hier ablegen**.
2. Das Lesen der Datei ändert noch nichts. Eine Karte zeigt, was die Datei ändern würde, etwa **Theme** Wombat → Nord, und alles, was auf diesem Mac nicht nutzbar ist.
3. Klick auf **Anwenden**, um die Einstellungen der Datei zu übernehmen, oder auf **Abbrechen**, um alles zu lassen, wie es ist. Auch das Schließen der Einstellungen bricht ab.

Nach **Anwenden** sagt die Karte, wie viele Einstellungen sich geändert haben, und **Widerrufen** bleibt 20 Sekunden lang da. **Widerrufen** setzt nur zurück, was die Datei geändert hat: Eine Einstellung, die du danach von Hand verstellt hast, bleibt, wo du sie hingesetzt hast.

Die Datei enthält deine Einstellungen und nichts über dich: keine Ordner, keine Tabnamen, keinen Namen deines Macs.

> [!NOTE]
> Fehlt auf dem anderen Mac etwas, das die Datei nennt, bleibt diese Einstellung, wie sie ist, und die Karte sagt das. Zum Beispiel eine Schrift, die dort nicht installiert ist, ein Ton, der nicht auf diesem Mac ist, oder eine globale Taste, die das System Zembil nicht gibt.

Zembil liest nur seine eigenen Einstellungsdateien. Es lehnt eine Datei ab, die keine ist („Dies ist keine Zembil-Einstellungsdatei.“), oder die größer als 1 MB ist. Eine Datei aus einer neueren Version von Zembil funktioniert auch: Die Einstellungen, die diese Version kennt, werden gelesen, der Rest wird übersprungen.

## Was nicht mitkommt

Manches gehört zu einem Mac und bleibt dort:

- **Sprache**
- **Bei der Anmeldung öffnen**
- Deine gesicherten Claude-Accounts und ihre Reihenfolge. Die Account-Einstellungen selbst, etwa die Regeln für den Auto-Wechsel, kommen mit.
- Die Update-Optionen unter **Über**
