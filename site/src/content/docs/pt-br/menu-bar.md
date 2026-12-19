---
title: A barra de menus
description: "O ícone do Zembil na barra de menus: o painel, o menu e o item de contas."
section: app
order: 1
---

O Zembil não tem ícone no Dock. A casa dele é o morcego na barra de menus: dali você chega a tudo, mesmo quando não lembra de uma tecla.

O ícone é sempre o morcego. Como estão suas abas (um comando longo rodando, um agente esperando por você, uma compilação que falhou) quem mostra é o [entalhe](/docs/notch/), ou, numa tela sem entalhe, a pequena cápsula no meio da barra de menus.

## O painel do Zembil

Clique no ícone e um painel de vidro fica pendurado nele. De cima para baixo:

- **O cabeçalho**: o nome e a versão do Zembil e a tecla que mostra e oculta o terminal ("**F1** mostra e oculta"). O alto-falante à direita silencia e reativa os [sons](/docs/sounds/) do Zembil. O painel continua aberto quando você clica nele.
- **Mostrar Zembil** faz o terminal descer; enquanto ele está aberto, o botão diz **Ocultar Zembil**.
- **Nova aba** abre uma aba nova e mostra o Zembil. **Ajustes** abre a janela de ajustes. **Agentes** abre o [painel de agentes](/docs/agents-dashboard/), na aba que você escolheu por último.
- **Abas**: todas as abas abertas, com o estado à direita, como "em execução", "aguardando você", "concluído" ou "falhou". A aba atual fica em negrito. Clique numa linha para mostrar o Zembil nessa aba. Se uma aba tem [painéis divididos](/docs/splits/) que também estão ocupados, cada um ganha a própria linha menor embaixo da aba. Com mais de 8 linhas, a lista rola.
- **Contas do Claude**, enquanto esse recurso está ativado: a conta ativa com o uso dela, como "5 h 64% · semana 41%". Clique para abrir o painel de contas. Veja [Contas do Claude](/docs/claude-accounts/).
- **Embaixo**: **Verificar Atualizações…**, **Sobre**, **Tour** (começa o tour de novo) e **Encerrar**. **Sobre** abre a seção Sobre da janela de ajustes.

![O painel do Zembil embaixo do ícone da barra de menus: Mostrar Zembil, os blocos Nova aba, Ajustes e Agentes, três abas com seus estados, o uso de uma conta do Claude e, embaixo, Verificar Atualizações…, Sobre, Tour e Encerrar](/img/docs/pt-br/menu-panel.webp "Clique no ícone do Zembil.")

Às vezes o topo do painel diz mais:

- **Um problema com a tecla**: um aviso laranja aparece no lugar de "F1 mostra e oculta", como "F1 está em uso por outro app", com **Usar F2** e **Alterar Atalho…**. Veja [A tecla global](/docs/global-key/#quando-outro-app-já-usa-a-tecla).
- **Uma atualização** à espera ganha uma linha embaixo do cabeçalho: "O Zembil 1.0.1 está pronto" com **Reiniciar agora** ou, quando a instalação automática está desativada, "O Zembil 1.0.1 está disponível" com **Ver atualização**. Veja [Atualizações](/docs/updates/).

Clique de novo no ícone, clique em qualquer outro lugar ou pressione <kbd>Esc</kbd> para fechar o painel. O painel do terminal fica onde estava: abrir este painel nunca faz o terminal descer sozinho.

## Teclado no painel

O painel recebe o teclado assim que abre, então você pode usá-lo sem o mouse:

| Teclas | O que fazem |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Passam de linha em linha |
| <kbd>←</kbd> <kbd>→</kbd> | Andam ao longo de uma linha, como os três blocos |
| <kbd>⇥</kbd> e <kbd>⇧</kbd><kbd>⇥</kbd> | Percorrem todos os itens |
| <kbd>Return</kbd> ou <kbd>Space</kbd> | Escolhe |
| <kbd>⌘</kbd><kbd>T</kbd> | Nova aba |
| <kbd>⌘</kbd><kbd>,</kbd> | Ajustes |
| <kbd>⌘</kbd><kbd>Q</kbd> | Encerra o Zembil |
| <kbd>Esc</kbd> | Fecha o painel |

Quando o painel fecha, o teclado volta para onde estava. Uma tecla que você segura para fechar o painel, como <kbd>Esc</kbd>, não chega ao terminal atrás dele.

## O menu clássico

Clique com o botão direito no ícone, ou clique com Control, para um menu simples com as mesmas opções:

- **Mostrar Painel** ou **Ocultar Painel**, com a tecla depois, como em "Mostrar Painel (F1)"
- **Ajustes…**
- **Silenciar sons** ou **Ativar sons**
- **Mostrar Agentes** (<kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd>)
- **Tour do Zembil** e **Sobre o Zembil**
- **Verificar Atualizações…**
- **Encerrar Zembil**

As abas com novidades, as mesmas que o entalhe mostra, aparecem no topo. Um problema com a tecla ou uma atualização à espera ganha uma linha própria.

![O menu clássico do ícone do Zembil: Mostrar Painel (F1), Ajustes…, Mostrar Agentes, Tour do Zembil, Sobre o Zembil e Encerrar Zembil](/img/docs/pt-br/menu-classic.webp "Clique com o botão direito no ícone do Zembil.")

## O item de contas

Quando você ativa as contas do Claude (Ajustes → **Contas do Claude** → **Troca de contas**), um segundo ícone aparece ao lado do ícone do Zembil. Ele mostra o uso da conta do Claude que o Claude Code usa agora, e um clique abre o painel de contas. Para ocultá-lo, desative **Mostrar na barra de menus** na mesma seção; a linha de contas no painel do Zembil continua abrindo o painel de contas. Tudo sobre ele está em [Contas do Claude](/docs/claude-accounts/).
