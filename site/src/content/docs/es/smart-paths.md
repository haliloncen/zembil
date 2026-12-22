---
title: Rutas y enlaces inteligentes
description: Abre con clic y ⌘ los archivos, carpetas y enlaces que aparecen en la terminal.
section: terminal
order: 4
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/smart.md; docs/v2/smartcard.md (the ⌘Y list); preview/Sources/SmartKit (SmartKitStrings,
SmartRouter, SmartScope, Editors); preview/Sources/SettingsKit/Sections/GeneralSection.swift (SmartLinksRow, SmartChoiceRows).
Pictures: smart-list, settings-smart-links (how to make them: site/PICTURES.md).
-->

Los comandos y los agentes escriben continuamente nombres de archivo, carpetas y direcciones web. En Zembil puedes abrirlos justo donde están, con <kbd>⌘</kbd>. Sin <kbd>⌘</kbd> no cambia nada: cada clic y cada tecla van al programa de la terminal como siempre.

## Clic con ⌘ en una ruta o un enlace

Mantén pulsada <kbd>⌘</kbd> y pasa el puntero sobre una ruta o una dirección web. Zembil comprueba que el archivo o la carpeta existe de verdad y entonces lo marca: un tono de color con subrayado, el puntero se convierte en una mano y una pequeña etiqueta al final de la línea muestra la ruta completa y lo que hará un clic. El texto que solo parece una ruta, o un archivo que no está, se queda sin marcar.

Haz clic sin soltar <kbd>⌘</kbd>:

