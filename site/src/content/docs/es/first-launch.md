---
title: El primer inicio y el recorrido
description: Qué pasa la primera vez que abres Zembil y cómo te enseña el breve recorrido.
section: start
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/tour.md; preview/Sources/TourKit; preview/Sources/tour-demo/main.swift.
Pictures: tour-first (how to make them: site/PICTURES.md).
Checked against the code: TourStrings.swift (every label), TourGuide.Timing (1 s settle, 3 s / 6 s idle, 8 s aside doubling
to 60 s, 3 h Later), TourTask.isOffered (the island task only with a notch or the capsule), AppController+Tour.swift
(bottom right, bottom left beside the settings, 14 pt inset), TourDirector.launch(atLogin:), StatusMenu (Zembil Tour),
ZembilMenuStrings.tour and SettingsKitStrings.tour ("Tour"). main.swift: accessory app, no Dock icon.
-->

## La primera vez que abres Zembil

Zembil vive en la barra de menús. No tiene icono en el Dock ni una ventana normal: la terminal es un panel que baja desde la parte superior de la pantalla.

La primera vez que lo abres, el panel baja solo, una única vez, y una pequeña nota de cristal en su esquina inferior derecha dice **Te damos la bienvenida a Zembil**. Esa nota es el comienzo del recorrido.

![La primera nota del recorrido en la esquina inferior derecha del panel: Te damos la bienvenida a Zembil, pulsa F1 para ocultar el panel, con el murciélago colgado a su izquierda y una fila de puntos](/img/docs/es/tour-first.webp "El recorrido empieza con la tecla que muestra y oculta Zembil.")

Después, Zembil no se mete en tu camino. Cuando se abre al iniciar sesión, el panel no baja y no aparece ninguna nota; el recorrido espera hasta que abras el panel tú. Si quieres que Zembil se abra con tu Mac, activa **Abrir al iniciar sesión** en Ajustes → **General**.

> [!TIP]
> <kbd>F1</kbd> muestra y oculta el panel. Si otra app ya usa F1 cuando Zembil se abre por primera vez, Zembil toma <kbd>F2</kbd> en su lugar y te lo dice. Para cambiar la tecla, consulta [La tecla global](/es/docs/global-key/).

## El recorrido

El recorrido enseña haciendo. Cada nota te pide una cosa pequeña y se marca cuando la haces de verdad en la app, no cuando haces clic en la nota. Luego llega un breve «Genial.» o «Bien hecho.», y la siguiente nota aparece cuando estás listo. Una fila de puntos muestra cuánto llevas.

| Nota | Qué hacer |
|---|---|
| **Ocultar y volver a mostrar** (la primera vez, **Te damos la bienvenida a Zembil**) | Pulsa la tecla global (<kbd>F1</kbd>) para ocultar el panel y vuelve a pulsarla. |
| **Abre una pestaña nueva** | Pulsa <kbd>⌘</kbd><kbd>T</kbd> o haz clic en **+** junto a las pestañas. |
| **Mueve una pestaña** | Arrastra una pestaña a la izquierda o a la derecha en la fila. |
| **Divide la vista** | Arrastra una pestaña al borde derecho de la terminal o pulsa <kbd>⌘</kbd><kbd>D</kbd>. |
| **Haz sitio** | Arrastra la línea entre dos divisiones o el borde inferior del panel. |
| **Pon nombre a una pestaña** | Haz doble clic en una pestaña y escribe un nombre. |
| **¿Cuánto gasta una pestaña?** | Deja el puntero sobre el pequeño indicador de una pestaña. |
| **La muesca vigila** | Oculta el panel y haz clic en la isla de la muesca. |
| **Abre los ajustes** | Pulsa <kbd>⌘</kbd><kbd>,</kbd> o haz clic en el engranaje. |
| **Elige un tema** | Elige cualquier tema en los ajustes. |
| **Conoce a los demás** | Elige otra mascota o hazla más animada. |

Son once tareas en un Mac con muesca. Si ninguna de tus pantallas tiene muesca, la tarea de la isla se llama **La barra de menús vigila** y te pide que hagas clic en la cápsula del centro de la barra de menús. Si desactivaste esa cápsula, la tarea no aparece. Más sobre la isla: [La muesca y las mascotas](/es/docs/notch/).

Si haces una tarea antes de que llegue su nota, el recorrido la marca en silencio y se la salta. Cuando todo está hecho, una última nota dice **Todo listo**; haz clic en **Cerrar** o simplemente sigue trabajando.

## El recorrido nunca te estorba

- La nota nunca toma el teclado ni tapa lo que escribes.
- Se va en cuanto escribes en un shell o empieza un comando, y no aparece ninguna nota mientras se ejecuta un comando. Vuelve tras un momento de calma: unos 8 segundos la primera vez, algo más cada vez que ha tenido que irse, hasta un minuto.
- Los ajustes se abren en su propia ventana, así que la nota se queda donde está, abajo a la derecha del panel.
- Las notas solo aparecen con el panel bajado. Tu progreso se guarda, así que el recorrido sigue donde lo dejaste, incluso después de salir de Zembil.

## Más tarde y No volver a mostrar

Todas las notas menos la última tienen dos botones:

- **Más tarde** oculta el recorrido durante tres horas o hasta que Zembil se vuelva a abrir.
- **No volver a mostrar** lo termina para siempre. Aun así, puedes volver a abrirlo tú (ver abajo).

## Hacer el recorrido otra vez

Cualquiera de estas opciones trae la siguiente nota al momento:

- **Recorrido**, al pie de la barra lateral de los ajustes.
- **Recorrido**, al pie del panel de Zembil en la barra de menús (haz clic en el icono de Zembil de la barra de menús).
- **Recorrido por Zembil**, en el menú que aparece al hacer clic derecho o Control-clic en el icono de Zembil.

Si ya habías terminado todas las tareas, el recorrido vuelve a empezar desde el principio.
