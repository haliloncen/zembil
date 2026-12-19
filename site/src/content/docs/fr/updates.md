---
title: Mises à jour
description: Comment Zembil cherche les mises à jour, les installe, et comment vérifier à la main.
section: app
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/updates.md; docs/v2/about.md; preview/Sources/UpdateKit; preview/Sources/AboutKit.
Pictures: menu-update, about-updates (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): Sparkle 2 with SUEnableAutomaticChecks, a one-day interval and SUAutomaticallyUpdate on (bundle.sh writes them),
so no first-run question; feed https://zembil.halil.works/appcast.xml, archives on GitHub Releases, EdDSA-signed; a scheduled find or a
finished download is a notice on the island (UpdateCoordinator.noticeSeconds = 60), never a window; "Check for Updates…" uses Sparkle's
own window; the menu bar panel row, the classic menu item "Restart to Install Zembil 1.0.1", About's "Restart Now"; restart and quit ask
first when commands run (AppController+Updates.confirmStoppingCommands); "Download and install automatically" is Sparkle's own setting,
so the settings file and its transfer do not carry it; agent and test runs get no updater at all.
-->

## Mises à jour automatiques

Zembil cherche une nouvelle version une fois par jour. Quand il y en a une, il la télécharge en arrière-plan et l’installe la prochaine fois que vous quittez Zembil. Vous n’avez rien à faire, et Zembil ne vous demande pas la permission de vérifier.

Chaque mise à jour est signée. Zembil vérifie la signature avant de décompresser quoi que ce soit, et refuse une mise à jour qui ne correspond pas. La liste des versions vient de `zembil.halil.works`, la mise à jour elle-même des versions publiées du projet sur GitHub.

## Quand une mise à jour est prête

Quand une mise à jour a été téléchargée, l’encoche l’indique pendant une minute : **Zembil 1.0.1 est prêt** et « Installé à la fermeture. », avec deux boutons : Quand les sons sont activés, l’avis joue un son à lui, Submarine (voir [Sons](/docs/sounds/)).

- **Redémarrer** quitte Zembil, installe la mise à jour et rouvre Zembil.
- **Notes de version** ouvre la page de la version sur GitHub, pour voir ce qui a changé.

Cliquez sur la notification elle-même pour ouvrir À propos de Zembil. Si le panneau est descendu à ce moment-là, la notification attend que vous le rangiez. Il s’ouvre dans la section **À propos** de la fenêtre des réglages.

Vous n’êtes pas obligé de redémarrer tout de suite. Jusqu’à ce que vous quittiez, la mise à jour attend à trois endroits :

- Dans le panneau de Zembil dans la barre des menus, sous forme de ligne avec **Redémarrer**.
- Dans le menu classique, qui s’ouvre par un clic droit ou un Contrôle-clic sur l’icône de la barre des menus, sous la forme **Redémarrer pour installer Zembil 1.0.1**.
- Dans À propos de Zembil, avec **Redémarrer** et « Zembil 1.0.1 s’installera à la fermeture ».

![Le panneau de Zembil dans la barre des menus avec la ligne Zembil 1.0.1 est prêt et son bouton Redémarrer](/img/docs/fr/menu-update.webp "Une mise à jour attend dans le panneau de la barre des menus.")

Si des commandes tournent encore dans vos onglets quand vous choisissez **Redémarrer**, Zembil demande d’abord : « 2 commandes sont toujours en cours. Redémarrer pour installer la mise à jour les arrêtera. » Choisissez **Redémarrer quand même**, ou **Annuler** pour les laisser finir.

La première fois que la nouvelle version démarre, l’encoche affiche **Zembil mis à jour**, avec le nouveau numéro de version.

## Vérifier à la main

Choisissez **Rechercher des mises à jour…**. L’option se trouve à trois endroits :

- en bas du panneau de Zembil dans la barre des menus ;
- dans le menu classique de l’icône de la barre des menus ;
- dans À propos de Zembil, sous le numéro de version.

Une vérification manuelle utilise la fenêtre de mise à jour standard que partagent de nombreuses apps Mac : elle vous dit que Zembil est à jour, ou montre la nouvelle version et ses notes et propose de l’installer. Tant qu’une mise à jour attend déjà que vous quittiez, le panneau de la barre des menus n’affiche pas cette option : la ligne avec **Redémarrer** prend sa place.

À propos de Zembil indique aussi quand Zembil a vérifié pour la dernière fois (« Vérifié il y a 3 min ») ou qu’il est en train de vérifier. Ouvrez À propos depuis le bas du panneau de la barre des menus, depuis **À propos de Zembil** dans le menu classique, ou depuis **À propos** dans la barre latérale de la fenêtre des réglages.

![À propos de Zembil : la version, Rechercher des mises à jour… avec l’heure de la dernière vérification, et l’interrupteur Télécharger et installer automatiquement](/img/docs/fr/about-updates.webp "À propos de Zembil")

## Installer les mises à jour vous-même

Désactivez **Télécharger et installer automatiquement** dans À propos de Zembil si vous préférez choisir quand installer. Zembil vérifie toujours une fois par jour, mais ne télécharge plus rien de lui-même. Quand il trouve une version, l’encoche affiche **Zembil 1.0.1 est disponible** et « Installez-la quand vous voulez. » :

- **Voir la mise à jour** ouvre la fenêtre de mise à jour avec les notes de version et le bouton d’installation.
- **Plus tard** range la notification. Le panneau de Zembil dans la barre des menus garde une ligne **Zembil 1.0.1 est disponible** avec **Voir la mise à jour**, et le menu classique un élément du même nom, pour quand vous serez prêt.

Cet interrupteur appartient au système de mise à jour, pas aux réglages de Zembil : le fichier enregistré par **Exporter** en bas de la barre latérale des réglages ne le contient donc pas.

## Homebrew

Si vous avez installé Zembil avec Homebrew, il se met quand même à jour tout seul comme décrit ici. C’est pourquoi `brew upgrade` n’y touche pas ; `brew upgrade --greedy` le met aussi à jour via Homebrew. Les deux méthodes installent la même app signée.
