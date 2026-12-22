---
title: L’encoche et les mascottes
description: Ce que vous dit l’îlot de l’encoche, et les mascottes qui y vivent.
section: look
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/mascot.md; docs/v2/capsule.md; docs/v2/busy.md; docs/v2/bat.md; docs/v2/flame.md; docs/v2/zembil.md; docs/v2/play.md; docs/v2/stroll.md; preview/Sources/NotchKit; preview/Sources/SettingsKit (Notch section).
Pictures: mascot-cast, island-tools, capsules, mascot-menu, settings-notch (how to make them: site/PICTURES.md).
Checked against the code: NotchSection.swift (rows and order), SettingsModel (defaults: status on, hover on, capsule on,
minimum 10 s in 0-60, stays open 5 s in 0-15 with 0 = Off, place Below, motion Normal), Settings.swift (mascot defaults to
the bat), MascotKind.offered/title, MascotPerch.canHangBelow (bat only), NotchIsland (isPanelOpen draws nothing,
showsStatus off keeps only the mascot, minimumSeconds, cardSeconds, answersEnabled = false so no Yes/No), NotchKitStrings
(Open Tab, Take a Stroll, Play), AppController.setUpIsland (.open(nil) toggles the panel), stroll.md (Playful 4-10 min,
Normal 20-40 min, Calm never on its own; none with Reduce Motion or Low Power Mode), play.md (menu rows only when they
would work, none with Reduce Motion, closes after 8 s), capsule.md (810 pt rule, compact form, full screen).
-->

## L’îlot

Zembil transforme l’encoche de votre Mac en un petit afficheur d’état, l’**îlot**. Pendant que le panneau est masqué, il montre ce que font vos onglets :

- **En cours** : un anneau tourne à côté de l’encoche. Quand le programme indique sa progression, l’anneau se remplit à la place et l’îlot affiche le pourcentage.
- **Attente** : un point d’interrogation orange. Un agent comme Claude Code attend votre accord ou votre réponse.
- **Terminé** : une coche verte quand une commande ou un agent termine.
- **Échec** : une croix rouge quand cela se termine par une erreur.

Quand une commande se termine, échoue ou pose une question, une petite carte s’ouvre sous l’encoche pendant quelques secondes et dit ce qui s’est passé. Puis elle se réduit au repère jusqu’à ce que vous ayez vu le résultat.

![L’îlot sous ses différentes formes : un petit repère de travail, une carte qui demande un accord, une carte pour des tests réussis, la liste de trois onglets en cours, et les mêmes états dans la capsule de la barre des menus](/img/docs/fr/island-tools.webp "L’îlot, ses cartes et sa liste")

Quand le panneau est descendu, l’îlot n’affiche rien : les onglets du panneau montrent les mêmes nouvelles.

## Clic et survol

- **Cliquez sur l’îlot** et le panneau descend ; cliquez de nouveau quand le panneau est descendu et il remonte, exactement comme avec la touche globale. Quand l’îlot affiche une nouvelle, le clic ouvre le panneau sur l’onglet concerné.
- **Cliquez sur une carte** ou sur son bouton **Ouvrir l’onglet** pour aller directement à cet onglet et à ce volet.
- **Placez le pointeur sur l’îlot** pour voir la liste de tout ce qui tourne, avec depuis combien de temps chaque élément tourne ou où il en est. Cliquez sur une ligne pour aller à son onglet.

Quand les [comptes Claude](/docs/claude-accounts/) sont activés, une ligne en bas de la liste montre le compte actif et son utilisation. Cliquez dessus pour le menu des comptes.

> [!NOTE]
> L’îlot ne répond jamais à la question d’un agent à votre place. La carte d’un agent en attente vous emmène seulement à son onglet, où vous répondez vous-même.

## Sans encoche

