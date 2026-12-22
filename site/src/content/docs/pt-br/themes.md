---
title: Temas e aparência
description: Escolha um entre 40 temas, uma fonte e como suas abas se chamam.
section: look
order: 1
---

## Escolher um tema

Abra os ajustes (<kbd>⌘</kbd><kbd>,</kbd>, a engrenagem à direita da fileira de abas ou **Ajustes** no painel do Zembil na barra de menus) e vá para **Aparência**. Cada tema é um pequeno terminal ao vivo; clique em um e todas as abas o adotam na hora. Wombat é o padrão.

![Ajustes → Aparência: a galeria de temas e, depois, a fonte, o tamanho, a entrelinha e o Título da aba](/img/docs/pt-br/settings-appearance.webp "Ajustes → Aparência")

A galeria mostra primeiro doze temas: oito escuros em **Escuros** e quatro claros em **Claros**. **Mais Temas** mostra os 40, **Menos Temas** volta aos doze. Se você escolheu um tema mais abaixo, ele ganha um lugar entre os doze para que você sempre veja a sua escolha.

| | Temas |
|---|---|
| Escuros, os oito primeiros | Wombat, Grafit, Nord, Gruvbox Dark, Tokyo Night, Catppuccin Mocha, Rosé Pine, Dracula |
| Escuros, em Mais Temas | One Dark, Monokai Pro, GitHub Dark, Solarized Dark, Night Owl, Kanagawa, Everforest, Ayu Dark, Catppuccin Macchiato, Catppuccin Frappé, Rosé Pine Moon, Tokyo Night Storm, Monokai, Ayu Mirage, Material Ocean, SynthWave ’84, Cobalt2, Snazzy, Nightfox, Vesper |
| Claros, os quatro primeiros | Gün, Kâğıt, Gruvbox Light, Buz |
| Claros, em Mais Temas | Catppuccin Latte, GitHub Light, One Light, Solarized Light, Rosé Pine Dawn, Tokyo Night Day, Ayu Light, Everforest Light |

Grafit, Gün, Kâğıt e Buz são do próprio Zembil; em turco, os nomes querem dizer grafite, dia, papel e gelo. Os outros mantêm os nomes que seus criadores deram.

## Claro e escuro

O tema decide mais do que as cores do terminal. Com um tema claro, o painel inteiro fica claro: a fileira de abas, os menus das abas, o painel de agentes e a prévia. O destaque dos controles é o azul do próprio tema, então ele também muda com o tema. A exceção é o painel do Zembil na barra de menus: ele segue a aparência clara ou escura do próprio macOS, como a barra de menus. A janela de ajustes também: fica clara ou escura conforme o macOS, e do tema só vem a cor de destaque dos controles.

Os programas costumam escrever observações numa cor apagada que alguns temas deixam quase invisível. O Zembil clareia essas cores só o suficiente para você conseguir ler e deixa o resto do tema como o criador desenhou.

## Fonte

Em **Texto**, as fontes passam embaixo de uma lente de vidro, cada uma escrita com as próprias letras. Arraste, role, use as setas ou clique num cartão; a fonte que para na lente é a que você usa. A lista tem as fontes monoespaçadas instaladas no seu Mac. O Zembil lê a lista na primeira vez que você abre os ajustes, então uma fonte que você instalar depois aparece quando você encerrar o Zembil e abri-lo de novo.

| Controle | Faixa | Padrão |
|---|---|---|
| **Tamanho** | 11 a 20 pt | 14 pt |
| **Entrelinha** | 1,1 a 1,8 vez o tamanho da fonte | 1,4 |

Arraste um controle ou clique no número dele e digite um valor. Clique duas vezes num controle para voltar ao padrão.

## Título da aba

Em **Título da aba** você escolhe como uma aba se chama quando você não deu um nome a ela. O exemplo à direita da legenda mostra a escolha numa aba em que roda `claude`.

| Opção | A aba mostra |
|---|---|
| **Automático** (padrão) | O assunto da sessão de um agente, ou o que mais estiver rodando nela, pelo próprio título ou pelo comando; a pasta quando nada roda |
| **Pasta** | O nome da pasta |
| **Caminho** | O caminho da pasta, encurtado pela esquerda quando há pouco espaço |
| **Programa** | O comando e a pasta, como `pnpm dev · web`; só a pasta quando nada roda |

Quando duas abas ficariam com o mesmo título, o Zembil acrescenta parte do caminho da pasta para diferenciá-las. Um nome que você mesmo dá a uma aba sempre vence: [Renomear uma aba](/docs/tabs/#renomear-uma-aba).

## Fundo e opacidade

O quanto da mesa aparece através do painel não se ajusta em **Aparência**, mas em Ajustes → **Painel**: **Fundo** (**Vidro**, **Desfocado** ou **Opaco**) e **Opacidade**, com **Contraste do texto** embaixo. Veja [Fundo e opacidade](/docs/panel/#fundo-e-opacidade).

Um tema claro sobre uma mesa escura, ou o contrário, pode dificultar a leitura quando o painel deixa passar muita coisa. **Contraste do texto** avisa você nesse caso.

> [!TIP]
> Se você ativar Reduzir Transparência em Ajustes do Sistema → Acessibilidade → Tela, o painel fica opaco seja qual for a sua escolha ali.
