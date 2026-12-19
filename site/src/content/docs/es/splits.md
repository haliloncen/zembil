---
title: Divisiones y disposiciones
description: Divide una pestaña en varias divisiones, muévete entre ellas y elige una disposición ya hecha.
section: terminal
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/split.md; preview/Sources/SplitKit; preview/Sources/SplitKit/SplitPreset.swift; preview/Sources/split-demo.
Pictures: split-layout (how to make them: site/PICTURES.md).
Checked against the code: AppController.handleShortcut (keys by position for ] [ =), AppController+Tabs (split/addPane in the
focused shell's folder, beep without room, closePane, mayClose 4 s, arrange, tab and pane drops, pane to the tab row),
AppController+Menu (Layout at the foot of the tab menu, ⌥⌘1-8 in order), ChromeView (split button, ⌥ turns it to Split Down),
SplitKitStrings (drop labels, preset names), split.md (20 × 4 minimum, 26 pt edge, magnet and ⌘, Esc puts back, double-click
divider, zoom map, handle and close mark, quiet bar).
-->

Una pestaña puede contener varias terminales una al lado de otra o una encima de otra. Cada una es una **división**. Una división nueva empieza en la carpeta de la división en la que estabas.

![Una pestaña dividida en tres: una a la izquierda y dos apiladas a la derecha](/img/docs/split-layout.webp "Tres divisiones en una pestaña.")

## Dividir

- <kbd>⌘</kbd><kbd>D</kbd> divide a la derecha la división en la que estás.
- <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> la divide hacia abajo.
- El botón de dividir, arriba a la derecha del panel, hace lo mismo. Haz clic para dividir a la derecha; mantén pulsada <kbd>⌥</kbd> y se convierte en **Dividir abajo**.
- Arrastra una pestaña sobre la terminal para unirla a la pestaña que está en pantalla, con divisiones y todo. Consulta [Arrastrar y soltar](#arrastrar-y-soltar) más abajo.

Cada división conserva al menos 20 columnas y 4 filas. Cuando no cabe otra, Zembil emite un pitido y no cambia nada. Agranda el panel o cierra antes una división.

## Moverse entre divisiones

| Teclas | Qué hacen |
|---|---|
| <kbd>⌘</kbd><kbd>]</kbd> | División siguiente |
| <kbd>⌘</kbd><kbd>[</kbd> | División anterior |
| <kbd>⌥</kbd><kbd>⌘</kbd> y una flecha | La división de ese lado |

También puedes hacer clic en una división. La división que tiene el teclado muestra una barra discreta arriba, en el centro.

> [!NOTE]
> Las teclas de corchete funcionan por su posición en el teclado, no por el carácter que escriben. En un teclado turco Q son <kbd>Ü</kbd> y <kbd>Ğ</kbd>, así que <kbd>⌘</kbd><kbd>Ü</kbd> es la división siguiente. Ajustes → **Atajos** muestra estas teclas tal y como están en tu teclado.

## Cambiar el tamaño de las divisiones

- Arrastra la línea entre dos divisiones. Se ajusta ligeramente al centro y a otros separadores alineados con ella; mantén pulsada <kbd>⌘</kbd> mientras arrastras para desactivarlo. Pulsa <kbd>Esc</kbd> durante el arrastre para dejarlo todo como estaba.
- <kbd>⌃</kbd><kbd>⌘</kbd> y una flecha mueve el borde de la división en la que estás.
- Haz doble clic en un separador para repartir su fila o columna a partes iguales.
- <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> da a todas las divisiones de la pestaña el mismo espacio.

Cuando una división llega a su tamaño mínimo, empuja a la siguiente, y vuelven a su sitio cuando arrastras en sentido contrario.

## Ampliar una división

<kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> hace que la división en la que estás llene toda la pestaña. Vuelve a pulsarlo para recuperar las demás. Mientras una división está ampliada, al mover el puntero aparece arriba a la derecha un pequeño mapa de la disposición; haz clic en él para volver.

También puedes hacer doble clic en el asa de una división (ver abajo).

## El asa y la marca de cierre

Lleva el puntero arriba, al centro de una división, y aparece una pequeña asa con una marca de cierre a su izquierda. Una pestaña con una sola división no tiene ninguna de las dos.

- Haz clic en la marca de cierre para cerrar esa división.
- Arrastra el asa para mover la división.
- Haz doble clic en el asa para ampliar la división.

<kbd>⌘</kbd><kbd>W</kbd> cierra la división en la que estás. Si es la última, la pestaña se cierra con ella. Si todavía se ejecuta un comando ahí, Zembil pregunta primero: vuelve a pulsar <kbd>⌘</kbd><kbd>W</kbd> (o vuelve a hacer clic en la marca de cierre) en unos segundos para cerrarla de todos modos.

## Arrastrar y soltar

Mientras arrastras, una placa de cristal muestra adónde irá la división o la pestaña, y su etiqueta dice qué va a pasar.

**Al arrastrar una pestaña** sobre la terminal:

- Sobre una mitad de una división: **Dividir a la izquierda**, **Dividir a la derecha**, **Dividir arriba** o **Dividir abajo**.
- A lo largo del borde exterior de toda la disposición: **Dividir en el borde izquierdo**, **Dividir en el borde derecho**, **Dividir en el borde superior** o **Dividir en el borde inferior**.

La pestaña que sueltas se une a la pestaña que está en pantalla con sus propias divisiones. Cuando coges la pestaña que está en pantalla, el panel muestra la pestaña que usaste antes, para que puedas soltarla sobre esa. Si arrastras la única pestaña sobre sí misma, se queda donde está y se abre un shell nuevo donde la soltaste.

**Al arrastrar una división** por su asa:

- Sobre la mitad de otra división: **Mover a la izquierda**, **Mover a la derecha**, **Mover arriba** o **Mover abajo**.
- A lo largo del borde exterior: **Mover al borde izquierdo**, **Mover al borde derecho**, **Mover al borde superior** o **Mover al borde inferior**.
- Sobre el centro de otra división: **Intercambiar**.
- Sobre la fila de pestañas: la división se convierte en una pestaña propia. La última división de una pestaña no puede salir así.

No se ofrecen los movimientos que no cambiarían nada ni las divisiones para las que no hay espacio. Si sueltas en cualquier otro sitio, la división o la pestaña vuelve volando a su lugar.

## Disposiciones ya hechas

Ocho disposiciones dan a la pestaña que está en pantalla una forma fija en un solo paso:

| Teclas | Disposición |
|---|---|
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>1</kbd> | 2 columnas |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>2</kbd> | 3 columnas |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>3</kbd> | 4 cuartos |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>4</kbd> | 3 arriba, 3 abajo |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>5</kbd> | Mitad izquierda, 2 a la derecha |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>6</kbd> | Mitad izquierda, 3 a la derecha |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>7</kbd> | Mitad superior, 2 abajo |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>8</kbd> | Mitad superior, 3 abajo |

También puedes hacer clic derecho en una pestaña: los dibujos de **Disposición** están al pie de su menú. Apunta a uno para ver su nombre y sus teclas. Las disposiciones para las que no hay espacio en el panel aparecen atenuadas, y sus teclas solo emiten un pitido.

Tus divisiones ocupan los huecos de la disposición por orden, y los huecos vacíos reciben shells nuevos. Si tienes más divisiones que huecos, el último hueco se reparte entre las que sobran. Una disposición es solo un punto de partida: después puedes arrastrar, dividir y cerrar como siempre.

Mientras arrastras una pestaña o una división, aparece una bandeja de **Disposiciones**. Suelta en uno de sus huecos para colocar la pestaña con esa disposición, con lo que arrastraste en ese hueco.

## Relacionado

- [Pestañas](/es/docs/tabs/)
- [Atajos de teclado](/es/docs/shortcuts/)
- El [panel de agentes](/es/docs/agents-dashboard/) se abre como una división propia junto a tus shells.
