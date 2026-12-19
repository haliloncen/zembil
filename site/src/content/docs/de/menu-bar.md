---
title: Die Menüleiste
description: "Das Zembil-Symbol in der Menüleiste: sein Panel, sein Menü und das Accounts-Symbol."
section: app
order: 1
---

Zembil hat kein Dock-Symbol. Sein Zuhause ist die Fledermaus in der Menüleiste: Von dort erreichst du alles, auch wenn dir eine Taste nicht einfällt.

Das Symbol ist immer die Fledermaus. Wie es deinen Tabs geht (ein langer Befehl läuft, ein Agent wartet auf dich, ein Build schlägt fehl), zeigt die [Notch](/docs/notch/), auf einem Bildschirm ohne Notch die kleine Kapsel in der Mitte der Menüleiste.

## Das Zembil-Panel

Klick auf das Symbol, und ein Glaspanel hängt darunter. Von oben nach unten:

- **Die Kopfzeile**: Name und Version von Zembil und die Taste, die das Terminal ein- und ausblendet („**F1** blendet ein und aus“). Der Lautsprecher rechts schaltet die [Töne](/docs/sounds/) von Zembil stumm und wieder ein. Das Panel bleibt dabei offen.
- **Zembil einblenden** holt das Terminal herunter; ist es unten, heißt die Taste **Zembil ausblenden**.
- **Neuer Tab** öffnet einen neuen Tab und blendet Zembil ein. **Einstellungen** öffnet das Einstellungsfenster. **Agenten** öffnet die [Agentenübersicht](/docs/agents-dashboard/) auf dem Tab, den du zuletzt gewählt hast.
- **Tabs**: jeder offene Tab mit seinem Zustand rechts, etwa „läuft“, „wartet auf dich“, „fertig“ oder „fehlgeschlagen“. Der aktuelle Tab ist fett. Klick auf eine Zeile, um Zembil mit diesem Tab einzublenden. Hat ein Tab [geteilte Bereiche](/docs/splits/), die ebenfalls beschäftigt sind, bekommt jeder eine eigene, kleinere Zeile unter dem Tab. Bei mehr als 8 Zeilen scrollt die Liste.
- **Claude-Accounts**, solange diese Funktion eingeschaltet ist: der aktive Account mit seiner Nutzung, etwa „5 Std. 64 % · Woche 41 %“. Klick darauf, um das Accounts-Panel zu öffnen. Siehe [Claude-Accounts](/docs/claude-accounts/).
- **Ganz unten**: **Nach Updates suchen …**, **Über**, **Tour** (startet die Tour neu) und **Beenden**. **Über** öffnet den Bereich Über im Einstellungsfenster.

![Das Zembil-Panel unter dem Menüleistensymbol: Zembil einblenden, die Kacheln Neuer Tab, Einstellungen und Agenten, drei Tabs mit ihren Zuständen, die Nutzung eines Claude-Accounts und unten Nach Updates suchen …, Über, Tour und Beenden](/img/docs/de/menu-panel.webp "Klick auf das Zembil-Symbol.")

Manchmal sagt dir der obere Teil des Panels mehr:

- **Ein Problem mit der Taste**: Eine orange Warnung steht anstelle von „F1 blendet ein und aus“, etwa „F1 wird von einer anderen App genutzt“, mit **F2 verwenden** und **Kurzbefehl ändern …**. Siehe [Die globale Taste](/docs/global-key/#wenn-eine-andere-app-die-taste-schon-nutzt).
- **Ein wartendes Update** bekommt eine Zeile unter der Kopfzeile: „Zembil 1.0.1 ist bereit“ mit **Neu starten** oder, wenn die automatische Installation aus ist, „Zembil 1.0.1 ist verfügbar“ mit **Update ansehen**. Siehe [Updates](/docs/updates/).

Klick noch einmal auf das Symbol, klick irgendwo anders hin oder drück <kbd>Esc</kbd>, um das Panel zu schließen. Das Terminal-Panel bleibt, wo es war: Dieses Panel zu öffnen, holt es nie von selbst herunter.

## Tastatur im Panel

Das Panel nimmt die Tastatur, sobald es aufgeht. Du kannst es also ohne Maus bedienen:

| Tasten | Was sie tun |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Von Zeile zu Zeile gehen |
| <kbd>←</kbd> <kbd>→</kbd> | Entlang einer Zeile gehen, etwa über die drei Kacheln |
| <kbd>⇥</kbd> und <kbd>⇧</kbd><kbd>⇥</kbd> | Durch alle Elemente gehen |
| <kbd>Return</kbd> oder <kbd>Space</kbd> | Auswählen |
| <kbd>⌘</kbd><kbd>T</kbd> | Neuer Tab |
| <kbd>⌘</kbd><kbd>,</kbd> | Einstellungen |
| <kbd>⌘</kbd><kbd>Q</kbd> | Zembil beenden |
| <kbd>Esc</kbd> | Panel schließen |

Schließt sich das Panel, geht die Tastatur dorthin zurück, wo sie war. Eine Taste, die du zum Schließen hältst, etwa <kbd>Esc</kbd>, erreicht das Terminal dahinter nicht.

## Das klassische Menü

Klick mit rechts oder mit Control auf das Symbol für ein schlichtes Menü mit denselben Möglichkeiten:

- **Panel einblenden** oder **Panel ausblenden**, mit der Taste dahinter, etwa „Panel einblenden (F1)“
- **Einstellungen …**
- **Töne ausschalten** oder **Töne einschalten**
- **Agenten anzeigen** (<kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd>)
- **Zembil-Tour** und **Über Zembil**
- **Nach Updates suchen …**
- **Zembil beenden**

Oben stehen die Tabs mit Neuigkeiten, dieselben, die die Notch zeigt. Ein Problem mit der Taste oder ein wartendes Update bekommt eine eigene Zeile.

![Das klassische Menü des Zembil-Symbols: Panel einblenden (F1), Einstellungen …, Agenten anzeigen, Zembil-Tour, Über Zembil und Zembil beenden](/img/docs/de/menu-classic.webp "Rechtsklick auf das Zembil-Symbol.")

## Das Accounts-Symbol

Schaltest du die Claude-Accounts ein (Einstellungen → **Claude-Accounts** → **Accountwechsel**), erscheint ein zweites Symbol neben dem von Zembil. Es zeigt die Nutzung des Claude-Accounts, den Claude Code gerade verwendet, und ein Klick öffnet das Accounts-Panel. Um es auszublenden, schalte **In der Menüleiste zeigen** im selben Bereich aus; die Accounts-Zeile im Zembil-Panel öffnet das Accounts-Panel weiterhin. Alles darüber steht unter [Claude-Accounts](/docs/claude-accounts/).