Sur un écran sans encoche, Zembil place à la place une petite **capsule** de verre au milieu de la barre des menus. Elle montre la mascotte, ce qui tourne (par exemple « Claude Code » ou la commande), le sujet de l’agent ou le dossier quand il y a la place, et depuis combien de temps cela tourne ou le pourcentage. Les cartes et la liste en sortent comme de l’encoche.

![Une capsule dans la barre des menus : la chauve-souris, pnpm test en cours dans le dossier web depuis 42 minutes, et l’anneau qui tourne](/img/docs/capsules.webp "La capsule sur un écran sans encoche")

La capsule reste près du milieu pour ne pas couvrir les menus de l’app au premier plan. Sur un écran plus étroit, elle garde sa forme compacte : la mascotte et le repère. Quand il n’y a rien à signaler, elle se ferme ; sur un Mac sans aucune encoche, une petite capsule reste comme maison de la mascotte. Si vous préférez ne pas l’avoir, désactivez **Afficher dans la barre des menus sans encoche** dans Réglages → **Encoche**.

Quand une app en plein écran masque la barre des menus, le travail en cours n’y affiche rien ; les questions et les résultats arrivent quand même dans leur propre carte.

Avec plusieurs écrans, la mascotte vit sur celui qui a l’encoche. Les capsules des autres écrans en reçoivent une copie plus discrète tant qu’elles ont quelque chose à signaler.

## Les mascottes

Une petite créature vit à côté de l’encoche, même quand il ne se passe rien. Choisissez-la dans Réglages → **Encoche** → **Mascotte** :

- **Chauve-souris** : la mascotte de l’icône de l’app, et celle par défaut. Elle est suspendue au bord de l’encoche, enveloppée dans ses ailes.
- **Tekir** : un chat tigré gris couché dans l’encoche, les pattes et la queue par-dessus le bord.
- **Alev** : une petite flamme vivante qui brûle d’autant plus haut qu’il y a à faire.
- **Zembil** : le panier tressé qui a donné son nom à l’app, descendu au bout d’une corde, les yeux qui dépassent du bord.
- **Aucune** : pas de mascotte. L’îlot affiche toujours ses repères et ses cartes.

![La chauve-souris (sous et à côté de l’encoche), Tekir, Alev et Zembil dans chaque humeur : au repos, somnolent, endormi, occupé, en attente, terminé et en échec](/img/docs/mascot-cast.webp "Chauve-souris, Tekir, Alev et Zembil")

Chacune montre les nouvelles de l’îlot à sa façon, mais les signes sont communs : vous lisez une humeur quelle que soit la mascotte.

| Humeur | Signe | Chauve-souris | Tekir | Alev | Zembil |
|---|---|---|---|---|---|
| Au repos | calme, petite | enveloppée, yeux mi-clos | pattes par-dessus le bord | une flamme basse | remonté |
| Occupée | quelque chose à faire | anneaux d’écho | une pelote de laine | trois hautes langues | pain et poireau dans le panier |
| En attente | **un** membre levé, vous regarde | une aile ouverte | une patte levée | une langue levée | descendu avec une carte |
| Terminé | **les deux** levés, elle rit | les deux ailes | les deux pattes | les deux langues | rit, une étoile |
| Échec | déformée | pendue par une patte | à plat, oreilles basses | soufflée, de la fumée | renversé |
| Endormie | yeux fermés | enveloppée dans sa cape | tête baissée | une braise | paupières closes |

Après quelques minutes sans que rien ne se passe, la mascotte somnole, puis s’endort. Ses yeux suivent le pointeur quand il s’approche, et un pointeur qui reste un instant à côté la réveille. Un clic la fait sautiller, puis ouvre le panneau comme un clic sur l’îlot.

La mascotte reste immobile quand vos écrans sont en veille, que l’écran est verrouillé ou qu’une app en plein écran masque la barre des menus.

### Sous ou à côté de l’encoche

