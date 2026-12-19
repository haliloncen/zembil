---
title: O painel de agentes
description: "Veja o que seus agentes fizeram: sessões, tokens, modelos e projetos, hoje ou ao longo do tempo."
section: agents
order: 2
---

## Abrir o painel de agentes

Pressione <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd> ou clique no botão de gráfico à direita da fileira de abas. No painel do Zembil na barra de menus, é o bloco **Agentes**; no menu clássico do ícone da barra de menus, **Mostrar Agentes**. Os dois também fazem o painel descer.

O painel de agentes abre como um painel à direita da aba em que você está, como uma divisão. Arraste a divisória para dar mais ou menos espaço a ele. Feche-o com a mesma tecla ou o mesmo botão, com a marca de fechar do painel ou com <kbd>⌘</kbd><kbd>W</kbd> enquanto ele está com o foco.

Na primeira vez, o Zembil lê todos os arquivos de sessão que encontra e mostra o progresso ("Lendo 120 de 2.848 arquivos"). Depois disso, ele lê só o que mudou, enquanto você consegue ver o painel de agentes, e nada enquanto não consegue.

## Abas

No topo do painel de agentes ficam as abas dele: **Resumo** e depois uma para cada agente que tem uma sessão nos últimos 30 dias ou está rodando agora. O Zembil conhece Claude Code, Codex, OpenCode, Gemini CLI e Cursor. Um pontinho na aba de um agente quer dizer que uma das sessões dele está rodando agora.

Clique numa aba ou, enquanto o painel de agentes está com o foco, use <kbd>←</kbd> e <kbd>→</kbd> (<kbd>Home</kbd> e <kbd>End</kbd> para a primeira e a última). O painel de agentes abre na aba que você escolheu por último.

## Resumo

O Resumo junta todos os agentes.

![A aba Resumo do painel de agentes: totais de hoje, 30 dias e todo o período e, depois, os agentes lado a lado](/img/docs/pt-br/agents-summary.webp "Resumo")

No topo, uma tabela mostra **Hoje**, **30 dias** e **Todo o período** lado a lado: **Tokens**, **Entrada**, **Saída**, **Lidos do cache**, **Gravados no cache**, **Acertos no cache**, **Sessões**, **Tempo de atividade** e a **Estimativa**, quando existe.

Em **Por agente**, um gráfico empilha os tokens de cada dia por agente, nas cores dos agentes, e cada agente ganha uma linha: os tokens dele e a parte dele no total, as sessões, os tokens por sessão, os acertos no cache e a estimativa. O seletor ao lado do título escolhe qual período as linhas comparam: **Hoje**, **30 dias** (onde começa) ou **Todo o período**. Clique numa linha, ou em **Detalhes ›**, para abrir a aba daquele agente.

Abaixo vêm as sessões em execução agora, de todos os agentes, e a estimativa.

## Um agente

A aba de um agente mostra os mesmos números só para ele.

![A aba Claude Code do painel de agentes: tokens de hoje, acertos no cache, sessões em execução agora e os últimos 30 dias](/img/docs/pt-br/agents-claude.webp "A aba Claude Code")

- Três blocos: **Tokens hoje** (com a entrada nova e a saída embaixo), **Acertos no cache** (com o que foi gravado no cache hoje) e **Em execução agora** (com o número de sessões de hoje).
- A mesma tabela de **Hoje**, **30 dias** e **Todo o período**.
- **Últimos 30 dias**: uma barra por dia, com a de hoje marcada como **Hoje** onde a palavra cabe. Embaixo, **Novos** mostra, numa escala própria, só a entrada nova e a saída, os tokens que não vieram do cache. Eles são uma pequena parte do total e mal apareceriam no primeiro gráfico.
- **Sessões em execução**: cada uma com a pasta, há quanto tempo começou, o modelo e os tokens de hoje.
- **Modelos** e **Projetos**: tokens por modelo e por pasta de projeto.
- **Sessões mais longas**: as três sessões dos últimos 30 dias com mais tempo de atividade. Cada uma mostra o tempo de atividade e quanto durou do início ao fim.
- A estimativa.

Suas contas do Claude salvas não ficam no painel de agentes: os cartões delas estão em Ajustes → **Contas do Claude**. Veja [Contas do Claude](/docs/claude-accounts/).

A aba do Cursor é mais curta. O Cursor não guarda contagens de tokens nos arquivos dele, então a aba avisa isso e mostra as sessões, o tempo de atividade delas e as que estão rodando agora, sem tokens nem estimativa.

