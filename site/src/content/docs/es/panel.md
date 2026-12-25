---
title: El panel
description: Dónde baja el panel, qué tamaño tiene y cómo moverlo y cambiar su tamaño.
section: terminal
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2.md (panel); preview/Sources/PanelKit; preview/Sources/SettingsKit (Panel section).
Pictures: settings-panel (how to make them: site/PICTURES.md).
-->

El panel es la ventana de Zembil: una lámina de cristal que cae desde la parte superior de la pantalla con tus pestañas dentro. Flota por encima de tus otras ventanas, en todos los Espacios, también sobre apps a pantalla completa.

## Mostrar y ocultar

- Pulsa <kbd>F1</kbd> en cualquier app. Vuelve a pulsarla para ocultar el panel. Para usar otra tecla, consulta [La tecla global](/es/docs/global-key/).
- O haz clic en el icono de Zembil en la barra de menús y luego en **Mostrar Zembil** (**Ocultar Zembil** con el panel bajado). Un clic derecho en el icono abre el menú clásico, con **Mostrar panel** y **Ocultar panel**.

El panel se queda bajado hasta que lo ocultas. Hacer clic en otra app no lo oculta, y un clic fuera del panel va a la ventana que hay debajo.

Si prefieres que se quite de en medio cuando sigues trabajando en otra app, abre Ajustes → **Panel** y elige qué hace **Al cambiar a otra app**:

- **Dejar abierto** (al principio): el panel se queda donde está.
- **Dejar un borde visible**: el panel se desliza hacia un lado de la pantalla y allí queda una franja estrecha de él. Haz clic en la franja o pulsa <kbd>F1</kbd> y el panel vuelve tal como lo dejaste, listo para que escribas. En la franja no se puede leer nada de tu terminal. Sobre una app a pantalla completa no queda ninguna franja.
- **Ocultar**: el panel desaparece por completo, y <kbd>F1</kbd> lo trae de vuelta tal como lo dejaste.

Spotlight, las peticiones de contraseña y las ventanas de Zembil no hacen que el panel se vaya, y puedes seguir arrastrando a él un archivo desde otra app. Cuando ocultas tú el panel, no queda ninguna franja.

Mostrar el panel no convierte a Zembil en la app activa. El panel recibe el teclado, pero la app en la que estabas trabajando sigue delante y conserva su barra de menús.

Si cierras la última pestaña, el panel se va con ella. La próxima vez que baje, te espera una pestaña nueva.

## En qué pantalla

El panel baja en la pantalla donde está el puntero. Para moverlo a otra pantalla, ocúltalo, lleva el puntero allí y vuelve a pulsar <kbd>F1</kbd>.

Los tamaños se guardan como proporción de la pantalla, así que el mismo ajuste sirve para la pantalla de un portátil y para un monitor grande.

## Arriba, Centro o Completa

El panel tiene tres posiciones. Cada una recuerda su propio tamaño.

| Posición | Dónde se coloca | Tamaño inicial |
|---|---|---|
| **Arriba** | Cuelga bajo la barra de menús | Todo el ancho, unos dos tercios del alto |
| **Centro** | En el centro de la pantalla | 72 % del ancho, 70 % del alto |
| **Completa** | Llena la pantalla bajo la barra de menús | Toda |

Para cambiar, haz clic en el botón de posición de la barra superior del panel (su etiqueta dice **Posición y tamaño**). Se abren tres pantallas pequeñas: haz clic en una o muévete entre ellas con <kbd>←</kbd> y <kbd>→</kbd>. <kbd>Return</kbd> o <kbd>Esc</kbd> las cierra. El panel se desliza a su nuevo sitio.

También puedes elegir la posición en Ajustes → **Panel**.

## Mover y cambiar el tamaño a mano

