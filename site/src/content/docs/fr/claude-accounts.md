---
title: Comptes Claude
description: Gardez plusieurs comptes Claude, passez de l’un à l’autre et voyez ce qu’il reste de chaque limite.
section: agents
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/accounts.md; preview/Sources/AccountKit; preview/Sources/AccountViewKit; preview/Sources/accounts-demo/main.swift.
Pictures: settings-accounts, accounts-list, accounts-history, accounts-menubar (how to make them: site/PICTURES.md).
Note on accounts-settings (feat/acct-settings, 2026-12-19): the account cards moved from the agents dashboard's Claude Code tab to the
settings window's Claude accounts section, right under Account switching; the agents dashboard shows no accounts any more. The old
`accounts-demo cards` picture (accounts-settings) matched no place in the app and is gone; settings-accounts (`settings-demo
--window-pictures`, <code>-dark-7-accounts) shows the section at the window's first size with the cards on top.
Checked against the code: SettingsModel (claudeAccounts off, accountsMenuBar on), AccountSettings (autoSwitch off, readEvery
180 s, choices 180/300/600/900), AutoSwitchRules (90 / 95 in 50-99, gain 10 in 0-30, pause 5 min in 0-30 min, readings 20 min
in 5-60 min, priority, return on), Account.inRotation (on), AccountViewKitStrings (every label), AccountMenu (rows, Auto-switch,
Show accounts…, Rules and order…), AppController+Accounts (Show accounts… and a click on the notch's accounts notice open Settings → Claude accounts),
AccountsSectionView .settingsWindow (Change order… from two accounts, opens the accounts panel), PanelListCard (right-click Rename,
empty name = default), AccountCardView (the settings window's cards: double-click rename, right-click Rename and Remove Account),
accounts.md (switch transaction, immediate even during a turn, sign-in in a scratch folder, claude-swap, accounts.json),
How long a login lasts: AccountViewKit/LoginLine.swift, AccountsLink.islandNotice, AccountMenu.rows; AccountKit Account.loginTime (soon = 3 days), AutoSwitchPolicy, AccountService (sayLoginEnds, finishSignIn);
the 30 days and "using Claude Code does not extend it": code.claude.com/docs/en/authentication and accounts.md, "The end of a login".
-->

Zembil peut garder les connexions de plusieurs comptes Claude et faire passer Claude Code de l’un à l’autre, à la main ou de lui-même avant une limite d’usage. Il montre quelle part de la limite de 5 heures et de la limite hebdomadaire de chaque compte est utilisée, dans la barre des menus, dans l’encoche et dans la fenêtre des réglages.

## Activer

C’est désactivé par défaut, et tant que c’est désactivé, Zembil ne lit pour cela aucune connexion, aucun fichier Claude et rien sur le réseau.

Ouvrez Réglages (<kbd>⌘</kbd><kbd>,</kbd>) → **Comptes Claude** et activez **Changement de compte**. Plus bas, après les cartes des comptes, l’interrupteur **Afficher dans la barre des menus** (activé par défaut) donne aux comptes leur propre icône dans la barre des menus.

Une fois activés, les comptes apparaissent à trois endroits :

- **L’icône de la barre des menus** : cliquez dessus pour le panneau des comptes.
- **La fenêtre des réglages** : dans Réglages → **Comptes Claude**, juste sous **Changement de compte**, une carte par compte, avec **Enregistrer la connexion actuelle** et **Connecter un autre compte** en dessous. **Afficher dans la barre des menus** et la carte **Changement auto** viennent après les cartes ; faites défiler vers le bas pour les voir. **Afficher les comptes…** dans le menu de l’encoche ouvre cette section.
- **L’encoche** : placez le pointeur sur l’îlot et le compte actif se trouve en bas de sa liste. Cliquez sur cette ligne pour un menu avec tous les comptes, **Changement auto**, **Afficher les comptes…** et **Règles et ordre…**.

![La section Comptes Claude de la fenêtre des réglages : Changement de compte, une carte pour chacun des trois comptes avec son forfait, son usage sur 5 heures et sur la semaine et Changement auto, puis Enregistrer la connexion actuelle, Connecter un autre compte, Changer l’ordre… et Afficher dans la barre des menus](/img/docs/en/settings-accounts.webp "Réglages → Comptes Claude")

## Ajouter des comptes

- **Enregistrer la connexion actuelle** garde le compte auquel Claude Code est connecté en ce moment.
- **Connecter un autre compte** ouvre un nouvel onglet qui lance la connexion de Claude Code dans un dossier temporaire séparé : votre connexion actuelle n’est pas touchée. Zembil empêche le navigateur de s’ouvrir tout seul : ouvrez le lien que l’onglet affiche dans le navigateur où le compte voulu est connecté. Quand la connexion aboutit, Zembil enregistre le nouveau compte et supprime la copie temporaire.

Si Claude Code est connecté à un compte que vous n’avez pas enregistré, le panneau le signale et propose **Enregistrer**.

Seules les connexions Claude peuvent être changées. Si Claude Code utilise une clé d’API, Zembil vous le dit et n’y touche pas.

## Changer de compte

Cliquez sur **Changer** sur la carte d’un compte (dans le panneau, ouvrez d’abord la carte), ou choisissez le compte dans le menu de l’encoche. Dès lors, Claude Code utilise ce compte.

![Le panneau des comptes : le compte actif en haut avec son usage, puis quatre comptes par ordre de priorité, le premier ouvert avec ses détails](/img/docs/fr/accounts-list.webp "Le panneau des comptes")

Un changement, manuel ou automatique, se fait tout de suite, même pendant que Claude répond. Claude Code reprend le nouveau compte en 30 secondes environ et continue ; inutile de le redémarrer.

Ce que fait un changement, étape par étape :

1. Zembil vérifie d’abord que le compte choisi peut encore se connecter, en renouvelant sa connexion auprès d’Anthropic. Si Anthropic la refuse, rien ne change et le compte affiche **Se reconnecter**.
2. Il prend les mêmes verrous que Claude Code pour sa connexion : les deux n’écrivent jamais en même temps.
3. Il enregistre la connexion actuelle dans la copie de ce compte dans votre trousseau. Une connexion qui n’appartient à aucun compte enregistré est aussi conservée, jamais perdue.
4. Il place la connexion du compte choisi là où Claude Code la garde, et ne modifie que l’entrée du compte dans `~/.claude.json`. Tous les autres octets de ce fichier restent tels quels.
5. Il relit les deux. Si quelque chose échoue, il remet l’ancienne connexion.

Zembil ne renouvelle jamais la connexion du compte actif ; Claude Code s’en charge lui-même, et deux programmes qui renouvellent la même connexion s’annuleraient l’un l’autre.

Après un changement, l’encoche affiche **Passage à …** pendant quelques secondes. Cliquez dessus pour ouvrir Réglages → **Comptes Claude**.

> [!NOTE]
> Si claude-swap tourne, Zembil ne change pas du tout de compte et affiche **claude-swap gère les comptes**. Quittez claude-swap pour que Zembil puisse changer.

## Changer de lui-même

Activez **Changement auto** dans le panneau, sur la carte **Changement auto** de Réglages → **Comptes Claude** ou dans le menu de l’encoche (désactivé par défaut). Quand le compte actif atteint son seuil, Zembil passe au compte suivant qui :

- a **Utiliser en changement auto** activé (**Changement auto** sur les cartes de la fenêtre des réglages ; tous les comptes démarrent avec ce réglage activé),
- est connecté, avec une connexion qui n’a pas expiré,
- a une mesure récente, et
- a nettement plus de marge que le compte actif.

Les règles sont dans la fenêtre des réglages : Réglages → **Comptes Claude**, sur la carte **Changement auto**. **Règles ›** dans le panneau des comptes les y ouvre. **Règles et ordre…** dans le menu de l’encoche et **Changer l’ordre…** sous les cartes de la fenêtre des réglages (à partir de deux comptes) ouvrent le panneau des comptes, où vous réglez aussi l’ordre.

| Règle | Par défaut | Effet |
|---|---|---|
| **Seuil 5 heures** | 90 % | Quitte un compte quand son usage sur 5 heures atteint ce seuil (de 50 à 99 %). |
| **Seuil hebdomadaire** | 95 % | Quitte un compte quand son usage hebdomadaire atteint ce seuil (de 50 à 99 %). |
| **Compte suivant** | **Par priorité** | **Par priorité** prend le compte le plus haut de la liste qui a de la marge. **Plus de marge** prend le compte qui a le plus de marge. |
| **Revenir à la priorité** | Activé | Quand un compte plus haut se réinitialise et a de nouveau de la marge, y revient. |

Sous **Plus** :

| Règle | Par défaut | Effet |
|---|---|---|
| **Gain minimal** | 10 points | Le compte suivant doit avoir au moins ce nombre de points de marge en plus (de 0 à 30). |
| **Pause entre changements** | 5 min | Au moins ce délai entre deux changements automatiques, sauf si un compte est à sa limite (de aucune à 30 minutes). |
| **Validité des mesures** | 20 min | Une mesure plus ancienne compte comme inconnue jusqu’à la prochaine mesure du compte (de 5 à 60 minutes). |

Le panneau vous dit aussi ce qui se passerait ensuite, par exemple « Passerait à Perso à 95 % de la semaine ». La carte **Changement auto** des réglages dit la même chose.

Quelques points utiles :

- **La priorité, c’est l’ordre de la liste.** Faites glisser une carte de compte vers le haut ou le bas dans le panneau pour la changer.
- **Un seuil ne compte que pour les limites qu’un compte possède.** Certains comptes n’ont pas de limite de 5 heures ou pas de limite hebdomadaire ; ils affichent **Pas de limite de 5 heures** ou **Pas de limite hebdomadaire** au lieu d’une barre.
- **Le retour ne suit qu’un changement automatique, et seulement avec Par priorité.** Après un changement à la main, ou si vous vous connectez vous-même à un autre compte dans Claude Code, Zembil vous laisse là.
- **Quand tous les comptes sont à leur limite**, Zembil reste où il est et le signale dans l’encoche, avec le temps restant avant que le premier compte ait de nouveau de la marge.

### Quand un compte est inutilisable

Avant de changer, Zembil vérifie la connexion du compte auprès d’Anthropic. Le changement auto ne fait donc jamais passer Claude Code à une connexion qui ne marche plus.

- **La connexion du compte a expiré :** Zembil passe directement au compte suivant qui convient et vous le dit : « Passage à Personal · Work doit se reconnecter ».
- **La vérification échoue pour une autre raison**, comme une coupure réseau ou un serveur surchargé : Zembil réessaie le même compte une fois au bout de deux secondes, puis passe au suivant. Il revient à ce compte plus tard, d’abord après 30 secondes, puis à intervalles plus longs, de 10 minutes au plus.
- **La connexion du compte actif expire ou cesse de marcher :** Zembil quitte aussi ce compte, sans attendre qu’un seuil soit atteint. Quand tous les autres comptes ont dépassé leur seuil, il prend celui qui a le plus de marge et qui n’est pas encore à sa limite. Si vous vous déconnectez vous-même avec `/logout`, Zembil ne change rien.
- **Aucun autre compte n’est utilisable :** Zembil reste où il est et affiche **Aucun autre compte n’a pu être utilisé**.

## Combien de temps dure une connexion

Une connexion Claude expire environ 30 jours après que vous vous êtes connecté. Utiliser Claude Code ne la prolonge pas ; il faut se reconnecter ([Anthropic l’explique ici](https://code.claude.com/docs/en/authentication#check-when-a-stored-login-ends)).

La carte de chaque compte, dans la fenêtre des réglages et dans le panneau des comptes, indique donc combien de temps sa connexion dure encore, par exemple **Connexion : encore 24 jours**. Placez le pointeur sur cette ligne pour voir la date. Claude peut mettre fin à la connexion quelques jours plus tôt. Si une connexion n’indique pas sa fin, la carte affiche **Connexion : fin inconnue** ; la date apparaît après la prochaine connexion.

- **Les 3 derniers jours**, la ligne devient un avertissement avec un bouton **Renouveler la connexion…**. (Dans la liste du panneau, ouvrez la carte pour voir le bouton.) Il ouvre un nouvel onglet pour connecter ce compte, tout comme **Connecter un autre compte**. L’encoche vous prévient aussi, une seule fois : **Connexion : encore 3 jours**, avec le nom du compte. Elle ne dit rien d’un compte qui n’est pas actif et pour lequel **Utiliser en changement auto** est désactivé.
- **Vous pouvez aussi vous reconnecter plus tôt.** Faites un clic droit sur la carte du compte dans la fenêtre des réglages et choisissez **Renouveler la connexion…**. Si c’est le compte actif, Zembil transmet aussitôt la nouvelle connexion à Claude Code.
- **Quand une connexion a expiré**, la carte affiche **Connexion expirée** et propose **Se reconnecter**. Vous ne pouvez pas passer à ce compte tant que vous ne vous êtes pas reconnecté.

Quand la connexion du compte actif expire, **Changement auto** passe à un compte dont la connexion est encore valable. Si aucun compte ne peut prendre le relais, l’encoche affiche **Connexion expirée ; aucun autre compte possible**. Si **Changement auto** est désactivé, elle affiche **Connexion expirée ; il faut se reconnecter**.

## Historique

Le panneau des comptes garde un historique de ce qui est arrivé à vos comptes : après une nuit d’agents au travail, vous voyez ce qu’a fait le changement auto. Cliquez sur l’horloge au bout de la ligne **Règles ›** dans le panneau des comptes ; **Retour** ou <kbd>Esc</kbd> ramène aux comptes. Quand aucun compte n’est enregistré, l’horloge est en haut du panneau.

**Historique** liste, du plus récent au plus ancien, sous **Aujourd’hui**, **Hier** et les dates précédentes :

- chaque changement, **Manuel** ou **Automatique**, avec sa raison (par exemple « limite de 5 heures à 95 % ») et l’usage sur 5 heures et sur la semaine des comptes à ce moment-là,
- les changements qui ont échoué, et pourquoi,
- les connexions changées hors de Zembil, comme `/login` dans un terminal (**Changement hors de Zembil**),
- les comptes ajoutés ou supprimés, les connexions refusées et les moments où tous les comptes étaient à leur limite.

![La page Historique du panneau des comptes : changements manuels et automatiques sous Aujourd’hui, Hier et un jour précédent, chacun avec l’heure, les deux comptes, la raison et l’usage à ce moment-là ; en bas, Conservé 30 jours, 1000 entrées au plus et Effacer…](/img/docs/fr/accounts-history.webp "Historique")

Les entrées sont conservées 30 jours, 1000 au plus ; les plus anciennes partent d’abord. Les 100 premières s’affichent, et **Voir les plus anciens** en ajoute 100. **Effacer…** au bas de la page demande confirmation sur la page même, puis efface tout l’historique.

## L’icône de la barre des menus

L’icône des comptes montre une personne dans un anneau ; la partie éclairée de l’anneau est l’usage du compte actif. Sous **Dans la barre des menus** dans le panneau, vous choisissez ce qui s’affiche à côté :

| Choix | Ce qu’affiche l’icône |
|---|---|
| **Auto** (par défaut) | Ce que le compte possède : les deux chiffres empilés, ou la seule limite qu’il a |
| **5 h** | Le chiffre sur 5 heures |
| **Semaine** | Le chiffre hebdomadaire |
| **5 h + semaine** | Les deux chiffres, empilés |
| **Barres** | Une minuscule barre par limite |
| **Icône** | L’icône seule |

**Afficher le nom du compte** place le nom du compte actif avant les chiffres ; un compte que vous n’avez jamais renommé y montre ses initiales. L’icône passe à l’orange quand le compte actif atteint son seuil, et au rouge à 100 % ou quand sa connexion a expiré. Dans le panneau, l’usage passe à l’orange à moins de 15 points du seuil et au corail au seuil.

![L’icône des comptes dans la barre des menus, sous chacun de ses aspects](/img/docs/fr/accounts-menubar.webp "L’icône de la barre des menus")

Pour masquer l’icône, désactivez **Afficher dans la barre des menus** dans Réglages → **Comptes Claude**. Tout reste accessible depuis l’encoche et la fenêtre des réglages. **Dans la barre des menus** et **Afficher le nom du compte** sont aussi dans cette section.

## Noms

Au départ, un compte porte le nom de son adresse e-mail, la partie avant le @. Pour lui donner un nom que vous reconnaissez, faites un clic droit sur sa carte dans le panneau ou dans la fenêtre des réglages et choisissez **Renommer** (ou cliquez sur le crayon à côté de l’e-mail dans une carte ouverte du panneau), ou double-cliquez sur son nom sur une carte de la fenêtre des réglages. Saisissez le nom et appuyez sur <kbd>↩</kbd>. Un nom vide revient au nom par défaut.

Pour supprimer un compte, faites un clic droit sur sa carte dans Réglages → **Comptes Claude** et choisissez **Supprimer le compte**, puis **Supprimer**. Sa copie dans votre trousseau est supprimée avec lui.

## À quelle fréquence Zembil mesure les limites

**Fréquence des mesures** dans le panneau règle la fréquence de lecture de l’usage du compte actif : 3 (par défaut), 5, 10 ou 15 minutes. Anthropic ne répond qu’à environ 30 requêtes d’usage par compte et par heure, donc Zembil ne lit jamais plus souvent que toutes les 3 minutes. **Actualiser** relance une mesure, mais pas avant ce même intervalle. Les comptes que vous n’utilisez pas sont mesurés moins souvent, sauf si le changement auto a besoin d’une mesure récente.

Si Anthropic répond « trop de requêtes », Zembil attend de lui-même plus longtemps avant de redemander. Un compte dont la connexion a expiré affiche **Se reconnecter** et n’est plus mesuré tant que vous ne le faites pas.

## Où sont les données

- **Connexions** : Zembil garde ses copies dans votre trousseau de session, un élément à lui par compte enregistré, et jamais dans un fichier à lui.
- **Tout le reste** (noms, e-mails, forfaits, dernières mesures, fin de chaque connexion, ordre et état des règles) se trouve dans `~/Library/Application Support/Zembil/accounts.json`, lisible par vous seul. Il ne contient aucun token ni mot de passe.
- **L’historique** se trouve dans `~/Library/Application Support/Zembil/accounts-history.json`, lisible par vous seul : noms des comptes, heures, pourcentages et raisons. Il ne contient aucun token ni mot de passe.
- **Les fichiers de réglages** que vous exportez contiennent l’interrupteur et les règles, jamais les comptes.
- **Réseau** : Zembil demande à Anthropic l’usage et le forfait de chaque compte enregistré, et renouvelle la connexion d’un compte enregistré quand il le mesure ou passe dessus. Rien d’autre.

Pour en savoir plus : [Confidentialité](/docs/privacy/).
