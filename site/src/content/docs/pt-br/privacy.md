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
- `platform.claude.com`, para renovar o login de uma conta salva que não está em uso, quando o uso dela é lido ou antes que o Zembil troque para ela.

O Zembil nunca renova o login que o Claude Code está usando; o Claude Code faz isso sozinho. Com as contas do Claude desativadas, o Zembil não lê nenhum login e não envia nada à Anthropic. Veja [Contas do Claude](/docs/claude-accounts/).

**Páginas da web e arquivos Markdown na prévia**, só depois que você clica em **Carregar**. Um arquivo HTML ou Markdown que você abre na [prévia](/docs/preview-card/) não consegue acessar a internet por conta própria. Quando ele faz referência à internet, a prévia avisa, e **Carregar** permite que essa página, e só ela, busque o que pedir até você fechar a prévia; um arquivo Markdown busca só as imagens dele.

Todo o resto que você vê no Zembil, como o entalhe, o painel de agentes e o restante da prévia, é feito no seu Mac.

## O que o Zembil lê no seu Mac

- **O que roda no terminal**, para mostrar e para saber o que uma aba está fazendo: o texto, o comando que roda, a pasta dele e quando ele termina. O Zembil inicia o zsh com uma pequena integração própria que informa essas coisas; seus próprios arquivos do zsh são lidos como sempre e não são alterados. Nada disso é registrado em log. Só é gravado em disco para restaurar suas abas na próxima vez: veja "Suas abas e o que elas mostravam" mais abaixo.
- **Os arquivos de sessão dos agentes**, para o [painel de agentes](/docs/agents-dashboard/), e só enquanto ele está na tela: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`) e Cursor Agent (`~/.cursor/chats`). O Zembil tira deles só números: tokens, horários, nomes de modelos, ids de sessão e pastas de projeto. Ele pula o texto das suas conversas: ele nunca é decodificado, guardado nem mostrado.
- **A lista de processos em execução**, para mostrar quais sessões de agentes rodam agora e o que os comandos de uma aba consomem (CPU, memória).
- **Arquivos e pastas que aparecem no terminal**, quando você aponta para eles: se existem e de que tipo são e, para a lista do <kbd>⌘</kbd><kbd>Y</kbd>, quando mudaram pela última vez e no máximo os primeiros 8 KB deles, para distinguir texto de outros arquivos. O resto de um arquivo só é lido quando você o abre na [prévia](/docs/preview-card/) e, com uma página da web ou um arquivo Markdown, também o que ele usa: arquivos da pasta da página ou as imagens citadas no texto. Veja [Caminhos e links inteligentes](/docs/smart-paths/).
- **Com as contas do Claude ativadas**: o login do Claude Code nas suas Chaves (ou em `~/.claude/.credentials.json`, se o Claude Code o guarda ali) e a conta com que ele está conectado em `~/.claude.json`, para salvar contas e, numa troca ou num novo login, para mudá-las.

## Sua área de transferência

O que você mesmo copia, selecionando texto ou com <kbd>⌘</kbd><kbd>C</kbd>, vai direto para a área de transferência. Um programa no terminal só pode pedir, mesmo um em outro computador via ssh, como fazem o vim, o tmux e o Claude Code: o Zembil mostra o texto com a pergunta **Copiar este texto?**, e nada é copiado até você clicar em **Copiar**. Nenhum programa pode ler sua área de transferência pelo Zembil.

## O que o Zembil guarda

| O quê | Onde |
|---|---|
| Seus ajustes | `~/Library/Preferences/works.halil.zembil.plist` |
| Com **Restaurar as abas ao abrir o Zembil** ativado (no início ele está): suas abas e, desde que o Zembil é encerrado até abrir de novo, o texto que elas mostravam. Mais detalhes abaixo | `~/Library/Application Support/Zembil/Session` |
| O índice do painel de agentes: até onde cada arquivo de agente foi lido e os números dele, nunca texto | `~/Library/Application Support/Zembil/agents-index.plist` |
| Com as contas do Claude ativadas: nomes, endereços de e-mail, os ids da Anthropic para a conta e a organização dela, o nome da organização, planos, leituras de uso, quando cada login expira e a ordem das contas. Depois de um novo login, também uma marca curta e irreversível do login que o Claude Code tinha antes; não dá para recriar nenhum login a partir dela. O arquivo nunca contém um login | `~/Library/Application Support/Zembil/accounts.json` |
| Com as contas do Claude ativadas: o histórico das contas (trocas com horário, motivo e porcentagens), nunca um login | `~/Library/Application Support/Zembil/accounts-history.json` |
| Com as contas do Claude ativadas: os logins das suas contas salvas e cópias de logins que o Zembil encontrou e que não pertenciam a nenhuma conta salva | Suas Chaves de início de sessão, um item por login em `works.halil.zembil.accounts` |
| Cliques nos ícones da barra de menus, para encontrar problemas na barra de menus: horários, posições na tela e o que o Zembil decidiu, nunca um título de aba, caminho, conta ou texto digitado | `~/Library/Logs/Zembil/menubar.log`, no máximo 64 KB e um arquivo mais antigo |
| Uma cópia de uma imagem que você arrasta para o terminal de outro app, como um navegador, para que o programa no terminal possa abri-la | `ghostty-paste` na sua pasta temporária; cópias com mais de um dia somem na próxima vez que você arrastar uma imagem |
| Atualizações baixadas, até serem instaladas | `~/Library/Caches/works.halil.zembil` |
| Um arquivo vazio que impede uma segunda cópia do Zembil de abrir | `~/Library/Application Support/Zembil/running.lock` |

O macOS também pode guardar um pequeno cache da web para a verificação de atualizações em `~/Library/HTTPStorages/works.halil.zembil`. O Zembil grava algumas linhas sobre si mesmo no log do sistema do macOS, como quando abre e qual tecla global pegou, nunca o que acontece num shell.

### Suas abas e o que elas mostravam

**Restaurar as abas ao abrir o Zembil**, em Ajustes → **Geral**, vem ativado no início. Enquanto está ativado, o Zembil guarda em `~/Library/Application Support/Zembil/Session`:

- **Suas abas**: a ordem e as divisões delas, a pasta de cada painel, os nomes que você deu às abas e em quais painéis o Claude Code estava rodando. O Zembil grava isso pouco depois de cada mudança e ao ser encerrado.
- **O que seus painéis mostravam**: quando o Zembil é encerrado, o texto de cada painel, com as cores e tudo o que você podia ver rolando para trás. São no máximo as últimas 10.000 linhas (4 MB) de um painel e 32 MB no total. A tela de um programa que ocupa o painel inteiro, como o vim, fica de fora.

Esse texto pode conter qualquer coisa que seus comandos imprimiram, até uma senha ou uma chave. Os arquivos não são criptografados, mas só a sua conta de usuário pode lê-los, e a pasta fica fora dos backups do Time Machine.

Na próxima vez que abre, o Zembil mostra o texto de novo e apaga esses arquivos. A lista de abas fica enquanto o botão estiver ativado.

Para não guardar nada disso, desative o botão: o Zembil apaga as abas e o texto na hora. A pergunta que o Zembil faz quando você o encerra com comandos rodando tem o mesmo botão.

Para remover tudo o que o Zembil guarda, veja [Desinstalar](/docs/uninstall/).

## Este site

Este site não tem cookies, rastreadores nem fontes da web e não carrega nada de outros servidores. Onde o site mostra um vídeo, o player do YouTube só carrega de `youtube-nocookie.com` quando você pressiona Play.
