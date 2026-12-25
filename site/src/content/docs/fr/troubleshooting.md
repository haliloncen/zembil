---
title: Dépannage et FAQ
description: Des réponses quand quelque chose ne fonctionne pas comme prévu.
section: help
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/hotkey.md; docs/v2/updates.md; docs/v2/agents.md; docs/v2/accounts.md; docs/v2/settings.md (login item); site: src/i18n/messages/en.json (faq).
-->

## F1 ne fait rien

- **La rangée du haut de votre clavier règle la luminosité et le son.** C’est le cas sur beaucoup de Mac. Appuyez sur <kbd>fn</kbd><kbd>F1</kbd>, ou activez **Utiliser les touches F1, F2, etc. comme des touches de fonction standard** dans Réglages Système → Clavier → Raccourcis clavier… → Touches de fonction. Quand votre Mac a besoin de <kbd>fn</kbd>, Réglages → **Raccourcis** l’indique sous la touche : « Sur ce Mac, appuyez avec fn ».
- **Zembil utilise F2.** Si une autre app avait déjà F1 quand vous avez ouvert Zembil pour la première fois, Zembil a pris F2 à la place et l’a signalé : « Zembil utilise F2 ». Appuyez sur <kbd>F2</kbd>, ou choisissez une autre touche dans Réglages → **Raccourcis**.
- **Une autre app utilise aussi F1.** Zembil affiche alors « F1 est utilisé par une autre app » dans l’encoche, dans son panneau de la barre des menus et dans Réglages → **Raccourcis**. F1 peut ouvrir les deux apps à la fois. Cliquez sur **Utiliser F2** (proposé sauf si F2 est aussi prise), ou sur **Modifier le raccourci…** pour appuyer sur une touche de votre choix.
- **Le système a refusé la touche.** Zembil affiche « Impossible d’enregistrer F1 » avec un numéro d’erreur. Choisissez une autre touche dans Réglages → **Raccourcis**.
- **Zembil ne tourne pas.** Cherchez son icône dans la barre des menus. Si elle n’y est pas, ouvrez Zembil depuis votre dossier Applications.

Certaines apps captent les touches d’une façon qu’aucune autre app ne peut voir. Si F1 ne fait toujours rien, choisissez une autre touche. Pour en savoir plus : [La touche globale](/docs/global-key/).

## Le panneau descend sur le mauvais écran

Le panneau descend sur l’écran où se trouve le pointeur. Masquez-le, placez le pointeur sur l’écran voulu, et appuyez de nouveau sur <kbd>F1</kbd>.

## Le panneau ne disparaît pas quand je clique ailleurs

