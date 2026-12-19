---
title: Divisões e layouts
description: Divida uma aba em painéis, passe de um para outro e escolha um layout pronto.
section: terminal
order: 3
---

Uma aba pode ter vários terminais lado a lado ou um em cima do outro. Cada um é um **painel**. Um painel novo começa na pasta do painel em que você estava.

![Uma aba dividida em três painéis: um à esquerda e dois empilhados à direita](/img/docs/split-layout.webp "Três painéis numa aba.")

## Dividir

- <kbd>⌘</kbd><kbd>D</kbd> divide o painel em que você está para a direita.
- <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> divide para baixo.
- O botão de divisão no canto superior direito do painel faz o mesmo. Clique nele para dividir à direita; segure <kbd>⌥</kbd> e ele vira **Dividir para Baixo**.
- Arraste uma aba sobre o terminal para juntá-la à aba da tela, com divisões e tudo. Veja [Arrastar e soltar](#arrastar-e-soltar) abaixo.

Cada painel tem no mínimo 20 colunas e 4 linhas. Quando não há espaço para mais um, o Zembil emite um bipe e nada muda. Aumente o painel ou feche um painel antes.

## Passar de um painel para outro

| Teclas | O que fazem |
|---|---|
| <kbd>⌘</kbd><kbd>]</kbd> | Painel seguinte |
| <kbd>⌘</kbd><kbd>[</kbd> | Painel anterior |
| <kbd>⌥</kbd><kbd>⌘</kbd> e uma seta | O painel daquele lado |

Você também pode clicar num painel. O painel com o teclado mostra uma barra discreta no topo, ao centro.

> [!NOTE]
> As teclas de colchete funcionam pela posição no teclado, não pelo caractere que digitam. Num teclado turco Q elas são <kbd>Ü</kbd> e <kbd>Ğ</kbd>, então <kbd>⌘</kbd><kbd>Ü</kbd> é o painel seguinte. Ajustes → **Atalhos** mostra essas teclas como elas estão no seu teclado.

## Redimensionar painéis

- Arraste a linha entre dois painéis. Ela se encaixa de leve no meio e em outras divisórias alinhadas com ela; segure <kbd>⌘</kbd> enquanto arrasta para desligar isso. Pressione <kbd>Esc</kbd> durante o arraste para pôr tudo de volta.
- <kbd>⌃</kbd><kbd>⌘</kbd> e uma seta move a borda do painel em que você está.
- Clique duas vezes numa divisória para repartir a linha ou coluna dela por igual.
- <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> dá o mesmo espaço a todos os painéis da aba.

Quando um painel chega ao menor tamanho, ele empurra o próximo, e eles voltam quando você arrasta para o outro lado.

## Ampliar um painel

<kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> faz o painel em que você está ocupar a aba inteira. Pressione de novo para trazer os outros de volta. Enquanto um painel está ampliado, um pequeno mapa do layout aparece no canto superior direito quando você move o ponteiro; clique nele para voltar.

Você também pode clicar duas vezes na alça de um painel (veja abaixo).

## A alça e a marca de fechar

Leve o ponteiro ao topo de um painel, no centro, e aparece uma pequena alça, com uma marca de fechar à esquerda. Uma aba com um só painel não tem nenhuma das duas.

- Clique na marca de fechar para fechar aquele painel.
- Arraste a alça para mover o painel.
- Clique duas vezes na alça para ampliar o painel.

<kbd>⌘</kbd><kbd>W</kbd> fecha o painel em que você está. Quando é o último painel, a aba fecha junto. Se um comando ainda roda ali, o Zembil pergunta antes: pressione <kbd>⌘</kbd><kbd>W</kbd> de novo (ou clique de novo na marca de fechar) em poucos segundos para fechar mesmo assim.

## Arrastar e soltar

Enquanto você arrasta, uma placa de vidro mostra para onde o painel ou a aba vai, e o rótulo dela diz o que vai acontecer.

**Arrastar uma aba** sobre o terminal:

- Sobre uma metade de um painel: **Dividir à Esquerda**, **Dividir à Direita**, **Dividir para Cima** ou **Dividir para Baixo**.
- Ao longo da borda externa do layout inteiro: **Dividir na Extrema Esquerda**, **Dividir na Extrema Direita**, **Dividir no Topo** ou **Dividir na Base**.

A aba que você solta se junta à aba da tela com os próprios painéis. Quando você pega a aba que está na tela, o painel mostra a aba que você usou antes dela, para que você possa soltar sobre essa. Se você arrastar a única aba sobre ela mesma, ela fica, e um shell novo abre onde você soltou.

**Arrastar um painel** pela alça:

- Sobre a metade de outro painel: **Mover à Esquerda**, **Mover à Direita**, **Mover para Cima** ou **Mover para Baixo**.
- Ao longo da borda externa: **Mover à Extrema Esquerda**, **Mover à Extrema Direita**, **Mover para o Topo** ou **Mover para a Base**.
- Sobre o meio de outro painel: **Trocar de Lugar**.
- Sobre a fileira de abas: o painel vira uma aba própria. O último painel de uma aba não pode sair dela assim.

Movimentos que não mudariam nada, e divisões sem espaço, não são oferecidos. Solte em qualquer outro lugar e o painel ou a aba volta voando.

## Layouts prontos

Oito layouts dão à aba da tela uma forma fixa num só passo:

| Teclas | Layout |
|---|---|
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>1</kbd> | 2 colunas |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>2</kbd> | 3 colunas |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>3</kbd> | 4 quadrantes |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>4</kbd> | 3 em cima, 3 embaixo |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>5</kbd> | Metade esquerda, 2 à direita |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>6</kbd> | Metade esquerda, 3 à direita |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>7</kbd> | Metade de cima, 2 embaixo |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>8</kbd> | Metade de cima, 3 embaixo |

Você também pode clicar com o botão direito numa aba: as figuras de **Layout** ficam no fim do menu. Aponte para uma para ver o nome e as teclas. Layouts sem espaço no painel aparecem esmaecidos, e as teclas deles só emitem um bipe.

Seus painéis ocupam os lugares do layout em ordem, e os lugares vazios ganham shells novos. Se você tem mais painéis do que lugares, o último lugar é dividido entre os que sobram. Um layout é só um ponto de partida: depois você pode arrastar, dividir e fechar como sempre.

Enquanto você arrasta uma aba ou um painel, aparece uma prateleira de **Layouts prontos**. Solte num dos lugares dela para organizar a aba naquele layout, com o que você arrastou naquele lugar.

## Veja também

- [Abas](/docs/tabs/)
- [Atalhos de teclado](/docs/shortcuts/)
- O [painel de agentes](/docs/agents-dashboard/) abre como um painel próprio ao lado dos seus shells.
