---
title: Réglages
description: Ouvrez les réglages, repérez-vous dedans et transférez-les sur un autre Mac.
section: app
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/settingswindow.md; docs/v2/settings.md; preview/Sources/SettingsKit; preview/Sources/LoginItemKit; preview/Sources/LocaleKit.
Pictures: settings-general (how to make them: site/PICTURES.md).
-->

Les réglages de Zembil s’ouvrent dans une fenêtre à part, avec les sections dans une barre latérale à gauche. Il n’y a pas de bouton Enregistrer : chaque changement s’applique aussitôt, et vous le voyez pendant que vous le faites.

## Ouvrir les réglages

- Appuyez sur <kbd>⌘</kbd><kbd>,</kbd> quand le panneau est descendu.
- Ou cliquez sur la roue dentée dans la barre du haut du panneau.
- Ou cliquez sur l’icône de Zembil dans la barre des menus et choisissez **Réglages**.

La fenêtre des réglages est indépendante : l’ouvrir ne fait pas descendre le panneau, et le panneau se cache et revient selon ses propres règles pendant que la fenêtre reste ouverte. La fenêtre s’ouvre sur l’écran où vous travaillez, sur la dernière section choisie, et garde sa taille. Zembil n’a toujours pas d’icône dans le Dock : si la fenêtre passe derrière d’autres apps, la roue dentée, <kbd>⌘</kbd><kbd>,</kbd> ou **Réglages** la ramènent au premier plan.

Fermez-la avec son bouton rouge, <kbd>⌘</kbd><kbd>W</kbd> ou <kbd>Esc</kbd>. La fenêtre est claire ou sombre selon le réglage de votre Mac ; la couleur d’accent des commandes vient du thème de votre terminal.

## Les sections

Cliquez sur une section dans la barre latérale, déplacez-vous avec les flèches, ou appuyez sur <kbd>⌘</kbd><kbd>1</kbd> à <kbd>⌘</kbd><kbd>9</kbd> :

| ⌘ | Section | Contenu | Pour en savoir plus |
|---|---|---|---|
| ⌘1 | **Apparence** | Thème, police, taille du texte, interligne, titre de l’onglet | [Thèmes et apparence](/docs/themes/) |
| ⌘2 | **Panneau** | Position, taille, coins, arrière-plan, opacité | [Le panneau](/docs/panel/) |
| ⌘3 | **Raccourcis** | La touche globale et les raccourcis propres à l’app | [La touche globale](/docs/global-key/), [Raccourcis clavier](/docs/shortcuts/) |
| ⌘4 | **Encoche** | Ce qu’affiche l’îlot, les mascottes | [L’encoche et les mascottes](/docs/notch/) |
| ⌘5 | **Sons** | Un son pour chaque événement, le volume | [Sons](/docs/sounds/) |
| ⌘6 | **Liens intelligents** | Chemins et liens intelligents, indices, ⌘-clic sur un dossier, l’éditeur pour ⌘O | [Chemins et liens intelligents](/docs/smart-paths/) |
| ⌘7 | **Comptes Claude** | Changement de compte, les cartes des comptes, l’élément de la barre des menus, le changement automatique et ses règles | [Comptes Claude](/docs/claude-accounts/) |
| ⌘8 | **Général** | Langue, ouverture avec la session | Plus bas |
| ⌘9 | **À propos** | Version, mises à jour et remerciements | [Mises à jour](/docs/updates/) |

En bas de la barre latérale, visibles depuis chaque section : **Exporter** et **Importer** (voir plus bas), et **Visite**, qui relance la visite guidée.

> [!TIP]
> <kbd>Tab</kbd> passe d’une commande à l’autre. Sur un curseur, les flèches le déplacent, un double-clic le remet à sa valeur de départ, et un clic sur son nombre vous permet d’en saisir un.

## Général

![La section Général de la fenêtre des réglages, avec Langue et Ouvrir avec la session](/img/docs/fr/settings-general.webp "Réglages → Général")

