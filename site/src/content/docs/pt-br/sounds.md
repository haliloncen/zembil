---
title: Sons
description: Sons curtos quando um agente precisa de você ou um comando longo termina, e como mudá-los ou silenciá-los.
section: look
order: 3
---

O Zembil pode tocar um som curto quando algo acontece numa aba que você não está olhando: um agente pergunta algo, um build longo termina, uma execução de testes falha. Cada som corresponde a uma novidade que o [entalhe](/docs/notch/) também mostra, então você pode tirar os olhos da tela e ainda saber quando voltar.

## Quando o Zembil toca um som

| Evento | Quando | Som |
|---|---|---|
| **Aguardando você** | Um agente pede aprovação ou uma resposta | Glass |
| **Agente terminou** | Um agente encerra sua vez | Hero |
| **Comando longo concluído** | Um comando que rodou pelo menos o **Tempo mínimo** do entalhe (10 segundos por padrão) termina bem | Bottle |
| **Erro** | Um comando longo desses, ou um agente, termina com erro | Basso |
| **Sino do terminal** | Um programa toca o sino ou envia um aviso | Tink |
| **Conta trocada** | As [contas do Claude](/docs/claude-accounts/) foram trocadas sozinhas | Purr, desativado por padrão |

Todos são sons curtos do próprio macOS. **Conta trocada** só aparece na lista enquanto as contas do Claude estão ativadas, e só toca numa troca que o Zembil fez sozinho (num limite ou de volta a uma conta mais alta na sua ordem), nunca numa troca que você fez. Quando uma atualização está pronta, o aviso dela no entalhe toca um som próprio, Submarine, enquanto **Tocar sons** está ativado. Ele não tem linha na lista, e silenciar também o cala.

## Um momento, um som

O Zembil mantém os sons tranquilos:

- **Só onde você não está olhando.** Se a aba está à sua frente, ele fica quieto. Olhar quer dizer: o painel está aberto e com o teclado, a aba é a que está na tela e você está na linha mais recente, sem ter rolado para trás.
- **Um som por rajada.** Novidades que chegam em meio segundo tocam um único som, o mais importante: **Aguardando você**, depois **Erro**, **Agente terminou**, **Comando longo concluído**, **Conta trocada** e **Sino do terminal**. Seis builds que terminam juntos fazem um som só.
- **Sem repetições.** A mesma novidade da mesma aba em 5 segundos toca uma vez. Os sons ficam a pelo menos 1,2 segundo um do outro, e o mesmo evento toca no máximo uma vez a cada 4 segundos. Quando um segundo agente pergunta logo depois do primeiro, você ainda o ouve, 4 segundos depois do primeiro.
- **Um sino que faz parte de uma novidade não toca duas vezes.** Muitos programas tocam o sino quando terminam ou perguntam algo. Um sino até 2 segundos depois de outra novidade da mesma aba é tratado como parte dela. Por isso um sino sozinho soa cerca de 2 segundos atrasado.
- **Um começo silencioso.** Nada toca nos primeiros 8 segundos depois que o Zembil abre, nem nos primeiros 3 segundos de uma aba ou painel novo, então o primeiro prompt de um shell não é novidade.

## Mudar os sons

Abra os ajustes e escolha **Sons** na barra lateral (<kbd>⌘</kbd><kbd>5</kbd>). A cápsula **Sons** no canto inferior direito da imagem do entalhe, em **Entalhe** (ela diz **Ativado** ou **Desativado**), também leva até lá. A seção tem:

- **Tocar sons**: o botão principal.
- **Volume**: a altura do som, como uma parte do volume do próprio Mac. O padrão é 60%. O Zembil nunca muda o volume do seu Mac. Quando você solta o controle, ouve o novo nível uma vez.
- **Eventos**: uma linha por evento, com um botão de tocar para ouvi-lo, o som escolhido e um botão de ativar.
- **Também quando estou olhando**: toca sons também para a aba à sua frente. Desativado por padrão.
- **Sons padrão**, no canto superior direito: volta o som e o botão de cada evento, o volume e **Também quando estou olhando** ao que eram de fábrica. O botão principal fica como está.

Clique num som para escolher outro da lista: **Sem som**, os sons do macOS e **Seus sons**. Escolher um som toca-o uma vez e ativa o evento; escolher **Sem som** deixa o botão como está.

![A seção Sons da janela de ajustes: Tocar sons, Volume e cada evento com seu som e seu botão](/img/docs/pt-br/settings-sounds.webp "Ajustes → Sons")

## Seus próprios sons

Coloque arquivos de som na pasta `Sounds` da sua Biblioteca (`~/Library/Sounds`) ou em `/Library/Sounds` para todos os usuários do Mac. Eles aparecem nas listas em **Seus sons**. O Zembil lê arquivos AIFF, WAV, CAF, MP3, M4A, SND e AU; ele os lista pelo nome e os toca com o macOS, sem copiá-los.

O Zembil lê a lista quando você abre os ajustes pela primeira vez. Um som que você adicionar com o Zembil aberto aparece depois que você encerrar e abrir o Zembil de novo.

Se um som que você escolheu sumir depois, o evento toca o som padrão dele, e a lista mostra o nome que falta com "Não está neste Mac".

## Silenciar

Clique no alto-falante no canto superior direito do [painel da barra de menus](/docs/menu-bar/) para silenciar todos os sons de uma vez; clique de novo para trazê-los de volta. O menu clássico (clique com o botão direito no ícone do Zembil) tem a mesma opção: **Silenciar sons** ou, com o som silenciado, **Ativar sons**. Os dois desativam e ativam **Tocar sons**, e silenciar também interrompe um som que esteja tocando. O painel continua aberto, então você vê o alto-falante mudar.

> [!NOTE]
> O Foco e o Não Perturbe do macOS não silenciam os sons do Zembil. O macOS não deixa um app como o Zembil saber se um Foco está ativo sem pedir uma permissão extra. Use o alto-falante no painel da barra de menus.

O Zembil toca os sons pela saída escolhida em Ajustes do Sistema → Som → **Saída**. A opção **Reproduzir efeitos sonoros por** de lá não vale para eles.
