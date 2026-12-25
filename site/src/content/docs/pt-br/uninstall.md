---
title: Desinstalar
description: Remova o Zembil e, se quiser, tudo o que ele guardou.
section: help
order: 3
---

## Encerrar o Zembil

Clique no ícone do Zembil na barra de menus e escolha **Encerrar** no rodapé do painel, ou pressione <kbd>⌘</kbd><kbd>Q</kbd> com esse painel aberto. Você também pode clicar com o botão direito ou com Control no ícone e escolher **Encerrar Zembil**.

O Zembil não tem menu de app, então <kbd>⌘</kbd><kbd>Q</kbd> no painel do terminal não o encerra.

Se ainda houver comandos rodando nas suas abas, o Zembil pergunta antes, porque encerrar os interrompe. Escolha **Encerrar Mesmo Assim** ou **Cancelar** para deixá-los terminar.

## Impedir que ele abra ao iniciar sessão

Se você ativou **Abrir ao iniciar sessão**, desative em Ajustes → **Geral** antes de remover o app. Se o app já foi removido, abra Ajustes do Sistema → Geral → Itens de Início e Extensões e remova o Zembil ali. **Abrir Itens de Início…** nos ajustes do Zembil abre o mesmo lugar.

## Remover o app

Arraste o Zembil da pasta Aplicativos para o Lixo.

Se você o instalou com o Homebrew, rode isto:

```sh
brew uninstall --cask zembil
```

De um jeito ou de outro, seus ajustes, o índice do painel de agentes, suas contas do Claude salvas e suas abas, com o texto que mostravam quando você encerrou o Zembil pela última vez, continuam no seu Mac, então o Zembil os encontra de novo se você o instalar mais tarde. Para não deixar abas nem texto, desative **Restaurar as abas ao abrir o Zembil** em Ajustes → **Geral** antes de encerrá-lo pela última vez.

## Remover tudo o que o Zembil guardou

O Homebrew também pode remover os dados do Zembil:

```sh
brew uninstall --cask --zap zembil
```

Isto move para o Lixo:

| Onde | O quê |
|---|---|
| `~/Library/Application Support/Zembil` | O índice do painel de agentes, os nomes, endereços de e-mail, ajustes e histórico das suas contas do Claude salvas (sem logins) e suas abas com o texto que mostravam quando você encerrou o Zembil pela última vez |
| `~/Library/Preferences/<bundle id>.plist` | Seus ajustes |
| `~/Library/Caches/<bundle id>` e `~/Library/HTTPStorages/<bundle id>` | Atualizações baixadas e o que as verificações de atualização guardam |
| `~/Library/Logs/Zembil` | Um pequeno log dos seus cliques nos ícones do Zembil na barra de menus (no máximo dois arquivos de 64 KB), mantido para ajudar em relatórios de bugs |

`<bundle id>` é o identificador do Zembil. Este comando o mostra (se você já moveu o Zembil para o Lixo, escreva `~/.Trash/Zembil.app` no lugar de `/Applications/Zembil.app`):

```sh
plutil -extract CFBundleIdentifier raw /Applications/Zembil.app/Contents/Info.plist
```

Se você não usou o Homebrew, mova você mesmo as mesmas pastas e arquivos para o Lixo. No Finder, escolha **Ir → Ir para a Pasta…** e digite o caminho.

O `--zap` deixa de fora **seus logins do Claude salvos**. Eles ficam nas suas Chaves de início de sessão, não num arquivo. Se quiser que sumam, remova-os à mão: veja abaixo.

## Remover os logins do Claude salvos

Quando você usa as [contas do Claude](/docs/claude-accounts/), o Zembil guarda uma cópia do login de cada conta salva nas suas Chaves, além de uma cópia de qualquer login que encontrou e que não pertencia a nenhuma conta salva, para nunca perder um.

- **Enquanto o Zembil ainda está instalado:** em Ajustes → **Contas do Claude**, clique com o botão direito no cartão da conta, escolha **Remover Conta** e depois **Remover**. A cópia dela nas Chaves vai junto.
- **Depois:** abra o Acesso às Chaves (encontre-o com o Spotlight), busque `works.halil.zembil.accounts` e apague os itens que encontrar. Isso também remove as cópias de logins que não pertenciam a nenhuma conta salva.

> [!NOTE]
> Remover o Zembil não encerra sua sessão no Claude Code. O Claude Code continua conectado com a conta que usou por último.
