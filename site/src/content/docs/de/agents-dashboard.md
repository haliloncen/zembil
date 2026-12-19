---
title: Die Agentenübersicht
description: "Sieh, was deine Agenten getan haben: Sitzungen, Tokens, Modelle und Projekte, heute oder über die Zeit."
section: agents
order: 2
---

## Die Übersicht öffnen

Drück <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd> oder klick auf die Diagrammtaste rechts in der Tableiste. Im Menüleisten-Panel von Zembil ist es die Kachel **Agenten**, im klassischen Menü des Menüleistensymbols **Agenten anzeigen**; beide holen auch das Panel herunter.

Die Agentenübersicht öffnet sich als Bereich rechts in dem Tab, in dem du bist, wie eine Teilung. Zieh an der Trennlinie, um ihr mehr oder weniger Platz zu geben. Schließ sie mit derselben Taste oder Schaltfläche, mit dem Schließzeichen des Bereichs oder mit <kbd>⌘</kbd><kbd>W</kbd>, solange sie den Fokus hat.

Beim ersten Mal liest Zembil jede Sitzungsdatei, die es findet, und zeigt den Fortschritt („120 von 2.848 Dateien werden gelesen“). Danach liest es nur, was sich geändert hat, solange du die Übersicht siehst, und nichts, solange du sie nicht siehst.

## Tabs

Oben in der Agentenübersicht stehen ihre eigenen Tabs: **Übersicht**, dann einer für jeden Agenten, der in den letzten 30 Tagen eine Sitzung hatte oder gerade läuft. Zembil kennt Claude Code, Codex, OpenCode, Gemini CLI und Cursor. Ein kleiner Punkt auf dem Tab eines Agenten bedeutet, dass gerade eine seiner Sitzungen läuft.

Klick auf einen Tab oder nutze, solange die Übersicht den Fokus hat, <kbd>←</kbd> und <kbd>→</kbd> (<kbd>Home</kbd> und <kbd>End</kbd> für den ersten und den letzten). Die Agentenübersicht öffnet sich auf dem Tab, den du zuletzt gewählt hast.

## Übersicht

Der Tab **Übersicht** fasst alle Agenten zusammen.

![Der Tab Übersicht der Agentenübersicht: Summen für heute, 30 Tage und gesamt, darunter die Agenten nebeneinander](/img/docs/de/agents-summary.webp "Übersicht")

Oben stellt eine Tabelle **Heute**, **30 Tage** und **Gesamt** nebeneinander: **Tokens**, **Eingabe**, **Ausgabe**, **Cache gelesen**, **Cache geschrieben**, **Cache-Treffer**, **Sitzungen**, **Aktive Zeit** und die **Schätzung**, wenn es eine gibt.

Unter **Nach Agent** stapelt ein Diagramm die Tokens jedes Tages nach Agent, in den Farben der Agenten, und jeder Agent bekommt eine Zeile: seine Tokens und seinen Anteil an der Summe, seine Sitzungen, Tokens pro Sitzung, Cache-Treffer und seine Schätzung. Der Schalter neben dem Titel wählt, welchen Zeitraum die Zeilen vergleichen: **Heute**, **30 Tage** (damit beginnt er) oder **Gesamt**. Klick auf eine Zeile oder auf **Details ›**, um den Tab dieses Agenten zu öffnen.

Darunter folgen die gerade laufenden Sitzungen aller Agenten und die Schätzung.

## Ein Agent

Der Tab eines Agenten zeigt dieselben Zahlen nur für diesen Agenten.

![Der Tab Claude Code der Agentenübersicht: Tokens heute, Cache-Treffer, gerade aktive Sitzungen und die letzten 30 Tage](/img/docs/de/agents-claude.webp "Der Tab Claude Code")

- Drei Kacheln: **Tokens heute** (darunter die frische Eingabe und die Ausgabe), **Cache-Treffer** (darunter, was heute in den Cache geschrieben wurde) und **Gerade aktiv** (mit der Anzahl der Sitzungen heute).
- Dieselbe Tabelle mit **Heute**, **30 Tage** und **Gesamt**.
- **Letzte 30 Tage**: ein Balken pro Tag, der heutige mit **Heute** beschriftet, wo das Wort hinpasst. Darunter zeigt **Neu** auf eigener Skala nur die frische Eingabe und die Ausgabe, also die Tokens, die nicht aus dem Cache kamen. Sie sind ein kleiner Teil der Summe und wären im ersten Diagramm kaum zu sehen.
- **Laufende Sitzungen**: jede mit ihrem Ordner, wie lange sie schon läuft, ihrem Modell und ihren Tokens heute.
- **Modelle** und **Projekte**: Tokens pro Modell und pro Projektordner.
- **Längste Sitzungen**: die drei Sitzungen der letzten 30 Tage mit der meisten aktiven Zeit. Jede zeigt ihre aktive Zeit und wie lange sie von Anfang bis Ende gedauert hat.
- Die Schätzung.

Deine gesicherten Claude-Accounts stehen nicht in der Agentenübersicht: Ihre Karten sind in Einstellungen → **Claude-Accounts**. Siehe [Claude-Accounts](/docs/claude-accounts/).

Der Tab von Cursor ist kürzer. Cursor speichert keine Tokenzahlen in seinen Dateien. Sein Tab sagt das deshalb und zeigt seine Sitzungen, ihre aktive Zeit und die gerade laufenden, ohne Tokens und ohne Schätzung.

