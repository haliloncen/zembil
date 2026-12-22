---
title: Pestañas
description: Abre, mueve, renombra y cierra pestañas, y mira qué se ejecuta en cada una.
section: terminal
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tabs.md; docs/v2/resources.md; docs/v2/tools.md; preview/Sources/PanelKit (tab strip); preview/Sources/ResourceKit; preview/Sources/TerminalPreview/AppController.swift (handleShortcut).
Pictures: tabs-strip, resources-card (how to make them: site/PICTURES.md).
Checked in the code (v2-pack9): newTab opens in the focused shell's folder (OSC 7) or home, right after the current tab (AppController+Tabs);
⌘1–⌘9 select tab 1–9; ⌃⇥/⇧⌘] and ⌃⇧⇥/⇧⌘[ wrap around; the tab menu (AppController+Menu); a ring only for OSC 9;4 progress or an agent's
"working" report, ✓/✕ only for commands that ran at least the notch's Minimum time while the tab was not seen (SessionKit/TabActivity);
close asks again for running commands (4 s for ⌘W and clicks, 5 s for key groups, 10 s for menu items); resource gauge rules and the
heavy gate (ResourceKit/ResourceUse.swift HeavyGate: 0.9 core or 4 GB for 10 s, below 0.7 core and 3.2 GB for 5 s); looks every 5 s while
the panel shows, every second with the card open, none while hidden.
-->

## Abrir una pestaña

Pulsa <kbd>⌘</kbd><kbd>T</kbd> o haz clic en **+** junto a las pestañas. **Nueva pestaña** también está en el menú contextual de una pestaña y en el panel de Zembil de la barra de menús, que además muestra Zembil.

La pestaña nueva se abre justo después de la pestaña en la que estás, en la misma carpeta que su shell. Si Zembil no conoce esa carpeta, la pestaña empieza en tu carpeta de inicio.

![Una fila de seis pestañas, cada una con una pequeña marca de lo que se ejecuta en ella, como un agente, un editor o un anillo que gira mientras corren los tests](/img/docs/tabs-strip.webp "Cada pestaña muestra lo que se ejecuta en ella.")

## Moverse entre pestañas

| Teclas | Pestaña |
|---|---|
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | De la primera a la novena pestaña |
| <kbd>⌃</kbd><kbd>⇥</kbd> o <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | La pestaña siguiente |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> o <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | La pestaña anterior |

Siguiente y anterior dan la vuelta: después de la última pestaña viene la primera.

Las pestañas se estrechan a medida que abres más. Cuando quedarían demasiado estrechas, la fila se desplaza. Desplázala con la rueda del ratón o el trackpad; sus bordes se difuminan donde hay más pestañas. Aparece un botón con el número de pestañas: abre **Todas las pestañas**, una lista de todas las pestañas agrupadas según lo que están haciendo (**Esperándote**, **En ejecución**, **Terminado** y **Otras**). El botón muestra una marca cuando una pestaña que no ves te espera o ha fallado.

El panel de Zembil de la barra de menús también lista tus pestañas. Haz clic en una para mostrar Zembil en esa pestaña.

## Reordenar y sacar

Arrastra una pestaña a lo largo de la fila para moverla; las demás se apartan. Pulsa <kbd>Esc</kbd> mientras arrastras para devolverla a su sitio.

Arrastra una pestaña hacia abajo, fuera de la fila, y se convierte en una pequeña ficha que sigue al puntero. Suéltala sobre la terminal para unirla a la pestaña que está en pantalla como una división: [Divisiones y disposiciones](/es/docs/splits/). Si solo hay una pestaña, no se puede sacar.

## Renombrar una pestaña

Haz doble clic en el título de una pestaña, o haz clic derecho en ella y elige **Renombrar…**. Escribe el nombre y pulsa <kbd>Return</kbd>; <kbd>Tab</kbd> o un clic en otro sitio también lo guardan. <kbd>Esc</kbd> deja el título anterior.

El nombre se mantiene hasta que cierras la pestaña, y la muesca, la lista **Todas las pestañas** y el panel de la barra de menús también lo usan. Para volver al título automático, borra el nombre o elige **Volver al nombre automático** en el menú de la pestaña.

Lo que muestra el título automático (el programa, la carpeta, la ruta) lo eliges tú: [Título de la pestaña](/es/docs/themes/#título-de-la-pestaña).

## Qué muestra una pestaña

A la izquierda de cada pestaña hay una pequeña marca:

- **La marca de la herramienta** mientras se ejecuta en ella una herramienta que Zembil conoce: Claude Code, Codex, npm, cargo, docker, kubectl, ssh, git, vim y muchas más. Consulta [Claude Code y otros agentes](/es/docs/ai-agents/).
- **Un anillo** mientras un programa informa de su progreso (el anillo se llena) o un agente como Claude Code está trabajando (el anillo gira).
- **Un signo de interrogación** cuando un programa te espera, por ejemplo un agente que pide aprobación. La palabra «espera» aparece a la derecha de la pestaña.
- **Una marca de verificación** o **una cruz** cuando el turno de un agente o un comando terminó bien o falló mientras no mirabas la pestaña. Un comando solo cuenta si duró al menos el **Tiempo mínimo** (Ajustes → **Muesca**, 10 segundos si no lo cambias). La marca desaparece cuando abres la pestaña.

Un punto a la derecha significa que un programa tocó la campana o envió un aviso mientras no mirabas la pestaña. Una pestaña con divisiones muestra una pequeña marca de división junto a su título, y sus marcas hablan por su división más urgente: primero la que te espera, luego la que ha fallado y después la que está trabajando.

Deja el puntero sobre una pestaña para ver su título completo, su carpeta y el comando que se ejecuta en ella. Cuando en la pestaña se ejecuta un agente, la primera línea dice también cuál es.

## Recursos

Un pequeño indicador en la pestaña muestra cuánto trabajan sus programas. Deja el puntero sobre el indicador, o haz clic derecho en la pestaña y elige **Recursos…**, y se abre una tarjeta con:

- la CPU del último minuto, como una línea, y la actual como una cifra grande (**Inactivo** cuando no trabaja nada);
- la memoria, la misma cifra que muestra el Monitor de Actividad;
- la GPU, cuando la pestaña la usa;
- el número de procesos, el comando que se ejecuta y desde cuándo, y los procesos que más consumen;
- una línea por división, cuando la pestaña tiene divisiones.

![La tarjeta de recursos de una pestaña: CPU del último minuto, memoria, procesos y los que más trabajan](/img/docs/es/resources-card.webp "Recursos…")

La tarjeta se cierra cuando el puntero sale de ella. Haz clic en el indicador para mantenerla abierta; haz clic fuera, vuelve a hacer clic en el indicador o pulsa <kbd>Esc</kbd> para cerrarla.

El indicador suele verse en la pestaña en la que estás y en la que tiene el puntero encima. Una pestaña cuyos programas usan alrededor de un núcleo de CPU entero, o más de 4 GB de memoria, durante 10 segundos recibe un indicador ámbar, esté donde esté en la fila. Vuelve a gris cuando se mantienen por debajo de 0,7 núcleos y 3,2 GB durante 5 segundos. En pestañas estrechas el indicador solo aparece cuando está en ámbar, y en las muy estrechas no aparece; en ese caso, abre la tarjeta desde el menú de la pestaña.

Zembil solo mide mientras puedes ver el panel: cada 5 segundos, y cada segundo mientras hay una tarjeta abierta. Los procesos que se ejecutan como administrador (`sudo`) no se pueden medir; la tarjeta dice cuántos hay. La tarjeta no tiene ningún botón para detener un proceso.

## Cerrar pestañas

| Teclas | Qué se cierra |
|---|---|
| <kbd>⌘</kbd><kbd>W</kbd> | La división en la que estás; si es la última, la pestaña |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Todas las demás pestañas |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | Las pestañas de la derecha |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Las pestañas de la izquierda |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Todas las pestañas |

También puedes hacer clic en la **✕** que aparece en una pestaña al pasar el puntero, hacer clic en la pestaña con el botón central del ratón o usar el menú contextual de la pestaña: **Cerrar pestaña**, **Cerrar las demás pestañas**, **Cerrar pestañas a la derecha**, **Cerrar pestañas a la izquierda** y **Cerrar todas las pestañas**.

Si todavía se ejecuta un comando en lo que cierras, aún no se cierra nada. Una nota breve nombra el comando, por ejemplo «“npm run dev” está en ejecución. Para cerrarlo, vuelve a pulsar ⌘W». Repite lo mismo en unos segundos para cerrarlo de todos modos.

Cuando cierras la última pestaña, el panel sube y una pestaña nueva te espera para la próxima vez.
