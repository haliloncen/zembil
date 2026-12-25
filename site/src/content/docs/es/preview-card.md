---
title: La tarjeta de vista previa
description: Mira un archivo sin salir de la terminal y haz un cambio rápido.
section: terminal
order: 5
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/smartcard.md ("Films and sounds", "PDF and web pages", "Markdown", "Every file in Finder"); preview/Sources/SmartCardKit; preview/Sources/MarkdownKit; preview/Sources/smart-demo/main.swift.
Pictures: smart-card (how to make them: site/PICTURES.md).
-->

Cuando un comando o un agente escribe el nombre de un archivo, puedes ver su contenido sin salir de la terminal. La tarjeta de vista previa se abre dentro del panel, junto al nombre en el que hiciste clic. Nunca tapa ese nombre y nunca cambia el tamaño de la terminal.

## Abrir la tarjeta

- Haz clic con <kbd>⌘</kbd> en un archivo que haya escrito un comando: código fuente, texto, Markdown, una tabla, un log. (Las imágenes y los PDF se abren en Vista Previa, y los enlaces web en tu navegador.)
- Una carpeta se abre en el Finder cuando haces clic en ella con <kbd>⌘</kbd>. Para ver su contenido en la tarjeta, haz clic con <kbd>⌥</kbd><kbd>⌘</kbd>. O pon **Clic con ⌘ en carpeta** en **Muestra vista previa** en Ajustes → **Enlaces inteligentes**, y un clic con <kbd>⌘</kbd> normal mostrará la tarjeta.
- Haz clic derecho con <kbd>⌘</kbd> en un archivo o una carpeta y elige **Vista rápida**. (Para imágenes y PDF, este menú ofrece en su lugar **Abrir en Vista Previa**.)
- <kbd>⌘</kbd><kbd>Y</kbd> lista todas las rutas y enlaces de la pantalla. Pulsa <kbd>Space</kbd> para ver el elegido en la tarjeta.

![La tarjeta de vista previa junto a la terminal, con un archivo TypeScript y los botones Editar y VS Code en su cabecera](/img/docs/es/smart-card.webp "La tarjeta de vista previa")

Cómo se encuentran y comprueban las rutas, y qué pistas ves al apuntar a una: [Rutas y enlaces inteligentes](/es/docs/smart-paths/).

## Qué muestra la tarjeta

| Archivo | En la tarjeta |
|---|---|
| Código y texto | El texto con números de línea, el código en color. Cuando el comando indicó una línea (`app.ts:45`), esa línea aparece marcada. |
| Markdown | **Vista** lo muestra con formato, para desplazarte y seleccionar texto. **Código** muestra el texto. Un archivo Markdown de más de 2 MB se abre como texto. |
| CSV y TSV | **Vista** muestra una tabla de hasta 1000 filas. **Código** muestra el texto. |
| Archivos de más de 12 MB | Las últimas 5000 líneas, o las 5000 líneas alrededor de la línea indicada. Solo lectura. |
| Imágenes | La imagen, al ancho de la tarjeta. |
| Vídeo y sonido | Un reproductor con botón de reproducción, el tiempo, una barra para hacer clic o arrastrar, y un botón para silenciar. Nada se reproduce hasta que tú lo inicias. |
| PDF | Las páginas, para desplazarte, ampliar y seleccionar texto. Los enlaces web se abren en tu navegador. Un PDF protegido pide su contraseña. |
| Páginas web (HTML) | **Vista** muestra la página, con sus botones, formularios y scripts en funcionamiento. **Código** muestra el texto. |
| Documentos de Office y otros archivos | Una vista previa de Vista rápida de macOS. |
| Carpetas | Las 12 entradas más recientes con su tamaño y antigüedad, y luego cuántas más hay. Los archivos ocultos no aparecen. Haz doble clic en una entrada para abrirla en la misma tarjeta. |

La tarjeta usa el tema y el tipo de letra de tu terminal.

Algunas vistas previas se dibujan fuera de Zembil, con una extensión de Vista rápida de macOS o de otra app, por ejemplo las de tipos de letra, archivos comprimidos o archivos 3D. No puedes desplazarte por ellas en la tarjeta. Si lo intentas, la tarjeta dice **Aquí no se puede desplazar · Mostrar en el Finder**: haz clic en **Mostrar en el Finder** en la cabecera de la tarjeta y abre el archivo desde allí.

## Vídeo y sonido

