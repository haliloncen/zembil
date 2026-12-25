---
title: Contas do Claude
description: Mantenha várias contas do Claude, alterne entre elas e veja quanto resta de cada limite.
section: agents
order: 3
---

O Zembil pode guardar os logins de várias contas do Claude e trocar a conta do Claude Code entre elas, manualmente ou sozinho antes de um limite de uso. Ele mostra quanto do limite de 5 horas e do limite semanal de cada conta já foi usado, na barra de menus, no entalhe e na janela de ajustes.

## Ativar

Vem desativado por padrão e, enquanto está desativado, o Zembil não lê nenhum login, nenhum arquivo do Claude e nada da rede para esse recurso.

Abra Ajustes (<kbd>⌘</kbd><kbd>,</kbd>) → **Contas do Claude** e ative **Troca de contas**. Mais abaixo, depois dos cartões das contas, o botão **Mostrar na barra de menus** (ativado por padrão) dá às contas um item próprio na barra de menus.

Depois de ativado, as contas aparecem em três lugares:

- **O item da barra de menus**: clique nele para abrir o painel de contas.
- **A janela de ajustes**: em Ajustes → **Contas do Claude**, logo abaixo de **Troca de contas**, um cartão para cada conta, com **Salvar login atual** e **Iniciar sessão em outra conta** embaixo. **Mostrar na barra de menus** e o cartão **Troca automática** vêm depois dos cartões; role para baixo para vê-los. **Mostrar contas…** no menu do entalhe abre essa seção.
- **O entalhe**: deixe o ponteiro sobre a ilha e a conta ativa aparece no fim da lista. Clique nessa linha para abrir um menu com todas as contas, **Troca automática**, **Mostrar contas…** e **Regras e ordem…**.

![A seção Contas do Claude da janela de ajustes: Troca de contas, um cartão para cada uma das três contas com o plano, o uso de 5 horas e semanal e Na troca automática, e depois Salvar login atual, Iniciar sessão em outra conta, Mudar a ordem… e Mostrar na barra de menus](/img/docs/en/settings-accounts.webp "Ajustes → Contas do Claude")

## Adicionar contas

- **Salvar login atual** guarda a conta em que o Claude Code está conectado agora.
- **Iniciar sessão em outra conta** abre uma aba nova que roda o login do Claude Code numa pasta temporária separada, então seu login atual não é tocado. O Zembil impede que o navegador abra sozinho: abra o link que a aba imprime no navegador em que a conta que você quer está conectada. Quando o login termina, o Zembil salva a nova conta e remove a cópia temporária.

Se o Claude Code estiver conectado a uma conta que você não salvou, o painel avisa e oferece **Salvar**.

Só logins do Claude podem ser trocados. Se o Claude Code usa uma chave de API, o Zembil avisa e não mexe nela.

## Trocar

Clique em **Trocar** no cartão de uma conta (no painel, abra o cartão antes) ou escolha a conta no menu do entalhe. Daí em diante o Claude Code usa essa conta.

![O painel de contas: a conta ativa no topo com o uso dela e, depois, quatro contas em ordem de prioridade, a primeira aberta com os detalhes](/img/docs/pt-br/accounts-list.webp "O painel de contas")

Uma troca, manual ou automática, acontece na hora, mesmo enquanto o Claude está respondendo. O Claude Code pega a nova conta em cerca de 30 segundos e continua; não precisa reiniciá-lo.

O que uma troca faz, passo a passo:

1. O Zembil primeiro confere se a conta escolhida ainda consegue iniciar sessão, renovando o login dela com a Anthropic. Se a Anthropic recusar, nada muda e a conta mostra **Iniciar sessão de novo**.
2. Ele pega as mesmas travas que o Claude Code usa para o login dele, então os dois nunca gravam ao mesmo tempo.
3. Ele salva o login atual na cópia daquela conta nas suas Chaves. Um login que não pertence a nenhuma conta salva também é guardado, nunca perdido.
4. Ele coloca o login da conta escolhida onde o Claude Code o guarda e muda só a entrada da conta em `~/.claude.json`. Todos os outros bytes desse arquivo ficam como estavam.
5. Ele lê os dois de volta. Se algo falhar, ele restaura o login antigo.

