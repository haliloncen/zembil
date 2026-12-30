---
title: Confidentialité
description: Ce que Zembil lit, ce qu’il conserve et ce qui quitte votre Mac.
section: help
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/agents.md (what is read, the index); docs/v2/accounts.md (storage, keychain, usage
endpoint, sign-in); docs/v2/updates.md (appcast, Sparkle); docs/v2/zembilpanel.md (menubar.log); preview/bundle/Info.plist
(usage descriptions, no SUEnableSystemProfiling); preview/packaging/homebrew/zembil.rb (zap paths);
preview/Sources/TerminalPreview/Log.swift; HotKeyKit/GlobalHotKey.swift; PtyKit/ZshIntegration.swift; docs/v2/tabs.md ("Restoring tabs");
RestoreKit (SessionStore, SavedOutput, SessionKeeper); TerminalPreview/AppController+Restore.swift; AccountKit/Model/Account.swift
(what accounts.json holds); SmartCardKit (FileKind: the first 8 KB; PageBody, MarkdownPage); GhosttyTerminalFixed TerminalFileStaging (dragged pictures);
SmartKit/CopyQuestion.swift and docs/v2/paste.md, "Programs and the clipboard".
Site: src/components/sections/Privacy.astro.
-->

Zembil est un terminal : il voit donc ce que vous tapez et ce qu’affichent vos commandes. Tout cela reste sur votre Mac. Cette page liste tout ce que Zembil lit, conserve et envoie.

## Aucun suivi

Zembil n’a ni analytics, ni télémétrie, ni envoi de rapports de plantage, ni publicité, ni inscription. Il ne mesure pas votre façon de l’utiliser et n’envoie nulle part ce qui se passe dans votre terminal.

## Aucune autorisation particulière

Zembil ne demande ni l’accès Accessibilité, ni la Surveillance de l’entrée, ni l’Enregistrement de l’écran. La [touche globale](/docs/global-key/) fonctionne sans eux.

Les commandes que vous lancez dans Zembil s’exécutent comme une partie de Zembil. Quand une commande veut accéder à votre dossier Bureau, Documents ou Téléchargements, à un disque réseau ou amovible, à votre réseau local, à la caméra, au micro ou à une autre app, macOS demande donc au nom de Zembil, par exemple « Une commande que vous avez exécutée dans le terminal souhaite accéder à votre dossier Bureau. » Ce que vous autorisez alors s’applique aux commandes que vous lancez dans Zembil.

## Ce qui passe par le réseau

Seulement trois choses, et les deux dernières uniquement si vous le demandez.

**Mises à jour.** Une fois par jour, Zembil demande à `zembil.halil.works` s’il existe une version plus récente. La requête indique au serveur quelle version de Zembil vous avez ; le profil système facultatif que le système de mise à jour (Sparkle) peut envoyer est désactivé. Une nouvelle version est téléchargée depuis les versions publiées de Zembil sur GitHub, et Zembil vérifie sa signature avant de la décompresser. Vous pouvez choisir d’installer les mises à jour vous-même : voir [Mises à jour](/docs/updates/).

**Comptes Claude**, uniquement si vous les avez activés dans Réglages → **Comptes Claude**. Zembil interroge alors Anthropic, avec la connexion propre à chaque compte enregistré :

- `api.anthropic.com` pour les limites d’usage et le forfait de chaque compte,
- `platform.claude.com` pour renouveler la connexion d’un compte enregistré qui n’est pas utilisé, quand son usage est mesuré ou avant que Zembil passe à ce compte.

Zembil ne renouvelle jamais la connexion qu’utilise Claude Code ; Claude Code s’en charge lui-même. Avec les comptes Claude désactivés, Zembil ne lit aucune connexion et n’envoie rien à Anthropic. Voir [Comptes Claude](/docs/claude-accounts/).