Haz clic en el botón de reproducción o en la imagen para reproducir, y otra vez para poner en pausa. Cuando la tarjeta tiene las teclas, <kbd>Space</kbd> reproduce y pone en pausa, <kbd>←</kbd> y <kbd>→</kbd> retroceden y avanzan 5 segundos, y <kbd>M</kbd> silencia.

Un vídeo nunca sigue en marcha sin que lo veas. Cuando ocultas el panel se pone en pausa, y sigue en el mismo punto cuando el panel vuelve. Se detiene al cerrar la tarjeta y también al ir a otra pestaña.

Los formatos que macOS no puede reproducir, como WebM y MKV, muestran en su lugar una vista previa de Vista rápida.

## Markdown

Zembil dibuja los archivos Markdown por sí mismo. El texto se desplaza con la rueda del ratón y el trackpad y, cuando la tarjeta tiene las teclas, con las teclas de más abajo.

- **Las imágenes** de tu Mac que nombra el texto aparecen en su sitio. Si hay imágenes de internet, la tarjeta dice **Esta página carga contenido de internet**; hasta que haces clic en **Cargar**, ves en su lugar sus descripciones.
- **Los enlaces** a direcciones web se abren en tu navegador. Un enlace a otro archivo de tu disco se abre en la tarjeta.
- **Los bloques de código** que indican su lenguaje salen en color. Los diagramas, como los de Mermaid, y las fórmulas no se dibujan: ves su código.
- **Buscar texto** con <kbd>⌘</kbd><kbd>F</kbd> funciona en **Código**.

## Páginas web

Un archivo HTML de tu disco funciona en la tarjeta igual que en un navegador: puedes pulsar sus botones, rellenar sus formularios y reproducir sus vídeos. Cuando el comando indicó una línea (`index.html:42`), la tarjeta se abre en esa línea, en **Código**.

- **Nada se carga de internet por sí solo.** Cuando una página remite a internet, la tarjeta dice **Esta página carga contenido de internet** y no carga nada hasta que haces clic en **Cargar**. Una página solo puede leer los archivos de su propia carpeta.
- **Los enlaces** a direcciones web se abren en tu navegador. Un enlace a otro archivo de tu disco se abre en la tarjeta.
- **Teclas**: haz clic dentro de la página y las teclas serán suyas, así que puedes escribir en sus campos. <kbd>Esc</kbd> cierra la tarjeta.

## Tamaño, ajuste de líneas y posición

- **Ancho**: una tarjeta con texto o código se abre tan ancha como lo piden las líneas más largas del archivo, hasta unas tres cuartas partes del terminal. Las imágenes, carpetas y tablas conservan su propio tamaño.
- **Líneas largas**: el botón redondo con la flecha de retorno de la cabecera, o <kbd>⌥</kbd><kbd>Z</kbd> cuando la tarjeta tiene el teclado, desactiva y activa el ajuste de líneas. Sin ajuste, las líneas largas quedan enteras y te desplazas en horizontal. Zembil recuerda tu elección para la siguiente tarjeta.
- **Tamaño**: arrastra cualquier borde o esquina de la tarjeta. Una tarjeta de texto o código a la que cambiaste el tamaño lo conserva para las siguientes hasta que salgas de Zembil.
- **Posición**: arrastra la tarjeta por su cabecera (no por sus botones) para moverla. Se queda ahí mientras esté abierta; la siguiente tarjeta vuelve a colocarse junto a su nombre.

## Lo que escribes sigue en la terminal

La tarjeta no recibe ninguna tecla hasta que haces clic en ella. Hasta entonces, todo lo que escribes va al programa de la terminal, como antes, y la cabecera de la tarjeta dice **Teclas al terminal**. Así, una tarjeta nunca se queda con una tecla que Claude Code o tu shell estaban esperando.

Haz clic en la tarjeta y su cabecera dirá **Espacio · Esc cierra**, o **Espacio reproduce · Esc cierra** si es un vídeo o un sonido. (Una tarjeta estrecha no tiene sitio para estas palabras.) Ahora las teclas son de la tarjeta. Mientras no estás editando, hacen esto:

