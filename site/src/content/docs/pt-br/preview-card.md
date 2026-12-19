---
title: A prévia
description: Veja um arquivo sem sair do terminal e faça uma edição rápida.
section: terminal
order: 5
---

Quando um comando ou um agente imprime o nome de um arquivo, você pode olhar dentro dele sem sair do terminal. A prévia abre dentro do painel, ao lado do nome em que você clicou. Ela nunca cobre esse nome e nunca muda o tamanho do terminal.

## Abrir a prévia

- Clique com <kbd>⌘</kbd> num arquivo que um comando imprimiu: código-fonte, texto, Markdown, uma tabela, um log. (Imagens e PDFs abrem no Pré-Visualização, e links da web no seu navegador.)
- Uma pasta abre no Finder quando você clica nela com <kbd>⌘</kbd>. Para ver o conteúdo na prévia, clique nela com <kbd>⌥</kbd><kbd>⌘</kbd>. Ou defina **Clique com ⌘ em pasta** como **Mostra a prévia** em Ajustes → **Links inteligentes**, e um clique simples com <kbd>⌘</kbd> mostra a prévia.
- Clique com o botão direito com <kbd>⌘</kbd> num arquivo ou numa pasta e escolha **Visualização Rápida**. (Para imagens e PDFs, este menu oferece **Abrir no Pré-Visualização**.)
- <kbd>⌘</kbd><kbd>Y</kbd> lista todos os caminhos e links da tela. Pressione <kbd>Space</kbd> para ver o escolhido na prévia.

![A prévia ao lado do terminal, mostrando um arquivo TypeScript com os botões Editar e VS Code no cabeçalho](/img/docs/pt-br/smart-card.webp "A prévia")

Como os caminhos são encontrados e conferidos, e as dicas que você vê quando aponta para um: [Caminhos e links inteligentes](/docs/smart-paths/).

## O que a prévia mostra

| Arquivo | Na prévia |
|---|---|
| Código e texto | O texto com números de linha, o código colorido. Quando o comando citou uma linha (`app.ts:45`), essa linha fica marcada. |
| Markdown, CSV e TSV | **Ver** mostra o conteúdo formatado (CSV e TSV como uma tabela de até 1.000 linhas). **Código** mostra o texto. |
| Arquivos com mais de 12 MB | As últimas 5.000 linhas, ou as 5.000 linhas em volta da linha citada. Somente leitura. |
| Imagens | A imagem, na largura da prévia. |
| PDF, áudio, vídeo e outros arquivos | Uma pré-visualização da Visualização Rápida do macOS. |
| Pastas | Os 12 itens mais recentes, com tamanho e idade, e quantos mais existem. Arquivos ocultos ficam de fora. Clique duas vezes num item para abri-lo na mesma prévia. |

A prévia usa o tema e a fonte do seu terminal.

## Tamanho, quebra de linhas e posição

- **Largura**: um cartão com texto ou código abre tão largo quanto as linhas mais longas do arquivo precisam, até cerca de três quartos do terminal. Imagens, pastas e tabelas mantêm o próprio tamanho.
- **Linhas longas**: o botão redondo com a seta de retorno no cabeçalho, ou <kbd>⌥</kbd><kbd>Z</kbd> quando o cartão tem o teclado, desliga e liga a quebra de linhas. Sem quebra, as linhas longas ficam inteiras e você rola para o lado. O Zembil lembra a sua escolha para o próximo cartão.
- **Tamanho**: arraste qualquer borda ou canto do cartão. Um cartão de texto ou código que você redimensionou mantém esse tamanho nos próximos até você sair do Zembil.
- **Posição**: arraste o cartão pelo cabeçalho (não pelos botões) para movê-lo. Ele fica ali enquanto estiver aberto; o próximo cartão volta a ficar ao lado do nome.

## O que você digita fica no terminal

A prévia não recebe tecla nenhuma até você clicar nela. Até lá, tudo o que você digita vai para o programa no terminal, como antes, e o cabeçalho da prévia diz **Teclas no terminal**. Assim, uma prévia nunca rouba uma tecla que o Claude Code ou seu shell estava esperando.

