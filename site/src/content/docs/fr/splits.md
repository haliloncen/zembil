---
title: Volets et dispositions
description: Scindez un onglet en volets, passez de l’un à l’autre et choisissez une disposition toute prête.
section: terminal
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/split.md; preview/Sources/SplitKit; preview/Sources/SplitKit/SplitPreset.swift; preview/Sources/split-demo.
Pictures: split-layout (how to make them: site/PICTURES.md).
Checked against the code: AppController.handleShortcut (keys by position for ] [ =), AppController+Tabs (split/addPane in the
focused shell's folder, beep without room, closePane, mayClose 4 s, arrange, tab and pane drops, pane to the tab row),
AppController+Menu (Layout at the foot of the tab menu, ⌥⌘1-8 in order), ChromeView (split button, ⌥ turns it to Split Down),
SplitKitStrings (drop labels, preset names), split.md (20 × 4 minimum, 26 pt edge, magnet and ⌘, Esc puts back, double-click
divider, zoom map, handle and close mark, quiet bar).
-->

Un onglet peut contenir plusieurs terminaux côte à côte ou les uns au-dessus des autres. Chacun est un **volet**. Un nouveau volet démarre dans le dossier du volet où vous étiez.

![Un onglet scindé en trois volets : un à gauche, deux empilés à droite](/img/docs/split-layout.webp "Trois volets dans un onglet.")

## Scinder

- <kbd>⌘</kbd><kbd>D</kbd> scinde le volet où vous êtes vers la droite.
- <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> le scinde vers le bas.
- Le bouton de scission en haut à droite du panneau fait la même chose. Cliquez dessus pour scinder à droite ; maintenez <kbd>⌥</kbd> et il devient **Scinder en bas**.
- Faites glisser un onglet sur le terminal pour le joindre à l’onglet affiché, volets compris. Voir [Glisser-déposer](#glisser-déposer) plus bas.

Chaque volet garde au moins 20 colonnes et 4 rangées. Quand il n’y a pas de place pour un autre, Zembil émet un bip et rien ne change. Agrandissez le panneau, ou fermez d’abord un volet.

## Passer d’un volet à l’autre

| Touches | Effet |
|---|---|
| <kbd>⌘</kbd><kbd>]</kbd> | Volet suivant |
| <kbd>⌘</kbd><kbd>[</kbd> | Volet précédent |
| <kbd>⌥</kbd><kbd>⌘</kbd> et une flèche | Le volet de ce côté |

Vous pouvez aussi cliquer sur un volet. Le volet qui a le clavier affiche une barre discrète en haut au centre.

> [!NOTE]
> Les touches crochets fonctionnent selon leur place sur le clavier, pas selon le caractère qu’elles tapent. Sur un clavier turc Q, ce sont <kbd>Ü</kbd> et <kbd>Ğ</kbd> : <kbd>⌘</kbd><kbd>Ü</kbd> est donc le volet suivant. Réglages → **Raccourcis** affiche ces touches telles qu’elles sont sur votre clavier.

## Redimensionner les volets

- Faites glisser la ligne entre deux volets. Elle s’aimante légèrement au milieu et aux autres séparateurs alignés avec elle ; maintenez <kbd>⌘</kbd> pendant le glissement pour désactiver cet effet. Appuyez sur <kbd>Esc</kbd> pendant le glissement pour tout remettre en place.
- <kbd>⌃</kbd><kbd>⌘</kbd> et une flèche déplace le bord du volet où vous êtes.
- Double-cliquez sur un séparateur pour répartir équitablement sa rangée ou sa colonne.
- <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> donne la même place à tous les volets de l’onglet.

Quand un volet atteint sa taille minimale, il pousse le suivant, et ils reviennent quand vous faites glisser dans l’autre sens.

## Agrandir un volet

<kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> fait occuper tout l’onglet au volet où vous êtes. Appuyez de nouveau pour faire revenir les autres. Tant qu’un volet est agrandi, une petite carte de la disposition apparaît en haut à droite quand vous bougez le pointeur ; cliquez dessus pour revenir.

Vous pouvez aussi double-cliquer sur la poignée d’un volet (voir plus bas).

## La poignée et le repère de fermeture

Placez le pointeur en haut au centre d’un volet et une petite poignée apparaît, avec un repère de fermeture à sa gauche. Un onglet avec un seul volet n’a ni l’un ni l’autre.

- Cliquez sur le repère de fermeture pour fermer ce volet.
- Faites glisser la poignée pour déplacer le volet.
- Double-cliquez sur la poignée pour agrandir le volet.

<kbd>⌘</kbd><kbd>W</kbd> ferme le volet où vous êtes. Quand c’est le dernier volet, l’onglet se ferme avec lui. Si une commande y tourne encore, Zembil demande d’abord : appuyez de nouveau sur <kbd>⌘</kbd><kbd>W</kbd> (ou cliquez de nouveau sur le repère de fermeture) dans les secondes qui suivent pour fermer quand même.

## Glisser-déposer

Pendant que vous faites glisser, une plaque de verre montre où ira le volet ou l’onglet, et son étiquette dit ce qui va se passer.

**Faire glisser un onglet** sur le terminal :

- Sur une moitié d’un volet : **Scinder à gauche**, **Scinder à droite**, **Scinder en haut** ou **Scinder en bas**.
- Le long du bord extérieur de toute la disposition : **Scinder tout à gauche**, **Scinder tout à droite**, **Scinder tout en haut** ou **Scinder tout en bas**.

L’onglet que vous déposez rejoint l’onglet affiché avec ses propres volets. Quand vous saisissez l’onglet affiché, le panneau montre l’onglet que vous utilisiez avant lui, pour que vous puissiez le déposer dessus. Si vous faites glisser le seul onglet sur lui-même, il reste, et un nouveau shell s’ouvre là où vous l’avez déposé.

**Faire glisser un volet** par sa poignée :

- Sur la moitié d’un autre volet : **Déplacer à gauche**, **Déplacer à droite**, **Déplacer en haut** ou **Déplacer en bas**.
- Le long du bord extérieur : **Tout à gauche**, **Tout à droite**, **Tout en haut** ou **Tout en bas**.
- Au milieu d’un autre volet : **Échanger**.
- Sur la rangée d’onglets : le volet devient un onglet à part entière. Le dernier volet d’un onglet ne peut pas le quitter de cette façon.

Les déplacements qui ne changeraient rien, et les scissions sans place, ne sont pas proposés. Relâchez ailleurs et le volet ou l’onglet revient à sa place.

## Dispositions toutes prêtes

Huit dispositions donnent en une fois une forme fixe à l’onglet affiché :

| Touches | Disposition |
|---|---|
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>1</kbd> | 2 colonnes |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>2</kbd> | 3 colonnes |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>3</kbd> | 4 quarts |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>4</kbd> | 3 en haut, 3 en bas |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>5</kbd> | Moitié gauche, 2 à droite |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>6</kbd> | Moitié gauche, 3 à droite |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>7</kbd> | Moitié haute, 2 en bas |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>8</kbd> | Moitié haute, 3 en bas |

Vous pouvez aussi faire un clic droit sur un onglet : les images de **Disposition** se trouvent en bas de son menu. Pointez-en une pour voir son nom et ses touches. Les dispositions qui n’ont pas la place dans le panneau sont grisées, et leurs touches ne font qu’un bip.

Vos volets remplissent les places de la disposition dans l’ordre, et les places vides reçoivent de nouveaux shells. Si vous avez plus de volets que de places, la dernière place est partagée entre les autres. Une disposition n’est qu’un point de départ : ensuite, vous pouvez faire glisser, scinder et fermer comme d’habitude.

Pendant que vous faites glisser un onglet ou un volet, une étagère de **Dispositions** apparaît. Déposez sur l’une de ses places pour organiser l’onglet selon cette disposition, avec ce que vous avez fait glisser à cette place.

## Voir aussi

- [Onglets](/docs/tabs/)
- [Raccourcis clavier](/docs/shortcuts/)
- Le [tableau de bord des agents](/docs/agents-dashboard/) s’ouvre comme un volet à part, à côté de vos shells.
