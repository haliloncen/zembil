---
title: La tecla global
description: Muestra y oculta Zembil desde cualquier app con F1, o elige otra tecla.
section: start
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/hotkey.md; preview/Sources/HotKeyKit (GlobalHotKey, HotKeyCombo, HotKeyCapture,
HotKeyLaunch, HotKeyKitStrings); preview/Sources/SettingsKit/Sections/ShortcutSection.swift; TerminalPreview/AppController+HotKey.swift.
Pictures: settings-shortcuts (how to make them: site/PICTURES.md).
-->

Zembil tiene una tecla que funciona en todas partes: <kbd>F1</kbd>. Púlsala en cualquier app y el panel de la terminal baja desde la parte superior de la pantalla. Vuelve a pulsarla y el panel desaparece.

## Pulsa F1

<kbd>F1</kbd> muestra el panel si está oculto y lo oculta si está a la vista. Funciona sea cual sea la app que tengas delante.

La tecla no necesita permisos: Zembil no pide acceso a Accesibilidad ni a Monitorización de entrada. También sigue funcionando mientras otra app tiene abierto un campo de contraseña, cuando macOS oculta el teclado a la mayoría de las apps.

El panel de la barra de menús te recuerda la tecla bajo el nombre de Zembil («**F1** muestra y oculta»), y el menú clásico la muestra después de **Mostrar panel**, como en «Mostrar panel (F1)». Consulta [La barra de menús](/es/docs/menu-bar/).

> [!NOTE]
> Mientras <kbd>F1</kbd> sea la tecla de Zembil, la app que tienes delante no la recibe. Algunas apps usan <kbd>F1</kbd> para la Ayuda. Si la necesitas ahí, elige otra tecla como se explica más abajo.

## F1 cambia el brillo

En muchos teclados de Mac, la fila superior controla el brillo, el volumen, etc., y las teclas F necesitan <kbd>fn</kbd>. Puedes hacer una de estas dos cosas:

- Pulsar <kbd>fn</kbd><kbd>F1</kbd>. En los teclados más recientes, <kbd>fn</kbd> es la tecla del globo.
- O hacer que la fila superior envíe teclas F: Ajustes del Sistema → Teclado → **Funciones rápidas de teclado…** → **Teclas de función**, y activa **Usar las teclas F1, F2, etc. como teclas de función estándar**.

Cuando tu Mac necesita <kbd>fn</kbd>, los ajustes de Zembil lo indican bajo la tecla: «En este Mac, púlsala con fn».

## Elegir otra tecla

1. Abre los ajustes: <kbd>⌘</kbd><kbd>,</kbd> con el panel bajado, o **Ajustes** en el panel de la barra de menús.
2. Ve a **Atajos**.
3. En **Mostrar y ocultar el panel**, haz clic en la tecla grande («Haz clic para cambiarlo»).
4. Cuando diga «Pulsa el nuevo atajo», pulsa las teclas que quieras.

La nueva tecla funciona al momento y se guarda.

![La sección Atajos de los ajustes: la tecla F1 grande en Mostrar y ocultar el panel y, debajo, la lista de atajos propios de la app](/img/docs/es/settings-shortcuts.webp "Ajustes → Atajos")

Qué teclas puedes usar:

- **De F1 a F20** funcionan solas o con <kbd>⌘</kbd>, <kbd>⌥</kbd>, <kbd>⌃</kbd> o <kbd>⇧</kbd>.
- **Cualquier otra tecla** necesita <kbd>⌘</kbd>, <kbd>⌥</kbd> o <kbd>⌃</kbd>, por ejemplo <kbd>⌃</kbd><kbd>⌥</kbd><kbd>Space</kbd>. Una tecla como una letra o <kbd>Space</kbd>, sola o solo con <kbd>⇧</kbd>, dejaría de escribirse en todas partes, así que Zembil la rechaza, por ejemplo: «Espacio no funciona sola; añade ⌘, ⌥ o ⌃».

