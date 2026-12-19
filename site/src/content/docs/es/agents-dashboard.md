---
title: El panel de agentes
description: "Mira qué hicieron tus agentes: sesiones, tokens, modelos y proyectos, hoy o a lo largo del tiempo."
section: agents
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/agents.md; preview/Sources/AgentPanelKit; preview/Sources/AgentKit; preview/Sources/agents-demo/main.swift.
Pictures: agents-summary, agents-claude (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): AgentSnapshot.windowDays = 30 (docs/v2/agents.md still says 14); the ranges are "Today", "30 days" and
"All time" (AgentPanelKitStrings.days), the chart is "Last 30 days" with "New" under it; the By agent switch starts on 30 days and is not
stored (DashboardModel.range); the tab is stored (agentsTab); tabs = agents with a session in the 30 days or a process running;
PriceTable.standard (2026-11-03) prices Claude models only; active time = clock hours with an answer, capped at the session's span;
longest sessions = top 5 in the 30 days, 3 shown (DashboardContent LongestList prefix(3)); readers read the default places only (AgentPlaces: no CLAUDE_CONFIG_DIR, CODEX_HOME);
ClaudeCodeReader counts one line per message.id+requestId, skips forkedFrom lines and toolUseResult.usage, reads subagents/ and
subagents/workflows/; gone Claude Code files keep their numbers (AgentIndex.history); stats-cache.json is never read.
No Claude accounts in any tab since feat/acct-settings (2026-12-19): their cards are in Settings → Claude accounts (docs/v2/agents.md).
-->

## Abrir el panel de agentes

Pulsa <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd> o haz clic en el botón del gráfico, a la derecha de la fila de pestañas. En el panel de Zembil de la barra de menús es el botón **Agentes**, y en el menú clásico del icono de la barra de menús, **Mostrar agentes**; los dos bajan también el panel.

El panel de agentes se abre como una división a la derecha de la pestaña en la que estás. Arrastra el separador para darle más o menos espacio. Ciérralo con la misma tecla o el mismo botón, con la marca de cierre de la división o con <kbd>⌘</kbd><kbd>W</kbd> mientras tiene el foco.

La primera vez, Zembil lee todos los archivos de sesión que encuentra y muestra su progreso («Leyendo 120 de 2848 archivos»). Después solo lee lo que ha cambiado, mientras puedes ver el panel de agentes, y nada cuando no puedes.

## Pestañas

En la parte superior del panel de agentes están sus propias pestañas: **Resumen** y luego una por cada agente que tiene una sesión en los últimos 30 días o que se está ejecutando ahora. Zembil conoce Claude Code, Codex, OpenCode, Gemini CLI y Cursor. Un pequeño punto en la pestaña de un agente significa que una de sus sesiones se está ejecutando ahora mismo.

Haz clic en una pestaña o, mientras el panel de agentes tiene el foco, usa <kbd>←</kbd> y <kbd>→</kbd> (<kbd>Home</kbd> y <kbd>End</kbd> para la primera y la última). El panel de agentes se abre en la pestaña que elegiste la última vez.

## Resumen

El Resumen junta a todos los agentes.

![La pestaña Resumen del panel de agentes: totales de hoy, 30 días e histórico, y debajo los agentes uno al lado de otro](/img/docs/es/agents-summary.webp "Resumen")

Arriba, una tabla pone **Hoy**, **30 días** e **Histórico** uno al lado de otro: **Tokens**, **Entrada**, **Salida**, **Lecturas de caché**, **Escrituras en caché**, **Aciertos de caché**, **Sesiones**, **Tiempo activo** y la **Estimación**, cuando la hay.

En **Por agente**, un gráfico apila los tokens de cada día por agente, con los colores de cada agente, y cada agente tiene una fila: sus tokens y su parte del total, sus sesiones, los tokens por sesión, los aciertos de caché y su estimación. El selector junto al título elige qué periodo comparan las filas: **Hoy**, **30 días** (con el que empieza) o **Histórico**. Haz clic en una fila, o en **Detalles ›**, para abrir la pestaña de ese agente.

Debajo vienen las sesiones en ejecución ahora, de todos los agentes, y la estimación.

## Un agente

La pestaña de un agente muestra los mismos números solo para ese agente.

![La pestaña Claude Code del panel de agentes: tokens de hoy, aciertos de caché, sesiones en ejecución ahora y los últimos 30 días](/img/docs/es/agents-claude.webp "La pestaña Claude Code")

- Tres recuadros: **Tokens hoy** (con la entrada nueva y la salida debajo), **Aciertos de caché** (con lo que se escribió hoy en la caché) y **En ejecución ahora** (con el número de sesiones de hoy).
- La misma tabla de **Hoy**, **30 días** e **Histórico**.
- **Últimos 30 días**: una barra por día, con la de hoy marcada como **Hoy** donde cabe la palabra. Debajo, **Nuevos** muestra en su propia escala solo la entrada nueva y la salida, los tokens que no vinieron de la caché. Son una parte pequeña del total y apenas se verían en el primer gráfico.
- **Sesiones en ejecución**: cada una con su carpeta, cuánto hace que empezó, su modelo y sus tokens de hoy.
- **Modelos** y **Proyectos**: tokens por modelo y por carpeta de proyecto.
- **Sesiones más largas**: las tres sesiones de los últimos 30 días con más tiempo activo. Cada una muestra su tiempo activo y cuánto duró de principio a fin.
- La estimación.

