---
title: Deinstallieren
description: Entferne Zembil und, wenn du willst, alles, was es gespeichert hat.
section: help
order: 3
---

## Zembil beenden

Klick in der Menüleiste auf das Zembil-Symbol und wähle unten im Panel **Beenden**, oder drück <kbd>⌘</kbd><kbd>Q</kbd>, solange dieses Panel offen ist. Du kannst auch mit rechts oder mit Control auf das Symbol klicken und **Zembil beenden** wählen.

Zembil hat kein App-Menü, deshalb beendet <kbd>⌘</kbd><kbd>Q</kbd> im Terminal-Panel es nicht.

Laufen noch Befehle in deinen Tabs, fragt Zembil zuerst, weil das Beenden sie stoppt. Wähle **Trotzdem beenden** oder **Abbrechen**, damit sie fertig werden.

## Nicht mehr bei der Anmeldung öffnen

Hast du **Bei der Anmeldung öffnen** eingeschaltet, schalte es in Einstellungen → **Allgemein** aus, bevor du die App entfernst. Ist die App schon weg, öffne Systemeinstellungen → Allgemein → Anmeldeobjekte & Erweiterungen und entferne Zembil dort. **Anmeldeobjekte öffnen …** in den Einstellungen von Zembil öffnet dieselbe Stelle.

## Die App entfernen

Zieh Zembil aus dem Ordner „Programme“ in den Papierkorb.

Hast du es mit Homebrew installiert, führ stattdessen das aus:

```sh
brew uninstall --cask zembil
```

So oder so bleiben deine Einstellungen, der Index der Agentenübersicht, deine gesicherten Claude-Accounts und deine Tabs, mit dem Text, den sie beim letzten Beenden gezeigt haben, auf deinem Mac. Installierst du Zembil später wieder, übernimmt es sie. Sollen keine Tabs und kein Text zurückbleiben, schalte **Tabs beim Öffnen von Zembil wiederherstellen** in Einstellungen → **Allgemein** aus, bevor du Zembil zum letzten Mal beendest.

## Alles entfernen, was Zembil gespeichert hat

Homebrew kann auch die Daten von Zembil entfernen:

```sh
brew uninstall --cask --zap zembil
```

Das legt Folgendes in den Papierkorb:

| Wo | Was |
|---|---|
| `~/Library/Application Support/Zembil` | Der Index der Agentenübersicht, Namen, E-Mail-Adressen, Einstellungen und Verlauf deiner gesicherten Claude-Accounts (keine Anmeldungen) und deine Tabs mit dem Text, den sie beim letzten Beenden gezeigt haben |
| `~/Library/Preferences/<bundle id>.plist` | Deine Einstellungen |
| `~/Library/Caches/<bundle id>` und `~/Library/HTTPStorages/<bundle id>` | Geladene Updates und was die Update-Suche aufbewahrt |
| `~/Library/Logs/Zembil` | Ein kleines Protokoll deiner Klicks auf die Menüleistensymbole von Zembil (höchstens zwei Dateien zu 64 KB), das bei Fehlerberichten hilft |

`<bundle id>` ist die Kennung von Zembil. Dieser Befehl zeigt sie (hast du Zembil schon in den Papierkorb gelegt, schreib `~/.Trash/Zembil.app` statt `/Applications/Zembil.app`):

```sh
plutil -extract CFBundleIdentifier raw /Applications/Zembil.app/Contents/Info.plist
```

Hast du Homebrew nicht genutzt, leg dieselben Ordner und Dateien selbst in den Papierkorb. Wähle im Finder **Gehe zu › Gehe zum Ordner …** und tipp den Pfad ein.

`--zap` lässt **deine gesicherten Claude-Anmeldungen** aus. Sie liegen in deinem Anmeldeschlüsselbund, nicht in einer Datei. Willst du sie loswerden, entferne sie von Hand: siehe unten.

## Gesicherte Claude-Anmeldungen entfernen

Nutzt du die [Claude-Accounts](/docs/claude-accounts/), bewahrt Zembil eine Kopie der Anmeldung jedes gesicherten Accounts in deinem Schlüsselbund auf, dazu eine Kopie jeder gefundenen Anmeldung, die zu keinem gesicherten Account gehörte, damit es nie eine verliert.

- **Solange Zembil noch installiert ist:** Klick in Einstellungen → **Claude-Accounts** mit rechts auf die Karte des Accounts, wähle **Account entfernen** und dann **Entfernen**. Seine Kopie im Schlüsselbund wird mit entfernt.
- **Danach:** Öffne die Schlüsselbundverwaltung (über Spotlight), such nach `works.halil.zembil.accounts` und lösch die gefundenen Objekte. Das entfernt auch die Kopien von Anmeldungen, die zu keinem gesicherten Account gehörten.

> [!NOTE]
> Das Entfernen von Zembil meldet dich nicht von Claude Code ab. Claude Code bleibt mit dem Account angemeldet, den es zuletzt genutzt hat.