- **Langue** : **Système** suit la langue de votre Mac, ou choisissez l’une des 20 langues de Zembil. La nouvelle langue s’affiche à la prochaine ouverture de Zembil : Zembil ne redémarre jamais tout seul, car quitter arrêterait les commandes en cours dans vos onglets.
- **Ouvrir avec la session** : démarrer Zembil à l’ouverture de votre session sur le Mac. Voir plus bas.

Les choix de mise à jour ne sont pas ici mais dans **À propos** : voir [Mises à jour](/docs/updates/).

## Ouvrir avec la session

Activez **Ouvrir avec la session**, et Zembil démarre à l’ouverture de votre session sur le Mac. Il démarre discrètement : rien n’apparaît à l’écran, son icône attend dans la barre des menus, et <kbd>F1</kbd> fonctionne comme d’habitude. L’interrupteur est désactivé tant que vous ne l’activez pas.

L’interrupteur montre ce que dit macOS, pas un réglage propre à Zembil. Si vous retirez Zembil des éléments d’ouverture dans Réglages Système, l’interrupteur se désactive aussi ici.

Parfois, macOS veut d’abord que vous autorisiez un élément d’ouverture. L’interrupteur reste alors activé et affiche **En attente de votre autorisation dans Réglages Système.** Cliquez sur **Ouvrir les éléments d’ouverture…** et autorisez Zembil dans la liste qui s’ouvre. La ligne disparaît dès que macOS signale l’autorisation.

Si macOS refuse la modification, une ligne avec un signe d’avertissement affiche **Ajout aux éléments d’ouverture impossible.** ou **Retrait des éléments d’ouverture impossible.** Réessayez l’interrupteur.

## Transférer vos réglages sur un autre Mac

Tous vos réglages tiennent dans un petit fichier que vous pouvez emporter sur un autre Mac, ou garder comme sauvegarde.

**Exporter :**

1. Cliquez sur **Exporter** en bas de la barre latérale des réglages.
2. Choisissez où enregistrer le fichier. Zembil propose un nom avec la date du jour, comme `Réglages Zembil 2026-12-18.json`.

**Importer :**

1. Sur l’autre Mac, cliquez sur **Importer** et choisissez le fichier. Ou faites glisser le fichier depuis le Finder sur les réglages : le bord s’allume et le bas affiche **Déposez le fichier de réglages**.
2. Lire le fichier ne change encore rien. Une carte montre ce que le fichier changerait, comme **Thème** Wombat → Nord, et tout ce qui ne peut pas être utilisé sur ce Mac.
3. Cliquez sur **Appliquer** pour reprendre les réglages du fichier, ou sur **Annuler** pour tout laisser tel quel. Fermer les réglages annule aussi.

Après **Appliquer**, la carte indique combien de réglages ont changé, et **Annuler** reste disponible 20 secondes. Il ne rétablit que ce que le fichier a changé : un réglage que vous avez modifié à la main ensuite reste où vous l’avez mis.

Le fichier contient vos réglages et rien sur vous : ni dossiers, ni noms d’onglets, ni nom de votre Mac.

> [!NOTE]
> Quand il manque sur l’autre Mac quelque chose que le fichier nomme, ce réglage reste tel quel et la carte le signale. Par exemple une police qui n’y est pas installée, un son absent de ce Mac, ou une touche globale que le système ne donne pas à Zembil.

Zembil ne lit que ses propres fichiers de réglages. Il refuse un fichier qui n’en est pas un (« Ce n’est pas un fichier de réglages Zembil. ») ou qui dépasse 1 Mo. Un fichier d’une version plus récente de Zembil fonctionne aussi : les réglages connus de cette version sont lus, et les autres ignorés.

## Ce qui ne voyage pas

Certaines choses appartiennent à un Mac et y restent :

- **Langue**
- **Ouvrir avec la session**
- Vos comptes Claude enregistrés et leur ordre. Les réglages des comptes eux-mêmes, comme les règles du changement auto, voyagent bien.
- Les choix de mise à jour dans **À propos**
