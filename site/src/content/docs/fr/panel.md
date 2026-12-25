---
title: Le panneau
description: Où le panneau descend, quelle est sa taille et comment le déplacer et le redimensionner.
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

Si vous préférez qu’il s’écarte quand vous continuez à travailler dans une autre app, ouvrez Réglages → **Panneau** et choisissez ce qu’il fait **Quand vous passez à une autre app** :

- **Laisser ouvert** (au départ) : le panneau reste où il est.
- **Laisser un bord visible** : le panneau glisse vers un côté de l’écran, et une fine bande du panneau y reste visible. Cliquez sur cette bande ou appuyez sur <kbd>F1</kbd>, et le panneau revient tel que vous l’avez laissé, prêt pour la saisie. Rien de ce que contient votre terminal ne peut se lire sur la bande. Au-dessus d’une app en plein écran, il ne reste aucune bande.
- **Masquer** : le panneau disparaît complètement, et <kbd>F1</kbd> le ramène tel que vous l’avez laissé.

Spotlight, les demandes de mot de passe et les fenêtres de Zembil ne font pas partir le panneau, et vous pouvez toujours y faire glisser un fichier depuis une autre app. Quand vous masquez le panneau vous-même, il ne reste aucune bande.

Afficher le panneau ne fait pas de Zembil l’app active. Le panneau prend le clavier, mais l’app dans laquelle vous travailliez reste au premier plan et garde sa barre des menus.

Si vous fermez le dernier onglet, le panneau disparaît avec lui. Un nouvel onglet vous attend la prochaine fois qu’il descend.

## Quel écran

Le panneau descend sur l’écran où se trouve le pointeur. Pour le déplacer sur un autre écran, masquez-le, placez le pointeur sur cet écran et appuyez de nouveau sur <kbd>F1</kbd>.

Les tailles sont conservées en proportion de l’écran : le même réglage convient à l’écran d’un portable comme à un grand moniteur.

## Haut, Centre ou Plein

Le panneau a trois positions. Chacune garde sa propre taille.

| Position | Où il se place | Taille au départ |
|---|---|---|
| **Haut** | Suspendu sous la barre des menus | Toute la largeur, environ deux tiers de la hauteur |
| **Centre** | Au milieu de l’écran | 72 % de la largeur, 70 % de la hauteur |
| **Plein** | Remplit l’écran sous la barre des menus | Tout l’écran |

Pour changer, cliquez sur le bouton de position dans la barre du haut du panneau (son info-bulle indique **Position et taille**). Trois petits écrans s’ouvrent : cliquez sur l’un d’eux, ou passez de l’un à l’autre avec <kbd>←</kbd> et <kbd>→</kbd>. <kbd>Return</kbd> ou <kbd>Esc</kbd> les ferme. Le panneau glisse vers sa nouvelle place.

Vous pouvez aussi choisir la position dans Réglages → **Panneau**.

## Déplacer et redimensionner à la main

Le panneau peut se placer n’importe où sur l’écran, à n’importe quelle taille. Déplacez-le ou tirez sur un bord : il reste comme vous l’avez laissé, même si vous le masquez ou quittez Zembil. Pour revenir en arrière, choisissez **Haut**, **Centre** ou **Plein** : ces positions ramènent toujours le panneau à leur propre place et à leur propre taille, quoi que vous ayez fait à la main.

- **Déplacer** : faites glisser la partie vide de la barre du haut, à côté des onglets ou juste en dessous. Au milieu de l’écran, le panneau s’aimante, ce qui permet de le centrer facilement. Un panneau aussi large que l’écran ne se déplace que vers le haut et vers le bas, et en **Plein**, il n’a pas la place de bouger : commencez par diminuer sa taille.
- **Redimensionner** : faites glisser n’importe quel bord ou coin. Une petite goutte de verre montre où vous pouvez saisir. Le côté que vous faites glisser bouge, le côté opposé reste en place. Maintenez <kbd>⌥</kbd> pour déplacer les deux à la fois.
- La hauteur change par rangées de texte entières : aucune ligne n’est coupée en deux. Pendant que vous redimensionnez, un indicateur montre combien de colonnes et de rangées tiennent.
- Le plus petit panneau fait 28 % de l’écran dans chaque direction, et jamais moins de 40 colonnes × 6 rangées. Le plus grand occupe tout l’écran sous la barre des menus, sans le Dock s’il est toujours visible.
- Double-cliquez sur le bord supérieur ou inférieur pour passer en **Plein**. Double-cliquez de nouveau pour que le panneau redevienne comme avant.

## Réglages → Panneau

Appuyez sur <kbd>⌘</kbd><kbd>,</kbd> et choisissez **Panneau**. Tout change aussitôt, sous vos yeux.

![La section Panneau des réglages : un écran en miniature avec le panneau dessus, le choix Haut, Centre ou Plein, les curseurs Largeur, Hauteur et Coins, les trois arrière-plans et le curseur Opacité](/img/docs/fr/settings-panel.webp "Réglages → Panneau")

- **Position et taille** est une miniature de votre écran avec le panneau dessus. À côté de la légende, vous voyez combien de colonnes et de rangées tiennent. Faites glisser le panneau miniature pour déplacer le vrai, ou faites glisser ses bords et ses coins pour le redimensionner.
- **Position** place le panneau en **Haut**, **Centre** ou **Plein**. Aucune des trois n’est sélectionnée tant que le panneau se trouve là où vous l’avez mis à la main.
- **Largeur** et **Hauteur** indiquent la taille en points sur cet écran. Elles changent aussi la taille de la position sélectionnée. Elles sont légèrement attirées vers la demi-taille, la pleine taille et la taille de départ de la position.
- **Coins** règle l’arrondi des coins du panneau, de 14 à 34 pt (26 au départ).
- **Quand vous passez à une autre app** (**Laisser ouvert** au départ) : voir [Afficher et masquer](#afficher-et-masquer) plus haut.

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
