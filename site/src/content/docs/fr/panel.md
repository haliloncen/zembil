---
title: Le panneau
description: Où le panneau descend, quelle est sa taille et comment le redimensionner.
section: terminal
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2.md (panel); preview/Sources/PanelKit; preview/Sources/SettingsKit (Panel section).
Pictures: settings-panel (how to make them: site/PICTURES.md).
-->

Le panneau est la fenêtre de Zembil : une feuille de verre qui descend du haut de l’écran avec vos onglets. Il flotte au-dessus de vos autres fenêtres, sur chaque Space, y compris au-dessus des apps en plein écran.

## Afficher et masquer

- Appuyez sur <kbd>F1</kbd> dans n’importe quelle app. Appuyez de nouveau pour masquer le panneau. Pour utiliser une autre touche, voir [La touche globale](/docs/global-key/).
- Ou cliquez sur l’icône de Zembil dans la barre des menus, puis sur **Afficher Zembil** (**Masquer Zembil** quand le panneau est descendu). Un clic droit sur l’icône ouvre le menu classique, avec **Afficher le panneau** et **Masquer le panneau**.

Le panneau reste descendu jusqu’à ce que vous le masquiez. Cliquer sur une autre app ne le masque pas, et un clic à côté du panneau va à la fenêtre en dessous.

Afficher le panneau ne fait pas de Zembil l’app active. Le panneau prend le clavier, mais l’app dans laquelle vous travailliez reste au premier plan et garde sa barre des menus.

Si vous fermez le dernier onglet, le panneau disparaît avec lui. Un nouvel onglet vous attend la prochaine fois qu’il descend.

## Quel écran

Le panneau descend sur l’écran où se trouve le pointeur. Pour le déplacer sur un autre écran, masquez-le, placez le pointeur sur cet écran et appuyez de nouveau sur <kbd>F1</kbd>.

Les tailles sont conservées en proportion de l’écran : le même réglage convient à l’écran d’un portable comme à un grand moniteur.

## Haut, Centre ou Plein

Le panneau a trois positions. Chacune garde sa propre taille et son emplacement.

| Position | Où il se place | Taille au départ |
|---|---|---|
| **Haut** | Suspendu sous la barre des menus | Toute la largeur, environ deux tiers de la hauteur |
| **Centre** | Au milieu de l’écran | 72 % de la largeur, 70 % de la hauteur |
| **Plein** | Remplit l’écran sous la barre des menus | Tout l’écran |

Pour changer, cliquez sur le bouton de position dans la barre du haut du panneau (son info-bulle indique **Position et taille**). Trois petits écrans s’ouvrent : cliquez sur l’un d’eux, ou passez de l’un à l’autre avec <kbd>←</kbd> et <kbd>→</kbd>. <kbd>Return</kbd> ou <kbd>Esc</kbd> les ferme. Le panneau glisse vers sa nouvelle place.

Vous pouvez aussi choisir la position dans Réglages → **Panneau**.

## Redimensionner à la main

Placez le pointeur sur le bord gauche ou droit, le bord inférieur ou un coin inférieur. Une petite goutte de verre montre où vous pouvez saisir. Faites-la glisser.

- Le côté que vous faites glisser bouge, l’autre reste en place : le panneau peut donc se tenir à gauche ou à droite de l’écran. Au milieu de l’écran, il s’aimante légèrement, ce qui permet de le centrer facilement. Maintenez <kbd>⌥</kbd> pour déplacer les deux côtés à la fois. En **Centre**, le haut et le bas bougent toujours ensemble.
- La hauteur change par rangées de texte entières : aucune ligne n’est coupée en deux.
- Pendant que vous faites glisser, un indicateur montre combien de colonnes et de rangées tiennent.
- Le plus petit panneau fait 28 % de l’écran dans chaque direction, et jamais moins de 40 colonnes × 6 rangées. Le plus grand occupe tout l’écran sous la barre des menus, sans le Dock s’il est toujours visible.
- Faites glisser le bord inférieur de **Plein** et il devient **Haut**, à la même largeur.
- Double-cliquez sur le bord inférieur pour passer en **Plein**. Double-cliquez de nouveau pour revenir en **Haut**.

## Réglages → Panneau

Appuyez sur <kbd>⌘</kbd><kbd>,</kbd> et choisissez **Panneau**. Tout change aussitôt, sous vos yeux.

![La section Panneau des réglages : un écran en miniature avec le panneau dessus, le choix Haut, Centre ou Plein, les curseurs Largeur, Hauteur et Coins, les trois arrière-plans et le curseur Opacité](/img/docs/fr/settings-panel.webp "Réglages → Panneau")

- **Position et taille** est une miniature de votre écran avec le panneau dessus. À côté de la légende, vous voyez combien de colonnes et de rangées tiennent. Faites glisser les bords du panneau miniature pour le redimensionner, ou faites glisser le panneau vers le haut ou le bas pour passer entre **Haut**, **Centre** et **Plein**.
- **Position** bascule entre **Haut**, **Centre** et **Plein**.
- **Largeur** et **Hauteur** indiquent la taille en points sur cet écran. Elles sont légèrement attirées vers la demi-taille, la pleine taille et la taille de départ de la position.
- **Coins** règle l’arrondi des coins du panneau, de 14 à 34 pt (26 au départ).

> [!TIP]
> Double-cliquez sur un curseur pour le remettre à sa valeur de départ. Cliquez sur le nombre à côté pour saisir une valeur.

## Arrière-plan et opacité

**Arrière-plan** détermine ce qui se voit à travers le panneau :

- **Verre** : un verre transparent. Le bureau se voit au travers.
- **Flou** (par défaut) : le bureau se voit au travers, flouté.
- **Opaque** : la couleur propre du thème. Rien ne se voit au travers.

**Opacité** règle la part de l’arrière-plan du thème qui recouvre le verre ou le flou, de 50 % à 100 % (80 % au départ). Plus la valeur est basse, plus le bureau transparaît. Avec **Opaque**, il n’y a rien à régler : le curseur disparaît.

**Contraste du texte** indique la lisibilité du texte avec le bureau le plus défavorable derrière : du blanc derrière un thème sombre, du noir derrière un thème clair. En dessous de 7:1, un signe d’avertissement apparaît. Augmentez **Opacité** ou choisissez **Opaque** pour rendre le texte plus lisible.

Le thème, la police et la taille du texte sont dans Réglages → **Apparence** : voir [Thèmes et apparence](/docs/themes/).