La chauve-souris peut être suspendue **Dessous** l’encoche ou se placer **À côté**, dans l’espace à gauche de la caméra. Les autres se placent toujours à côté. Une chauve-souris suspendue remonte quand le pointeur s’approche ou que le panneau s’ouvre, et redescend quand la voie est libre. Quand les boutons fermer, réduire et agrandir d’une fenêtre se trouvent en dessous, elle se suspend un peu sur le côté, ou reste en haut s’il n’y a pas de place.

## Jouer avec une mascotte

Faites un clic droit (ou un Contrôle-clic) sur la mascotte pour son petit menu. Pour la chauve-souris suspendue, faites un clic droit sur l’encoche à laquelle elle est suspendue.

- **Faire une balade** : elle fait une courte promenade le long de la barre des menus et revient.
- **Jouer** : elle commence tout de suite une partie avec votre pointeur.

![Le menu de la mascotte avec Faire une balade et Jouer](/img/docs/fr/mascot-menu.webp "Clic droit sur une mascotte.")

Une ligne n’apparaît que si elle peut fonctionner à ce moment-là. Par exemple, la chauve-souris ne se balade pas et ne joue pas quand le panneau est descendu, car elle est suspendue là où le panneau descend. Avec Réduire les animations activé, le menu ne s’ouvre pas. Il se ferme tout seul après quelques secondes si vous ne choisissez rien.

La mascotte fait aussi ces choses d’elle-même :

- **Balades** : avec le mouvement **Joueur**, toutes les 4 à 10 minutes ; avec **Normal**, de temps en temps (toutes les 20 à 40 minutes) ; avec **Calme**, jamais d’elle-même. Jamais en mode Économie d’énergie ni avec Réduire les animations, et pas pendant une présentation.
- **Jeux** : si vous gardez le pointeur autour de la mascotte, elle regarde d’abord, puis s’agace, se cache, et finit par jouer avec le pointeur. Quand elle en a assez, elle laisse le pointeur tranquille une minute ou deux.

Rien de tout cela ne touche votre vrai pointeur : Zembil ne le déplace, ne le cache ni ne le ralentit jamais. Une balade s’arrête aussitôt quand l’îlot a une nouvelle, qu’un menu s’ouvre ou que le panneau descend, et une balade lancée d’elle-même s’arrête aussi quand votre pointeur se dirige vers la barre des menus.

## Réglages de l’encoche

Réglages → **Encoche** :

![La section Encoche des réglages](/img/docs/fr/settings-notch.webp "Réglages → Encoche")

- **L’aperçu** en haut montre l’encoche telle qu’elle apparaît avec vos choix. Choisissez **Inactif**, **En cours**, **Attente**, **Terminé** ou **Échec** en dessous pour voir chaque état.
- **Mascotte** : Chauve-souris, Tekir, Alev, Zembil ou Aucune.
- **Place** : **Dessous** ou **À côté** (la chauve-souris seulement).
- **Mouvement** : **Calme**, **Normal** (par défaut) ou **Joueur**. La fréquence à laquelle la mascotte bouge et se balade. Non affiché avec **Aucune**.
- **Afficher l’état quand le panneau est masqué** (activé) : les repères, les cartes et la liste de l’îlot. Désactivez-le et l’îlot ne garde que la mascotte.
- **Afficher les détails au survol** (activé) : placer le pointeur sur l’îlot ouvre ses cartes et la liste.
- **Afficher dans la barre des menus sans encoche** (activé) : la capsule sur les écrans sans encoche.
- **Durée min.** (10 s, de 0 à 60) : un travail plus court que cela ne s’affiche jamais sur l’îlot. Les questions, si. À 0, tout s’affiche aussitôt.
- **Reste ouvert** (5 s, de 0 à 15) : combien de temps une carte reste ouverte d’elle-même. Sur **Désactivé**, les cartes ne s’ouvrent jamais d’elles-mêmes ; survolez ou cliquez pour les voir.

Le bouton **Sons** en bas à droite de l’aperçu ouvre les sons que l’îlot peut émettre : [Sons](/docs/sounds/).
