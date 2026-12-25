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
| Markdown | **Ver** mostra o conteúdo formatado, para rolar e selecionar texto. **Código** mostra o texto. Um arquivo Markdown com mais de 2 MB abre como texto. |
| CSV e TSV | **Ver** mostra uma tabela de até 1.000 linhas. **Código** mostra o texto. |
| Arquivos com mais de 12 MB | As últimas 5.000 linhas, ou as 5.000 linhas em volta da linha citada. Somente leitura. |
| Imagens | A imagem, na largura da prévia. |
| Vídeo e som | Um player com botão de reprodução, o tempo, uma barra para clicar ou arrastar e um botão para tirar o som. Nada toca até você iniciar a reprodução. |
| PDF | As páginas, para rolar, ampliar e selecionar texto. Links da web abrem no seu navegador. Um PDF protegido pede a senha. |
| Páginas da web (HTML) | **Ver** mostra a página, com botões, formulários e scripts funcionando. **Código** mostra o texto. |
| Documentos do Office e outros arquivos | Uma pré-visualização da Visualização Rápida do macOS. |
| Pastas | Os 12 itens mais recentes, com tamanho e idade, e quantos mais existem. Arquivos ocultos ficam de fora. Clique duas vezes num item para abri-lo na mesma prévia. |

A prévia usa o tema e a fonte do seu terminal.

Algumas prévias são desenhadas fora do Zembil, por uma extensão da Visualização Rápida do macOS ou de outro app, por exemplo para fontes, arquivos compactados ou arquivos 3D. Não dá para rolá-las aqui. Quando você tenta, a prévia diz **Não dá para rolar aqui · Mostrar no Finder**: clique em **Mostrar no Finder** no cabeçalho da prévia e abra o arquivo de lá.

## Vídeo e som

Clique no botão de reprodução ou na imagem para reproduzir, e de novo para pausar. Depois que a prévia recebe as teclas, <kbd>Space</kbd> reproduz e pausa, <kbd>←</kbd> e <kbd>→</kbd> voltam e avançam 5 segundos, e <kbd>M</kbd> tira o som.

Um vídeo nunca continua rodando fora da sua vista. Quando você oculta o painel, ele pausa, e está no mesmo ponto quando o painel volta. Fechar a prévia interrompe o vídeo, e ir para outra aba também.

Formatos que o macOS não consegue reproduzir, como WebM e MKV, mostram uma pré-visualização da Visualização Rápida.

## Markdown

O próprio Zembil desenha os arquivos Markdown. O texto rola com a roda do mouse e o trackpad e, depois que a prévia recebe as teclas, com as teclas descritas mais abaixo.

- **Imagens** do seu Mac citadas no texto aparecem no lugar delas. Para imagens da internet, a prévia diz **Esta página carrega conteúdo da internet**; até você clicar em **Carregar**, você vê as descrições no lugar delas.
- **Links** para endereços da web abrem no seu navegador. Um link para outro arquivo do seu disco abre na prévia.
- **Blocos de código** que informam a linguagem ficam coloridos. Diagramas, como os do Mermaid, e fórmulas não são desenhados: você vê o código deles.
- **Buscar texto** com <kbd>⌘</kbd><kbd>F</kbd> funciona em **Código**.

## Páginas da web

Um arquivo HTML do seu disco funciona na prévia como num navegador: você pode clicar nos botões, preencher os formulários e reproduzir os vídeos dele. Quando o comando citou uma linha (`index.html:42`), a prévia abre nessa linha, em **Código**.

- **Nada é carregado da internet por conta própria.** Quando uma página faz referência à internet, a prévia diz **Esta página carrega conteúdo da internet** e não carrega nada até você clicar em **Carregar**. Uma página só pode ler os arquivos da própria pasta.
- **Links** para endereços da web abrem no seu navegador. Um link para outro arquivo do seu disco abre na prévia.
- **Teclas**: clique dentro da página e ela recebe as teclas, então você pode digitar nos campos dela. <kbd>Esc</kbd> fecha a prévia.

## Tamanho, quebra de linhas e posição