| Teclas | Qué hacen |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> <kbd>Page Up</kbd> <kbd>Page Down</kbd> <kbd>Home</kbd> <kbd>End</kbd> | Desplazarse |
| <kbd>⌘</kbd><kbd>F</kbd> | Buscar texto en el archivo |
| <kbd>⌘</kbd><kbd>C</kbd>, <kbd>⌘</kbd><kbd>A</kbd> | Copiar, seleccionar todo |
| <kbd>⌥</kbd><kbd>Z</kbd> | Ajustar las líneas largas o no |
| <kbd>⌘</kbd><kbd>O</kbd> | Abrir el archivo en tu editor |
| <kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd> | Mostrar el archivo en el Finder |
| <kbd>Space</kbd> o <kbd>Esc</kbd> | Cerrar la tarjeta (con un vídeo o un sonido, <kbd>Space</kbd> reproduce y pone en pausa) |
| <kbd>Return</kbd> o una letra | Cerrar la tarjeta y enviar la tecla al programa |
| <kbd>⌘</kbd><kbd>W</kbd> | Cerrar la tarjeta (no la pestaña) |

## Abrirlo en otro sitio

Los botones de la cabecera de la tarjeta dependen del archivo:

- **VS Code** (<kbd>⌘</kbd><kbd>O</kbd>) abre el archivo en tu editor, en la línea. El botón conserva este nombre, pero abre el editor elegido en **Editor para ⌘O** en Ajustes → **Enlaces inteligentes**.
- **Abrir en Vista Previa** para imágenes y PDF.
- **Abrir en el navegador** para páginas web.
- **Mostrar en el Finder** (<kbd>⌥</kbd><kbd>⌘</kbd><kbd>R</kbd>) para cualquier archivo o carpeta: un botón con estas palabras, o el botón redondo con una carpeta junto a **✕**.
- **✕** cierra la tarjeta.

En una tarjeta estrecha, los botones muestran símbolos en lugar de palabras. Deja el puntero sobre uno para leer qué hace.

## Editar y guardar

Para un arreglo rápido no necesitas un editor:

1. Haz clic en **Editar** o haz doble clic en una línea. El cursor va a esa línea.
2. Escribe. Un punto junto al nombre del archivo indica que hay cambios sin guardar.
3. Pulsa <kbd>⌘</kbd><kbd>S</kbd> o haz clic en **Guardar**.

<kbd>⌘</kbd><kbd>Z</kbd> deshace y <kbd>⇧</kbd><kbd>⌘</kbd><kbd>Z</kbd> rehace. No se guarda nada hasta que pulsas <kbd>⌘</kbd><kbd>S</kbd>. <kbd>Esc</kbd> deja de editar, y pregunta antes si hay algo sin guardar.

Los archivos de más de 12 MB son de solo lectura.

## Cuando un agente cambia el archivo

Los agentes a menudo escriben en el archivo que estás mirando. La tarjeta se mantiene al día:

- **Sin cambios sin guardar:** la tarjeta sigue al archivo en el disco y resalta la primera línea que cambió (**Actualizado · línea 12**).
- **Con cambios sin guardar:** la tarjeta dice **Cambiado en el disco** y ofrece **Volver a cargar**. Esto carga la versión nueva, y <kbd>⌘</kbd><kbd>Z</kbd> recupera tus propios cambios si los quieres.
- **Si pulsas Guardar de todos modos:** Zembil no sobrescribe el archivo más reciente. La tarjeta dice **No guardado: hay una versión más reciente en el disco**. Vuelve a cargar y repite tu cambio.
- **Si el archivo se borró o se movió:** la tarjeta dice **El archivo ya no está**.

Si cambia un Markdown con formato, una página web, un PDF o un vídeo, la tarjeta muestra la versión nueva y se queda en el mismo punto.

Los archivos de más de 12 MB no se siguen. Vuelve a abrir la tarjeta para ver las líneas nuevas.

## Cerrar la tarjeta

- Cuando la tarjeta tiene las teclas, pulsa <kbd>Esc</kbd> o <kbd>⌘</kbd><kbd>W</kbd>. (Antes de hacer clic en la tarjeta, <kbd>⌘</kbd><kbd>W</kbd> cierra la división, como siempre.)
- Haz clic en **✕**.
- Haz clic en cualquier punto de la terminal fuera de la tarjeta. Ese clic solo cierra la tarjeta; el programa no lo recibe.

Si tienes cambios sin guardar, la tarjeta pregunta primero: **Cambios sin guardar**, con **Guardar**, **Descartar** y **Cancelar**. <kbd>Return</kbd> guarda y <kbd>Esc</kbd> cancela. Zembil pregunta lo mismo antes de que cierres la división o la pestaña de la que venía el archivo, y antes de salir.

Ocultar el panel conserva la tarjeta y tus cambios. Vuelven a estar ahí cuando el panel baja, y un vídeo que se estaba reproduciendo queda en pausa.
