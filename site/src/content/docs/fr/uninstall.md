---
title: Désinstaller
description: Supprimez Zembil et, si vous le souhaitez, tout ce qu’il a conservé.
section: help
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: preview/packaging/homebrew/zembil.rb (zap); docs/v2/accounts.md (keychain items); preview/Sources/LoginItemKit.
Checked in the code (v2-pack9): Quit in the menu bar panel's foot (⌘Q while that panel is open) and "Quit Zembil" in the classic menu;
running commands ask first ("Quitting Zembil stops what’s running.", Quit Anyway); the cask's zap removes Application Support/Zembil and
the Caches, HTTPStorages and Preferences entries of the bundle id and ~/Library/Logs/Zembil, but not the keychain items; Application Support/Zembil also
holds Session, the tabs to bring back and what they showed (RestoreKit/SessionStore.swift); keychain items use
the service and label works.halil.zembil.accounts (AccountVault.standardService, SystemKeychain); removing an account deletes its item;
Remove Account is only in the menu of a card in Settings → Claude accounts (AccountCardView; the dashboard's cards until feat/acct-settings), the accounts panel's card has Rename only (PanelListCard);
menubar.log is turned over at 64 KB into menubar.1.log (MenuBarTrace.fileLimit);
Open at login and Open Login Items… in Settings → General (LoginItemKit). The bundle id is filled in at release (@BUNDLE_ID@ in the cask),
so the page tells the reader how to read it rather than naming it.
-->

## Quitter Zembil

Cliquez sur l’icône de Zembil dans la barre des menus et choisissez **Quitter** en bas du panneau, ou appuyez sur <kbd>⌘</kbd><kbd>Q</kbd> quand ce panneau est ouvert. Vous pouvez aussi faire un clic droit ou un Contrôle-clic sur l’icône et choisir **Quitter Zembil**.

Zembil n’a pas de menu d’app : <kbd>⌘</kbd><kbd>Q</kbd> dans le panneau du terminal ne le quitte donc pas.

Si des commandes tournent encore dans vos onglets, Zembil demande d’abord, car quitter les arrête. Choisissez **Quitter quand même**, ou **Annuler** pour les laisser finir.

## Empêcher l’ouverture avec la session

Si vous avez activé **Ouvrir avec la session**, désactivez-le dans Réglages → **Général** avant de supprimer l’app. Si l’app est déjà supprimée, ouvrez Réglages Système → Général → Ouverture et extensions et retirez-y Zembil. **Ouvrir les éléments d’ouverture…** dans les réglages de Zembil ouvre le même endroit.

## Supprimer l’app

Faites glisser Zembil du dossier Applications vers la Corbeille.

Si vous l’avez installé avec Homebrew, lancez plutôt ceci :

```sh
brew uninstall --cask zembil
```

Dans les deux cas, vos réglages, l’index du tableau de bord des agents, vos comptes Claude enregistrés et vos onglets, avec le texte qu’ils affichaient quand vous avez quitté Zembil pour la dernière fois, restent sur votre Mac : Zembil les retrouve si vous le réinstallez plus tard. Pour ne laisser ni onglets ni texte, désactivez **Rouvrir les onglets à l’ouverture de Zembil** dans Réglages → **Général** avant de quitter pour la dernière fois.

## Supprimer tout ce que Zembil a conservé

Homebrew peut aussi supprimer les données de Zembil :

```sh
brew uninstall --cask --zap zembil
```

Cela place dans la Corbeille :

| Où | Quoi |
|---|---|
| `~/Library/Application Support/Zembil` | L’index du tableau de bord des agents, les noms, adresses e-mail, réglages et l’historique de vos comptes Claude enregistrés (sans connexions), et vos onglets avec le texte qu’ils affichaient quand vous avez quitté Zembil pour la dernière fois |
| `~/Library/Preferences/<bundle id>.plist` | Vos réglages |
| `~/Library/Caches/<bundle id>` et `~/Library/HTTPStorages/<bundle id>` | Les mises à jour téléchargées et ce que conservent les vérifications de mise à jour |
| `~/Library/Logs/Zembil` | Un petit journal de vos clics sur les icônes de Zembil dans la barre des menus (au plus deux fichiers de 64 Ko), conservé pour aider aux rapports de bug |

`<bundle id>` est l’identifiant de Zembil. Cette commande l’affiche (si vous avez déjà placé Zembil dans la Corbeille, écrivez `~/.Trash/Zembil.app` au lieu de `/Applications/Zembil.app`) :

```sh
plutil -extract CFBundleIdentifier raw /Applications/Zembil.app/Contents/Info.plist
```

Si vous n’avez pas utilisé Homebrew, placez vous-même les mêmes dossiers et fichiers dans la Corbeille. Dans le Finder, choisissez **Aller → Aller au dossier…** et saisissez le chemin.

`--zap` laisse de côté **vos connexions Claude enregistrées**. Elles sont dans votre trousseau de session, pas dans un fichier. Si vous voulez qu’elles disparaissent, supprimez-les à la main : voir plus bas.

## Supprimer les connexions Claude enregistrées

Quand vous utilisez les [comptes Claude](/docs/claude-accounts/), Zembil garde une copie de la connexion de chaque compte enregistré dans votre trousseau, ainsi qu’une copie de toute connexion trouvée qui n’appartenait à aucun compte enregistré, pour ne jamais en perdre une.

- **Tant que Zembil est encore installé :** dans Réglages → **Comptes Claude**, faites un clic droit sur la carte du compte, choisissez **Supprimer le compte**, puis **Supprimer**. Sa copie dans le trousseau est supprimée aussi.
- **Ensuite :** ouvrez Trousseau d’accès (trouvez-le avec Spotlight), recherchez `works.halil.zembil.accounts` et supprimez les éléments trouvés. Cela supprime aussi les copies des connexions qui n’appartenaient à aucun compte enregistré.

> [!NOTE]
> Supprimer Zembil ne vous déconnecte pas de Claude Code. Claude Code reste connecté avec le dernier compte qu’il a utilisé.
