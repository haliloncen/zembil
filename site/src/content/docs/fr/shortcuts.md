---
title: Raccourcis clavier
description: Toutes les touches que connaît Zembil, au même endroit.
section: app
order: 4
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: preview/Sources/TerminalPreview/AppController.swift (handleShortcut); preview/Sources/TerminalPreview/AppController+Settings.swift; preview/Sources/SplitKit/SplitPreset.swift; docs/v2/smart.md; docs/v2/smartcard.md; docs/v2/zembilpanel.md; docs/v2/hotkey.md.
Checked against the code: handleShortcut (every panel key; digits, brackets and = by position; ⌘O and ⌘Y pass through to
SmartKit), once() (a held key does not repeat; with the settings open ⌘W only closes them), AppController+Tabs (close
rules, 4 s / 5 s second press, new tab after the current one), ChromeView.handleKey (what Esc closes, arrows in the tab
list and position menu), TabNameField (Return/Tab keep, Esc cancels), AppController+Menu (tab menu, close keys shown),
smart.md (⌘ gestures), smartcard.md (card and ⌘Y list keys), zembilpanel.md (menu bar panel keys), agents.md (dashboard
← → Home End), accounts.md (accounts panel keys). No main menu (accessory app): ⌘Q only in the menu bar panel.
-->

Les touches de Zembil fonctionnent quand le panneau est descendu et a le clavier. Les touches que Zembil n’utilise pas passent au terminal et au programme qui y tourne : les touches habituelles du terminal, comme <kbd>⌘</kbd><kbd>C</kbd> et <kbd>⌘</kbd><kbd>V</kbd> pour copier et coller, fonctionnent comme prévu.

Ouvrir, fermer, scinder et les dispositions ne se répètent pas quand vous maintenez les touches : <kbd>⌘</kbd><kbd>T</kbd> maintenu ouvre un onglet, pas dix.

## Partout

| Touches | Effet |
|---|---|
| <kbd>F1</kbd> | Afficher ou masquer Zembil, depuis n’importe quelle app. C’est la touche par défaut ; vous pouvez la changer dans Réglages → **Raccourcis** ([La touche globale](/docs/global-key/)). |

## Le panneau

| Touches | Effet |
|---|---|
| <kbd>⌘</kbd><kbd>,</kbd> | Ouvrir la fenêtre des réglages, ou la ramener au premier plan |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd> | Ouvrir le [tableau de bord des agents](/docs/agents-dashboard/) à côté de vos volets, ou le fermer |
| <kbd>Esc</kbd> | Fermer ce que Zembil a ouvert par-dessus : une carte de ressources épinglée, la liste des onglets ou le menu de position. Si rien de Zembil n’est ouvert, <kbd>Esc</kbd> va au terminal. |

## Onglets

| Touches | Effet |
|---|---|
| <kbd>⌘</kbd><kbd>T</kbd> | Nouvel onglet, juste après l’onglet actuel, dans le dossier du volet où vous êtes |
| <kbd>⌘</kbd><kbd>W</kbd> | Fermer le volet où vous êtes ; avec le dernier volet, l’onglet. Sur le tableau de bord des agents, fermer le tableau de bord |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Fermer les autres onglets |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | Fermer les onglets à droite |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Fermer les onglets à gauche |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Fermer tous les onglets |
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | Aller aux onglets 1 à 9 |
| <kbd>⌃</kbd><kbd>⇥</kbd> ou <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | Onglet suivant |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> ou <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | Onglet précédent |
| <kbd>↩</kbd> ou <kbd>⇥</kbd> | Pendant que vous renommez un onglet : garder le nom |
| <kbd>Esc</kbd> | Pendant que vous renommez un onglet : garder l’ancien nom |

Si une commande tourne encore dans ce que vous fermez, Zembil demande d’abord et ne ferme rien. Appuyez de nouveau sur les mêmes touches dans les secondes qui suivent pour fermer quand même. Quand vous fermez le dernier onglet, le panneau remonte et un nouvel onglet attend la prochaine fois.

Dans la fenêtre des réglages, <kbd>⌘</kbd><kbd>W</kbd> ou <kbd>Esc</kbd> ferme la fenêtre, et <kbd>⌘</kbd><kbd>1</kbd> à <kbd>⌘</kbd><kbd>9</kbd> choisissent une section.

