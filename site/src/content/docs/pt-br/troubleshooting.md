---
title: Solução de problemas e perguntas frequentes
description: Respostas para quando algo não funciona como você espera.
section: help
order: 2
---

## F1 não faz nada

- **A fileira de cima do teclado controla o brilho e o som.** Em muitos Macs é assim. Pressione <kbd>fn</kbd><kbd>F1</kbd> ou ative **Usar F1, F2 etc. como teclas de função padrão** em Ajustes do Sistema → Teclado → Atalhos de Teclado… → Teclas de Função. Quando o seu Mac precisa de <kbd>fn</kbd>, Ajustes → **Atalhos** avisa embaixo da tecla: "Neste Mac, pressione com fn".
- **O Zembil usa F2.** Se outro app já tinha F1 quando você abriu o Zembil pela primeira vez, o Zembil ficou com F2 e avisou: "O Zembil usa F2". Pressione <kbd>F2</kbd> ou escolha outra tecla em Ajustes → **Atalhos**.
- **Outro app também usa F1.** Nesse caso o Zembil diz "F1 está em uso por outro app" no entalhe, no painel da barra de menus e em Ajustes → **Atalhos**. F1 pode abrir os dois apps ao mesmo tempo. Clique em **Usar F2** (oferecido a menos que F2 também esteja ocupada) ou em **Alterar Atalho…** para pressionar uma tecla sua.
- **O sistema recusou a tecla.** O Zembil diz "Não foi possível registrar F1" com um número de erro. Escolha outra tecla em Ajustes → **Atalhos**.
- **O Zembil não está aberto.** Procure o item dele na barra de menus. Se não estiver lá, abra o Zembil pela pasta Aplicativos.

Alguns apps capturam teclas de jeitos que nenhum outro app consegue ver. Se F1 continuar sem fazer nada, escolha outra tecla. Mais em [A tecla global](/docs/global-key/).

## O painel desce na tela errada

O painel desce na tela em que está o ponteiro. Oculte-o, mova o ponteiro para a tela que você quer e pressione <kbd>F1</kbd> de novo.

## O painel não some quando clico em outro lugar

