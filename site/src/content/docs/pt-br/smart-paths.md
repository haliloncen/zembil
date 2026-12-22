---
title: Caminhos e links inteligentes
description: Abra arquivos, pastas e links que aparecem no terminal com um clique com ⌘.
section: terminal
order: 4
---

Comandos e agentes imprimem nomes de arquivos, pastas e endereços da web o tempo todo. No Zembil você pode abri-los ali mesmo, com <kbd>⌘</kbd>. Sem <kbd>⌘</kbd>, nada muda: todo clique e toda tecla vão para o programa no terminal como antes.

## Clique com ⌘ num caminho ou link

Segure <kbd>⌘</kbd> e passe o ponteiro sobre um caminho ou endereço da web. O Zembil confere se o arquivo ou a pasta existe mesmo e então o marca: um destaque com sublinhado, o ponteiro vira uma mãozinha e uma pequena ficha no fim da linha mostra o caminho completo e o que um clique vai fazer. Um texto que só parece um caminho, ou um arquivo que não existe, fica sem marca.

Clique nele, ainda segurando <kbd>⌘</kbd>:

| No que você clica | O que acontece |
|---|---|
| Um link da web (http ou https) | Ele abre no seu navegador em segundo plano, e você continua no terminal. |
| Uma imagem ou um PDF | Abre no Pré-Visualização. |
| Uma pasta | Abre no Finder (dá para mudar, veja [Pastas](#pastas)). |
| Qualquer outro arquivo | Abre na [prévia](/docs/preview-card/), dentro do terminal. |
| Um app, um programa ou um pacote de projeto como `.xcodeproj` | Só é mostrado no Finder, nunca executado. |
| Um link de outro tipo | O Zembil pergunta antes: "Abrir este link?", com o endereço e o app que o abriria. |

Um link da web também pergunta antes quando o endereço pode enganar você: ele contém um nome de usuário ou senha, o nome usa letras parecidas com outras ou o texto que você vê cita um site diferente do que ele abre.

Links que podem executar código, como `javascript:` ou `smb:`, nunca abrem: a ficha diz "não aberto: este tipo de link pode executar código".

O Zembil encontra caminhos em muitos formatos: com número de linha (`src/app.ts:12:3`), entre aspas ou em Markdown, quebrados em duas linhas, endereços `file://` e os caminhos `a/` e `b/` de um git diff. Caminhos relativos são procurados a partir da pasta em que seu shell está e da pasta do programa que roda nele.

## Abrir um arquivo no seu editor

Segure <kbd>⌘</kbd> sobre um arquivo e pressione <kbd>O</kbd> (<kbd>⌘</kbd><kbd>O</kbd>). O arquivo abre no seu editor na linha que o terminal citou.

O Zembil conhece Visual Studio Code, Cursor, Zed, Sublime Text, Nova, BBEdit, Xcode e TextEdit. Ele usa o que você escolheu em **Editor para ⌘O** em Ajustes → **Links inteligentes**; se esse não estiver instalado, o primeiro desta lista que estiver. O TextEdit abre o arquivo sem ir até a linha.

Num link, <kbd>⌘</kbd><kbd>O</kbd> vai para o programa no terminal como sempre.

## O menu: clique com o botão direito com ⌘

Segure <kbd>⌘</kbd> e clique com o botão direito num caminho ou link marcado para abrir o menu dele. O que ele oferece depende do que você clicou:

- **Um arquivo**: **Visualização Rápida** (a prévia), **Abrir com Visual Studio Code na linha 12** (com o nome do seu editor e a linha, quando o terminal citou uma), **Mostrar no Finder**, **Copiar Caminho**
- **Uma pasta**: **Visualização Rápida**, **Abrir no Finder**, **Nova Aba Aqui**, **Copiar Caminho**
- **Uma imagem ou um PDF**: **Abrir no Pré-Visualização**, **Mostrar no Finder**, **Copiar Caminho**
- **Um app**: **Mostrar no Finder**, **Copiar Caminho**
- **Um link**: **Abrir no Navegador**, **Copiar Link**

Se você selecionou texto, **Copiar** vem primeiro. Use as setas e <kbd>Return</kbd> para escolher e <kbd>Esc</kbd> para fechar. Um clique simples com o botão direito, sem <kbd>⌘</kbd>, continua mostrando o menu de sempre do terminal.

## Tudo o que está na tela: ⌘Y

<kbd>⌘</kbd><kbd>Y</kbd> lista todos os arquivos, pastas e links da tela na borda direita do terminal, em **Na tela**. Arquivos e pastas alterados nos últimos 10 minutos vêm primeiro, em **Alterados há pouco**, depois **Outros** e depois **Links**.

- <kbd>↑</kbd> e <kbd>↓</kbd> percorrem a lista.
- <kbd>Space</kbd> mostra ou oculta a pré-visualização do arquivo escolhido ao lado da lista.
- <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> mostra o arquivo escolhido no Finder.
- <kbd>Return</kbd> faz a ação principal: arquivos de código e de texto abrem no seu editor, imagens e PDFs no Pré-Visualização, links no seu navegador, e pastas e outros arquivos são mostrados no Finder.
- <kbd>Esc</kbd> ou <kbd>⌘</kbd><kbd>Y</kbd> de novo fecha a lista. Digitar uma letra também fecha, e a letra vai para o programa.

![A lista Na tela na borda direita do terminal, com os arquivos e links encontrados na tela](/img/docs/pt-br/smart-list.webp "A lista do ⌘Y")

## Via ssh e em outros programas

O Zembil confere os caminhos no seu Mac, então toma cuidado onde eles podem pertencer a outro computador:

- **ssh, mosh, et, kubectl, docker, podman, orb e limactl**: só links da web são marcados, e a ficha cita o programa, por exemplo "ssh · só links". Os caminhos ali ficam na outra máquina. O mesmo vale quando o seu shell diz que a pasta dele está em outro computador.
- **tmux**: só caminhos completos (`/…` e `~/…`) são marcados, porque o Zembil não sabe em que pasta está um painel do tmux.
- **Outros programas em primeiro plano**, como vim ou psql: os caminhos são marcados com "local:" na ficha, para lembrar que foram encontrados neste Mac.

Pastas em unidades de rede nunca são conferidas, então os caminhos ali não são marcados. Um disco lento nunca trava o terminal: o Zembil desiste de uma consulta que demora demais.

## Dicas ao passar

Quando o ponteiro para um momento sobre um caminho ou link sem <kbd>⌘</kbd>, o Zembil o sublinha com uma linha tracejada. Nas primeiras vezes ele também mostra uma pequena dica, como "Clique com ⌘ para pré-visualizar · ⌘O abre no seu editor" ou "Clique com ⌘ para abrir no Finder". Depois das cinco primeiras dicas de um tipo, você vê no máximo uma por dia, e quando você já usou o clique com ⌘ naquele tipo, a dica dele para. Nada mais muda: o ponteiro e o programa se comportam como antes.

Escolha o quanto você vê em Ajustes → **Links inteligentes** → **Dicas ao passar**:

- **Desativado**: sem dicas.
- **Só sublinhado**: a linha tracejada, sem dica.
- **Sublinhado e dica** (o padrão).

## Pastas

Ajustes → **Links inteligentes** → **Clique com ⌘ em pasta** decide o que um clique com ⌘ numa pasta faz:

- **Abre no Finder** (o padrão): a pasta abre numa janela do Finder. Para ver a pasta na prévia, clique nela com <kbd>⌥</kbd><kbd>⌘</kbd>.
- **Mostra a prévia**: o conteúdo da pasta aparece na [prévia](/docs/preview-card/), dentro do terminal.

Um link simbólico para uma pasta, como `/tmp`, conta como pasta.

![A seção Links inteligentes dos ajustes, com Caminhos e links inteligentes ativado, Dicas ao passar, Clique com ⌘ em pasta e o Editor para ⌘O](/img/docs/pt-br/settings-smart-links.webp "Ajustes → Links inteligentes")

## Desativar

Desative **Caminhos e links inteligentes** em Ajustes → **Links inteligentes**. O terminal passa a se comportar exatamente como sem o recurso: <kbd>⌘</kbd> não marca nada, <kbd>⌘</kbd><kbd>O</kbd> e <kbd>⌘</kbd><kbd>Y</kbd> vão para o programa e nenhuma dica aparece.
