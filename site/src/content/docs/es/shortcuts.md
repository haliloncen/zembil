---
title: Atajos de teclado
description: Todas las teclas que conoce Zembil, en un solo sitio.
section: app
order: 4
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: preview/Sources/TerminalPreview/AppController.swift (handleShortcut); preview/Sources/TerminalPreview/AppController+Settings.swift; preview/Sources/SplitKit/SplitPreset.swift; docs/v2/smart.md; docs/v2/smartcard.md; docs/v2/zembilpanel.md; docs/v2/hotkey.md.
Checked against the code: handleShortcut (every panel key; digits, brackets and = by position; ⌘O and ⌘Y pass through to
SmartKit), once() (a held key does not repeat; with the settings open ⌘W only closes them), AppController+Tabs (close
rules, 4 s / 5 s second press, new tab after the current one), ChromeView.handleKey (what Esc closes, arrows in the tab
list and position menu), TabNameField (Return/Tab keep, Esc cancels), AppController+Menu (tab menu, close keys shown),
smart.md (⌘ gestures), smartcard.md (card and ⌘Y list keys), zembilpanel.md (menu bar panel keys), agents.md (dashboard
← → Home End), accounts.md (accounts panel keys). No main menu (accessory app): ⌘Q only in the menu bar panel.
-->

Las teclas de Zembil funcionan mientras el panel está bajado y tiene el teclado. Las teclas que Zembil no usa pasan a la terminal y al programa que se ejecuta en ella, así que las teclas habituales de una terminal, como <kbd>⌘</kbd><kbd>C</kbd> y <kbd>⌘</kbd><kbd>V</kbd> para copiar y pegar, funcionan como esperas.

Abrir, cerrar, dividir y las disposiciones no se repiten si mantienes pulsadas las teclas: <kbd>⌘</kbd><kbd>T</kbd> mantenida abre una pestaña, no diez.

## En todas partes

| Teclas | Qué hacen |
|---|---|
| <kbd>F1</kbd> | Mostrar u ocultar Zembil, desde cualquier app. Es la tecla por omisión; puedes cambiarla en Ajustes → **Atajos** ([La tecla global](/es/docs/global-key/)). |

## El panel

| Teclas | Qué hacen |
|---|---|
| <kbd>⌘</kbd><kbd>,</kbd> | Abrir la ventana de ajustes o traerla al frente |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>A</kbd> | Abrir el [panel de agentes](/es/docs/agents-dashboard/) junto a tus divisiones, o cerrarlo |
| <kbd>Esc</kbd> | Cerrar lo que Zembil tenga abierto encima: una tarjeta de recursos fijada, la lista de pestañas o el menú de posición. Si no hay nada de Zembil abierto, <kbd>Esc</kbd> va a la terminal. |

## Pestañas

