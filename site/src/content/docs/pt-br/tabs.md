---
title: Abas
description: Abra, mova, renomeie e feche abas e veja o que roda em cada uma.
section: terminal
order: 2
---

## Abrir uma aba

Pressione <kbd>⌘</kbd><kbd>T</kbd> ou clique no **+** ao lado das abas. **Nova Aba** também está no menu de clique com o botão direito de uma aba e no painel do Zembil na barra de menus, que também mostra o Zembil.

A nova aba abre logo depois da aba em que você está, na mesma pasta do shell dela. Quando o Zembil não conhece essa pasta, a aba começa na sua pasta pessoal.

![Uma fileira com seis abas, cada uma com uma pequena marca do que roda nela, como um agente, um editor ou um anel girando para uma execução de testes](/img/docs/tabs-strip.webp "Cada aba mostra o que roda nela.")

## Passar de uma aba para outra

| Teclas | Aba |
|---|---|
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | Da primeira à nona aba |
| <kbd>⌃</kbd><kbd>⇥</kbd> ou <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | A aba seguinte |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> ou <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | A aba anterior |

Seguinte e anterior dão a volta: depois da última aba vem a primeira.

As abas ficam mais estreitas à medida que você abre mais. Quando ficariam estreitas demais, a fileira passa a rolar. Role com a roda do mouse ou com o trackpad; as bordas esmaecem onde há mais abas. Aparece um botão com o número de abas: ele abre **Todas as Abas**, uma lista de todas as abas agrupadas pelo que estão fazendo (**Aguardando você**, **Em execução**, **Concluído** e **Outros**). O botão ganha uma marca quando uma aba que você não está vendo espera por você ou falhou.

O painel do Zembil na barra de menus também lista suas abas. Clique em uma para mostrar o Zembil nessa aba.

## Reordenar e arrastar para fora

Arraste uma aba ao longo da fileira para movê-la; as outras abas deslizam para o lado. Pressione <kbd>Esc</kbd> durante o arraste para colocá-la de volta.

Arraste uma aba para baixo, para fora da fileira, e ela vira uma pequena ficha que segue o ponteiro. Solte-a sobre o terminal para juntá-la à aba da tela como uma divisão: [Divisões e layouts](/docs/splits/). Uma aba sozinha não pode ser arrastada para fora.

## Renomear uma aba

Clique duas vezes no título de uma aba ou clique com o botão direito na aba e escolha **Renomear…**. Digite o nome e pressione <kbd>Return</kbd>; <kbd>Tab</kbd> ou um clique em outro lugar também guarda o nome. <kbd>Esc</kbd> mantém o título antigo.

O nome fica até você fechar a aba, e o entalhe, a lista **Todas as Abas** e o painel da barra de menus também o usam. Para voltar ao título automático, apague o nome ou escolha **Voltar ao Nome Automático** no menu da aba.

O que o título automático mostra (o programa, a pasta, o caminho) é escolha sua: [Título da aba](/docs/themes/#título-da-aba).

## O que uma aba mostra

À esquerda de cada aba há uma pequena marca:

- **A marca da ferramenta** enquanto roda nela uma ferramenta que o Zembil conhece: Claude Code, Codex, npm, cargo, docker, kubectl, ssh, git, vim e muitas outras. Veja [Claude Code e outros agentes](/docs/ai-agents/).
- **Um anel** enquanto um programa informa o progresso (o anel vai se enchendo) ou um agente como o Claude Code está trabalhando (o anel gira).
- **Um ponto de interrogação** quando um programa espera por você, por exemplo um agente pedindo aprovação. A palavra "aguardando" aparece à direita da aba.
- **Um visto** ou **um xis** quando a vez de um agente ou um comando terminou bem ou falhou enquanto você não estava olhando a aba. Um comando só conta se rodou pelo menos o **Tempo mínimo** (Ajustes → **Entalhe**, 10 segundos se você não mudar). A marca some quando você abre a aba.

Um ponto à direita significa que um programa tocou o sino ou enviou um aviso enquanto você não olhava a aba. Uma aba com divisão mostra uma pequena marca de painel ao lado do título, e as marcas dela falam pelo painel mais urgente: primeiro o que espera por você, depois o que falhou, depois o que está trabalhando.

Deixe o ponteiro sobre uma aba para ver o título inteiro, a pasta e o comando que roda nela. Quando um agente roda na aba, a primeira linha também diz qual é.

## Recursos

Um pequeno medidor numa aba mostra o quanto os programas dela estão trabalhando. Deixe o ponteiro sobre o medidor ou clique com o botão direito na aba e escolha **Recursos…**, e abre-se um cartão com:

- a CPU no último minuto, como uma linha, e agora, como um número grande (**Ocioso** quando nada trabalha);
- a memória, o mesmo número que o Monitor de Atividade mostra;
- a GPU, quando a aba usa alguma;
- o número de processos, o comando que roda e desde quando, e os processos que mais consomem;
- uma linha por painel, quando a aba tem uma divisão.

![O cartão de recursos de uma aba: CPU no último minuto, memória, processos e os mais ocupados entre eles](/img/docs/pt-br/resources-card.webp "Recursos…")

O cartão fecha quando o ponteiro sai dele. Clique no medidor para mantê-lo aberto; clique fora, clique no medidor de novo ou pressione <kbd>Esc</kbd> para fechá-lo.

O medidor costuma aparecer na aba em que você está e na aba sob o ponteiro. Uma aba cujos programas usam cerca de um núcleo inteiro de CPU, ou mais de 4 GB de memória, por 10 segundos ganha um medidor âmbar, onde quer que esteja na fileira. Ele volta a ficar cinza quando o uso fica abaixo de 0,7 núcleo e 3,2 GB por 5 segundos. Em abas estreitas o medidor só aparece quando está âmbar, e nas muito estreitas não aparece; nesse caso, abra o cartão pelo menu da aba.

O Zembil só mede enquanto você vê o painel: a cada 5 segundos, e a cada segundo enquanto um cartão está aberto. Processos que rodam como administrador (`sudo`) não podem ser medidos; o cartão diz quantos são. O cartão não tem botão para encerrar um processo.

## Fechar abas

| Teclas | O que fecha |
|---|---|
| <kbd>⌘</kbd><kbd>W</kbd> | O painel em que você está; no último painel, a aba |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Todas as outras abas |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | As abas à direita |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | As abas à esquerda |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Todas as abas |

Você também pode clicar no **✕** que aparece numa aba sob o ponteiro, clicar na aba com o botão do meio do mouse ou usar o menu de clique com o botão direito da aba: **Fechar Aba**, **Fechar Outras Abas**, **Fechar Abas à Direita**, **Fechar Abas à Esquerda** e **Fechar Todas as Abas**.

Se um comando ainda roda no que você fecha, nada fecha por enquanto. Uma nota curta cita o comando, por exemplo "“npm run dev” está em execução. Para fechá-lo, pressione ⌘W novamente." Faça o mesmo de novo em poucos segundos para fechar mesmo assim.

Quando você fecha a última aba, o painel sobe, e uma aba nova espera pela próxima vez.
