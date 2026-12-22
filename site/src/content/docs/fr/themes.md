---
title: Thèmes et apparence
description: Choisissez l’un des 40 thèmes, une police et le nom de vos onglets.
section: look
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/settings.md (Appearance); preview/Sources/SettingsKit/Model/ThemeCatalog.swift; preview/Sources/SettingsKit (Appearance section).
Pictures: settings-appearance (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): 40 themes, 28 dark and 12 light (ThemeCatalog + ThemeCatalog+More; dark = background luminance ≤ 0.4);
the closed gallery shows 8 dark and 4 light, a chosen theme from further down takes the last place of its group; default Wombat;
Palette.readable lifts colour 8 to 4:1 and the others to 3:1 (colour 0 stays); font list = installed fixed-pitch families, made once
when the settings are first opened (lazy settingsView); Size 11–20 pt (14), Line spacing 1.1–1.8 (1.4); tab titles SessionKit/TabTitle;
Background, Opacity, Corners and Text contrast are in the Panel section (PanelSection.swift): Blurred by default, Opacity 50–100 % (80 %),
Corners 14–34 pt (26), contrast warning below 7:1 (Contrast.comfortable); Reduce Transparency makes the sheet opaque (SheetView.effectiveMode).
-->

## Choisir un thème

Ouvrez les réglages (<kbd>⌘</kbd><kbd>,</kbd>, la roue dentée à droite de la rangée d’onglets, ou **Réglages** dans le panneau de Zembil dans la barre des menus) et allez dans **Apparence**. Chaque thème est un petit terminal en direct ; cliquez sur l’un d’eux et tous les onglets l’adoptent aussitôt. Wombat est le thème par défaut.

![Réglages → Apparence : la galerie de thèmes, puis la police, sa taille, l’interligne et le titre de l’onglet](/img/docs/fr/settings-appearance.webp "Réglages → Apparence")

La galerie montre d’abord douze thèmes : huit sombres sous **Sombre** et quatre clairs sous **Clair**. **Plus de thèmes** les affiche tous les 40, **Moins de thèmes** revient aux douze. Si vous avez choisi un thème plus bas dans la liste, il garde une place parmi les douze pour que vous voyiez toujours votre choix.

| | Thèmes |
|---|---|
| Sombres, les huit premiers | Wombat, Grafit, Nord, Gruvbox Dark, Tokyo Night, Catppuccin Mocha, Rosé Pine, Dracula |
| Sombres, sous Plus de thèmes | One Dark, Monokai Pro, GitHub Dark, Solarized Dark, Night Owl, Kanagawa, Everforest, Ayu Dark, Catppuccin Macchiato, Catppuccin Frappé, Rosé Pine Moon, Tokyo Night Storm, Monokai, Ayu Mirage, Material Ocean, SynthWave ’84, Cobalt2, Snazzy, Nightfox, Vesper |
| Clairs, les quatre premiers | Gün, Kâğıt, Gruvbox Light, Buz |
| Clairs, sous Plus de thèmes | Catppuccin Latte, GitHub Light, One Light, Solarized Light, Rosé Pine Dawn, Tokyo Night Day, Ayu Light, Everforest Light |

Grafit, Gün, Kâğıt et Buz sont propres à Zembil ; leurs noms signifient en turc graphite, jour, papier et glace. Les autres gardent les noms que leur ont donnés leurs créateurs.

## Clair et sombre

Le thème ne décide pas que des couleurs du terminal. Avec un thème clair, tout le panneau devient clair : la rangée d’onglets, les menus des onglets, le tableau de bord des agents et l’aperçu. La couleur d’accent des commandes est le bleu propre au thème : elle change donc aussi avec lui. Le panneau de Zembil dans la barre des menus fait exception : il suit l’apparence claire ou sombre de macOS, comme la barre des menus. Tout comme la fenêtre des réglages : elle est claire ou sombre selon le réglage de macOS, et seule la couleur d’accent de ses commandes vient du thème.

Les programmes écrivent souvent des remarques dans une couleur pâle que certains thèmes rendent presque invisible. Zembil éclaircit ces couleurs juste assez pour que vous puissiez les lire, et laisse le reste du thème tel que son créateur l’a dessiné.

## Police

Sous **Texte**, les polices défilent sous une loupe de verre, chacune écrite dans ses propres caractères. Faites-les glisser, faites défiler, utilisez les flèches ou cliquez sur une carte ; la police qui s’arrête sous la loupe est celle que vous utilisez. La liste contient les polices à chasse fixe installées sur votre Mac. Zembil la lit la première fois que vous ouvrez les réglages : une police installée plus tard apparaît après avoir quitté puis rouvert Zembil.

| Curseur | Plage | Par défaut |
|---|---|---|
| **Taille** | De 11 à 20 pt | 14 pt |
| **Interligne** | De 1,1 à 1,8 fois la taille de la police | 1,4 |

Faites glisser un curseur, ou cliquez sur son nombre et saisissez une valeur. Double-cliquez sur un curseur pour revenir à sa valeur par défaut.

## Titre de l’onglet

Sous **Titre de l’onglet**, vous choisissez comment s’appelle un onglet que vous n’avez pas nommé vous-même. L’exemple à droite de la légende montre le choix sur un onglet où tourne `claude`.

| Choix | L’onglet affiche |
|---|---|
| **Automatique** (par défaut) | Le sujet de la session d’un agent, ou ce qui y tourne d’autre, par son propre titre ou sa commande ; le dossier quand rien ne tourne |
| **Dossier** | Le nom du dossier |
| **Chemin** | Le chemin du dossier, raccourci par la gauche quand la place manque |
| **Programme** | La commande et le dossier, comme `pnpm dev · web` ; le dossier seul quand rien ne tourne |

Quand deux onglets auraient le même titre, Zembil ajoute une partie du chemin du dossier pour les distinguer. Un nom que vous donnez vous-même à un onglet l’emporte toujours : [Renommer un onglet](/docs/tabs/#renommer-un-onglet).

## Arrière-plan et opacité

La part de votre bureau visible à travers le panneau ne se règle pas dans **Apparence** mais dans Réglages → **Panneau** : **Arrière-plan** (**Verre**, **Flou** ou **Opaque**) et **Opacité**, avec **Contraste du texte** en dessous. Voir [Arrière-plan et opacité](/docs/panel/#arrière-plan-et-opacité).

Un thème clair sur un bureau sombre, ou l’inverse, peut rendre le texte difficile à lire quand le panneau laisse beaucoup passer. **Contraste du texte** vous avertit alors.

> [!TIP]
> Si vous activez Réduire la transparence dans Réglages Système → Accessibilité → Affichage, le panneau est opaque quel que soit votre choix.
