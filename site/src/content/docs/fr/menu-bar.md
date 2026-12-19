---
title: La barre des menus
description: "L’icône de Zembil dans la barre des menus : son panneau, son menu et l’icône des comptes."
section: app
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/zembilpanel.md; preview/Sources/ZembilMenuKit (ZembilMenuStrings, ZembilStatusItem,
ZembilClassicMenu, ZembilMenuView.handleKey); preview/Sources/TerminalPreview (StatusMenu, AppController.perform);
preview/Sources/zembilmenu-demo/main.swift.
Pictures: menu-panel, menu-classic (how to make them: site/PICTURES.md).
-->

Zembil n’a pas d’icône dans le Dock. Sa maison, c’est la chauve-souris dans la barre des menus : de là, vous accédez à tout, même quand vous ne vous souvenez plus d’une touche.

L’icône est toujours la chauve-souris. Où en sont vos onglets (une longue commande tourne, un agent vous attend, une compilation échoue), c’est l’[encoche](/docs/notch/) qui le montre, ou, sur un écran sans encoche, la petite capsule au milieu de la barre des menus.

## Le panneau de Zembil

Cliquez sur l’icône et un panneau de verre s’y suspend. De haut en bas :

- **L’en-tête** : le nom et la version de Zembil, et la touche qui affiche et masque le terminal (« **F1** affiche et masque »). Le haut-parleur à droite coupe et réactive les [sons](/docs/sounds/) de Zembil. Le panneau reste ouvert quand vous cliquez dessus.
- **Afficher Zembil** fait descendre le terminal ; quand il est descendu, le bouton affiche **Masquer Zembil**.
- **Nouvel onglet** ouvre un nouvel onglet et affiche Zembil. **Réglages** ouvre la fenêtre des réglages. **Agents** ouvre le [tableau de bord des agents](/docs/agents-dashboard/), sur le dernier onglet choisi.
- **Onglets** : chaque onglet ouvert avec son état à droite, comme « en cours », « vous attend », « terminé » ou « échec ». L’onglet actuel est en gras. Cliquez sur une ligne pour afficher Zembil sur cet onglet. Si un onglet a des [volets](/docs/splits/) eux aussi occupés, chacun reçoit sa propre ligne, plus petite, sous l’onglet. Au-delà de 8 lignes, la liste défile.
- **Comptes Claude**, quand cette fonction est activée : le compte actif avec son usage, comme « 5 h 64 % · semaine 41 % ». Cliquez dessus pour ouvrir le panneau des comptes. Voir [Comptes Claude](/docs/claude-accounts/).
- **En bas** : **Rechercher des mises à jour…**, **À propos**, **Visite** (relance la visite) et **Quitter**. **À propos** ouvre la section À propos de la fenêtre des réglages.

![Le panneau de Zembil sous l’icône de la barre des menus : Afficher Zembil, les tuiles Nouvel onglet, Réglages et Agents, trois onglets avec leur état, l’usage d’un compte Claude, et Rechercher des mises à jour…, À propos, Visite et Quitter en bas](/img/docs/fr/menu-panel.webp "Cliquez sur l’icône de Zembil.")

Parfois, le haut du panneau vous en dit plus :

- **Un problème avec la touche** : un avertissement orange remplace « F1 affiche et masque », comme « F1 est utilisé par une autre app », avec **Utiliser F2** et **Modifier le raccourci…**. Voir [La touche globale](/docs/global-key/#quand-une-autre-app-utilise-déjà-la-touche).
- **Une mise à jour** en attente reçoit une ligne sous l’en-tête : « Zembil 1.0.1 est prêt » avec **Redémarrer**, ou, quand l’installation automatique est désactivée, « Zembil 1.0.1 est disponible » avec **Voir la mise à jour**. Voir [Mises à jour](/docs/updates/).

Cliquez de nouveau sur l’icône, cliquez n’importe où ailleurs ou appuyez sur <kbd>Esc</kbd> pour fermer le panneau. Le panneau du terminal reste où il était : ouvrir ce panneau ne le fait jamais descendre de lui-même.

## Le clavier dans le panneau

Le panneau prend le clavier dès qu’il s’ouvre : vous pouvez l’utiliser sans la souris.

| Touches | Effet |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Passer d’une ligne à l’autre |
| <kbd>←</kbd> <kbd>→</kbd> | Se déplacer dans une ligne, comme les trois tuiles |
| <kbd>⇥</kbd> et <kbd>⇧</kbd><kbd>⇥</kbd> | Parcourir tous les éléments |
| <kbd>Return</kbd> ou <kbd>Space</kbd> | Choisir |
| <kbd>⌘</kbd><kbd>T</kbd> | Nouvel onglet |
| <kbd>⌘</kbd><kbd>,</kbd> | Réglages |
| <kbd>⌘</kbd><kbd>Q</kbd> | Quitter Zembil |
| <kbd>Esc</kbd> | Fermer le panneau |

Quand le panneau se ferme, le clavier revient là où il était. Une touche que vous maintenez pour fermer le panneau, comme <kbd>Esc</kbd>, n’atteint pas le terminal derrière.

## Le menu classique

Faites un clic droit sur l’icône, ou un Contrôle-clic, pour un menu simple avec les mêmes choix :

- **Afficher le panneau** ou **Masquer le panneau**, suivi de la touche, comme dans « Afficher le panneau (F1) »
- **Réglages…**
- **Couper les sons** ou **Réactiver les sons**
- **Afficher les agents** (<kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd>)
- **Visite de Zembil** et **À propos de Zembil**
- **Rechercher des mises à jour…**
- **Quitter Zembil**

Les onglets qui ont des nouvelles, les mêmes que ceux affichés par l’encoche, sont listés en haut. Un problème avec la touche ou une mise à jour en attente reçoit sa propre ligne.

![Le menu classique de l’icône de Zembil : Afficher le panneau (F1), Réglages…, Afficher les agents, Visite de Zembil, À propos de Zembil et Quitter Zembil](/img/docs/fr/menu-classic.webp "Clic droit sur l’icône de Zembil.")

## L’icône des comptes

Quand vous activez les comptes Claude (Réglages → **Comptes Claude** → **Changement de compte**), une seconde icône apparaît à côté de celle de Zembil. Elle montre l’usage du compte Claude qu’utilise actuellement Claude Code, et un clic ouvre le panneau des comptes. Pour la masquer, désactivez **Afficher dans la barre des menus** dans la même section ; la ligne des comptes du panneau de Zembil ouvre toujours le panneau des comptes. Tout ce qui la concerne se trouve dans [Comptes Claude](/docs/claude-accounts/).
