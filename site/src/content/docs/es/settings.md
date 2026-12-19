---
title: Ajustes
description: Abre los ajustes, oriéntate en ellos y llévatelos a otro Mac.
section: app
order: 2
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/settingswindow.md; docs/v2/settings.md; preview/Sources/SettingsKit; preview/Sources/LoginItemKit; preview/Sources/LocaleKit.
Pictures: settings-general (how to make them: site/PICTURES.md).
-->

Los ajustes de Zembil se abren en una ventana propia, con las secciones en una barra lateral a la izquierda. No hay botón Guardar: cada cambio funciona al momento y lo ves mientras lo haces.

## Abrir los ajustes

- Pulsa <kbd>⌘</kbd><kbd>,</kbd> con el panel bajado.
- O haz clic en el engranaje de la barra superior del panel.
- O haz clic en el icono de Zembil en la barra de menús y elige **Ajustes**.

La ventana de ajustes es independiente: abrirla no baja el panel, y el panel se oculta y vuelve según sus propias reglas mientras la ventana sigue abierta. La ventana se abre en la pantalla en la que trabajas, en la sección que elegiste la última vez, y recuerda su tamaño. Zembil sigue sin icono en el Dock; si la ventana queda detrás de otras apps, el engranaje, <kbd>⌘</kbd><kbd>,</kbd> o **Ajustes** la traen de nuevo al frente.

Ciérrala con su botón rojo, con <kbd>⌘</kbd><kbd>W</kbd> o con <kbd>Esc</kbd>. La ventana es clara u oscura según tu Mac; el color de acento de los controles viene del tema de tu terminal.

## Las secciones

Haz clic en una sección de la barra lateral, muévete por ella con las flechas o pulsa de <kbd>⌘</kbd><kbd>1</kbd> a <kbd>⌘</kbd><kbd>9</kbd>:

| ⌘ | Sección | Qué contiene | Más |
|---|---|---|---|
| ⌘1 | **Aspecto** | Tema, tipo de letra, tamaño del texto, interlineado, título de la pestaña | [Temas y aspecto](/es/docs/themes/) |
| ⌘2 | **Panel** | Posición, tamaño, esquinas, fondo, opacidad | [El panel](/es/docs/panel/) |
| ⌘3 | **Atajos** | La tecla global y los atajos propios de la app | [La tecla global](/es/docs/global-key/), [Atajos de teclado](/es/docs/shortcuts/) |
| ⌘4 | **Muesca** | Lo que muestra la isla, las mascotas | [La muesca y las mascotas](/es/docs/notch/) |
| ⌘5 | **Sonidos** | Un sonido para cada evento, el volumen | [Sonidos](/docs/sounds/) |
| ⌘6 | **Enlaces inteligentes** | Rutas y enlaces inteligentes, pistas, ⌘-clic en una carpeta, el editor para ⌘O | [Rutas y enlaces inteligentes](/docs/smart-paths/) |
| ⌘7 | **Cuentas de Claude** | Cambio de cuenta, las tarjetas de las cuentas, el elemento de la barra de menús, el cambio automático y sus reglas | [Cuentas de Claude](/docs/claude-accounts/) |
| ⌘8 | **General** | Idioma, abrir al iniciar sesión | Más abajo |
| ⌘9 | **Acerca de** | Versión, actualizaciones y agradecimientos | [Actualizaciones](/docs/updates/) |

Al pie de la barra lateral, a la vista desde cualquier sección: **Exportar** e **Importar** (ver abajo) y **Recorrido**, que vuelve a empezar el recorrido.

> [!TIP]
> <kbd>Tab</kbd> pasa de un control a otro. En un regulador, las flechas lo mueven, un doble clic lo devuelve a su valor inicial y un clic en su número te deja escribir uno.

## General

![La sección General de la ventana de ajustes, con Idioma y Abrir al iniciar sesión](/img/docs/es/settings-general.webp "Ajustes → General")