| Qué pulsas | Qué pasa |
|---|---|
| Un enlace web (http o https) | Se abre en tu navegador en segundo plano, así que sigues en la terminal. |
| Una imagen o un PDF | Se abre en Vista Previa. |
| Una carpeta | Se abre en el Finder (puedes cambiarlo, consulta [Carpetas](#carpetas)). |
| Cualquier otro archivo | Se abre en la [tarjeta de vista previa](/es/docs/preview-card/), dentro de la terminal. |
| Una app, un programa o un paquete de proyecto como `.xcodeproj` | Solo se muestra en el Finder, nunca se ejecuta. |
| Un enlace de otro tipo | Zembil pregunta primero: «¿Abrir este enlace?», con la dirección y la app que lo abriría. |

Un enlace web también pregunta primero cuando su dirección podría engañarte: lleva un nombre de usuario o una contraseña, su nombre usa letras que se parecen a otras, o el texto que ves nombra un sitio distinto del que abre.

Los enlaces que pueden ejecutar código, como `javascript:` o `smb:`, nunca se abren: la etiqueta dice «no abierto: este tipo de enlace puede ejecutar código».

Zembil encuentra rutas de muchas formas: con número de línea (`src/app.ts:12:3`), entre comillas o en Markdown, partidas en dos líneas, direcciones `file://` y las rutas `a/` y `b/` de un git diff. Las rutas relativas se buscan desde la carpeta en la que está tu shell y desde la carpeta del programa que se ejecuta en él.

## Abrir un archivo en tu editor

Mantén pulsada <kbd>⌘</kbd> sobre un archivo y pulsa <kbd>O</kbd> (<kbd>⌘</kbd><kbd>O</kbd>). El archivo se abre en tu editor, en la línea que indicó la terminal.

Zembil conoce Visual Studio Code, Cursor, Zed, Sublime Text, Nova, BBEdit, Xcode y TextEdit. Usa el que elegiste en **Editor para ⌘O**, en Ajustes → **Enlaces inteligentes**; si ese no está instalado, el primero de esta lista que lo esté. TextEdit abre el archivo sin ir a la línea.

Sobre un enlace, <kbd>⌘</kbd><kbd>O</kbd> va al programa de la terminal como siempre.

## El menú: clic derecho con ⌘

Mantén pulsada <kbd>⌘</kbd> y haz clic derecho en una ruta o un enlace marcados para abrir su menú. Lo que ofrece depende de lo que hayas pulsado:

- **Un archivo**: **Vista rápida** (la tarjeta de vista previa), **Abrir en Visual Studio Code en la línea 12** (con el nombre de tu editor, y la línea cuando la terminal indicó una), **Mostrar en el Finder**, **Copiar ruta**
- **Una carpeta**: **Vista rápida**, **Abrir en el Finder**, **Nueva pestaña aquí**, **Copiar ruta**
- **Una imagen o un PDF**: **Abrir en Vista Previa**, **Mostrar en el Finder**, **Copiar ruta**
- **Una app**: **Mostrar en el Finder**, **Copiar ruta**
- **Un enlace**: **Abrir en el navegador**, **Copiar enlace**

Si tienes texto seleccionado, **Copiar** aparece primero. Usa las flechas y <kbd>Return</kbd> para elegir, y <kbd>Esc</kbd> para cerrar. Un clic derecho normal, sin <kbd>⌘</kbd>, sigue mostrando el menú habitual de la terminal.

## Todo lo que hay en pantalla: ⌘Y

<kbd>⌘</kbd><kbd>Y</kbd> lista todos los archivos, carpetas y enlaces de la pantalla en el borde derecho de la terminal, bajo **En pantalla**. Primero aparecen, en **Recién modificados**, los archivos y carpetas que cambiaron en los últimos 10 minutos; luego **Otras** y después **Enlaces**.

- <kbd>↑</kbd> y <kbd>↓</kbd> recorren la lista.
- <kbd>Space</kbd> muestra u oculta una vista previa del archivo elegido junto a la lista.
- <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> muestra el archivo elegido en el Finder.
- <kbd>Return</kbd> hace lo principal con él: los archivos de código y de texto se abren en tu editor, las imágenes y los PDF en Vista Previa, los enlaces en tu navegador, y las carpetas y demás archivos se muestran en el Finder.
- <kbd>Esc</kbd> o volver a pulsar <kbd>⌘</kbd><kbd>Y</kbd> cierra la lista. Escribir una letra también la cierra, y la letra va al programa.

![La lista En pantalla en el borde derecho de la terminal, con los archivos y enlaces encontrados en la pantalla](/img/docs/es/smart-list.webp "La lista de ⌘Y")

## Por ssh y en otros programas

Zembil comprueba las rutas en tu Mac, así que tiene cuidado donde pueden pertenecer a otro ordenador:

- **ssh, mosh, et, kubectl, docker, podman, orb y limactl**: solo se marcan los enlaces web, y la etiqueta nombra el programa, por ejemplo «ssh · solo enlaces». Ahí las rutas están en la otra máquina. Lo mismo ocurre cuando tu shell indica que su carpeta está en otro ordenador.
- **tmux**: solo se marcan las rutas completas (`/…` y `~/…`), porque Zembil no puede saber en qué carpeta está una división de tmux.
- **Otros programas en primer plano**, como vim o psql: las rutas se marcan con «local:» en la etiqueta, para recordarte que se encontraron en este Mac.

Las carpetas de unidades de red nunca se comprueban, así que las rutas que estén ahí no se marcan. Un disco lento nunca bloquea la terminal: Zembil abandona una comprobación que tarda demasiado.

## Pistas al pasar el puntero

Cuando el puntero se detiene un momento sobre una ruta o un enlace sin <kbd>⌘</kbd>, Zembil lo subraya con una línea discontinua. Las primeras veces también muestra una pequeña pista, como «Clic con ⌘ para previsualizar · ⌘O abre en tu editor» o «Clic con ⌘ para abrir en el Finder». Después de las cinco primeras pistas de un tipo, ves como mucho una al día, y en cuanto has usado el clic con ⌘ en ese tipo, su pista deja de aparecer. No cambia nada más: el puntero y el programa se comportan como antes.

Elige cuánto quieres ver en Ajustes → **Enlaces inteligentes** → **Pistas al pasar**:

- **Desactivado**: sin pistas.
- **Solo línea**: la línea discontinua, sin pista.
- **Línea y pista** (por omisión).

## Carpetas

Ajustes → **Enlaces inteligentes** → **Clic con ⌘ en carpeta** decide qué hace un clic con ⌘ en una carpeta:

- **Abre en el Finder** (por omisión): la carpeta se abre en una ventana del Finder. Para ver la carpeta en la tarjeta de vista previa, haz clic en ella con <kbd>⌥</kbd><kbd>⌘</kbd>.
- **Muestra vista previa**: el contenido de la carpeta aparece en la [tarjeta de vista previa](/es/docs/preview-card/), dentro de la terminal.

Un enlace simbólico a una carpeta, como `/tmp`, cuenta como carpeta.

![La sección Enlaces inteligentes de los ajustes, con Rutas y enlaces inteligentes activado, Pistas al pasar, Clic con ⌘ en carpeta y Editor para ⌘O](/img/docs/es/settings-smart-links.webp "Ajustes → Enlaces inteligentes")

## Desactivarlo

Desactiva **Rutas y enlaces inteligentes** en Ajustes → **Enlaces inteligentes**. La terminal se comporta entonces exactamente como sin esta función: <kbd>⌘</kbd> no marca nada, <kbd>⌘</kbd><kbd>O</kbd> y <kbd>⌘</kbd><kbd>Y</kbd> van al programa y no aparece ninguna pista.
