---
title: Atualizações
description: Como o Zembil procura atualizações, como as instala e como verificar à mão.
section: app
order: 3
---

## Atualizações automáticas

O Zembil procura uma versão nova uma vez por dia. Quando há uma, ele a baixa em segundo plano e a instala na próxima vez que você encerrar o Zembil. Você não precisa fazer nada, e o Zembil não pergunta se pode verificar.

Toda atualização é assinada. O Zembil confere a assinatura antes de desempacotar qualquer coisa e recusa uma atualização que não confere. A lista de versões vem de `zembil.halil.works`, e a atualização em si, das releases do projeto no GitHub.

## Quando uma atualização está pronta

Quando uma atualização termina de baixar, o entalhe avisa por um minuto: **O Zembil 1.0.1 está pronto** e "Instala ao encerrar.", com dois botões: Com os sons ativados, o aviso toca um som próprio, Submarine (veja [Sons](/docs/sounds/)).

- **Reiniciar agora** encerra o Zembil, instala a atualização e abre o Zembil de novo.
- **Notas da versão** abre a página da versão no GitHub, para você ver o que mudou.

Clique no próprio aviso para abrir Sobre o Zembil. Se o painel estiver aberto nesse momento, o aviso espera até você recolhê-lo. Ele abre na seção **Sobre** da janela de ajustes.

Você não precisa reiniciar agora. Até você encerrar, a atualização espera em três lugares:

- No painel do Zembil na barra de menus, como uma linha com **Reiniciar agora**.
- No menu clássico, que abre quando você clica com o botão direito ou com Control no ícone da barra de menus, como **Reiniciar para Instalar o Zembil 1.0.1**.
- Em Sobre o Zembil, com **Reiniciar agora** e "O Zembil 1.0.1 será instalado ao encerrar".

![O painel do Zembil na barra de menus com a linha O Zembil 1.0.1 está pronto e o botão Reiniciar agora](/img/docs/pt-br/menu-update.webp "Uma atualização espera no painel da barra de menus.")

Se ainda houver comandos rodando nas suas abas quando você escolher **Reiniciar agora**, o Zembil pergunta antes: "2 comandos ainda estão em execução. Reiniciar para instalar a atualização vai interrompê-los." Escolha **Reiniciar Mesmo Assim** ou **Cancelar** para deixá-los terminar.

Na primeira vez que a nova versão abre, o entalhe diz **Zembil atualizado**, com o novo número de versão.

## Verificar à mão

Escolha **Verificar Atualizações…**. Esse item está em três lugares:

- no rodapé do painel do Zembil na barra de menus;
- no menu clássico do ícone da barra de menus;
- em Sobre o Zembil, embaixo do número da versão.

Uma verificação manual usa a janela de atualização padrão que muitos apps de Mac compartilham: ela diz que o Zembil está atualizado ou mostra a nova versão e as notas dela e oferece a instalação. Enquanto uma atualização já espera você encerrar, o painel da barra de menus omite o item: a linha com **Reiniciar agora** fica no lugar dele.

Sobre o Zembil também mostra quando o Zembil verificou pela última vez ("Verificado há 3 min") ou que está verificando agora. Abra Sobre pelo rodapé do painel da barra de menus, por **Sobre o Zembil** no menu clássico ou por **Sobre** na barra lateral da janela de ajustes.

![Sobre o Zembil: a versão, Verificar Atualizações… com a hora da última verificação e o botão Baixar e instalar automaticamente](/img/docs/pt-br/about-updates.webp "Sobre o Zembil")

## Instalar atualizações por conta própria

Desative **Baixar e instalar automaticamente** em Sobre o Zembil se preferir escolher quando instalar. O Zembil continua procurando uma vez por dia, mas não baixa nada sozinho. Quando encontra uma versão, o entalhe diz **O Zembil 1.0.1 está disponível** e "Instale quando quiser.":

- **Ver atualização** abre a janela de atualização com as notas da versão e o botão de instalar.
- **Mais tarde** recolhe o aviso. O painel do Zembil na barra de menus mantém uma linha **O Zembil 1.0.1 está disponível** com **Ver atualização**, e o menu clássico um item com o mesmo nome, para quando você estiver pronto.

Esse botão pertence ao sistema de atualização, não aos ajustes do Zembil, então o arquivo que **Exportar** salva no pé da barra lateral dos ajustes não o leva.

## Homebrew

Se você instalou o Zembil com o Homebrew, ele continua se atualizando sozinho como descrito aqui. É por isso que o `brew upgrade` não mexe nele; o `brew upgrade --greedy` também o atualiza pelo Homebrew. Os dois jeitos instalam o mesmo app assinado.
