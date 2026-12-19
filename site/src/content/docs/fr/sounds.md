---
title: Sons
description: De courts sons quand un agent a besoin de vous ou qu’une longue commande se termine, et comment les changer ou les couper.
section: look
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/sounds.md; preview/Sources/SoundKit (SoundEvent, SoundRouter, SoundCatalog);
preview/Sources/SettingsKit/Sections/SoundsPage.swift; SettingsKitStrings (Sounds); ZembilMenuKit (speaker).
Pictures: settings-sounds (how to make them: site/PICTURES.md).
-->

Zembil peut émettre un court son quand il se passe quelque chose dans un onglet que vous ne regardez pas : un agent vous pose une question, un long build se termine, des tests échouent. Chaque son correspond à une nouvelle que l’[encoche](/docs/notch/) affiche aussi : vous pouvez détourner les yeux de l’écran et savoir quand y revenir.

## Quand Zembil émet un son

| Événement | Quand | Son |
|---|---|---|
| **Vous attend** | Un agent attend un accord ou une réponse | Glass |
| **Agent terminé** | Un agent termine son tour | Hero |
| **Longue commande terminée** | Une commande qui a duré au moins la **Durée min.** de l’encoche (10 secondes par défaut) se termine bien | Bottle |
| **Erreur** | Une telle longue commande, ou un agent, se termine par une erreur | Basso |
| **Bip du terminal** | Un programme émet un bip ou envoie une notification | Tink |
| **Compte changé** | Les [comptes Claude](/docs/claude-accounts/) ont changé d’eux-mêmes | Purr, désactivé par défaut |

Ce sont tous des sons courts propres à macOS. **Compte changé** n’est listé que lorsque les comptes Claude sont activés, et il ne sonne que pour un changement que Zembil a fait de lui-même (à une limite, ou en revenant à un compte plus haut dans votre ordre), jamais pour un changement que vous avez fait. Quand une mise à jour est prête, son avis dans l’encoche joue un son à lui, Submarine, tant que **Émettre des sons** est activé. Il n’a pas de ligne dans la liste, et couper le son le fait taire aussi.

## Un moment, un son

Zembil garde les sons discrets :

- **Seulement là où vous ne regardez pas.** Si l’onglet est devant vous, il reste silencieux. Regarder signifie : le panneau est descendu et a le clavier, l’onglet est celui affiché, et vous êtes à sa ligne la plus récente, sans avoir fait défiler vers le haut.
- **Un son pour une rafale.** Les nouvelles qui arrivent dans la même demi-seconde n’émettent qu’un son, le plus important : **Vous attend**, puis **Erreur**, **Agent terminé**, **Longue commande terminée**, **Compte changé** et **Bip du terminal**. Six builds qui se terminent ensemble font un seul son.
- **Pas de répétitions.** La même nouvelle du même onglet en moins de 5 secondes ne sonne qu’une fois. Les sons sont espacés d’au moins 1,2 seconde, et un même événement sonne au plus une fois toutes les 4 secondes. Quand un second agent pose une question peu après le premier, vous l’entendez quand même, 4 secondes après le premier.
- **Un bip qui accompagne une nouvelle ne s’entend pas deux fois.** Beaucoup de programmes émettent un bip quand ils terminent ou posent une question. Un bip dans les 2 secondes d’une autre nouvelle du même onglet est considéré comme en faisant partie. C’est pourquoi un bip seul sonne environ 2 secondes plus tard.
- **Un démarrage silencieux.** Rien ne sonne dans les 8 premières secondes après le démarrage de Zembil, ni dans les 3 premières secondes d’un nouvel onglet ou volet : la première invite d’un shell n’est pas une nouvelle.

## Changer les sons

Ouvrez les réglages et choisissez **Sons** dans la barre latérale (<kbd>⌘</kbd><kbd>5</kbd>). La capsule **Sons** en bas à droite de l’image de l’encoche, dans **Encoche** (elle indique **Activé** ou **Désactivé**), y mène aussi. La section contient :

- **Émettre des sons** : l’interrupteur principal.
- **Volume** : le niveau sonore, en proportion du volume de votre Mac. Par défaut, 60 %. Zembil ne change jamais le volume de votre Mac. Quand vous relâchez le curseur, vous entendez une fois le nouveau niveau.
- **Événements** : une ligne par événement, avec un bouton de lecture pour l’écouter, le son choisi et un interrupteur.
- **Aussi quand je regarde** : émet aussi les sons pour l’onglet devant vous. Désactivé par défaut.
- **Sons par défaut** en haut à droite : remet le son et l’interrupteur de chaque événement, le volume et **Aussi quand je regarde** comme à l’origine. L’interrupteur principal reste tel quel.

Cliquez sur un son pour en choisir un autre dans la liste : **Aucun son**, les sons de macOS et **Vos sons**. Choisir un son le joue une fois et active l’événement ; choisir **Aucun son** laisse l’interrupteur tel quel.

![La section Sons de la fenêtre des réglages : Émettre des sons, Volume, et chaque événement avec son son et son interrupteur](/img/docs/fr/settings-sounds.webp "Réglages → Sons")

## Vos propres sons

Placez des fichiers audio dans le dossier `Sounds` de votre bibliothèque (`~/Library/Sounds`), ou dans `/Library/Sounds` pour tous les utilisateurs du Mac. Ils apparaissent dans les listes sous **Vos sons**. Zembil lit les fichiers AIFF, WAV, CAF, MP3, M4A, SND et AU ; il les liste par nom et les joue avec macOS, sans les copier.

Zembil lit la liste la première fois que vous ouvrez les réglages. Un son ajouté pendant que Zembil tourne apparaît après avoir quitté puis rouvert Zembil.

Si un son que vous avez choisi disparaît plus tard, l’événement joue à la place son son par défaut, et la liste affiche le nom manquant avec « Absent de ce Mac ».

## Couper les sons

Cliquez sur le haut-parleur en haut à droite du [panneau de la barre des menus](/docs/menu-bar/) pour couper tous les sons d’un coup ; cliquez de nouveau pour les réactiver. Le menu classique (clic droit sur l’icône de Zembil) propose le même choix : **Couper les sons**, ou **Réactiver les sons** quand ils sont coupés. Les deux désactivent et réactivent **Émettre des sons**, et couper les sons arrête aussi un son en cours. Le panneau reste ouvert : vous voyez le haut-parleur changer.

> [!NOTE]
> Les modes de concentration et Ne pas déranger de macOS ne coupent pas les sons de Zembil. macOS ne laisse pas une app comme Zembil savoir si un mode de concentration est actif sans demander une autorisation supplémentaire. Utilisez plutôt le haut-parleur du panneau de la barre des menus.

Zembil émet ses sons par la sortie choisie dans Réglages Système → Son → **Sortie**. Le choix **Lire les effets sonores via** qui s’y trouve ne s’applique pas à eux.
