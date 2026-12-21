---
title: Themes und Darstellung
description: Wähle eines von 40 Themes, eine Schrift und wie deine Tabs heißen.
section: look
order: 1
---

## Ein Theme wählen

Öffne die Einstellungen (<kbd>⌘</kbd><kbd>,</kbd>, das Zahnrad rechts in der Tableiste oder **Einstellungen** im Menüleisten-Panel von Zembil) und geh zu **Darstellung**. Jedes Theme ist ein kleines, lebendiges Terminal; klick auf eines, und alle Tabs übernehmen es sofort. Standard ist Wombat.

![Einstellungen → Darstellung: die Theme-Galerie, darunter die Schrift, ihre Größe, der Zeilenabstand und der Tabtitel](/img/docs/de/settings-appearance.webp "Einstellungen → Darstellung")

Die Galerie zeigt zuerst zwölf Themes: acht dunkle unter **Dunkel** und vier helle unter **Hell**. **Mehr Themes** zeigt alle 40, **Weniger Themes** geht zurück zu den zwölf. Hast du ein Theme weiter unten gewählt, behält es einen Platz unter den zwölf, damit du deine Wahl immer siehst.

| | Themes |
|---|---|
| Dunkel, die ersten acht | Wombat, Grafit, Nord, Gruvbox Dark, Tokyo Night, Catppuccin Mocha, Rosé Pine, Dracula |
| Dunkel, unter Mehr Themes | One Dark, Monokai Pro, GitHub Dark, Solarized Dark, Night Owl, Kanagawa, Everforest, Ayu Dark, Catppuccin Macchiato, Catppuccin Frappé, Rosé Pine Moon, Tokyo Night Storm, Monokai, Ayu Mirage, Material Ocean, SynthWave ’84, Cobalt2, Snazzy, Nightfox, Vesper |
| Hell, die ersten vier | Gün, Kâğıt, Gruvbox Light, Buz |
| Hell, unter Mehr Themes | Catppuccin Latte, GitHub Light, One Light, Solarized Light, Rosé Pine Dawn, Tokyo Night Day, Ayu Light, Everforest Light |

Grafit, Gün, Kâğıt und Buz sind Zembils eigene Themes; ihre Namen sind türkisch für Graphit, Tag, Papier und Eis. Die anderen behalten die Namen, die ihnen ihre Macher gegeben haben.

## Hell und dunkel

Das Theme bestimmt mehr als die Farben des Terminals. Mit einem hellen Theme wird das ganze Panel hell: die Tableiste, die Tab-Menüs, die Agentenübersicht und die Vorschaukarte. Die Akzentfarbe der Bedienelemente ist das eigene Blau des Themes, sie wechselt also auch mit dem Theme. Die Ausnahme ist das Menüleisten-Panel von Zembil: Es folgt wie die Menüleiste der hellen oder dunklen Darstellung von macOS. Ebenso das Einstellungsfenster: Es ist hell oder dunkel, wie macOS eingestellt ist, und nur die Akzentfarbe seiner Bedienelemente kommt vom Theme.

Programme schreiben Randbemerkungen oft in einer blassen Farbe, die manche Themes fast unsichtbar machen. Zembil hebt solche Farben gerade so weit an, dass du sie lesen kannst, und lässt den Rest des Themes, wie sein Macher es gezeichnet hat.

## Schrift

Unter **Text** ziehen die Schriften unter einer Glaslupe vorbei, jede in ihren eigenen Buchstaben geschrieben. Zieh sie, scroll, nutze die Pfeiltasten oder klick auf eine Karte; die Schrift, die in der Lupe zur Ruhe kommt, ist die, die du verwendest. Die Liste enthält die nichtproportionalen Schriften, die auf deinem Mac installiert sind. Zembil liest sie beim ersten Öffnen der Einstellungen ein. Eine später installierte Schrift erscheint also erst, nachdem du Zembil beendet und wieder geöffnet hast.

| Regler | Bereich | Standard |
|---|---|---|
| **Größe** | 11 bis 20 pt | 14 pt |
| **Zeilenabstand** | 1,1 bis 1,8 mal die Schriftgröße | 1,4 |

Zieh einen Regler oder klick auf seine Zahl und tipp einen Wert ein. Ein Doppelklick auf einen Regler setzt ihn auf den Standard zurück.

## Tabtitel

Unter **Tabtitel** wählst du, wie ein Tab heißt, wenn du ihm selbst keinen Namen gegeben hast. Das Beispiel rechts neben der Beschriftung zeigt die Wahl an einem Tab, in dem `claude` läuft.

| Wahl | Der Tab zeigt |
|---|---|
| **Automatisch** (Standard) | Worum es in der Sitzung eines Agenten geht, oder was sonst darin läuft, mit seinem eigenen Titel oder seinem Befehl; den Ordner, wenn nichts läuft |
| **Ordner** | Den Namen des Ordners |
| **Pfad** | Den Pfad des Ordners, von links gekürzt, wenn wenig Platz ist |
| **Programm** | Den Befehl und den Ordner, etwa `pnpm dev · web`; nur den Ordner, wenn nichts läuft |

Würden zwei Tabs denselben Titel bekommen, fügt Zembil einen Teil des Ordnerpfads hinzu, um sie zu unterscheiden. Ein Name, den du einem Tab selbst gibst, gewinnt immer: [Einen Tab umbenennen](/docs/tabs/#einen-tab-umbenennen).

## Hintergrund und Deckkraft

Wie viel von deinem Schreibtisch durch das Panel scheint, stellst du nicht unter **Darstellung** ein, sondern in Einstellungen → **Panel**: **Hintergrund** (**Glas**, **Unscharf** oder **Deckend**) und **Deckkraft**, darunter **Textkontrast**. Siehe [Hintergrund und Deckkraft](/docs/panel/#hintergrund-und-deckkraft).

Ein helles Theme vor einem dunklen Schreibtisch oder umgekehrt kann den Text schwer lesbar machen, wenn das Panel viel durchlässt. **Textkontrast** warnt dich dann.

> [!TIP]
> Schaltest du „Transparenz reduzieren“ in Systemeinstellungen → Bedienungshilfen → Anzeige ein, ist das Panel deckend, egal was du dort wählst.