**Pages web et fichiers Markdown dans l’aperçu**, uniquement après un clic sur **Charger**. Un fichier HTML ou Markdown que vous ouvrez dans l’[aperçu](/docs/preview-card/) ne peut pas accéder à Internet de lui-même. Quand il fait appel à Internet, l’aperçu le signale, et **Charger** permet à cette seule page de récupérer ce qu’elle demande jusqu’à ce que vous fermiez l’aperçu ; un fichier Markdown ne récupère que ses images.

Tout le reste de ce que vous voyez dans Zembil, comme l’encoche, le tableau de bord et le reste de l’aperçu, est produit sur votre Mac.

## Ce que Zembil lit sur votre Mac

- **Ce qui tourne dans le terminal**, pour l’afficher et savoir ce que fait un onglet : le texte, la commande qui tourne, son dossier et le moment où elle se termine. Zembil démarre zsh avec une petite intégration à lui qui lui transmet ces informations ; vos propres fichiers zsh sont lus comme d’habitude et ne sont pas modifiés. Rien de tout cela n’est journalisé. Ce n’est écrit sur le disque que pour rouvrir vos onglets la fois suivante : voir « Vos onglets et ce qu’ils affichaient » plus bas.
- **Les fichiers de session des agents**, pour le [tableau de bord des agents](/docs/agents-dashboard/), et uniquement quand le tableau de bord est à l’écran : Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`) et Cursor Agent (`~/.cursor/chats`). Zembil n’en tire que des nombres : tokens, heures, noms de modèles, identifiants de session et dossiers de projet. Il ignore le texte de vos conversations : il n’est jamais décodé, stocké ni affiché.
- **La liste des processus en cours**, pour montrer quelles sessions d’agent tournent en ce moment et ce que consomment les commandes d’un onglet (CPU, mémoire).
- **Les fichiers et dossiers qui apparaissent dans le terminal**, quand vous pointez dessus : s’ils existent et de quel type ils sont, et pour la liste <kbd>⌘</kbd><kbd>Y</kbd>, quand ils ont été modifiés pour la dernière fois et au plus leurs 8 premiers Ko, pour distinguer le texte des autres fichiers. Le reste d’un fichier n’est lu que quand vous l’ouvrez dans l’[aperçu](/docs/preview-card/), avec, pour une page web ou un fichier Markdown, ce qu’il utilise : les fichiers du dossier de la page, ou les images que le texte cite. Voir [Chemins et liens intelligents](/docs/smart-paths/).
- **Avec les comptes Claude activés** : la connexion de Claude Code dans votre trousseau (ou dans `~/.claude/.credentials.json`, si Claude Code la garde là) et le compte avec lequel il est connecté dans `~/.claude.json`, pour enregistrer les comptes et, lors d’un changement ou d’une nouvelle connexion, les modifier.

## Votre presse-papiers

Ce que vous copiez vous-même, en sélectionnant du texte ou avec <kbd>⌘</kbd><kbd>C</kbd>, va tout de suite dans le presse-papiers. Un programme du terminal peut seulement le demander, même depuis un autre ordinateur par ssh, comme le font vim, tmux et Claude Code : Zembil vous montre le texte avec la question **Copier ce texte ?**, et rien n'est copié tant que vous n'avez pas cliqué sur **Copier**. Aucun programme ne peut lire votre presse-papiers à travers Zembil.

## Ce que Zembil conserve

| Quoi | Où |
|---|---|
| Vos réglages | `~/Library/Preferences/works.halil.zembil.plist` |
| Avec **Rouvrir les onglets à l’ouverture de Zembil** activé (il l’est au départ) : vos onglets et, entre le moment où Zembil quitte et sa prochaine ouverture, le texte qu’ils affichaient. Détails plus bas | `~/Library/Application Support/Zembil/Session` |
| L’index du tableau de bord : où en est la lecture de chaque fichier d’agent et ses chiffres, jamais de texte | `~/Library/Application Support/Zembil/agents-index.plist` |
| Avec les comptes Claude activés : noms, adresses e-mail, identifiants Anthropic du compte et de son organisation, nom de l’organisation, forfaits, mesures d’usage, fin de chaque connexion et ordre des comptes. Après une nouvelle connexion, aussi une courte empreinte à sens unique de la connexion que Claude Code avait avant ; elle ne permet de recréer aucune connexion. Le fichier ne contient jamais de connexion | `~/Library/Application Support/Zembil/accounts.json` |
| Avec les comptes Claude activés : l’historique des comptes (changements avec heure, raison et pourcentages), jamais une connexion | `~/Library/Application Support/Zembil/accounts-history.json` |
| Avec les comptes Claude activés : les connexions de vos comptes enregistrés, et des copies des connexions trouvées par Zembil qui n’appartenaient à aucun compte enregistré | Votre trousseau de session, un élément par connexion sous `works.halil.zembil.accounts` |
| Les clics sur les icônes de la barre des menus, pour diagnostiquer les problèmes de barre des menus : heures, positions à l’écran et décisions de Zembil, jamais un titre d’onglet, un chemin, un compte ou du texte saisi | `~/Library/Logs/Zembil/menubar.log`, 64 Ko au plus et un fichier plus ancien |
| Une copie d’une image que vous faites glisser dans le terminal depuis une autre app, comme un navigateur, pour que le programme du terminal puisse l’ouvrir | `ghostty-paste` dans votre dossier temporaire ; les copies de plus d’un jour disparaissent la prochaine fois que vous y faites glisser une image |
| Les mises à jour téléchargées, jusqu’à leur installation | `~/Library/Caches/works.halil.zembil` |
| Un fichier vide qui empêche une seconde copie de Zembil de démarrer | `~/Library/Application Support/Zembil/running.lock` |

macOS peut aussi garder un petit cache web pour la vérification des mises à jour dans `~/Library/HTTPStorages/works.halil.zembil`. Zembil écrit quelques lignes sur lui-même dans le journal système de macOS, comme son démarrage et la touche globale qu’il a prise, jamais ce qui se passe dans un shell.

### Vos onglets et ce qu’ils affichaient

**Rouvrir les onglets à l’ouverture de Zembil** dans Réglages → **Général** est activé au départ. Tant qu’il est activé, Zembil conserve dans `~/Library/Application Support/Zembil/Session` :

- **Vos onglets** : leur ordre et leurs divisions, le dossier de chaque volet, les noms que vous avez donnés aux onglets, et les volets où Claude Code tournait. Zembil l’écrit peu après chaque changement et au moment de quitter.
- **Ce qu’affichaient vos volets** : quand Zembil quitte, le texte de chaque volet, avec ses couleurs et tout ce que vous pouviez retrouver en remontant. C’est au plus les 10 000 dernières lignes (4 Mo) d’un volet et 32 Mo en tout. L’écran d’un programme qui occupe tout le volet, comme vim, est laissé de côté.

Ce texte peut contenir tout ce que vos commandes ont affiché, y compris un mot de passe ou une clé. Les fichiers ne sont pas chiffrés, mais seul votre compte utilisateur peut les lire, et le dossier reste en dehors des sauvegardes Time Machine.

À sa prochaine ouverture, Zembil affiche de nouveau le texte et supprime ces fichiers. La liste des onglets reste tant que l’interrupteur est activé.

Pour ne rien conserver de tout cela, désactivez l’interrupteur : Zembil supprime aussitôt les onglets et le texte. La question que pose Zembil quand vous quittez pendant que des commandes tournent contient le même interrupteur.

Pour supprimer tout ce que Zembil conserve, voir [Désinstaller](/docs/uninstall/).

## Ce site web

Ce site n’a ni cookies, ni traceurs, ni polices web, et il ne charge rien depuis d’autres serveurs. Là où le site montre une vidéo, le lecteur de YouTube ne se charge depuis `youtube-nocookie.com` que lorsque vous appuyez sur Lire.