O Zembil nunca renova o login da conta ativa; o Claude Code faz isso sozinho, e dois programas renovando o mesmo login se anulariam.

Depois de uma troca, o entalhe diz **Mudou para …** por alguns segundos. Clique para abrir Ajustes → **Contas do Claude**.

> [!NOTE]
> Se o claude-swap estiver rodando, o Zembil não troca nada e diz **O claude-swap está gerenciando as contas**. Encerre o claude-swap para deixar o Zembil trocar.

## Troca automática

Ative **Troca automática** no painel, no cartão **Troca automática** de Ajustes → **Contas do Claude** ou no menu do entalhe (vem desativada por padrão). Quando a conta ativa chega ao limiar dela, o Zembil troca para a próxima conta que:

- tem **Usar na troca automática** ativado (**Na troca automática** nos cartões da janela de ajustes; toda conta começa com ele ativado),
- está com sessão iniciada, com um login que não expirou,
- tem uma leitura recente, e
- tem claramente mais folga que a conta ativa.

As regras ficam na janela de ajustes: Ajustes → **Contas do Claude**, no cartão **Troca automática**. **Regras ›** no painel de contas as abre lá. **Regras e ordem…** no menu do entalhe e **Mudar a ordem…** abaixo dos cartões da janela de ajustes (com duas contas ou mais) abrem o painel de contas, onde você também define a ordem.

| Regra | Padrão | O que faz |
|---|---|---|
| **Limiar de 5 horas** | 90% | Deixa uma conta quando o uso de 5 horas chega a este valor (50 a 99%). |
| **Limiar semanal** | 95% | Deixa uma conta quando o uso semanal chega a este valor (50 a 99%). |
| **Próxima conta** | **Por prioridade** | **Por prioridade** usa a conta mais alta da lista que tem folga. **Mais folga** usa a conta com mais folga. |
| **Voltar à prioridade** | Ativado | Quando uma conta mais alta renova e volta a ter folga, volta para ela. |

Em **Mais**:

| Regra | Padrão | O que faz |
|---|---|---|
| **Ganho mínimo** | 10 pontos | A próxima conta precisa de pelo menos estes pontos a mais de folga (0 a 30). |
| **Pausa entre trocas** | 5 min | Pelo menos esse tempo entre duas trocas automáticas, a menos que uma conta esteja no limite (de nenhuma a 30 minutos). |
| **Leituras valem por** | 20 min | Uma leitura mais antiga conta como desconhecida até a conta ser lida de novo (5 a 60 minutos). |

O painel também diz o que aconteceria em seguida, por exemplo "Trocaria para Pessoal em 95% da semana". O cartão **Troca automática** nos ajustes diz o mesmo.

Algumas coisas que vale saber:

- **A prioridade é a ordem da lista.** Arraste o cartão de uma conta para cima ou para baixo no painel para mudá-la.
- **Um limiar só vale para os limites que a conta tem.** Algumas contas não têm limite de 5 horas ou limite semanal; elas mostram **Sem limite de 5 horas** ou **Sem limite semanal** no lugar de uma barra.
- **A volta só acontece depois de uma troca automática, e só com Por prioridade.** Depois que você troca manualmente, ou inicia sessão em outra conta no próprio Claude Code, o Zembil deixa você ali.
- **Quando todas as contas estão no limite**, o Zembil fica onde está e avisa no entalhe, com quanto falta para a primeira conta ter folga de novo.

### Quando não dá para usar uma conta

Antes de trocar, o Zembil confere o login da conta com a Anthropic, então a troca automática nunca passa o Claude Code para um login que não funciona mais.

