---
title: Chemins et liens intelligents
description: Ouvrez avec ⌘ + clic les fichiers, dossiers et liens qui apparaissent dans le terminal.
section: terminal
order: 4
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/smart.md; docs/v2/smartcard.md (the ⌘Y list); preview/Sources/SmartKit (SmartKitStrings,
SmartRouter, SmartScope, Editors); preview/Sources/SettingsKit/Sections/GeneralSection.swift (SmartLinksRow, SmartChoiceRows).
Pictures: smart-list, settings-smart-links (how to make them: site/PICTURES.md).
-->

Les commandes et les agents affichent sans cesse des noms de fichiers, des dossiers et des adresses web. Dans Zembil, vous pouvez les ouvrir là où ils sont, avec <kbd>⌘</kbd>. Sans <kbd>⌘</kbd>, rien ne change : chaque clic et chaque touche vont au programme du terminal, comme avant.

## ⌘ + clic sur un chemin ou un lien

Maintenez <kbd>⌘</kbd> et placez le pointeur sur un chemin ou une adresse web. Zembil vérifie que le fichier ou le dossier existe vraiment, puis le repère : une teinte avec un soulignement, le pointeur devient une main, et une petite pastille en fin de ligne affiche le chemin complet et ce que fera un clic. Un texte qui ressemble seulement à un chemin, ou un fichier absent, n’est pas repéré.

Cliquez dessus, toujours en maintenant <kbd>⌘</kbd> :