- **Largura**: um cartão com texto ou código abre tão largo quanto as linhas mais longas do arquivo precisam, até cerca de três quartos do terminal. Imagens, pastas e tabelas mantêm o próprio tamanho.
- **Linhas longas**: o botão redondo com a seta de retorno no cabeçalho, ou <kbd>⌥</kbd><kbd>Z</kbd> quando o cartão tem o teclado, desliga e liga a quebra de linhas. Sem quebra, as linhas longas ficam inteiras e você rola para o lado. O Zembil lembra a sua escolha para o próximo cartão.
- **Tamanho**: arraste qualquer borda ou canto do cartão. Um cartão de texto ou código que você redimensionou mantém esse tamanho nos próximos até você sair do Zembil.
- **Posição**: arraste o cartão pelo cabeçalho (não pelos botões) para movê-lo. Ele fica ali enquanto estiver aberto; o próximo cartão volta a ficar ao lado do nome.

## O que você digita fica no terminal

A prévia não recebe tecla nenhuma até você clicar nela. Até lá, tudo o que você digita vai para o programa no terminal, como antes, e o cabeçalho da prévia diz **Teclas no terminal**. Assim, uma prévia nunca rouba uma tecla que o Claude Code ou seu shell estava esperando.

Clique na prévia e o cabeçalho passa a dizer **Espaço · Esc fecha**, ou **Espaço reproduz · Esc fecha** num vídeo ou som. (Uma prévia estreita não tem espaço para essas palavras.) Agora as teclas são da prévia. Enquanto você não está editando, elas fazem isto:

| Teclas | O que fazem |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> <kbd>Page Up</kbd> <kbd>Page Down</kbd> <kbd>Home</kbd> <kbd>End</kbd> | Rolam |
| <kbd>⌘</kbd><kbd>F</kbd> | Busca texto no arquivo |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Copiar, selecionar tudo |
| <kbd>⌥</kbd><kbd>Z</kbd> | Quebrar as linhas longas ou não |
| <kbd>⌘</kbd><kbd>O</kbd> | Abre o arquivo no seu editor |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Mostra o arquivo no Finder |
| <kbd>Space</kbd> ou <kbd>Esc</kbd> | Fecha a prévia (num vídeo ou som, <kbd>Space</kbd> reproduz e pausa) |
| <kbd>Return</kbd> ou uma letra | Fecha a prévia e envia a tecla para o programa |
| <kbd>⌘</kbd><kbd>W</kbd> | Fecha a prévia (não a aba) |

## Abrir em outro lugar

Os botões no cabeçalho da prévia dependem do arquivo:

- **VS Code** (<kbd>⌘</kbd><kbd>O</kbd>) abre o arquivo no seu editor, na linha. O botão mantém esse nome, mas abre o editor escolhido em **Editor para ⌘O** em Ajustes → **Links inteligentes**.
- **Abrir no Pré-Visualização** para imagens e PDFs.
- **Abrir no Navegador** para páginas da web.
- **Mostrar no Finder** (<kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd>) para qualquer arquivo ou pasta: um botão com essas palavras ou o botão redondo com uma pasta ao lado do **✕**.
- **✕** fecha a prévia.

Numa prévia estreita, os botões mostram símbolos em vez de palavras. Deixe o ponteiro sobre um deles para ler o que ele faz.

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

Um Markdown formatado, uma página da web, um PDF ou um vídeo que mudou mostra a nova versão e continua no mesmo ponto.

Arquivos com mais de 12 MB não são acompanhados. Abra a prévia de novo para ver as linhas novas.

## Fechar a prévia

- Depois que a prévia recebe as teclas, pressione <kbd>Esc</kbd> ou <kbd>⌘</kbd><kbd>W</kbd>. (Antes de você clicar na prévia, <kbd>⌘</kbd><kbd>W</kbd> fecha o painel, como sempre.)
- Clique no **✕**.
- Clique em qualquer lugar do terminal fora da prévia. Esse clique só fecha a prévia; o programa não o recebe.

Se houver alterações não salvas, a prévia pergunta antes: **Alterações não salvas**, com **Salvar**, **Descartar** e **Cancelar**. <kbd>Return</kbd> salva, <kbd>Esc</kbd> cancela. O Zembil pergunta o mesmo antes de você fechar o painel ou a aba de onde veio o arquivo e antes de encerrar.

Ocultar o painel mantém a prévia e suas edições. Elas voltam quando o painel desce, e um vídeo que estava rodando fica pausado.
