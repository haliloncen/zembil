---
title: Le tableau de bord des agents
description: "Voyez ce qu’ont fait vos agents : sessions, tokens, modèles et projets, aujourd’hui ou dans la durée."
section: agents
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/agents.md; preview/Sources/AgentPanelKit; preview/Sources/AgentKit; preview/Sources/agents-demo/main.swift.
Pictures: agents-summary, agents-claude (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): AgentSnapshot.windowDays = 30 (docs/v2/agents.md still says 14); the ranges are "Today", "30 days" and
"All time" (AgentPanelKitStrings.days), the chart is "Last 30 days" with "New" under it; the By agent switch starts on 30 days and is not
stored (DashboardModel.range); the tab is stored (agentsTab); tabs = agents with a session in the 30 days or a process running;
PriceTable.standard (2026-11-03) prices Claude models only; active time = clock hours with an answer, capped at the session's span;
longest sessions = top 5 in the 30 days, 3 shown (DashboardContent LongestList prefix(3)); readers read the default places only (AgentPlaces: no CLAUDE_CONFIG_DIR, CODEX_HOME);
ClaudeCodeReader counts one line per message.id+requestId, skips forkedFrom lines and toolUseResult.usage, reads subagents/ and
subagents/workflows/; gone Claude Code files keep their numbers (AgentIndex.history); stats-cache.json is never read.
No Claude accounts in any tab since feat/acct-settings (2026-12-19): their cards are in Settings → Claude accounts (docs/v2/agents.md).
-->

## Ouvrir le tableau de bord

Appuyez sur <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd>, ou cliquez sur le bouton graphique à droite de la rangée d’onglets. Dans le panneau de Zembil dans la barre des menus, c’est la tuile **Agents** ; dans le menu classique de l’icône de la barre des menus, **Afficher les agents** ; les deux font aussi descendre le panneau.

Le tableau de bord s’ouvre comme un volet à droite de l’onglet où vous êtes, comme une scission. Faites glisser le séparateur pour lui donner plus ou moins de place. Fermez-le avec la même touche ou le même bouton, avec le repère de fermeture du volet, ou avec <kbd>⌘</kbd><kbd>W</kbd> quand il a le focus.

La première fois, Zembil lit tous les fichiers de session qu’il trouve et affiche sa progression (« Lecture de 120 fichiers sur 2 848 »). Ensuite, il ne lit que ce qui a changé, tant que vous voyez le tableau de bord, et rien quand vous ne le voyez pas.

## Onglets

En haut du tableau de bord se trouvent ses propres onglets : **Résumé**, puis un pour chaque agent qui a une session dans les 30 derniers jours ou qui tourne en ce moment. Zembil connaît Claude Code, Codex, OpenCode, Gemini CLI et Cursor. Un petit point sur l’onglet d’un agent signifie qu’une de ses sessions tourne en ce moment.

Cliquez sur un onglet, ou, quand le tableau de bord a le focus, utilisez <kbd>←</kbd> et <kbd>→</kbd> (<kbd>Home</kbd> et <kbd>End</kbd> pour le premier et le dernier). Le tableau de bord s’ouvre sur le dernier onglet choisi.

## Résumé

Le Résumé réunit tous les agents.

![L’onglet Résumé du tableau de bord des agents : les totaux d’aujourd’hui, des 30 jours et depuis toujours, puis les agents côte à côte](/img/docs/fr/agents-summary.webp "Résumé")

En haut, un tableau donne côte à côte **Auj.** (aujourd’hui), **30 jours** et **Depuis toujours** : **Tokens**, **Entrée**, **Sortie**, **Lectures du cache**, **Écritures dans le cache**, **Succès du cache**, **Sessions**, **Temps d’activité**, et l’**Estimation** quand il y en a une.

Sous **Par agent**, un graphique empile les tokens de chaque jour par agent, aux couleurs des agents, et chaque agent a sa ligne : ses tokens et sa part du total, ses sessions, les tokens par session, les succès du cache et son estimation. Le sélecteur à côté du titre choisit la période que comparent les lignes : **Auj.**, **30 jours** (la période de départ) ou **Depuis toujours**. Cliquez sur une ligne, ou sur **Détails ›**, pour ouvrir l’onglet de cet agent.

Viennent ensuite les sessions en cours, pour tous les agents, et l’estimation.

## Un seul agent

L’onglet d’un agent montre les mêmes chiffres pour cet agent seul.

![L’onglet Claude Code du tableau de bord des agents : tokens d’aujourd’hui, succès du cache, sessions en cours et les 30 derniers jours](/img/docs/fr/agents-claude.webp "L’onglet Claude Code")

- Trois tuiles : **Tokens aujourd’hui** (avec l’entrée nouvelle et la sortie en dessous), **Succès du cache** (avec ce qui a été écrit dans le cache aujourd’hui) et **En cours** (avec le nombre de sessions du jour).
- Le même tableau **Auj.**, **30 jours** et **Depuis toujours**.
- **30 derniers jours** : une barre par jour, celle d’aujourd’hui étiquetée **Auj.** quand le mot tient. En dessous, **Nouveaux** montre sur sa propre échelle uniquement l’entrée nouvelle et la sortie, les tokens qui ne viennent pas du cache. Ils ne représentent qu’une petite part du total et se verraient à peine dans le premier graphique.
- **Sessions en cours** : chacune avec son dossier, depuis quand elle a démarré, son modèle et ses tokens du jour.
- **Modèles** et **Projets** : les tokens par modèle et par dossier de projet.
- **Sessions les plus longues** : les trois sessions des 30 derniers jours qui ont le plus de temps d’activité. Chacune montre son temps d’activité et sa durée totale, du début à la fin.
- L’estimation.