Tus cuentas de Claude guardadas no están en el panel de agentes: sus tarjetas están en Ajustes → **Cuentas de Claude**. Consulta [Cuentas de Claude](/es/docs/claude-accounts/).

La pestaña de Cursor es más corta. Cursor no guarda recuentos de tokens en sus archivos, así que su pestaña lo indica y muestra sus sesiones, su tiempo activo y las que se están ejecutando ahora, sin tokens ni estimación.

## Hoy, 30 días e Histórico

- **Hoy** es el día de hoy según el reloj de tu Mac, desde medianoche.
- **30 días** es hoy y los 29 días anteriores, los días del gráfico.
- **Histórico** son todas las sesiones de los archivos que Zembil ha leído, incluidos los archivos de Claude Code que ya no existen (ver abajo).

Una sesión cuenta en un periodo cuando tiene una respuesta en ese periodo. **Tiempo activo** suma, para cada sesión, las horas en las que respondió su modelo, pero nunca más que el tiempo entre la primera y la última respuesta de la sesión. Dos agentes trabajando durante la misma hora cuentan como dos horas.

## Cómo se cuentan los tokens

Cada respuesta de un modelo lleva cuatro números, y Zembil los suma:

| | Qué es |
|---|---|
| **Entrada** | Lo que se envió al modelo como nuevo, no desde la caché |
| **Salida** | Lo que escribió el modelo |
| **Escrituras en caché** | Entrada que el modelo guardó en su caché de prompts |
| **Lecturas de caché** | Entrada que el modelo volvió a leer de la caché, que cuesta mucho menos |

**Tokens** es la suma de los cuatro. **Aciertos de caché** es la parte de toda la entrada que vino de la caché.

Cada respuesta cuenta una vez. Claude Code escribe una respuesta en su archivo una vez por cada parte (texto, una llamada a una herramienta, otra llamada), cada línea con los mismos números; Zembil cuenta la respuesta, no las líneas. Las líneas que Claude Code copia en una sesión bifurcada no se vuelven a contar, ni tampoco el total que un subagente comunica a su agente principal, porque ya se cuenta el archivo del propio subagente. Los subagentes y los agentes de workflows tienen sus propios archivos, y se cuentan.

En Codex, que cuenta la parte en caché dentro de su entrada, Zembil saca la parte en caché, para que los cuatro números signifiquen lo mismo en todos los agentes.

## Por qué los números no coinciden con las estadísticas de Claude Code

La pestaña Stats de `/usage` en Claude Code y el panel de agentes de Zembil cuentan de forma distinta, así que sus totales rara vez coinciden. Zembil lee los archivos de sesión de tu Mac y cuenta cada respuesta una vez. Las Stats de Claude Code:

- **Cuentan cada respuesta varias veces.** Suman todas las líneas en las que se escribió una respuesta, una por parte. Donde se midió, salieron unas 2,3 veces el número real de respuestas.
- **Dejan fuera los agentes de workflows.** Zembil sí los cuenta.
- **Conservan días cuyos archivos ya no existen.** Claude Code borra los archivos de sesión al cabo de 30 días, salvo que cambies su ajuste `cleanupPeriodDays`, y guarda sus totales en sus Stats. Zembil conserva los números de todos los archivos de Claude Code que ha leído, así que su **Histórico** no se reduce cuando desaparecen los archivos. Pero no puede contar archivos que se borraron antes de que los leyera, así que pueden faltar días de antes de que instalaras Zembil.

## La estimación

La estimación es lo que costarían los tokens a los precios de lista de la API de los modelos, según una tabla de precios cuya fecha aparece en la nota de debajo («Precios de lista de la API del 3 nov 2026»). Las escrituras en caché se calculan a 1,25 veces el precio de entrada cuando se guardan 5 minutos, y a 2 veces cuando se guardan una hora.

No es tu factura. Las suscripciones como Claude Pro o Max se facturan de otra forma, y los precios cambian. La tabla solo incluye modelos de Claude: los tokens de otros modelos se cuentan, y la nota dice cuántos no tienen precio conocido.

## Qué lee Zembil

Zembil lee los archivos propios de los agentes en sus ubicaciones habituales, y nada más:

| Agente | Archivos |
|---|---|
| Claude Code | `~/.claude/projects` |
| Codex | `~/.codex/sessions` |
| OpenCode | `~/.local/share/opencode` |
| Gemini CLI | `~/.gemini/tmp` |
| Cursor | `~/.cursor/chats` |

De ellos, Zembil solo toma números, horas, nombres de modelos, identificadores de sesión y nombres de carpetas. Nunca guarda ni muestra el texto de tus mensajes, y un proyecto aparece solo con el nombre de su carpeta. Las sesiones guardadas en otro sitio, como un perfil de Claude Code en otra carpeta (`CLAUDE_CONFIG_DIR`), no se cuentan.

Zembil guarda su índice de estos números en `~/Library/Application Support/Zembil/agents-index.plist`, para no tener que leerlo todo otra vez en cada inicio. Más en [Privacidad](/es/docs/privacy/).
