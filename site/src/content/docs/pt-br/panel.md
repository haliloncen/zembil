---
title: O painel
description: Onde o painel desce, qual o tamanho dele e como redimensioná-lo.
section: terminal
order: 1
---

O painel é a janela do Zembil: uma lâmina de vidro que cai do topo da tela com suas abas dentro. Ele flutua acima das outras janelas, em todos os Spaces, inclusive sobre apps em tela cheia.

## Mostrar e ocultar

- Pressione <kbd>F1</kbd> em qualquer app. Pressione de novo para ocultar o painel. Para usar outra tecla, veja [A tecla global](/docs/global-key/).
- Ou clique no item do Zembil na barra de menus e clique em **Mostrar Zembil** (**Ocultar Zembil** quando o painel está aberto). Um clique com o botão direito no item abre o menu clássico, com **Mostrar Painel** e **Ocultar Painel**.

O painel fica aberto até você ocultá-lo. Clicar em outro app não o oculta, e um clique ao lado do painel vai para a janela de baixo.

Mostrar o painel não torna o Zembil o app ativo. O painel recebe o teclado, mas o app em que você estava trabalhando continua em primeiro plano e mantém a barra de menus dele.

Se você fechar a última aba, o painel vai embora com ela. Uma aba nova espera você na próxima vez que ele descer.

## Em qual tela

O painel desce na tela em que está o ponteiro. Para levá-lo a outra tela, oculte-o, mova o ponteiro para lá e pressione <kbd>F1</kbd> de novo.

Os tamanhos são guardados como uma fração da tela, então o mesmo ajuste serve para a tela de um notebook e para um monitor grande.

## Topo, Centro ou Tela cheia

O painel tem três posições. Cada uma lembra o próprio tamanho e lugar.

| Posição | Onde fica | Tamanho inicial |
|---|---|---|
| **Topo** | Pendurado embaixo da barra de menus | Largura total, cerca de dois terços da altura |
| **Centro** | No meio da tela | 72% da largura, 70% da altura |
| **Tela cheia** | Ocupa a tela abaixo da barra de menus | Tudo |

Para trocar, clique no botão de posição na barra superior do painel (a dica dele diz **Posição e Tamanho**). Abrem-se três telinhas: clique em uma ou passe entre elas com <kbd>←</kbd> e <kbd>→</kbd>. <kbd>Return</kbd> ou <kbd>Esc</kbd> fecha. O painel desliza até o novo lugar.

Você também pode escolher a posição em Ajustes → **Painel**.

## Redimensionar à mão

Aponte para a borda esquerda ou direita, para a borda inferior ou para um canto inferior. Uma pequena gota de vidro mostra onde você pode pegar. Arraste.

- O lado que você arrasta se move e o outro fica onde está, então o painel pode ficar à esquerda ou à direita da tela. No meio da tela ele se encaixa, o que facilita centralizar. Segure <kbd>⌥</kbd> para mover os dois lados ao mesmo tempo. Em **Centro**, o topo e a base sempre se movem juntos.
- A altura muda em linhas inteiras de texto, então nenhuma linha fica cortada ao meio.
- Enquanto você arrasta, um indicador mostra quantas colunas e linhas cabem.
- O menor painel tem 28% da tela em cada direção e nunca menos que 40 colunas × 6 linhas. O maior é a tela inteira abaixo da barra de menus, sem o Dock se ele estiver sempre visível.
- Arraste a borda inferior de **Tela cheia** e ele vira **Topo**, com a mesma largura.
- Clique duas vezes na borda inferior para passar para **Tela cheia**. Clique duas vezes de novo para voltar a **Topo**.

## Ajustes → Painel

Pressione <kbd>⌘</kbd><kbd>,</kbd> e escolha **Painel**. Tudo muda na hora, enquanto você olha.

![A seção Painel dos ajustes: uma tela em miniatura com o painel, a escolha entre Topo, Centro e Tela cheia, os controles deslizantes de Largura, Altura e Cantos, os três fundos e o controle de Opacidade](/img/docs/pt-br/settings-panel.webp "Ajustes → Painel")

- **Posição e tamanho** é uma miniatura da sua tela com o painel. Ao lado da legenda você vê quantas colunas e linhas cabem. Arraste as bordas do painel em miniatura para redimensioná-lo ou arraste o painel para cima ou para baixo para passar entre **Topo**, **Centro** e **Tela cheia**.
- **Posição** alterna entre **Topo**, **Centro** e **Tela cheia**.
- **Largura** e **Altura** mostram o tamanho em pontos nesta tela. Elas puxam de leve para a metade, para o tamanho total e para o tamanho inicial da posição.
- **Cantos** define o quanto os cantos do painel são arredondados, de 14 a 34 pt (26 no início).

> [!TIP]
> Clique duas vezes num controle deslizante para voltar ao valor inicial. Clique no número ao lado dele para digitar um valor.

## Fundo e opacidade

**Fundo** decide o que aparece através do painel:

- **Vidro**: vidro transparente. A mesa aparece por trás.
- **Desfocado** (o padrão): a mesa aparece por trás, desfocada.
- **Opaco**: a cor do próprio tema. Nada aparece por trás.

**Opacidade** define quanto do fundo do tema cobre o vidro ou o desfoque, de 50% a 100% (80% no início). Valores menores deixam passar mais da mesa. Com **Opaco** não há o que ajustar, então o controle some.

**Contraste do texto** diz o quanto o texto fica legível com a mesa mais difícil por trás: branco atrás de um tema escuro, preto atrás de um claro. Abaixo de 7:1 aparece um sinal de alerta. Aumente a **Opacidade** ou escolha **Opaco** para facilitar a leitura.

O tema, a fonte e o tamanho do texto ficam em Ajustes → **Aparência**: veja [Temas e aparência](/docs/themes/).
