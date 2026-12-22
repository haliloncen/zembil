---
title: Claude Code y otros agentes
description: Cómo detecta Zembil a Claude Code y otros agentes de programación, y cómo te avisa cuando te necesitan.
section: agents
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tools.md; docs/v2/busy.md; preview/Sources/ToolKit; preview/Sources/NotchKit.
Pictures: tool-marks (how to make them: site/PICTURES.md).
-->

Ejecuta Claude Code, Codex u otro agente de programación en una pestaña de Zembil, oculta el panel y dedícate a otra cosa. La pestaña, la muesca y la barra de menús te avisan cuando el agente está trabajando, cuando ha terminado y cuando te necesita.

## Sin configuración

No hay nada que instalar en el agente ni nada que configurar. Zembil reconoce un agente por lo que ya puede ver en la pestaña:

- el comando que escribiste, también a través de `npx` o `pnpm dlx`;
- el programa que se ejecuta en la pestaña, cuando lo inició un alias o una función del shell;
- el título de ventana que pone el agente.

Lo que está haciendo el agente sale del progreso y las notificaciones que envía a la terminal, y de las señales de su título. Claude Code, además, informa de su estado directamente a Zembil: pregunta a la terminal si entiende estos informes y Zembil responde que sí.

Cuando Zembil mira el programa que se ejecuta en una pestaña, solo lee el nombre del programa y sus dos primeros argumentos. El texto que viene del agente, como una pregunta, se muestra como texto sin formato.

## Qué agentes

Zembil conoce Claude Code, Codex, OpenCode, Cursor Agent, Gemini CLI, Aider, Copilot CLI, Amp y Crush. Cada uno recibe una pequeña marca en su pestaña. Claude Code, Codex, OpenCode, Cursor y Gemini CLI tienen marca propia; los demás comparten la marca de agentes.

![Las marcas de Claude Code, Codex, Gemini CLI, OpenCode y Cursor, claras sobre fondo oscuro](/img/docs/tool-marks.webp "Las marcas son dibujos propios de Zembil, no los logotipos de sus autores.")

Zembil también conoce las herramientas de cada día y les da marcas: npm, pnpm, yarn, bun, deno, make, cargo, go, swift, gradle, pytest, vitest y jest; docker, docker compose, podman, kubectl, helm, k9s y terraform; git, lazygit y tig; ssh y mosh; vim, nvim, helix, nano, emacs, less, htop, btop y top.

## Qué ves

Un agente está siempre en uno de estos estados:

| Estado | Lo que dice Zembil | En la pestaña |
|---|---|---|
| Trabajando | Claude Code está trabajando | Una luz que gira en un anillo |
| Esperándote | Claude Code necesita aprobación, tiene una pregunta, necesita que inicies sesión o te está esperando | Un signo de interrogación y la palabra **espera** |
| Terminado | Claude Code ha terminado | Una marca de verificación |
| Error | Claude Code ha dado un error | Una cruz |
| Listo | Claude Code está listo (abierto, esperando tu siguiente prompt) | La marca del agente |

Ves el estado en tres sitios:

- **En la pestaña.** Con el título de la pestaña en **Automático** (Ajustes → **Aspecto**), la pestaña dice de qué trata la sesión, por ejemplo «Fix the login form», junto a la marca del agente. Claude Code encuentra ese tema por sí solo en tu conversación; si le pones un nombre a la sesión con `/rename`, se muestra ese nombre. Mientras no haya tema, la pestaña dice «Claude Code».
- **En la muesca**, mientras el panel está oculto. La isla muestra la marca del agente y lo que está haciendo. Apunta a la isla para ver todas las pestañas en las que pasa algo. Más en [La muesca y las mascotas](/es/docs/notch/).
- **En la barra de menús.** El icono de Zembil en la barra de menús adopta la marca de la pestaña que más te necesita. Haz clic en él para ver cada pestaña con su estado al lado, como **en ejecución**, **te está esperando** o **terminado**.

## Cuando un agente te necesita

Cuando un agente pide aprobación o te hace una pregunta mientras el panel está oculto:

1. La isla abre una tarjeta: la marca del agente, lo que está esperando y su pregunta, si el agente la envió.
2. Zembil reproduce el sonido **Esperándote**, salvo que lo hayas desactivado. Consulta [Sonidos](/es/docs/sounds/).
3. Haz clic en **Abrir pestaña** en la tarjeta. El panel baja en esa pestaña, con la división del agente lista para tu respuesta.

La tarjeta se queda abierta el tiempo fijado en **Duración** (Ajustes → **Muesca**, 5 segundos al principio) y mientras el puntero está encima; luego se encoge dentro de la muesca. Con **Duración** en **Desactivado**, ninguna tarjeta se abre sola. Una pregunta siempre llega a la muesca, aunque el agente haya trabajado menos del **Tiempo mínimo** (ver abajo).

Respondes en la propia pestaña, como lo harías sin Zembil.

> [!NOTE]
> Algunos agentes solo preguntan tocando la campana de la terminal o dentro de su propia pantalla. Zembil no puede leer esas preguntas, así que su pestaña no pasa a **espera**.

## Otros comandos largos

Las compilaciones, los tests y los despliegues reciben la misma atención. El shell de Zembil le avisa cuando empieza y termina cada comando.

- Mientras se ejecuta un comando, su pestaña muestra el anillo que gira. Un programa que informa de su progreso va llenando el anillo a medida que avanza.
- Cuando termina un comando que llevaba un rato en marcha, la isla muestra si terminó o falló y cuánto tardó.
- En los tests, Zembil cuenta los resultados a partir de la propia salida de la ejecución, como «214 superados» o «3 fallidos». Funciona con jest, vitest, pytest, cargo, go, deno, bun, mocha, XCTest, Swift Testing y gradle. Una ejecución con tests fallidos cuenta como fallida, aunque el comando haya terminado sin error.

Los comandos más cortos que el **Tiempo mínimo** (Ajustes → **Muesca**, 10 segundos al principio) nunca llegan a la muesca, así que un `ls` rápido no hace ruido. Ponlo en 0 para ver todos los comandos.

Para ver cuántos tokens han usado tus agentes, abre [El panel de agentes](/es/docs/agents-dashboard/).
