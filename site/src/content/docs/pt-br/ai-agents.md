---
title: Claude Code e outros agentes
description: Como o Zembil enxerga o Claude Code e outros agentes de programação e avisa quando eles precisam de você.
section: agents
order: 1
---

Rode o Claude Code, o Codex ou outro agente de programação numa aba do Zembil, oculte o painel e vá cuidar de outra coisa. A aba, o entalhe e a barra de menus avisam quando o agente está trabalhando, quando terminou e quando precisa de você.

## Sem configuração

Não há nada para instalar no agente nem nada para configurar. O Zembil reconhece um agente pelo que já consegue ver na aba:

- o comando que você digitou, também via `npx` ou `pnpm dlx`;
- o programa que roda na aba, quando um alias ou uma função do shell o iniciou;
- o título de janela que o agente define.

O que o agente está fazendo vem do progresso e das notificações que ele envia ao terminal e dos sinais no título dele. O Claude Code também informa o estado dele diretamente ao Zembil: ele pergunta ao terminal se entende esses informes, e o Zembil diz que sim.

Quando o Zembil olha o programa que roda numa aba, ele lê só o nome do programa e os dois primeiros argumentos. O texto que vem do agente, como uma pergunta, é mostrado como texto simples.

## Quais agentes

O Zembil conhece Claude Code, Codex, OpenCode, Cursor Agent, Gemini CLI, Aider, Copilot CLI, Amp e Crush. Cada um ganha uma pequena marca na aba. Claude Code, Codex, OpenCode, Cursor e Gemini CLI têm marcas próprias; os outros dividem a marca de agentes.

![As marcas do Claude Code, Codex, Gemini CLI, OpenCode e Cursor, claras sobre fundo escuro](/img/docs/tool-marks.webp "As marcas são desenhos do próprio Zembil, não os logotipos dos fabricantes.")

O Zembil também conhece as ferramentas do dia a dia e dá marcas a elas: npm, pnpm, yarn, bun, deno, make, cargo, go, swift, gradle, pytest, vitest e jest; docker, docker compose, podman, kubectl, helm, k9s e terraform; git, lazygit e tig; ssh e mosh; vim, nvim, helix, nano, emacs, less, htop, btop e top.

## O que você vê

Um agente está sempre num destes estados:

| Estado | O que o Zembil diz | Na aba |
|---|---|---|
| Trabalhando | Claude Code está trabalhando | Uma luz que gira num anel |
| Aguardando você | Claude Code precisa de aprovação, tem uma pergunta, precisa que você inicie sessão ou aguarda você | Um ponto de interrogação e a palavra **aguardando** |
| Concluído | Claude Code concluiu | Um visto |
| Erro | Claude Code encontrou um erro | Um xis |
| Pronto | Claude Code está pronto (aberto, esperando seu próximo prompt) | A marca do agente |

Você vê o estado em três lugares:

- **Na aba.** Com o título da aba em **Automático** (Ajustes → **Aparência**), a aba diz qual é o assunto da sessão, por exemplo "Fix the login form", ao lado da marca do agente. O próprio Claude Code encontra esse assunto na sua conversa; se você der um nome à sessão com `/rename`, é ele que aparece. Enquanto não há um assunto, a aba diz "Claude Code".
- **No entalhe**, enquanto o painel está oculto. A ilha mostra a marca do agente e o que ele está fazendo. Aponte para a ilha para ver todas as abas em que algo está acontecendo. Mais em [O entalhe e os mascotes](/docs/notch/).
- **Na barra de menus.** O item do Zembil na barra de menus assume a marca da aba que mais precisa de você. Clique nele para ver cada aba com o estado ao lado, como **em execução**, **aguardando você** ou **concluído**.

## Quando um agente precisa de você

Quando um agente pede aprovação ou faz uma pergunta enquanto o painel está oculto:

1. A ilha abre um cartão: a marca do agente, o que ele está esperando e a pergunta, quando o agente enviou uma.
2. O Zembil toca o som de **Aguardando você**, a menos que você o tenha desativado. Veja [Sons](/docs/sounds/).
3. Clique em **Abrir Aba** no cartão. O painel desce naquela aba, com o painel do agente pronto para a sua resposta.

O cartão fica aberto pelo tempo definido em **Fica aberto** (Ajustes → **Entalhe**, 5 segundos no início) e enquanto o ponteiro estiver sobre ele, e depois encolhe para dentro do entalhe. Com **Fica aberto** em **Desativado**, nenhum cartão abre sozinho. Uma pergunta sempre chega ao entalhe, mesmo quando o agente trabalhou menos que o **Tempo mínimo** (veja abaixo).

Você responde na própria aba, como faria sem o Zembil.

> [!NOTE]
> Alguns agentes só perguntam tocando o sino do terminal ou dentro da própria tela. O Zembil não consegue ler essas perguntas, então a aba deles não passa para **aguardando**.

## Outros comandos longos

Builds, execuções de testes e deploys recebem o mesmo cuidado. O shell do Zembil informa quando cada comando começa e termina.

- Enquanto um comando roda, a aba dele mostra o anel girando. Um programa que informa o progresso vai enchendo o anel à medida que avança.
- Quando termina um comando que rodou por um tempo, a ilha mostra se ele concluiu ou falhou e quanto tempo levou.
- Em execuções de testes, o Zembil conta os resultados pela própria saída da execução, como "214 passaram" ou "3 falharam". Isso funciona com jest, vitest, pytest, cargo, go, deno, bun, mocha, XCTest, Swift Testing e gradle. Uma execução com testes que falharam conta como falha, mesmo quando o comando terminou sem erro.

Comandos mais curtos que o **Tempo mínimo** (Ajustes → **Entalhe**, 10 segundos no início) nunca chegam ao entalhe, então um `ls` rápido fica em silêncio. Defina 0 para ver todos os comandos.

Para ver quantos tokens seus agentes usaram, abra [O painel de agentes](/docs/agents-dashboard/).
