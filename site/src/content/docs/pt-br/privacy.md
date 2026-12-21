---
title: Privacidade
description: O que o Zembil lê, o que guarda e o que sai do seu Mac.
section: help
order: 1
---

O Zembil é um terminal, então ele vê o que você digita e o que seus comandos imprimem. Isso fica no seu Mac. Esta página lista tudo o que o Zembil lê, guarda e envia.

## Sem rastreamento

O Zembil não tem análises de uso, telemetria, envio de relatórios de falha, anúncios nem cadastro. Ele não conta como você o usa e não envia para lugar nenhum o que acontece no seu terminal.

## Sem permissões especiais

O Zembil não pede acesso de Acessibilidade, Monitoramento de Entrada nem Gravação de Tela. A [tecla global](/docs/global-key/) funciona sem eles.

Os comandos que você executa no Zembil rodam como parte do Zembil. Então, quando um comando quer acessar sua pasta Mesa, Documentos ou Downloads, um disco de rede ou removível, sua rede local, a câmera, o microfone ou outro app, o macOS pergunta em nome do Zembil, por exemplo "Um comando que você executou no terminal quer acessar sua pasta Mesa." O que você permitir ali vale para os comandos que você executa no Zembil.

## O que passa pela rede

Só três coisas, e as duas últimas só se você pedir.

**Atualizações.** Uma vez por dia o Zembil pergunta a `zembil.halil.works` se há uma versão mais nova. O pedido informa ao servidor qual versão do Zembil você tem; o perfil de sistema opcional que o atualizador (Sparkle) pode enviar fica desativado. Uma versão nova é baixada das releases do Zembil no GitHub, e o Zembil confere a assinatura dela antes de desempacotá-la. Você pode escolher instalar as atualizações por conta própria: veja [Atualizações](/docs/updates/).

**Contas do Claude**, só enquanto você as tiver ativado em Ajustes → **Contas do Claude**. Nesse caso o Zembil pergunta à Anthropic, com o próprio login de cada conta salva:

- `api.anthropic.com`, pelos limites de uso e pelo plano de cada conta;
- `platform.claude.com`, para renovar o login de uma conta salva que não está em uso, quando o uso dela é lido ou você troca para ela.

O Zembil nunca renova o login que o Claude Code está usando; o Claude Code faz isso sozinho. Com as contas do Claude desativadas, o Zembil não lê nenhum login e não envia nada à Anthropic. Veja [Contas do Claude](/docs/claude-accounts/).

**Páginas da web na prévia**, só depois que você clica em **Carregar**. Um arquivo HTML que você abre na [prévia](/docs/preview-card/) não consegue acessar a internet por conta própria. Quando ele faz referência à internet, a prévia avisa, e **Carregar** permite que essa página, e só ela, busque o que pedir até você fechar a prévia.

Todo o resto que você vê no Zembil, como o entalhe, o painel de agentes e o restante da prévia, é feito no seu Mac.

## O que o Zembil lê no seu Mac

- **O que roda no terminal**, para mostrar e para saber o que uma aba está fazendo: o texto, o comando que roda, a pasta dele e quando ele termina. O Zembil inicia o zsh com uma pequena integração própria que informa essas coisas; seus próprios arquivos do zsh são lidos como sempre e não são alterados. Nada disso é gravado em disco nem registrado em log.
- **Os arquivos de sessão dos agentes**, para o [painel de agentes](/docs/agents-dashboard/), e só enquanto ele está na tela: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`) e Cursor Agent (`~/.cursor/chats`). O Zembil tira deles só números: tokens, horários, nomes de modelos, ids de sessão e pastas de projeto. Ele pula o texto das suas conversas: ele nunca é decodificado, guardado nem mostrado.
- **A lista de processos em execução**, para mostrar quais sessões de agentes rodam agora e o que os comandos de uma aba consomem (CPU, memória).
- **Arquivos e pastas que aparecem no terminal**, quando você aponta para eles: se existem e de que tipo são e, para a lista do <kbd>⌘</kbd><kbd>Y</kbd>, quando mudaram pela última vez. O conteúdo de um arquivo só é lido quando você o abre na [prévia](/docs/preview-card/). Veja [Caminhos e links inteligentes](/docs/smart-paths/).
- **Com as contas do Claude ativadas**: o login do Claude Code nas suas Chaves (ou em `~/.claude/.credentials.json`, se o Claude Code o guarda ali) e a conta com que ele está conectado em `~/.claude.json`, para salvar contas e, quando você troca, para mudá-las.

## O que o Zembil guarda

| O quê | Onde |
|---|---|
| Seus ajustes | `~/Library/Preferences/works.halil.zembil.plist` |
| O índice do painel de agentes: até onde cada arquivo de agente foi lido e os números dele, nunca texto | `~/Library/Application Support/Zembil/agents-index.plist` |
| Com as contas do Claude ativadas: nomes, endereços de e-mail, planos, leituras de uso e a ordem das contas, nunca um login | `~/Library/Application Support/Zembil/accounts.json` |
| Com as contas do Claude ativadas: o histórico das contas (trocas com horário, motivo e porcentagens), nunca um login | `~/Library/Application Support/Zembil/accounts-history.json` |
| Com as contas do Claude ativadas: os logins das suas contas salvas | Suas Chaves de início de sessão, um item por conta em `works.halil.zembil.accounts` |
| Cliques nos ícones da barra de menus, para encontrar problemas na barra de menus: horários, posições na tela e o que o Zembil decidiu, nunca um título de aba, caminho, conta ou texto digitado | `~/Library/Logs/Zembil/menubar.log`, no máximo 64 KB e um arquivo mais antigo |
| Atualizações baixadas, até serem instaladas | `~/Library/Caches/works.halil.zembil` |
| Um arquivo vazio que impede uma segunda cópia do Zembil de abrir | `~/Library/Application Support/Zembil/running.lock` |

O macOS também pode guardar um pequeno cache da web para a verificação de atualizações em `~/Library/HTTPStorages/works.halil.zembil`. O Zembil grava algumas linhas sobre si mesmo no log do sistema do macOS, como quando abre e qual tecla global pegou, nunca o que acontece num shell.

Para remover tudo isso, veja [Desinstalar](/docs/uninstall/).

## Este site

Este site não tem cookies, rastreadores nem fontes da web e não carrega nada de outros servidores. Onde o site mostra um vídeo, o player do YouTube só carrega de `youtube-nocookie.com` quando você pressiona Play.
