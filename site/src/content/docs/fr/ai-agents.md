---
title: Claude Code et autres agents
description: Comment Zembil voit Claude Code et les autres agents de code, et vous prévient quand ils ont besoin de vous.
section: agents
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tools.md; docs/v2/busy.md; preview/Sources/ToolKit; preview/Sources/NotchKit.
Pictures: tool-marks (how to make them: site/PICTURES.md).
-->

Lancez Claude Code, Codex ou un autre agent de code dans un onglet de Zembil, masquez le panneau et passez à autre chose. L’onglet, l’encoche et la barre des menus vous disent quand l’agent travaille, quand il a terminé et quand il a besoin de vous.

## Aucune configuration

Il n’y a rien à installer dans l’agent et rien à configurer. Zembil reconnaît un agent à partir de ce qu’il voit déjà dans l’onglet :

- la commande que vous avez tapée, y compris via `npx` ou `pnpm dlx` ;
- le programme qui tourne dans l’onglet, quand un alias ou une fonction du shell l’a lancé ;
- le titre de fenêtre que définit l’agent.

Ce que fait l’agent vient de la progression et des notifications qu’il envoie au terminal, et des signes dans son titre. Claude Code signale aussi directement son état à Zembil : il demande au terminal s’il comprend ces signalements, et Zembil répond oui.

Quand Zembil regarde le programme qui tourne dans un onglet, il ne lit que le nom du programme et ses deux premiers arguments. Le texte qui vient de l’agent, comme une question, est affiché en texte brut.

## Quels agents

Zembil connaît Claude Code, Codex, OpenCode, Cursor Agent, Gemini CLI, Aider, Copilot CLI, Amp et Crush. Chacun reçoit un petit repère sur son onglet. Claude Code, Codex, OpenCode, Cursor et Gemini CLI ont leur propre repère ; les autres partagent le repère des agents.

![Les repères de Claude Code, Codex, Gemini CLI, OpenCode et Cursor, clairs sur fond sombre](/img/docs/tool-marks.webp "Les repères sont des dessins propres à Zembil, pas les logos des éditeurs.")

Zembil connaît aussi les outils du quotidien et leur donne des repères : npm, pnpm, yarn, bun, deno, make, cargo, go, swift, gradle, pytest, vitest et jest ; docker, docker compose, podman, kubectl, helm, k9s et terraform ; git, lazygit et tig ; ssh et mosh ; vim, nvim, helix, nano, emacs, less, htop, btop et top.

## Ce que vous voyez

Un agent est toujours dans l’un de ces états :

| État | Ce que dit Zembil | Sur l’onglet |
|---|---|---|
| Au travail | Claude Code travaille | Une lumière qui tourne en anneau |
| Vous attend | Claude Code attend votre accord, a une question, attend votre connexion ou vous attend | Un point d’interrogation, et le mot **attente** |
| Terminé | Claude Code a terminé | Une coche |
| Erreur | Claude Code a rencontré une erreur | Une croix |
| Prêt | Claude Code est prêt (ouvert, il attend votre prochaine demande) | Le repère de l’agent |

Vous voyez l’état à trois endroits :

- **Sur l’onglet.** Avec le titre d’onglet réglé sur **Automatique** (Réglages → **Apparence**), l’onglet indique le sujet de la session, par exemple « Fix the login form », à côté du repère de l’agent. Claude Code trouve lui-même ce sujet dans votre conversation ; si vous nommez la session avec `/rename`, ce nom le remplace. Tant qu’il n’y a pas de sujet, l’onglet affiche « Claude Code ».
- **Dans l’encoche**, pendant que le panneau est masqué. L’îlot affiche le repère de l’agent et ce qu’il fait. Pointez l’îlot pour voir tous les onglets où il se passe quelque chose. Pour en savoir plus : [L’encoche et les mascottes](/docs/notch/).
- **Dans la barre des menus.** L’icône de Zembil dans la barre des menus prend le repère de l’onglet qui a le plus besoin de vous. Cliquez dessus pour voir chaque onglet avec son état à côté, comme **en cours**, **vous attend** ou **terminé**.

## Quand un agent a besoin de vous

Quand un agent demande votre accord ou vous pose une question pendant que le panneau est masqué :

1. L’îlot ouvre une carte : le repère de l’agent, ce qu’il attend, et sa question quand l’agent en a envoyé une.
2. Zembil émet le son **Vous attend**, sauf si vous l’avez désactivé. Voir [Sons](/docs/sounds/).
3. Cliquez sur **Ouvrir l’onglet** sur la carte. Le panneau descend sur cet onglet, avec le volet de l’agent prêt pour votre réponse.

La carte reste ouverte pendant la durée réglée dans **Reste ouvert** (Réglages → **Encoche**, 5 secondes au départ) et tant que le pointeur est dessus, puis elle se réduit dans l’encoche. Avec **Reste ouvert** sur **Désactivé**, aucune carte ne s’ouvre d’elle-même. Une question atteint toujours l’encoche, même quand l’agent a travaillé moins longtemps que la **Durée min.** (voir plus bas).

Vous répondez dans l’onglet lui-même, comme vous le feriez sans Zembil.

> [!NOTE]
> Certains agents ne posent leurs questions qu’en faisant sonner le bip du terminal ou à l’intérieur de leur propre écran. Zembil ne peut pas lire ces questions : leur onglet ne passe donc pas en **attente**.

## Autres longues commandes

Les builds, les tests et les déploiements reçoivent le même soin. Le shell de Zembil lui signale quand chaque commande démarre et se termine.

- Pendant qu’une commande tourne, son onglet affiche l’anneau qui tourne. Un programme qui indique sa progression remplit l’anneau à la place, au fur et à mesure.
- Quand une commande qui a tourné un moment se termine, l’îlot indique si elle a réussi ou échoué et combien de temps elle a duré.
- Pour les tests, Zembil compte les résultats à partir de la sortie même de l’exécution, comme « 214 passed » ou « 3 failed ». Cela fonctionne avec jest, vitest, pytest, cargo, go, deno, bun, mocha, XCTest, Swift Testing et gradle. Une exécution avec des tests en échec compte comme un échec, même quand la commande s’est terminée sans erreur.

Les commandes plus courtes que la **Durée min.** (Réglages → **Encoche**, 10 secondes au départ) n’atteignent jamais l’encoche : un `ls` rapide reste donc silencieux. Réglez-la sur 0 pour voir toutes les commandes.

Pour voir combien de tokens vos agents ont utilisés, ouvrez [Le tableau de bord des agents](/docs/agents-dashboard/).
