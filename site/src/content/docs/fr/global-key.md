---
title: La touche globale
description: Affichez et masquez Zembil depuis n’importe quelle app avec F1, ou choisissez une autre touche.
section: start
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/hotkey.md; preview/Sources/HotKeyKit (GlobalHotKey, HotKeyCombo, HotKeyCapture,
HotKeyLaunch, HotKeyKitStrings); preview/Sources/SettingsKit/Sections/ShortcutSection.swift; TerminalPreview/AppController+HotKey.swift.
Pictures: settings-shortcuts (how to make them: site/PICTURES.md).
-->

Zembil a une touche qui fonctionne partout : <kbd>F1</kbd>. Appuyez dessus dans n’importe quelle app et le panneau du terminal descend du haut de l’écran. Appuyez de nouveau et le panneau disparaît.

## Appuyez sur F1

<kbd>F1</kbd> affiche le panneau s’il est masqué et le masque s’il est affiché. Elle fonctionne quelle que soit l’app au premier plan.

La touche ne demande aucune autorisation : Zembil ne demande ni l’accès Accessibilité ni la Surveillance de l’entrée. Elle continue aussi de fonctionner quand une autre app a un champ de mot de passe ouvert, alors que macOS cache le clavier à la plupart des apps.

Le panneau de la barre des menus vous rappelle la touche sous le nom de Zembil (« **F1** affiche et masque »), et le menu classique l’indique après **Afficher le panneau**, comme dans « Afficher le panneau (F1) ». Voir [La barre des menus](/docs/menu-bar/).

> [!NOTE]
> Tant que <kbd>F1</kbd> est la touche de Zembil, l’app au premier plan ne la reçoit pas. Certaines apps utilisent <kbd>F1</kbd> pour l’aide. Si vous en avez besoin là, choisissez une autre touche (voir plus bas).

## F1 change la luminosité à la place

Sur beaucoup de claviers Mac, la rangée du haut règle la luminosité, le volume, etc., et les touches F demandent <kbd>fn</kbd>. Vous pouvez faire l’un ou l’autre :

- Appuyer sur <kbd>fn</kbd><kbd>F1</kbd>. Sur les claviers récents, <kbd>fn</kbd> est la touche avec le globe.
- Ou faire en sorte que la rangée du haut envoie les touches F : Réglages Système → Clavier → **Raccourcis clavier…** → **Touches de fonction**, puis activez **Utiliser les touches F1, F2, etc. comme des touches de fonction standard**.

Quand votre Mac a besoin de <kbd>fn</kbd>, les réglages de Zembil l’indiquent sous la touche : « Sur ce Mac, appuyez avec fn ».

## Choisir une autre touche

1. Ouvrez les réglages : <kbd>⌘</kbd><kbd>,</kbd> quand le panneau est descendu, ou **Réglages** dans le panneau de la barre des menus.
2. Allez dans **Raccourcis**.
3. Sous **Afficher et masquer le panneau**, cliquez sur la grande touche (« Cliquez pour modifier »).
4. Quand elle affiche « Appuyez sur le nouveau raccourci », appuyez sur les touches de votre choix.

La nouvelle touche fonctionne aussitôt et elle est conservée.

![La section Raccourcis des réglages : la grande touche F1 sous Afficher et masquer le panneau, et en dessous la liste des raccourcis propres à l’app](/img/docs/fr/settings-shortcuts.webp "Réglages → Raccourcis")

Les touches utilisables :

- **F1 à F20** fonctionnent seules, ou avec <kbd>⌘</kbd>, <kbd>⌥</kbd>, <kbd>⌃</kbd> ou <kbd>⇧</kbd>.
- **Toute autre touche** a besoin de <kbd>⌘</kbd>, <kbd>⌥</kbd> ou <kbd>⌃</kbd>, par exemple <kbd>⌃</kbd><kbd>⌥</kbd><kbd>Space</kbd>. Une touche comme une lettre ou <kbd>Space</kbd>, seule ou avec seulement <kbd>⇧</kbd>, empêcherait de taper cette touche partout ; Zembil la refuse donc, par exemple : « Espace ne fonctionne pas seule ; ajoutez ⌘, ⌥ ou ⌃ ».