| Ce que vous cliquez | Ce qui se passe |
|---|---|
| Un lien web (http ou https) | Il s’ouvre dans votre navigateur en arrière-plan : vous restez dans le terminal. |
| Une image ou un PDF | Il s’ouvre dans Aperçu. |
| Un dossier | Il s’ouvre dans le Finder (vous pouvez changer cela, voir [Dossiers](#dossiers)). |
| Tout autre fichier | Il s’ouvre dans l’[aperçu](/docs/preview-card/), à l’intérieur du terminal. |
| Une app, un programme ou un paquet de projet comme `.xcodeproj` | Il est seulement affiché dans le Finder, jamais lancé. |
| Un lien d’un autre type | Zembil demande d’abord : « Ouvrir ce lien ? », avec l’adresse et l’app qui l’ouvrirait. |

Un lien web demande aussi d’abord quand son adresse pourrait vous tromper : elle contient un nom d’utilisateur ou un mot de passe, son nom utilise des lettres qui se ressemblent, ou le texte affiché nomme un autre site que celui qu’il ouvre.

Les liens qui peuvent exécuter du code, comme `javascript:` ou `smb:`, ne s’ouvrent jamais : la pastille affiche « non ouvert : ce type de lien peut exécuter du code ».

Zembil trouve les chemins sous de nombreuses formes : avec un numéro de ligne (`src/app.ts:12:3`), entre guillemets ou en Markdown, coupés sur deux lignes, les adresses `file://`, et les chemins `a/` et `b/` d’un diff git. Les chemins relatifs sont cherchés depuis le dossier où se trouve votre shell, et depuis le dossier du programme qui y tourne.

## Ouvrir un fichier dans votre éditeur

Maintenez <kbd>⌘</kbd> au-dessus d’un fichier et appuyez sur <kbd>O</kbd> (<kbd>⌘</kbd><kbd>O</kbd>). Le fichier s’ouvre dans votre éditeur, à la ligne indiquée par le terminal.

Zembil connaît Visual Studio Code, Cursor, Zed, Sublime Text, Nova, BBEdit, Xcode et TextEdit. Il utilise celui que vous avez choisi sous **Éditeur pour ⌘O** dans Réglages → **Liens intelligents** ; si celui-ci n’est pas installé, le premier de cette liste qui l’est. TextEdit ouvre le fichier sans aller à la ligne.

Sur un lien, <kbd>⌘</kbd><kbd>O</kbd> va au programme du terminal comme d’habitude.

## Le menu : ⌘ + clic droit

Maintenez <kbd>⌘</kbd> et faites un clic droit sur un chemin ou un lien repéré pour afficher son menu. Ce qu’il propose dépend de ce que vous avez cliqué :

- **Un fichier** : **Coup d’œil** (l’aperçu), **Ouvrir dans Visual Studio Code à la ligne 12** (avec le nom de votre éditeur, et la ligne quand le terminal en a indiqué une), **Afficher dans le Finder**, **Copier le chemin**
- **Un dossier** : **Coup d’œil**, **Ouvrir dans le Finder**, **Nouvel onglet ici**, **Copier le chemin**
- **Une image ou un PDF** : **Ouvrir dans Aperçu**, **Afficher dans le Finder**, **Copier le chemin**
- **Une app** : **Afficher dans le Finder**, **Copier le chemin**
- **Un lien** : **Ouvrir dans le navigateur**, **Copier le lien**

Si vous avez sélectionné du texte, **Copier** vient en premier. Utilisez les flèches et <kbd>Return</kbd> pour choisir, <kbd>Esc</kbd> pour fermer. Un simple clic droit, sans <kbd>⌘</kbd>, affiche toujours le menu habituel du terminal.

## Tout ce qui est à l’écran : ⌘Y

<kbd>⌘</kbd><kbd>Y</kbd> liste tous les fichiers, dossiers et liens à l’écran, sur le bord droit du terminal, sous **À l’écran**. Les fichiers et dossiers modifiés dans les 10 dernières minutes viennent en premier sous **Modifiés à l’instant**, puis **Autres**, puis **Liens**.

- <kbd>↑</kbd> et <kbd>↓</kbd> parcourent la liste.
- <kbd>Space</kbd> affiche ou masque un aperçu du fichier choisi à côté de la liste.
- <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> affiche le fichier choisi dans le Finder.
- <kbd>Return</kbd> fait l’action principale : les fichiers de code et de texte s’ouvrent dans votre éditeur, les images et les PDF dans Aperçu, les liens dans votre navigateur, et les dossiers et autres fichiers sont affichés dans le Finder.
- <kbd>Esc</kbd> ou de nouveau <kbd>⌘</kbd><kbd>Y</kbd> ferme la liste. Taper une lettre la ferme aussi, et la lettre va au programme.

![La liste À l’écran sur le bord droit du terminal, avec les fichiers et liens trouvés à l’écran](/img/docs/fr/smart-list.webp "La liste ⌘Y")

## Via ssh et dans d’autres programmes

Zembil vérifie les chemins sur votre Mac : il est donc prudent là où ils peuvent appartenir à un autre ordinateur.

- **ssh, mosh, et, kubectl, docker, podman, orb et limactl** : seuls les liens web sont repérés, et la pastille nomme le programme, par exemple « ssh · liens uniquement ». Les chemins y sont sur l’autre machine. Il en va de même quand votre shell indique que son dossier est sur un autre ordinateur.
- **tmux** : seuls les chemins complets (`/…` et `~/…`) sont repérés, car Zembil ne peut pas savoir dans quel dossier se trouve un volet tmux.
- **Autres programmes au premier plan**, comme vim ou psql : les chemins sont repérés avec « local : » dans la pastille, pour rappeler qu’ils ont été trouvés sur ce Mac.

Les dossiers sur des disques réseau ne sont jamais vérifiés : les chemins qui s’y trouvent ne sont donc pas repérés. Un disque lent ne bloque jamais le terminal : Zembil abandonne une vérification qui prend trop de temps.

## Indices au survol

Quand le pointeur reste un instant sur un chemin ou un lien sans <kbd>⌘</kbd>, Zembil le souligne d’un trait pointillé. Les premières fois, il affiche aussi une petite astuce, comme « ⌘ + clic pour un aperçu · ⌘O ouvre dans votre éditeur » ou « ⌘ + clic pour ouvrir dans le Finder ». Après les cinq premières astuces d’un type, vous en voyez au plus une par jour, et une fois que vous avez utilisé ⌘ + clic sur ce type, son astuce s’arrête. Rien d’autre ne change : le pointeur et le programme se comportent comme avant.

Choisissez ce que vous voyez dans Réglages → **Liens intelligents** → **Indices au survol** :

- **Désactivé** : aucun indice.
- **Trait seul** : le trait pointillé, sans astuce.
- **Trait et astuce** (par défaut).

## Dossiers

Réglages → **Liens intelligents** → **⌘ + clic sur dossier** détermine ce que fait un ⌘ + clic sur un dossier :

- **Ouvre dans le Finder** (par défaut) : le dossier s’ouvre dans une fenêtre du Finder. Pour voir plutôt le dossier dans l’aperçu, faites <kbd>⌥</kbd><kbd>⌘</kbd> + clic dessus.
- **Affiche l’aperçu** : le contenu du dossier s’affiche dans l’[aperçu](/docs/preview-card/), à l’intérieur du terminal.

Un lien symbolique vers un dossier, comme `/tmp`, compte comme un dossier.

![La section Liens intelligents des réglages, avec Chemins et liens intelligents activé, Indices au survol, ⌘ + clic sur dossier et Éditeur pour ⌘O](/img/docs/fr/settings-smart-links.webp "Réglages → Liens intelligents")

## Désactiver

Désactivez **Chemins et liens intelligents** dans Réglages → **Liens intelligents**. Le terminal se comporte alors exactement comme sans cette fonction : <kbd>⌘</kbd> ne repère rien, <kbd>⌘</kbd><kbd>O</kbd> et <kbd>⌘</kbd><kbd>Y</kbd> vont au programme, et aucun indice ne s’affiche.
