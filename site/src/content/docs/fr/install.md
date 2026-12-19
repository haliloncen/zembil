---
title: Installer Zembil
description: Obtenez Zembil depuis GitHub ou avec Homebrew, et ouvrez-le pour la première fois.
section: start
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/updates.md (DMG, Homebrew cask, signing and notarization); preview/packaging/homebrew/zembil.rb; preview/scripts/release.sh.
Checked in the code (v2-pack9): LSMinimumSystemVersion 26.0 and LSUIElement in preview/bundle/Info.plist; the DMG holds the app and a link to
Applications (release.sh); cask auto_updates true; first ordinary launch shows the panel and the tour's welcome (AppController+Tour);
reopening shows the panel (applicationShouldHandleReopen); one copy per user (UpdateKit/OneCopy); global key through RegisterEventHotKey
(no permission); folder and device questions come from the NS…UsageDescription texts in Info.plist.
-->

## Ce qu’il vous faut

Un Mac avec puce Apple, sous macOS 26 ou ultérieur. Zembil est gratuit et open source.

## Télécharger l’image disque

1. Téléchargez `Zembil-<version>.dmg` depuis les [GitHub Releases](https://github.com/haliloncen/zembil/releases/latest).
2. Ouvrez-la et faites glisser Zembil sur le dossier Applications dans sa fenêtre.
3. Éjectez l’image disque.

Zembil est signé avec un Developer ID et notarié par Apple : il s’ouvre comme n’importe quelle autre app Mac. À la première ouverture, macOS peut vous demander si vous voulez ouvrir une app téléchargée depuis Internet : choisissez **Ouvrir**.

## Installer avec Homebrew

```sh
brew install --cask haliloncen/tap/zembil
```

Homebrew télécharge la même image disque depuis GitHub et place Zembil dans Applications.

> [!NOTE]
> Zembil se met à jour tout seul : `brew upgrade` n’y touche donc pas, sauf si vous ajoutez `--greedy`. Voir [Mises à jour](/docs/updates/).

## Ouvrir Zembil

Ouvrez Zembil depuis Applications ou avec Spotlight. La première fois, le panneau descend du haut de l’écran et une courte visite commence : [Premier lancement et visite](/docs/first-launch/).

Ensuite, appuyez sur <kbd>F1</kbd> pour afficher et masquer le panneau. Si la rangée du haut de votre clavier règle la luminosité et le volume, appuyez sur <kbd>fn</kbd><kbd>F1</kbd>, ou choisissez une autre touche : [La touche globale](/docs/global-key/).

Une seule copie de Zembil tourne à la fois. Le rouvrir pendant qu’il tourne fait descendre le panneau.

## Où vit Zembil

Zembil n’a pas d’icône dans le Dock ni de fenêtre dans le sélecteur d’apps. Il vit dans la barre des menus, où un clic sur la chauve-souris ouvre son panneau, et dans l’encoche, qui montre ce que font vos onglets. Voir [La barre des menus](/docs/menu-bar/) et [L’encoche et les mascottes](/docs/notch/).

## Autorisations

Zembil ne demande aucune autorisation particulière. La touche globale fonctionne sans accès Accessibilité ni Surveillance de l’entrée, et continue de fonctionner quand un champ de mot de passe a le clavier.

Quand une commande lancée dans Zembil veut accéder à votre dossier Bureau, Documents ou Téléchargements, à un disque amovible ou réseau, à votre réseau local, au micro, à la caméra, ou contrôler une autre app, macOS vous le demande en nommant Zembil, car la commande s’exécute à l’intérieur. La question dit « Une commande que vous avez exécutée dans le terminal souhaite accéder à… ». Comme dans tout terminal, votre réponse vaut pour toutes les commandes que vous lancez dans Zembil.

## Ouvrir avec la session

Zembil ne démarre pas tout seul à l’ouverture de votre session tant que vous n’activez pas **Ouvrir avec la session** dans Réglages → **Général**. Voir [Réglages](/docs/settings/).