| Teclas | Qué hacen |
|---|---|
| <kbd>⌘</kbd><kbd>T</kbd> | Pestaña nueva, justo después de la actual, en la carpeta de la división en la que estás |
| <kbd>⌘</kbd><kbd>W</kbd> | Cerrar la división en la que estás; si es la última, la pestaña. En el panel de agentes, cerrar el panel de agentes |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Cerrar las demás pestañas |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>W</kbd> | Cerrar las pestañas de la derecha |
| <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>W</kbd> | Cerrar las pestañas de la izquierda |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>W</kbd> | Cerrar todas las pestañas |
| <kbd>⌘</kbd><kbd>1</kbd> … <kbd>⌘</kbd><kbd>9</kbd> | Ir a la pestaña 1 a 9 |
| <kbd>⌃</kbd><kbd>⇥</kbd> o <kbd>⇧</kbd><kbd>⌘</kbd><kbd>]</kbd> | Pestaña siguiente |
| <kbd>⌃</kbd><kbd>⇧</kbd><kbd>⇥</kbd> o <kbd>⇧</kbd><kbd>⌘</kbd><kbd>[</kbd> | Pestaña anterior |
| <kbd>↩</kbd> o <kbd>⇥</kbd> | Mientras renombras una pestaña: guardar el nombre |
| <kbd>Esc</kbd> | Mientras renombras una pestaña: conservar el nombre anterior |

Si todavía se ejecuta un comando en lo que cierras, Zembil pregunta primero y no cierra nada. Vuelve a pulsar las mismas teclas en unos segundos para cerrarlo de todos modos. Cuando cierras la última pestaña, el panel sube y una pestaña nueva te espera para la próxima vez.

En la ventana de ajustes, <kbd>⌘</kbd><kbd>W</kbd> o <kbd>Esc</kbd> cierra la ventana, y de <kbd>⌘</kbd><kbd>1</kbd> a <kbd>⌘</kbd><kbd>9</kbd> eligen una sección.

## Divisiones

| Teclas | Qué hacen |
|---|---|
| <kbd>⌘</kbd><kbd>D</kbd> | Dividir a la derecha |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>D</kbd> | Dividir abajo |
| <kbd>⌘</kbd><kbd>]</kbd> | División siguiente |
| <kbd>⌘</kbd><kbd>[</kbd> | División anterior |
| <kbd>⌥</kbd><kbd>⌘</kbd> y una flecha | Ir a la división de ese lado |
| <kbd>⌃</kbd><kbd>⌘</kbd> y una flecha | Mover el borde de la división en la que estás |
| <kbd>⇧</kbd><kbd>⌘</kbd><kbd>↩</kbd> | Ampliar la división para que llene la pestaña, o recuperar las demás |
| <kbd>⌃</kbd><kbd>⌘</kbd><kbd>=</kbd> | Dar a todas las divisiones el mismo espacio |
| <kbd>Esc</kbd> | Mientras arrastras un separador: dejarlo todo como estaba |

## Disposiciones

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

Más sobre divisiones y disposiciones: [Divisiones y disposiciones](/es/docs/splits/).

## Rutas, enlaces y la tarjeta de vista previa

Funcionan mientras **Rutas y enlaces inteligentes** está activado en Ajustes → **Enlaces inteligentes** (lo está por omisión). Sin <kbd>⌘</kbd>, cada clic y cada tecla van al programa como siempre. Más: [Rutas y enlaces](/es/docs/smart-paths/) y [La tarjeta de vista previa](/es/docs/preview-card/).

| Teclas | Qué hacen |
|---|---|
| Mantener <kbd>⌘</kbd> | Marcar la ruta o el enlace bajo el puntero |
| Clic con <kbd>⌘</kbd> | Abrirlo: un enlace web en tu navegador, una imagen o un PDF en Vista Previa, una carpeta en el Finder, cualquier otro archivo en la tarjeta de vista previa |
| Clic derecho con <kbd>⌘</kbd> | El menú de Zembil para ello (Vista rápida, Mostrar en el Finder, Copiar ruta y más) |
| Clic con <kbd>⌥</kbd><kbd>⌘</kbd> | La tarjeta de vista previa de una carpeta, mientras el clic con ⌘ abre las carpetas en el Finder |
| <kbd>⌘</kbd><kbd>O</kbd> | Abrir el archivo bajo el puntero en tu editor, en su línea |
| <kbd>⌘</kbd><kbd>Y</kbd> | Listar todas las rutas y enlaces de la pantalla; vuelve a pulsarlo para cerrar la lista |

En la tarjeta de vista previa, una vez que has hecho clic en ella:

| Teclas | Qué hacen |
|---|---|
| <kbd>Space</kbd> o <kbd>Esc</kbd> | Cerrar la tarjeta (con un vídeo o un sonido, <kbd>Space</kbd> reproduce y pone en pausa) |
| <kbd>Space</kbd>, <kbd>←</kbd> <kbd>→</kbd>, <kbd>M</kbd> | Con un vídeo o un sonido: reproducir y poner en pausa, retroceder o avanzar 5 segundos, silenciar |
| <kbd>↑</kbd> <kbd>↓</kbd>, <kbd>Page Up</kbd> <kbd>Page Down</kbd>, <kbd>Home</kbd> <kbd>End</kbd> | Desplazarse |
| <kbd>⌘</kbd><kbd>F</kbd> | Buscar |
| <kbd>⌥</kbd><kbd>Z</kbd> | Ajustar las líneas largas o no |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Copiar, seleccionar todo |
| <kbd>⌘</kbd><kbd>O</kbd> | Abrir el archivo en tu editor |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Mostrar el archivo en el Finder |
| <kbd>⌘</kbd><kbd>W</kbd> | Cerrar la tarjeta (antes que cualquier otra cosa) |
| <kbd>⌘</kbd><kbd>S</kbd> | Guardar, mientras editas |
| <kbd>⌘</kbd><kbd>Z</kbd>, <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> | Deshacer, rehacer, mientras editas |
| <kbd>Esc</kbd> | Dejar de editar (Zembil pregunta antes si hay algo sin guardar) |

Hasta que haces clic en la tarjeta, no recibe ninguna tecla: <kbd>Space</kbd>, <kbd>Esc</kbd> y las letras siguen yendo al programa. Una vez que tiene las teclas, <kbd>↩</kbd> y las letras la cierran y pasan al programa.

En la lista de <kbd>⌘</kbd><kbd>Y</kbd>:

| Teclas | Qué hacen |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Elegir una línea |
| <kbd>Space</kbd> | Mostrar u ocultar la vista previa de esa línea |
| <kbd>↩</kbd> | Abrirla |
| <kbd>Esc</kbd> | Cerrar la lista |

## Menús y paneles

| Dónde | Teclas |
|---|---|
| La lista de pestañas (**Todas las pestañas**, el número de pestañas junto a ellas cuando no caben todas) | <kbd>↑</kbd> <kbd>↓</kbd> para elegir, <kbd>↩</kbd> para ir, <kbd>Esc</kbd> para cerrar |
| El menú de posición (el botón a la izquierda del engranaje) | <kbd>←</kbd> <kbd>→</kbd> para elegir, <kbd>↩</kbd> o <kbd>Esc</kbd> para cerrar |
| El panel de agentes, cuando tiene el teclado (haz clic en él primero) | <kbd>←</kbd> <kbd>→</kbd> entre sus pestañas, <kbd>Home</kbd> y <kbd>End</kbd> para la primera y la última |
| El [panel de la barra de menús](/es/docs/menu-bar/) de Zembil | Flechas para moverte, <kbd>⇥</kbd> y <kbd>⇧</kbd><kbd>⇥</kbd> para recorrerlo todo, <kbd>↩</kbd> o <kbd>Space</kbd> para elegir, <kbd>Esc</kbd> para cerrar; <kbd>⌘</kbd><kbd>T</kbd> pestaña nueva, <kbd>⌘</kbd><kbd>,</kbd> ajustes, <kbd>⌘</kbd><kbd>Q</kbd> salir de Zembil |
| El panel de [cuentas de Claude](/es/docs/claude-accounts/) | <kbd>↑</kbd> <kbd>↓</kbd> entre cuentas, <kbd>↩</kbd> o <kbd>Space</kbd> para abrir o cerrar una tarjeta, <kbd>→</kbd> la abre y <kbd>←</kbd> la cierra, <kbd>⇥</kbd> recorre los controles, <kbd>Esc</kbd> para volver o cerrar |

Zembil no tiene menú de app. Para salir, usa **Salir** en su panel de la barra de menús (ahí funciona <kbd>⌘</kbd><kbd>Q</kbd>) o elige **Salir de Zembil** en el menú que aparece al hacer clic derecho en el icono de Zembil. Si todavía se ejecutan comandos, Zembil pregunta primero.

## Con el ratón

| Haz esto | Qué pasa |
|---|---|
| Doble clic en una pestaña | Renombrarla |
| Clic derecho en una pestaña | El menú de la pestaña, con las disposiciones ya hechas al pie |
| Clic central en una pestaña | Cerrarla |
| Clic con <kbd>⌥</kbd> en el botón de dividir | Dividir abajo en lugar de a la derecha |
| Doble clic en un separador | Repartir su fila o columna a partes iguales |
| Doble clic en el asa de una división | Ampliar la división |

## Teclados que no son ingleses

Las teclas de número, las de corchete y <kbd>=</kbd> funcionan por su posición en el teclado, no por el carácter que escriben, así que funcionan en cualquier distribución. En un teclado turco Q, <kbd>]</kbd> y <kbd>[</kbd> son las teclas <kbd>Ü</kbd> y <kbd>Ğ</kbd>: <kbd>⌘</kbd><kbd>Ü</kbd> es la división siguiente y <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Ü</kbd> la pestaña siguiente.

Las letras funcionan por lo que escriben: <kbd>⌘</kbd><kbd>T</kbd> es la tecla que escribe T en tu distribución.

Ajustes → **Atajos** lista las teclas principales, con las de corchete y <kbd>=</kbd> tal como están en tu teclado.