## Hoje, 30 dias e Todo o período

- **Hoje** é o dia de hoje no relógio do seu Mac, desde a meia-noite.
- **30 dias** é hoje e os 29 dias anteriores, os dias do gráfico.
- **Todo o período** é cada sessão nos arquivos que o Zembil leu, inclusive arquivos do Claude Code que já não existem (veja abaixo).

Uma sessão conta num período quando tem uma resposta nesse período. **Tempo de atividade** soma, para cada sessão, as horas em que o modelo dela respondeu, mas nunca mais que o tempo entre a primeira e a última resposta da sessão. Dois agentes trabalhando na mesma hora contam como duas horas.

## Como os tokens são contados

Cada resposta de um modelo traz quatro números, e o Zembil os soma:

| | O que é |
|---|---|
| **Entrada** | O que foi enviado ao modelo pela primeira vez, sem vir do cache |
| **Saída** | O que o modelo escreveu |
| **Gravados no cache** | Entrada que o modelo colocou no cache de prompts |
| **Lidos do cache** | Entrada que o modelo leu de volta do cache, o que custa bem menos |

**Tokens** é a soma dos quatro. **Acertos no cache** é a parte de toda a entrada que veio do cache.

Cada resposta conta uma vez. O Claude Code grava uma resposta no arquivo uma vez para cada parte dela (texto, uma chamada de ferramenta, outra chamada de ferramenta), cada linha com os mesmos números; o Zembil conta a resposta, não as linhas. Linhas que o Claude Code copia para uma sessão bifurcada não são contadas de novo, nem o total que um subagente informa de volta ao agente pai, porque o arquivo do próprio subagente é contado. Subagentes e agentes de workflow têm arquivos próprios, e eles são contados.

No Codex, que conta a parte em cache dentro da entrada, o Zembil tira a parte em cache, então os quatro números querem dizer o mesmo para todos os agentes.

## Por que os números diferem das estatísticas do próprio Claude Code

A aba Stats do `/usage` do Claude Code e o painel de agentes do Zembil contam de jeitos diferentes, então os totais raramente batem. O Zembil lê os arquivos de sessão no seu Mac e conta cada resposta uma vez. As Stats do Claude Code:

- **Contam cada resposta várias vezes.** Elas somam cada linha em que uma resposta foi gravada, uma por parte. Onde isso foi medido, deu cerca de 2,3 vezes o número real de respostas.
- **Deixam de fora os agentes de workflow.** O Zembil os conta.
- **Mantêm dias cujos arquivos já não existem.** O Claude Code apaga os arquivos de sessão depois de 30 dias, a menos que você mude o ajuste `cleanupPeriodDays` dele, e mantém os totais nas Stats. O Zembil guarda os números de cada arquivo do Claude Code que leu, então o **Todo o período** dele não diminui quando os arquivos somem. Mas ele não consegue contar arquivos que foram apagados antes de ele lê-los, então dias de antes da instalação do Zembil podem faltar.

## A estimativa

A estimativa é quanto os tokens custariam pelos preços de tabela da API dos modelos, segundo uma tabela de preços com a data na nota embaixo dela ("Preços de tabela da API de 3 de nov. de 2026"). Gravações no cache custam 1,25 vez o preço de entrada quando ficam guardadas por 5 minutos e 2 vezes quando ficam por uma hora.

Isso não é a sua fatura. Assinaturas como Claude Pro ou Max são cobradas de outro jeito, e os preços mudam. A tabela só tem modelos Claude: tokens de outros modelos são contados, e a nota diz quantos não têm preço conhecido.

## O que o Zembil lê

O Zembil lê os arquivos dos próprios agentes nos lugares de sempre, e nada mais:

| Agente | Arquivos |
|---|---|
| Claude Code | `~/.claude/projects` |
| Codex | `~/.codex/sessions` |
| OpenCode | `~/.local/share/opencode` |
| Gemini CLI | `~/.gemini/tmp` |
| Cursor | `~/.cursor/chats` |

Deles, o Zembil pega só números, horários, nomes de modelos, ids de sessão e nomes de pastas. Ele nunca guarda nem mostra o texto das suas mensagens, e um projeto aparece só pelo nome da pasta. Sessões guardadas em outro lugar, como um perfil do Claude Code em outra pasta (`CLAUDE_CONFIG_DIR`), não são contadas.

O Zembil guarda o índice desses números em `~/Library/Application Support/Zembil/agents-index.plist`, para não ler tudo de novo a cada abertura. Mais em [Privacidade](/docs/privacy/).