Vos comptes Claude enregistrés ne sont pas dans le tableau de bord : leurs cartes sont dans Réglages → **Comptes Claude**. Voir [Comptes Claude](/docs/claude-accounts/).

L’onglet de Cursor est plus court. Cursor n’enregistre aucun décompte de tokens dans ses fichiers : son onglet le signale et montre ses sessions, leur temps d’activité et celles en cours, sans tokens ni estimation.

## Auj., 30 jours et Depuis toujours

- **Auj.** correspond à aujourd’hui selon l’horloge de votre Mac, depuis minuit.
- **30 jours** correspond à aujourd’hui et aux 29 jours précédents, les jours du graphique.
- **Depuis toujours** couvre toutes les sessions des fichiers que Zembil a lus, y compris les fichiers de Claude Code qui ont disparu depuis (voir plus bas).

Une session compte dans une période quand elle a une réponse dans cette période. **Temps d’activité** additionne, pour chaque session, les heures pendant lesquelles son modèle a répondu, mais jamais plus que le temps entre la première et la dernière réponse de la session. Deux agents au travail pendant la même heure comptent pour deux heures.

## Comment les tokens sont comptés

Chaque réponse d’un modèle porte quatre nombres, et Zembil les additionne :

| | Ce que c’est |
|---|---|
| **Entrée** | Ce qui a été envoyé au modèle de façon nouvelle, pas depuis le cache |
| **Sortie** | Ce que le modèle a écrit |
| **Écritures dans le cache** | L’entrée que le modèle a mise dans son cache de prompt |
| **Lectures du cache** | L’entrée que le modèle a relue depuis le cache, ce qui coûte beaucoup moins |

**Tokens** est la somme des quatre. **Succès du cache** est la part de toute l’entrée qui est venue du cache.

Chaque réponse compte une fois. Claude Code écrit une réponse dans son fichier une fois pour chacune de ses parties (du texte, un appel d’outil, un autre appel d’outil), chaque ligne avec les mêmes nombres ; Zembil compte la réponse, pas les lignes. Les lignes que Claude Code copie dans une session dérivée ne sont pas recomptées, pas plus que le total qu’un sous-agent rapporte à son parent, puisque le fichier propre du sous-agent est compté. Les sous-agents et les agents de workflow ont leurs propres fichiers, et ils sont comptés.

Pour Codex, qui compte la partie en cache dans son entrée, Zembil retire la partie en cache : les quatre nombres veulent ainsi dire la même chose pour tous les agents.

## Pourquoi les chiffres diffèrent des statistiques de Claude Code

L’onglet Stats de `/usage` dans Claude Code et le tableau de bord de Zembil ne comptent pas de la même façon : leurs totaux concordent donc rarement. Zembil lit les fichiers de session sur votre Mac et compte chaque réponse une fois. Les Stats de Claude Code :

- **Comptent chaque réponse plusieurs fois.** Elles additionnent chaque ligne sur laquelle une réponse a été écrite, une par partie. Là où cela a été mesuré, on arrivait à environ 2,3 fois le nombre réel de réponses.
- **Omettent les agents de workflow.** Zembil les compte.
- **Gardent les jours dont les fichiers ont disparu.** Claude Code supprime les fichiers de session après 30 jours, sauf si vous changez son réglage `cleanupPeriodDays`, et garde leurs totaux dans ses Stats. Zembil garde les chiffres de chaque fichier de Claude Code qu’il a lu : son **Depuis toujours** ne diminue donc pas quand les fichiers disparaissent. Mais il ne peut pas compter des fichiers supprimés avant qu’il ne les ait jamais lus : les jours antérieurs à l’installation de Zembil peuvent donc manquer.

## L’estimation

L’estimation est ce que coûteraient les tokens aux tarifs publics de l’API des modèles, d’après une grille de prix datée dans la note en dessous (« Tarifs publics de l’API du 3 nov. 2026 »). Les écritures dans le cache sont comptées à 1,25 fois le prix de l’entrée quand elles sont conservées 5 minutes, et à 2 fois quand elles sont conservées une heure.

Ce n’est pas votre facture. Les abonnements comme Claude Pro ou Max sont facturés autrement, et les prix changent. La grille ne contient que les modèles Claude : les tokens des autres modèles sont comptés, et la note indique combien n’ont pas de prix connu.

## Ce que lit Zembil

Zembil lit les fichiers propres aux agents, à leurs emplacements habituels, et rien d’autre :

| Agent | Fichiers |
|---|---|
| Claude Code | `~/.claude/projects` |
| Codex | `~/.codex/sessions` |
| OpenCode | `~/.local/share/opencode` |
| Gemini CLI | `~/.gemini/tmp` |
| Cursor | `~/.cursor/chats` |

Zembil n’en tire que des nombres, des heures, des noms de modèles, des identifiants de session et des noms de dossiers. Il ne garde ni n’affiche jamais le texte de vos messages, et un projet n’apparaît que sous le nom de son dossier. Les sessions conservées ailleurs, comme un profil Claude Code dans un autre dossier (`CLAUDE_CONFIG_DIR`), ne sont pas comptées.

Zembil garde son index de ces chiffres dans `~/Library/Application Support/Zembil/agents-index.plist`, pour ne pas tout relire à chaque démarrage. Pour en savoir plus : [Confidentialité](/docs/privacy/).
