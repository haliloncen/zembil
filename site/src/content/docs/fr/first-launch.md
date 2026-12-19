---
title: Premier lancement et visite
description: Ce qui se passe la première fois que vous ouvrez Zembil, et comment la courte visite vous fait faire le tour.
section: start
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tour.md; preview/Sources/TourKit; preview/Sources/tour-demo/main.swift.
Pictures: tour-first (how to make them: site/PICTURES.md).
Checked against the code: TourStrings.swift (every label), TourGuide.Timing (1 s settle, 3 s / 6 s idle, 8 s aside doubling
to 60 s, 3 h Later), TourTask.isOffered (the island task only with a notch or the capsule), AppController+Tour.swift
(bottom right, bottom left beside the settings, 14 pt inset), TourDirector.launch(atLogin:), StatusMenu (Zembil Tour),
ZembilMenuStrings.tour and SettingsKitStrings.tour ("Tour"). main.swift: accessory app, no Dock icon.
-->

## La première fois que vous ouvrez Zembil

Zembil vit dans la barre des menus. Il n’a pas d’icône dans le Dock ni de fenêtre ordinaire : le terminal est un panneau qui descend du haut de l’écran.

À la première ouverture, le panneau descend tout seul, une fois, et une petite note en verre dans son coin inférieur droit affiche **Bienvenue dans Zembil**. Cette note est le début de la visite.

![La première note de la visite dans le coin inférieur droit du panneau : Bienvenue dans Zembil, appuyez sur F1 pour masquer le panneau, avec la chauve-souris suspendue à sa gauche et une rangée de points](/img/docs/fr/tour-first.webp "La visite commence par la touche qui affiche et masque Zembil.")

Ensuite, Zembil se fait discret. Quand il s’ouvre avec la session, le panneau ne descend pas et aucune note n’apparaît ; la visite attend que vous ouvriez le panneau vous-même. Si vous voulez que Zembil démarre avec votre Mac, activez **Ouvrir avec la session** dans Réglages → **Général**.

> [!TIP]
> <kbd>F1</kbd> affiche et masque le panneau. Si une autre app utilise déjà F1 quand Zembil démarre pour la première fois, Zembil prend <kbd>F2</kbd> à la place et vous le signale. Pour changer de touche, voir [La touche globale](/docs/global-key/).

## La visite

La visite apprend par la pratique. Chaque note vous demande une petite chose, et elle est cochée quand vous la faites vraiment dans l’app, pas quand vous cliquez sur la note. Un bref « Bien joué. » ou « Bravo. » suit, et la note suivante arrive quand vous êtes prêt. Une rangée de points indique où vous en êtes.

| Note | Ce qu’il faut faire |
|---|---|
| **Masquer et rappeler** (la toute première fois, **Bienvenue dans Zembil**) | Appuyez sur la touche globale (<kbd>F1</kbd>) pour masquer le panneau, puis appuyez de nouveau. |
| **Nouvel onglet** | Appuyez sur <kbd>⌘</kbd><kbd>T</kbd>, ou cliquez sur **+** à côté des onglets. |
| **Déplacer un onglet** | Faites glisser un onglet vers la gauche ou la droite le long de la rangée. |
| **Scinder la vue** | Faites glisser un onglet vers le bord droit du terminal, ou appuyez sur <kbd>⌘</kbd><kbd>D</kbd>. |
| **Faire de la place** | Faites glisser la ligne entre deux volets, ou le bord inférieur du panneau. |
| **Nommer un onglet** | Double-cliquez sur un onglet et saisissez un nom. |
| **Que consomme un onglet ?** | Placez le pointeur sur la petite jauge d’un onglet. |
| **L’encoche veille** | Masquez le panneau, puis cliquez sur l’îlot de l’encoche. |
| **Ouvrir les réglages** | Appuyez sur <kbd>⌘</kbd><kbd>,</kbd> ou cliquez sur la roue dentée. |
| **Choisir un thème** | Choisissez un thème dans les réglages. |
| **Découvrez les autres** | Choisissez une autre mascotte, ou rendez-la plus vive. |

Cela fait onze tâches sur un Mac avec encoche. Si aucun de vos écrans n’a d’encoche, la tâche de l’îlot s’appelle **La barre des menus veille** et vous demande plutôt de cliquer sur la capsule au milieu de la barre des menus. Si vous avez désactivé cette capsule, la tâche est omise. Pour en savoir plus sur l’îlot : [L’encoche et les mascottes](/docs/notch/).

Si vous faites une tâche avant que sa note n’arrive, la visite la coche discrètement et la saute. Quand tout est fait, une dernière note affiche **Tout est prêt** ; cliquez sur **Fermer**, ou continuez simplement à travailler.

## La visite ne vous gêne jamais

- La note ne prend jamais le clavier et ne cache jamais ce que vous tapez.
- Elle s’en va dès que vous tapez dans un shell ou qu’une commande démarre, et aucune note n’arrive pendant qu’une commande tourne. Elle revient après un moment de calme : environ 8 secondes la première fois, plus longtemps à chaque fois qu’elle a dû s’effacer, jusqu’à une minute.
- Les réglages s’ouvrent dans leur propre fenêtre : la note reste donc où elle est, en bas à droite du panneau.
- Les notes n’apparaissent que quand le panneau est descendu. Votre progression est conservée : la visite reprend là où vous l’avez laissée, même après avoir quitté Zembil.

## Plus tard et Ne plus afficher

Chaque note, sauf la dernière, a deux boutons :

- **Plus tard** masque la visite pendant trois heures, ou jusqu’au prochain démarrage de Zembil.
- **Ne plus afficher** y met fin pour de bon. Vous pouvez toujours la relancer vous-même (voir plus bas).

## Refaire la visite

Chacun de ces éléments affiche aussitôt la note suivante :

- **Visite** en bas de la barre latérale des réglages.
- **Visite** en pied du panneau de Zembil dans la barre des menus (cliquez sur l’icône de Zembil dans la barre des menus).
- **Visite de Zembil** dans le menu qui s’ouvre quand vous faites un clic droit ou un Contrôle-clic sur l’icône de Zembil.

Si vous aviez terminé toutes les tâches, la visite recommence depuis le début.
