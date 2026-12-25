---
title: O painel
description: Onde o painel desce, qual o tamanho dele e como movê-lo e redimensioná-lo.
section: terminal
order: 1
---

O painel é a janela do Zembil: uma lâmina de vidro que cai do topo da tela com suas abas dentro. Ele flutua acima das outras janelas, em todos os Spaces, inclusive sobre apps em tela cheia.

## Mostrar e ocultar

- Pressione <kbd>F1</kbd> em qualquer app. Pressione de novo para ocultar o painel. Para usar outra tecla, veja [A tecla global](/docs/global-key/).
- Ou clique no item do Zembil na barra de menus e clique em **Mostrar Zembil** (**Ocultar Zembil** quando o painel está aberto). Um clique com o botão direito no item abre o menu clássico, com **Mostrar Painel** e **Ocultar Painel**.

O painel fica aberto até você ocultá-lo. Clicar em outro app não o oculta, e um clique ao lado do painel vai para a janela de baixo.

Se você prefere que ele saia da frente quando for trabalhar em outro lugar, abra Ajustes → **Painel** e escolha o que acontece com ele **Ao mudar para outro app**:

- **Manter aberto** (a opção inicial): o painel fica onde está.
- **Deixar uma borda visível**: o painel desliza para a lateral da tela, e uma faixa estreita dele continua ali. Clique na faixa ou pressione <kbd>F1</kbd>, e o painel volta como você o deixou, pronto para você digitar. Na faixa não dá para ler nada do seu terminal. Sobre um app em tela cheia não fica nenhuma faixa.
- **Ocultar**: o painel some por completo, e <kbd>F1</kbd> o traz de volta como você o deixou.

O Spotlight, os pedidos de senha e as janelas do próprio Zembil não tiram o painel da frente, e você ainda pode arrastar um arquivo de outro app para ele. Quando é você que oculta o painel, não fica nenhuma faixa.

Mostrar o painel não torna o Zembil o app ativo. O painel recebe o teclado, mas o app em que você estava trabalhando continua em primeiro plano e mantém a barra de menus dele.

Se você fechar a última aba, o painel vai embora com ela. Uma aba nova espera você na próxima vez que ele descer.

## Em qual tela

O painel desce na tela em que está o ponteiro. Para levá-lo a outra tela, oculte-o, mova o ponteiro para lá e pressione <kbd>F1</kbd> de novo.

Os tamanhos são guardados como uma fração da tela, então o mesmo ajuste serve para a tela de um notebook e para um monitor grande.

## Topo, Centro ou Tela cheia

O painel tem três posições. Cada uma lembra o próprio tamanho.

| Posição | Onde fica | Tamanho inicial |
|---|---|---|
| **Topo** | Pendurado embaixo da barra de menus | Largura total, cerca de dois terços da altura |
| **Centro** | No meio da tela | 72% da largura, 70% da altura |
| **Tela cheia** | Ocupa a tela abaixo da barra de menus | Tudo |

Para trocar, clique no botão de posição na barra superior do painel (a dica dele diz **Posição e Tamanho**). Abrem-se três telinhas: clique em uma ou passe entre elas com <kbd>←</kbd> e <kbd>→</kbd>. <kbd>Return</kbd> ou <kbd>Esc</kbd> fecha. O painel desliza até o novo lugar.

Você também pode escolher a posição em Ajustes → **Painel**.

## Mover e redimensionar à mão

O painel pode ficar em qualquer lugar da tela, em qualquer tamanho. Mova-o ou puxe uma borda, e ele fica do jeito que você deixar, mesmo depois que você o ocultar ou encerrar o Zembil. Para voltar, escolha **Topo**, **Centro** ou **Tela cheia**: essas posições sempre levam o painel ao lugar e ao tamanho delas, não importa o que você tenha feito à mão.

- **Mover**: arraste a parte vazia da barra superior, ao lado das abas ou logo abaixo delas. No meio da tela o painel se encaixa, o que facilita centralizar. Um painel da largura da tela só se move para cima e para baixo, e em **Tela cheia** não há espaço para movê-lo: diminua o painel antes.
- **Redimensionar**: arraste qualquer borda ou canto. Uma pequena gota de vidro mostra onde você pode pegar. O lado que você arrasta se move e o lado oposto fica onde está. Segure <kbd>⌥</kbd> para mover os dois ao mesmo tempo.
- A altura muda em linhas inteiras de texto, então nenhuma linha fica cortada ao meio. Enquanto você redimensiona, um indicador mostra quantas colunas e linhas cabem.
- O menor painel tem 28% da tela em cada direção e nunca menos que 40 colunas × 6 linhas. O maior é a tela inteira abaixo da barra de menus, sem o Dock se ele estiver sempre visível.
- Clique duas vezes na borda superior ou inferior para passar para **Tela cheia**. Clique duas vezes de novo para o painel voltar a ser como era.

## Ajustes → Painel

Pressione <kbd>⌘</kbd><kbd>,</kbd> e escolha **Painel**. Tudo muda na hora, enquanto você olha.

![A seção Painel dos ajustes: uma tela em miniatura com o painel, a escolha entre Topo, Centro e Tela cheia, os controles deslizantes de Largura, Altura e Cantos, os três fundos e o controle de Opacidade](/img/docs/pt-br/settings-panel.webp "Ajustes → Painel")

- **Posição e tamanho** é uma miniatura da sua tela com o painel. Ao lado da legenda você vê quantas colunas e linhas cabem. Arraste o painel em miniatura para mover o de verdade; para redimensionar, arraste as bordas e os cantos do painel em miniatura.
- **Posição** leva o painel para **Topo**, **Centro** ou **Tela cheia**. Nenhuma delas fica selecionada enquanto o painel está onde você o colocou à mão.
- **Largura** e **Altura** mostram o tamanho em pontos nesta tela. Elas também mudam o tamanho da posição selecionada. Elas puxam de leve para a metade, para o tamanho total e para o tamanho inicial da posição.
- **Cantos** define o quanto os cantos do painel são arredondados, de 14 a 34 pt (26 no início).
- **Ao mudar para outro app** (**Manter aberto** no início): veja [Mostrar e ocultar](#mostrar-e-ocultar) acima.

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
