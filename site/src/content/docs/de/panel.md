---
title: Das Panel
description: Wo das Panel herunterkommt, wie groß es ist und wie du seine Größe änderst.
section: terminal
order: 1
---

Das Panel ist das Fenster von Zembil: eine Glasscheibe, die oben aus dem Bildschirm fährt und deine Tabs enthält. Es schwebt über deinen anderen Fenstern, auf jedem Space, auch über Apps im Vollbildmodus.

## Ein- und ausblenden

- Drück <kbd>F1</kbd> in einer beliebigen App. Drück die Taste noch einmal, um das Panel auszublenden. Wie du eine andere Taste nutzt, steht unter [Die globale Taste](/docs/global-key/).
- Oder klick auf das Symbol von Zembil in der Menüleiste und dann auf **Zembil einblenden** (**Zembil ausblenden**, wenn das Panel unten ist). Ein Rechtsklick auf das Symbol öffnet das klassische Menü mit **Panel einblenden** und **Panel ausblenden**.

Das Panel bleibt unten, bis du es ausblendest. Ein Klick in eine andere App blendet es nicht aus, und ein Klick neben das Panel geht an das Fenster darunter.

Das Einblenden macht Zembil nicht zur aktiven App. Das Panel bekommt die Tastatur, aber die App, in der du gearbeitet hast, bleibt vorn und behält ihre Menüleiste.

Schließt du den letzten Tab, verschwindet das Panel mit ihm. Beim nächsten Herunterkommen wartet ein frischer Tab.

## Welcher Bildschirm

Das Panel kommt auf dem Bildschirm herunter, auf dem der Zeiger ist. Um es auf einen anderen Bildschirm zu holen, blende es aus, bewege den Zeiger dorthin und drück wieder <kbd>F1</kbd>.

Größen werden als Anteil des Bildschirms gespeichert. Dieselbe Einstellung passt also auf einen Laptop-Bildschirm und einen großen Monitor.

## Oben, Mitte oder Vollbild

Das Panel hat drei Positionen. Jede merkt sich ihre eigene Größe und ihren Platz.

| Position | Wo es sitzt | Anfangsgröße |
|---|---|---|
| **Oben** | Hängt unter der Menüleiste | Volle Breite, etwa zwei Drittel der Höhe |
| **Mitte** | In der Mitte des Bildschirms | 72 % der Breite, 70 % der Höhe |
| **Vollbild** | Füllt den Bildschirm unter der Menüleiste | Alles |

Zum Wechseln klickst du in der oberen Leiste des Panels auf die Positionstaste (ihr Tipp lautet **Position und Größe**). Drei kleine Bildschirme erscheinen: Klick auf einen oder wechsle mit <kbd>←</kbd> und <kbd>→</kbd> zwischen ihnen. <kbd>Return</kbd> oder <kbd>Esc</kbd> schließt sie. Das Panel gleitet an seinen neuen Platz.

Du kannst die Position auch in Einstellungen → **Panel** wählen.

## Größe von Hand ändern

Zeig auf den linken oder rechten Rand, den unteren Rand oder eine untere Ecke. Ein kleiner Glastropfen zeigt, wo du anfassen kannst. Zieh daran.

- Die Seite, die du ziehst, bewegt sich, die andere bleibt stehen. So kann das Panel links oder rechts am Bildschirm stehen. In der Mitte des Bildschirms rastet es ein und lässt sich so leicht zentrieren. Halt <kbd>⌥</kbd> gedrückt, um beide Seiten gleichzeitig zu bewegen. In **Mitte** bewegen sich oberer und unterer Rand immer gemeinsam.
- Die Höhe ändert sich in ganzen Textzeilen, damit keine Zeile halb abgeschnitten wird.
- Während du ziehst, zeigt eine Anzeige, wie viele Spalten und Zeilen hineinpassen.
- Das kleinste Panel ist in jeder Richtung 28 % des Bildschirms groß und hat nie weniger als 40 Spalten × 6 Zeilen. Das größte ist der ganze Bildschirm unter der Menüleiste, ohne das Dock, wenn es immer sichtbar ist.
- Ziehst du den unteren Rand von **Vollbild**, wird daraus **Oben** in derselben Breite.
- Ein Doppelklick auf den unteren Rand wechselt zu **Vollbild**. Ein weiterer Doppelklick bringt dich zurück zu **Oben**.

## Einstellungen → Panel

Drück <kbd>⌘</kbd><kbd>,</kbd> und wähle **Panel**. Alles ändert sich sofort, während du zusiehst.

![Der Bereich Panel in den Einstellungen: ein Miniaturbildschirm mit dem Panel darauf, die Auswahl Oben, Mitte und Vollbild, die Regler Breite, Höhe und Ecken, die drei Hintergründe und der Regler Deckkraft](/img/docs/de/settings-panel.webp "Einstellungen → Panel")

- **Position und Größe** ist eine Miniatur deines Bildschirms mit dem Panel darauf. Neben der Beschriftung siehst du, wie viele Spalten und Zeilen hineinpassen. Zieh an den Rändern des Miniatur-Panels, um seine Größe zu ändern, oder zieh das Panel nach oben oder unten, um zwischen **Oben**, **Mitte** und **Vollbild** zu wechseln.
- **Position** wechselt zwischen **Oben**, **Mitte** und **Vollbild**.
- **Breite** und **Höhe** zeigen die Größe in Punkt auf diesem Bildschirm. Sie rasten sanft bei halber Größe, voller Größe und der Anfangsgröße der Position ein.
- **Ecken** legt fest, wie rund die Ecken des Panels sind, von 14 bis 34 pt (anfangs 26).

> [!TIP]
> Ein Doppelklick auf einen Regler setzt ihn auf seinen Anfangswert zurück. Klick auf die Zahl daneben, um einen Wert einzutippen.

## Hintergrund und Deckkraft

**Hintergrund** bestimmt, was durch das Panel scheint:

- **Glas**: klares Glas. Der Schreibtisch scheint durch.
- **Unscharf** (Standard): Der Schreibtisch scheint unscharf durch.
- **Deckend**: die eigene Farbe des Themes. Nichts scheint durch.

**Deckkraft** legt fest, wie stark der Hintergrund des Themes das Glas oder die Unschärfe überdeckt, von 50 % bis 100 % (anfangs 80 %). Niedrigere Werte lassen mehr vom Schreibtisch durch. Bei **Deckend** gibt es nichts einzustellen, der Regler verschwindet also.

**Textkontrast** sagt dir, wie gut der Text vor dem schwierigsten Schreibtisch lesbar ist: Weiß hinter einem dunklen Theme, Schwarz hinter einem hellen. Unter 7:1 erscheint ein Warnzeichen. Erhöhe **Deckkraft** oder wähle **Deckend**, damit der Text besser lesbar wird.

Theme, Schrift und Textgröße findest du in Einstellungen → **Darstellung**: siehe [Themes und Darstellung](/docs/themes/).