El panel puede estar en cualquier lugar de la pantalla y tener cualquier tamaño. Muévelo o tira de un borde y se queda tal como lo dejas, incluso después de ocultarlo o de salir de Zembil. Para volver atrás, elige **Arriba**, **Centro** o **Completa**: siempre llevan el panel a su propio lugar y tamaño, hayas hecho lo que hayas hecho a mano.

- **Mover**: arrastra la parte vacía de la barra superior, al lado de las pestañas o justo debajo de ellas. Al pasar por el centro de la pantalla, el panel se ajusta a él, y así es fácil centrarlo. Un panel tan ancho como la pantalla solo se mueve hacia arriba y hacia abajo, y en **Completa** no tiene espacio para moverse: haz antes el panel más pequeño.
- **Cambiar el tamaño**: arrastra cualquier borde o esquina. Una pequeña gota de cristal indica por dónde puedes agarrar. Se mueve el lado que arrastras y el lado opuesto se queda donde está. Mantén pulsada <kbd>⌥</kbd> para mover los dos a la vez.
- El alto cambia en filas enteras de texto, así que ninguna fila queda cortada. Mientras cambias el tamaño, un indicador muestra cuántas columnas y filas caben.
- El panel más pequeño ocupa el 28 % de la pantalla en cada dirección y nunca menos de 40 columnas × 6 filas. El más grande ocupa toda la pantalla bajo la barra de menús, sin el Dock si está siempre visible.
- Haz doble clic en el borde superior o inferior para pasar a **Completa**. Vuelve a hacer doble clic para dejar el panel como estaba.

## Ajustes → Panel

Pulsa <kbd>⌘</kbd><kbd>,</kbd> y elige **Panel**. Todo cambia al momento, mientras lo ves.

![La sección Panel de los ajustes: una pantalla en miniatura con el panel, la elección entre Arriba, Centro y Completa, los reguladores Ancho, Alto y Esquinas, los tres fondos y el regulador Opacidad](/img/docs/es/settings-panel.webp "Ajustes → Panel")

- **Posición y tamaño** es una miniatura de tu pantalla con el panel encima. Junto al título ves cuántas columnas y filas caben. Arrastra el panel en miniatura para mover el de verdad, o arrastra sus bordes y esquinas para cambiar su tamaño.
- **Posición** lleva el panel a **Arriba**, **Centro** o **Completa**. Ninguna está seleccionada mientras el panel está donde lo has puesto a mano.
- **Ancho** y **Alto** muestran el tamaño en puntos en esta pantalla. También cambian el tamaño de la posición seleccionada. Tienden suavemente hacia la mitad, el tamaño completo y el tamaño inicial de la posición.
- **Esquinas** define lo redondeadas que son las esquinas del panel, de 14 a 34 pt (26 al principio).
- **Al cambiar a otra app** (**Dejar abierto** al principio): consulta [Mostrar y ocultar](#mostrar-y-ocultar) más arriba.

> [!TIP]
> Haz doble clic en un regulador para devolverlo a su valor inicial. Haz clic en el número que tiene al lado para escribir un valor.

## Fondo y opacidad

**Fondo** decide qué se ve a través del panel:

- **Cristal**: cristal transparente. Se ve el escritorio.
- **Desenfocado** (por omisión): se ve el escritorio, desenfocado.
- **Opaco**: el color propio del tema. No se ve nada a través.

**Opacidad** define cuánto cubre el fondo del tema el cristal o el desenfoque, del 50 % al 100 % (80 % al principio). Con valores más bajos se ve más el escritorio. Con **Opaco** no hay nada que ajustar, así que el regulador desaparece.

**Contraste del texto** te indica lo legible que es el texto con el escritorio más difícil detrás: blanco detrás de un tema oscuro, negro detrás de uno claro. Por debajo de 7:1 aparece un símbolo de aviso. Sube la **Opacidad** o elige **Opaco** para que el texto se lea mejor.

El tema, el tipo de letra y el tamaño del texto están en Ajustes → **Aspecto**: consulta [Temas y aspecto](/es/docs/themes/).
