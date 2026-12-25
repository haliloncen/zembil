---
title: L’aperçu
description: Regardez un fichier sans quitter le terminal, et faites une modification rapide.
section: terminal
order: 5
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/smartcard.md ("Films and sounds", "PDF and web pages", "Markdown", "Every file in Finder"); preview/Sources/SmartCardKit; preview/Sources/MarkdownKit; preview/Sources/smart-demo/main.swift.
Pictures: smart-card (how to make them: site/PICTURES.md).
-->

Quand une commande ou un agent affiche le nom d’un fichier, vous pouvez regarder son contenu sans quitter le terminal. L’aperçu s’ouvre dans le panneau, à côté du nom sur lequel vous avez cliqué. Il ne cache jamais ce nom et ne change jamais la taille du terminal.

## Ouvrir l’aperçu

- <kbd>⌘</kbd> + clic sur un fichier affiché par une commande : code source, texte, Markdown, tableau, log. (Les images et les PDF s’ouvrent plutôt dans Aperçu, et les liens web dans votre navigateur.)
- Un dossier s’ouvre dans le Finder avec <kbd>⌘</kbd> + clic. Pour voir son contenu dans l’aperçu, faites <kbd>⌥</kbd><kbd>⌘</kbd> + clic. Ou réglez **⌘ + clic sur dossier** sur **Affiche l’aperçu** dans Réglages → **Liens intelligents**, et un simple <kbd>⌘</kbd> + clic affiche l’aperçu.
- <kbd>⌘</kbd> + clic droit sur un fichier ou un dossier, puis choisissez **Coup d’œil**. (Pour les images et les PDF, ce menu propose plutôt **Ouvrir dans Aperçu**.)
- <kbd>⌘</kbd><kbd>Y</kbd> liste tous les chemins et liens à l’écran. Appuyez sur <kbd>Space</kbd> pour voir celui qui est choisi dans l’aperçu.

![L’aperçu à côté du terminal, avec un fichier TypeScript et les boutons Modifier et VS Code dans son en-tête](/img/docs/fr/smart-card.webp "L’aperçu")

Comment les chemins sont trouvés et vérifiés, et les indices que vous voyez en pointant dessus : [Chemins et liens intelligents](/docs/smart-paths/).

## Ce que montre l’aperçu

| Fichier | Dans l’aperçu |
|---|---|
| Code et texte | Le texte avec les numéros de ligne, le code en couleur. Quand la commande a indiqué une ligne (`app.ts:45`), cette ligne est repérée. |
| Markdown | **Rendu** l’affiche mis en forme ; vous pouvez faire défiler et sélectionner le texte. **Source** affiche le texte. Un fichier Markdown de plus de 2 Mo s’ouvre en texte. |
| CSV et TSV | **Rendu** affiche un tableau, jusqu’à 1 000 lignes. **Source** affiche le texte. |
| Fichiers de plus de 12 Mo | Les 5 000 dernières lignes, ou les 5 000 lignes autour de la ligne indiquée. En lecture seule. |
| Images | L’image, à la largeur de l’aperçu. |
| Vidéo et audio | Un lecteur avec un bouton de lecture, le temps, une barre pour se déplacer d’un clic ou en glissant, et un bouton pour couper le son. Rien ne démarre tant que vous ne lancez pas la lecture. |
| PDF | Les pages, que vous pouvez faire défiler et agrandir, et dont vous pouvez sélectionner le texte. Les liens web s’ouvrent dans votre navigateur. Un PDF verrouillé demande son mot de passe. |
| Pages web (HTML) | **Rendu** affiche la page, avec ses boutons, formulaires et scripts qui fonctionnent. **Source** affiche le texte. |
| Documents Office et autres fichiers | Un aperçu de Coup d’œil de macOS. |
| Dossiers | Les 12 éléments les plus récents avec leur taille et leur âge, puis combien il en reste. Les fichiers cachés sont omis. Double-cliquez sur un élément pour l’ouvrir dans le même aperçu. |

L’aperçu reprend le thème et la police de votre terminal.

Certains aperçus sont dessinés hors de Zembil, par une extension Coup d’œil de macOS ou d’une autre app, par exemple pour les polices, les archives ou les fichiers 3D. Vous ne pouvez pas les faire défiler ici. Si vous essayez, l’aperçu affiche **Défilement impossible ici · Afficher dans le Finder** : cliquez sur **Afficher dans le Finder** dans l’en-tête de l’aperçu et ouvrez le fichier de là.

## Vidéo et audio