- **O login da conta expirou:** o Zembil vai direto para a próxima conta que atende às condições e avisa: "Mudou para Personal · Work precisa iniciar sessão de novo".
- **A verificação falha por outro motivo**, como falta de conexão ou um servidor sobrecarregado: o Zembil tenta a mesma conta mais uma vez depois de dois segundos e então passa para a próxima. Ele volta a tentar aquela conta mais tarde: no início depois de 30 segundos e, no máximo, depois de 10 minutos.
- **O login da conta em uso expira ou para de funcionar:** o Zembil também deixa essa conta, sem esperar que ela chegue a um limiar. Quando todas as outras contas passaram do limiar delas, ele escolhe a que tem mais folga e ainda não está no limite. Se você mesmo encerrar a sessão com `/logout`, ele não muda nada.
- **Nenhuma outra conta pode ser usada:** o Zembil fica onde está e diz **Nenhuma outra conta pôde ser usada**.

## Quanto tempo dura um login

Um login do Claude expira cerca de 30 dias depois que você inicia sessão. Usar o Claude Code não faz o login durar mais; só iniciar sessão de novo faz ([a Anthropic explica aqui](https://code.claude.com/docs/en/authentication#check-when-a-stored-login-ends)).

Por isso o cartão de cada conta, na janela de ajustes e no painel de contas, diz quanto tempo o login dela ainda dura, por exemplo **Login: expira em 24 dias**. Deixe o ponteiro sobre essa linha para ver a data. O Claude pode encerrar o login alguns dias antes disso. Se um login não informa quando termina, o cartão diz **Login: fim desconhecido**; a data aparece depois que você iniciar sessão de novo.

- **Nos últimos 3 dias**, a linha vira um aviso com o botão **Renovar login…**. (Na lista do painel, abra o cartão para ver o botão.) Ele abre uma aba nova com o login dessa conta, assim como **Iniciar sessão em outra conta**. O entalhe também avisa, uma vez: **Login: expira em 3 dias**, com o nome da conta. Ele não avisa sobre uma conta que não está em uso e tem **Usar na troca automática** desativado.
- **Você também pode iniciar sessão antes.** Clique com o botão direito no cartão da conta na janela de ajustes e escolha **Renovar login…**. Se for a conta em uso, o Zembil passa o novo login para o Claude Code na hora.
- **Quando um login expirou**, o cartão diz **Login expirado** e mostra **Iniciar sessão de novo**. Você não pode trocar para essa conta até iniciar sessão.

Quando o login da conta em uso expira, a **Troca automática** passa para uma conta cujo login ainda vale. Se nenhuma conta puder assumir, o entalhe diz **Login expirado; nenhuma outra conta disponível**. Se a **Troca automática** estiver desativada, ele diz **Login expirado; precisa iniciar sessão de novo**.

## Histórico

O painel de contas guarda um histórico do que aconteceu com suas contas: depois de uma noite de agentes trabalhando, você vê o que a troca automática fez. Clique no relógio no fim da linha **Regras ›** no painel de contas; **Voltar** ou <kbd>Esc</kbd> volta para as contas. Sem nenhuma conta salva, o relógio fica no alto do painel.

**Histórico** lista, do mais recente ao mais antigo, sob **Hoje**, **Ontem** e datas anteriores:

- cada troca, **Manual** ou **Automática**, com o motivo (por exemplo “limite de 5 horas em 95%”) e o uso de 5 horas e semanal das contas naquele momento,
- as trocas que falharam, e por quê,
- logins trocados fora do Zembil, como `/login` num terminal (**Mudança fora do Zembil**),
- contas adicionadas ou removidas, logins recusados e os momentos em que todas as contas estavam no limite.

![A página Histórico do painel de contas: trocas manuais e automáticas sob Hoje, Ontem e um dia anterior, cada uma com o horário, as duas contas, o motivo e o uso naquele momento; no pé, Guardado por 30 dias, até 1000 registros e Limpar…](/img/docs/pt-br/accounts-history.webp "Histórico")

Os registros ficam guardados por 30 dias, até 1000; os mais antigos saem primeiro. Aparecem os 100 primeiros, e **Mostrar anteriores** acrescenta mais 100. **Limpar…** no pé da página pergunta na própria página e depois apaga todo o histórico.

## O item da barra de menus

O item das contas mostra uma pessoa dentro de um anel; a parte acesa do anel é o uso da conta ativa. Em **Na barra de menus**, no painel, você escolhe o que aparece ao lado:

| Opção | O que o item mostra |
|---|---|
| **Auto** (padrão) | O que a conta tem: os dois números empilhados ou o único limite que ela tem |
| **5 h** | O número de 5 horas |
| **Semana** | O número semanal |
| **5 h + semana** | Os dois números, empilhados |
| **Barras** | Uma barrinha para cada limite |
| **Ícone** | Só o ícone |

**Mostrar o nome da conta** coloca o nome da conta ativa antes dos números; uma conta que você nunca renomeou mostra as iniciais ali. O item fica âmbar quando a conta ativa chega ao limiar dela, e vermelho em 100% ou quando o login dela expirou. No painel, o uso fica âmbar a 15 pontos do limiar e coral no limiar.

![O item de contas na barra de menus em cada uma das aparências](/img/docs/pt-br/accounts-menubar.webp "O item da barra de menus")

Para ocultar o item, desative **Mostrar na barra de menus** em Ajustes → **Contas do Claude**. Tudo continua acessível pelo entalhe e pela janela de ajustes. **Na barra de menus** e **Mostrar o nome da conta** também ficam nessa seção.

## Nomes

No início, uma conta recebe o nome do endereço de e-mail, a parte antes do @. Para dar a ela um nome que você reconheça, clique com o botão direito no cartão dela no painel ou na janela de ajustes e escolha **Renomear** (ou clique no lápis ao lado do e-mail num cartão aberto do painel) ou clique duas vezes no nome dela num cartão da janela de ajustes. Digite o nome e pressione <kbd>↩</kbd>. Um nome vazio volta ao padrão.

Para remover uma conta, clique com o botão direito no cartão dela em Ajustes → **Contas do Claude**, escolha **Remover Conta** e depois **Remover**. A cópia dela nas suas Chaves vai junto.

## Com que frequência o Zembil lê os limites

**Intervalo de leitura**, no painel, define com que frequência o uso da conta ativa é lido: 3 (o padrão), 5, 10 ou 15 minutos. A Anthropic responde a apenas cerca de 30 consultas de uso por conta por hora, então o Zembil nunca lê com mais frequência que a cada 3 minutos. **Atualizar** lê de novo, mas não antes desse mesmo intervalo. Contas que você não está usando são lidas com menos frequência, a menos que a troca automática precise de uma leitura recente delas.

Se a Anthropic responder "requisições demais", o Zembil espera mais por conta própria antes de perguntar de novo. Uma conta cujo login expirou mostra **Iniciar sessão de novo** e não é lida até você fazer isso.

## Onde ficam os dados

- **Logins**: o Zembil guarda as cópias dele nas suas Chaves de início de sessão, um item próprio por conta salva, e nunca num arquivo próprio.
- **Todo o resto** (nomes, e-mails, planos, as últimas leituras, quando cada login expira, a ordem e o estado das regras) fica em `~/Library/Application Support/Zembil/accounts.json`, que só você pode ler. Ele não guarda nenhum token nem senha.
- **O histórico** fica em `~/Library/Application Support/Zembil/accounts-history.json`, que só você pode ler: nomes das contas, horários, porcentagens e motivos. Ele não guarda nenhum token nem senha.
- **Arquivos de ajustes** que você exporta levam o botão de ativar e as regras, nunca as contas.
- **Rede**: o Zembil pede à Anthropic o uso e o plano de cada conta salva e renova o login de uma conta salva quando a lê ou troca para ela. Nada além disso.

Mais em [Privacidade](/docs/privacy/).