## Volets

| Touches | Effet |
|---|---|
| <kbd>⌘</kbd><kbd>D</kbd> | Scinder à droite |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> | Scinder en bas |
| <kbd>⌘</kbd><kbd>]</kbd> | Volet suivant |
| <kbd>⌘</kbd><kbd>[</kbd> | Volet précédent |
| <kbd>⌥</kbd><kbd>⌘</kbd> et une flèche | Aller au volet de ce côté |
| <kbd>⌃</kbd><kbd>⌘</kbd> et une flèche | Déplacer le bord du volet où vous êtes |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> | Agrandir le volet à tout l’onglet, ou faire revenir les autres |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> | Donner la même place à tous les volets |
| <kbd>Esc</kbd> | Pendant que vous faites glisser un séparateur : tout remettre en place |

## Dispositions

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

Pour en savoir plus sur les volets et les dispositions : [Volets et dispositions](/docs/splits/).

## Chemins, liens et aperçu

Ces touches fonctionnent tant que **Chemins et liens intelligents** est activé dans Réglages → **Liens intelligents** (activé par défaut). Sans <kbd>⌘</kbd>, chaque clic et chaque touche vont au programme comme d’habitude. Pour en savoir plus : [Chemins et liens](/docs/smart-paths/) et [L’aperçu](/docs/preview-card/).

| Touches | Effet |
|---|---|
| Maintenir <kbd>⌘</kbd> | Repérer le chemin ou le lien sous le pointeur |
| <kbd>⌘</kbd> + clic | L’ouvrir : un lien web dans votre navigateur, une image ou un PDF dans Aperçu, un dossier dans le Finder, tout autre fichier dans l’aperçu |
| <kbd>⌘</kbd> + clic droit | Le menu de Zembil pour cet élément (Coup d’œil, Afficher dans le Finder, Copier le chemin, etc.) |
| <kbd>⌥</kbd><kbd>⌘</kbd> + clic | L’aperçu d’un dossier, quand ⌘ + clic ouvre les dossiers dans le Finder |
| <kbd>⌘</kbd><kbd>O</kbd> | Ouvrir le fichier sous le pointeur dans votre éditeur, à sa ligne |
| <kbd>⌘</kbd><kbd>Y</kbd> | Lister tous les chemins et liens à l’écran ; appuyez de nouveau pour fermer la liste |

Dans l’aperçu, une fois que vous avez cliqué dedans :

| Touches | Effet |
|---|---|
| <kbd>Space</kbd> ou <kbd>Esc</kbd> | Fermer l’aperçu (pour une vidéo ou un son, <kbd>Space</kbd> lance la lecture ou la met en pause) |
| <kbd>Space</kbd>, <kbd>←</kbd> <kbd>→</kbd>, <kbd>M</kbd> | Pour une vidéo ou un son : lecture et pause, reculer ou avancer de 5 secondes, couper le son |
| <kbd>↑</kbd> <kbd>↓</kbd>, <kbd>Page Up</kbd> <kbd>Page Down</kbd>, <kbd>Home</kbd> <kbd>End</kbd> | Faire défiler |
| <kbd>⌘</kbd><kbd>F</kbd> | Rechercher |
| <kbd>⌥</kbd><kbd>Z</kbd> | Activer ou désactiver le retour à la ligne |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Copier, tout sélectionner |
| <kbd>⌘</kbd><kbd>O</kbd> | Ouvrir le fichier dans votre éditeur |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Afficher le fichier dans le Finder |
| <kbd>⌘</kbd><kbd>W</kbd> | Fermer l’aperçu (avant toute autre chose) |
| <kbd>⌘</kbd><kbd>S</kbd> | Enregistrer, pendant la modification |
| <kbd>⌘</kbd><kbd>Z</kbd>, <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> | Annuler, rétablir, pendant la modification |
| <kbd>Esc</kbd> | Arrêter la modification (Zembil demande d’abord si quelque chose n’est pas enregistré) |

Tant que vous n’avez pas cliqué dans l’aperçu, il ne prend aucune touche : <kbd>Space</kbd>, <kbd>Esc</kbd> et les lettres vont toujours au programme. Une fois qu’il a les touches, <kbd>↩</kbd> et les lettres le ferment et passent au programme.

Dans la liste <kbd>⌘</kbd><kbd>Y</kbd> :

| Touches | Effet |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Choisir une ligne |
| <kbd>Space</kbd> | Afficher ou masquer l’aperçu de cette ligne |
| <kbd>↩</kbd> | L’ouvrir |
| <kbd>Esc</kbd> | Fermer la liste |

## Menus et panneaux

| Où | Touches |
|---|---|
| La liste des onglets (**Tous les onglets**, le nombre d’onglets à côté des onglets quand ils ne tiennent pas tous) | <kbd>↑</kbd> <kbd>↓</kbd> pour choisir, <kbd>↩</kbd> pour y aller, <kbd>Esc</kbd> pour fermer |
| Le menu de position (le bouton à gauche de la roue dentée) | <kbd>←</kbd> <kbd>→</kbd> pour choisir, <kbd>↩</kbd> ou <kbd>Esc</kbd> pour fermer |
| Le tableau de bord des agents, une fois qu’il a le clavier (cliquez d’abord dessus) | <kbd>←</kbd> <kbd>→</kbd> entre ses onglets, <kbd>Home</kbd> et <kbd>End</kbd> pour le premier et le dernier |
| Le [panneau de la barre des menus](/docs/menu-bar/) de Zembil | Flèches pour se déplacer, <kbd>⇥</kbd> et <kbd>⇧</kbd><kbd>⇥</kbd> pour tout parcourir, <kbd>↩</kbd> ou <kbd>Space</kbd> pour choisir, <kbd>Esc</kbd> pour fermer ; <kbd>⌘</kbd><kbd>T</kbd> nouvel onglet, <kbd>⌘</kbd><kbd>,</kbd> réglages, <kbd>⌘</kbd><kbd>Q</kbd> quitter Zembil |
| Le panneau des [comptes Claude](/docs/claude-accounts/) | <kbd>↑</kbd> <kbd>↓</kbd> entre les comptes, <kbd>↩</kbd> ou <kbd>Space</kbd> pour ouvrir ou fermer une carte, <kbd>→</kbd> l’ouvre et <kbd>←</kbd> la ferme, <kbd>⇥</kbd> pour parcourir les commandes, <kbd>Esc</kbd> pour revenir ou fermer |

Zembil n’a pas de menu d’app. Pour le quitter, utilisez **Quitter** dans son panneau de la barre des menus (<kbd>⌘</kbd><kbd>Q</kbd> y fonctionne), ou choisissez **Quitter Zembil** dans le menu qui s’ouvre quand vous faites un clic droit sur l’icône de Zembil. Si des commandes tournent encore, Zembil demande d’abord.

## À la souris

| Action | Effet |
|---|---|
| Double-clic sur un onglet | Le renommer |
| Clic droit sur un onglet | Le menu de l’onglet, avec les dispositions toutes prêtes en bas |
| Clic central sur un onglet | Le fermer |
| <kbd>⌥</kbd> + clic sur le bouton de scission | Scinder en bas plutôt qu’à droite |
| Double-clic sur un séparateur | Répartir équitablement sa rangée ou sa colonne |
| Double-clic sur la poignée d’un volet | Agrandir le volet |

## Claviers autres qu’anglais

Les touches de chiffres, les touches crochets et <kbd>=</kbd> fonctionnent selon leur place sur le clavier, pas selon le caractère qu’elles tapent : elles marchent donc avec toutes les dispositions. Sur un clavier turc Q, <kbd>]</kbd> et <kbd>[</kbd> sont les touches <kbd>Ü</kbd> et <kbd>Ğ</kbd> : <kbd>⌘</kbd><kbd>Ü</kbd> est le volet suivant et <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Ü</kbd> l’onglet suivant.

Les lettres fonctionnent selon ce qu’elles tapent : <kbd>⌘</kbd><kbd>T</kbd> est la touche qui tape T dans votre disposition.

Réglages → **Raccourcis** liste les touches principales, avec les touches crochets et <kbd>=</kbd> telles qu’elles sont sur votre clavier.
