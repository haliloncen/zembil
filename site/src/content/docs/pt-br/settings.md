---
title: Ajustes
description: Abra os ajustes, encontre o que procura e leve-os para outro Mac.
section: app
order: 2
---

Os ajustes do Zembil abrem em uma janela própria, com as seções em uma barra lateral à esquerda. Não há botão Salvar: cada mudança vale na hora, e você a vê enquanto a faz.

## Abrir os ajustes

- Pressione <kbd>⌘</kbd><kbd>,</kbd> com o painel aberto.
- Ou clique na engrenagem na barra superior do painel.
- Ou clique no item do Zembil na barra de menus e escolha **Ajustes**.

A janela de ajustes é independente: abri-la não faz o painel descer, e o painel se esconde e volta pelas próprias regras enquanto a janela fica aberta. A janela abre na tela em que você está trabalhando, na seção escolhida por último, e lembra o seu tamanho. O Zembil continua sem ícone no Dock; se a janela ficar atrás de outros apps, a engrenagem, <kbd>⌘</kbd><kbd>,</kbd> ou **Ajustes** a trazem de volta para a frente.

Feche-a com o botão vermelho, com <kbd>⌘</kbd><kbd>W</kbd> ou com <kbd>Esc</kbd>. A janela fica clara ou escura conforme o ajuste do seu Mac; a cor de destaque dos controles vem do tema do terminal.

## As seções

Clique em uma seção na barra lateral, mova-se por ela com as setas ou pressione de <kbd>⌘</kbd><kbd>1</kbd> a <kbd>⌘</kbd><kbd>9</kbd>:

| ⌘ | Seção | O que tem nela | Mais |
|---|---|---|---|
| ⌘1 | **Aparência** | Tema, fonte, tamanho do texto, entrelinha, título da aba | [Temas e aparência](/docs/themes/) |
| ⌘2 | **Painel** | Posição, tamanho, cantos, fundo, opacidade | [O painel](/docs/panel/) |
| ⌘3 | **Atalhos** | A tecla global e os atalhos do próprio app | [A tecla global](/docs/global-key/), [Atalhos de teclado](/docs/shortcuts/) |
| ⌘4 | **Entalhe** | O que a ilha mostra, os mascotes | [O entalhe e os mascotes](/docs/notch/) |
| ⌘5 | **Sons** | Um som para cada evento, o volume | [Sons](/docs/sounds/) |
| ⌘6 | **Links inteligentes** | Caminhos e links inteligentes, dicas, ⌘-clique em uma pasta, o editor para ⌘O | [Caminhos e links inteligentes](/docs/smart-paths/) |
| ⌘7 | **Contas do Claude** | Troca de contas, os cartões das contas, o item da barra de menus, a troca automática e suas regras | [Contas do Claude](/docs/claude-accounts/) |
| ⌘8 | **Geral** | Idioma, abrir ao iniciar sessão | Abaixo |
| ⌘9 | **Sobre** | Versão, atualizações e agradecimentos | [Atualizações](/docs/updates/) |

No pé da barra lateral, à vista em todas as seções: **Exportar** e **Importar** (veja abaixo) e **Tour**, que começa o tour de novo.

> [!TIP]
> <kbd>Tab</kbd> passa de um controle para outro. Num controle deslizante, as setas o movem, um clique duplo o devolve ao valor inicial e um clique no número dele deixa você digitar um valor.

## Geral

![A seção Geral da janela de ajustes, com Idioma e Abrir ao iniciar sessão](/img/docs/pt-br/settings-general.webp "Ajustes → Geral")

- **Idioma**: **Sistema** segue o idioma do seu Mac, ou escolha um dos 20 idiomas do Zembil. O novo idioma aparece na próxima vez que o Zembil abrir: o Zembil nunca reinicia sozinho, porque encerrar interromperia os comandos que rodam nas suas abas.
- **Abrir ao iniciar sessão**: abre o Zembil quando você inicia sessão no Mac. Veja abaixo.

As opções de atualização não ficam aqui, mas em **Sobre**: veja [Atualizações](/docs/updates/).

## Abrir ao iniciar sessão

Ative **Abrir ao iniciar sessão** e o Zembil abre quando você inicia sessão no Mac. Ele abre em silêncio: nada aparece na tela, o item dele espera na barra de menus e <kbd>F1</kbd> funciona como sempre. O botão fica desativado até você ativá-lo.

O botão mostra o que o macOS diz, não um ajuste do próprio Zembil. Se você remover o Zembil dos itens de início nos Ajustes do Sistema, o botão também se desativa aqui.

Às vezes o macOS quer que você permita um item de início antes. Nesse caso o botão fica ativado e diz **Aguardando sua aprovação nos Ajustes do Sistema.** Clique em **Abrir Itens de Início…** e permita o Zembil na lista que abrir. A linha some assim que o macOS informa a aprovação.

Se o macOS recusar a mudança, uma linha com um sinal de alerta diz **Não foi possível adicionar o Zembil aos Itens de Início.** ou **Não foi possível remover o Zembil dos Itens de Início.** Tente o botão de novo.

## Levar seus ajustes para outro Mac

Todos os seus ajustes cabem num pequeno arquivo que você pode levar para outro Mac ou guardar como backup.

**Exportar:**

1. Clique em **Exportar** no pé da barra lateral dos ajustes.
2. Escolha onde salvar o arquivo. O Zembil sugere um nome com a data de hoje, como `Ajustes do Zembil 2026-12-18.json`.

**Importar:**

1. No outro Mac, clique em **Importar** e escolha o arquivo. Ou arraste o arquivo do Finder para os ajustes: a borda se ilumina e o rodapé diz **Solte o arquivo de ajustes**.
2. Ler o arquivo ainda não muda nada. Um cartão mostra o que o arquivo mudaria, como **Tema** Wombat → Nord, e o que não pode ser usado neste Mac.
3. Clique em **Aplicar** para adotar os ajustes do arquivo ou em **Cancelar** para deixar tudo como está. Fechar os ajustes também cancela.

Depois de **Aplicar**, o cartão diz quantos ajustes mudaram, e **Desfazer** fica disponível por 20 segundos. **Desfazer** devolve só o que o arquivo mudou: um ajuste que você mexeu à mão depois fica onde você o deixou.

O arquivo guarda seus ajustes e nada sobre você: nenhuma pasta, nenhum nome de aba, nenhum nome do seu Mac.

> [!NOTE]
> Quando falta no outro Mac algo que o arquivo cita, aquele ajuste fica como está e o cartão avisa. Por exemplo, uma fonte que não está instalada lá, um som que não existe naquele Mac ou uma tecla global que o sistema não entrega ao Zembil.

O Zembil só lê os próprios arquivos de ajustes. Ele recusa um arquivo que não seja um deles ("Este não é um arquivo de ajustes do Zembil.") ou que tenha mais de 1 MB. Um arquivo de uma versão mais nova do Zembil também funciona: os ajustes que esta versão conhece são lidos e o resto é ignorado.

## O que não viaja

Algumas coisas pertencem a um Mac e ficam nele:

- **Idioma**
- **Abrir ao iniciar sessão**
- Suas contas do Claude salvas e a ordem delas. Os ajustes das contas em si, como as regras de troca automática, viajam.
- As opções de atualização em **Sobre**