Pendant que Zembil attend la nouvelle touche, l’ancienne ne fait rien. Pour arrêter sans rien changer, appuyez sur <kbd>Esc</kbd>, cliquez sur **Annuler**, ou cliquez de nouveau sur la grande touche.

Si vous avez choisi une autre touche, **Utiliser F1** au-dessus de la grande touche vous ramène à la touche par défaut.

Si macOS refuse une touche, Zembil l’indique sous la touche, par exemple « Impossible d’enregistrer ⌃⌥Espace (erreur -50). Essayez une autre touche. », et continue d’attendre une autre touche.

La liste sous **Dans l’app** montre les autres raccourcis de Zembil. Vous ne pouvez pas les modifier ; ils sont tous sur [Raccourcis clavier](/docs/shortcuts/).

## Quand une autre app utilise déjà la touche

macOS laisse deux apps prendre la même touche. Un appui peut alors ouvrir les deux apps, ou seulement l’autre. Avant de prendre sa touche, Zembil vérifie donc si une autre app la détient déjà.

Si c’est le cas, Zembil prend quand même la touche, pour qu’elle fonctionne là où elle le peut, et vous prévient :

- **Sur l’encoche**, pendant 30 secondes : « F1 est utilisé par une autre app », avec **Utiliser F2** et **Modifier le raccourci…**. Un clic sur la carte ouvre les réglages des raccourcis.
- **Dans Réglages → Raccourcis** : la même phrase en orange sous la touche, avec les deux mêmes boutons.
- **Dans le panneau de la barre des menus** : un avertissement à la place de « F1 affiche et masque », avec les deux mêmes boutons. Le menu classique affiche « F1 est utilisé par une autre app ; choisir un autre raccourci… ».

Les boutons :

- **Utiliser F2** passe aussitôt à <kbd>F2</kbd> et la conserve. Zembil ne la propose que tant qu’aucune autre app connue ne détient <kbd>F2</kbd>.
- **Modifier le raccourci…** ouvre Réglages → Raccourcis et attend une nouvelle touche.

Tant que la touche est partagée, Zembil ne l’affiche ni dans ses menus ni dans l’encoche, car elle pourrait ne pas faire ce qui est annoncé. Quand l’autre app quitte, Zembil redemande la touche. Si elle est libre, les avertissements disparaissent et la touche revient dans les menus.

Si l’encoche ne peut pas afficher l’avertissement (vous avez désactivé **Afficher l’état quand le panneau est masqué** dans Réglages → **Encoche**, ou votre écran n’a pas d’encoche et la capsule de la barre des menus est désactivée), le panneau l’indique une fois en haut du terminal la prochaine fois qu’il descend.

> [!NOTE]
> Zembil ne voit que les apps qui prennent la touche comme raccourci de la manière habituelle. Il ne voit pas une app qui surveille le clavier par d’autres moyens, et ne sait pas quand la rangée du haut de votre clavier est réglée pour la luminosité (voir plus haut). Si la touche ouvre aussi autre chose et que Zembil ne dit rien, choisissez une autre touche dans Réglages → Raccourcis.

## Quand Zembil démarre sur F2

La première fois que Zembil démarre, il essaie <kbd>F1</kbd>. Si une autre app a déjà <kbd>F1</kbd>, Zembil prend <kbd>F2</kbd> à la place, la conserve et l’indique une fois sur l’encoche : « Zembil utilise F2 » et « Une autre app utilise F1 », avec **Modifier le raccourci…**. Si <kbd>F2</kbd> est aussi prise, Zembil reste sur <kbd>F1</kbd>, partagée, et ne propose que **Modifier le raccourci…**.

Les premières versions préliminaires de Zembil utilisaient <kbd>F2</kbd>. Le premier lancement d’une version avec <kbd>F1</kbd> fait passer une simple <kbd>F2</kbd> à <kbd>F1</kbd>, une seule fois. Toute autre touche que vous avez choisie reste telle quelle. Si vous voulez revenir à <kbd>F2</kbd>, choisissez-la dans les réglages : ce changement ne se refait jamais. Si une autre app détient <kbd>F1</kbd> à ce moment-là, Zembil reste sur <kbd>F2</kbd> et affiche « Zembil reste sur F2 ».
