---
title: Datenschutz
description: Was Zembil liest, was es speichert und was deinen Mac verlässt.
section: help
order: 1
---

Zembil ist ein Terminal und sieht deshalb, was du tippst und was deine Befehle ausgeben. Das bleibt auf deinem Mac. Diese Seite listet alles auf, was Zembil liest, speichert und sendet.

## Kein Tracking

Zembil hat keine Analyse, keine Telemetrie, keine Absturzberichte, die hochgeladen werden, keine Werbung und keine Registrierung. Es zählt nicht, wie du es nutzt, und schickt nirgendwohin, was in deinem Terminal passiert.

## Keine besonderen Berechtigungen

Zembil fragt nicht nach Zugriff auf „Bedienungshilfen“, „Eingabeüberwachung“ oder „Bildschirmaufnahme“. Die [globale Taste](/docs/global-key/) funktioniert ohne sie.

Befehle, die du in Zembil ausführst, laufen als Teil von Zembil. Will ein Befehl auf deinen Schreibtisch, deine Dokumente oder Downloads zugreifen, auf ein Netzwerk- oder Wechsellaufwerk, dein lokales Netzwerk, die Kamera, das Mikrofon oder eine andere App, fragt macOS deshalb im Namen von Zembil, etwa „Ein Befehl, den du im Terminal ausgeführt hast, möchte auf deinen Ordner „Schreibtisch“ zugreifen.“ Was du dort erlaubst, gilt für die Befehle, die du in Zembil ausführst.

## Was über das Netzwerk geht

Nur drei Dinge, und die letzten beiden nur, wenn du es willst.

**Updates.** Einmal am Tag fragt Zembil `zembil.halil.works`, ob es eine neuere Version gibt. Die Anfrage sagt dem Server, welche Version von Zembil du hast; das optionale Systemprofil, das der Updater (Sparkle) senden kann, ist aus. Eine neue Version wird aus den Releases von Zembil auf GitHub geladen, und Zembil prüft ihre Signatur, bevor es sie entpackt. Du kannst Updates auch selbst installieren: siehe [Updates](/docs/updates/).

**Claude-Accounts**, nur solange du sie in Einstellungen → **Claude-Accounts** eingeschaltet hast. Zembil fragt dann Anthropic, mit der eigenen Anmeldung jedes gesicherten Accounts:

- `api.anthropic.com` nach den Nutzungslimits und dem Plan jedes Accounts,
- `platform.claude.com`, um die Anmeldung eines gesicherten, gerade nicht genutzten Accounts zu erneuern, wenn seine Nutzung gemessen wird oder du zu ihm wechselst.

Zembil erneuert nie die Anmeldung, die Claude Code gerade nutzt; das macht Claude Code selbst. Sind die Claude-Accounts aus, liest Zembil keine Anmeldung und sendet nichts an Anthropic. Siehe [Claude-Accounts](/docs/claude-accounts/).

**Webseiten in der Vorschaukarte**, erst nachdem du auf **Laden** geklickt hast. Eine HTML-Datei, die du in der [Vorschaukarte](/docs/preview-card/) öffnest, kommt von selbst nicht ins Internet. Verweist sie auf das Internet, sagt die Karte das, und mit **Laden** darf nur diese eine Seite holen, was sie anfordert, bis du die Karte schließt.

Alles andere, was du in Zembil siehst, etwa die Notch, die Agentenübersicht und der Rest der Vorschaukarte, entsteht auf deinem Mac.

## Was Zembil auf deinem Mac liest