C’est voulu : le panneau reste descendu jusqu’à ce que vous le masquiez, pour que vous puissiez surveiller une commande pendant que vous travaillez dans une autre app. Appuyez de nouveau sur <kbd>F1</kbd>, ou cliquez sur **Masquer Zembil** dans le panneau de la barre des menus. Si vous préférez qu’il s’écarte de lui-même, voir [Afficher et masquer](/docs/panel/#afficher-et-masquer).

Le panneau disparaît aussi quand vous fermez son dernier onglet. Un nouvel onglet vous attend la prochaine fois qu’il descend.

## Le texte est difficile à lire sur mon bureau

Ouvrez Réglages → **Panneau**. Augmentez **Opacité**, ou réglez **Arrière-plan** sur **Opaque**. **Contraste du texte**, en dessous, indique la lisibilité du texte ; en dessous de 7:1, un signe d’avertissement apparaît. Voir [Le panneau](/docs/panel/).

## L’encoche n’affiche rien

- **Le panneau est descendu.** L’îlot montre ce que font vos onglets quand le panneau est masqué. Quand le panneau est descendu, ce sont les onglets qui le montrent.
- **L’état est désactivé.** Activez **Afficher l’état quand le panneau est masqué** dans Réglages → **Encoche**.
- **La commande était courte.** Les commandes plus courtes que la **Durée min.** (10 secondes au départ) n’atteignent jamais l’encoche. Baissez-la dans Réglages → **Encoche**, jusqu’à 0.
- **Les cartes sont désactivées.** Avec **Reste ouvert** sur **Désactivé**, aucune carte ne s’ouvre d’elle-même : le résultat s’affiche un instant en quelques mots à côté de l’encoche. Pointez l’îlot pour en voir plus.
- **Votre écran n’a pas d’encoche.** Zembil affiche à la place une petite capsule dans la barre des menus, tant que **Afficher dans la barre des menus sans encoche** est activé.

Pour en savoir plus : [L’encoche et les mascottes](/docs/notch/).

## Un agent n’est pas reconnu

Zembil connaît les agents listés dans [Claude Code et autres agents](/docs/ai-agents/). Il les reconnaît à la commande que vous avez tapée, au programme qui tourne dans l’onglet et au titre de fenêtre que définit l’agent. Certaines choses cachent un agent :

- **Un de vos scripts le lance.** Zembil voit le script, pas l’agent. Il peut quand même le reconnaître au titre de fenêtre que définit l’agent, et Claude Code à ses propres signalements.
- **Il tourne dans tmux ou screen, ou sur un autre ordinateur via ssh.** Zembil voit tmux, screen ou ssh dans l’onglet : l’agent peut ne pas être reconnu.
- **Il n’est pas dans la liste.** Zembil montre quand même quand sa commande démarre, combien de temps elle tourne et comment elle se termine.

Si l’onglet montre l’agent mais ne passe jamais en **attente** : certains agents ne posent leurs questions qu’en faisant sonner le bip du terminal ou dans leur propre écran, et Zembil ne peut pas lire ces questions.

## Les chiffres du tableau de bord semblent faux

Le total de tokens du [tableau de bord des agents](/docs/agents-dashboard/) de Zembil diffère en général des Stats de `/usage` dans Claude Code. Les deux ont raison, mais sur des choses différentes :

- **Claude Code compte une réponse plusieurs fois.** Ses fichiers contiennent une ligne par partie de réponse (du texte, un appel d’outil), et chaque ligne répète les chiffres de la réponse. Ses Stats additionnent toutes les lignes : dans nos mesures, environ 2,3 fois le nombre réel de réponses. Zembil compte chaque réponse une fois.
- **Claude Code omet les agents de workflow.** Zembil compte aussi les agents que lancent les workflows.
- **Claude Code supprime les anciennes transcriptions, après 30 jours sauf si vous avez changé ce délai, mais ses Stats gardent leurs totaux.** Zembil compte ce qu’il trouve dans les fichiers sur votre Mac. Il garde les chiffres des fichiers que Claude Code supprime plus tard, mais les jours supprimés avant que Zembil ne les lise pour la première fois ne figurent pas dans son **Depuis toujours**.

Deux autres choses à savoir :

- Le coût est une estimation aux tarifs publics de l’API. Les abonnements ne sont pas pris en compte.
- Cursor n’enregistre aucun décompte de tokens sur le disque : Zembil ne montre donc que ses sessions et son temps d’activité.

## Zembil ne s’ouvre pas avec la session

- Vérifiez que **Ouvrir avec la session** est activé dans Réglages → **Général**.
- S’il affiche **En attente de votre autorisation dans Réglages Système.**, cliquez sur **Ouvrir les éléments d’ouverture…** et autorisez Zembil.
- À l’ouverture de session, Zembil démarre discrètement : aucun panneau ne descend, seule son icône apparaît dans la barre des menus. Appuyez sur <kbd>F1</kbd> pour faire descendre le panneau.
- macOS ouvre la copie de Zembil dans laquelle vous avez activé l’interrupteur. Si vous utilisez maintenant une autre copie, désactivez puis réactivez l’interrupteur dans celle-ci.

Pour en savoir plus : [Réglages](/docs/settings/).

## La mise à jour ne s’installe pas

Zembil cherche une nouvelle version une fois par jour, la télécharge en arrière-plan et l’installe quand vous quittez Zembil. La mise à jour attend donc que vous quittiez :

- L’encoche affiche « Zembil 1.0.1 est prêt » (avec le numéro de la nouvelle version). Cliquez sur **Redémarrer** pour l’installer tout de suite. Si des commandes tournent, Zembil demande d’abord, car redémarrer les arrête.
- Quand le panneau est descendu, l’îlot est masqué ; la notification arrive quand vous masquez le panneau. Le panneau de Zembil dans la barre des menus montre aussi la mise à jour, avec **Redémarrer**.
- Si **Télécharger et installer automatiquement** est désactivé (dans **À propos**), l’encoche affiche « Zembil 1.0.1 est disponible » avec **Voir la mise à jour** et **Plus tard**.

Pour vérifier à la main, cliquez sur **Rechercher des mises à jour…** dans le panneau de Zembil dans la barre des menus ou dans **À propos**.

Si vous avez installé Zembil avec Homebrew, il se met quand même à jour tout seul. `brew upgrade` n’y touche pas. Pour en savoir plus : [Mises à jour](/docs/updates/).

## Zembil est-il gratuit ?

Oui. Zembil est open source, sous licence Apache 2.0. Le nom Zembil, l’icône et les mascottes ne sont pas couverts par la licence.

## Pourquoi n’est-il pas sur le Mac App Store ?

Un terminal doit lancer votre vrai shell, et le bac à sable de l’App Store ne le permet pas. Zembil est donc distribué via GitHub, signé avec un Developer ID et notarié par Apple : il s’ouvre comme n’importe quelle autre app Mac.