Cliquez sur le bouton de lecture ou sur l’image pour lancer la lecture, et de nouveau pour la mettre en pause. Une fois que l’aperçu a les touches, <kbd>Space</kbd> lance la lecture ou la met en pause, <kbd>←</kbd> et <kbd>→</kbd> reculent et avancent de 5 secondes, et <kbd>M</kbd> coupe le son.

Une vidéo ne continue jamais quand vous ne la voyez pas. Quand vous masquez le panneau, elle se met en pause, et vous la retrouvez au même endroit quand le panneau revient. Fermer l’aperçu l’arrête, passer à un autre onglet aussi.

Les formats que macOS ne sait pas lire, comme WebM et MKV, s’affichent dans un aperçu de Coup d’œil.

## Markdown

Zembil dessine lui-même les fichiers Markdown. Le texte défile avec la molette de la souris et le trackpad et, une fois que l’aperçu a les touches, avec les touches indiquées plus bas.

- **Les images** de votre Mac que le texte cite s’affichent à leur place. Pour les images sur Internet, l’aperçu affiche **Cette page charge du contenu depuis Internet** ; tant que vous ne cliquez pas sur **Charger**, vous voyez leur description à la place.
- **Les liens** vers des adresses web s’ouvrent dans votre navigateur. Un lien vers un autre fichier de votre disque s’ouvre dans l’aperçu.
- **Les blocs de code** qui indiquent leur langage sont en couleur. Les diagrammes, comme Mermaid, et les formules ne sont pas dessinés : vous voyez leur code.
- **La recherche de texte** avec <kbd>⌘</kbd><kbd>F</kbd> marche dans **Source**.

## Pages web

Un fichier HTML de votre disque fonctionne dans l’aperçu comme dans un navigateur : vous pouvez cliquer sur ses boutons, remplir ses formulaires et lire ses vidéos. Quand la commande a indiqué une ligne (`index.html:42`), l’aperçu s’ouvre à cette ligne dans **Source**.

- **Rien ne vient d’Internet sans votre accord.** Quand une page fait appel à Internet, l’aperçu affiche **Cette page charge du contenu depuis Internet** et ne charge rien tant que vous ne cliquez pas sur **Charger**. Une page ne peut lire que les fichiers de son propre dossier.
- **Les liens** vers des adresses web s’ouvrent dans votre navigateur. Un lien vers un autre fichier de votre disque s’ouvre dans l’aperçu.
- **Touches** : cliquez dans la page et elle prend les touches, pour que vous puissiez écrire dans ses champs. <kbd>Esc</kbd> ferme l’aperçu.

## Taille, retour à la ligne et position

- **Largeur** : une carte de texte ou de code s’ouvre aussi large que l’exigent les plus longues lignes du fichier, jusqu’à environ trois quarts du terminal. Les images, dossiers et tableaux gardent leur propre taille.
- **Lignes longues** : le bouton rond à flèche de retour dans l’en-tête, ou <kbd>⌥</kbd><kbd>Z</kbd> une fois que la carte a le clavier, désactive et réactive le retour à la ligne. Sans retour à la ligne, les longues lignes restent entières et vous faites défiler horizontalement. Zembil retient votre choix pour la carte suivante.
- **Taille** : faites glisser n’importe quel bord ou coin de la carte. Une carte de texte ou de code que vous avez redimensionnée garde cette taille pour les suivantes jusqu’à ce que vous quittiez Zembil.
- **Position** : faites glisser la carte par son en-tête (pas par ses boutons) pour la déplacer. Elle reste là tant qu’elle est ouverte ; la carte suivante se place de nouveau à côté de son nom.

## La saisie reste dans le terminal

L’aperçu ne prend aucune touche tant que vous ne cliquez pas dessus. D’ici là, tout ce que vous tapez va au programme du terminal, comme avant, et l’en-tête de l’aperçu affiche **Touches au terminal**. Un aperçu ne prend donc jamais une touche que Claude Code ou votre shell attendait.

Cliquez sur l’aperçu et son en-tête affiche **Espace · Échap ferme**, ou **Espace lit · Échap ferme** pour une vidéo ou un son. (Un aperçu étroit n’a pas la place pour ces mots.) Les touches sont maintenant à l’aperçu. Tant que vous ne modifiez pas, elles font ceci :

