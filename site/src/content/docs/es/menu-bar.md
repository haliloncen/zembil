---
title: La barra de menús
description: "El icono de Zembil en la barra de menús: su panel, su menú y el icono de las cuentas."
section: app
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/zembilpanel.md; preview/Sources/ZembilMenuKit (ZembilMenuStrings, ZembilStatusItem,
ZembilClassicMenu, ZembilMenuView.handleKey); preview/Sources/TerminalPreview (StatusMenu, AppController.perform);
preview/Sources/zembilmenu-demo/main.swift.
Pictures: menu-panel, menu-classic (how to make them: site/PICTURES.md).
-->

Zembil no tiene icono en el Dock. Su casa es el murciélago de la barra de menús: desde ahí llegas a todo, incluso cuando no recuerdas una tecla.

El icono es siempre el murciélago. Cómo van tus pestañas (un comando largo en marcha, un agente que te espera, una compilación que falla) lo muestra la [muesca](/docs/notch/), o en una pantalla sin muesca la pequeña cápsula en el centro de la barra de menús.

## El panel de Zembil

Haz clic en el icono y cuelga de él un panel de cristal. De arriba abajo:

- **La cabecera**: el nombre y la versión de Zembil, y la tecla que muestra y oculta la terminal («**F1** muestra y oculta»). El altavoz de la derecha silencia y vuelve a activar los [sonidos](/es/docs/sounds/) de Zembil. El panel sigue abierto al hacer clic.
- **Mostrar Zembil** baja la terminal; mientras está bajada, el botón dice **Ocultar Zembil**.
- **Nueva pestaña** abre una pestaña nueva y muestra Zembil. **Ajustes** abre la ventana de ajustes. **Agentes** abre el [panel de agentes](/es/docs/agents-dashboard/), en la pestaña que elegiste la última vez.
- **Pestañas**: todas las pestañas abiertas con su estado a la derecha, como «en ejecución», «te está esperando», «terminado» o «error». La pestaña actual aparece en negrita. Haz clic en una fila para mostrar Zembil en esa pestaña. Si una pestaña tiene [divisiones](/es/docs/splits/) que también están ocupadas, cada una tiene su propia fila más pequeña bajo la pestaña. Con más de 8 filas, la lista se desplaza.
- **Cuentas de Claude**, mientras esa función está activada: la cuenta activa con su uso, como «5 h 64 % · semana 41 %». Haz clic para abrir el panel de cuentas. Consulta [Cuentas de Claude](/es/docs/claude-accounts/).
- **Abajo**: **Buscar actualizaciones…**, **Acerca de**, **Recorrido** (vuelve a empezar el recorrido) y **Salir**. **Acerca de** abre la sección Acerca de de la ventana de ajustes.

![El panel de Zembil bajo el icono de la barra de menús: Mostrar Zembil, los botones Nueva pestaña, Ajustes y Agentes, tres pestañas con su estado, el uso de una cuenta de Claude y, abajo, Buscar actualizaciones…, Acerca de, Recorrido y Salir](/img/docs/es/menu-panel.webp "Haz clic en el icono de Zembil.")

A veces la parte superior del panel te cuenta algo más:

- **Un problema con la tecla**: un aviso naranja ocupa el lugar de «F1 muestra y oculta», como «Otra app está usando F1», con **Usar F2** y **Cambiar atajo…**. Consulta [La tecla global](/es/docs/global-key/#cuando-otra-app-ya-usa-la-tecla).
- **Una actualización** pendiente tiene una fila bajo la cabecera: «Zembil 1.0.1 está listo» con **Reiniciar ahora** o, si la instalación automática está desactivada, «Zembil 1.0.1 está disponible» con **Ver actualización**. Consulta [Actualizaciones](/es/docs/updates/).

Vuelve a hacer clic en el icono, haz clic en cualquier otro sitio o pulsa <kbd>Esc</kbd> para cerrar el panel. El panel de la terminal se queda como estaba: abrir este panel nunca lo baja por sí solo.

## El teclado en el panel

El panel recibe el teclado en cuanto se abre, así que puedes usarlo sin ratón:

| Teclas | Qué hacen |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Pasar de una línea a otra |
| <kbd>←</kbd> <kbd>→</kbd> | Moverse dentro de una línea, como los tres botones |
| <kbd>⇥</kbd> y <kbd>⇧</kbd><kbd>⇥</kbd> | Recorrer todos los elementos |
| <kbd>Return</kbd> o <kbd>Space</kbd> | Elegir |
| <kbd>⌘</kbd><kbd>T</kbd> | Pestaña nueva |
| <kbd>⌘</kbd><kbd>,</kbd> | Ajustes |
| <kbd>⌘</kbd><kbd>Q</kbd> | Salir de Zembil |
| <kbd>Esc</kbd> | Cerrar el panel |

Cuando el panel se cierra, el teclado vuelve a donde estaba. Una tecla que mantienes pulsada para cerrar el panel, como <kbd>Esc</kbd>, no llega a la terminal que hay detrás.

## El menú clásico

Haz clic derecho en el icono, o Control-clic, para abrir un menú sencillo con las mismas opciones:

- **Mostrar panel** u **Ocultar panel**, con la tecla detrás, como en «Mostrar panel (F1)»
- **Ajustes…**
- **Silenciar sonidos** o **Activar sonidos**
- **Mostrar agentes** (<kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd>)
- **Recorrido por Zembil** y **Acerca de Zembil**
- **Buscar actualizaciones…**
- **Salir de Zembil**

Arriba aparecen las pestañas con noticias, las mismas que muestra la muesca. Un problema con la tecla o una actualización pendiente tienen su propia línea.

![El menú clásico del icono de Zembil: Mostrar panel (F1), Ajustes…, Mostrar agentes, Recorrido por Zembil, Acerca de Zembil y Salir de Zembil](/img/docs/es/menu-classic.webp "Haz clic derecho en el icono de Zembil.")

## El icono de las cuentas

Cuando activas las cuentas de Claude (Ajustes → **Cuentas de Claude** → **Cambio de cuenta**), aparece un segundo icono junto al de Zembil. Muestra el uso de la cuenta de Claude que usa ahora Claude Code, y un clic abre el panel de cuentas. Para ocultarlo, desactiva **Mostrar en la barra de menús**, en la misma sección; la fila de cuentas del panel de Zembil sigue abriendo el panel de cuentas. Todo lo demás está en [Cuentas de Claude](/es/docs/claude-accounts/).