Clique na prévia e o cabeçalho passa a dizer **Espaço · Esc fecha**. (Uma prévia estreita não tem espaço para essas palavras.) Agora as teclas são da prévia. Enquanto você não está editando, elas fazem isto:

| Teclas | O que fazem |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> <kbd>Page Up</kbd> <kbd>Page Down</kbd> <kbd>Home</kbd> <kbd>End</kbd> | Rolam |
| <kbd>⌘</kbd><kbd>F</kbd> | Busca texto no arquivo |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Copiar, selecionar tudo |
| <kbd>⌥</kbd><kbd>Z</kbd> | Quebrar as linhas longas ou não |
| <kbd>⌘</kbd><kbd>O</kbd> | Abre o arquivo no seu editor |
| <kbd>Space</kbd> ou <kbd>Esc</kbd> | Fecha a prévia |
| <kbd>Return</kbd> ou uma letra | Fecha a prévia e envia a tecla para o programa |
| <kbd>⌘</kbd><kbd>W</kbd> | Fecha a prévia (não a aba) |

## Abrir em outro lugar

Os botões no cabeçalho da prévia dependem do arquivo:

- **VS Code** (<kbd>⌘</kbd><kbd>O</kbd>) abre o arquivo no seu editor, na linha. O botão mantém esse nome, mas abre o editor escolhido em **Editor para ⌘O** em Ajustes → **Links inteligentes**.
- **Abrir no Pré-Visualização** para imagens e PDFs.
- **Mostrar no Finder** para pastas, áudio, vídeo e outros arquivos que não são texto.
- **✕** fecha a prévia.

## Editar e salvar

Para uma correção rápida você não precisa de um editor:

1. Clique em **Editar** ou clique duas vezes numa linha. O cursor vai para essa linha.
2. Digite. Um ponto ao lado do nome do arquivo indica alterações não salvas.
3. Pressione <kbd>⌘</kbd><kbd>S</kbd> ou clique em **Salvar**.

<kbd>⌘</kbd><kbd>Z</kbd> desfaz e <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> refaz. Nada é salvo até você pressionar <kbd>⌘</kbd><kbd>S</kbd>. <kbd>Esc</kbd> para a edição e pergunta antes quando algo não foi salvo.

Arquivos com mais de 12 MB são somente leitura.

## Quando um agente muda o arquivo

Agentes muitas vezes escrevem no arquivo que você está olhando. A prévia acompanha:

- **Sem alterações não salvas:** a prévia segue o arquivo no disco e destaca a primeira linha que mudou (**Atualizado · linha 12**).
- **Com alterações não salvas:** a prévia diz **Alterado no disco** e oferece **Recarregar**. Recarregar carrega a nova versão, e <kbd>⌘</kbd><kbd>Z</kbd> traz suas próprias edições de volta se você quiser.
- **Você pressiona Salvar mesmo assim:** o Zembil não grava por cima do arquivo mais novo. A prévia diz **Não salvo: versão mais nova no disco**. Recarregue e faça sua alteração de novo.
- **O arquivo foi apagado ou movido:** a prévia diz **O arquivo sumiu**.

Arquivos com mais de 12 MB não são acompanhados. Abra a prévia de novo para ver as linhas novas.

## Fechar a prévia

- Depois que a prévia recebe as teclas, pressione <kbd>Space</kbd>, <kbd>Esc</kbd> ou <kbd>⌘</kbd><kbd>W</kbd>. (Antes de você clicar na prévia, <kbd>⌘</kbd><kbd>W</kbd> fecha o painel, como sempre.)
- Clique no **✕**.
- Clique em qualquer lugar do terminal fora da prévia. Esse clique só fecha a prévia; o programa não o recebe.

Se houver alterações não salvas, a prévia pergunta antes: **Alterações não salvas**, com **Salvar**, **Descartar** e **Cancelar**. <kbd>Return</kbd> salva, <kbd>Esc</kbd> cancela. O Zembil pergunta o mesmo antes de você fechar o painel ou a aba de onde veio o arquivo e antes de encerrar.

Ocultar o painel mantém a prévia e suas edições. Elas voltam quando o painel desce.
