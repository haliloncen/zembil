---
title: A tecla global
description: Mostre e oculte o Zembil em qualquer app com F1 ou escolha outra tecla.
section: start
order: 3
---

O Zembil tem uma tecla que funciona em qualquer lugar: <kbd>F1</kbd>. Pressione-a em qualquer app e o painel do terminal desce do topo da tela. Pressione de novo e o painel some.

## Pressione F1

<kbd>F1</kbd> mostra o painel se ele está oculto e oculta se ele está aparecendo. Funciona qualquer que seja o app em primeiro plano.

A tecla não precisa de permissão: o Zembil não pede acesso de Acessibilidade nem de Monitoramento de Entrada. Ela também continua funcionando enquanto outro app tem um campo de senha aberto, quando o macOS esconde o teclado da maioria dos apps.

O painel da barra de menus lembra a tecla embaixo do nome do Zembil ("**F1** mostra e oculta"), e o menu clássico mostra a tecla depois de **Mostrar Painel**, como em "Mostrar Painel (F1)". Veja [A barra de menus](/docs/menu-bar/).

> [!NOTE]
> Enquanto <kbd>F1</kbd> for a tecla do Zembil, o app em primeiro plano não a recebe. Alguns apps usam <kbd>F1</kbd> para a Ajuda. Se você precisa dela lá, escolha outra tecla (veja abaixo).

## F1 muda o brilho em vez disso

Em muitos teclados de Mac a fileira de cima controla o brilho, o volume e assim por diante, e as teclas F precisam de <kbd>fn</kbd>. Você pode fazer uma destas coisas:

- Pressionar <kbd>fn</kbd><kbd>F1</kbd>. Nos teclados mais novos, <kbd>fn</kbd> é a tecla com o globo.
- Ou fazer a fileira de cima enviar teclas F: Ajustes do Sistema → Teclado → **Atalhos de Teclado…** → **Teclas de Função** e ative **Usar F1, F2 etc. como teclas de função padrão**.

Quando o seu Mac precisa de <kbd>fn</kbd>, os ajustes do Zembil avisam embaixo da tecla: "Neste Mac, pressione com fn".

## Escolher outra tecla

1. Abra os ajustes: <kbd>⌘</kbd><kbd>,</kbd> com o painel aberto ou **Ajustes** no painel da barra de menus.
2. Vá para **Atalhos**.
3. Em **Mostrar e ocultar o painel**, clique na tecla grande ("Clique para alterar").
4. Quando aparecer "Pressione o novo atalho", pressione as teclas que você quer.

A nova tecla funciona na hora e fica guardada.

![A seção Atalhos dos ajustes: a tecla F1 grande em Mostrar e ocultar o painel e, abaixo, a lista dos atalhos do próprio app](/img/docs/pt-br/settings-shortcuts.webp "Ajustes → Atalhos")

Quais teclas você pode usar:

- **F1 a F20** funcionam sozinhas ou com <kbd>⌘</kbd>, <kbd>⌥</kbd>, <kbd>⌃</kbd> ou <kbd>⇧</kbd>.
- **Qualquer outra tecla** precisa de <kbd>⌘</kbd>, <kbd>⌥</kbd> ou <kbd>⌃</kbd>, por exemplo <kbd>⌃</kbd><kbd>⌥</kbd><kbd>Space</kbd>. Uma tecla como uma letra ou <kbd>Space</kbd>, sozinha ou só com <kbd>⇧</kbd>, deixaria de digitar essa tecla em todo lugar, então o Zembil a recusa, por exemplo: "Espaço não funciona sozinha; adicione ⌘, ⌥ ou ⌃".

Enquanto o Zembil espera a nova tecla, a antiga não faz nada. Para parar sem mudar nada, pressione <kbd>Esc</kbd>, clique em **Cancelar** ou clique de novo na tecla grande.

Se você escolheu outra tecla, **Usar F1**, acima da tecla grande, volta ao padrão.

Se o macOS recusar uma tecla, o Zembil avisa embaixo da tecla, por exemplo "Não foi possível registrar ⌃⌥Espaço (erro -50). Tente outra tecla.", e continua esperando outra.

A lista em **No app** mostra os outros atalhos do Zembil. Esses você não pode mudar; todos estão em [Atalhos de teclado](/docs/shortcuts/).

## Quando outro app já usa a tecla

O macOS deixa dois apps pegarem a mesma tecla. Um toque pode então abrir os dois apps ou só o outro. Por isso, antes de pegar a tecla, o Zembil verifica se outro app já a usa.

Se algum usa, o Zembil pega a tecla mesmo assim, para que ela funcione onde puder, e avisa você:

- **No entalhe**, por 30 segundos: "F1 está em uso por outro app", com **Usar F2** e **Alterar Atalho…**. Um clique no cartão abre os ajustes de atalho.
- **Em Ajustes → Atalhos**: a mesma frase em laranja embaixo da tecla, com os mesmos dois botões.
- **No painel da barra de menus**: um aviso no lugar de "F1 mostra e oculta", com os mesmos dois botões. O menu clássico mostra "F1 está em uso por outro app; escolha outro atalho…".

Os botões:

- **Usar F2** passa para <kbd>F2</kbd> na hora e fica com ela. O Zembil só oferece isso enquanto não sabe de outro app usando <kbd>F2</kbd>.
- **Alterar Atalho…** abre Ajustes → Atalhos e espera uma nova tecla.

Enquanto a tecla está compartilhada, o Zembil não a mostra nos menus nem no entalhe, porque ela pode não fazer o que promete. Quando o outro app encerra, o Zembil pede a tecla de novo. Se ela estiver livre, os avisos somem e a tecla volta aos menus.

Se o entalhe não puder mostrar o aviso (você desativou **Mostrar status com o painel oculto** em Ajustes → **Entalhe**, ou sua tela não tem entalhe e a cápsula da barra de menus está desativada), o painel avisa uma vez no topo do terminal na próxima vez que descer.

> [!NOTE]
> O Zembil só enxerga apps que pegam a tecla como atalho do jeito comum. Ele não vê um app que observa o teclado por outros meios e não sabe quando a fileira de cima do seu teclado está configurada para controlar o brilho (veja acima). Se a tecla também abre outra coisa e o Zembil não diz nada, escolha outra tecla em Ajustes → Atalhos.

## Quando o Zembil começa com F2

Na primeira vez que abre, o Zembil tenta <kbd>F1</kbd>. Se outro app já tem <kbd>F1</kbd>, o Zembil fica com <kbd>F2</kbd>, guarda essa escolha e avisa uma vez no entalhe: "O Zembil usa F2" e "Outro app usa F1", com **Alterar Atalho…**. Se <kbd>F2</kbd> também estiver ocupada, o Zembil continua com <kbd>F1</kbd>, compartilhada, e oferece só **Alterar Atalho…**.

As primeiras versões de prévia do Zembil usavam <kbd>F2</kbd>. A primeira abertura de uma versão com <kbd>F1</kbd> muda um <kbd>F2</kbd> simples para <kbd>F1</kbd>, uma única vez. Qualquer outra tecla que você tenha escolhido continua como está. Se quiser <kbd>F2</kbd> de volta, escolha-a nos ajustes: a mudança nunca roda de novo. Se outro app tiver <kbd>F1</kbd> nesse momento, o Zembil continua com <kbd>F2</kbd> e diz "O Zembil continua com F2".
