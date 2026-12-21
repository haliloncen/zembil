---
title: Onglets
description: Ouvrez, déplacez, renommez et fermez des onglets, et voyez ce qui tourne dans chacun.
section: terminal
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tabs.md; docs/v2/resources.md; docs/v2/tools.md; preview/Sources/PanelKit (tab strip); preview/Sources/ResourceKit; preview/Sources/TerminalPreview/AppController.swift (handleShortcut).
Pictures: tabs-strip, resources-card (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): newTab opens in the focused shell's folder (OSC 7) or home, right after the current tab (AppController+Tabs);
⌘1–⌘9 select tab 1–9; ⌃⇥/⇧⌘] and ⌃⇧⇥/⇧⌘[ wrap around; the tab menu (AppController+Menu); a ring only for OSC 9;4 progress or an agent's
"working" report, ✓/✕ only for commands that ran at least the notch's Minimum time while the tab was not seen (SessionKit/TabActivity);
close asks again for running commands (4 s for ⌘W and clicks, 5 s for key groups, 10 s for menu items); resource gauge rules and the
heavy gate (ResourceKit/ResourceUse.swift HeavyGate: 0.9 core or 4 GB for 10 s, below 0.7 core and 3.2 GB for 5 s); looks every 5 s while
the panel shows, every second with the card open, none while hidden.
-->

## Ouvrir un onglet

Appuyez sur <kbd>⌘</kbd><kbd>T</kbd>, ou cliquez sur **+** à côté des onglets. **Nouvel onglet** se trouve aussi dans le menu contextuel d’un onglet et dans le panneau de Zembil dans la barre des menus ; depuis ce panneau, il affiche aussi Zembil.

Le nouvel onglet s’ouvre juste après l’onglet où vous êtes, dans le même dossier que son shell. Quand Zembil ne connaît pas ce dossier, l’onglet démarre dans votre dossier personnel.

![Une rangée de six onglets, chacun avec un petit repère pour ce qui y tourne, comme un agent, un éditeur ou un anneau qui tourne pour des tests en cours](/img/docs/tabs-strip.webp "Chaque onglet montre ce qui y tourne.")

## Passer d’un onglet à l’autre

| Touches | Onglet |
|---|---|
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | Du premier au neuvième onglet |
| <kbd>⌃</kbd><kbd>⇥</kbd> ou <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | L’onglet suivant |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> ou <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | L’onglet précédent |

Suivant et précédent font le tour : après le dernier onglet vient le premier.

Les onglets rétrécissent à mesure que vous en ouvrez. Quand ils deviendraient trop étroits, la rangée défile à la place. Faites-la défiler avec la molette de la souris ou le trackpad ; ses bords s’estompent là où d’autres onglets attendent. Un bouton avec le nombre d’onglets apparaît : il ouvre **Tous les onglets**, une liste de tous les onglets regroupés selon ce qu’ils font (**Vous attend**, **En cours**, **Terminé** et **Autres**). Le bouton reçoit un repère quand un onglet que vous ne voyez pas vous attend ou a échoué.

Le panneau de Zembil dans la barre des menus liste aussi vos onglets. Cliquez sur l’un d’eux pour afficher Zembil sur cet onglet.

## Réorganiser et détacher

Faites glisser un onglet le long de la rangée pour le déplacer ; les autres onglets s’écartent. Appuyez sur <kbd>Esc</kbd> pendant le glissement pour le remettre en place.

Faites glisser un onglet vers le bas, hors de la rangée, et il devient une petite pastille qui suit le pointeur. Déposez-la sur le terminal pour la joindre à l’onglet affiché sous forme de volet : [Volets et dispositions](/docs/splits/). Un onglet seul ne peut pas être détaché.

## Renommer un onglet

Double-cliquez sur le titre d’un onglet, ou faites un clic droit sur l’onglet et choisissez **Renommer…**. Saisissez le nom et appuyez sur <kbd>Return</kbd> ; <kbd>Tab</kbd> ou un clic ailleurs le conserve aussi. <kbd>Esc</kbd> garde l’ancien titre.

Le nom reste jusqu’à ce que vous fermiez l’onglet, et l’encoche, la liste **Tous les onglets** et le panneau de la barre des menus l’utilisent aussi. Pour revenir au titre automatique, effacez le nom, ou choisissez **Revenir au nom automatique** dans le menu de l’onglet.

Ce qu’affiche le titre automatique (le programme, le dossier, le chemin) est à votre choix : [Titre de l’onglet](/docs/themes/#titre-de-longlet).

## Ce que montre un onglet

À gauche de chaque onglet se trouve un petit repère :

- **Le repère de l’outil** pendant qu’un outil connu de Zembil y tourne : Claude Code, Codex, npm, cargo, docker, kubectl, ssh, git, vim et bien d’autres. Voir [Claude Code et autres agents](/docs/ai-agents/).
- **Un anneau** pendant qu’un programme indique sa progression (l’anneau se remplit) ou qu’un agent comme Claude Code travaille (l’anneau tourne).
- **Un point d’interrogation** quand un programme vous attend, par exemple un agent qui demande votre accord. Le mot « attente » s’affiche à droite de l’onglet.
- **Une coche** ou **une croix** quand le tour d’un agent ou une commande s’est bien terminé ou a échoué pendant que vous ne regardiez pas l’onglet. Une commande ne compte que si elle a duré au moins la **Durée min.** (Réglages → **Encoche**, 10 secondes sauf si vous la changez). Le repère disparaît quand vous ouvrez l’onglet.

Un point à droite signifie qu’un programme a émis un bip ou envoyé une notification pendant que vous ne regardiez pas l’onglet. Un onglet qui contient des volets affiche un petit repère de volet à côté de son titre, et ses repères reflètent son volet le plus urgent : d’abord celui qui vous attend, puis celui qui a échoué, puis celui qui travaille.

Placez le pointeur sur un onglet pour voir son titre complet, son dossier et la commande qui y tourne. Quand un agent tourne dans l’onglet, la première ligne indique aussi son nom.

## Ressources

Une petite jauge sur un onglet montre à quel point ses programmes travaillent. Placez le pointeur sur la jauge, ou faites un clic droit sur l’onglet et choisissez **Ressources…**, et une carte s’ouvre avec :

- le CPU sur la dernière minute, sous forme de courbe, et sa valeur actuelle en grand (**Inactif** quand rien ne tourne) ;
- la mémoire, le même chiffre que dans le Moniteur d’activité ;
- le GPU, quand l’onglet en utilise ;
- le nombre de processus, la commande qui tourne et depuis quand, et les processus qui consomment le plus ;
- une ligne par volet, quand l’onglet contient des volets.

![La carte des ressources d’un onglet : CPU sur la dernière minute, mémoire, processus et les plus actifs d’entre eux](/img/docs/fr/resources-card.webp "Ressources…")

La carte se ferme quand le pointeur la quitte. Cliquez sur la jauge pour la garder ouverte ; cliquez à l’extérieur, cliquez de nouveau sur la jauge ou appuyez sur <kbd>Esc</kbd> pour la fermer.

La jauge s’affiche en général sur l’onglet où vous êtes et sur l’onglet sous le pointeur. Un onglet dont les programmes utilisent environ un cœur de CPU entier, ou plus de 4 Go de mémoire, pendant 10 secondes reçoit une jauge orange, où qu’il soit dans la rangée. Elle redevient grise quand ils restent sous 0,7 cœur et 3,2 Go pendant 5 secondes. Sur les onglets étroits, la jauge ne s’affiche que lorsqu’elle est orange, et sur les très étroits pas du tout ; ouvrez alors la carte depuis le menu de l’onglet.

Zembil ne mesure que lorsque vous voyez le panneau : toutes les 5 secondes, et toutes les secondes quand une carte est ouverte. Les processus lancés en administrateur (`sudo`) ne peuvent pas être mesurés ; la carte indique combien il y en a. La carte n’a pas de bouton pour arrêter un processus.

## Fermer des onglets

| Touches | Ce qui se ferme |
|---|---|
| <kbd>⌘</kbd><kbd>W</kbd> | Le volet où vous êtes ; avec le dernier volet, l’onglet |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Tous les autres onglets |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | Les onglets à droite |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Les onglets à gauche |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Tous les onglets |

Vous pouvez aussi cliquer sur le **✕** qui apparaît sur un onglet sous le pointeur, cliquer sur l’onglet avec le bouton central de la souris, ou utiliser le menu contextuel de l’onglet : **Fermer l’onglet**, **Fermer les autres onglets**, **Fermer les onglets à droite**, **Fermer les onglets à gauche** et **Fermer tous les onglets**.

Si une commande tourne encore dans ce que vous fermez, rien ne se ferme tout de suite. Une courte note nomme la commande, par exemple : *« npm run dev » est en cours. Pour fermer, appuyez de nouveau sur ⌘W.* Refaites la même chose dans les secondes qui suivent pour fermer quand même.

Quand vous fermez le dernier onglet, le panneau remonte, et un nouvel onglet attend la prochaine fois.