É de propósito: o painel fica aberto até você ocultá-lo, para você acompanhar um comando enquanto trabalha em outro app. Pressione <kbd>F1</kbd> de novo ou clique em **Ocultar Zembil** no painel da barra de menus. Se você prefere que o painel saia da frente sozinho, veja [Mostrar e ocultar](/docs/panel/#mostrar-e-ocultar).

O painel também some quando você fecha a última aba. Uma aba nova espera você na próxima vez que ele descer.

## O texto fica difícil de ler sobre a minha mesa

Abra Ajustes → **Painel**. Aumente a **Opacidade** ou defina **Fundo** como **Opaco**. **Contraste do texto**, logo abaixo, mostra o quanto o texto está legível; abaixo de 7:1 aparece um sinal de alerta. Veja [O painel](/docs/panel/).

## O entalhe não mostra nada

- **O painel está aberto.** A ilha mostra o que suas abas estão fazendo enquanto o painel está oculto. Com o painel aberto, quem mostra são as abas.
- **O status está desativado.** Ative **Mostrar status com o painel oculto** em Ajustes → **Entalhe**.
- **O comando foi curto.** Comandos mais curtos que o **Tempo mínimo** (10 segundos no início) nunca chegam ao entalhe. Diminua esse valor em Ajustes → **Entalhe**, até 0.
- **Os cartões estão desativados.** Com **Fica aberto** em **Desativado**, nenhum cartão abre sozinho: o resultado aparece em poucas palavras ao lado do entalhe por um momento. Aponte para a ilha para ver mais.
- **Sua tela não tem entalhe.** O Zembil mostra uma pequena cápsula na barra de menus no lugar dele, enquanto **Mostrar na barra de menus sem entalhe** estiver ativado.

Mais em [O entalhe e os mascotes](/docs/notch/).

## Um agente não é reconhecido

O Zembil conhece os agentes listados em [Claude Code e outros agentes](/docs/ai-agents/). Ele os reconhece pelo comando que você digitou, pelo programa que roda na aba e pelo título de janela que o agente define. Algumas coisas escondem um agente:

- **Um script seu o inicia.** O Zembil vê o script, não o agente. Ele ainda consegue identificar pelo título de janela que o agente define, e o Claude Code pelos próprios informes.
- **Ele roda dentro do tmux ou do screen, ou em outro computador via ssh.** O Zembil vê tmux, screen ou ssh na aba, então o agente pode não ser reconhecido.
- **Ele não está na lista.** O Zembil ainda mostra quando o comando dele começa, quanto tempo roda e como termina.

Se a aba mostra o agente mas nunca passa para **aguardando**: alguns agentes só perguntam tocando o sino do terminal ou dentro da própria tela, e o Zembil não consegue ler essas perguntas.

## Os números do painel de agentes parecem errados

O total de tokens no [painel de agentes](/docs/agents-dashboard/) do Zembil costuma ser diferente das Stats do `/usage` do Claude Code. Os dois estão certos sobre coisas diferentes:

- **O Claude Code conta uma resposta mais de uma vez.** Os arquivos dele têm uma linha para cada parte de uma resposta (um texto, uma chamada de ferramenta), e cada linha repete os números da resposta. As Stats dele somam todas as linhas: nas nossas medições, cerca de 2,3 vezes as respostas reais. O Zembil conta cada resposta uma vez.
- **O Claude Code deixa de fora os agentes de workflow.** O Zembil também conta os agentes que os workflows iniciam.
- **O Claude Code apaga transcrições antigas, depois de 30 dias se você não mudou isso, mas as Stats dele mantêm os totais.** O Zembil conta o que encontra nos arquivos do seu Mac. Ele guarda os números de arquivos que o Claude Code apaga depois, mas dias apagados antes de o Zembil lê-los pela primeira vez não entram no **Todo o período** dele.

Mais duas coisas para saber:

- O custo é uma estimativa pelos preços de tabela da API. Assinaturas não são levadas em conta.
- O Cursor não guarda contagens de tokens no disco, então o Zembil mostra só as sessões e o tempo de atividade dele.

## O Zembil não abre ao iniciar sessão

- Confira se **Abrir ao iniciar sessão** está ativado em Ajustes → **Geral**.
- Se aparecer **Aguardando sua aprovação nos Ajustes do Sistema.**, clique em **Abrir Itens de Início…** e permita o Zembil ali.
- Ao iniciar sessão, o Zembil abre em silêncio: nenhum painel desce, só o item dele aparece na barra de menus. Pressione <kbd>F1</kbd> para fazer o painel descer.
- O macOS abre a cópia do Zembil em que você ativou o botão. Se agora você usa outra cópia, desative e ative o botão de novo nela.

Mais em [Ajustes](/docs/settings/).

## A atualização não instala

O Zembil procura uma versão nova uma vez por dia, baixa em segundo plano e instala quando você encerra o Zembil. Então a atualização espera até você encerrar:

- O entalhe diz "O Zembil 1.0.1 está pronto" (com o número da nova versão). Clique em **Reiniciar agora** para instalar já. Se houver comandos rodando, o Zembil pergunta antes, porque reiniciar os interrompe.
- Com o painel aberto, a ilha fica oculta; o aviso chega quando você oculta o painel. O painel do Zembil na barra de menus também mostra a atualização, com **Reiniciar agora**.
- Se **Baixar e instalar automaticamente** estiver desativado (em **Sobre**), o entalhe diz "O Zembil 1.0.1 está disponível" com **Ver atualização** e **Mais tarde**.

Para verificar à mão, clique em **Verificar Atualizações…** no painel do Zembil na barra de menus ou em **Sobre**.

Se você instalou o Zembil com o Homebrew, ele continua se atualizando sozinho. O `brew upgrade` não mexe nele. Mais em [Atualizações](/docs/updates/).

## O Zembil é gratuito?

Sim. O Zembil é de código aberto sob a licença Apache 2.0. O nome Zembil, o ícone e os mascotes não são cobertos pela licença.

## Por que ele não está na Mac App Store?

Um terminal precisa iniciar o seu shell de verdade, e a sandbox da App Store não permite isso. Por isso o Zembil vem do GitHub, assinado com um Developer ID e autenticado (notarized) pela Apple, então abre como qualquer outro app do Mac.