- **Was im Terminal läuft**, um es anzuzeigen und zu wissen, was ein Tab tut: den Text, den laufenden Befehl, seinen Ordner und wann er endet. Zembil startet zsh mit einer kleinen eigenen Integration, die das meldet; deine eigenen zsh-Dateien werden wie gewohnt gelesen und nicht verändert. Nichts davon wird auf die Festplatte geschrieben oder protokolliert.
- **Die Sitzungsdateien der Agenten**, für die [Agentenübersicht](/docs/agents-dashboard/), und nur, solange die Übersicht auf dem Bildschirm ist: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`) und Cursor Agent (`~/.cursor/chats`). Zembil nimmt daraus nur Zahlen: Tokens, Zeiten, Modellnamen, Sitzungs-IDs und Projektordner. Den Text deiner Unterhaltungen überspringt es: Er wird nie dekodiert, gespeichert oder angezeigt.
- **Die Liste der laufenden Prozesse**, um zu zeigen, welche Agent-Sitzungen gerade laufen und was die Befehle eines Tabs verbrauchen (CPU, Speicher).
- **Dateien und Ordner, die im Terminal erscheinen**, wenn du auf sie zeigst: ob es sie gibt und welcher Art sie sind, und für die <kbd>⌘</kbd><kbd>Y</kbd>-Liste, wann sie zuletzt geändert wurden. Den Inhalt einer Datei liest es nur, wenn du sie in der [Vorschaukarte](/docs/preview-card/) öffnest. Siehe [Intelligente Pfade und Links](/docs/smart-paths/).
- **Mit eingeschalteten Claude-Accounts**: die Anmeldung von Claude Code in deinem Schlüsselbund (oder in `~/.claude/.credentials.json`, falls Claude Code sie dort aufbewahrt) und den Account, mit dem es angemeldet ist, in `~/.claude.json`, um Accounts zu sichern und beim Wechseln zu ändern.

## Was Zembil speichert

| Was | Wo |
|---|---|
| Deine Einstellungen | `~/Library/Preferences/works.halil.zembil.plist` |
| Der Index der Agentenübersicht: wie weit jede Agent-Datei gelesen wurde und ihre Zahlen, nie Text | `~/Library/Application Support/Zembil/agents-index.plist` |
| Mit eingeschalteten Claude-Accounts: Namen, E-Mail-Adressen, Pläne, Messwerte der Nutzung und die Reihenfolge der Accounts, nie eine Anmeldung | `~/Library/Application Support/Zembil/accounts.json` |
| Mit eingeschalteten Claude-Accounts: der Verlauf der Accounts (Wechsel mit Uhrzeit, Grund und Prozenten), nie eine Anmeldung | `~/Library/Application Support/Zembil/accounts-history.json` |
| Mit eingeschalteten Claude-Accounts: die Anmeldungen deiner gesicherten Accounts | Dein Anmeldeschlüsselbund, ein Objekt pro Account unter `works.halil.zembil.accounts` |
| Klicks auf die Menüleistensymbole, um Probleme mit der Menüleiste zu finden: Zeiten, Stellen auf dem Bildschirm und was Zembil entschieden hat, nie ein Tabtitel, Pfad, Account oder getippter Text | `~/Library/Logs/Zembil/menubar.log`, höchstens 64 KB und eine ältere Datei |
| Geladene Updates, bis sie installiert sind | `~/Library/Caches/works.halil.zembil` |
| Eine leere Datei, die verhindert, dass eine zweite Kopie von Zembil startet | `~/Library/Application Support/Zembil/running.lock` |

macOS legt für die Update-Suche eventuell auch einen kleinen Web-Cache in `~/Library/HTTPStorages/works.halil.zembil` an. Zembil schreibt ein paar Zeilen über sich selbst in das Systemprotokoll von macOS, etwa wann es startet und welche globale Taste es belegt hat, nie, was in einer Shell passiert.

Wie du alles entfernst, steht unter [Deinstallieren](/docs/uninstall/).

## Diese Website

Diese Website hat keine Cookies, keine Tracker und keine Webfonts und lädt nichts von anderen Servern. Wo die Website ein Video zeigt, lädt der Player von YouTube erst von `youtube-nocookie.com`, wenn du auf Abspielen drückst.