| Touches | Effet |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> <kbd>Page Up</kbd> <kbd>Page Down</kbd> <kbd>Home</kbd> <kbd>End</kbd> | Faire défiler |
| <kbd>⌘</kbd><kbd>F</kbd> | Rechercher du texte dans le fichier |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Copier, tout sélectionner |
| <kbd>⌥</kbd><kbd>Z</kbd> | Activer ou désactiver le retour à la ligne |
| <kbd>⌘</kbd><kbd>O</kbd> | Ouvrir le fichier dans votre éditeur |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Afficher le fichier dans le Finder |
| <kbd>Space</kbd> ou <kbd>Esc</kbd> | Fermer l’aperçu (pour une vidéo ou un son, <kbd>Space</kbd> lance la lecture ou la met en pause) |
| <kbd>Return</kbd> ou une lettre | Fermer l’aperçu et transmettre la touche au programme |
| <kbd>⌘</kbd><kbd>W</kbd> | Fermer l’aperçu (pas l’onglet) |

## L’ouvrir ailleurs

Les boutons de l’en-tête de l’aperçu dépendent du fichier :

- **VS Code** (<kbd>⌘</kbd><kbd>O</kbd>) ouvre le fichier dans votre éditeur, à la ligne. Le bouton garde ce nom, mais il ouvre l’éditeur choisi sous **Éditeur pour ⌘O** dans Réglages → **Liens intelligents**.
- **Ouvrir dans Aperçu** pour les images et les PDF.
- **Ouvrir dans le navigateur** pour les pages web.
- **Afficher dans le Finder** (<kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd>) pour tous les fichiers et dossiers : un bouton qui porte ces mots, ou le bouton rond avec un dossier à côté de **✕**.
- **✕** ferme l’aperçu.

Dans un aperçu étroit, les boutons affichent des symboles au lieu de mots. Placez le pointeur sur un bouton pour lire ce qu’il fait.

## Modifier et enregistrer

Pour une correction rapide, pas besoin d’éditeur :

1. Cliquez sur **Modifier**, ou double-cliquez sur une ligne. Le curseur va à cette ligne.
2. Tapez. Un point à côté du nom du fichier signale des modifications non enregistrées.
3. Appuyez sur <kbd>⌘</kbd><kbd>S</kbd> ou cliquez sur **Enregistrer**.

<kbd>⌘</kbd><kbd>Z</kbd> annule et <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> rétablit. Rien n’est enregistré tant que vous n’appuyez pas sur <kbd>⌘</kbd><kbd>S</kbd>. <kbd>Esc</kbd> arrête la modification, et demande d’abord si quelque chose n’est pas enregistré.

Les fichiers de plus de 12 Mo sont en lecture seule.

## Quand un agent modifie le fichier

Les agents écrivent souvent dans le fichier que vous regardez. L’aperçu suit :

- **Aucune modification non enregistrée :** l’aperçu suit le fichier sur le disque et fait clignoter la première ligne modifiée (**Mis à jour · ligne 12**).
- **Modifications non enregistrées :** l’aperçu affiche **Modifié sur le disque** et propose **Recharger**. Recharger charge la nouvelle version, et <kbd>⌘</kbd><kbd>Z</kbd> rétablit vos propres modifications si vous les voulez.
- **Vous appuyez quand même sur Enregistrer :** Zembil n’écrase pas le fichier plus récent. L’aperçu affiche **Non enregistré : version plus récente sur le disque**. Rechargez, puis refaites votre modification.
- **Le fichier a été supprimé ou déplacé :** l’aperçu affiche **Le fichier a disparu**.

Un fichier Markdown mis en forme, une page web, un PDF ou une vidéo qui a changé affiche sa nouvelle version et reste au même endroit.

Les fichiers de plus de 12 Mo ne sont pas suivis. Rouvrez l’aperçu pour voir les nouvelles lignes.

## Fermer l’aperçu

- Une fois que l’aperçu a les touches, appuyez sur <kbd>Esc</kbd> ou <kbd>⌘</kbd><kbd>W</kbd>. (Avant que vous cliquiez sur l’aperçu, <kbd>⌘</kbd><kbd>W</kbd> ferme le volet, comme d’habitude.)
- Cliquez sur **✕**.
- Cliquez n’importe où dans le terminal en dehors de l’aperçu. Ce clic ferme seulement l’aperçu ; le programme ne le reçoit pas.

Si vous avez des modifications non enregistrées, l’aperçu demande d’abord : **Modifications non enregistrées**, avec **Enregistrer**, **Abandonner** et **Annuler**. <kbd>Return</kbd> enregistre, <kbd>Esc</kbd> annule. Zembil demande la même chose avant que vous fermiez le volet ou l’onglet d’où vient le fichier, et avant de quitter.

Masquer le panneau conserve l’aperçu et vos modifications. Ils sont de retour quand le panneau redescend, et une vidéo en cours de lecture est alors en pause.
