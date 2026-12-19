---
title: Zembil installieren
description: Lade Zembil von GitHub oder mit Homebrew und öffne es zum ersten Mal.
section: start
order: 1
---

## Was du brauchst

Einen Mac mit Apple Chip und macOS 26 oder neuer. Zembil ist kostenlos und Open Source.

## Das Disk-Image laden

1. Lade `Zembil-<version>.dmg` von [GitHub Releases](https://github.com/haliloncen/zembil/releases/latest).
2. Öffne es und zieh Zembil in seinem Fenster auf den Ordner „Programme“.
3. Wirf das Disk-Image aus.

Zembil ist mit einer Developer ID signiert und von Apple notarisiert. Es öffnet sich also wie jede andere Mac-App. Beim ersten Öffnen fragt macOS eventuell, ob du eine aus dem Internet geladene App öffnen willst: Wähle **Öffnen**.

## Mit Homebrew installieren

```sh
brew install --cask haliloncen/tap/zembil
```

Homebrew lädt dasselbe Disk-Image von GitHub und legt Zembil in „Programme“ ab.

> [!NOTE]
> Zembil aktualisiert sich selbst. Deshalb lässt `brew upgrade` es in Ruhe, außer du hängst `--greedy` an. Siehe [Updates](/docs/updates/).

## Zembil öffnen

Öffne Zembil aus „Programme“ oder mit Spotlight. Beim ersten Mal fährt das Panel von oben über den Bildschirm und eine kurze Tour beginnt: [Erster Start und die Tour](/docs/first-launch/).

Ab dann blendest du das Panel mit <kbd>F1</kbd> ein und aus. Steuert die oberste Tastenreihe deiner Tastatur Helligkeit und Lautstärke, drück <kbd>fn</kbd><kbd>F1</kbd> oder wähle eine andere Taste: [Die globale Taste](/docs/global-key/).

Es läuft immer nur eine Kopie von Zembil. Öffnest du es noch einmal, während es läuft, fährt das Panel herunter.

## Wo Zembil zu finden ist

Zembil hat kein Dock-Symbol und kein Fenster im App-Umschalter. Es wohnt in der Menüleiste, wo ein Klick auf die Fledermaus das Menüleisten-Panel von Zembil öffnet, und in der Notch, die zeigt, was deine Tabs gerade tun. Siehe [Die Menüleiste](/docs/menu-bar/) und [Die Notch und die Maskottchen](/docs/notch/).

## Berechtigungen

Zembil fragt nach keiner besonderen Berechtigung. Die globale Taste funktioniert ohne Zugriff auf „Bedienungshilfen“ oder „Eingabeüberwachung“ und auch dann, wenn gerade ein Passwortfeld die Tastatur hat.

Will ein Befehl, den du in Zembil ausführst, auf deinen Schreibtisch, deine Dokumente oder Downloads zugreifen, auf ein Wechsel- oder Netzwerklaufwerk, dein lokales Netzwerk, das Mikrofon, die Kamera oder eine andere App steuern, fragt macOS dich und nennt dabei Zembil, weil der Befehl darin läuft. Die Frage lautet „Ein Befehl, den du im Terminal ausgeführt hast, möchte auf … zugreifen“. Wie in jedem Terminal gilt deine Antwort für alle Befehle, die du in Zembil ausführst.

## Bei der Anmeldung starten

Zembil startet nicht von selbst, wenn du dich anmeldest, solange du nicht **Bei der Anmeldung öffnen** in Einstellungen → **Allgemein** einschaltest. Siehe [Einstellungen](/docs/settings/).