Mientras Zembil espera la nueva tecla, la anterior no hace nada. Para salir sin cambiar nada, pulsa <kbd>Esc</kbd>, haz clic en **Cancelar** o vuelve a hacer clic en la tecla grande.

Si elegiste otra tecla, **Usar F1**, encima de la tecla grande, te devuelve a la tecla por omisión.

Si macOS rechaza una tecla, Zembil lo dice bajo la tecla, por ejemplo «No se ha podido registrar ⌃⌥Espacio (error -50). Prueba otra tecla.», y sigue esperando otra.

La lista **En la app** muestra los demás atajos de Zembil. Esos no se pueden cambiar; los tienes todos en [Atajos de teclado](/es/docs/shortcuts/).

## Cuando otra app ya usa la tecla

macOS deja que dos apps tomen la misma tecla. Entonces, al pulsarla pueden abrirse las dos apps, o solo la otra. Por eso, antes de tomar su tecla, Zembil comprueba si otra app ya la tiene.

Si es así, Zembil toma la tecla de todos modos, para que siga funcionando donde pueda, y te lo dice:

- **En la muesca**, durante 30 segundos: «Otra app está usando F1», con **Usar F2** y **Cambiar atajo…**. Un clic en la tarjeta abre los ajustes del atajo.
- **En Ajustes → Atajos**: la misma frase en naranja bajo la tecla, con los mismos dos botones.
- **En el panel de la barra de menús**: un aviso en lugar de «F1 muestra y oculta», con los mismos dos botones. El menú clásico muestra «Otra app está usando F1; elige otro atajo…».

Los botones:

- **Usar F2** cambia a <kbd>F2</kbd> al momento y la guarda. Zembil solo la ofrece mientras no sepa de otra app que tenga <kbd>F2</kbd>.
- **Cambiar atajo…** abre Ajustes → Atajos y espera una tecla nueva.

Mientras la tecla esté compartida, Zembil no la muestra en sus menús ni en la muesca, porque puede que no haga lo que dice. Cuando la otra app se cierra, Zembil vuelve a pedir la tecla. Si ahora está libre, los avisos desaparecen y la tecla vuelve a aparecer en los menús.

Si la muesca no puede mostrar el aviso (desactivaste **Mostrar el estado con el panel oculto** en Ajustes → **Muesca**, o tu pantalla no tiene muesca y la cápsula de la barra de menús está desactivada), el panel lo dice una vez en la parte superior de la terminal la próxima vez que baje.

> [!NOTE]
> Zembil solo puede ver las apps que toman la tecla como atajo de la forma habitual. No puede ver una app que vigila el teclado por otros medios, ni saber si la fila superior de tu teclado está configurada para controlar el brillo (ver arriba). Si la tecla abre también otra cosa y Zembil no dice nada, elige otra tecla en Ajustes → Atajos.

## Cuando Zembil empieza con F2

La primera vez que Zembil se abre, prueba con <kbd>F1</kbd>. Si otra app ya tiene <kbd>F1</kbd>, Zembil toma <kbd>F2</kbd> en su lugar, la guarda y lo dice una vez en la muesca: «Zembil usa F2» y «Otra app usa F1», con **Cambiar atajo…**. Si <kbd>F2</kbd> también está ocupada, Zembil se queda con <kbd>F1</kbd>, compartida, y solo ofrece **Cambiar atajo…**.

Las primeras versiones de prueba de Zembil usaban <kbd>F2</kbd>. El primer inicio de una versión con <kbd>F1</kbd> cambia una <kbd>F2</kbd> sola a <kbd>F1</kbd>, una única vez. Cualquier otra tecla que hayas elegido se queda como está. Si quieres volver a <kbd>F2</kbd>, elígela en los ajustes: el cambio no se repite nunca. Si en ese momento otra app tiene <kbd>F1</kbd>, Zembil se queda en <kbd>F2</kbd> y dice «Zembil sigue con F2».