## Heute, 30 Tage und Gesamt

- **Heute** ist heute nach der Uhr deines Macs, ab Mitternacht.
- **30 Tage** sind heute und die 29 Tage davor, die Tage des Diagramms.
- **Gesamt** ist jede Sitzung in den Dateien, die Zembil gelesen hat, auch Dateien von Claude Code, die inzwischen weg sind (siehe unten).

Eine Sitzung zählt in einem Zeitraum, wenn sie darin eine Antwort hat. **Aktive Zeit** zählt für jede Sitzung die Stunden zusammen, in denen ihr Modell geantwortet hat, aber nie mehr als die Zeit von der ersten bis zur letzten Antwort der Sitzung. Zwei Agenten, die in derselben Stunde arbeiten, zählen als zwei Stunden.

## Wie Tokens gezählt werden

Jede Antwort eines Modells trägt vier Zahlen, und Zembil zählt sie zusammen:

| | Was es ist |
|---|---|
| **Eingabe** | Was frisch an das Modell geschickt wurde, nicht aus dem Cache |
| **Ausgabe** | Was das Modell geschrieben hat |
| **Cache geschrieben** | Eingabe, die das Modell in seinen Prompt-Cache gelegt hat |
| **Cache gelesen** | Eingabe, die das Modell aus dem Cache zurückgelesen hat, was viel weniger kostet |

**Tokens** ist die Summe der vier. **Cache-Treffer** ist der Anteil der gesamten Eingabe, der aus dem Cache kam.

Jede Antwort zählt einmal. Claude Code schreibt eine Antwort für jeden ihrer Teile (Text, ein Tool-Aufruf, noch ein Tool-Aufruf) einmal in seine Datei, jede Zeile mit denselben Zahlen; Zembil zählt die Antwort, nicht die Zeilen. Zeilen, die Claude Code in eine abgezweigte Sitzung kopiert, werden nicht noch einmal gezählt, und auch nicht die Summe, die ein Subagent an seinen Eltern-Agenten meldet, weil die eigene Datei des Subagenten gezählt wird. Subagenten und Workflow-Agenten haben eigene Dateien, und die werden gezählt.

Bei Codex, das den gecachten Teil in seiner Eingabe mitzählt, rechnet Zembil den gecachten Teil heraus. So bedeuten die vier Zahlen bei jedem Agenten dasselbe.

## Warum die Zahlen von den Statistiken von Claude Code abweichen

Der Tab „Stats“ von `/usage` in Claude Code und die Agentenübersicht von Zembil zählen unterschiedlich, ihre Summen stimmen also selten überein. Zembil liest die Sitzungsdateien auf deinem Mac und zählt jede Antwort einmal. Die Stats von Claude Code:

- **Zählen jede Antwort mehrmals.** Sie addieren jede Zeile, auf der eine Antwort geschrieben wurde, eine pro Teil. Wo das gemessen wurde, ergab das etwa das 2,3-Fache der echten Anzahl Antworten.
- **Lassen Workflow-Agenten weg.** Zembil zählt sie.
- **Behalten Tage, deren Dateien weg sind.** Claude Code löscht Sitzungsdateien nach 30 Tagen, sofern du seine Einstellung `cleanupPeriodDays` nicht änderst, und behält ihre Summen in seinen Stats. Zembil behält die Zahlen jeder Datei von Claude Code, die es gelesen hat, damit sein **Gesamt** nicht schrumpft, wenn die Dateien verschwinden. Dateien, die gelöscht wurden, bevor es sie je gelesen hat, kann es aber nicht zählen. Tage aus der Zeit vor der Installation von Zembil können also fehlen.

## Die Schätzung

Die Schätzung ist, was die Tokens zu den API-Listenpreisen der Modelle kosten würden, nach einer Preistabelle, deren Datum im Hinweis darunter steht („API-Listenpreise vom 3. Nov. 2026“). Cache-Schreibvorgänge kosten das 1,25-Fache des Eingabepreises, wenn sie 5 Minuten gehalten werden, und das 2-Fache, wenn sie eine Stunde gehalten werden.

Das ist nicht deine Rechnung. Abos wie Claude Pro oder Max werden anders abgerechnet, und Preise ändern sich. Die Tabelle enthält nur Claude-Modelle: Tokens anderer Modelle werden gezählt, und der Hinweis sagt, wie viele keinen bekannten Preis haben.

## Was Zembil liest

Zembil liest die eigenen Dateien der Agenten an ihren üblichen Orten, und sonst nichts:

| Agent | Dateien |
|---|---|
| Claude Code | `~/.claude/projects` |
| Codex | `~/.codex/sessions` |
| OpenCode | `~/.local/share/opencode` |
| Gemini CLI | `~/.gemini/tmp` |
| Cursor | `~/.cursor/chats` |

Zembil nimmt daraus nur Zahlen, Zeiten, Modellnamen, Sitzungs-IDs und Ordnernamen. Es speichert oder zeigt nie den Text deiner Nachrichten, und ein Projekt erscheint nur mit dem Namen seines Ordners. Sitzungen, die woanders liegen, etwa ein Claude Code-Profil in einem anderen Ordner (`CLAUDE_CONFIG_DIR`), werden nicht gezählt.

Zembil speichert seinen Index dieser Zahlen in `~/Library/Application Support/Zembil/agents-index.plist`, damit es nicht bei jedem Start alles neu lesen muss. Mehr unter [Datenschutz](/docs/privacy/).
