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
- `platform.claude.com`, um die Anmeldung eines gesicherten, gerade nicht genutzten Accounts zu erneuern, wenn seine Nutzung gemessen wird oder bevor Zembil zu ihm wechselt.

Zembil erneuert nie die Anmeldung, die Claude Code gerade nutzt; das macht Claude Code selbst. Sind die Claude-Accounts aus, liest Zembil keine Anmeldung und sendet nichts an Anthropic. Siehe [Claude-Accounts](/docs/claude-accounts/).

**Webseiten und Markdown-Dateien in der Vorschaukarte**, erst nachdem du auf **Laden** geklickt hast. Eine HTML- oder Markdown-Datei, die du in der [Vorschaukarte](/docs/preview-card/) öffnest, kommt von selbst nicht ins Internet. Verweist sie auf das Internet, sagt die Karte das, und mit **Laden** darf nur diese eine Seite holen, was sie anfordert, bis du die Karte schließt; eine Markdown-Datei holt nur ihre Bilder.

Alles andere, was du in Zembil siehst, etwa die Notch, die Agentenübersicht und der Rest der Vorschaukarte, entsteht auf deinem Mac.

## Was Zembil auf deinem Mac liest

- **Was im Terminal läuft**, um es anzuzeigen und zu wissen, was ein Tab tut: den Text, den laufenden Befehl, seinen Ordner und wann er endet. Zembil startet zsh mit einer kleinen eigenen Integration, die das meldet; deine eigenen zsh-Dateien werden wie gewohnt gelesen und nicht verändert. Nichts davon wird protokolliert. Auf die Festplatte kommt es nur, um deine Tabs beim nächsten Mal wiederherzustellen: siehe „Deine Tabs und was sie gezeigt haben“ weiter unten.
- **Die Sitzungsdateien der Agenten**, für die [Agentenübersicht](/docs/agents-dashboard/), und nur, solange die Übersicht auf dem Bildschirm ist: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`) und Cursor Agent (`~/.cursor/chats`). Zembil nimmt daraus nur Zahlen: Tokens, Zeiten, Modellnamen, Sitzungs-IDs und Projektordner. Den Text deiner Unterhaltungen überspringt es: Er wird nie dekodiert, gespeichert oder angezeigt.
- **Die Liste der laufenden Prozesse**, um zu zeigen, welche Agent-Sitzungen gerade laufen und was die Befehle eines Tabs verbrauchen (CPU, Speicher).
- **Dateien und Ordner, die im Terminal erscheinen**, wenn du auf sie zeigst: ob es sie gibt und welcher Art sie sind, und für die <kbd>⌘</kbd><kbd>Y</kbd>-Liste, wann sie zuletzt geändert wurden, und höchstens ihre ersten 8 KB, um Text von anderen Dateien zu unterscheiden. Den Rest einer Datei liest es nur, wenn du sie in der [Vorschaukarte](/docs/preview-card/) öffnest, und bei einer Webseite oder Markdown-Datei auch das, was sie verwendet: Dateien im Ordner der Seite oder die Bilder, die der Text nennt. Siehe [Intelligente Pfade und Links](/docs/smart-paths/).
- **Mit eingeschalteten Claude-Accounts**: die Anmeldung von Claude Code in deinem Schlüsselbund (oder in `~/.claude/.credentials.json`, falls Claude Code sie dort aufbewahrt) und den Account, mit dem es angemeldet ist, in `~/.claude.json`, um Accounts zu sichern und sie bei einem Wechsel oder einer neuen Anmeldung zu ändern.

## Deine Zwischenablage

Was du selbst kopierst, durch Auswählen oder mit <kbd>⌘</kbd><kbd>C</kbd>, landet sofort in der Zwischenablage. Ein Programm im Terminal kann nur darum bitten, auch eines auf einem anderen Computer über ssh, wie es vim, tmux und Claude Code tun: Zembil zeigt dir den Text mit der Frage **Diesen Text kopieren?**, und nichts wird kopiert, bis du auf **Kopieren** klickst. Kein Programm kann deine Zwischenablage über Zembil lesen.

## Was Zembil speichert

| Was | Wo |
|---|---|
| Deine Einstellungen | `~/Library/Preferences/works.halil.zembil.plist` |
| Wenn **Tabs beim Öffnen von Zembil wiederherstellen** an ist (anfangs ist es an): deine Tabs und, vom Beenden bis zum nächsten Öffnen von Zembil, der Text, den sie gezeigt haben. Mehr dazu unten | `~/Library/Application Support/Zembil/Session` |
| Der Index der Agentenübersicht: wie weit jede Agent-Datei gelesen wurde und ihre Zahlen, nie Text | `~/Library/Application Support/Zembil/agents-index.plist` |
| Mit eingeschalteten Claude-Accounts: Namen, E-Mail-Adressen, die IDs von Anthropic für den Account und seine Organisation, der Name der Organisation, Pläne, Messwerte der Nutzung, das Ende jeder Anmeldung und die Reihenfolge der Accounts. Nach einer neuen Anmeldung auch ein kurzes, nicht umkehrbares Kennzeichen der Anmeldung, die Claude Code vorher hatte; daraus lässt sich keine Anmeldung herstellen. Eine Anmeldung steht nie darin | `~/Library/Application Support/Zembil/accounts.json` |
| Mit eingeschalteten Claude-Accounts: der Verlauf der Accounts (Wechsel mit Uhrzeit, Grund und Prozenten), nie eine Anmeldung | `~/Library/Application Support/Zembil/accounts-history.json` |
| Mit eingeschalteten Claude-Accounts: die Anmeldungen deiner gesicherten Accounts und Kopien gefundener Anmeldungen, die zu keinem gesicherten Account gehörten | Dein Anmeldeschlüsselbund, ein Objekt pro Anmeldung unter `works.halil.zembil.accounts` |
| Klicks auf die Menüleistensymbole, um Probleme mit der Menüleiste zu finden: Zeiten, Stellen auf dem Bildschirm und was Zembil entschieden hat, nie ein Tabtitel, Pfad, Account oder getippter Text | `~/Library/Logs/Zembil/menubar.log`, höchstens 64 KB und eine ältere Datei |
| Eine Kopie eines Bildes, das du aus einer anderen App, etwa einem Browser, ins Terminal ziehst, damit das Programm im Terminal es öffnen kann | `ghostty-paste` in deinem Ordner für temporäre Dateien; Kopien, die älter als ein Tag sind, verschwinden, wenn du das nächste Mal ein Bild hineinziehst |
| Geladene Updates, bis sie installiert sind | `~/Library/Caches/works.halil.zembil` |
| Eine leere Datei, die verhindert, dass eine zweite Kopie von Zembil startet | `~/Library/Application Support/Zembil/running.lock` |

macOS legt für die Update-Suche eventuell auch einen kleinen Web-Cache in `~/Library/HTTPStorages/works.halil.zembil` an. Zembil schreibt ein paar Zeilen über sich selbst in das Systemprotokoll von macOS, etwa wann es startet und welche globale Taste es belegt hat, nie, was in einer Shell passiert.

### Deine Tabs und was sie gezeigt haben

**Tabs beim Öffnen von Zembil wiederherstellen** in Einstellungen → **Allgemein** ist anfangs an. Solange es an ist, speichert Zembil in `~/Library/Application Support/Zembil/Session`:

- **Deine Tabs**: ihre Reihenfolge und Teilungen, den Ordner jedes Bereichs, die Namen, die du den Tabs gegeben hast, und in welchen Bereichen Claude Code lief. Zembil schreibt das kurz nach jeder Änderung und beim Beenden.
- **Was deine Bereiche gezeigt haben**: beim Beenden von Zembil den Text jedes Bereichs, mit seinen Farben und allem, wohin du zurückscrollen konntest. Das sind höchstens die letzten 10.000 Zeilen (4 MB) eines Bereichs und insgesamt 32 MB. Der Bildschirm eines Programms, das den ganzen Bereich füllt, etwa vim, wird weggelassen.

Dieser Text kann alles enthalten, was deine Befehle ausgegeben haben, auch ein Passwort oder einen Schlüssel. Die Dateien sind nicht verschlüsselt, aber nur dein Benutzeraccount kann sie lesen, und der Ordner kommt nicht in Time Machine-Backups.

Öffnet sich Zembil das nächste Mal, zeigt es den Text wieder an und löscht diese Dateien. Die Liste der Tabs bleibt, solange der Schalter an ist.

Soll nichts davon gespeichert werden, schalte den Schalter aus: Zembil löscht die Tabs und den Text sofort. Derselbe Schalter steht auch in der Frage, die Zembil beim Beenden stellt, wenn noch Befehle laufen.

Wie du alles entfernst, was Zembil speichert, steht unter [Deinstallieren](/docs/uninstall/).

## Diese Website

Diese Website hat keine Cookies, keine Tracker und keine Webfonts und lädt nichts von anderen Servern. Wo die Website ein Video zeigt, lädt der Player von YouTube erst von `youtube-nocookie.com`, wenn du auf Abspielen drückst.
