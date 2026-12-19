---
title: Instalar o Zembil
description: Baixe o Zembil no GitHub ou instale com o Homebrew e abra-o pela primeira vez.
section: start
order: 1
---

## Do que você precisa

Um Mac com chip da Apple e macOS 26 ou posterior. O Zembil é gratuito e de código aberto.

## Baixar a imagem de disco

1. Baixe `Zembil-<version>.dmg` em [GitHub Releases](https://github.com/haliloncen/zembil/releases/latest).
2. Abra o arquivo e arraste o Zembil para a pasta Aplicativos na janela dele.
3. Ejete a imagem de disco.

O Zembil é assinado com um Developer ID e autenticado (notarized) pela Apple, então abre como qualquer outro app do Mac. Na primeira vez que você abri-lo, o macOS pode perguntar se você quer abrir um app baixado da internet: escolha **Abrir**.

## Instalar com o Homebrew

```sh
brew install --cask haliloncen/tap/zembil
```

O Homebrew baixa a mesma imagem de disco do GitHub e coloca o Zembil em Aplicativos.

> [!NOTE]
> O Zembil se atualiza sozinho, então o `brew upgrade` não mexe nele, a menos que você adicione `--greedy`. Veja [Atualizações](/docs/updates/).

## Abrir o Zembil

Abra o Zembil em Aplicativos ou pelo Spotlight. Na primeira vez, o painel desce do topo da tela e começa um tour curto: [Primeira abertura e o tour](/docs/first-launch/).

Daí em diante, pressione <kbd>F1</kbd> para mostrar e ocultar o painel. Se a fileira de cima do seu teclado controla o brilho e o volume, pressione <kbd>fn</kbd><kbd>F1</kbd> ou escolha outra tecla: [A tecla global](/docs/global-key/).

Só uma cópia do Zembil roda de cada vez. Abrir o app de novo enquanto ele está rodando faz o painel descer.

## Onde o Zembil fica

O Zembil não tem ícone no Dock nem janela no alternador de apps. Ele fica na barra de menus, onde um clique no morcego abre o painel do Zembil na barra de menus, e no entalhe, que mostra o que suas abas estão fazendo. Veja [A barra de menus](/docs/menu-bar/) e [O entalhe e os mascotes](/docs/notch/).

## Permissões

O Zembil não pede nenhuma permissão especial. A tecla global funciona sem acesso de Acessibilidade ou de Monitoramento de Entrada e continua funcionando enquanto um campo de senha está com o teclado.

Quando um comando que você executa no Zembil quer acessar sua pasta Mesa, Documentos ou Downloads, um disco removível ou de rede, sua rede local, o microfone, a câmera ou controlar outro app, o macOS pergunta a você, citando o Zembil, porque o comando roda dentro dele. A pergunta diz "Um comando que você executou no terminal quer acessar…". Como em qualquer terminal, sua resposta vale para todos os comandos que você executa no Zembil.

## Abrir ao iniciar sessão

O Zembil não abre sozinho quando você inicia sessão até que você ative **Abrir ao iniciar sessão** em Ajustes → **Geral**. Veja [Ajustes](/docs/settings/).