- **Idioma**: **Sistema** sigue el idioma de tu Mac, o elige uno de los 20 idiomas de Zembil. El nuevo idioma aparece la próxima vez que abras Zembil: Zembil nunca se reinicia solo, porque al salir se detendrían los comandos que se ejecutan en tus pestañas.
- **Abrir al iniciar sesión**: abre Zembil cuando inicias sesión en tu Mac. Ver más abajo.

Las opciones de actualización no están aquí, sino en **Acerca de**: consulta [Actualizaciones](/es/docs/updates/).

## Abrir al iniciar sesión

Activa **Abrir al iniciar sesión** y Zembil se abrirá cuando inicies sesión en tu Mac. Se abre en silencio: no aparece nada en pantalla, su icono espera en la barra de menús y <kbd>F1</kbd> funciona como siempre. El interruptor está desactivado hasta que lo actives.

El interruptor muestra lo que dice macOS, no un ajuste propio de Zembil. Si quitas Zembil de los ítems de inicio en Ajustes del Sistema, el interruptor también se desactiva aquí.

A veces macOS quiere que primero permitas un ítem de inicio. Entonces el interruptor sigue activado y dice **Esperando tu aprobación en Ajustes del Sistema.** Haz clic en **Abrir ítems de inicio…** y permite Zembil en la lista que se abre. La línea desaparece en cuanto macOS comunica la aprobación.

Si macOS rechaza el cambio, una línea con un símbolo de aviso dice **No se ha podido añadir Zembil a los ítems de inicio.** o **No se ha podido quitar Zembil de los ítems de inicio.** Vuelve a probar con el interruptor.

## Llevar tus ajustes a otro Mac

Todos tus ajustes caben en un pequeño archivo que puedes llevar a otro Mac o guardar como copia de seguridad.

**Exportar:**

1. Haz clic en **Exportar**, al pie de la barra lateral de los ajustes.
2. Elige dónde guardar el archivo. Zembil propone un nombre con la fecha de hoy, como `Ajustes de Zembil 2026-12-18.json`.

**Importar:**

1. En el otro Mac, haz clic en **Importar** y elige el archivo. O arrastra el archivo desde el Finder a los ajustes: el borde se ilumina y el pie dice **Suelta el archivo de ajustes**.
2. Leer el archivo todavía no cambia nada. Una tarjeta muestra lo que cambiaría el archivo, como **Tema** Wombat → Nord, y todo lo que no se puede usar en este Mac.
3. Haz clic en **Aplicar** para adoptar los ajustes del archivo, o en **Cancelar** para dejarlo todo como está. Cerrar los ajustes también cancela.

Después de **Aplicar**, la tarjeta dice cuántos ajustes cambiaron, y **Deshacer** sigue disponible durante 20 segundos. **Deshacer** solo restaura lo que cambió el archivo: un ajuste que hayas movido a mano después se queda donde lo pusiste.

El archivo contiene tus ajustes y nada sobre ti: ni carpetas, ni nombres de pestañas, ni el nombre de tu Mac.

> [!NOTE]
> Cuando al otro Mac le falta algo que el archivo menciona, ese ajuste se queda como está y la tarjeta lo dice. Por ejemplo, un tipo de letra que no está instalado allí, un sonido que no está en ese Mac o una tecla global que el sistema no le da a Zembil.

Zembil solo lee sus propios archivos de ajustes. Rechaza un archivo que no lo sea («Este no es un archivo de ajustes de Zembil.») o que ocupe más de 1 MB. Un archivo de una versión más reciente de Zembil también funciona: se leen los ajustes que conoce esta versión y el resto se omite.

## Lo que no viaja

Algunas cosas pertenecen a un solo Mac y se quedan ahí:

- **Idioma**
- **Abrir al iniciar sesión**
- Tus cuentas de Claude guardadas y su orden. Los ajustes de las cuentas en sí, como las reglas del cambio automático, sí viajan.
- Las opciones de actualización de **Acerca de**
